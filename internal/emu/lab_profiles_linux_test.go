//go:build linux && amd64 && modavd_unity_lab

package emu

import (
	"crypto/sha256"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"testing"

	"modavd/internal/avd"
	"modavd/internal/errs"
	"modavd/internal/root"
)

func TestLabDeviceImages(t *testing.T) {
	if !root.CurrentPlatform().UnityRefreshLab() {
		t.Skip("dedicated AOSP SDK only")
	}
	m := bootTestManager(t)
	i := 1
	if _, err := m.Create(t.Context(), CreateRequest{Index: &i, filesOnly: true}); err != nil {
		t.Fatal(err)
	}
	save := func(id string) error {
		t.Helper()
		_, err := m.Update(t.Context(), i, UpdateRequest{DeviceProfile: &id})
		return err
	}
	load := func() *avd.Instance {
		t.Helper()
		in, err := m.instance(i)
		if err != nil {
			t.Fatal(err)
		}
		return in
	}
	write := func(dir, file string, data []byte) {
		t.Helper()
		if err := os.MkdirAll(dir, 0700); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(filepath.Join(dir, file), data, 0600); err != nil {
			t.Fatal(err)
		}
	}
	record := func(dir, file string, v any) {
		t.Helper()
		data, err := json.Marshal(v)
		if err != nil {
			t.Fatal(err)
		}
		write(dir, file, data)
	}
	hash := func(s string) string { return fmt.Sprintf("%x", sha256.Sum256([]byte(s))) }
	sdk := labBuild{Identity: labIdentity{"vivo", "vivo", "V2408A"}, System: hash("base"), Bridge: hash("bridge"), Verified: true}
	record(m.Root.Dir, "unity-lab.json", sdk)
	if got := m.selectedDevice(load()); got != "iqoo-13" || load().HasDeviceProfile() {
		t.Fatalf("implicit SDK choice %q changed the AVD", got)
	}
	if args, err := m.imageProfileArgs(load()); err != nil || len(args) > 0 {
		t.Fatalf("existing launch changed %v %v", args, err)
	}
	const id = "oneplus-15"
	p, ok := avd.LookupDeviceProfile(id)
	if !ok {
		t.Fatal(id)
	}
	dir := filepath.Join(m.Root.Dir, "image-profiles", id)
	v := labVariant{ID: id, Source: sdk.System, Boot: hash("verified parameters"), labBuild: labBuild{System: hash("oneplus"), Identity: identityFor(p), Bridge: sdk.Bridge, Verified: true}}
	write(dir, "system.img", []byte("oneplus"))
	write(dir, "VerifiedBootParams.textproto", []byte("verified parameters"))
	record(dir, "profile.json", v)
	opts, err := m.DeviceOptions(t.Context(), i)
	if err != nil || !opts.ProfileAvailable || !slices.Equal(opts.DeviceProfiles, []avd.DeviceProfile{p}) {
		t.Fatalf("options %+v %v", opts, err)
	}
	fps, _ := load().FPSSetting()
	if err := save(id); err != nil {
		t.Fatal(err)
	}
	in := load()
	if got, _ := in.FPSSetting(); got != fps || m.selectedDevice(in) != id {
		t.Fatal("unexpected saved configuration")
	}
	args, err := m.imageProfileArgs(in)
	if err != nil || !slices.Equal(args, []string{"-sysdir", dir, "-system", filepath.Join(dir, "system.img")}) {
		t.Fatalf("boot args %v %v", args, err)
	}
	if in.UsesANGLE() || in.GraphicsBackend() == nil || *in.GraphicsBackend() != avd.GraphicsOpenGL {
		t.Fatal("upgrading must preserve the original driver")
	}
	setGraphics := func(mode string) error {
		t.Helper()
		result, err := m.Update(t.Context(), i, UpdateRequest{GraphicsBackend: &mode})
		if err == nil && (len(result.Applied) != 1 || result.Applied["graphics_backend"] != mode ||
			result.Instance.Config.GraphicsBackend == nil || *result.Instance.Config.GraphicsBackend != mode) {
			t.Fatalf("backend not round-tripped: %+v", result)
		}
		return err
	}
	for _, bad := range []string{"", "host", "../vulkan", "vulkan -gpu auto"} {
		if err := setGraphics(bad); errs.CodeOf(err) != errs.InvalidArgument {
			t.Fatalf("accepted invalid mode %q: %v", bad, err)
		}
	}
	if err := setGraphics("vulkan"); errs.CodeOf(err) != errs.NotReady || load().UsesANGLE() {
		t.Fatalf("missing pack accepted: %v", err)
	}
	vk := filepath.Join(m.Root.Dir, "vulkan-profiles", id)
	alternate := v
	alternate.Hardware, _ = labHardwareFor(id)
	alternate.System = hash("vulkan")
	write(vk, "system.img", []byte("vulkan"))
	write(vk, "VerifiedBootParams.textproto", []byte("verified parameters"))
	record(vk, "profile.json", alternate)
	if err := setGraphics("vulkan"); err != nil {
		t.Fatal(err)
	}
	if current := load(); !current.UsesANGLE() || current.DeviceProfile() != id {
		t.Fatal("selection not persisted")
	}
	if got, err := m.imageProfileArgs(load()); err != nil || !slices.Equal(got, []string{"-sysdir", vk, "-system", filepath.Join(vk, "system.img")}) {
		t.Fatalf("wrong backend %v %v", got, err)
	}
	if got, _ := load().FPSSetting(); got != fps {
		t.Fatal("driver changed refresh rate")
	}
	if err := save("pixel-8"); err == nil || load().DeviceProfile() != id {
		t.Fatal("model switch lost the backend")
	}
	alternate.Hardware["ro.soc.model"] = "wrong"
	record(vk, "profile.json", alternate)
	if _, err := m.imageProfileArgs(load()); errs.CodeOf(err) != errs.NotReady {
		t.Fatal("substituted preset accepted")
	}
	alternate.Hardware, _ = labHardwareFor(id)
	record(vk, "profile.json", alternate)
	write(vk, "system.img", []byte("wrong image"))
	if _, err := m.imageProfileArgs(load()); errs.CodeOf(err) != errs.NotReady {
		t.Fatal("corrupted Vulkan image accepted")
	}
	if err := setGraphics("opengl"); err != nil {
		t.Fatal(err)
	}
	if got, err := m.imageProfileArgs(load()); err != nil || !slices.Equal(got, args) {
		t.Fatalf("failed to restore OpenGL %v %v", got, err)
	}
	for _, bad := range []string{"pixel-8", "../oneplus-15", "", "unknown"} {
		if err := save(bad); errs.CodeOf(err) != errs.Unsupported || load().DeviceProfile() != id {
			t.Fatalf("accepted %q: %v", bad, err)
		}
	}
	for _, alter := range []func(*labVariant){
		func(r *labVariant) { r.Source = hash("old") },
		func(r *labVariant) { r.Bridge = hash("other") },
		func(r *labVariant) { r.Identity.Model = "other" },
		func(r *labVariant) { r.ID = "pixel-8" },
		func(r *labVariant) { r.Boot = hash("other") },
		func(r *labVariant) { r.System = hash("different") },
		func(r *labVariant) { r.Verified = false },
	} {
		changed := v
		alter(&changed)
		record(dir, "profile.json", changed)
		if args, err := m.imageProfileArgs(in); len(args) > 0 || errs.CodeOf(err) != errs.NotReady {
			t.Fatalf("mismatch launched %v %v", args, err)
		}
	}
	record(dir, "profile.json", v)
	if err := os.Rename(dir, dir+".old"); err != nil {
		t.Fatal(err)
	}
	if err := os.Symlink(dir+".old", dir); err != nil {
		t.Fatal(err)
	}
	if _, ok := m.labImage(id, false); ok {
		t.Fatal("followed profile symlink")
	}
	v.ID = avd.DefaultDeviceProfile
	v.Identity = labIdentity{}
	def := filepath.Join(m.Root.Dir, "image-profiles", v.ID)
	record(def, "profile.json", v)
	write(def, "system.img", []byte("oneplus"))
	write(def, "VerifiedBootParams.textproto", []byte("verified parameters"))
	if err := save(v.ID); err != nil {
		t.Fatal(err)
	}
	if got := m.selectedDevice(load()); got != v.ID {
		t.Fatalf("explicit reset selected %q", got)
	}
	if args, err := m.imageProfileArgs(load()); err != nil || !slices.Contains(args, def) {
		t.Fatalf("reset boot %v %v", args, err)
	}
}

func TestLabGraphicsReadback(t *testing.T) {
	names, ok := labHardwareFor("oneplus-15")
	if !ok || names["ro.soc.model"] != "SM8850" || names["debug.angle.gl_renderer"] != "Adreno (TM) 840" {
		t.Fatal(names)
	}
	good := "angle\r\nQTI\r\nSM8850\r\nGLES: Qualcomm, Adreno (TM) 840, OpenGL ES 3.2 (ANGLE 2.1)"
	if !labGraphicsMatch(names, good) {
		t.Fatal(good)
	}
	for _, s := range []string{"", "angle\nQTI\nSM8850\nGLES: Qualcomm, Adreno (TM) 840, OpenGL ES 3.2", "angle\nAOSP\nranchu\nGLES: Qualcomm, Adreno (TM) 840, OpenGL ES 3.2 (ANGLE 2.1)"} {
		if labGraphicsMatch(names, s) {
			t.Fatal("false positive", s)
		}
	}
	defaults, ok := labHardwareFor("default")
	if !ok || len(defaults) != 1 || !labGraphicsMatch(defaults, "angle\nAOSP\nranchu\nGLES: Google, NVIDIA, OpenGL ES 3.2 (ANGLE 2.1)") {
		t.Fatal("default must keep driver names")
	}
	for _, p := range avd.DeviceProfiles() {
		v, ok := labHardwareFor(p.ID)
		if !ok || len(v) != 5 || v["persist.graphics.egl"] != "angle" {
			t.Fatalf("missing profile %q", p.ID)
		}
		if validLabGraphics(p.ID, false, v) || validLabGraphics(p.ID, true, nil) {
			t.Fatal("backend metadata collision")
		}
	}
}
