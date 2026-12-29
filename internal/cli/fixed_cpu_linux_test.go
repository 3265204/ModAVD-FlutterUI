//go:build linux && amd64

package cli

import (
	"testing"

	"modavd/internal/errs"
	"modavd/internal/root"
)

func TestFixedCPUFlag(t *testing.T) {
	for _, s := range []string{"on", "off", "1", "performance", "on -append unsafe"} {
		inv, err := parseArgs([]string{"set", "8", "--fixed-cpu-performance", s})
		if !root.CurrentPlatform().UnityRefreshLab() {
			if err == nil {
				t.Fatal("non-lab CLI accepted lab option")
			}
			continue
		}
		if err != nil {
			t.Fatal(err)
		}
		req, err := buildUpdateRequest(inv)
		if s != "on" && s != "off" {
			if errs.CodeOf(err) != errs.InvalidArgument {
				t.Fatalf("unexpected result for %q: %v", s, err)
			}
		} else if err != nil || req.FixedCPUPerformance == nil || *req.FixedCPUPerformance != (s == "on") ||
			req.CPU != nil || req.FPS != nil || req.UnityRefresh != nil || req.DeviceProfile != nil {
			t.Fatalf("bad update for %q: %+v %v", s, req, err)
		}
	}
}

func TestRuntimePerformanceFlag(t *testing.T) {
	for _, s := range []string{"on", "off", "1", "performance", "on -append unsafe"} {
		inv, err := parseArgs([]string{"set", "8", "--runtime-performance", s})
		if !root.CurrentPlatform().UnityRefreshLab() {
			if err == nil {
				t.Fatal("non-lab CLI accepted lab option")
			}
			continue
		}
		if err != nil {
			t.Fatal(err)
		}
		req, err := buildUpdateRequest(inv)
		if s != "on" && s != "off" {
			if errs.CodeOf(err) != errs.InvalidArgument {
				t.Fatalf("unexpected result for %q: %v", s, err)
			}
		} else if err != nil || req.RuntimePerformance == nil || *req.RuntimePerformance != (s == "on") ||
			req.FixedCPUPerformance != nil || req.CPU != nil || req.FPS != nil || req.UnityRefresh != nil || req.DeviceProfile != nil {
			t.Fatalf("bad update for %q: %+v %v", s, req, err)
		}
	}
}

func TestCCDAffinityFlag(t *testing.T) {
	for _, s := range []string{"off", "auto", "0", "1"} {
		inv, err := parseArgs([]string{"set", "8", "--ccd-affinity", s})
		if !root.CurrentPlatform().UnityRefreshLab() {
			if err == nil {
				t.Fatal("non-lab accepted CCD")
			}
			continue
		}
		if err != nil {
			t.Fatal(err)
		}
		req, err := buildUpdateRequest(inv)
		if err != nil || req.CCDAffinity == nil || *req.CCDAffinity != s || req.RuntimePerformance != nil || req.CPU != nil {
			t.Fatal(s, err)
		}
	}
}

func TestGraphicsBackendFlag(t *testing.T) {
	for _, s := range []string{"opengl", "vulkan", "Vulkan", "vk", "vulkan --gpu host"} {
		inv, err := parseArgs([]string{"set", "8", "--graphics-backend", s})
		if !root.CurrentPlatform().UnityRefreshLab() {
			if err == nil {
				t.Fatal("non-lab accepted lab option")
			}
			continue
		}
		if err != nil {
			t.Fatal(err)
		}
		req, err := buildUpdateRequest(inv)
		if s == "vk" || s == "vulkan --gpu host" {
			if errs.CodeOf(err) != errs.InvalidArgument {
				t.Fatal(s, err)
			}
			continue
		}
		if s == "Vulkan" {
			s = "vulkan"
		}
		if err != nil || req.GraphicsBackend == nil || *req.GraphicsBackend != s || req.DeviceProfile != nil || req.FPS != nil {
			t.Fatal(req, err)
		}
	}
}
