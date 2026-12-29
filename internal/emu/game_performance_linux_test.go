package emu

import (
	"testing"

	"modavd/internal/avd"
	"modavd/internal/engine"
)

func TestLinuxGamePerformanceCapability(t *testing.T) {
	for _, tc := range []struct {
		kind engine.Kind
		tag  string
		want bool
	}{
		{engine.Next, "google_apis_playstore", true},
		{engine.Next, "google_apis", false},
		{engine.Next, "default", false},
		{engine.Classic, "google_apis_playstore", false},
	} {
		in := &avd.Instance{Engine: tc.kind, Config: avd.NewIni()}
		in.Config.Set("image.sysdir.1", "system-images/android-37.0/"+tc.tag+"/x86_64/")
		if got := supportsGamePerformance(in); got != tc.want {
			t.Fatalf("%s %s = %t", tc.kind, tc.tag, got)
		}
	}
}
