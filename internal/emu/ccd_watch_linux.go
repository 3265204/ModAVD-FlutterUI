//go:build linux && amd64 && modavd_unity_lab

package emu

import (
	"context"
	"os"
	"os/signal"
	"path/filepath"
	"strconv"
	"syscall"
	"time"

	"modavd/internal/adb"
	"modavd/internal/engine"
	"modavd/internal/host"
	"modavd/internal/root"
)

func (m *Manager) ccdMode(i int) string {
	meta, err := m.Root.ReadInstanceMeta(i)
	if err != nil {
		return "off"
	}
	if kind, ok := engine.Of(meta); !ok || kind != engine.Next {
		return "off"
	}
	return savedCCD(meta)
}

// Reuse the existing detached boot-helper entry point. No service is
// installed. The worker handles a single boot and exits on disable or exit.
func (m *Manager) ensureCCD(i int, q host.Process) bool {
	if !root.CurrentPlatform().UnityRefreshLab() {
		return false
	}
	mode := m.ccdMode(i)
	if mode == "off" {
		return true
	}
	if !ccdModeValid(mode, ccdOptions()) || !adb.QemuBelongsTo(m.Root, q, i) {
		return false
	}
	exe, err := os.Executable()
	if err != nil {
		return false
	}
	args := []string{BootWatchArg, m.Root.Dir, strconv.Itoa(i), strconv.FormatUint(uint64(q.PID), 10), strconv.FormatUint(q.Created, 10), "--ccd-only"}
	_, err = host.StartOrphan(exe, args, host.StartOptions{})
	return err == nil
}

func runCCDHelper(args []string) int {
	if len(args) != 4 || !root.CurrentPlatform().UnityRefreshLab() || !filepath.IsAbs(args[0]) {
		return 2
	}
	index, e1 := strconv.Atoi(args[1])
	pid, e2 := strconv.ParseUint(args[2], 10, 32)
	created, e3 := strconv.ParseUint(args[3], 10, 64)
	if e1 != nil || e2 != nil || e3 != nil || !root.ValidIndex(index) || pid <= 1 || created == 0 {
		return 2
	}
	r, err := root.New(args[0])
	if err != nil {
		return 2
	}
	m := New(r, nil)
	q, ok := host.FindProcess(uint32(pid))
	if !ok || q.Created != created || !adb.QemuBelongsTo(r, q, index) {
		return 1
	}
	inst, err := m.instance(index)
	if err != nil || inst.Engine != engine.Next || inst.UnityRefreshMode() == nil || m.ccdMode(index) == "off" {
		return 1
	}
	ctx, cancel := signal.NotifyContext(context.Background(), syscall.SIGTERM, syscall.SIGINT, syscall.SIGHUP)
	defer cancel()
	// A concurrent save can start a second helper. The new one exits if
	// the previous helper is still reading this same instance's setting.
	lock, acquired, err := host.Lock(m.lockPath(index, "ccd"), 2500*time.Millisecond)
	if err != nil {
		return 1
	}
	if !acquired {
		return 0
	}
	defer lock.Unlock()
	mode := func() string {
		if !adb.QemuBelongsTo(r, q, index) {
			return "off"
		}
		return m.ccdMode(index)
	}
	watchCCD(ctx, filepath.Join("/proc", args[2]), hostCCDs(), mode, nativeCCDAffinity)
	return 0
}

func watchCCD(ctx context.Context, dir string, groups []ccdNode, mode func() string, ops ccdAffinity) {
	if len(groups) < 2 {
		return
	}
	var b *ccdBinding
	var workers []frameWorker
	for k := 0; k < 10; k++ {
		if mode() == "off" {
			return
		}
		workers = unnamedKVMWorkers(dir)
		if len(workers) > 0 {
			b = newCCDBinding(workers, groups, ops)
			break
		}
		select {
		case <-ctx.Done():
			return
		case <-time.After(300 * time.Millisecond):
		}
	}
	if b == nil {
		return
	}
	defer b.restore()
	prev, ok := readCCDSample(workers)
	if !ok {
		return
	}
	chooser := ccdChooser{}
	delay := 400 * time.Millisecond
	for {
		select {
		case <-ctx.Done():
			return
		case <-time.After(delay):
		}
		desired := mode()
		if desired == "off" || !b.intact() || kvmCount(dir) != len(workers) {
			return
		}
		now, ok := readCCDSample(workers)
		if !ok {
			return
		}
		loads := ccdLoads(b.groups, prev, now, b.active)
		target := chooser.choose(b.groups, desired, b.active, loads, now.at)
		if target < 0 {
			if desired != "auto" {
				return
			}
		} else if target != b.active {
			if ctx.Err() != nil || mode() != desired {
				continue
			}
			if !b.bind(target) {
				return
			}
			chooser.since = now.at
		}
		prev = now
		delay = 2 * time.Second
	}
}

func (m *Manager) readCCD(i int, info *InstanceInfo) *CCDReadback {
	mode := info.Config.CCDAffinity
	if mode == "" || mode == "off" {
		return nil
	}
	status := &CCDReadback{Mode: mode}
	q, ok := host.FindProcess(uint32(info.PID))
	if !ok || q.StartedAt().UnixMilli() != info.StartedAtMS || !adb.QemuBelongsTo(m.Root, q, i) {
		return status
	}
	dir := filepath.Join("/proc", strconv.Itoa(info.PID))
	workers := unnamedKVMWorkers(dir)
	if exceedsCCDCapacity(mode, len(workers), ccdOptions()) {
		status.ExceedsCapacity = true
		return status
	}
	active := activeCCD(workers, hostCCDs(), nativeCCDAffinity)
	if active == nil || mode != "auto" && mode != strconv.Itoa(*active) || !m.lockHeld(i, "ccd") || !adb.QemuBelongsTo(m.Root, q, i) {
		return status
	}
	status.Active = active
	status.Workers = len(workers)
	return status
}
