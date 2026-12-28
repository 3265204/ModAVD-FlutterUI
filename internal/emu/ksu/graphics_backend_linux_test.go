package ksu

import (
	"archive/zip"
	"bytes"
	"io/fs"
	"os/exec"
	"strings"
	"testing"

	"modavd/internal/avd"
)

func TestOpenGLModuleIsBootScoped(t *testing.T) {
	data, err := openGLZip()
	if err != nil {
		t.Fatal(err)
	}
	z, err := zip.NewReader(bytes.NewReader(data), int64(len(data)))
	if err != nil {
		t.Fatal(err)
	}
	props, err := fs.ReadFile(z, "module.prop")
	if err != nil || len(z.File) != 2 || !strings.HasPrefix(string(props), "id=modavd_gles\n") {
		t.Fatalf("invalid graphics module: %q, %v", props, err)
	}
	script, err := fs.ReadFile(z, "post-fs-data.sh")
	if err != nil {
		t.Fatal(err)
	}
	stub := strings.NewReplacer("$(cat /proc/cmdline)", "$1", "/data/adb/ksu/bin/resetprop", "record").Replace(string(script))
	stub = "record() { printf '%s\\n' \"$*\"; }\n" + stub
	for _, flags := range []string{"", "modavd.graphics=vulkan", "x" + avd.OpenGLBootArg, avd.OpenGLBootArg + "x", avd.OpenGLBootArg, "quiet " + avd.OpenGLBootArg + " other"} {
		want := ""
		if flags == avd.OpenGLBootArg || strings.HasPrefix(flags, "quiet ") {
			want = "-n ro.hardware.egl emulation\n"
		}
		cmd := exec.Command("sh", "-c", stub, "test", flags)
		cmd.Dir = t.TempDir()
		if got, err := cmd.CombinedOutput(); err != nil || string(got) != want {
			t.Fatalf("%q output %q, want %q, %v", flags, got, want, err)
		}
	}
}
