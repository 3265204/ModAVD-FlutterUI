//go:build linux && amd64

package emu

import (
	"strings"
	"testing"

	"modavd/internal/root"
)

func TestFixedCPUsActive(t *testing.T) {
	const v = "policy0 dummy performance 2 2 1\r\npolicy1 dummy performance 2 2 1\r\n"
	if !fixedCPUsActive(v, 2, false) || fixedCPUsActive(v, 3, false) || fixedCPUsActive("", 0, false) {
		t.Fatal("wrong CPU count")
	}
	for _, bad := range []string{"policy0 dummy performance 2 2 1", "policy1 real performance 2 2 1", "policy1 dummy schedutil 2 2 1", "policy1 dummy performance 1 2 1", "policy2 dummy performance 2 2 1", "policy1 dummy performance 1 1 1", "policy1", ""} {
		if fixedCPUsActive(strings.Replace(v, "policy1 dummy performance 2 2 1", bad, 1), 2, false) {
			t.Fatalf("incorrectly confirmed %q", bad)
		}
	}
}

func TestFixedCPUIndependentSettings(t *testing.T) {
	m := bootTestManager(t)
	i := 1
	if _, err := m.Create(t.Context(), CreateRequest{Index: &i, filesOnly: true}); err != nil {
		t.Fatal(err)
	}
	for _, value := range []bool{true, false} {
		res, err := m.Update(t.Context(), i, UpdateRequest{FixedCPUPerformance: &value})
		if !root.CurrentPlatform().UnityRefreshLab() {
			if err == nil {
				t.Fatal("non-lab update accepted")
			}
			continue
		}
		if err != nil || len(res.Applied) != 1 || res.Applied["fixed_cpu_performance"] != value {
			t.Fatalf("unexpected update: %+v %v", res, err)
		}
		fps := 144
		res, err = m.Update(t.Context(), i, UpdateRequest{FPS: &fps})
		if err != nil {
			t.Fatal(err)
		}
		cfg := res.Instance.Config
		if cfg.FixedCPUPerformance == nil || *cfg.FixedCPUPerformance != value || cfg.UnityRefresh == nil || *cfg.UnityRefresh != 1 {
			t.Fatal("unrelated update changed CPU or refresh mode")
		}
	}
}
