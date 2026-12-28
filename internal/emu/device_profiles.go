package emu

import (
	"context"
	"slices"
	"strings"

	"modavd/internal/avd"
	"modavd/internal/engine"
	"modavd/internal/errs"
)

type DeviceOptions struct {
	HardwarePresets  map[string]avd.DeviceNames `json:"hardware_presets,omitempty"`
	DeviceProfiles   []avd.DeviceProfile        `json:"device_profiles"`
	OpenGLAvailable  bool                       `json:"opengl_available,omitempty"`
	ProfileAvailable bool                       `json:"profile_available"`
}

func (m *Manager) DeviceOptions(_ context.Context, i int) (*DeviceOptions, error) {
	in, err := m.instance(i)
	if err != nil {
		return nil, err
	}
	if in.Engine != engine.Next {
		return nil, errs.New(errs.Unsupported, "机型预设仅适用于新引擎")
	}
	profiles, openGL := m.deviceAvailability(in)
	opts := &DeviceOptions{DeviceProfiles: avd.DeviceProfiles(), ProfileAvailable: profiles, OpenGLAvailable: openGL}
	if avd.DeviceNamesSupported(in.Engine) {
		opts.HardwarePresets = avd.DeviceNamePresets()
	}
	return opts, nil
}

// Check the cold boot before reporting success. A later configuration
// change must never switch the driver of an already running guest.
func (m *Manager) checkGraphicsBackend(ctx context.Context, in *avd.Instance) {
	mode := in.GraphicsBackend()
	var driver string
	switch mode {
	case avd.GraphicsOpenGL:
		driver = "emulation"
	case avd.GraphicsVulkan:
		driver = "angle"
	default:
		return
	}
	r := m.shell(ctx, in.Index, "getprop ro.hardware.egl; getprop persist.graphics.egl", 0)
	fields := strings.Fields(r.Out)
	if r.Code != 0 || len(fields) == 0 || fields[len(fields)-1] != driver {
		m.Log.Warnf("实例 %d 未确认图形后端 %s，请检查镜像和组件后重新冷启动", in.Index, mode)
	}
}

// A successful module install does not imply its early boot hook ran.
func (m *Manager) checkBootModel(ctx context.Context, in *avd.Instance) {
	p, ok := avd.LookupDeviceProfile(in.DeviceProfile())
	if !ok {
		return
	}
	if !m.bootModelMatches(ctx, in, p) {
		m.Log.Warnf("实例 %d：Android 未应用所选机型 %s，请检查 KernelSU 或恢复默认后冷启动", in.Index, p.ID)
	}
}

// missingBootName is the property of the first set name that the guest does not report, "" when it has all of them.
func (m *Manager) missingBootName(ctx context.Context, in *avd.Instance) string {
	for _, field := range in.BootDeviceNames().Fields() {
		if field.Value == nil {
			continue
		}
		r := m.shell(ctx, in.Index, "getprop "+field.Property, 0)
		if r.Code != 0 || strings.TrimSpace(r.Out) != *field.Value {
			return field.Property
		}
	}
	return ""
}

func (m *Manager) bootModelMatches(ctx context.Context, in *avd.Instance, p avd.DeviceProfile) bool {
	r := m.shell(ctx, in.Index, "getprop ro.product.manufacturer; getprop ro.product.brand; getprop ro.product.model", 0)
	lines := strings.Split(strings.TrimSpace(strings.ReplaceAll(r.Out, "\r", "")), "\n")
	return r.Code == 0 && slices.Equal(lines, []string{p.Manufacturer, p.Brand, p.Model})
}
