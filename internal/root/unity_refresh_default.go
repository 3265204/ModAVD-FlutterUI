//go:build !linux || !amd64 || !modavd_unity_lab

package root

func unityRefreshEnabled() bool { return false }
