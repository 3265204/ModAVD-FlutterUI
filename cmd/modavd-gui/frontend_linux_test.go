//go:build linux && amd64 && modavd_flutter

package main

import (
	"encoding/json"
	"net"
	"net/http"
	"net/url"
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

func TestFlutterLinuxReopenBrowser(t *testing.T) {
	dir := t.TempDir()
	t.Setenv("XDG_CACHE_HOME", filepath.Join(dir, "user cache"))
	t.Setenv("DISPLAY", ":test")
	t.Setenv("PATH", dir)
	t.Setenv("BROWSER_ARGS", filepath.Join(dir, "opened"))
	const opener = "#!/bin/sh\nprintf '%s' \"$@\" >> \"$BROWSER_ARGS\"\n"
	if err := os.WriteFile(filepath.Join(dir, "xdg-open"), []byte(opener), 0700); err != nil {
		t.Fatal(err)
	}

	r, err := frontendRoot("")
	if err != nil {
		t.Fatal(err)
	}
	in, err := lockInstance(r)
	if err != nil || in == nil {
		t.Fatalf("lock: %v", err)
	}
	defer in.release()
	listener, err := net.Listen("unix", frontendAddress(r))
	if err != nil {
		t.Fatal(err)
	}
	opt := ui.Options{}
	cleanup, err := serveFrontend(r, &opt, listener, &ui.NativeWindowOptions{})
	if err != nil {
		t.Fatal(err)
	}
	defer cleanup()
	st, calls := fakeManager(t, http.StatusNoContent, "", func(rq *http.Request, _ []byte) {
		if rq.URL.Path != "/api/window" {
			t.Errorf("unexpected endpoint %s", rq.URL.Path)
		}
	})
	opt.Ready(st.URL, st.Token)
	failures, notices := showBoxes(t)
	reopen := func(a guiArgs) {
		t.Helper()
		if code := reopenFrontend(r, a, logx.Nop()); code != 0 || calls.Load() != 1 {
			t.Fatalf("reopen %+v: exit %d, Flutter focus requests %d, errors %v", a, code, calls.Load(), *failures)
		}
	}
	page := loginPath(in.path)
	reopen(guiArgs{})
	if _, err := os.Stat(page); !os.IsNotExist(err) {
		t.Fatal("a normal Flutter launch created a browser login")
	}

	reopen(guiArgs{browser: true, noWindow: true})
	reopen(guiArgs{browser: true})
	want := (&url.URL{Scheme: "file", Path: page}).String()
	if len(*notices) != 2 {
		t.Fatalf("login notices: %v", *notices)
	}
	for _, msg := range *notices {
		if !strings.Contains(msg, want) || strings.Contains(msg, st.Token) {
			t.Fatalf("expected only the local file URI, got %q", msg)
		}
	}
	deadline := time.Now().Add(3 * time.Second)
	for {
		got, err := os.ReadFile(os.Getenv("BROWSER_ARGS"))
		if err == nil && string(got) == want {
			break
		}
		if time.Now().After(deadline) {
			t.Fatalf("xdg-open received %q, want %q: %v", got, want, err)
		}
		time.Sleep(10 * time.Millisecond)
	}
	if _, err := os.Stat(in.path); !os.IsNotExist(err) {
		t.Fatal("Flutter leaked its session into the manager state file")
	}
	if info, err := os.Stat(page); err != nil || info.Mode().Perm() != 0600 {
		t.Fatal("missing private login file")
	}
	if data, err := os.ReadFile(page); err != nil || !strings.Contains(string(data), st.URL+"?t="+st.Token) {
		t.Fatal("invalid browser redirect")
	}
	cleanup()
	in.release()
	if _, err := os.Stat(page); !os.IsNotExist(err) {
		t.Fatal("login file remained after shutdown")
	}
}
