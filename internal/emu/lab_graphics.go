package emu

import (
	"context"
	_ "embed"
	"encoding/json"
	"maps"
	"strings"

	"modavd/internal/avd"
	"modavd/internal/engine"
	"modavd/internal/errs"
)

// The named suggestions come from ModAVDManager #610 (d006ad45), plus
// the lab's iQOO 13. The default keeps the SDK SoC and native ANGLE names.
// The same catalog is used by the offline image generator. The API cannot
// supply properties, hardware names, driver paths or image hashes.
//
//go:embed lab_hardware.json
var labHardwareCatalog []byte

func labHardwareFor(id string) (map[string]string, bool) {
	var table map[string]map[string]string
	if json.Unmarshal(labHardwareCatalog, &table) != nil {
		return nil, false
	}
	names, ok := table[id]
	if !ok || names == nil {
		return nil, false
	}
	names["persist.graphics.egl"] = "angle"
	return names, true
}

func validLabGraphics(id string, vulkan bool, metadata map[string]string) bool {
	if !vulkan {
		return len(metadata) == 0
	}
	expected, ok := labHardwareFor(id)
	return ok && maps.Equal(metadata, expected)
}

// Validate the resulting pair, including simultaneous model/driver changes.
// Unrelated edits never change the selection or require a new package.
func (m *Manager) validateLabGraphics(in *avd.Instance, k engine.Kind, req UpdateRequest) error {
	if req.GraphicsBackend == nil && req.DeviceProfile == nil {
		return nil
	}
	if req.GraphicsBackend != nil && (k != engine.Next || in.GraphicsBackend() == nil || !avd.ValidGraphicsBackend(*req.GraphicsBackend)) {
		return errs.New(errs.InvalidArgument, "图形后端仅支持实验版的 OpenGL 或 Vulkan")
	}
	if !isImageLab(in) {
		return nil
	}
	vulkan := in.UsesANGLE()
	if req.GraphicsBackend != nil {
		vulkan = *req.GraphicsBackend == avd.GraphicsVulkan
	}
	if !vulkan {
		return nil
	}
	id := m.selectedDevice(in)
	if req.DeviceProfile != nil {
		id = *req.DeviceProfile
	}
	if _, ok := m.labImageFor(id, true, false); !ok {
		return errs.New(errs.NotReady, "此机型的 Vulkan 镜像缺失或校验失败，请切回 OpenGL")
	}
	return nil
}

// Check the live driver as well as the properties. ANGLE names alone do
// not show that the guest created an ANGLE context.
func (m *Manager) checkLabGraphics(ctx context.Context, in *avd.Instance) {
	if !isImageLab(in) || !in.UsesANGLE() {
		return
	}
	id := m.selectedDevice(in)
	names, ok := labHardwareFor(id)
	r := m.shell(ctx, in.Index, "getprop persist.graphics.egl; getprop ro.soc.manufacturer; getprop ro.soc.model; dumpsys SurfaceFlinger | grep -m1 '^GLES:'", 0)
	if !ok || r.Code != 0 || !labGraphicsMatch(names, r.Out) {
		m.Log.Warnf("实例 %d 的 Vulkan 图形后端或机型名称未通过核验，出现异常可切回 OpenGL", in.Index)
	}
}

func labGraphicsMatch(names map[string]string, output string) bool {
	fields := strings.Split(strings.TrimSpace(strings.ReplaceAll(output, "\r", "")), "\n")
	if len(fields) != 4 || fields[0] != "angle" || !strings.HasPrefix(fields[3], "GLES: ") || !strings.Contains(fields[3], "(ANGLE ") {
		return false
	}
	if len(names) == 1 {
		return true
	}
	return fields[1] == names["ro.soc.manufacturer"] && fields[2] == names["ro.soc.model"] &&
		strings.HasPrefix(fields[3], "GLES: "+names["debug.angle.gl_vendor"]+", "+names["debug.angle.gl_renderer"]+", ")
}
