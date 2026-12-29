//go:build linux && amd64 && modavd_unity_lab

package emu

import (
	"slices"
	"testing"

	"golang.org/x/sys/cpu"
	"modavd/internal/avd"
	"modavd/internal/emu/hostlaunch"
	"modavd/internal/engine"
	"modavd/internal/instsettings"
	"modavd/internal/root"
)

func TestLabCPUChoice(t *testing.T) {
	for bits := 0; bits < 32; bits++ {
		for _, name := range []string{"", "fma-avx2", "host", "fma-avx2,-other", "off"} {
			got := labCPUChoice(name, bits&1 != 0, bits&2 != 0, bits&4 != 0, bits&8 != 0, bits&16 != 0)
			var want []string
			if bits == 31 && name == "fma-avx2" {
				want = []string{"-cpu", "android64,+fma,+avx2,+bmi1,+bmi2"}
			}
			if !slices.Equal(got, want) {
				t.Fatalf("%d %q %v", bits, name, got)
			}
		}
	}
}
func TestLabCPUArgs(t *testing.T) {
	cfg := avd.NewIni()
	for k, v := range map[string]string{"target": "android-37.0", "image.sysdir.1": "system-images/android-37.0/default/x86_64/", "abi.type": "x86_64", "PlayStore.enabled": "no", "tag.id": "default", "modavd.experimental.unityRefresh": "1"} {
		cfg.Set(k, v)
	}
	in := &avd.Instance{Name: "mas_1", Index: 1, Engine: engine.Next, Config: cfg}
	var m Manager
	extra := func() []string { return m.qemuPassthroughArgs(engine.Next, in, instsettings.Settings{}) }
	t.Setenv("MODAVD_LAB_CPU", "")
	if extra() != nil || labCPUArgs(nil) != nil {
		t.Fatal("must be opt-in")
	}
	cfg.Set("modavd.experimental.labCpu", "fma-avx2")
	t.Setenv("MODAVD_LAB_CPU", "off")
	if extra() != nil {
		t.Fatal("rollback failed")
	}
	t.Setenv("MODAVD_LAB_CPU", "")
	x := &cpu.X86
	enabled := root.CurrentPlatform().UnityRefreshLab() && x.HasAVX && x.HasAVX2 && x.HasFMA && x.HasBMI1 && x.HasBMI2
	if enabled != (len(extra()) == 2) {
		t.Fatal("config gate")
	}
	cfg.Set("modavd.experimental.labCpu", "off")
	t.Setenv("MODAVD_LAB_CPU", "fma-avx2")
	args, err := launchArgsFor(engine.Next, in, 38480, 6144, hostlaunch.ArgsOptions{GPUMode: "host", Headless: true}, extra()...)
	if err != nil {
		t.Fatal(err)
	}
	q := slices.Index(args, "-qemu")
	n := slices.Index(args, "-cpu")
	if enabled != (n >= 0) || q < 1 || !slices.Contains(args, "virtio-blk-device.write-cache=off") || !slices.Contains(args, "virtio-blk-device.config-wce=off") {
		t.Fatalf("bad options %v", args)
	}
	if enabled && (n <= q || n != len(args)-2 || args[n+1] != labCPUModel) {
		t.Fatal("wrong CPU option order")
	}
	for _, v := range []string{"1 -append unsafe", "on", "-1", "0", "1"} {
		cfg.Set("modavd.experimental.fixedCpuPerformance", v)
		now, err := launchArgsFor(engine.Next, in, 38480, 6144, hostlaunch.ArgsOptions{GPUMode: "host", Headless: true}, extra()...)
		if err != nil {
			t.Fatal(err)
		}
		want := slices.Clone(args)
		if v == "1" && root.CurrentPlatform().UnityRefreshLab() {
			want = append(want, "-append", "cpufreq.default_governor=performance")
			if slices.Index(now, "-append") != len(now)-2 || slices.Index(now, "-qemu") >= len(now)-2 {
				t.Fatal("bad kernel parameter placement")
			}
		}
		if !slices.Equal(now, want) {
			t.Fatalf("unexpected arguments for %q: %v", v, now)
		}
	}
	cfg.Set("PlayStore.enabled", "yes")
	if extra() != nil {
		t.Fatal("Play guest must be excluded")
	}
}
