//go:build linux && amd64 && modavd_flutter

package main

import (
	"encoding/json"
	"net"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"modavd/internal/logx"
	"modavd/internal/root"
	"modavd/internal/ui"
)

func TestFlutterLinuxRootAndPeers(t *testing.T) {
	t.Setenv("MODAVD_ROOT", t.TempDir())
	r, err := frontendRoot("")
	if err != nil {
		t.Fatal(err)
	}
	exe, _ := os.Executable()
	if r.Dir != filepath.Dir(exe) {
		t.Fatal("accepted external root")
	}
	if _, err := frontendRoot(t.TempDir()); err == nil {
		t.Fatal("accepted --root outside package")
	}
	l, err := net.Listen("unix", frontendAddress(r))
	if err != nil {
		t.Fatal(err)
	}
	defer l.Close()
	c, err := net.Dial("unix", l.Addr().String())
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	peer, err := l.Accept()
	if err != nil {
		t.Fatal(err)
	}
	defer peer.Close()
	other, _ := root.New(t.TempDir())
	if !verifyClient(r, c) || !verifyClient(r, peer) || verifyClient(other, peer) {
		t.Fatal("wrong peer identity")
	}
}

func TestFlutterLinuxWindow(t *testing.T) {
	r, err := root.New(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	dir := filepath.Join(r.Dir, "ui", "flutter")
	if err := os.MkdirAll(dir, 0700); err != nil {
		t.Fatal(err)
	}
	exe := filepath.Join(dir, "modavd_fluent")
	const child = `#!/bin/sh
set -eu
test "$#" = 1 && test "$1" = --managed-session
cat > packet
cat <&3 > focus
`
	if err := os.WriteFile(exe, []byte(child), 0700); err != nil {
		t.Fatal(err)
	}
	opt := ui.Options{OpenWindow: true}
	cleanup, err := configureFrontend(r, logx.New(), &opt)
	if err != nil {
		t.Fatal(err)
	}
	defer cleanup()
	const base = "http://127.0.0.1:12345/"
	token := strings.Repeat("a", 64)
	w, err := opt.NativeWindow.Open(base, token)
	if err != nil {
		t.Fatal(err)
	}
	if ok, err := opt.NativeWindow.Change(w.PID, false); !ok || err != nil {
		t.Fatal(ok, err)
	}
	if err := opt.NativeWindow.Close(w.PID); err != nil {
		t.Fatal(err)
	}
	select {
	case <-w.Done:
	case <-time.After(5 * time.Second):
		t.Fatal("child did not exit on EOF")
	}
	data, err := os.ReadFile(filepath.Join(dir, "packet"))
	if err != nil {
		t.Fatal(err)
	}
	var packet struct {
		Bootstrap int
		state
	}
	if json.Unmarshal(data, &packet) != nil || packet.Bootstrap != 1 ||
		packet.Root != r.Dir || packet.PID != os.Getpid() || packet.Token != token ||
		packet.URL != base || packet.Port != 12345 || data[len(data)-1] != '\n' {
		t.Fatal("invalid bootstrap")
	}
	if data, err := os.ReadFile(filepath.Join(dir, "focus")); err != nil || string(data) != "F" {
		t.Fatal("missing focus request")
	}
	if _, err := bootstrapPacket(state{Root: strings.Repeat("a", pipeLimit)}); err == nil {
		t.Fatal("oversized packet accepted")
	}
}
