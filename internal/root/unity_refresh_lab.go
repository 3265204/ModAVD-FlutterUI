//go:build linux && amd64 && modavd_unity_lab

package root

import "os"

// A separate development binary must be explicitly opted into the private lab.
// Keep the platform fixed for its lifetime, just like engine.hostPlatform.
var labRequested = os.Getenv("MODAVD_UNITY_LAB") == "1"

func unityRefreshEnabled() bool { return labRequested }
