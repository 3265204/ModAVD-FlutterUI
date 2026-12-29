//go:build linux && amd64 && modavd_unity_lab

package emu

import (
	"fmt"
	"runtime"
	"slices"
	"strconv"
	"strings"
	"testing"

	"modavd/internal/avd"
	"modavd/internal/emu/hostlaunch"
	"modavd/internal/engine"
	"modavd/internal/errs"
	"modavd/internal/root"
)

func TestLabSMPBounds(t *testing.T) {
	limit := 6
	if root.CurrentPlatform().UnityRefreshLab() {
		limit = max(6, min(runtime.NumCPU(), 32))
	}
	if engine.NextCPULimit() != limit || avd.DefaultCPU != 6 {
		t.Fatal("CPU capability or default")
	}
	for n := 0; n <= 34; n++ {
		_, cpu, _, err := avd.ValidateOptionsFor(engine.Next, nil, &n, nil)
		if n < 1 || n > limit {
			if errs.CodeOf(err) != errs.InvalidArgument {
				t.Fatalf("accepted %d: %v", n, err)
			}
		} else if err != nil || cpu != n {
			t.Fatalf("%d CPUs: %v", n, err)
		}
		_, _, _, err = avd.ValidateOptionsFor(engine.Classic, nil, &n, nil)
		if (err == nil) != slices.Contains([]int{2, 4, 6}, n) {
			t.Fatalf("Classic changed for %d", n)
		}
	}
}
func TestLabSMPArgs(t *testing.T) {
	if !root.CurrentPlatform().UnityRefreshLab() {
		t.Skip("lab only")
	}
	cfg := avd.NewIni()
	for k, v := range map[string]string{"target": "android-37.0", "image.sysdir.1": "system-images/android-37.0/default/x86_64/", "abi.type": "x86_64", "PlayStore.enabled": "no", "tag.id": "default", "modavd.experimental.unityRefresh": "1"} {
		cfg.Set(k, v)
	}
	inst := &avd.Instance{Engine: engine.Next, Name: "mas_7", Index: 7, Config: cfg}
	tail := []string{"-cpu", labCPUModel, "-append", "cpufreq.default_governor=performance"}
	args := func() ([]string, error) {
		return launchArgsFor(engine.Next, inst, 39570, 2048, hostlaunch.ArgsOptions{GPUMode: "host", Headless: true}, tail...)
	}
	stock, err := args()
	if err != nil || slices.Index(stock, "-qemu") < 0 {
		t.Fatal(err)
	}
	for n := 1; n <= engine.NextCPULimit(); n++ {
		cfg.Set("hw.cpu.ncore", strconv.Itoa(n))
		if err := inst.CheckNextResources(2048); err != nil {
			t.Fatal(err)
		}
		actual, err := args()
		if err != nil {
			t.Fatal(n, err)
		}
		if n <= 6 {
			if !slices.Equal(stock, actual) {
				t.Fatal("stock launch changed", n)
			}
			continue
		}
		q := slices.Index(actual, "-qemu")
		expect := fmt.Sprintf("cpus=%d,sockets=1,cores=%d,threads=1,maxcpus=%d", n, n, n)
		if q < 2 || q+2 >= len(actual) || !slices.Equal(actual[q-2:q+3], []string{"-cores", "1", "-qemu", "-smp", expect}) ||
			!slices.Equal(actual[len(actual)-len(tail):], tail) || len(stock)+4 != len(actual) {
			t.Fatalf("%d: %#v", n, actual)
		}
		if v, ok := inst.CPU(); !ok || v != n {
			t.Fatal("saved topology changed")
		}
	}
	cfg.Set("hw.cpu.ncore", strconv.Itoa(engine.NextCPULimit()+1))
	if inst.CheckNextResources(2048) == nil {
		t.Fatal("bad launch accepted")
	}
	if _, err := args(); err == nil {
		t.Fatal("invalid topology allowed")
	}
	if engine.NextCPULimit() >= 8 {
		for _, raw := range [][]string{nil, {"-qemu", "-smp", "7"}, {"-cores", "4", "-qemu"}} {
			if _, err := labSMPArgs(raw, 8); err == nil {
				t.Fatal("invalid launcher argument boundary")
			}
		}
		cfg.Set("hw.cpu.ncore", "8")
		cfg.Set("PlayStore.enabled", "yes")
		if v, e := args(); e != nil || !slices.Equal(v, stock) {
			t.Fatal("Play launch changed", e)
		}
	}
}
func TestLabSMTCapacity(t *testing.T) {
	groups := fakeRyzen(t, t.TempDir())
	full, _ := cpuList("0-7")
	choices := []CCDGroup{groups[0].CCDGroup, groups[1].CCDGroup}
	for n := 1; n <= 6; n++ {
		g := eligibleCCDs(groups, full, n)
		if (n <= 4) != (len(g) == 2) || (n > 4) != exceedsCCDCapacity("auto", n, choices) {
			t.Fatal(n, g)
		}
	}
	choices[0].Logical = 2
	if !exceedsCCDCapacity("0", 3, choices) || exceedsCCDCapacity("1", 3, choices) || exceedsCCDCapacity("auto", 3, choices) || exceedsCCDCapacity("off", 9, choices) {
		t.Fatal(choices)
	}
	narrow, _ := cpuList("0,4")
	if len(eligibleCCDs(groups, narrow, 2)) != 0 {
		t.Fatal("one physical core incorrectly counted twice")
	}
}
func TestLabSMPReadback(t *testing.T) {
	const row = `Broadcast completed: result=0, data="phase=FIXED mode=1 held=0 panel_mhz=165000 baseline_mfps=0 trial_mfps=0 task_mfps=55800 age_ms=509"`
	for _, tt := range []struct {
		reported string
		expect   int
	}{{"1", 1}, {"8", 8}, {"16", 16}, {"32", 32}, {"0", 0}, {"33", 0}, {"3x", 0}, {"08", 0}, {"8\nmodavd_online_cpus=6", 0}} {
		v := parseUnityStatus(row + "\r\nmodavd_online_cpus=" + tt.reported + "\r\n")
		if v == nil || v.OnlineCPUs != tt.expect || v.Task != 55800 {
			t.Fatal(tt, v)
		}
	}
	if parseUnityStatus(row).OnlineCPUs != 0 {
		t.Fatal("no synthetic count")
	}
	if !guestExtensionsActive(strings.Repeat("fma avx avx2 bmi1 bmi2\n", 32), 32) {
		t.Fatal("instruction report")
	}
}
