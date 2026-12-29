package emu

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestFrameHostActivity(t *testing.T) {
	dir := t.TempDir()
	write := func(path, text string) {
		p := filepath.Join(dir, path)
		if err := os.MkdirAll(filepath.Dir(p), 0700); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(p, []byte(text+"\n"), 0600); err != nil {
			t.Fatal(err)
		}
	}
	task := func(path, name string, start, major, cpu int) {
		fields := strings.Fields(strings.Repeat("0 ", 40))
		fields[0] = "S"
		fields[9], fields[19], fields[36] = fmt.Sprint(major), fmt.Sprint(start), fmt.Sprint(cpu)
		write(path+"/stat", fmt.Sprintf("10 (%s) %s", name, strings.Join(fields, " ")))
	}
	task(".", "emulator ) name", 12, 2, 0)
	task("task/12", "other", 22, 0, 1)
	task("task/11", "CPU 0/KVM", 23, 0, 1)
	write("task/11/schedstat", "10 30 2")
	write("cpu1/cpufreq/scaling_cur_freq", "5400000")
	write("cpufreq/policy1/cpuinfo_max_freq", "5500000")
	write("cpufreq/policy1/scaling_max_freq", "5500000")
	const counter = "cpu1/thermal_throttle/core_throttle_count"
	write(counter, "0")
	w := frameWatcher{dir: dir, sys: dir, workers: frameWorkers(dir), prev: time.Now()}
	w.process, _ = readFrameTask(dir)
	if len(w.workers) != 1 || w.process.major != 2 {
		t.Fatal(w)
	}
	w.policy()
	write("cpufreq/policy1/scaling_max_freq", "4125000")
	write(counter, "1")
	w.policy()
	write("cpufreq/policy1/scaling_max_freq", "5500000")
	w.policy()
	if state := limits(w.policies); state.State != "transient" || state.Ratio != 750 || w.heat != "observed" {
		t.Fatal(state, w.heat)
	}
	for i := 1; i <= 12; i++ {
		write("task/11/schedstat", fmt.Sprintf("%d %d 8", 10+100000000*i, 30+25000000*i))
		w.sample(w.prev.Add(250 * time.Millisecond))
	}
	task(".", "emulator ) name", 12, 16, 0)
	a := w.finish()
	if a == nil || a.WaitPermille == nil || *a.WaitPermille != 200 || a.BusyMedian != 5400 || a.BusyP10 != 5400 || a.BusySamples != 12 || *a.MajorFaults != 14 {
		t.Fatalf("%+v", a)
	}
	// No running time or a move to a different core cannot supply an active clock.
	w.sample(w.prev.Add(250 * time.Millisecond))
	task("task/11", "CPU 0/KVM", 23, 0, 0)
	write("cpu0/cpufreq/scaling_cur_freq", "1200000")
	write("task/11/schedstat", "1400000010 300000030 9")
	w.sample(w.prev.Add(250 * time.Millisecond))
	if w.finish().BusySamples != 12 {
		t.Fatal("counted idle or migrated sample")
	}
	task("task/11", "CPU 0/KVM", 99, 0, 0)
	w.sample(w.prev.Add(250 * time.Millisecond))
	if a := w.finish(); a.BusySamples != 0 || a.WaitPermille != nil {
		t.Fatal("thread reused")
	}
	task(".", "emulator ) name", 55, 100, 0)
	if w.finish() != nil {
		t.Fatal("process reused")
	}
	var r FrameDiagnosis
	stop := startFrameWatcher(dir, dir)
	stop(&r)
	if r.Host.State != "open" || r.HostThermal != "unchanged" || r.Activity == nil {
		t.Fatal(r)
	}
}

func TestFrameMissingPolicyDoesNotBecomeOff(t *testing.T) {
	raw := fakeProbe(48)
	if parseFrameProbe(raw).PolicyIncomplete {
		t.Fatal("null peak means no preference")
	}
	for _, pair := range [][2]string{{"SAVER 0", "SAVER "}, {"SAVER 0", "SAVER null"}, {"PEAK null", "PEAK NaN"}, {"PEAK null\n", ""}, {"THERMAL 0\n", ""}} {
		got := parseFrameProbe(strings.Replace(raw, pair[0], pair[1], 1))
		if got == nil || !got.PolicyIncomplete {
			t.Error(pair, got)
		}
	}
}
