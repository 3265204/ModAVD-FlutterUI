//go:build linux && amd64

package emu

import (
	"crypto/sha256"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"

	"modavd/internal/avd"
	"modavd/internal/engine"
	"modavd/internal/root"
)

func TestVirtualCPUReadback(t *testing.T) {
	const row = "policy0 modavd-virtual performance 4499996 4499996 4499996"
	good := row + "\n" + strings.Replace(row, "policy0", "policy1", 1)
	if !fixedCPUsActive(good, 2, true) || fixedCPUsActive(good, 2, false) || fixedCPUsActive("policy0 dummy performance 2 2 1", 1, true) {
		t.Fatal("wrong driver accepted")
	}
	for _, bad := range []string{
		strings.Replace(good, "4499996", "4500000", 1),
		strings.ReplaceAll(good, "4499996", "2"),
		strings.ReplaceAll(good, "4499996", "12000000"),
		strings.Replace(good, "policy0", "policy1", 1),
		strings.Replace(good, "performance", "schedutil", 1),
		row + "\npolicy1 modavd-virtual performance 4000000 4000000 4000000",
		row + "\npolicy1 modavd-virtual performance 4499996 4499996 1",
	} {
		if fixedCPUsActive(bad, 2, true) {
			t.Fatal(bad)
		}
	}
}

func TestVirtualCPUInputs(t *testing.T) {
	dir := t.TempDir()
	image := filepath.Join(dir, "sdk")
	sub := filepath.Join(dir, "virtual-cpu")
	for _, p := range []string{image, sub} {
		if err := os.Mkdir(p, 0700); err != nil {
			t.Fatal(err)
		}
	}
	boot := filepath.Join(sub, "ramdisk.img")
	paths := []string{filepath.Join(image, "kernel-ranchu"), filepath.Join(image, "ramdisk.img"), boot}
	var sha []string
	write := func(p, content string) {
		t.Helper()
		if err := os.WriteFile(p, []byte(content), 0600); err != nil {
			t.Fatal(err)
		}
	}
	for _, p := range paths {
		write(p, p)
		sha = append(sha, fmt.Sprintf("%x", sha256.Sum256([]byte(p))))
	}
	get := func() ([]string, error) { return verifiedCPUImage(dir, image, sha[0], sha[1], sha[2]) }
	args, err := get()
	if err != nil || !slices.Equal(args, []string{"-ramdisk", boot}) {
		t.Fatalf("%v %v", args, err)
	}
	full := insertLauncherArgs([]string{"-gpu", "host", "-qemu", "-append", "cpufreq.default_governor=performance"}, args...)
	if !slices.Equal(full, []string{"-gpu", "host", "-ramdisk", boot, "-qemu", "-append", "cpufreq.default_governor=performance"}) {
		t.Fatal(full)
	}
	for _, p := range paths {
		write(p, "broken")
		if _, err := get(); err == nil {
			t.Fatalf("wrong hash accepted %s", p)
		}
		write(p, p)
	}
	if err := os.Rename(sub, sub+".moved"); err != nil {
		t.Fatal(err)
	}
	if _, err := get(); err == nil {
		t.Fatal("missing bundle accepted")
	}
	if err := os.Symlink(sub+".moved", sub); err != nil {
		t.Fatal(err)
	}
	if _, err := get(); err == nil {
		t.Fatal("symlink accepted")
	}
}

func TestVirtualCPUGate(t *testing.T) {
	cfg := avd.NewIni()
	for key, v := range map[string]string{"target": "android-37.0", "image.sysdir.1": "system-images/android-37.0/default/x86_64/", "abi.type": "x86_64", "PlayStore.enabled": "no", "tag.id": "default", "modavd.experimental.unityRefresh": "1"} {
		cfg.Set(key, v)
	}
	inst := &avd.Instance{Engine: engine.Next, Config: cfg}
	dir, err := root.New(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	m := Manager{Root: dir}
	for _, value := range []string{"0", "", "1"} {
		cfg.Set("modavd.experimental.fixedCpuPerformance", value)
		a, err := m.virtualCPUArgs(inst, nil)
		expectError := value == "1" && root.CurrentPlatform().UnityRefreshLab() && virtualCPURamdiskSHA256 != ""
		if (err != nil) != expectError || len(a) != 0 {
			t.Fatalf("bad gate %v %v", a, err)
		}
	}
}
