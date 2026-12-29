//go:build linux && amd64

package emu

import (
	"modavd/internal/root"
	"strings"
	"testing"
)

func TestRuntimePerformanceSettings(t *testing.T) {
	m := bootTestManager(t)
	i := 2
	_, err := m.Create(t.Context(), CreateRequest{Index: &i, filesOnly: true})
	if err != nil {
		t.Fatal(err)
	}
	in, err := m.instance(i)
	if err != nil || in.OptimizeRuntime() {
		t.Fatal("should default off", err)
	}
	if !root.CurrentPlatform().UnityRefreshLab() {
		on := true
		if _, err := m.Update(t.Context(), i, UpdateRequest{RuntimePerformance: &on}); err == nil || in.RuntimePerformance() != nil {
			t.Fatal("non-lab should not expose this feature")
		}
		return
	}
	if in.RuntimePerformance() == nil {
		t.Fatal("missing option")
	}
	for _, v := range []string{"-1", "true", "1 -cpu host", "off", "0", "1"} {
		in.Config.Set("modavd.experimental.runtimePerformance", v)
		if in.OptimizeRuntime() != (v == "1") {
			t.Fatal("bad opt-in", v)
		}
	}
	in.Config.Set("PlayStore.enabled", "yes")
	if in.RuntimePerformance() != nil || in.OptimizeRuntime() {
		t.Fatal("Play image accepted lab setting")
	}
	for _, on := range []bool{true, false} {
		res, err := m.Update(t.Context(), i, UpdateRequest{RuntimePerformance: &on})
		if err != nil || len(res.Applied) != 1 || res.Applied["runtime_performance"] != on {
			t.Fatal("update", err)
		}
		fixed := true
		fps := 144
		res, err = m.Update(t.Context(), i, UpdateRequest{FPS: &fps, FixedCPUPerformance: &fixed})
		if err != nil {
			t.Fatal(err)
		}
		cfg := res.Instance.Config
		if cfg.RuntimePerformance == nil || *cfg.RuntimePerformance != on || cfg.FixedCPUPerformance == nil || !*cfg.FixedCPUPerformance || cfg.FPS != 144 {
			t.Fatal("unrelated settings changed")
		}
	}
}

func TestRuntimeGuestInstructions(t *testing.T) {
	flags := "other fma avx bmi1 avx2 bmi2\r\n"
	if !guestExtensionsActive(strings.Repeat(flags, 4), 4) {
		t.Fatal("expected verified flags")
	}
	for _, s := range []string{"fma", "avx ", "bmi1", "avx2", "bmi2"} {
		bad := flags + strings.Replace(flags, s, "missing", 1)
		if guestExtensionsActive(bad, 2) {
			t.Fatal("incomplete core", s)
		}
	}
	if guestExtensionsActive(flags, 2) || guestExtensionsActive("", 0) || guestExtensionsActive(flags+flags, 1) {
		t.Fatal("invalid CPU count")
	}
}
