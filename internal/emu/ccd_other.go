//go:build !linux || !amd64 || !modavd_unity_lab

package emu

import "modavd/internal/host"

func ccdOptions() []CCDGroup                             { return nil }
func unnamedKVMWorkers(string) []frameWorker             { return nil }
func (*Manager) ensureCCD(int, host.Process) bool        { return false }
func (*Manager) readCCD(int, *InstanceInfo) *CCDReadback { return nil }
func runCCDHelper([]string) int                          { return 2 }
