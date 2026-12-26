//go:build linux && amd64 && modavd_unity_lab

package emu

import (
	"os"

	"golang.org/x/sys/cpu"
	"modavd/internal/avd"
)

// Same CPU profile used by the Digitalis microbenchmarks. No host passthrough,
// arbitrary arguments, per-package decisions, or changes to the Android image.
const labCPUModel = "android64,+fma,+avx2,+bmi1,+bmi2"

func labCPUArgs(in *avd.Instance) []string {
	if in == nil || in.UnityRefreshMode() == nil {
		return nil
	}
	profile := os.Getenv("MODAVD_LAB_CPU")
	if profile == "" {
		profile = in.Config.Value("modavd.experimental.labCpu")
	}
	x := &cpu.X86
	return labCPUChoice(profile, x.HasAVX, x.HasAVX2, x.HasFMA, x.HasBMI1, x.HasBMI2)
}

func labCPUChoice(profile string, avx, avx2, fma, bmi1, bmi2 bool) []string {
	if profile != "fma-avx2" || !avx || !avx2 || !fma || !bmi1 || !bmi2 {
		return nil
	}
	return []string{"-cpu", labCPUModel}
}
