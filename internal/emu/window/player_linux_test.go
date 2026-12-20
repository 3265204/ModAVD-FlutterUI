//go:build linux && amd64

package window

import (
	"os"
	"path/filepath"
	"slices"
	"testing"

	"modavd/internal/root"
)

func TestLinuxPlayerLayoutAndInstance(t *testing.T) {
	r, err := root.New(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	if r.WindowProgramLayout().Linux {
		t.Fatal("SDK-only install selected a separate player")
	}
	dir := filepath.Join(r.Dir, "ui", "fishtank")
	if err := os.MkdirAll(dir, 0755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(dir, "fishtank"), nil, 0755); err != nil {
		t.Fatal(err)
	}
	if !r.WindowProgramLayout().Linux || Dir(r) != dir || Problem(r) == nil {
		t.Fatal("incomplete player was not detected")
	}
	for _, file := range r.WindowProgramLayout().RequiredFiles() {
		path := filepath.Join(dir, file)
		if err := os.MkdirAll(filepath.Dir(path), 0755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(path, nil, 0755); err != nil {
			t.Fatal(err)
		}
	}
	if err := Problem(r); err != nil {
		t.Fatal(err)
	}
	input := []string{"ANDROID_ADB_SERVER_PORT=20050", "MODAVD_THEME=dark"}
	svc := NewProc(Dependencies{Root: r, EngineEnv: func(int) ([]string, error) { return input, nil }}, ProcessOps{}, 0, 0)
	env, err := svc.Environment(3)
	if err != nil {
		t.Fatal(err)
	}
	for _, kv := range []string{"MODAVD_FISHTANK_ROOT=" + r.Dir, "MODAVD_INSTANCE_INDEX=3",
		"MODAVD_WINDOW_CONSOLE=20030", "ANDROID_ADB_SERVER_PORT=20050", "MODAVD_THEME=dark", "QT_QPA_PLATFORM=xcb"} {
		if !slices.Contains(env, kv) {
			t.Errorf("missing %s in %v", kv, env)
		}
	}
}
