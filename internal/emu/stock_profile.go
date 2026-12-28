package emu

import (
	"context"
	"os"
	"time"

	"modavd/internal/avd"
	"modavd/internal/emu/ksu"
	"modavd/internal/engine"
	"modavd/internal/errs"
	"modavd/internal/instsettings"
)

// A stock guest can load the verified GLES module when the user chooses
// OpenGL. Keep the independent, file-only opt-in for profiles and names.
func stockKernelSUAllowed(in *avd.Instance, settings instsettings.Settings) bool {
	return in.NextPlay() && in.Engine.Runtime().Setup == engine.SetupStock &&
		!settings.Unreadable() && !settings.Invalid(instsettings.KeyNextKernelSU) && settings.NextKernelSU == "on"
}

func stockProfileOptIn(in *avd.Instance, settings instsettings.Settings) bool {
	return stockKernelSUAllowed(in, settings) && settings.Source(instsettings.KeyNextKernelSU) == instsettings.File
}

type stockModules struct {
	profile, names, openGL bool
}

func (s stockModules) any() bool { return s.profile || s.names || s.openGL }

func selectStockModules(in *avd.Instance, settings instsettings.Settings) stockModules {
	var s stockModules
	if !stockKernelSUAllowed(in, settings) {
		return s
	}
	s.openGL = in.GraphicsBackend() == avd.GraphicsOpenGL
	if stockProfileOptIn(in, settings) {
		_, s.profile = avd.LookupDeviceProfile(in.DeviceProfile())
		s.names = in.BootDeviceNames().HasValues()
	}
	return s
}

// Verify the shared components once per device-options read or update.
func (m *Manager) deviceAvailability(in *avd.Instance) (profiles, openGL bool) {
	if in.Engine.Runtime().Setup != engine.SetupStock {
		return nextServicesAvailable(in), false
	}
	settings, _ := instsettings.Load(in.Dir, os.Getenv)
	if !stockKernelSUAllowed(in, settings) {
		return false, false
	}
	profiles = stockProfileOptIn(in, settings)
	openGL = in.GraphicsBackend() != ""
	if !profiles && !openGL {
		return false, false
	}
	p, dir, err := m.nextKernelSU()
	if err != nil {
		return false, false
	}
	for _, file := range p.Files {
		if !file.IsManager {
			if _, err := p.ReadVerified(dir, file.Name); err != nil {
				return false, false
			}
		}
	}
	return profiles, openGL
}

func (m *Manager) prepareStockModules(ctx context.Context, in *avd.Instance, modules stockModules) (bool, error) {
	profile, dir, err := m.nextKernelSU()
	if err != nil {
		return false, err
	}
	g := m.guestIO(ctx, in.Index)
	guest := ksu.GuestIO{Shell: g.shell, ADB: g.adb}
	selected, _ := avd.LookupDeviceProfile(in.DeviceProfile())
	// Stage all requested modules before the single cold restart.
	trace := ksuTraceOf(bootTiming(ctx))
	restart := false
	if modules.profile {
		restart, err = ksu.EnsureStockProfile(guest, profile, dir, trace, selected.ID)
	}
	if err == nil && modules.openGL {
		var staged bool
		staged, err = ksu.EnsureOpenGL(guest, profile, dir, trace)
		restart = restart || staged
	}
	if err == nil && modules.names {
		var staged bool
		staged, err = ksu.EnsureDeviceNames(guest, profile, dir, trace)
		restart = restart || staged
	}
	if err != nil {
		return false, errs.Wrap(errs.LaunchFailed, err, "新引擎 KernelSU 初始化失败："+err.Error())
	}
	if restart {
		return true, nil
	}
	if modules.names {
		if name := m.missingBootName(ctx, in); name != "" {
			return false, errs.Newf(errs.LaunchFailed, "实例 %d 未应用 CPU 或 GPU 名称（%s），请检查 KernelSU 和 ANGLE，或清空名称后冷启动", in.Index, name)
		}
	}
	if modules.profile && !m.bootModelMatches(ctx, in, selected) {
		return false, errs.Newf(errs.LaunchFailed, "实例 %d：Android 未应用所选机型 %s，请检查 KernelSU 或恢复默认后冷启动", in.Index, in.DeviceProfile())
	}
	return false, nil
}

const profileRestartReason = "linux-device-profile"

// The Preview launcher may still own the console briefly after QEMU exits.
// Allow it to finish. The regular launch preflight remains authoritative
// for errors and for ports still in use after this bounded grace period.
func waitProfilePorts(ctx context.Context, console int, busy func([]int) ([]int, error)) error {
	ports := []int{console, console + 1, console + 2}
	deadline := time.Now().Add(5 * time.Second)
	for time.Now().Before(deadline) {
		if err := ctxErr(ctx); err != nil {
			return err
		}
		occupied, err := busy(ports)
		if err != nil || len(occupied) == 0 {
			return err
		}
		if !sleepOrDone(ctx, 100*time.Millisecond) {
			return ctxErr(ctx)
		}
	}
	return nil
}
