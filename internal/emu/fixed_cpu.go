package emu

import (
	"context"
	"strconv"
	"strings"
	"time"

	"modavd/internal/avd"
)

// The SDK and the optional fixed-frequency driver both expose one policy per
// vCPU. Verify the requested backend and units, without changing guest sysfs.
const readCPUPolicies = `for p in /sys/devices/system/cpu/cpufreq/policy*; do
  cd "$p" || exit 1
  read -r driver < scaling_driver && read -r governor < scaling_governor &&
  read -r cur < scaling_cur_freq && read -r max < scaling_max_freq || exit 1
  read -r min < scaling_min_freq || exit 1
  echo "${p##*/} $driver $governor $cur $max $min"
done`

func fixedCPUsActive(out string, n int, virtual bool) bool {
	lines := strings.Split(strings.TrimSpace(out), "\n")
	if n < 1 || len(lines) != n {
		return false
	}
	seen := make(map[int]bool)
	var nominal string
	for _, line := range lines {
		fields := strings.Fields(line)
		if len(fields) != 6 || fields[2] != "performance" || fields[3] != fields[4] {
			return false
		}
		if virtual {
			khz, err := strconv.Atoi(fields[3])
			if err != nil || khz < 100000 || khz > 10000000 || fields[1] != "modavd-virtual" ||
				fields[3] != fields[5] || (nominal != "" && fields[3] != nominal) {
				return false
			}
			nominal = fields[3]
		} else if fields[1] != "dummy" || fields[3] != "2" {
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
	if r.Code != 0 || !fixedCPUsActive(r.Out, n, virtualCPURamdiskSHA256 != "") {
		m.Log.Warnf("实例 %d：未能确认所有虚拟 CPU 都处于最高档，请检查镜像的调频策略", in.Index)
	}
}
