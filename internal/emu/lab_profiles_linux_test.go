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
