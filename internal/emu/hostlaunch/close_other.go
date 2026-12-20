//go:build !linux || !amd64

package hostlaunch

import "modavd/internal/host"

func enableWindowClose(host.Process, int, int) {}
