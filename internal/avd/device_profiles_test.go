package avd

import (
	"regexp"
	"testing"

	"modavd/internal/root"
)

func TestIQOO13Profile(t *testing.T) {
	profile, ok := LookupDeviceProfile("iqoo-13")
	names, hasNames := DeviceNamePresets()["iqoo-13"]
	if !root.CurrentPlatform().Linux() {
		if ok || hasNames {
			t.Fatal("iQOO 13 requires the updated Linux stock module")
		}
		return
	}
	if !ok || profile.Name != "iQOO 13" || profile.Manufacturer != "vivo" || profile.Brand != "vivo" || profile.Model != "V2408A" {
		t.Fatalf("iQOO 13 profile: %+v", profile)
	}
	want := []string{"QTI", "SM8750", "Qualcomm", "Adreno (TM) 830"}
	for i, f := range names.Fields() {
		if !hasNames || f.Value == nil || *f.Value != want[i] {
			t.Errorf("unexpected iQOO 13 %s, want %q", f.Key, want[i])
		}
	}
}

func TestNextDeviceProfiles(t *testing.T) {
	ids := map[string]bool{}
	valid := regexp.MustCompile("^[a-z0-9]+(-[a-z0-9]+)*$")
	want := []string{"pixel-11-pro", "galaxy-s26-ultra", "xiaomi-18", "oneplus-15", "galaxy-a57-5g", "redmi-note-17", "galaxy-a18", "galaxy-a08"}
	profiles := DeviceProfiles()
	for i, p := range profiles {
		if !valid.MatchString(p.ID) || ids[p.ID] || p.Name == "" || p.Manufacturer == "" || p.Brand == "" || p.Model == "" {
			t.Fatalf("invalid or duplicate preset: %+v", p)
		}
		if i < len(want) && p.ID != want[i] {
			t.Fatalf("preset %d = %q, want %q", i, p.ID, want[i])
		}
		ids[p.ID] = true
	}
	for _, id := range []string{"pixel-8", "pixel-9-pro", "galaxy-s24-ultra", "xiaomi-14", "oneplus-12"} {
		if !ids[id] {
			t.Errorf("old preset %s is no longer readable", id)
		}
	}
	for _, id := range []string{"", "default", "x; reboot"} {
		if _, ok := LookupDeviceProfile(id); ok {
			t.Errorf("unexpected selectable preset %q", id)
		}
	}
}
