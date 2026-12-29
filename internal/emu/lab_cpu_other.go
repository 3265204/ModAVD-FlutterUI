//go:build !linux || !amd64 || !modavd_unity_lab

package emu

import "modavd/internal/avd"

func labCPUArgs(*avd.Instance) []string { return nil }
