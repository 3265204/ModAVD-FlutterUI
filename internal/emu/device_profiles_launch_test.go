package emu

import (
	"strings"
	"testing"
)

func TestNextDeviceProfileBootArgs(t *testing.T) {
	for _, profile := range []string{"pixel-11-pro", "galaxy-a08", "default", "pixel-8 extra"} {
		for _, disk := range []string{"", "mod.img"} {
			for _, play := range []bool{true, false} {
				args, err := nextLaunchArgs("mas_1", 23010, 4096, launchOptions{nextPlay: play, nextRamdisk: disk, nextDeviceProfile: profile, gpuMode: "host"})
				if err != nil {
					t.Fatal(err)
				}
				want := play && disk != "" && (profile == "pixel-11-pro" || profile == "galaxy-a08")
				if strings.Contains(strings.Join(args, " "), "modavd.model=") != want {
					t.Errorf("profile %q, ramdisk %q, play %t: %v", profile, disk, play, args)
				}
			}
		}
	}
}
