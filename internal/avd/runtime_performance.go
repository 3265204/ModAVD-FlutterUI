package avd

const runtimePerformanceKey = "modavd.experimental.runtimePerformance"

// RuntimePerformance is independent of the guest governor and the refresh
// policy. Never opt an existing user into a different CPU model or swap cap.
func (in *Instance) RuntimePerformance() *bool {
	if in == nil || in.UnityRefreshMode() == nil {
		return nil
	}
	on := in.Config.Value(runtimePerformanceKey) == "1"
	return &on
}

func (in *Instance) OptimizeRuntime() bool {
	on := in.RuntimePerformance()
	return on != nil && *on
}
