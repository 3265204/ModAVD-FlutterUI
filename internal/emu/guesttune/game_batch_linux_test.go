package guesttune

import (
	"os/exec"
	"strings"
	"testing"
)

// Run the embedded shell against a local model of Android's public commands.
// Package lookups are substring matches, and multiple users can share a dump.
func TestGameBatchShell(t *testing.T) {
	const two = "org.example.second"
	const tools = `
am() { echo "$owner"; }
pm() {
    echo "package:$7.suffix uid:10432"
    echo "package:$7 uid:10235"
}
dumpsys() {
    echo "    User 0: installed=true"
    echo "      firstInstallTime=2026-10-01 12:00:00"
    echo "    User 10: installed=true"
    echo "      firstInstallTime=2023-10-01 11:00:00"
}
cmd() {
    case "$2" in
        list-modes)
            if [ "$3" = org.example.viewer ]; then value=$mode; else value=battery; fi
            echo "$3 current mode: $value, available game modes: [standard,performance,battery,custom]" ;;
        mode)
            if [ "$3 $4 $6" != "--user 0 org.example.viewer" ]; then exit 33; fi
            mode=$5 ;;
        *) exit 34 ;;
    esac
}
`
	run := func(initial string) gameShell {
		return func(command string) (string, bool) {
			out, err := exec.Command("sh", "-c", tools+initial+"\n"+command).Output()
			return strings.TrimSpace(string(out)), err == nil
		}
	}
	shell := run("owner=0; mode=standard")
	items := gameBackup{gamePkg: "10235:20261001120000", two: "10235:20261001120000"}
	view, ok := gameBatch(shell, "read", items)
	if !ok || view[gamePkg].id != items[gamePkg] || view[two].mode != "battery" {
		t.Fatalf("query: %+v", view)
	}
	// A user changed the second package since the host checked. Leave it alone.
	got, ok := gameBatch(shell, "performance", items)
	if !ok || got[gamePkg].mode != "performance" || got[two].mode != "battery" {
		t.Fatalf("set: %+v", got)
	}
	items[gamePkg] = "10236:20261001120000"
	got, ok = gameBatch(shell, "performance", items)
	if !ok || got[gamePkg].mode != "standard" {
		t.Fatalf("reinstall: %+v", got)
	}
	if _, ok = gameBatch(run("owner=10; mode=standard"), "performance", items); ok {
		t.Fatal("wrong user")
	}
}
