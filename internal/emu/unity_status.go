package emu

import (
	"context"
	"regexp"
	"strconv"
	"time"

	"modavd/internal/errs"
	"modavd/internal/root"
)

// UnityRefreshSample describes a recent interval of task presentation, never inferred game ticks.
// Zero means the metric was unavailable. No identifiers, task names or raw guest output cross the API.
type UnityRefreshSample struct {
	OnlineCPUs int          `json:"online_cpus,omitempty"`
	CCD        *CCDReadback `json:"ccd,omitempty"`
	Extensions *bool        `json:"cpu_extensions_verified,omitempty"`
	Guard      *bool        `json:"swap_guard_verified,omitempty"`
	Phase      string       `json:"phase"`
	Mode       int          `json:"mode"`
	Held       bool         `json:"held"`
	Panel      int          `json:"panel_mhz,omitempty"`
	Task       int          `json:"task_mfps,omitempty"`
	Baseline   int          `json:"baseline_mfps,omitempty"`
	Trial      int          `json:"trial_mfps,omitempty"`
}

var unityStatusFormat = regexp.MustCompile(`(?m)^Broadcast completed: result=0, data="phase=(STARTING|OFF|STANDBY|IDLE|SUSPENDED|FIXED|BASELINE|TRIAL|KEEP|FALLBACK|UNKNOWN) mode=([012]) held=([01]) panel_mhz=([0-9]{1,6}) baseline_mfps=([0-9]{1,6}) trial_mfps=([0-9]{1,6}) task_mfps=([0-9]{1,6}) age_ms=(-1|[0-9]{1,15})"\r?$`)

var onlineCPUFormat = regexp.MustCompile(`(?m)^modavd_online_cpus=([1-9][0-9]?)\r?$`)

func parseUnityStatus(output string) *UnityRefreshSample {
	rows := unityStatusFormat.FindAllStringSubmatch(output, 2)
	if len(rows) != 1 {
		return nil
	}
	v := rows[0]
	integer := func(i int) int { n, _ := strconv.Atoi(v[i]); return n }
	s := &UnityRefreshSample{Phase: v[1], Mode: integer(2), Held: v[3] == "1", Panel: integer(4), Baseline: integer(5), Trial: integer(6)}
	if counts := onlineCPUFormat.FindAllStringSubmatch(output, 2); len(counts) == 1 {
		if n, _ := strconv.Atoi(counts[0][1]); n <= 32 {
			s.OnlineCPUs = n
		}
	}
	age, _ := strconv.ParseInt(v[8], 10, 64)
	if age >= 0 && age <= 3000 {
		s.Task = integer(7)
	}
	if s.Panel > 500100 || s.Task*10 > s.Panel*11 || s.Baseline*10 > s.Panel*11 || s.Trial*10 > s.Panel*11 {
		return nil
	}
	switch s.Phase {
	case "STARTING", "OFF", "STANDBY", "IDLE", "SUSPENDED":
		s.Task, s.Baseline, s.Trial = 0, 0, 0
	}
	return s
}

func (m *Manager) ReadUnityRefresh(ctx context.Context, i int) (*UnityRefreshSample, error) {
	if !root.CurrentPlatform().UnityRefreshLab() {
		return nil, errs.New(errs.Unsupported, "Unity 刷新设置仅适用于独立 AOSP 实验镜像")
	}
	info, err := m.Info(ctx, i)
	if err != nil {
		return nil, err
	}
	if info.Config.UnityRefresh == nil || !info.Running || !info.Booted {
		return nil, errs.New(errs.NotReady, "请先启动配套的 AOSP 实验实例")
	}
	const query = "am broadcast --user 0 -a org.modavd.unityrefresh.STATUS -n org.modavd.unityrefresh/.StatusReceiver" +
		" && echo modavd_online_cpus=$(grep -c '^processor[[:space:]]*:' /proc/cpuinfo)"
	result := m.shell(ctx, i, query, 4*time.Second)
	if result.Code == 0 {
		if sample := parseUnityStatus(result.Out); sample != nil {
			sample.CCD = m.readCCD(i, info)
			// These fields verify the running process, never the unsaved UI draft.
			if info.Config.RuntimePerformance != nil && info.PID > 1 {
				guarded := hasLabSwapGuard(uint32(info.PID))
				if *info.Config.RuntimePerformance || guarded {
					// A newly saved CPU count may still be pending a cold boot.
					running := sample.OnlineCPUs
					if running == 0 {
						running = info.Config.CPU
					}
					extended := m.verifyRuntimeInstructions(ctx, i, running)
					after, err := m.Info(ctx, i)
					if err != nil || !after.Booted || after.PID != info.PID || after.StartedAtMS != info.StartedAtMS {
						return nil, errs.New(errs.NotReady, "暂时无法读取前台任务帧率")
					}
					sample.Extensions, sample.Guard = &extended, &guarded
				}
			}
			return sample, nil
		}
	}
	return nil, errs.New(errs.NotReady, "暂时无法读取前台任务帧率")
}
