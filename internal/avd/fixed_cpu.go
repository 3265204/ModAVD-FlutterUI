package avd

import "modavd/internal/root"

const fixedCPUKey = "modavd.experimental.fixedCpuPerformance"

// FixedCPUPerformance is absent on other platforms and images. Only a saved
// opt-in can change the governor, even if config.ini was edited manually.
func (in *Instance) FixedCPUPerformance() *bool {
	if !root.CurrentPlatform().UnityRefreshLab() || !in.VisibleOnHost() {
		return nil
	}
	on := in.Config.Value(fixedCPUKey) == "1"
	return &on
}
