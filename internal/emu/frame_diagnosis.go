package emu

import (
	"context"
	_ "embed"
	"math"
	"os"
	"path/filepath"
	"slices"
	"strconv"
	"strings"
	"time"

	"modavd/internal/errs"
	"modavd/internal/root"
)

//go:embed frame_probe.sh
var frameProbe string

// FrameDiagnosis exposes only counters. No layer names, raw shell output, process
// IDs or individual timestamps are returned or saved. Rates use milli-units.
type FrameDiagnosis struct {
	Panel            int           `json:"panel_mhz"`
	RenderMin        int           `json:"render_min_mhz,omitempty"`
	RenderMax        int           `json:"render_max_mhz,omitempty"`
	Thermal          int           `json:"thermal"` // -1 means unavailable
	Saver            bool          `json:"power_save"`
	Preference       bool          `json:"lower_peak"`
	Guest            LimitReading  `json:"guest"`
	Host             LimitReading  `json:"host"`
	Activity         *HostActivity `json:"host_activity,omitempty"`
	PolicyIncomplete bool          `json:"policy_incomplete,omitempty"`
	HostThermal      string        `json:"host_thermal"`
	WindowMs         int           `json:"window_ms"`
	Present          int           `json:"present_mfps"`
	P95Micros        int           `json:"p95_us"`
	Short            int           `json:"over_25_to_100ms"`
	Long             int           `json:"over_100ms"`
	Excluded         int           `json:"over_50ms"`
	Valid            int           `json:"kept_intervals"`
	ValidNS          int64         `json:"kept_ns"`
	Plateau          int           `json:"plateau_fps,omitempty"`
}

// LimitReading refers to limits, not instantaneous clock readings. The host can
// throttle below a configured maximum, even when the maximum stays unchanged.
type LimitReading struct {
	State   string `json:"state"` // unknown, open, limited, transient
	Ratio   int    `json:"min_per_mille,omitempty"`
	Virtual bool   `json:"virtual,omitempty"`
}

type cpuPolicy struct {
	current, ceiling, max int
	driver                string
}
type policySample map[string]cpuPolicy

func limits(samples []policySample) LimitReading {
	result := LimitReading{State: "unknown"}
	if len(samples) < 2 || len(samples[0]) == 0 {
		return result
	}
	complete := true
	hits := make(map[string]int)
	low := 1.0
	for _, s := range samples {
		if len(s) != len(samples[0]) {
			complete = false
		}
		for id, c := range s {
			if c.driver == "modavd-virtual" || c.driver == "dummy" {
				result.Virtual = true
			}
			first, found := samples[0][id]
			if !found || c.max <= 0 || c.max > 100000000 || c.ceiling <= 0 || c.ceiling > c.max || first.max != c.max || first.driver != c.driver {
				complete = false
				continue
			}
			// A low scaling_cur_freq may just mean idle. The upper-limit ratio
			// is independent of the instantaneous clock or nominal MHz.
			low = min(low, float64(c.ceiling)/float64(c.max))
			if c.ceiling < c.max {
				hits[id]++
			}
		}
	}
	if complete {
		result.State = "open"
		result.Ratio = 1000
	}
	if len(hits) > 0 {
		result.Ratio = max(1, int(math.Floor(1000*low)))
		result.State = "transient"
		for _, n := range hits {
			if n == len(samples) {
				result.State = "limited"
				break
			}
		}
	}
	return result
}

type hostClocks struct {
	policy    policySample
	throttles map[string]int64
}

func readClocks(dir string) hostClocks {
	out := hostClocks{make(policySample), make(map[string]int64)}
	read := func(p string) int64 {
		b, err := os.ReadFile(p)
		if err != nil {
			return -1
		}
		n, err := strconv.ParseInt(strings.TrimSpace(string(b)), 10, 64)
		if err != nil {
			return -1
		}
		return n
	}
	policies, _ := filepath.Glob(filepath.Join(dir, "cpufreq/policy[0-9]*"))
	for _, p := range policies {
		out.policy[filepath.Base(p)] = cpuPolicy{
			ceiling: int(read(filepath.Join(p, "scaling_max_freq"))),
			max:     int(read(filepath.Join(p, "cpuinfo_max_freq"))),
		}
	}
	paths, _ := filepath.Glob(filepath.Join(dir, "cpu[0-9]*/thermal_throttle/*_throttle_count"))
	for _, p := range paths {
		if n := read(p); n >= 0 {
			out.throttles[p] = n
		}
	}
	return out
}

func hostThermal(a, b hostClocks) string {
	all := len(a.throttles) > 0 && len(a.throttles) == len(b.throttles)
	for k, prev := range a.throttles {
		n, ok := b.throttles[k]
		if !ok || n < prev {
			all = false
			continue
		}
		if n > prev {
			return "observed"
		}
	}
	if all {
		return "unchanged"
	}
	return "unknown"
}

func (m *Manager) DiagnoseFrames(ctx context.Context, i int) (*FrameDiagnosis, error) {
	if !root.CurrentPlatform().UnityRefreshLab() {
		return nil, errs.New(errs.Unsupported, "Unity 刷新设置仅适用于独立 AOSP 实验镜像")
	}
	before, err := m.Info(ctx, i)
	if err != nil {
		return nil, err
	}
	if m.frameProbes == nil || before.Config.UnityRefresh == nil || !before.Running || !before.Booted || before.PID <= 0 || before.StartedAtMS <= 0 {
		return nil, errs.New(errs.NotReady, "请先启动配套的 AOSP 实验实例")
	}
	if _, busy := m.frameProbes.LoadOrStore(i, true); busy {
		return nil, errs.New(errs.Busy, "该实例正在诊断帧率，请稍后再试")
	}
	defer m.frameProbes.Delete(i)
	ctx, cancel := context.WithTimeout(ctx, 48*time.Second)
	defer cancel()
	// One bounded guest loop avoids starting a shell for each frame. The
	// script derives its poll rate from the active panel, not a pending edit.
	const sysCPU = "/sys/devices/system/cpu"
	finish := startFrameWatcher(sysCPU, filepath.Join("/proc", strconv.Itoa(before.PID)))
	r := m.guestIO(ctx, i).adb(43*time.Second, "shell", "-T", frameProbe)
	var host FrameDiagnosis
	finish(&host)
	if ctx.Err() != nil {
		return nil, ctx.Err()
	}
	fail := func() (*FrameDiagnosis, error) {
		return nil, errs.New(errs.NotReady, "帧率记录不完整，请保持同一个应用全屏并重试")
	}
	if r.Code != 0 {
		return fail()
	}
	result := parseFrameProbe(r.Out)
	if result == nil {
		return fail()
	}
	after, err := m.Info(ctx, i)
	if err != nil {
		return nil, err
	}
	if !after.Booted || !after.Running || after.PID != before.PID || after.StartedAtMS != before.StartedAtMS {
		return fail()
	}
	result.Host, result.HostThermal, result.Activity = host.Host, host.HostThermal, host.Activity
	return result, nil
}

func (r *FrameDiagnosis) intervals(points []int64, ms int) bool {
	// Discard the pre-window anchor. Bound missing time at the edges and
	// include the full elapsed time in the unfiltered presentation rate.
	if ms < 30000 || ms > 35000 || len(points) < 3 {
		return false
	}
	ns := points[len(points)-1] - points[0]
	if ns < 25e9 || ns > int64(ms+250)*1e6 || ns < int64(ms-1000)*1e6 {
		return false
	}
	r.WindowMs = ms
	r.Present = int(math.Round(float64(len(points)) * 1e6 / float64(ms)))
	if r.Present > r.Panel*11/10 {
		return false
	}
	gaps := make([]int64, 0, len(points)-1)
	bins := make([]int, int(ns/1e9))
	for n, t := range points[1:] {
		delta := t - points[n]
		if delta <= 0 {
			return false
		}
		gaps = append(gaps, delta)
		if delta > 100e6 {
			r.Long++
		} else if delta > 25e6 {
			r.Short++
		}
		if delta > 50e6 {
			r.Excluded++
		} else {
			r.Valid++
			r.ValidNS += delta
		}
		idx := (t - points[0] - 1) / 1e9
		if idx < int64(len(bins)) {
			bins[idx]++
		}
	}
	slices.Sort(gaps)
	r.P95Micros = int((gaps[(len(gaps)*95-1)/100] + 500) / 1000)
	slices.Sort(bins)
	center := bins[len(bins)/2]
	stable := 0
	for _, n := range bins {
		if absInt(n-center) <= max(2, center/20) {
			stable++
		}
	}
	if center >= 15 && center*1000 <= r.Panel*11/10 && stable*5 >= len(bins)*4 {
		r.Plateau = center
	}
	return true
}

func absInt(n int) int {
	if n < 0 {
		return -n
	}
	return n
}
