//go:build linux && amd64

package avd

import (
	"os"
	"path/filepath"
	"testing"

	"modavd/internal/engine"
	"modavd/internal/root"
)

func TestUnityRefreshLabImageIsolation(t *testing.T) {
	p := root.CurrentPlatform()
	spec, ok := engine.For(engine.Next)
	if !ok || spec.Runtime.Setup != engine.SetupStock || spec.Features.KernelSU || spec.Features.Bridge {
		t.Fatal("unexpected Linux boot path")
	}
	makeInstance := func(image string) *Instance {
		cfg := NewIni()
		cfg.Set("target", "android-37.0")
		cfg.Set("image.sysdir.1", image)
		cfg.Set("abi.type", "x86_64")
		cfg.Set("PlayStore.enabled", "no")
		cfg.Set("tag.id", "default")
		cfg.Set("modavd.experimental.unityRefresh", "1")
		return &Instance{Engine: engine.Next, Config: cfg}
	}
	const aosp = "system-images/android-37.0/default/x86_64/"
	const play = "system-images/android-37.0/google_apis_playstore/x86_64/"
	lab := p.UnityRefreshLab()
	if makeInstance(aosp).VisibleOnHost() != lab || makeInstance(play).VisibleOnHost() == lab {
		t.Fatal("the two image variants must be isolated")
	}
	if !lab {
		if spec.ImageSysdir != play || spec.ConfigKeys["tag.id"] != "google_apis_playstore" {
			t.Fatal("Play defaults changed")
		}
		return
	}
	if spec.ImageSysdir != aosp || spec.ConfigKeys["tag.id"] != "default" ||
		spec.ConfigKeys["PlayStore.enabled"] != "no" || spec.ConfigKeys["modavd.experimental.unityRefresh"] != "1" {
		t.Fatal("lab image metadata not applied to new instances")
	}
	for key, bad := range map[string]string{"target": "android-34", "abi.type": "arm64-v8a",
		"tag.id": "google_apis_playstore", "PlayStore.enabled": "yes", "modavd.experimental.unityRefresh": "",
		"trampoline.force_version": "10", "image.sysdir.1": "system-images/android-37.0/google_apis/x86_64/"} {
		inst := makeInstance(aosp)
		inst.Config.Set(key, bad)
		if inst.VisibleOnHost() {
			t.Fatalf("accepted incorrect %s", key)
		}
	}
}

func TestUnityRefreshModeRoundTrip(t *testing.T) {
	r, err := root.New(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	spec, ok := engine.For(engine.Next)
	if !ok {
		t.Fatal("missing Next")
	}
	if err := os.MkdirAll(filepath.Join(r.RuntimeSDK(), spec.ImageSysdir), 0700); err != nil {
		t.Fatal(err)
	}
	in, err := Create(r, 8, CreateOptions{Engine: engine.Next, MemoryMB: 4096, CPU: 4,
		DataPartitionGB: 16, FPS: 120, Resolution: 720})
	if err != nil {
		t.Fatal(err)
	}
	isLab := root.CurrentPlatform().UnityRefreshLab()
	if on := in.FixedCPUPerformance(); (on != nil) != isLab || (on != nil && *on) {
		t.Fatal("unexpected default CPU policy")
	}
	for _, value := range []bool{true, false} {
		requested := 144
		result, err := Update(r, 8, UpdateOptions{FixedCPUPerformance: &value, FPS: &requested})
		if !isLab {
			if err == nil {
				t.Fatal("accepted setting on non-lab image")
			}
		} else if err != nil || result["fixed_cpu_performance"] != value {
			t.Fatalf("save CPU policy: %v, %v", result, err)
		}
		got, err := Get(r, 8)
		if err != nil {
			t.Fatal(err)
		}
		if isLab {
			if saved := got.FixedCPUPerformance(); saved == nil || *saved != value || got.FPS() != requested {
				t.Fatal("CPU policy or display settings lost")
			}
		} else if got.FPS() != 120 || got.FixedCPUPerformance() != nil {
			t.Fatal("invalid update modified instance")
		}
	}
	if isLab {
		reset := 120
		if _, err := Update(r, 8, UpdateOptions{FPS: &reset}); err != nil {
			t.Fatal(err)
		}
	}
	mode := in.UnityRefreshMode()
	if isLab != (mode != nil) || mode != nil && *mode != 1 {
		t.Fatal("incorrect default")
	}
	valid := []int{2, 0, 1}
	invalid := []int{-1, 3, 500}
	if !isLab {
		invalid = append(invalid, valid...)
		valid = nil
	}
	fps := 144
	for _, value := range invalid {
		if _, err := Update(r, 8, UpdateOptions{UnityRefresh: &value, FPS: &fps}); err == nil {
			t.Fatalf("accepted %d", value)
		}
		got, err := Get(r, 8)
		if err != nil || got.FPS() != 120 {
			t.Fatal("invalid settings changed the refresh rate")
		}
	}
	for _, value := range valid {
		result, err := Update(r, 8, UpdateOptions{UnityRefresh: &value, FPS: &fps})
		if err != nil || result["unity_refresh"] != value || result["fps"] != fps {
			t.Fatalf("mode %d, %v: %v", value, result, err)
		}
		got, err := Get(r, 8)
		if err != nil || got.FPS() != fps || got.UnityRefreshMode() == nil || *got.UnityRefreshMode() != value || !got.VisibleOnHost() {
			t.Fatal("mode or panel lost")
		}
		fps = 120
		if _, err = Update(r, 8, UpdateOptions{FPS: &fps}); err != nil {
			t.Fatal(err)
		}
		got, err = Get(r, 8)
		if err != nil || got.FPS() != 120 || got.UnityRefreshMode() == nil || *got.UnityRefreshMode() != value {
			t.Fatal("changing only the panel changed mode")
		}
		for _, bad := range []string{"", "bad", "02", "-1", "3"} {
			got.Config.Set(unityModeKey, bad)
			if mode := got.UnityRefreshMode(); mode == nil || *mode != 0 {
				t.Fatalf("malformed setting %q must stay off", bad)
			}
		}
	}
}
