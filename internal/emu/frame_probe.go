package emu

import (
	"math"
	"slices"
	"strconv"
	"strings"
)

type frameSnapshot struct {
	panel, render, thermal, peak int
	saver, incomplete            bool
	cpu                          policySample
}

func milliHz(v string) int {
	n, e := strconv.ParseFloat(v, 64)
	if e != nil || math.IsNaN(n) || n < 1 || n > 500.1 {
		return 0
	}
	return int(math.Round(1000 * n))
}

func parseSnapshot(lines []string) (frameSnapshot, bool) {
	s := frameSnapshot{thermal: -1, cpu: make(policySample)}
	seen := make(map[string]bool)
	for _, line := range lines {
		row := strings.Fields(line)
		if len(row) == 6 && row[0] == "CPU" {
			id, e0 := strconv.ParseUint(row[1], 10, 16)
			cur, e1 := strconv.ParseUint(row[2], 10, 30)
			cap, e2 := strconv.ParseUint(row[3], 10, 30)
			top, e3 := strconv.ParseUint(row[4], 10, 30)
			driver := row[5]
			if e0 != nil || e1 != nil || e2 != nil || e3 != nil || id > 4095 || (driver != "other" && driver != "modavd-virtual" && driver != "dummy") {
				return s, false
			}
			if _, dup := s.cpu[row[1]]; dup {
				return s, false
			}
			s.cpu[row[1]] = cpuPolicy{int(cur), int(cap), int(top), driver}
			continue
		}
		if len(row) < 1 || len(row) > 2 || seen[row[0]] {
			return s, false
		}
		seen[row[0]] = true
		v := ""
		if len(row) == 2 {
			v = row[1]
		}
		switch row[0] {
		case "PANEL":
			s.panel = milliHz(v)
		case "RENDER":
			s.render = milliHz(v)
		case "THERMAL":
			if len(v) != 1 || v[0] < '0' || v[0] > '6' {
				return s, false
			}
			s.thermal = int(v[0] - '0')
		case "PEAK":
			s.peak = milliHz(v)
			s.incomplete = s.incomplete || (v != "null" && s.peak == 0)
		case "SAVER":
			s.saver = v == "1"
			s.incomplete = s.incomplete || (v != "0" && v != "1")
		default:
			return s, false
		}
	}
	s.incomplete = s.incomplete || !seen["SAVER"] || !seen["PEAK"] || !seen["THERMAL"]
	return s, s.panel >= 14900
}

type timedFrames struct {
	points  []int64
	last    int64
	period  int64
	elapsed int
}

// SurfaceFlinger returns a rolling history. Require the previous final
// presentation in every new history. Unobserved gaps are not dropped frames.
func (h *timedFrames) poll(lines []string, snap frameSnapshot) bool {
	if len(lines) < 3 || len(lines) > 130 {
		return false
	}
	stamp, err := strconv.Atoi(strings.TrimPrefix(lines[0], "POLL "))
	if err != nil || stamp < 0 || stamp > 3500 || (h.last == 0 && stamp != 0) || (h.last != 0 && stamp <= h.elapsed) {
		return false
	}
	period, err := strconv.ParseInt(lines[1], 10, 64)
	if err != nil || period < 1900000 || period > 70000000 || (h.period != 0 && h.period != period) {
		return false
	}
	// The history period may follow the active render rate, even on a
	// fixed physical mode. Accept only independently observed rates.
	hz := int(1e12 / period)
	if absInt(hz-snap.panel) > 100 && absInt(hz-snap.render) > 100 {
		return false
	}
	h.period = period
	h.elapsed = stamp
	values := make([]int64, 0, 128)
	for _, line := range lines[2:] {
		fields := strings.Fields(line)
		if len(fields) != 3 {
			return false
		}
		for i, s := range fields {
			n, e := strconv.ParseInt(s, 10, 64)
			if e != nil || n < 0 {
				return false
			}
			if i == 1 && n > 0 && n < math.MaxInt64 {
				values = append(values, n)
			}
		}
	}
	if len(values) == 0 {
		return false
	}
	slices.Sort(values)
	if h.last != 0 {
		at, ok := slices.BinarySearch(values, h.last)
		if !ok {
			return false
		}
		for _, n := range values[at+1:] {
			if n > h.last {
				h.points = append(h.points, n)
				h.last = n
			}
		}
	} else {
		h.last = values[len(values)-1]
	}
	return true
}

func parseFrameProbe(text string) *FrameDiagnosis {
	if len(text) > 4<<20 {
		return nil
	}
	lines := strings.FieldsFunc(text, func(r rune) bool { return r == '\r' || r == '\n' })
	if len(lines) < 5 || lines[0] != "SNAP" || lines[len(lines)-2] != "END" || lines[len(lines)-1] != "DONE" {
		return nil
	}
	var clock timedFrames
	var snaps []frameSnapshot
	for n := 0; n < len(lines)-1; {
		next := n + 1
		if lines[n] == "SNAP" {
			if len(snaps) >= 3 || (len(snaps) == 1 && (clock.elapsed < 1400 || clock.elapsed > 1800)) || (len(snaps) == 2 && clock.elapsed < 3000) {
				return nil
			}
			for next < len(lines) && lines[next] != "END" {
				next++
			}
			if next == len(lines) {
				return nil
			}
			s, ok := parseSnapshot(lines[n+1 : next])
			if !ok || (len(snaps) > 0 && snaps[0].panel != s.panel) {
				return nil
			}
			snaps = append(snaps, s)
			n = next + 1
		} else if strings.HasPrefix(lines[n], "POLL ") && (len(snaps) == 1 || len(snaps) == 2) {
			for next < len(lines) && !strings.HasPrefix(lines[next], "POLL ") && lines[next] != "SNAP" {
				next++
			}
			if !clock.poll(lines[n:next], snaps[len(snaps)-1]) {
				return nil
			}
			n = next
		} else {
			return nil
		}
	}
	if len(snaps) != 3 {
		return nil
	}
	out := &FrameDiagnosis{Panel: snaps[0].panel, RenderMin: snaps[0].render, Thermal: -1}
	var cpus []policySample
	for _, s := range snaps {
		cpus = append(cpus, s.cpu)
		out.Thermal = max(out.Thermal, s.thermal)
		out.PolicyIncomplete = out.PolicyIncomplete || s.incomplete
		out.Saver = out.Saver || s.saver
		out.Preference = out.Preference || (s.peak > 0 && s.peak+500 < out.Panel)
		out.RenderMin = min(out.RenderMin, s.render)
		out.RenderMax = max(out.RenderMax, s.render)
	}
	if out.RenderMin == 0 {
		out.RenderMax = 0
	}
	out.Guest = limits(cpus)
	if !out.intervals(clock.points, clock.elapsed*10) {
		return nil
	}
	return out
}
