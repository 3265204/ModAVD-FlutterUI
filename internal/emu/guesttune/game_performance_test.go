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
	"modavd/internal/jsonord"
	"modavd/internal/root"
)

const gamePkg = "org.example.viewer"
const firstInstall = "20261001120000"
const pendingState = gamePkg + ":+10235:20261001120000"
const gameState = gamePkg + ":10235:20261001120000"
const gameDump = "*Dump GameManagerService*\n\n No intervention found for package org.example.unavailable\n\n[Name:" + gamePkg + " Modes: {}]\n[Name:org.example.oem Modes: {2=downscale}]"

type gameFixture struct {
	t                                           *testing.T
	journal, current, stamp, modes, owner, dump string
	calls                                       []string
	fail                                        string
	writes                                      int
}

func gameDevice(t *testing.T) *gameFixture {
	return &gameFixture{t: t, journal: "null", current: "standard", stamp: firstInstall, owner: "0", dump: gameDump, modes: "standard,performance,custom"}
}

func (f *gameFixture) run(cmd string) (string, bool) {
	f.t.Helper()
	first, body, _ := strings.Cut(cmd, "\n")
	f.calls = append(f.calls, first)
	if f.fail == first {
		return "", false
	}
	switch first {
	case readGameJournal:
		return f.journal, true
	case "settings --user 0 put " + gameJournal + " " + gameState:
		f.journal = gameState
	case "settings --user 0 put " + gameJournal + " " + pendingState:
		f.journal = pendingState
	case "settings --user 0 delete " + gameJournal:
		f.journal = "null"
	case "dumpsys game":
		return f.dump, true
	case "set -- read " + gamePkg, "set -- performance " + gameState, "set -- standard " + gameState:
		if body != gameBatchScript {
			f.t.Fatal("missing shell checks")
		}
		if f.owner != "0" {
			return "", false
		}
		if f.stamp == "" {
			return gamePkg + "|-|-", true
		}
		if action := strings.Fields(first)[2]; action != "read" {
			if f.journal != pendingState && f.journal != gameState {
				f.t.Fatal("changed a mode without ownership")
			}
			f.writes++
			f.current = action
		}
		return gamePkg + "|10235:" + f.stamp + "|" + gamePkg + " current mode: " + f.current + ", available game modes: [" + f.modes + "]", true
	default:
		f.t.Fatalf("unexpected shell request %q", first)
	}
	return "", true
}

func (f *gameFixture) check(enable bool, changed, restored int, wantOK bool) {
	f.t.Helper()
	a, b, ok := syncGameModes(f.run, enable)
	if a != changed || b != restored || ok != wantOK {
		f.t.Fatalf("sync(%t) = %d/%d/%t, want %d/%d/%t, calls %q", enable, a, b, ok, changed, restored, wantOK, f.calls)
	}
}

func TestPerformanceSelectAndRestore(t *testing.T) {
	f := gameDevice(t)
	f.check(false, 0, 0, true)
	if len(f.calls) != 1 {
		t.Fatal("disabled with no ownership should not scan games")
	}
	f.check(true, 1, 0, true)
	f.check(true, 0, 0, true)
	if f.current != "performance" || f.journal != gameState || f.writes != 1 {
		t.Fatalf("enabled: %+v", f)
	}
	f.check(false, 0, 1, true)
	f.check(false, 0, 0, true)
	if f.current != "standard" || f.journal != "null" || f.writes != 2 {
		t.Fatalf("restored: %+v", f)
	}
}

func TestPerformancePreservesUserChoices(t *testing.T) {
	for _, mode := range []string{"battery", "custom", "performance"} {
		f := gameDevice(t)
		f.modes = "standard, performance, battery, custom"
		f.current = mode
		f.check(true, 0, 0, true)
		f.check(false, 0, 0, true)
		if f.current != mode || f.journal != "null" || f.writes != 0 {
			t.Fatalf("overwrote %s", mode)
		}
	}
	for _, mode := range []string{"battery", "custom", "standard"} {
		f := gameDevice(t)
		f.modes = "standard,performance,battery,custom"
		f.check(true, 1, 0, true)
		f.current = mode
		f.check(true, 0, 0, true)
		f.check(false, 0, 0, true)
		if f.current != mode || f.writes != 1 || f.journal != "null" {
			t.Fatalf("overwrote manual %s", mode)
		}
	}
}

func TestPerformanceSkipsOtherInstallations(t *testing.T) {
	for _, stamp := range []string{"", "20261101120000"} {
		f := gameDevice(t)
		f.check(true, 1, 0, true)
		f.stamp = stamp
		f.check(false, 0, 0, true)
		if f.writes != 1 || f.journal != "null" {
			t.Fatal("reused ownership across uninstall")
		}
	}
}

func TestPerformanceUnknownOrUnsupported(t *testing.T) {
	for _, invalid := range []string{"", gameState + "," + gameState, "org.example:10:1111", "x.y;foo:10001:20260201120000", "null\nwarning", "a:10235:20260201120000"} {
		f := gameDevice(t)
		f.journal = invalid
		f.check(true, 0, 0, false)
		if len(f.calls) != 1 {
			t.Fatal("used invalid backup")
		}
	}
	for _, modes := range []string{"standard,custom", "standard,performance,unknown", "performance", "performance,custom", "standard,notperformance"} {
		f := gameDevice(t)
		f.modes = modes
		f.check(true, 0, 0, true)
		if f.journal != "null" || f.writes != 0 {
			t.Fatal("unsupported mode was set")
		}
	}
	f := gameDevice(t)
	f.dump = "*Dump GameManagerService*\n[Name:org.game;test Modes: {}]\n[Name:org.test Modes: {2=[fps=30]}]"
	f.check(true, 0, 0, true)
	f.dump = gameDump
	f.owner = "10"
	f.check(true, 0, 0, false)
	f.owner = "0"
	f.dump = "unexpected format"
	f.check(true, 0, 0, false)
	if f.journal != "null" || f.writes != 0 {
		t.Fatal("unverified policy")
	}
}

func TestPerformanceInterruptedRecovery(t *testing.T) {
	f := gameDevice(t)
	f.fail = "settings --user 0 put " + gameJournal + " " + pendingState
	f.check(true, 0, 0, false)
	if f.writes != 0 {
		t.Fatal("wrote before backup")
	}
	f.fail = "set -- performance " + gameState
	f.check(true, 0, 0, false)
	if f.journal != pendingState {
		t.Fatal("interrupted batch has no pending record")
	}
	f.fail = ""
	f.check(true, 1, 0, true)
	f.fail = "set -- standard " + gameState
	f.check(false, 0, 0, false)
	if f.journal != gameState {
		t.Fatal("lost state on failure")
	}
	f.fail = ""
	f.check(false, 0, 1, true)
	if f.current != "standard" || f.journal != "null" {
		t.Fatal("recovery failed")
	}
}

func TestGamePerformanceActiveRefresh(t *testing.T) {
	r, err := root.New(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	inst := &avd.Instance{Dir: t.TempDir(), Index: 3, Engine: engine.Next, Config: avd.NewIni()}
	inst.Config.Set("image.sysdir.1", "system-images/android-37.0/google_apis_playstore/x86_64")
	inst.Config.Set("hw.lcd.vsync", "60")
	f := gameDevice(t)
	s := Service{Root: r, Shell: func(_ context.Context, i int, cmd string, _ time.Duration) adb.Result {
		if i != 3 {
			t.Fatal(i)
		}
		out, ok := f.run(cmd)
		if !ok {
			return adb.Result{Code: 1}
		}
		return adb.Result{Out: out}
	}}
	set := func(v *jsonord.Value) {
		t.Helper()
		if err := r.EditInstanceMeta(3, func(m *jsonord.Obj) error {
			if v != nil {
				m.Set(GamePerformanceKey, v)
			}
			return nil
		}); err != nil {
			t.Fatal(err)
		}
	}
	check := func(refresh bool, n, reset int, want bool) {
		t.Helper()
		a, b, ok := s.SyncGamePerformance(t.Context(), inst, refresh)
		if a != n || b != reset || ok != want {
			t.Fatalf("got %d/%d/%t, want %d/%d/%t", a, b, ok, n, reset, want)
		}
	}
	hw := func(hz string) {
		t.Helper()
		if err := os.WriteFile(filepath.Join(inst.Dir, "hardware-qemu.ini"), []byte("hw.lcd.vsync="+hz+"\n"), 0600); err != nil {
			t.Fatal(err)
		}
	}
	set(nil)
	check(true, 0, 0, true)
	set(jsonord.NewInt(1))
	check(true, 0, 0, false)
	set(jsonord.NewBool(true))
	check(true, 0, 0, false)
	hw("144")
	check(false, 0, 0, false)
	if len(f.calls) != 0 {
		t.Fatal("unknown boot touched guest")
	}
	check(true, 1, 0, true)
	inst.Config.Set("hw.lcd.vsync", "144")
	hw("60")
	check(true, 0, 1, true)
	hw("120")
	check(true, 1, 0, true)
	set(jsonord.NewBool(false))
	check(false, 0, 1, true)
}

func TestInterruptedAfterChange(t *testing.T) {
	f := gameDevice(t)
	f.fail = "settings --user 0 put " + gameJournal + " " + gameState
	f.check(true, 1, 0, false)
	if f.journal != pendingState || f.current != "performance" {
		t.Fatal("expected uncommitted mode")
	}
	f.fail = ""
	f.check(true, 0, 0, true)
	if f.journal != gameState || f.writes != 1 {
		t.Fatal("reasserted a completed mode")
	}
	f.check(false, 0, 1, true)
}

func TestBatchMalformed(t *testing.T) {
	items := gameBackup{gamePkg: "10235:20261001120000"}
	for _, out := range []string{"", "other.package|-|-", gamePkg + "|-|-\nextra", gamePkg + "|10550:wrong|unknown"} {
		if _, ok := gameBatch(func(string) (string, bool) { return out, true }, "read", items); ok {
			t.Fatalf("accepted %q", out)
		}
	}
	for _, bad := range []gameBackup{{"bad.name;cmd": "10235:20261001120000"}, {gamePkg: "10111:bad"}} {
		if _, ok := gameBatch(func(string) (string, bool) { t.Fatal("sent invalid batch"); return "", false }, "performance", bad); ok {
			t.Fatal("unsafe command")
		}
	}
}
