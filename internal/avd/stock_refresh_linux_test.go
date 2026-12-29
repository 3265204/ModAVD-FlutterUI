package avd

import (
	"os"
	"path/filepath"
	"strconv"
	"testing"

	"modavd/internal/engine"
	"modavd/internal/root"
)

func TestStockSavedFPS(t *testing.T) {
	r, err := root.New(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	dir := filepath.Dir(ConfigPath(r, 8))
	if err := os.MkdirAll(dir, 0700); err != nil {
		t.Fatal(err)
	}
	hw := filepath.Join(dir, "hardware-qemu.ini")
	for path, content := range map[string]string{
		filepath.Join(r.Dir, "mas-avd.json"):    `{"instances":{"8":{"engine":"next","memoryMb":6144}}}`,
		filepath.Join(r.AvdHome(), "mas_8.ini"): "target=android-37.0\n",
		ConfigPath(r, 8):                        "hw.cpu.ncore=6\nhw.ramSize=6144M\nhw.lcd.vsync=60\nimage.sysdir.1=system-images/android-37.0/google_apis_playstore/x86_64/\ndisk.dataPartition.size=256G\n",
		hw:                                      "hw.lcd.vsync = 60\n",
	} {
		if err := os.WriteFile(path, []byte(content), 0600); err != nil {
			t.Fatal(err)
		}
	}
	for _, hz := range []int{144, 120, 60, 30} {
		applied, err := Update(r, 8, UpdateOptions{FPS: &hz})
		if err != nil || applied["fps"] != hz {
			t.Fatalf("applied=%v err=%v", applied, err)
		}
		in, err := Get(r, 8)
		if err != nil || in.Engine != engine.Next || in.FPS() != hz || in.Config.Value("hw.lcd.vsync") != strconv.Itoa(hz) {
			t.Fatal(in, err)
		}
		h, err := ReadIni(hw)
		if err != nil || h.Value("hw.lcd.vsync") != "60" {
			t.Fatal(h, err)
		}
		t.Logf("saved %d, running remains 60", hz)
	}
	invalid := 143
	if _, err := Update(r, 8, UpdateOptions{FPS: &invalid}); err == nil {
		t.Fatal("unsupported target accepted")
	}
}
