package hostlaunch

import (
	"strings"
	"testing"

	"modavd/internal/avd"
)

func TestNextDeviceProfileBootArgs(t *testing.T) {
	for _, profile := range []string{"pixel-11-pro", "galaxy-a08", "default", "pixel-8 extra"} {
		for _, disk := range []string{"", "mod.img"} {
			for _, play := range []bool{true, false} {
				args, err := NextArgs("mas_1", 23010, 4096, ArgsOptions{NextPlay: play, NextRamdisk: disk, NextDeviceProfile: profile, GPUMode: "host",
					NextDeviceNames: avd.DeviceNamePresets()["oneplus-15"],
				})
				if err != nil {
					t.Fatal(err)
				}
				cmd := strings.Join(args, " ")
				if strings.Contains(cmd, " modavd.gl_renderer=") != (play && disk != "") ||
					strings.Contains(cmd, "Adreno (TM)") || strings.Count(cmd, "-append") > 1 {
					t.Fatalf("bad device name arguments: %v", args)
				}
				want := play && disk != "" && (profile == "pixel-11-pro" || profile == "galaxy-a08")
				if strings.Contains(strings.Join(args, " "), "modavd.model=") != want {
					t.Errorf("profile %q, ramdisk %q, play %t: %v", profile, disk, play, args)
				}
			}
		}
	}
}
