package guesttune

import (
	"context"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"modavd/internal/adb"
	"modavd/internal/avd"
	"modavd/internal/engine"
)

func TestStockGuardedRefresh(t *testing.T) {
	const getBackup = "settings --user 0 get " + refreshBackup
	const drop = "settings --user 0 delete " + refreshBackup
	const putBack = "settings --user 0 put system peak_refresh_rate 90.0 && settings --user 0 delete system min_refresh_rate"
	for _, tc := range []struct {
		name, initial, backup string
		hz                    int
	}{
		{"delete_exit_zero_without_change", "90.0\nnull", "90.0:null", 60},
		{"bad_pair_joined_by_colon", "144.0:144.0", "90.0:null,144.0:144.0", 144},
		{"external_change_before_restore", "80.0\n50.0", "90.0:null", 60},
	} {
		t.Run(tc.name, func(t *testing.T) {
			writes := 0
			current := tc.initial
			svc := Service{Shell: func(ctx context.Context, i int, cmd string, timeout time.Duration) adb.Result {
				switch cmd {
				case getBackup:
					return adb.Result{Out: tc.backup}
				case readRefresh:
					return adb.Result{Out: current}
				case drop:
					return adb.Result{Out: "Deleted 0 rows"}
				case putBack:
					current = "90.0\nnull"
					writes++
					return adb.Result{}
				default:
					t.Fatalf("unexpected operation %q", cmd)
					return adb.Result{}
				}
			}}
			ok := svc.syncRefresh(t.Context(), 8, tc.hz)
			if ok || writes > 0 {
				t.Fatalf("sync=%v current=%q settingsWrites=%d backup retained=%q", ok, current, writes, tc.backup)
			}
		})
	}
}

func TestStockRejectZeroAliases(t *testing.T) {
	inst := &avd.Instance{Dir: t.TempDir(), Engine: engine.Next, Config: avd.NewIni()}
	for _, bad := range []string{"00", "+0", "-0"} {
		if err := os.WriteFile(filepath.Join(inst.Dir, "hardware-qemu.ini"), []byte("hw.lcd.vsync = "+bad+"\n"), 0600); err != nil {
			t.Fatal(err)
		}
		if hz, ok := runningHz(inst); ok {
			t.Errorf("unavailable runningHz %q accepted as %d", bad, hz)
		}
	}
}

func TestStockUnknownModeBeforeSettings(t *testing.T) {
	inst := &avd.Instance{Dir: t.TempDir(), Engine: engine.Next, Config: avd.NewIni()}
	inst.Config.Set("hw.lcd.vsync", "144")
	current := "90.0\n90.0"
	svc := Service{Shell: func(_ context.Context, _ int, cmd string, _ time.Duration) adb.Result {
		switch {
		case cmd == getMatchContentRate:
			return adb.Result{Out: "unsupported"}
		case cmd == "settings --user 0 get "+refreshBackup:
			return adb.Result{Out: "90.0:90.0"}
		case cmd == readRefresh:
			return adb.Result{Out: current}
		case strings.HasPrefix(cmd, "settings --user 0 put system peak_refresh_rate "):
			current = "144.0\n144.0"
			return adb.Result{}
		default:
			t.Fatalf("unexpected operation %q", cmd)
			return adb.Result{}
		}
	}}
	if ok := svc.SyncRefresh(t.Context(), inst, true); ok || current != "90.0\n90.0" {
		t.Fatalf("unsupported policy result=%v resulting rate=%q", ok, current)
	}
}
