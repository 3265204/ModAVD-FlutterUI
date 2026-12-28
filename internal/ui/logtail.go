package ui

import (
	"bytes"
	"context"
	"errors"
	"io"
	"io/fs"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"

	"modavd/internal/adb"
	"modavd/internal/errs"
	"modavd/internal/root"
)

const (
	defaultLogLines = 300
	maxLogLines     = 10000
	// maxLogTail: a logcat grows by megabytes a minute; the page only shows the end.
	maxLogTail = 1 << 20
)

var bootLogName = regexp.MustCompile(`^mas_([0-9])-([0-9]{8}-[0-9]{6})((?:-[0-9]+)?\.log|-bootfail)$`)

func (s *server) handleRecentInstances(w http.ResponseWriter, _ *http.Request) {
	dir := s.root.LogsDir()
	entries, err := os.ReadDir(dir)
	if err != nil && !errors.Is(err, fs.ErrNotExist) {
		writeError(w, errs.Wrap(errs.Internal, err, "读不了日志文件夹 "+dir+": "+err.Error()))
		return
	}
	now := time.Now()
	since := now.Add(-7 * 24 * time.Hour)
	var recent [root.MaxIndex + 1]bool
	for _, e := range entries {
		m := bootLogName.FindStringSubmatch(e.Name())
		if m == nil || (m[3] == "-bootfail" && !e.IsDir()) || (m[3] != "-bootfail" && !e.Type().IsRegular()) {
			continue
		}
		i, _ := strconv.Atoi(m[1])
		if !root.ValidIndex(i) || recent[i] {
			continue
		}
		boot, err := time.ParseInLocation("20060102-150405", m[2], time.Local)
		recent[i] = err == nil && !boot.Before(since) && !boot.After(now)
	}
	indices := []int{}
	for i, found := range recent {
		if found {
			indices = append(indices, i)
		}
	}
	writeJSON(w, http.StatusOK, struct {
		Instances []int `json:"instances"`
	}{indices})
}

// handleLog is GET /api/instances/{i}/log?kind=emulator|logcat|crash&lines=N.
func (s *server) handleLog(w http.ResponseWriter, r *http.Request) {
	i, ok := pathIndex(w, r)
	if !ok {
		return
	}
	q := r.URL.Query()
	kind := q.Get("kind")
	if kind == "" {
		kind = "emulator"
	}
	live := root.CurrentPlatform().Linux()
	if kind != "emulator" && kind != "logcat" && (kind != "crash" || !live) {
		writeError(w, errs.Newf(errs.InvalidArgument, "不支持的日志类型 %q", kind))
		return
	}
	lines := defaultLogLines
	if v := q.Get("lines"); v != "" {
		n, err := strconv.Atoi(v)
		if err != nil || n < 1 || n > maxLogLines {
			writeError(w, errs.Newf(errs.InvalidArgument, "lines 要是 1–%d 的整数（给的是 %q）", maxLogLines, v))
			return
		}
		lines = n
	}
	text, err := s.logText(r.Context(), i, kind, lines, live)
	if err != nil {
		writeError(w, err)
		return
	}
	h := w.Header()
	h.Set("Content-Type", "text/plain; charset=utf-8")
	h.Set("Cache-Control", "no-store")
	w.WriteHeader(http.StatusOK)
	io.WriteString(w, text)
}

// Stock Linux boots have no background logcat writer. Take a snapshot only
// when requested, and never pass an old file off as a successful live read.
func (s *server) logText(ctx context.Context, i int, kind string, lines int, live bool) (string, error) {
	stopped := false
	if live && kind != "emulator" {
		ctx, cancel := context.WithTimeout(ctx, 8*time.Second)
		defer cancel()
		in, err := s.mgr.Info(ctx, i)
		if err != nil && (kind != "logcat" || errs.CodeOf(err) != errs.NotFound) {
			return "", err
		}
		if err == nil && in.Running {
			if in.Serial == "" {
				return "", errs.Newf(errs.NotReady, "实例 %d 的 adb 序列号还不可用", i)
			}
			return s.liveLogcat(ctx, i, in.Serial, kind, lines)
		}
		if kind == "crash" {
			return "", errs.Newf(errs.NotReady, "请先启动实例 %d 再查看 Android 日志", i)
		}
		// Deleted instances may still have archived logcat files.
		stopped = err == nil
	}
	path, err := newestLog(s.root.LogsDir(), i, kind)
	if err != nil {
		if stopped && errs.CodeOf(err) == errs.NotFound {
			return "", errs.Newf(errs.NotReady, "请先启动实例 %d 再查看 Android 日志", i)
		}
		return "", err
	}
	text, err := tailLines(path, lines, maxLogTail)
	if err != nil {
		return "", errs.Wrap(errs.Internal, err, "读不了日志 "+path+": "+err.Error())
	}
	return text, nil
}

// Keep only the tail while adb streams. A logcat entry can span many lines.
type logcatTail struct {
	buf bytes.Buffer
	cut bool
}

func (w *logcatTail) Write(p []byte) (int, error) {
	n := len(p)
	if excess := w.buf.Len() + n - maxLogTail; excess > 0 {
		// If the discarded prefix ends on a newline the first retained
		// line is complete, even when the cut falls between two writes.
		if excess <= w.buf.Len() {
			w.cut = w.buf.Next(excess)[excess-1] != '\n'
		} else {
			w.cut = p[n-maxLogTail-1] != '\n'
			w.buf.Reset()
			p = p[n-maxLogTail:]
		}
	}
	w.buf.Write(p)
	return n, nil
}

func (s *server) liveLogcat(ctx context.Context, i int, serial, kind string, lines int) (string, error) {
	read := func(buffers string, flags ...string) (string, error) {
		var out logcatTail
		opt := adb.RunOptions{
			Serial: serial, Stdout: &out, Reregister: true,
			TotalTimeout: true, Timeout: 5 * time.Second,
		}
		args := []string{"logcat", "-d", "-v", "threadtime", "-b", buffers}
		res := s.mgr.AdbRun(ctx, opt, append(args, flags...)...)
		if errors.Is(ctx.Err(), context.DeadlineExceeded) {
			return "", errs.Newf(errs.Timeout, "读取实例 %d 的 Android 日志超时", i)
		}
		if !res.OK() {
			return "", errs.Newf(errs.Internal, "读取实例 %d 的 Android 日志失败，请检查 adb 连接（退出码 %d）", i, res.Code)
		}
		return lastLogLines(out.buf.Bytes(), lines, out.cut), nil
	}
	if kind == "logcat" {
		return read("main,system,crash,events", "-t", strconv.Itoa(lines))
	}
	// Unity can catch SIGSEGV and only write E/CRASH to main (#580).
	// Filter the whole ring so other apps' traffic cannot crowd it out.
	crash, err := read("crash", "-t", strconv.Itoa(lines))
	if err != nil {
		return "", err
	}
	unity, err := read("main", "-s", "CRASH:E")
	if err != nil {
		if crash == "" {
			return "", err
		}
		unity = "--------- logcat -b main -s CRASH:E failed\n"
	}
	if crash == "" {
		return unity, nil
	}
	if unity == "" || lines == 1 {
		return crash, nil
	}
	// Keep the two sources grouped. Each gets at least half of the available
	// space if needed, but a small section leaves room for the other one.
	part := func(text, other string, n int) string {
		limit := max(maxLogTail/2, maxLogTail-len(other))
		start := max(0, len(text)-limit)
		otherLines := strings.Count(strings.TrimSuffix(other, "\n"), "\n") + 1
		want := max(n, lines-otherLines)
		return lastLogLines([]byte(text[start:]), want, start > 0 && text[start-1] != '\n')
	}
	return part(crash, unity, (lines+1)/2) + part(unity, crash, lines/2), nil
}

// newestLog is the newest (by modification time, then name) mas_<i>-*.log or logcat-mas_<i>-*.txt in dir; the names
// emu gives them.
func newestLog(dir string, i int, kind string) (string, error) {
	prefix, suffix, what := root.AvdName(i)+"-", ".log", "模拟器日志"
	if kind == "logcat" {
		prefix, suffix, what = "logcat-"+root.AvdName(i)+"-", ".txt", "客体日志（logcat）"
	}
	entries, err := os.ReadDir(dir)
	if err != nil && !errors.Is(err, fs.ErrNotExist) {
		return "", errs.Wrap(errs.Internal, err, "读不了日志文件夹 "+dir+": "+err.Error())
	}
	var best string
	var bestInfo fs.FileInfo
	for _, e := range entries {
		name := e.Name()
		if !e.Type().IsRegular() || !strings.HasPrefix(name, prefix) || !strings.HasSuffix(name, suffix) {
			continue
		}
		info, err := e.Info()
		if err != nil {
			continue
		}
		if bestInfo == nil || info.ModTime().After(bestInfo.ModTime()) ||
			(info.ModTime().Equal(bestInfo.ModTime()) && name > best) {
			best, bestInfo = name, info
		}
	}
	if best == "" {
		return "", errs.Newf(errs.NotFound, "实例 %d 还没有%s", i, what)
	}
	return filepath.Join(dir, best), nil
}

// tailLines returns the last n lines of the file, reading at most maxBytes from its end. A cut through a line drops
// that partial line; the text is made valid UTF-8 (the emulator may print in the ANSI code page).
func tailLines(path string, n int, maxBytes int64) (string, error) {
	f, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer f.Close()
	st, err := f.Stat()
	if err != nil {
		return "", err
	}
	size := st.Size()
	start := max(size-maxBytes, 0)
	buf := make([]byte, size-start)
	m, err := f.ReadAt(buf, start)
	if err != nil && !errors.Is(err, io.EOF) {
		return "", err
	}
	return lastLogLines(buf[:m], n, start > 0), nil
}

func lastLogLines(buf []byte, n int, partial bool) string {
	if partial {
		if k := bytes.IndexByte(buf, '\n'); k >= 0 {
			buf = buf[k+1:]
		} else {
			buf = nil
		}
	}
	// count n line ends back from the end, ignoring the end of the last line
	end := len(buf)
	if end > 0 && buf[end-1] == '\n' {
		end--
	}
	cut := 0
	for k, seen := end-1, 0; k >= 0; k-- {
		if buf[k] == '\n' {
			if seen++; seen == n {
				cut = k + 1
				break
			}
		}
	}
	text := root.DecodeUTF8Replace(buf[cut:])
	// Replacement characters can be wider than the invalid bytes they replaced.
	if start := len(text) - maxLogTail; start > 0 {
		if text[start-1] != '\n' {
			end := strings.IndexByte(text[start:], '\n')
			if end < 0 {
				return ""
			}
			start += end + 1
		}
		return text[start:]
	}
	return text
}
