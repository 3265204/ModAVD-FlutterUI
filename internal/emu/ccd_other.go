//go:build !linux || !amd64

package emu

import "modavd/internal/host"

const ccdSupported = false

func ccdOptions() []CCDGroup                             { return nil }
func (*Manager) ensureCCD(int, host.Process) bool        { return false }
func (*Manager) readCCD(int, *InstanceInfo) *CCDReadback { return nil }
func runCCDHelper([]string) int                          { return 2 }
