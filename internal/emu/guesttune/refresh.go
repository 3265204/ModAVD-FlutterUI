package guesttune

import (
	"context"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"

	"modavd/internal/avd"
	"modavd/internal/engine"
)

// Keep the original settings with the Android data they describe. A data reset
// also resets the backup. Never use a value read from the guest as shell code.
const refreshBackup = "secure modavd_refresh_rate_backup"
const readRefreshBackup = "settings --user 0 get " + refreshBackup
const readRefresh = "settings --user 0 get system peak_refresh_rate && settings --user 0 get system min_refresh_rate"

var refreshPair = regexp.MustCompile(`^(null|[0-9]{1,6}(\.[0-9]+)?):(null|[0-9]{1,6}(\.[0-9]+)?)$`)

// SyncRefresh runs after managed boot on stock/Next Play guests. hw.lcd.vsync
// controls the display mode, but Android can still render at a divisor of
// that rate unless its minimum render rate is raised too.
func (m Service) SyncRefresh(ctx context.Context, inst *avd.Instance, launched bool) bool {
	if inst == nil || inst.Config == nil || inst.Engine != engine.Next {
		return false
	}
	hz, invalid := inst.FPSSetting()
	if launched && invalid {
		return false
	}
	if !launched {
		// Resuming setup: config.ini may already describe the
		// next cold boot. Only use the running engine's hardware snapshot.
		var ok bool
		if hz, ok = runningHz(inst); !ok {
			return false
		}
	}
	// Probe first: unsupported Android releases should not be left with
	// persistent minimum and peak changes. Re-read when applying the vote.
	if hz > 60 {
		v, ok := m.readRefreshPolicy(ctx, inst.Index)
		if !ok || !knownRefreshPolicy(v) {
			return false
		}
	}
	if !m.syncRefresh(ctx, inst.Index, hz) {
		return false
	}
	// Next uses a fixed virtual display mode for the current boot. At high targets the
	// ordinary Android vote still permits app render-rate divisors.
	if hz > 60 {
		return m.pinRenderMode(ctx, inst.Index)
	}
	return true
}

// RestoreRenderMode reapplies the runtime-only policy after Android restarted
// under the same QEMU. The refresh settings persist, so they stay as they are.
func (m Service) RestoreRenderMode(ctx context.Context, inst *avd.Instance) bool {
	if inst == nil || inst.Engine != engine.Next {
		return false
	}
	hz, ok := runningHz(inst)
	if !ok {
		return false
	}
	if hz <= 60 {
		return true
	}
	// Avoid reasserting a global vote after a user or another writer
	// has taken over the guest preferences since this QEMU was launched.
	backup := m.Shell(ctx, inst.Index, readRefreshBackup, 5*time.Second)
	saved := strings.TrimSpace(backup.Out)
	if backup.Code != 0 || len(saved) > 256 || !strings.Contains(saved, ",") {
		return false
	}
	values := m.Shell(ctx, inst.Index, readRefresh, 5*time.Second)
	current, ok := parseRefreshValues(strings.TrimSpace(values.Out))
	if !ok || values.Code != 0 || current != refreshTarget(hz) {
		return false
	}
	if _, owned := refreshOriginal(saved, current); !owned {
		return false
	}
	return m.pinRenderMode(ctx, inst.Index)
}

// runningHz reads the display mode of the running engine, not of the next boot.
func runningHz(inst *avd.Instance) (int, bool) {
	hw, err := avd.ReadIni(filepath.Join(inst.Dir, "hardware-qemu.ini"))
	if err != nil || hw.Value("hw.lcd.vsync") == "" {
		return 0, false
	}
	hz, err := strconv.Atoi(hw.Value("hw.lcd.vsync"))
	return hz, err == nil && hz >= avd.MinFPS && hz <= engine.NextLegacyMaxFPS
}

func parseRefreshValues(out string) (string, bool) {
	peak, minRate, sep := strings.Cut(strings.ReplaceAll(out, "\r\n", "\n"), "\n")
	pair := peak + ":" + minRate
	return pair, sep && len(pair) <= 80 && refreshPair.MatchString(pair)
}

func refreshTarget(hz int) string {
	rate := strconv.Itoa(hz) + ".0"
	return rate + ":" + rate
}

func managedValue(value string) bool {
	digits, _, _ := strings.Cut(value, ".")
	n, err := strconv.Atoi(digits)
	return err == nil && n > 60 && n <= engine.NextLegacyMaxFPS && value == strconv.Itoa(n)+".0"
}

func managedRate(pair string) bool {
	peak, minRate, _ := strings.Cut(pair, ":")
	return peak == minRate && managedValue(peak)
}

// New records store original,owned. During a two-key write, also persist
// the intended pair. Recover only the previous, partial or complete write.
// A legacy Linux backup has only the original pair. Preserve any
// differences as we cannot tell who changed them.
func refreshOriginal(saved, current string) (string, bool) {
	if saved == "null" {
		return current, true
	}
	parts := strings.Split(saved, ",")
	if len(parts) > 3 {
		return "", false
	}
	for _, p := range parts {
		if len(p) > 80 || !refreshPair.MatchString(p) {
			return "", false
		}
	}
	switch len(parts) {
	case 1:
		return parts[0], current == parts[0]
	case 2:
		return parts[0], managedRate(parts[1]) && current == parts[1]
	default:
		if parts[2] != parts[0] && !managedRate(parts[2]) {
			return "", false
		}
		nextPeak, _, _ := strings.Cut(parts[2], ":")
		// A retried write may itself start on a partial pair. Neither
		// field may have come from outside the original or managed values.
		originalPeak, originalMin, _ := strings.Cut(parts[0], ":")
		oldPeak, oldMin, _ := strings.Cut(parts[1], ":")
		if (oldPeak != originalPeak && !managedValue(oldPeak)) || (oldMin != originalMin && !managedValue(oldMin)) {
			return "", false
		}
		return parts[0], current == parts[1] || current == parts[2] || current == nextPeak+":"+oldMin
	}
}

// Undo only the record we staged, and only before any settings write.
// All values interpolated here were validated by refreshOriginal.
func abortRefreshCommand(saved, pending string) string {
	undo := "settings --user 0 delete " + refreshBackup
	if saved != "null" {
		undo = "settings --user 0 put " + refreshBackup + " " + saved
	}
	return `if [ "$(` + readRefreshBackup + `)" = "` + pending + `" ]; then ` + undo + "; fi"
}

func (m Service) syncRefresh(ctx context.Context, i, hz int) bool {
	ctx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	run := func(cmd string) (string, bool) {
		r := m.Shell(ctx, i, cmd, 5*time.Second)
		return strings.TrimSpace(r.Out), r.Code == 0
	}
	saved, ok := run(readRefreshBackup)
	if !ok || len(saved) > 256 {
		return false
	}
	if hz <= 60 && saved == "null" {
		return true
	}
	if saved != "null" && !refreshPair.MatchString(strings.SplitN(saved, ",", 2)[0]) {
		return false
	}
	read := func() (string, bool) {
		out, ok := run(readRefresh)
		pair, valid := parseRefreshValues(out)
		return pair, ok && valid
	}
	current, ok := read()
	if !ok {
		return false
	}
	original, ok := refreshOriginal(saved, current)
	if !ok {
		return false
	}
	target := original
	if hz > 60 {
		target = refreshTarget(hz)
	}
	store := func(value string) bool {
		if value == saved {
			return true
		}
		got, ok := run("settings --user 0 put " + refreshBackup + " " + value + " && " + readRefreshBackup)
		if !ok || got != value {
			return false
		}
		saved = value
		return true
	}
	if current != target {
		previous := saved
		if !store(original + "," + current + "," + target) {
			return false
		}
		// Respect changes made while writing the recovery record.
		if check, ok := read(); !ok || check != current {
			if previous != saved {
				run(abortRefreshCommand(previous, saved))
			}
			return false
		}
		write := func(key, value string) string {
			if value == "null" {
				return "settings --user 0 delete system " + key
			}
			return "settings --user 0 put system " + key + " " + value
		}
		peak, minRate, _ := strings.Cut(target, ":")
		if _, ok := run(write("peak_refresh_rate", peak) + " && " + write("min_refresh_rate", minRate)); !ok {
			return false
		}
		if got, ok := read(); !ok || got != target {
			return false
		}
	}
	if hz > 60 {
		return store(original + "," + target)
	}
	if _, ok := run("settings --user 0 delete " + refreshBackup); !ok {
		return false
	}
	got, ok := run(readRefreshBackup)
	return ok && got == "null"
}
