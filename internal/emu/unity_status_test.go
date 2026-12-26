package emu

import (
	"encoding/json"
	"fmt"
	"strings"
	"testing"
)

func TestParseUnityStatus(t *testing.T) {
	const s = "Broadcasting: Intent { ... }\n" + `Broadcast completed: result=0, data="phase=KEEP mode=2 held=1 panel_mhz=144000 baseline_mfps=48000 trial_mfps=72000 task_mfps=71991 age_ms=133"`
	x := parseUnityStatus(s + "\r\n")
	if x == nil || x.Mode != 2 || x.Phase != "KEEP" || !x.Held || x.Panel != 144000 || x.Task != 71991 || x.Baseline != 48000 || x.Trial != 72000 {
		t.Fatal(x)
	}
	for _, bad := range []string{s + "\n" + s, "", s + " extra", strings.Replace(s, "144000", "10000", 1), strings.Replace(s, "KEEP", "MISSING", 1), strings.Replace(s, "mode=2", "mode=8", 1), strings.Replace(s, "result=0", "result=1", 1)} {
		if parseUnityStatus(bad) != nil {
			t.Fatal("invalid sample accepted")
		}
	}
	for _, changed := range []string{strings.Replace(s, "age_ms=133", "age_ms=3001", 1), strings.Replace(s, "age_ms=133", "age_ms=-1", 1), strings.Replace(s, "KEEP", "IDLE", 1)} {
		v := parseUnityStatus(changed)
		if v == nil || v.Task != 0 {
			t.Fatal("stale sample")
		}
		b, err := json.Marshal(v)
		if err != nil || strings.Contains(string(b), "task_mfps") {
			t.Fatal("presented a missing sample as zero")
		}
	}
}

func TestParseUnityStatusBounds(t *testing.T) {
	const row = `Broadcast completed: result=0, data="phase=%s mode=2 held=1 panel_mhz=144000 baseline_mfps=48000 trial_mfps=72000 task_mfps=%d age_ms=%d"`
	for _, phase := range []string{"STARTING", "OFF", "STANDBY", "IDLE", "SUSPENDED"} {
		s := parseUnityStatus(fmt.Sprintf(row, phase, 72000, 1))
		if s == nil || s.Task != 0 || s.Baseline != 0 || s.Trial != 0 {
			t.Fatalf("%s leaked a stale rate", phase)
		}
	}
	for _, phase := range []string{"FIXED", "BASELINE", "TRIAL", "KEEP", "FALLBACK", "UNKNOWN"} {
		for _, age := range []int64{-1, 0, 2999, 3000, 3001, 999999999999999} {
			s := parseUnityStatus(fmt.Sprintf(row, phase, 72000, age))
			if s == nil || s.Baseline != 48000 || s.Trial != 72000 || (s.Task == 72000) != (age >= 0 && age <= 3000) {
				t.Fatalf("phase %s age %d: %+v", phase, age, s)
			}
		}
	}
	if parseUnityStatus(fmt.Sprintf(row, "FIXED", 158400, 1)) == nil || parseUnityStatus(fmt.Sprintf(row, "FIXED", 158401, 1)) != nil {
		t.Fatal("wrong limit at 110% of panel refresh")
	}
}
