package ui

import (
	"context"
	"io"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"unicode/utf8"

	"modavd/internal/adb"
	"modavd/internal/emu"
	"modavd/internal/errs"
	"modavd/internal/root"
)

type logBackend struct {
	backend
	running bool
	serial  string
	calls   []string
	output  []string
	failAt  int
	missing bool
}

func (b *logBackend) Info(context.Context, int) (*emu.InstanceInfo, error) {
	if b.missing {
		return nil, errs.New(errs.NotFound, "missing")
	}
	return &emu.InstanceInfo{Running: b.running, Serial: b.serial}, nil
}

func (b *logBackend) AdbRun(ctx context.Context, opt adb.RunOptions, args ...string) adb.Result {
	if _, ok := ctx.Deadline(); !ok || opt.Timeout <= 0 || opt.Serial == "" || opt.Serial != b.serial {
		panic("logcat requires the live serial and a deadline")
	}
	b.calls = append(b.calls, strings.Join(args, " "))
	if len(b.calls) == b.failAt {
		return adb.Result{Code: 1, Out: "private diagnostic details"}
	}
	io.WriteString(opt.Stdout, b.output[len(b.calls)-1])
	return adb.Result{}
}

func TestLinuxLogViewer(t *testing.T) {
	r := &root.Root{Dir: t.TempDir()}
	if err := os.MkdirAll(r.LogsDir(), 0700); err != nil {
		t.Fatal(err)
	}
	save := func(name string) {
		t.Helper()
		if err := os.WriteFile(filepath.Join(r.LogsDir(), name), []byte("saved\n"), 0600); err != nil {
			t.Fatal(err)
		}
	}
	request := func(b *logBackend, query string, status int, want string) {
		t.Helper()
		s := server{root: r, mgr: b}
		req := httptest.NewRequest("GET", "/api/instances/0/log?"+query, nil)
		req.SetPathValue("i", "0")
		w := httptest.NewRecorder()
		s.handleLog(w, req)
		if w.Code != status || strings.Contains(w.Body.String(), "private diagnostic details") {
			t.Fatalf("%s: %d %s", query, w.Code, w.Body.String())
		}
		if status == 200 && (w.Body.String() != want || w.Header().Get("Cache-Control") != "no-store") {
			t.Fatalf("%s: got %q headers %v", query, w.Body.String(), w.Header())
		}
	}
	b := &logBackend{running: true, serial: "emulator-31200", output: []string{"older\nline1\nline2\n"}}
	request(b, "kind=logcat&lines=2", 200, "line1\nline2\n")
	if len(b.calls) != 1 || b.calls[0] != "logcat -d -v threadtime -b main,system,crash,events -t 2" {
		t.Fatal(b.calls)
	}
	if files, err := os.ReadDir(r.LogsDir()); err != nil || len(files) != 0 {
		t.Fatal(files, err)
	}
	save("mas_0-20261201-010000.log")
	request(&logBackend{}, "kind=logcat", 422, "")
	request(&logBackend{missing: true}, "kind=logcat", 404, "")
	save("logcat-mas_0-20261201-010000.txt")
	request(&logBackend{}, "kind=emulator", 200, "saved\n")
	request(&logBackend{}, "kind=logcat", 200, "saved\n")
	request(&logBackend{missing: true}, "kind=logcat", 200, "saved\n")
	request(&logBackend{running: true}, "kind=logcat", 422, "")
	request(&logBackend{}, "kind=crash", 422, "")
	request(&logBackend{}, "kind=crash%20-c", 400, "")
	request(&logBackend{}, "kind=logcat&lines=0", 400, "")
	request(&logBackend{}, "kind=logcat&lines=10001", 400, "")
	request(&logBackend{running: true, serial: "emulator-31200", failAt: 1}, "kind=logcat", 500, "")
	b = &logBackend{running: true, serial: "emulator-31200", output: []string{"old\nnative\nstack\n", "old\nUnity\nSIGSEGV\n"}}
	request(b, "kind=crash&lines=4", 200, "native\nstack\nUnity\nSIGSEGV\n")
	if len(b.calls) != 2 || b.calls[0] != "logcat -d -v threadtime -b crash -t 4" || b.calls[1] != "logcat -d -v threadtime -b main -s CRASH:E" {
		t.Fatal(b.calls)
	}
	request(&logBackend{running: true, serial: "emulator-31200", output: []string{"", ""}}, "kind=crash", 200, "")
	request(&logBackend{running: true, serial: "emulator-31200", output: []string{"", "SIGSEGV\n"}}, "kind=crash", 200, "SIGSEGV\n")
	request(&logBackend{running: true, serial: "emulator-31200", output: []string{"native\n"}, failAt: 2}, "kind=crash", 200, "native\n--------- logcat -b main -s CRASH:E failed\n")
}

func TestLiveLogcatByteLimit(t *testing.T) {
	var out logcatTail
	for _, p := range []string{"first\n", strings.Repeat("x", maxLogTail+7) + "\n", "tail\xff\n中文\n"} {
		if n, err := out.Write([]byte(p)); n != len(p) || err != nil || out.buf.Len() > maxLogTail {
			t.Fatal(n, err, out.buf.Len())
		}
	}
	if got := lastLogLines(out.buf.Bytes(), 100, out.cut); !utf8.ValidString(got) || got != "tail�\n中文\n" {
		t.Errorf("tail: %.60q", got)
	}
}

func TestLogcatCutAtLineBoundary(t *testing.T) {
	body := strings.Repeat("a", maxLogTail-5) + "\nend\n"
	for _, chunks := range [][]string{{"discarded\n", body}, {"discarded\n" + body}} {
		var out logcatTail
		for _, chunk := range chunks {
			io.WriteString(&out, chunk)
		}
		if got := lastLogLines(out.buf.Bytes(), 2, out.cut); got != body {
			t.Fatalf("lost a complete line: kept %d of %d bytes", len(got), len(body))
		}
	}
}

func TestLiveLogcatDecodedByteLimit(t *testing.T) {
	bad := strings.Repeat("\xff\n", maxLogTail/2)
	got := lastLogLines([]byte(bad), maxLogTail, false)
	if len(got) != maxLogTail || !utf8.ValidString(got) || !strings.HasPrefix(got, "�\n") {
		t.Fatalf("invalid decoded tail: %d bytes", len(got))
	}
}

func TestLinuxCrashLogSharesBudget(t *testing.T) {
	b := &logBackend{running: true, serial: "emulator-31200", output: []string{
		strings.Repeat("n", maxLogTail/2-1) + "\n" + "native\n",
		strings.Repeat("u", maxLogTail/2-1) + "\n" + "unity\n",
	}}
	s := server{mgr: b}
	got, err := s.logText(context.Background(), 0, "crash", 10, true)
	if err != nil || got != "native\nunity\n" {
		t.Fatalf("crash log: %.80q %v", got, err)
	}
}
