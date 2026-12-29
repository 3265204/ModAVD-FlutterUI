package guesttune

import (
	"context"
	"fmt"
	"testing"
	"time"

	"modavd/internal/adb"
	"modavd/internal/avd"
	"modavd/internal/engine"
)

// The selected display mode is independent of the active package, ABI and game category.
func TestDisplayTargetAllNextApps(t *testing.T) {
	for _, tag := range []string{"google_apis_playstore", "default"} {
		for _, hz := range engine.NextFPSChoices {
			t.Run(fmt.Sprintf("%s/%d", tag, hz), func(t *testing.T) {
				inst := &avd.Instance{Index: 3, Engine: engine.Next, Config: avd.NewIni()}
				inst.Config.Set("image.sysdir.1", "system-images/android-37.0/"+tag+"/x86_64/")
				inst.Config.Set("hw.lcd.vsync", fmt.Sprint(hz))
				backup, values, switching := "null", "null\nnull", "1"
				target := fmt.Sprintf("%d.0", hz)
				readBackup := "settings --user 0 get " + refreshBackup
				pending := "null:null,null:null," + target + ":" + target
				owned := "null:null," + target + ":" + target
				svc := Service{Shell: func(_ context.Context, i int, cmd string, _ time.Duration) adb.Result {
					if i != 3 {
						t.Fatalf("targeted instance %d", i)
					}
					switch cmd {
					case readBackup:
						return adb.Result{Out: backup}
					case readRefresh:
						return adb.Result{Out: values}
					case "settings --user 0 put " + refreshBackup + " " + pending + " && " + readBackup:
						backup = pending
						return adb.Result{Out: backup}
					case "settings --user 0 put " + refreshBackup + " " + owned + " && " + readBackup:
						backup = owned
						return adb.Result{Out: backup}
					case "settings --user 0 put system peak_refresh_rate " + target + " && settings --user 0 put system min_refresh_rate " + target:
						values = target + "\n" + target
					case getMatchContentRate:
						return adb.Result{Out: "Match content frame rate type: " + switching}
					case disableMatchContentRate:
						switching = "0"
					default:
						t.Fatalf("unexpected command %q", cmd)
					}
					return adb.Result{}
				}}
				if !svc.SyncRefresh(t.Context(), inst, true) {
					t.Fatal("sync failed")
				}
				if hz > 60 {
					if values != target+"\n"+target || backup != owned || switching != "0" {
						t.Fatalf("incomplete display policy: %q %q %q", values, backup, switching)
					}
				} else if backup != "null" || switching != "1" || values != "null\nnull" {
					t.Fatal("changed a low-rate default")
				}
			})
		}
	}
}

func TestUnknownTargetDoesNotTouchGuest(t *testing.T) {
	svc := Service{Shell: func(context.Context, int, string, time.Duration) adb.Result {
		t.Fatal("unexpected guest command")
		return adb.Result{}
	}}
	bad := &avd.Instance{Engine: engine.Next, Config: avd.NewIni()}
	bad.Config.Set("hw.lcd.vsync", "144oops")
	for _, inst := range []*avd.Instance{nil, bad, {Engine: engine.Classic, Config: avd.NewIni()}} {
		if svc.SyncRefresh(t.Context(), inst, true) {
			t.Fatal("accepted invalid instance or target")
		}
	}
}
