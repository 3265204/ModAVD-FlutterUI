//go:build linux && amd64 && modavd_unity_lab

package linux

import (
	"context"
	"fmt"
	"math"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"
)

const (
	labCgroup    = "/sys/fs/cgroup"
	labSwapLimit = 1 << 30
)

func labSlice(uid int) string {
	return fmt.Sprintf("user.slice/user-%d.slice/user@%d.service/app.slice", uid, uid)
}

func labHasMemory(meminfo, pressure string, cg string, uid, guestMB int) bool {
	// Leave 2 GiB for window, graphics and other work. Never impose a RAM
	// maximum or change an ancestor's settings. Check each finite budget.
	if guestMB < 512 || guestMB > 65536 || uid <= 0 {
		return false
	}
	required := uint64(guestMB+2048) << 20
	ok := false
	for _, line := range strings.Split(meminfo, "\n") {
		if !strings.HasPrefix(line, "MemAvailable:") {
			continue
		}
		v := strings.Fields(line)
		if len(v) != 3 || v[2] != "kB" || ok {
			return false
		}
		size, e := strconv.ParseUint(v[1], 10, 64)
		if e != nil || size < required>>10 {
			return false
		}
		ok = true
	}
	if !ok {
		return false
	}
	ok = false
	for _, line := range strings.Split(pressure, "\n") {
		v := strings.Fields(line)
		if len(v) < 2 || v[0] != "full" {
			continue
		}
		s, found := strings.CutPrefix(v[1], "avg10=")
		avg, err := strconv.ParseFloat(s, 64)
		if !found || ok || err != nil || math.IsNaN(avg) || avg < 0 || avg >= 2 {
			return false
		}
		ok = true
	}
	if !ok {
		return false
	}
	for dir := filepath.Join(cg, labSlice(uid)); dir != cg; dir = filepath.Dir(dir) {
		if filepath.Dir(dir) == dir {
			return false
		}
		raw, e := os.ReadFile(filepath.Join(dir, "memory.current"))
		used, err := strconv.ParseUint(strings.TrimSpace(string(raw)), 10, 64)
		if e != nil || err != nil {
			return false
		}
		for _, file := range []string{"memory.high", "memory.max"} {
			b, e := os.ReadFile(filepath.Join(dir, file))
			if e != nil {
				return false
			}
			value := strings.TrimSpace(string(b))
			if value == "max" {
				continue
			}
			cap, err := strconv.ParseUint(value, 10, 64)
			if err != nil || used > cap || cap-used < required {
				return false
			}
		}
	}
	return true
}

var labScopeName = regexp.MustCompile(`^modavd-render-[0-9]+-[0-9]+\.scope$`)

func labScopeMatches(proc, cg string, uid int, pid uint32, expected string) bool {
	if pid <= 1 || uid <= 0 {
		return false
	}
	id := strconv.FormatUint(uint64(pid), 10)
	b, err := os.ReadFile(filepath.Join(proc, id, "cgroup"))
	if err != nil {
		return false
	}
	name, ok := strings.CutPrefix(strings.TrimSuffix(string(b), "\n"), "0::/"+labSlice(uid)+"/")
	if !ok || !labScopeName.MatchString(name) || (expected != "" && name != expected) {
		return false
	}
	path := filepath.Join(cg, labSlice(uid), name)
	limit, err := os.ReadFile(filepath.Join(path, "memory.swap.max"))
	if err != nil || strings.TrimSpace(string(limit)) != strconv.Itoa(labSwapLimit) {
		return false
	}
	members, err := os.ReadFile(filepath.Join(path, "cgroup.procs"))
	if err != nil {
		return false
	}
	for _, member := range strings.Fields(string(members)) {
		if member == id {
			return true
		}
	}
	return false
}

func HasLabSwapGuard(pid uint32) bool {
	return labScopeMatches("/proc", labCgroup, os.Getuid(), pid, "")
}

// Called only in the short-lived __spawn relay, before it forks QEMU.
// Ask the unprivileged user manager to move this relay alone. The child
// inherits its scope from birth; there is no extra wrapper or second launch.
// Failure leaves the normal launch path intact. The caller checks the child.
func tryLabSwapGuard(guestMB int) {
	uid, pid := os.Getuid(), os.Getpid()
	mem, _ := os.ReadFile("/proc/meminfo")
	pressure, _ := os.ReadFile("/proc/pressure/memory")
	if !labHasMemory(string(mem), string(pressure), labCgroup, uid, guestMB) {
		return
	}
	unit := fmt.Sprintf("modavd-render-%d-%d.scope", pid, time.Now().UnixNano())
	runtime := fmt.Sprintf("/run/user/%d", uid)
	ctx, cancel := context.WithTimeout(context.Background(), 2200*time.Millisecond)
	defer cancel()
	cmd := exec.CommandContext(ctx, "/usr/bin/busctl", "--user", "--timeout=2s", "--quiet", "call",
		"org.freedesktop.systemd1", "/org/freedesktop/systemd1", "org.freedesktop.systemd1.Manager",
		"StartTransientUnit", "ssa(sv)a(sa(sv))", unit, "fail", "3",
		"PIDs", "au", "1", strconv.Itoa(pid),
		"MemorySwapMax", "t", strconv.Itoa(labSwapLimit),
		"CollectMode", "s", "inactive-or-failed", "0")
	cmd.Env = []string{"XDG_RUNTIME_DIR=" + runtime, "DBUS_SESSION_BUS_ADDRESS=unix:path=" + runtime + "/bus", "LC_ALL=C"}
	if cmd.Run() != nil {
		return
	}
	for !labScopeMatches("/proc", labCgroup, uid, uint32(pid), unit) {
		select {
		case <-ctx.Done():
			return
		case <-time.After(10 * time.Millisecond):
		}
	}
}
