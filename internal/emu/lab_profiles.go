package emu

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"io"
	"os"
	"path/filepath"

	"modavd/internal/avd"
	"modavd/internal/errs"
	"modavd/internal/root"
)

// The lab SDK and its optional variants are local, verified development
// builds. The only input accepted from a client is a known device profile ID.
type labIdentity struct {
	Manufacturer string `json:"ro.product.manufacturer"`
	Brand        string `json:"ro.product.brand"`
	Model        string `json:"ro.product.model"`
}
type labBuild struct {
	Identity labIdentity `json:"lab_profile"`
	System   string      `json:"system_img_sha256"`
	Bridge   string      `json:"digitalis_sha256"`
	Verified bool        `json:"avb_verified"`
}
type labVariant struct {
	labBuild
	Hardware map[string]string `json:"hardware,omitempty"`
	ID       string            `json:"id"`
	Source   string            `json:"sdk_sha256"`
	Boot     string            `json:"boot_sha256"`
}

func labMetadata(path string, dst any) bool {
	st, err := os.Lstat(path)
	if err != nil || !st.Mode().IsRegular() || st.Size() > 8192 {
		return false
	}
	data, err := os.ReadFile(path)
	return err == nil && json.Unmarshal(data, dst) == nil
}
func validLabHash(s string) bool {
	_, err := hex.DecodeString(s)
	return len(s) == sha256.Size*2 && err == nil
}
func labFile(path, hash string, verify bool) bool {
	st, err := os.Lstat(path)
	if err != nil || !st.Mode().IsRegular() || st.Size() == 0 || !validLabHash(hash) {
		return false
	}
	if !verify {
		return true
	}
	f, err := os.Open(path)
	if err != nil {
		return false
	}
	defer f.Close()
	h := sha256.New()
	_, err = io.Copy(h, f)
	return err == nil && hex.EncodeToString(h.Sum(nil)) == hash
}
func isImageLab(in *avd.Instance) bool {
	return root.CurrentPlatform().UnityRefreshLab() && in.VisibleOnHost()
}
func (m *Manager) labSDK() (labBuild, bool) {
	var b labBuild
	ok := labMetadata(filepath.Join(m.Root.Dir, "unity-lab.json"), &b) && b.Verified && validLabHash(b.System) && validLabHash(b.Bridge)
	return b, ok
}
func identityFor(p avd.DeviceProfile) labIdentity {
	return labIdentity{p.Manufacturer, p.Brand, p.Model}
}

// Older instances have no saved choice. Display the SDK's actual identity
// without changing their settings or silently switching images on first launch.
func (m *Manager) selectedDevice(in *avd.Instance) string {
	if isImageLab(in) && !in.HasDeviceProfile() {
		if base, ok := m.labSDK(); ok {
			for _, p := range avd.DeviceProfiles() {
				if identityFor(p) == base.Identity {
					return p.ID
				}
			}
		}
	}
	return in.DeviceProfile()
}

// Avoid reading gigabytes when building the settings list. Before cold boot
// check the selected disk and its matching boot parameters as a pair.
func (m *Manager) labImage(id string, verify bool) (string, bool) {
	return m.labImageFor(id, false, verify)
}
func (m *Manager) labImageFor(id string, vulkan, verify bool) (string, bool) {
	p, known := avd.LookupDeviceProfile(id)
	if !known && id != avd.DefaultDeviceProfile {
		return "", false
	}
	base, ok := m.labSDK()
	if !ok {
		return "", false
	}
	want := identityFor(p)
	subdir := "image-profiles"
	if vulkan {
		subdir = "vulkan-profiles"
	}
	parent := filepath.Join(m.Root.Dir, subdir)
	dir := filepath.Join(parent, id)
	for _, d := range []string{parent, dir} {
		st, err := os.Lstat(d)
		if err != nil || !st.IsDir() {
			return "", false
		}
	}
	var v labVariant
	if !labMetadata(filepath.Join(dir, "profile.json"), &v) || v.ID != id || v.Identity != want ||
		!validLabGraphics(id, vulkan, v.Hardware) || !v.Verified || v.Bridge != base.Bridge || v.Source != base.System ||
		!labFile(filepath.Join(dir, "VerifiedBootParams.textproto"), v.Boot, verify) ||
		!labFile(filepath.Join(dir, "system.img"), v.System, verify) {
		return "", false
	}
	return dir, true
}
func (m *Manager) imageProfileArgs(in *avd.Instance) ([]string, error) {
	if !isImageLab(in) || (!in.HasDeviceProfile() && !in.UsesANGLE()) {
		return nil, nil
	}
	id := m.selectedDevice(in)
	if !in.UsesANGLE() && id == avd.DefaultDeviceProfile {
		if _, err := os.Lstat(filepath.Join(m.Root.Dir, "image-profiles")); os.IsNotExist(err) {
			return nil, nil
		}
	}
	dir, ok := m.labImageFor(id, in.UsesANGLE(), true)
	if !ok && in.UsesANGLE() {
		return nil, errs.New(errs.NotReady, "此机型的 Vulkan 镜像缺失或校验失败，请切回 OpenGL")
	}
	if !ok {
		return nil, errs.New(errs.NotReady, "机型镜像缺失或校验失败，请重新选择可用机型后冷启动")
	}
	return []string{"-sysdir", dir, "-system", filepath.Join(dir, "system.img")}, nil
}
