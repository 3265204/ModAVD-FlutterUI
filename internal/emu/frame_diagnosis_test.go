package emu

import (
	"fmt"
	"math"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func fakeProbe(fps int) string {
	var out strings.Builder
	snapshot := func() {
		fmt.Fprint(&out, "SNAP\nPANEL 144.00002\nRENDER 144.0\nTHERMAL 0\nSAVER 0\nPEAK null\nCPU 0 4499996 4499996 4499996 modavd-virtual\nEND\n")
	}
	snapshot()
	for i := 0; i <= 100; i++ {
		fmt.Fprintf(&out, "POLL %d\n6944444\n", i*30)
		count := i * fps * 30 / 100
		// Replace old history, including repeats, zero and a pending fence.
		start := max(0, count-80)
		for j := start; j <= count; j++ {
			fmt.Fprintf(&out, "0 %d 1\n", int64(j)*1000000000/int64(fps)+1)
		}
		fmt.Fprintf(&out, "0 %d 1\n0 0 0\n", int64(math.MaxInt64))
		if i == 49 {
			snapshot()
		}
	}
	snapshot()
	return out.String() + "DONE\n"
}

func TestFrameCapture(t *testing.T) {
	for _, rate := range []int{30, 45, 48, 60, 72, 90, 120, 144} {
		probe := fakeProbe(rate)
		got := parseFrameProbe(probe)
		if got == nil || got.Panel != 144000 || got.RenderMin != 144000 || got.Present != rate*1000 || got.Plateau != rate ||
			got.Valid != rate*30-1 || got.Excluded != 0 || got.Guest.State != "open" || !got.Guest.Virtual || got.Guest.Ratio != 1000 {
			t.Fatalf("rate %d: %+v", rate, got)
		}
	}
}

func TestFrameProbeRefusesLostAndMixedSamples(t *testing.T) {
	raw := fakeProbe(144)
	for _, pair := range [][2]string{
		{"DONE", ""}, {"PANEL 144.00002", "PANEL 120"}, {"6944444", "8333333"}, {"THERMAL 0", "THERMAL 999"},
		{"POLL 30\n", "POLL 0\n"}, {"POLL 0\n", "POLL 1\n"}, {"POLL 3000\n", "POLL 2999\n"},
		{"PANEL 144.00002", "PANEL NaN"}, {"SNAP\n", "SNAP\nPANEL 144\n"}, {"END\n", "bad\n"},
		{"CPU 0", "CPU oops"}, {"CPU 0", "CPU 0 0 0 0 dummy\nCPU 0"}, {"0 0 0", "0 0 0 0"}, {"SAVER 0", "private data"},
	} {
		changed := strings.Replace(raw, pair[0], pair[1], 1)
		if raw == changed || parseFrameProbe(changed) != nil {
			t.Error(pair)
		}
	}
	// Missing readout where the next ring lacks the last presentation.
	a := strings.Index(raw, "POLL 30\n")
	b := strings.Index(raw, "POLL 90\n")
	if parseFrameProbe(raw[:a]+raw[b:]) != nil {
		t.Fatal("accepted missing history")
	}
	if parseFrameProbe("") != nil || parseFrameProbe(strings.Repeat("x", 4<<20+1)) != nil {
		t.Fatal("accepted malformed data")
	}
}

func TestFrameHealthIndependentSignals(t *testing.T) {
	raw := fakeProbe(60)
	for from, to := range map[string]string{
		"RENDER 144.0": "RENDER 48.0", "PEAK null": "PEAK 60.0", "THERMAL 0": "THERMAL 3", "SAVER 0": "SAVER 1",
		"4499996 4499996 4499996 modavd-virtual": "1000 2000 4000 other",
	} {
		raw = strings.ReplaceAll(raw, from, to)
	}
	got := parseFrameProbe(raw)
	if got == nil || got.Thermal != 3 || !got.Saver || !got.Preference || got.Guest.State != "limited" || got.Guest.Ratio != 500 || got.RenderMax != 48000 {
		t.Fatalf("%+v", got)
	}
	raw = strings.ReplaceAll(raw, "THERMAL 3\n", "")
	raw = strings.ReplaceAll(raw, "CPU 0 1000 2000 4000 other\n", "")
	raw = strings.ReplaceAll(raw, "RENDER 48.0\n", "")
	got = parseFrameProbe(raw)
	if got == nil || got.Thermal != -1 || got.Guest.State != "unknown" || got.RenderMin != 0 || got.RenderMax != 0 {
		t.Fatalf("%+v", got)
	}
}

func TestFrameLimitEvidence(t *testing.T) {
	idle := policySample{"0": {1, 2, 2, "dummy"}}
	low := policySample{"0": {1, 1, 2, "dummy"}}
	for _, tc := range []struct {
		a, b  policySample
		state string
		ratio int
	}{
		{idle, idle, "open", 1000}, {low, idle, "transient", 500}, {low, low, "limited", 500},
		{idle, nil, "unknown", 0}, {nil, nil, "unknown", 0}, {idle, policySample{"0": {1, 0, 0, "dummy"}}, "unknown", 0},
		{idle, policySample{"0": {1, 3, 2, "dummy"}}, "unknown", 0}, {idle, policySample{"1": {1, 1, 2, "dummy"}}, "unknown", 0},
	} {
		r := limits([]policySample{tc.a, tc.b})
		if r.State != tc.state || r.Ratio != tc.ratio {
			t.Errorf("%+v -> %+v", tc, r)
		}
	}
}

func TestFrameCutoffs(t *testing.T) {
	var pts []int64
	for i := 0; i <= 3000; i++ {
		pts = append(pts, int64(i)*10000000)
	}
	for _, d := range []int64{50000000, 50000001, 100000000, 100000001} {
		pts = append(pts, pts[len(pts)-1]+d)
	}
	r := FrameDiagnosis{Panel: 144000}
	if !r.intervals(pts, 30300) || r.Excluded != 3 || r.Long != 1 || r.Short != 3 || r.Valid != 3001 || r.ValidNS != 30050000000 {
		t.Fatal(r)
	}
	if r.intervals(pts[:3], 30000) || r.intervals(pts, 24000) {
		t.Fatal("partial interval")
	}
}

func TestFrameHostThermalEvidence(t *testing.T) {
	dir := t.TempDir()
	write := func(path, value string) {
		p := filepath.Join(dir, path)
		if e := os.MkdirAll(filepath.Dir(p), 0700); e != nil {
			t.Fatal(e)
		}
		if e := os.WriteFile(p, []byte(value+"\n"), 0600); e != nil {
			t.Fatal(e)
		}
	}
	old := readClocks(dir)
	write("cpufreq/policy0/cpuinfo_max_freq", "5000000")
	write("cpufreq/policy0/scaling_max_freq", "4000000")
	const counter = "cpu2/thermal_throttle/core_throttle_count"
	write(counter, "8")
	before := readClocks(dir)
	write(counter, "9")
	after := readClocks(dir)
	if limits([]policySample{before.policy, after.policy}).Ratio != 800 || hostThermal(old, before) != "unknown" ||
		hostThermal(before, before) != "unchanged" || hostThermal(before, after) != "observed" || hostThermal(after, before) != "unknown" {
		t.Fatal("host counters")
	}
}

func TestFrameLowerRenderPeriod(t *testing.T) {
	raw := strings.ReplaceAll(fakeProbe(48), "RENDER 144.0", "RENDER 48.000004")
	for _, period := range []string{"6944444", "20833332"} {
		got := parseFrameProbe(strings.ReplaceAll(raw, "6944444", period))
		if got == nil || got.Present != 48000 || got.RenderMax != 48000 || got.Panel != 144000 {
			t.Fatal(period, got)
		}
	}
	if parseFrameProbe(strings.ReplaceAll(raw, "6944444", "16666667")) != nil {
		t.Fatal("accepted unrelated period")
	}
}

func TestFrameProbeCoordinatedAcrossManagerCopies(t *testing.T) {
	m := New(nil, nil)
	m.frameProbes.Store(3, true)
	other := m.withRuntime(nil)
	if _, busy := other.frameProbes.LoadOrStore(3, true); !busy {
		t.Fatal("same instance must share an in-flight check")
	}
	if _, busy := other.frameProbes.LoadOrStore(4, true); busy {
		t.Fatal("unrelated instance blocked")
	}
	other.frameProbes.Delete(3)
	if _, busy := m.frameProbes.Load(3); busy {
		t.Fatal("stale marker")
	}
}
