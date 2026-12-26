package emu

import (
	"context"
	"strings"
	"time"

	"modavd/internal/avd"
)

// This is the guest-visible result, independent of both the saved preference
// and the virtual frequency. Never infer instruction support from the model.
func guestExtensionsActive(output string, cores int) bool {
	rows := outputLines(output)
	if cores <= 0 || len(rows) != cores {
		return false
	}
	for _, r := range rows {
		need := map[string]bool{"avx": true, "avx2": true, "fma": true, "bmi1": true, "bmi2": true}
		for _, f := range strings.Fields(r) {
			delete(need, f)
		}
		if len(need) > 0 {
			return false
		}
	}
	return true
}

func (m *Manager) verifyRuntimeInstructions(ctx context.Context, i, cores int) bool {
	r := m.shell(ctx, i, "sed -n 's/^flags[[:space:]]*:[[:space:]]*//p' /proc/cpuinfo", 3*time.Second)
	return r.Code == 0 && guestExtensionsActive(r.Out, cores)
}

func (m *Manager) checkRuntimePerformance(ctx context.Context, in *avd.Instance) {
	if !in.OptimizeRuntime() {
		return
	}
	n, _ := in.CPU()
	if !m.verifyRuntimeInstructions(ctx, in.Index, n) {
		m.Log.Warnf("实例 %d 未确认所有虚拟核支持 FMA、AVX2、BMI1 和 BMI2，请核对主机与 KVM 能力", in.Index)
	}
}
