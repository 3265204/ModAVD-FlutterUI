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
	"modavd/internal/kernelsu"
)

// Auto means stock on Linux, even when the optional files have been installed.
// Clear the profile and all four names to return to the original ramdisk.
func stockProfileOptIn(in *avd.Instance, settings instsettings.Settings) bool {
	return in.NextPlay() && in.Engine.Runtime().Setup == engine.SetupStock &&
		!settings.Unreadable() && !settings.Invalid(instsettings.KeyNextKernelSU) &&
		settings.Source(instsettings.KeyNextKernelSU) == instsettings.File && settings.NextKernelSU == "on"
}

func launchWithProfile(in *avd.Instance, settings instsettings.Settings) bool {
	if !stockProfileOptIn(in, settings) {
		return false
	}
	_, known := avd.LookupDeviceProfile(in.DeviceProfile())
	return known || in.DeviceNames().HasValues()
}

func (m *Manager) deviceProfilesAvailable(in *avd.Instance) bool {
	if in.Engine.Runtime().Setup != engine.SetupStock {
		return nextServicesAvailable(in)
	}
	settings, _ := instsettings.Load(in.Dir, os.Getenv)
	if !stockProfileOptIn(in, settings) {
		return false
	}
	p, dir, err := m.nextKernelSU()
	if err != nil {
		return false
	}
	for _, file := range p.Files {
		if !file.IsManager {
			if _, err := p.ReadVerified(dir, file.Name); err != nil {
				return false
			}
		}
	}
	return true
}

func (m *Manager) prepareStockProfile(ctx context.Context, in *avd.Instance) (bool, error) {
	profile, dir, err := m.nextKernelSU()
	if err != nil {
		return false, err
	}
	g := m.guestIO(ctx, in.Index)
	guest := ksu.GuestIO{Shell: g.shell, ADB: g.adb}
	selected, known := avd.LookupDeviceProfile(in.DeviceProfile())
	// Both modules can be pending at once. Apply them in one cold restart.
	restart := false
	for _, module := range []struct {
		enabled bool
		ensure  func(ksu.GuestIO, kernelsu.Profile, string, ksu.Trace) (bool, error)
	}{{known, ksu.EnsureStockProfile}, {in.DeviceNames().HasValues(), ksu.EnsureDeviceNames}} {
		if !module.enabled {
			continue
		}
		staged, err := module.ensure(guest, profile, dir, ksuTraceOf(bootTiming(ctx)))
		if err != nil {
			return false, errs.Wrap(errs.LaunchFailed, err, "新引擎 KernelSU 初始化失败："+err.Error())
		}
		restart = restart || staged
	}
	if restart {
		return true, nil
	}
	if name := m.missingBootName(ctx, in); name != "" {
		return false, errs.Newf(errs.LaunchFailed, "实例 %d 未应用 CPU 或 GPU 名称（%s），请检查 KernelSU 和 ANGLE，或清空名称后冷启动", in.Index, name)
	}
	if known && !m.bootModelMatches(ctx, in, selected) {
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
