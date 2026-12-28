//go:build linux

package emu

import (
	"context"
	"encoding/binary"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"

	"modavd/internal/avd"
	"modavd/internal/emu/hostlaunch"
	"modavd/internal/emu/ksu"
	"modavd/internal/engine"
	"modavd/internal/errs"
	"modavd/internal/instsettings"
	"modavd/internal/root"
)

func TestStockProfileOptIn(t *testing.T) {
	const play = "system-images/android-37.0/google_apis_playstore/x86_64/"
	const on = "[guest]\nnext_kernelsu = \"on\"\n"
	const model = "xiaomi-14"
	for _, tc := range []struct {
		name, file, image, profile string
		optIn, launch              bool
	}{
		{"default", "", play, model, false, false},
		{"automatic", "[guest]\nnext_kernelsu = \"auto\"\n", play, model, false, false},
		{"off", "[guest]\nnext_kernelsu = \"off\"\n", play, model, false, false},
		{"invalid value", "[guest]\nnext_kernelsu = \"maybe\"\n", play, model, false, false},
		{"broken file", on + "[broken\n", play, model, false, false},
		{"non Play", on, "system-images/android-37.0/google_apis/x86_64/", model, false, false},
		{"no profile", on, play, "", true, false},
		{"reset", on, play, avd.DefaultDeviceProfile, true, false},
		{"unknown", on, play, model + " extra", true, false},
		{"selected", on, play, model, true, true},
	} {
		t.Run(tc.name, func(t *testing.T) {
			in := &avd.Instance{Dir: t.TempDir(), Name: "mas_1", Engine: engine.Next, Config: avd.NewIni()}
			in.Config.Set("image.sysdir.1", tc.image)
			in.Config.Set("modavd.deviceProfile", tc.profile)
			if tc.file != "" {
				if err := os.WriteFile(instsettings.Path(in.Dir), []byte(tc.file), 0600); err != nil {
					t.Fatal(err)
				}
			}
			// The shared settings resolver also returns "on" for auto. Only
			// a valid per-instance choice opts in to profiles and names.
			settings, _ := instsettings.Load(in.Dir, func(string) string { return "" })
			if got := ksu.StockProfileOptIn(in, settings); got != tc.optIn {
				t.Fatalf("opt-in = %t, want %t", got, tc.optIn)
			}
			launch := ksu.SelectStockModules(in, settings).Profile
			if launch != tc.launch {
				t.Fatalf("launch with profile = %t, want %t", launch, tc.launch)
			}
			// A saved SoC alone needs the names module, under exactly the same opt-in.
			in.Config.Set("modavd.soc_model", "SM8650")
			if got := ksu.SelectStockModules(in, settings).Names; got != tc.optIn {
				t.Fatalf("launch with names = %t, want %t", got, tc.optIn)
			}
			in.Config.Set("modavd.soc_model", "")
			options := hostlaunch.ArgsOptions{GPUMode: "host"}
			if launch {
				options.NextRamdisk = "fixture.img"
				options.NextDeviceProfile = in.DeviceProfile()
			}
			args, err := launchArgsFor(in.Engine, in, 23010, 4096, options)
			if err != nil {
				t.Fatal(err)
			}
			line := strings.Join(args, " ")
			if slices.Contains(args, "-ramdisk") != tc.launch ||
				strings.Contains(line, avd.DeviceProfileBootArg) != tc.launch ||
				(tc.launch && !strings.Contains(line, avd.DeviceProfileBootArg+model)) {
				t.Fatalf("unexpected launch arguments: %v", args)
			}
		})
	}
}

func TestStockProfileUnavailableWithoutVerifiedFiles(t *testing.T) {
	m := bootTestManager(t)
	i := 1
	if _, err := m.Create(t.Context(), CreateRequest{Index: &i, filesOnly: true}); err != nil {
		t.Fatal(err)
	}
	in, err := m.instance(i)
	if err != nil {
		t.Fatal(err)
	}
	write := func(path string, data []byte) {
		t.Helper()
		if err := os.MkdirAll(filepath.Dir(path), 0700); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(path, data, 0600); err != nil {
			t.Fatal(err)
		}
	}
	write(instsettings.Path(in.Dir), []byte("[guest]\nnext_kernelsu = \"on\"\n"))
	check := func() {
		t.Helper()
		opts, err := m.DeviceOptions(t.Context(), i)
		if err != nil || opts.ProfileAvailable {
			t.Fatalf("incomplete package: options=%+v err=%v", opts, err)
		}
		id := "xiaomi-14"
		if _, err := m.Update(t.Context(), i, UpdateRequest{DeviceProfile: &id}); errs.CodeOf(err) != errs.Unsupported {
			t.Fatalf("set profile with incomplete package: %v", err)
		}
	}
	check() // No kernel.
	kernel := filepath.Join(m.Root.SDK(), root.NextSystemImageTarget(), "kernel-ranchu")
	write(kernel, []byte("bad header"))
	check()
	header := make([]byte, 0x300)
	copy(header[0x202:], "HdrS")
	binary.LittleEndian.PutUint16(header[0x20e:], 0x40)
	copy(header[0x240:], "6.12.1-android16-test")
	write(kernel, header)
	p, dir, err := m.nextKernelSU()
	if err != nil {
		t.Fatal(err)
	}
	check() // The kernel matches, but its files are missing.
	for _, file := range p.Files {
		if !file.IsManager {
			write(filepath.Join(dir, file.Name), []byte("invalid"))
		}
	}
	check() // Presence alone does not make a package valid.
	got, err := m.instance(i)
	if err != nil || got.DeviceProfile() != avd.DefaultDeviceProfile {
		t.Fatalf("profile changed despite rejection: %v", err)
	}
}

func TestStockProfileRestartPortHandoff(t *testing.T) {
	calls := 0
	probe := func(ports []int) ([]int, error) {
		if !slices.Equal(ports, []int{23010, 23011, 23012}) {
			t.Fatalf("wrong ports %v", ports)
		}
		calls++
		if calls == 1 {
			return ports[:1], nil
		}
		return nil, nil
	}
	if err := waitProfilePorts(t.Context(), 23010, probe); err != nil || calls != 2 {
		t.Fatalf("calls=%d error=%v", calls, err)
	}
	ctx, cancel := context.WithCancel(t.Context())
	cancel()
	if err := waitProfilePorts(ctx, 23010, probe); err == nil || calls != 2 {
		t.Fatalf("cancellation ignored, calls=%d error=%v", calls, err)
	}
}

func TestStockGraphicsSelection(t *testing.T) {
	in := &avd.Instance{Config: avd.NewIni(), Engine: engine.Next}
	in.Config.Set("image.sysdir.1", "system-images/android-37.0/google_apis_playstore/x86_64/")
	in.Config.Set("hw.gpu.mode", "host")
	if in.GraphicsBackend() != avd.GraphicsVulkan || ksu.SelectStockModules(in, instsettings.Defaults()).HasDeviceModules() {
		t.Fatal("default Vulkan must not require a graphics module")
	}
	in.Config.Set("modavd.deviceProfile", "iqoo-13")
	in.Config.Set("modavd.soc_model", "SM8750")
	in.Config.Set("modavd.gl_renderer", "Custom GPU")
	for _, tc := range []struct {
		setting                string
		autoModules, overrides bool
	}{
		{"", true, false},
		{"auto", true, false},
		{"on", true, true},
		{"off", false, false},
		{"broken", false, false},
	} {
		in.Dir = t.TempDir()
		if tc.setting != "" {
			if err := os.WriteFile(instsettings.Path(in.Dir), []byte("[guest]\nnext_kernelsu = \""+tc.setting+"\"\n"), 0600); err != nil {
				t.Fatal(err)
			}
		}
		settings, _ := instsettings.Load(in.Dir, func(string) string { return "" })
		in.Config.Set("modavd.graphicsBackend", "opengl")
		got := ksu.SelectStockModules(in, settings)
		if got.Digitalis != tc.autoModules || got.OpenGL != tc.autoModules || got.Names != tc.overrides || got.Profile != tc.overrides {
			t.Errorf("%q unexpected OpenGL modules: %+v", tc.setting, got)
		}
		if n := in.BootDeviceNames(); n.GLRenderer != nil || n.SoCModel == nil || *n.SoCModel != "SM8750" {
			t.Fatal(n)
		}
		in.Config.Set("modavd.graphicsBackend", "vulkan")
		got = ksu.SelectStockModules(in, settings)
		if got.Digitalis != tc.autoModules || got.OpenGL || got.Names != tc.overrides || got.Profile != tc.overrides {
			t.Errorf("%q unexpected Vulkan modules: %+v", tc.setting, got)
		}
		if n := in.BootDeviceNames(); n.GLRenderer == nil || *n.GLRenderer != "Custom GPU" {
			t.Fatal("dropped saved GPU")
		}
	}
	in.Config.Set("modavd.graphicsBackend", "opengl -feature test")
	if in.GraphicsBackend() != avd.GraphicsVulkan || in.ValidateGraphicsBackend("other") == nil {
		t.Fatal("unknown graphics setting accepted")
	}
	in.Config.Set("hw.gpu.mode", "software")
	if in.GraphicsBackend() != "" || in.ValidateGraphicsBackend("opengl") == nil {
		t.Fatal("software rendering offered hardware driver selection")
	}
	in.Config.Set("hw.gpu.mode", "host")
	in.Config.Set("image.sysdir.1", "system-images/android-37.0/google_apis/x86_64/")
	if in.GraphicsBackend() != "" {
		t.Fatal("offered selection on a non-Play image")
	}
	in.Engine = engine.Classic
	if in.GraphicsBackend() != "" {
		t.Fatal("offered graphics selection on Classic")
	}
}
