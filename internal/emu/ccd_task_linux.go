//go:build linux && amd64

package emu

import (
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

type frameTask struct {
	name  string
	start int64
	guest int64
}

func readFrameTask(dir string) (frameTask, bool) {
	b, err := os.ReadFile(filepath.Join(dir, "stat"))
	s := string(b)
	// comm can contain both spaces and parentheses.
	left, right := strings.IndexByte(s, '('), strings.LastIndexByte(s, ')')
	if err != nil || left < 1 || right <= left {
		return frameTask{}, false
	}
	f := strings.Fields(s[right+1:])
	if len(f) < 41 {
		return frameTask{}, false
	}
	start, e1 := strconv.ParseInt(f[19], 10, 64)
	// Field 43 (guest_time) advances only while executing a virtual CPU.
	// Some emulator builds leave every QEMU thread with the same comm.
	guest, e2 := strconv.ParseInt(f[40], 10, 64)
	return frameTask{name: s[left+1 : right], start: start, guest: guest}, e1 == nil && e2 == nil && start > 0 && guest >= 0
}

type frameWorker struct {
	dir              string
	task             frameTask
	running, waiting int64
}

func (w *frameWorker) read() bool {
	b, err := os.ReadFile(filepath.Join(w.dir, "schedstat"))
	fields := strings.Fields(string(b))
	if err != nil || len(fields) != 3 {
		return false
	}
	run, e1 := strconv.ParseInt(fields[0], 10, 64)
	wait, e2 := strconv.ParseInt(fields[1], 10, 64)
	task, ok := readFrameTask(w.dir)
	if !ok || task.start != w.task.start || task.name != w.task.name || task.guest < w.task.guest || e1 != nil || e2 != nil || run < w.running || wait < w.waiting {
		return false
	}
	w.task, w.running, w.waiting = task, run, wait
	return true
}
