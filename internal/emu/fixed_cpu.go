package emu

import (
	"context"
	"strconv"
	"strings"
	"time"

	"modavd/internal/avd"
)

// The lab kernel exposes one dummy cpufreq policy per vCPU. Confirm the
// active governor and current bin without changing sysfs or the host.
const readCPUPolicies = `for p in /sys/devices/system/cpu/cpufreq/policy*; do
  cd "$p" || exit 1
  read -r driver < scaling_driver && read -r governor < scaling_governor &&
  read -r cur < scaling_cur_freq && read -r max < scaling_max_freq || exit 1
  echo "${p##*/} $driver $governor $cur $max"
done`

func fixedCPUsActive(out string, n int) bool {
	lines := strings.Split(strings.TrimSpace(out), "\n")
	if n < 1 || len(lines) != n {
		return false
	}
	seen := make(map[int]bool)
	for _, line := range lines {
		fields := strings.Fields(line)
		if len(fields) != 5 || fields[1] != "dummy" || fields[2] != "performance" || fields[3] != "2" || fields[4] != "2" {
			return false
		}
		id, ok := strings.CutPrefix(fields[0], "policy")
		cpu, err := strconv.Atoi(id)
		if !ok || err != nil || cpu < 0 || cpu >= n || seen[cpu] {
			return false
		}
		seen[cpu] = true
	}
	return true
}

func (m *Manager) checkFixedCPUPerformance(ctx context.Context, in *avd.Instance) {
	if on := in.FixedCPUPerformance(); on == nil || !*on {
		return
	}
	n, _ := in.CPU()
	r := m.shell(ctx, in.Index, readCPUPolicies, 3*time.Second)
	if r.Code != 0 || !fixedCPUsActive(r.Out, n) {
		m.Log.Warnf("实例 %d：未能确认所有虚拟 CPU 都处于最高档，请检查镜像的调频策略", in.Index)
	}
}
