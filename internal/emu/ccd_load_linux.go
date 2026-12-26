//go:build linux && amd64 && modavd_unity_lab

package emu

import (
	"math"
	"os"
	"strconv"
	"strings"
	"time"
)

type cpuUsage struct{ total, idle uint64 }
type ccdSample struct {
	at    time.Time
	run   int64
	ticks map[int]cpuUsage
}

// guest and guest_nice are already included in user and nice. Treat
// iowait like idle for scheduling; none of those ticks occupied the core.
func ccdTicks(raw string) map[int]cpuUsage {
	out := map[int]cpuUsage{}
	for line := range strings.Lines(raw) {
		if !strings.HasPrefix(line, "cpu") {
			continue
		}
		f := strings.Fields(line)
		if f[0] == "cpu" {
			continue
		}
		id, err := strconv.Atoi(f[0][3:])
		if err != nil || id < 0 || len(f) < 9 {
			return nil
		}
		if _, ok := out[id]; ok {
			return nil
		}
		var u cpuUsage
		for idx, v := range f[1:9] {
			n, e := strconv.ParseUint(v, 10, 64)
			if e != nil || n > math.MaxUint64-u.total {
				return nil
			}
			u.total += n
			if idx == 3 || idx == 4 {
				u.idle += n
			}
		}
		out[id] = u
	}
	return out
}

func readCCDSample(w []frameWorker) (ccdSample, bool) {
	b, err := os.ReadFile("/proc/stat")
	if err != nil {
		return ccdSample{}, false
	}
	s := ccdSample{at: time.Now(), ticks: ccdTicks(string(b))}
	for i := range w {
		if !w[i].read() {
			return ccdSample{}, false
		}
		s.run += w[i].running
	}
	return s, len(s.ticks) > 0
}

func ccdLoads(groups []ccdNode, old, now ccdSample, active int) map[int]float64 {
	elapsed := now.at.Sub(old.at)
	if elapsed < 200*time.Millisecond || elapsed > 6*time.Second || now.run < old.run {
		return nil
	}
	out := map[int]float64{}
	for _, g := range groups {
		var total, idle uint64
		for i := 0; i < 1024; i++ {
			if !g.set.IsSet(i) {
				continue
			}
			a, ok := old.ticks[i]
			b, present := now.ticks[i]
			if !ok || !present || b.total <= a.total || b.idle < a.idle || b.total-a.total < b.idle-a.idle {
				return nil
			}
			total += b.total - a.total
			idle += b.idle - a.idle
		}
		if total == 0 {
			return nil
		}
		load := float64(total-idle) / float64(total)
		if g.ID == active {
			// Once pinned, all vCPU execution since the last sample belongs
			// to this group. Do not count it as competing work.
			load -= float64(now.run-old.run) / float64(elapsed) / float64(g.set.Count())
		}
		out[g.ID] = max(0, load)
	}
	return out
}

type ccdChooser struct {
	challenger, streak int
	since              time.Time
}

// A busier sample must not move an entire VM's CPU working set. Require
// a 15 point gap for three consecutive two-second windows and at least
// 30 seconds on the current group. A manual change takes priority.
func (p *ccdChooser) choose(groups []ccdNode, mode string, current int, loads map[int]float64, now time.Time) int {
	if mode != "auto" {
		p.streak = 0
		for _, g := range groups {
			if strconv.Itoa(g.ID) == mode {
				return g.ID
			}
		}
		return -1
	}
	best := -1
	for _, g := range groups {
		v, ok := loads[g.ID]
		if !ok || v < 0 || v > 1 || math.IsNaN(v) {
			p.streak = 0
			return current
		}
		if best < 0 || v < loads[best] {
			best = g.ID
		}
	}
	if current < 0 {
		return best
	}
	if best < 0 || best == current || loads[current]-loads[best] < 0.15 {
		p.streak = 0
		return current
	}
	if p.challenger != best {
		p.challenger = best
		p.streak = 0
	}
	p.streak++
	if p.streak < 3 || now.Sub(p.since) < 30*time.Second {
		return current
	}
	p.streak = 0
	return best
}
