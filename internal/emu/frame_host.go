package emu

import (
	"math"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strconv"
	"strings"
	"time"
)

// HostActivity never infers thermal throttling from sampled MHz. An idle
// clock, a migrating vCPU and a virtual clock are not hardware limits.
type HostActivity struct {
	MajorFaults  *int64 `json:"major_faults,omitempty"`
	WaitPermille *int   `json:"wait_per_mille,omitempty"`
	BusyP10      int    `json:"busy_p10_mhz,omitempty"`
	BusyMedian   int    `json:"busy_median_mhz,omitempty"`
	BusySamples  int    `json:"busy_samples,omitempty"`
}

type frameTask struct {
	name         string
	start, major int64
	guest        int64
	cpu          int
}

func readFrameTask(dir string) (frameTask, bool) {
	b, err := os.ReadFile(filepath.Join(dir, "stat"))
	s := string(b)
	// comm can contain both spaces and parentheses.
	left, right := strings.IndexByte(s, '('), strings.LastIndexByte(s, ')')
	if err != nil || left < 1 || right <= left {
		return frameTask{}, false
	}
	f := strings.Fields(s[right+1:])
	if len(f) < 37 {
		return frameTask{}, false
	}
	major, e1 := strconv.ParseInt(f[9], 10, 64)
	start, e2 := strconv.ParseInt(f[19], 10, 64)
	cpu, e3 := strconv.ParseUint(f[36], 10, 16)
	// Field 43 (guest_time) advances only while executing a virtual CPU.
	// Some emulator builds leave every QEMU thread with the same comm.
	var guest int64
	if len(f) > 40 {
		if v, err := strconv.ParseInt(f[40], 10, 64); err == nil {
			guest = v
		}
	}
	return frameTask{name: s[left+1 : right], start: start, major: major, cpu: int(cpu), guest: guest}, e1 == nil && e2 == nil && e3 == nil && major >= 0 && start > 0
}

var frameVCPU = regexp.MustCompile(`^CPU ([0-9]+)/(KVM|TCG)$`)

type frameWorker struct {
	dir              string
	task             frameTask
	running, waiting int64
}

func (w *frameWorker) read() bool {
	b, err := os.ReadFile(filepath.Join(w.dir, "schedstat"))
	fields := strings.Fields(string(b))
	if err != nil || len(fields) != 3 {
		return false
	}
	run, e1 := strconv.ParseInt(fields[0], 10, 64)
	wait, e2 := strconv.ParseInt(fields[1], 10, 64)
	task, ok := readFrameTask(w.dir)
	if !ok || task.start != w.task.start || task.name != w.task.name || e1 != nil || e2 != nil || run < w.running || wait < w.waiting {
		return false
	}
	w.task, w.running, w.waiting = task, run, wait
	return true
}

func frameWorkers(dir string) []frameWorker {
	paths, _ := filepath.Glob(filepath.Join(dir, "task", "[0-9]*"))
	var workers []frameWorker
	ids := map[string]bool{}
	for _, p := range paths {
		t, ok := readFrameTask(p)
		if !ok {
			continue
		}
		m := frameVCPU.FindStringSubmatch(t.name)
		if m == nil {
			continue
		}
		w := frameWorker{dir: p, task: t}
		if ids[m[1]] || !w.read() {
			return nil
		}
		workers = append(workers, w)
		ids[m[1]] = true
	}
	if len(workers) == 0 {
		return unnamedKVMWorkers(dir)
	}
	for i := range workers {
		if !ids[strconv.Itoa(i)] {
			return nil
		}
	}
	return workers
}

type frameWatcher struct {
	dir, sys  string
	process   frameTask
	workers   []frameWorker
	prev      time.Time
	busy      []int
	run, wait int64
	policies  []policySample
	lastHost  hostClocks
	heat      string
}

func (w *frameWatcher) policy() {
	c := readClocks(w.sys)
	if len(w.policies) > 0 {
		state := hostThermal(w.lastHost, c)
		if w.heat != "observed" && (w.heat != "unknown" || state == "observed") {
			w.heat = state
		}
	}
	w.policies = append(w.policies, c.policy)
	w.lastHost = c
}

func (w *frameWatcher) sample(now time.Time) {
	elapsed := now.Sub(w.prev).Nanoseconds()
	w.prev = now
	for i, old := range w.workers {
		worker := &w.workers[i]
		if !worker.read() {
			w.workers = nil
			return
		}
		run, wait := worker.running-old.running, worker.waiting-old.waiting
		w.run += run
		w.wait += wait
		// Only sample the last CPU if both endpoints agree and the vCPU
		// actually ran for at least a quarter of the observation interval.
		if elapsed < 1e8 || elapsed > 1e9 || run < elapsed/4 || worker.task.cpu != old.task.cpu {
			continue
		}
		p := filepath.Join(w.sys, "cpu"+strconv.Itoa(worker.task.cpu), "cpufreq", "scaling_cur_freq")
		b, err := os.ReadFile(p)
		freq, e := strconv.Atoi(strings.TrimSpace(string(b)))
		if err == nil && e == nil && freq >= 1000 && freq <= 100000000 {
			w.busy = append(w.busy, (freq+500)/1000)
		}
	}
}

func (w *frameWatcher) finish() *HostActivity {
	p, ok := readFrameTask(w.dir)
	if !ok || w.process.start != p.start || w.process.name != p.name || p.major < w.process.major {
		return nil
	}
	faults := p.major - w.process.major
	a := &HostActivity{MajorFaults: &faults}
	if len(w.workers) > 0 && w.run >= 1e9 && w.wait > 0 {
		// Some kernels expose disabled scheduler stats as a constant zero.
		ratio := int(math.Round(1000 * float64(w.wait) / (float64(w.run) + float64(w.wait))))
		a.WaitPermille = &ratio
	}
	if n := len(w.busy); len(w.workers) > 0 && n >= 10 {
		slices.Sort(w.busy)
		a.BusyP10, a.BusyMedian, a.BusySamples = w.busy[(n-1)/10], w.busy[(n-1)/2], n
	}
	return a
}

// Take policy snapshots once per second and monitor only this instance's
// verified vCPUs. No scheduler trace, root or background monitor is required.
func startFrameWatcher(sys, dir string) func(*FrameDiagnosis) {
	w := frameWatcher{sys: sys, dir: dir}
	w.process, _ = readFrameTask(dir)
	w.workers = frameWorkers(dir)
	w.policy()
	w.prev = time.Now()
	stop, done := make(chan struct{}), make(chan struct{})
	go func() {
		defer close(done)
		ticker := time.NewTicker(250 * time.Millisecond)
		defer ticker.Stop()
		for n := 1; ; n++ {
			select {
			case <-ticker.C:
				w.sample(time.Now())
				if n%4 == 0 {
					w.policy()
				}
			case <-stop:
				w.sample(time.Now())
				w.policy()
				return
			}
		}
	}()
	return func(out *FrameDiagnosis) {
		close(stop)
		<-done
		out.Host = limits(w.policies)
		out.HostThermal = w.heat
		out.Activity = w.finish()
	}
}
