//go:build !linux || !amd64 || !modavd_unity_lab

package emu

import (
	"modavd/internal/avd"
	"modavd/internal/host"
)

func labCPUArgs(*avd.Instance) []string { return nil }

func setLabSwapGuard(*host.StartOptions, int) {}
func hasLabSwapGuard(uint32) bool             { return false }
