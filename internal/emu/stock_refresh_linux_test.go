package emu

import (
	"context"
	"os"
	"path/filepath"
	"testing"
	"time"

	"modavd/internal/adb"
	"modavd/internal/avd"
	"modavd/internal/emu/guesttune"
	"modavd/internal/engine"
)

func TestStockGuestRestartDispatch(t *testing.T) {
	if engine.Next.Runtime().Setup != engine.SetupStock {
		t.Fatal("expected Linux stock Next")
	}
	for _, tc := range []struct {
		kind     engine.Kind
		mode     bootSetup
		rebooted bool
		want     bootSetup
	}{
		{engine.Next, setupOwed, true, setupNextRebooted},
		{engine.Next, setupOwed, false, setupOwed},
		{engine.Next, setupLaunched, true, setupLaunched},
		{engine.Classic, setupOwed, true, setupOwed},
		{engine.Next, setupAdopted, false, setupAdopted},
	} {
		if got := tc.mode.afterGuestRestart(tc.kind, tc.rebooted); got != tc.want {
			t.Fatalf("setup %+v became %d", tc, got)
		}
	}
	inst := &avd.Instance{Dir: t.TempDir(), Index: 8, Engine: engine.Next, Config: avd.NewIni()}
	inst.Config.Set("hw.lcd.vsync", "60") // pending until next cold boot
	if err := os.WriteFile(filepath.Join(inst.Dir, "hardware-qemu.ini"), []byte("hw.lcd.vsync = 144\n"), 0600); err != nil {
		t.Fatal(err)
	}
	for _, change := range []bool{false, true} {
		pinned := false
		svc := guesttune.Service{Shell: func(_ context.Context, i int, cmd string, _ time.Duration) adb.Result {
			if i != 8 {
				t.Fatal("wrong instance")
			}
			switch cmd {
			case "settings --user 0 get secure modavd_refresh_rate_backup":
				return adb.Result{Out: "90.0:null,144.0:144.0"}
			case "settings --user 0 get system peak_refresh_rate && settings --user 0 get system min_refresh_rate":
				if change {
					return adb.Result{Out: "120.0\n60.0"}
				}
				return adb.Result{Out: "144.0\n144.0"}
			case "cmd display get-match-content-frame-rate-pref":
				if pinned {
					return adb.Result{Out: "Match content frame rate type: 0"}
				}
				return adb.Result{Out: "Match content frame rate type: 1"}
			case "cmd display set-match-content-frame-rate-pref 0":
				pinned = true
				return adb.Result{}
			default:
				t.Fatalf("guest reboot attempted a persistent write or unknown command: %s", cmd)
			}
			return adb.Result{}
		}}
		mode := setupOwed.afterGuestRestart(inst.Engine, true)
		attempted, ok := mode.stockRefresh(t.Context(), inst, false, svc)
		if !attempted || ok == change || pinned == change {
			t.Fatalf("external change=%t, attempted=%t ok=%t pinned=%t", change, attempted, ok, pinned)
		}
	}
	if tried, _ := setupAdopted.stockRefresh(t.Context(), inst, false, guesttune.Service{}); tried {
		t.Fatal("adopt touched refresh")
	}
}
