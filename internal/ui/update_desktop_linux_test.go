//go:build linux && amd64

package ui

import (
	"context"
	"crypto/sha256"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"modavd/internal/root"
	"modavd/internal/update"
)

func desktopHarness(t *testing.T, helper string) *server {
	t.Helper()
	o := Options{Root: &root.Root{Dir: t.TempDir()}}
	if helper != "" {
		dir := o.Root.Dir
		o.Reopen = &Reopen{Exe: filepath.Join(dir, "modavd-gui"), Args: []string{"--root", dir}}
		data := fmt.Sprintf(`{"platform":"linux-x64","format":"modavd-linux-desktop-v1","version":"1.2.3","files":{"update.py":{"sha256":"%x"}}}`, sha256.Sum256([]byte(helper)))
		if err := os.WriteFile(o.Root.ManifestPath(), []byte(data), 0600); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(filepath.Join(dir, "update.py"), []byte(helper), 0600); err != nil {
			t.Fatal(err)
		}
	}
	return &server{root: o.Root, reopen: o.Reopen, upd: &updatePanel{}}
}

func TestLinuxDesktopInstallEligibility(t *testing.T) {
	h := desktopHarness(t, "")
	v := h.updateView()
	if !v.LinuxDesktop || v.CanInstall || v.InstallByCLI || v.Updatable || v.Source != update.SourceGitHub {
		t.Fatalf("standalone: %+v", v)
	}
	h = desktopHarness(t, "pass")
	v = h.updateView()
	if v.CurrentVersion != "v1.2.3" || v.CanInstall != (linuxPythonReady() && os.Geteuid() != 0) || v.Updatable != v.CanInstall {
		t.Fatalf("bundle: %+v %+v", v, v.Status)
	}
	helper := filepath.Join(h.root.Dir, "update.py")
	if err := os.WriteFile(helper, []byte("changed"), 0600); err != nil || h.updateView().CanInstall {
		t.Fatalf("changed helper: %v", err)
	}
	if err := os.Remove(helper); err != nil {
		t.Fatal(err)
	}
	other := filepath.Join(t.TempDir(), "helper")
	if err := os.WriteFile(other, []byte("pass"), 0600); err != nil {
		t.Fatal(err)
	}
	if err := os.Symlink(other, helper); err != nil || h.updateView().CanInstall {
		t.Fatalf("symlink: %v", err)
	}
}

func TestLinuxDesktopApplyRequiresCheckedVersionAndConfirmation(t *testing.T) {
	h := desktopHarness(t, "pass")
	reject := func(body string) {
		t.Helper()
		w := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodPost, "/api/update/apply", strings.NewReader(body))
		req.Header.Set("Content-Type", "application/json")
		h.handleUpdateApply(w, req)
		if w.Code != http.StatusUnprocessableEntity {
			t.Fatalf("got %d: %s", w.Code, w.Body.String())
		}
	}
	reject(`{"confirmed":[],"version":"v1.2.4"}`)
	h.upd.mu.Lock()
	h.upd.checked = &update.Status{Checked: true, LatestVersion: "v1.2.4", Updatable: true, UpdateAvailable: true}
	h.upd.mu.Unlock()
	reject(`{"version":"v1.2.4"}`)
	reject(`{"confirmed":[]}`)
	reject(`{"confirmed":[],"version":"v1.2.5"}`)
}

func TestLinuxDesktopHelperRequiresCommit(t *testing.T) {
	if !linuxPythonReady() {
		t.Skip("Python 3.11+ required")
	}
	for _, commit := range []bool{true, false} {
		h := desktopHarness(t, `
import os, sys
assert sys.argv[1:5] == ["--handoff", "1.2.4", "digest", "--root"]
assert os.getcwd() == sys.argv[5]
assert os.read(3, 20) == b"archive"
print("ready", flush=True)
accepted = sys.stdin.readline() == "commit\n"
open("committed" if accepted else "aborted", "x").close()
`)
		f, err := os.CreateTemp(t.TempDir(), "download")
		if err != nil {
			t.Fatal(err)
		}
		if _, err := f.WriteAt([]byte("archive"), 0); err != nil {
			t.Fatal(err)
		}
		ctx, cancel := context.WithTimeout(t.Context(), 5*time.Second)
		defer cancel()
		pipe, err := h.prepareLinuxInstall(ctx, f, "digest", "1.2.4")
		f.Close()
		if err != nil {
			t.Fatal(err)
		}
		want := "aborted"
		if commit {
			if _, err := io.WriteString(pipe, "commit\n"); err != nil {
				t.Fatal(err)
			}
			want = "committed"
		}
		pipe.Close()
		for {
			if _, err := os.Stat(filepath.Join(h.root.Dir, want)); err == nil {
				break
			}
			if ctx.Err() != nil {
				t.Fatalf("did not see %s", want)
			}
			time.Sleep(10 * time.Millisecond)
		}
	}
}
