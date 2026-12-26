package emu

import (
	"os"
	"path/filepath"
	"slices"

	"modavd/internal/avd"
	"modavd/internal/errs"
	"modavd/internal/root"
)

// The lab's optional build flag binds a locally generated boot image to this
// binary. No paths, modules or digests are accepted from the instance/API.
// Unconfigured builds keep the original governor-only feature.
var virtualCPURamdiskSHA256 string

const (
	virtualCPUKernelSHA256 = "b044f78db74915d62f87d70824538e6061c923883c808af88b905af41cee12be"
	virtualCPUStockSHA256  = "6cf2a1e65c1febbda9e627997f73e89481d085456fe2090daf4a1c826c742e0b"
)

func (m *Manager) virtualCPUArgs(in *avd.Instance, imageArgs []string) ([]string, error) {
	if on := in.FixedCPUPerformance(); on == nil || !*on || virtualCPURamdiskSHA256 == "" {
		return nil, nil
	}
	image := filepath.Join(m.Root.RuntimeSDK(), root.CurrentPlatform().SystemImageDir)
	if i := slices.Index(imageArgs, "-sysdir"); i >= 0 && i+1 < len(imageArgs) {
		image = imageArgs[i+1]
	}
	return verifiedCPUImage(m.Root.Dir, image, virtualCPUKernelSHA256, virtualCPUStockSHA256, virtualCPURamdiskSHA256)
}

func verifiedCPUImage(base, image, kernelSHA, stockSHA, bootSHA string) ([]string, error) {
	dir := filepath.Join(base, "virtual-cpu")
	boot := filepath.Join(dir, "ramdisk.img")
	st, err := os.Lstat(dir)
	if err != nil || !st.IsDir() ||
		!labFile(filepath.Join(image, "kernel-ranchu"), kernelSHA, true) ||
		!labFile(filepath.Join(image, "ramdisk.img"), stockSHA, true) ||
		!labFile(boot, bootSHA, true) {
		return nil, errs.New(errs.NotReady, "虚拟 CPU 启动文件缺失或与内核不匹配，请关闭“固定 CPU 最高档”或恢复配套文件")
	}
	return []string{"-ramdisk", boot}, nil
}
