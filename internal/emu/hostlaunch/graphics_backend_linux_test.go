package hostlaunch

import (
	"slices"
	"strings"
	"testing"

	"modavd/internal/avd"
)

func TestNextGraphicsArgs(t *testing.T) {
	for _, tc := range []struct {
		backend, disk, gpu string
		play, gl, vk       bool
	}{
		{"vulkan", "", "host", true, false, true},
		{"vulkan", "fixture.img", "host", true, false, true},
		{"opengl", "fixture.img", "host", true, true, false},
		{"opengl", "", "host", true, false, false},
		{"opengl", "fixture.img", "software", true, false, false},
		{"opengl", "fixture.img", "host", false, false, false},
		{"opengl,bad", "fixture.img", "host", true, false, false},
	} {
		args, err := NextArgs("mas_1", 23010, 4096, ArgsOptions{
			NextPlay: tc.play, NextRamdisk: tc.disk, GPUMode: tc.gpu, NextGraphicsBackend: tc.backend,
			NextDeviceProfile: "iqoo-13",
		})
		if err != nil {
			t.Fatal(err)
		}
		line := strings.Join(args, " ")
		if strings.Contains(line, avd.OpenGLBootArg) != tc.gl ||
			strings.Contains(line, nextRendererFeatures+";GuestVulkanOnly:disabled") != tc.gl ||
			slices.Contains(args, "GuestAngle,Vulkan") != tc.vk ||
			strings.Contains(line, "-GuestAngle") || strings.Contains(line, "bad") || strings.Count(line, "-renderer-features") != 1 {
			t.Fatalf("%+v: %v", tc, args)
		}
		if tc.play && tc.disk != "" {
			if i := slices.Index(args, "-append"); i < 0 || !strings.Contains(args[i+1], "modavd.model=iqoo-13") || strings.Contains(args[i+1], avd.OpenGLBootArg) != tc.gl {
				t.Fatalf("lost or misplaced boot arguments: %v", args)
			}
		}
	}
}
