package ksu

import (
	"context"
	"errors"
	"os"

	"modavd/internal/avd"
	"modavd/internal/emu/contract"
	"modavd/internal/engine"
	"modavd/internal/errs"
	"modavd/internal/instsettings"
)

// Profiles and names still require explicit opt-in. Automatic KernelSU can
// load the verified translator and the explicitly selected OpenGL backend.
func StockProfileOptIn(in *avd.Instance, settings instsettings.Settings) bool {
	return StockKernelSUAllowed(in, settings) && settings.Source(instsettings.KeyNextKernelSU) == instsettings.File
}

func StockKernelSUAllowed(in *avd.Instance, settings instsettings.Settings) bool {
	return in.NextPlay() && in.Engine.Runtime().Setup == engine.SetupStock &&
		!settings.Unreadable() && !settings.Invalid(instsettings.KeyNextKernelSU) && settings.NextKernelSU == "on"
}

// StockModules is the set of optional modules selected for a Linux Next boot.
type StockModules struct {
	bundle                            *digitalisBundle
	autoDigitalis                     bool
	Restarted                         bool // this start has already used its setup restart
	Profile, Names, OpenGL, Digitalis bool
}

func (m StockModules) HasDeviceModules() bool { return m.Profile || m.Names || m.OpenGL }

func (m StockModules) Any() bool { return m.HasDeviceModules() || m.Digitalis }

func (m StockModules) DigitalisDigest() string {
	if m.bundle == nil {
		return ""
	}
	return m.bundle.Digest
}

// SelectStockModules selects candidates. PlanStockModules checks local files
// before either the ramdisk or the Digitalis boot argument can be used.
func SelectStockModules(in *avd.Instance, settings instsettings.Settings) StockModules {
	var m StockModules
	if !StockKernelSUAllowed(in, settings) {
		return m
	}
	m.OpenGL = in.GraphicsBackend() == avd.GraphicsOpenGL
	if StockProfileOptIn(in, settings) {
		m.Names = in.BootDeviceNames().HasValues()
		_, m.Profile = avd.LookupDeviceProfile(in.DeviceProfile())
	}
	abi := in.Config.Value("abi.type")
	if (abi == "" || abi == "x86_64") && in.NextBridge == "" &&
		!settings.Invalid(instsettings.KeyNextTranslator) && settings.NextTranslator == "digitalis" {
		m.Digitalis = true
		m.autoDigitalis = settings.Source(instsettings.KeyNextTranslator) == instsettings.Auto
	}
	return m
}

const DigitalisAdvice = "请检查 engine-next/digitalis 下的组件，或将 next_translator 改为 google 后冷启动"

// PlanStockModules drops an unavailable automatic translator without dropping
// another module or hiding its KernelSU errors.
func (s Service) PlanStockModules(in *avd.Instance, settings instsettings.Settings) (StockModules, string, error) {
	m := SelectStockModules(in, settings)
	if !m.Digitalis && settings.Source(instsettings.KeyNextTranslator) == instsettings.File && settings.NextTranslator == "digitalis" {
		s.Log.Warnf("实例 %d 未启用 Digitalis，请检查 Google Play 镜像和 KernelSU 设置", in.Index)
	}
	if m.Digitalis {
		if _, err := m.CheckDigitalis(s.Root); err != nil {
			if !m.autoDigitalis {
				return StockModules{}, "", errs.Wrap(errs.NotReady, err, "Digitalis 组件未通过校验："+err.Error()).WithAdvice(DigitalisAdvice)
			}
			if errors.Is(err, os.ErrNotExist) {
				s.Log.Infof("实例 %d 未安装完整的 Digitalis 组件，本次使用 Google 转译", in.Index)
			} else {
				s.Log.Warnf("实例 %d 本次使用 Google 转译：%v", in.Index, err)
			}
			m.Digitalis, m.autoDigitalis = false, false
		}
	}
	if !m.Any() {
		return m, "", nil
	}
	ramdisk, err := s.NextRamdisk()
	if err != nil && m.autoDigitalis && !m.HasDeviceModules() {
		s.Log.Warnf("实例 %d 本次使用 Google 转译：%v", in.Index, err)
		return StockModules{}, "", nil
	}
	return m, ramdisk, err
}

// PrepareStockDigitalis stages or verifies the translator on our own cold boot.
func (s Service) PrepareStockDigitalis(ctx context.Context, in *avd.Instance, modules StockModules) (string, error) {
	if err := contract.CtxErr(ctx); err != nil {
		return "", err
	}
	profile, dir, err := s.NextKernelSU()
	if err != nil {
		if modules.autoDigitalis && !modules.HasDeviceModules() {
			s.Log.Warnf("实例 %d 将重启并改用 Google 转译：%v", in.Index, err)
			return StockFallbackReason, nil
		}
		return "", err
	}
	s.warnCustomDigitalis(in.Index, modules.bundle)
	guest := s.linkerIO(ctx, in).GuestIO
	restart, err := modules.bundle.ensureDigitalis(guest, profile, dir, s.traceOf(ctx))
	if canceled := contract.CtxErr(ctx); canceled != nil {
		return "", canceled
	}
	if restart && modules.Restarted && modules.autoDigitalis {
		err = errors.New("重启后 Digitalis 模块仍未生效")
	}
	switch {
	case err != nil && modules.autoDigitalis:
		s.Log.Warnf("实例 %d 将重启并改用 Google 转译：%v", in.Index, err)
		return StockFallbackReason, nil
	case err != nil:
		return "", errs.Wrap(errs.LaunchFailed, err, "Digitalis 转译组件未能就绪："+err.Error()).WithAdvice(DigitalisAdvice)
	case restart:
		return DigitalisRestartReason, nil
	default:
		s.Log.Infof("实例 %d 已在 zygote64 中验证 Digitalis %s", in.Index, modules.bundle.Version)
		return "", nil
	}
}

const DigitalisRestartReason = "linux-digitalis"
const StockFallbackReason = "linux-digitalis-fallback"
