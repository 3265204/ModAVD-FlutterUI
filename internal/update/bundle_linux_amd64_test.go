package update

import (
	"archive/tar"
	"bytes"
	"compress/gzip"
	"crypto/sha256"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

type bundleTransport func(*http.Request) (*http.Response, error)

func (f bundleTransport) RoundTrip(req *http.Request) (*http.Response, error) { return f(req) }

var oldLinux = Version{0, 61, 0}
var newLinux = Version{0, 62, 0}

// An older installation has no guest files. They move with ui/flutter on
// upgrade, including recovery from an interrupted swap.
var linuxGuestFiles = []string{
	"ui/flutter/data/engine-next/digitalis/SHA256SUMS",
	"ui/flutter/data/engine-next/kernelsu/3.3.2/android16-6.12/ksuinit",
}

func linuxArchive(t *testing.T, v Version, extra ...tar.Header) []byte {
	t.Helper()
	var data bytes.Buffer
	gz := gzip.NewWriter(&data)
	tw := tar.NewWriter(gz)
	top := "ModAVD-" + v.Display() + "-linux-x64/"
	add := func(h tar.Header, raw []byte) {
		h.Size = int64(len(raw))
		if err := tw.WriteHeader(&h); err != nil {
			t.Fatal(err)
		}
		if len(raw) > 0 {
			if _, err := tw.Write(raw); err != nil {
				t.Fatal(err)
			}
		}
	}
	add(tar.Header{Name: top + "sdk/", Typeflag: tar.TypeDir}, nil)
	files := map[string]bundleFile{}
	names := append([]string{"README.md", "README.en.md", "ui/fishtank/lib64/libsample.so.1"}, bundleRequired...)
	if v == newLinux {
		names = append(names, linuxGuestFiles...)
	}
	for _, name := range names {
		raw := []byte(name + " " + v.String())
		files[name] = bundleFile{Size: int64(len(raw)), SHA256: fmt.Sprintf("%x", sha256.Sum256(raw))}
		add(tar.Header{Name: top + name, Mode: 0755}, raw)
	}
	link := "ui/fishtank/lib64/libsample.so"
	files[link] = bundleFile{Link: "libsample.so.1"}
	add(tar.Header{Name: top + link, Typeflag: tar.TypeSymlink, Linkname: "libsample.so.1"}, nil)
	raw, err := json.Marshal(map[string]any{"version": v.Display(), "platform": "linux-x64", "files": files})
	if err != nil {
		t.Fatal(err)
	}
	add(tar.Header{Name: top + bundleManifest, Mode: 0644}, raw)
	for _, h := range extra {
		h.Name = top + h.Name
		add(h, nil)
	}
	if err := tw.Close(); err != nil {
		t.Fatal(err)
	}
	if err := gz.Close(); err != nil {
		t.Fatal(err)
	}
	return data.Bytes()
}

func releaseInfo(archive []byte) string {
	return fmt.Sprintf(`{"tag_name":"v0.62.0","assets":[{"name":"ModAVD-0.62.0-linux-x64.tar.gz","size":%d,"digest":"sha256:%x","state":"uploaded"}]}`, len(archive), sha256.Sum256(archive))
}

func TestLinuxCandidate(t *testing.T) {
	item := releaseInfo([]byte("data"))
	raw := `[{"tag_name":"v0.64.0","assets":[{"name":"ModAVD-0.64.0-win-x64.zip"}]},` +
		strings.ReplaceAll(strings.Replace(item, "{", `{"prerelease":true,`, 1), "0.62.0", "0.63.0") + "," +
		strings.ReplaceAll(strings.Replace(item, "{", `{"draft":true,`, 1), "0.62.0", "0.65.0") + "," + item + "]"
	got, err := linuxCandidate([]byte(raw), oldLinux)
	if err != nil || got == nil || got.version != newLinux {
		t.Fatalf("selected %+v, %v", got, err)
	}
	if got, err = linuxCandidate([]byte(raw), newLinux); got != nil || err != nil {
		t.Fatal("offered downgrade or same version", got, err)
	}
	for _, bad := range []string{strings.Replace(item, "sha256:", "", 1), strings.Replace(item, `"size":4`, `"size":0`, 1), item + "," + item} {
		if _, err := linuxCandidate([]byte("["+bad+"]"), oldLinux); err == nil {
			t.Fatal("accepted invalid release", bad)
		}
	}
}

func TestLinuxArchiveBoundaries(t *testing.T) {
	for _, bad := range []tar.Header{
		{Name: "../outside"}, {Name: "sdk/emulator/qemu"}, {Name: "instances/data"}, {Name: "mas-avd.json"},
		{Name: "ui/flutter/../config"}, {Name: "ui/flutter/extra"}, {Name: "modavd"},
		{Name: "ui/flutter/dev", Typeflag: tar.TypeFifo},
		{Name: "ui/flutter/link", Typeflag: tar.TypeLink, Linkname: "modavd"},
		{Name: "ui/fishtank/lib64/link", Typeflag: tar.TypeSymlink, Linkname: "../../etc"},
	} {
		dst := filepath.Join(t.TempDir(), "stage")
		if err := unpackBundle(t.Context(), bytes.NewReader(linuxArchive(t, newLinux, bad)), dst, newLinux); err == nil {
			t.Fatalf("accepted %v", bad)
		}
		if _, err := os.Lstat(filepath.Join(dst, "..", "outside")); !errors.Is(err, os.ErrNotExist) {
			t.Fatal("wrote outside stage")
		}
	}
	raw := linuxArchive(t, newLinux)
	if err := unpackBundle(t.Context(), bytes.NewReader(raw), t.TempDir(), oldLinux); err == nil {
		t.Fatal("accepted wrong version")
	}
	if err := unpackBundle(t.Context(), bytes.NewReader(raw[:len(raw)-5]), t.TempDir(), newLinux); err == nil {
		t.Fatal("accepted truncated gzip")
	}
}

func testLinuxBundle(t *testing.T) (*LinuxBundle, string) {
	t.Helper()
	root := t.TempDir()
	if err := unpackBundle(t.Context(), bytes.NewReader(linuxArchive(t, oldLinux)), root, oldLinux); err != nil {
		t.Fatal(err)
	}
	for _, name := range []string{"mas-avd.json", "sdk/emulator/local", "instances/data", "ui/other/user"} {
		path := filepath.Join(root, name)
		if err := os.MkdirAll(filepath.Dir(path), 0755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(path, []byte("untouched"), 0600); err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() {
			if data, err := os.ReadFile(path); err != nil || string(data) != "untouched" {
				t.Errorf("lost %s", name)
			}
		})
	}
	b := NewLinuxBundle(root)
	raw := linuxArchive(t, newLinux)
	info := []byte("[" + releaseInfo(raw) + "]")
	b.client.HTTP.Transport = bundleTransport(func(req *http.Request) (*http.Response, error) {
		var body []byte
		switch req.URL.String() {
		case githubReleases + "?per_page=100":
			body = info
		case "https://github.com/ModAVD/ModAVD/releases/download/v0.62.0/ModAVD-0.62.0-linux-x64.tar.gz":
			body = raw
		default:
			return nil, fmt.Errorf("unexpected request %v", req.URL)
		}
		return &http.Response{StatusCode: 200, Body: io.NopCloser(bytes.NewReader(body)), ContentLength: int64(len(body))}, nil
	})
	st, err := b.Check(t.Context())
	if err != nil || !st.UpdateAvailable || st.PackageID == "" {
		t.Fatalf("check: %+v %v", st, err)
	}
	return b, st.PackageID
}

func stageLinuxBundle(t *testing.T) *LinuxBundle {
	t.Helper()
	b, id := testLinuxBundle(t)
	var downloaded bool
	finish, err := b.Prepare(t.Context(), id, func(p Progress) {
		if p.Stage == "downloading" && p.Done == p.Total {
			downloaded = true
		}
	})
	if err != nil || !downloaded {
		t.Fatalf("download %v, %v", downloaded, err)
	}
	finish(true)
	return b
}

func checkLinuxBundle(t *testing.T, b *LinuxBundle, want Version) {
	t.Helper()
	m, err := readBundle(b.root)
	if err != nil || m.Version != want.Display() {
		t.Fatalf("manifest %+v, %v", m, err)
	}
	if err := verifyBundle(t.Context(), b.root, m); err != nil {
		t.Fatal(err)
	}
	for _, name := range linuxGuestFiles {
		_, present := m.Files[name]
		if present != (want == newLinux) {
			t.Fatalf("guest file %s present=%t after exchange to %s", name, present, want)
		}
	}
	if _, err := os.Stat(filepath.Join(b.root, exchangeDir)); !errors.Is(err, os.ErrNotExist) {
		t.Fatal("journal still present")
	}
}

func TestLinuxUpdateHandshakeAndRecovery(t *testing.T) {
	for _, mode := range []string{"connected", "exec-failed", "frontend-failed", "interrupted", "still-open"} {
		t.Run(mode, func(t *testing.T) {
			b := stageLinuxBundle(t)
			checkLinuxBundle(t, b, oldLinux)
			fail := errors.New("exec failed")
			restarts := 0
			restart := func() error { restarts++; return fail }
			warn := func(error) {}
			switch mode {
			case "still-open":
				if err := b.Finish(false, restart, warn); err == nil || restarts != 0 {
					t.Fatal("swapped with window open")
				}
			case "exec-failed":
				if err := b.Finish(true, restart, warn); !errors.Is(err, fail) || restarts != 2 {
					t.Fatal("did not relaunch old version", err)
				}
			case "interrupted":
				plan, err := b.exchangePlan(b.stage)
				if err != nil {
					t.Fatal(err)
				}
				dir := filepath.Join(b.root, exchangeDir)
				if err := os.Rename(b.stage, dir); err != nil {
					t.Fatal(err)
				}
				// Simulate an interruption before the launcher is exchanged.
				delete(plan.Units, "modavd-gui")
				if err := b.exchange(dir, plan, true); err == nil {
					t.Fatal("did not simulate interruption")
				}
				if again, err := NewLinuxBundle(b.root).Recover(); !again || err != nil {
					t.Fatal("recovery", err)
				}
			default:
				if err := b.install(b.stage); err != nil {
					t.Fatal(err)
				}
				next := NewLinuxBundle(b.root)
				if again, err := next.Recover(); again || err != nil {
					t.Fatal("relaunch", err)
				}
				if mode == "connected" {
					if err := next.Connected(); err != nil {
						t.Fatal(err)
					}
					checkLinuxBundle(t, next, newLinux)
					return
				}
				if err := next.Finish(true, restart, warn); !errors.Is(err, fail) || restarts != 1 {
					t.Fatal("expected rollback", err)
				}
			}
			checkLinuxBundle(t, b, oldLinux)
		})
	}
}

func TestLinuxUpdatePreservesLocalChanges(t *testing.T) {
	b, id := testLinuxBundle(t)
	prepare := func(id string) error {
		finish, err := b.Prepare(t.Context(), id, func(Progress) {})
		if err == nil {
			finish(false)
		}
		return err
	}
	if err := prepare(id + "0"); err == nil {
		t.Fatal("changed approval accepted")
	}
	if err := prepare(id); err != nil {
		t.Fatal(err)
	}
	if files, _ := filepath.Glob(filepath.Join(b.root, ".modavd-*")); len(files) != 0 {
		t.Fatal("discard kept stage", files)
	}
	path := filepath.Join(b.root, "ui/flutter/notes.txt")
	if err := os.WriteFile(path, []byte("user"), 0600); err != nil {
		t.Fatal(err)
	}
	if err := prepare(id); err == nil {
		t.Fatal("accepted untracked data in managed unit")
	}
	if err := os.Remove(path); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(b.root, "modavd"), []byte("modified"), 0755); err != nil {
		t.Fatal(err)
	}
	if err := prepare(id); err == nil {
		t.Fatal("accepted local modification")
	}
}

func TestLinuxRejectsCorruptDownload(t *testing.T) {
	b, id := testLinuxBundle(t)
	original := b.client.HTTP.Transport
	b.client.HTTP.Transport = bundleTransport(func(req *http.Request) (*http.Response, error) {
		res, err := original.RoundTrip(req)
		if err == nil && req.URL.Host == "github.com" {
			res.Body = io.NopCloser(strings.NewReader(strings.Repeat("x", int(res.ContentLength))))
		}
		return res, err
	})
	if _, err := b.Prepare(t.Context(), id, func(Progress) {}); err == nil || !strings.Contains(err.Error(), "SHA-256") {
		t.Fatal("checksum", err)
	}
	checkLinuxBundle(t, b, oldLinux)
}
