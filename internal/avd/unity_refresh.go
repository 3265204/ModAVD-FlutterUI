package avd

import "modavd/internal/root"

const unityModeKey = "modavd.experimental.unityRefreshMode"

// UnityRefreshMode is present only for the dedicated development image.
// Unknown values fail closed. Older lab instances default to panel mode.
func (in *Instance) UnityRefreshMode() *int {
	if !root.CurrentPlatform().UnityRefreshLab() || !in.VisibleOnHost() {
		return nil
	}
	mode := 0
	raw, present := in.Config.Get(unityModeKey)
	switch {
	case !present || raw == "1":
		mode = 1
	case raw == "2":
		mode = 2
	}
	return &mode
}
