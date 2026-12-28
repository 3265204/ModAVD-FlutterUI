package avd

import (
	"strings"

	"modavd/internal/errs"
	"modavd/internal/root"
)

// The backend selects the guest GLES driver. It is independent of the host
// GPU mode and does not change the API chosen by a native Vulkan app.
const (
	graphicsBackendKey = "modavd.graphicsBackend"
	GraphicsOpenGL     = "opengl"
	GraphicsVulkan     = "vulkan"
	OpenGLBootArg      = "modavd.graphics=opengl"
)

// An omitted value in the API means the instance does not support switching.
// Preserve the original boot for existing instances and unknown ini values.
func (in *Instance) GraphicsBackend() string {
	if !root.CurrentPlatform().Linux() || !in.NextPlay() || !strings.EqualFold(strings.TrimSpace(in.Config.Value("hw.gpu.mode")), "host") {
		return ""
	}
	if in.Config.Value(graphicsBackendKey) == GraphicsOpenGL {
		return GraphicsOpenGL
	}
	return GraphicsVulkan
}

func (in *Instance) ValidateGraphicsBackend(mode string) error {
	if in.GraphicsBackend() == "" {
		return errs.New(errs.Unsupported, "图形后端仅适用于使用硬件渲染的 Linux 新引擎 Google Play 实例")
	}
	switch mode {
	case GraphicsOpenGL, GraphicsVulkan:
		return nil
	}
	return errs.New(errs.InvalidArgument, "图形后端只能是 vulkan 或 opengl")
}

// ANGLE display names do not apply to the emulator GLES translator. Keep
// them in config.ini so a round trip through OpenGL preserves manual edits.
func (in *Instance) BootDeviceNames() DeviceNames {
	names := in.DeviceNames()
	if in.GraphicsBackend() == GraphicsOpenGL {
		names.GLVendor, names.GLRenderer = nil, nil
	}
	return names
}
