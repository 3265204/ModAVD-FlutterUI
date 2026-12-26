//go:build linux && amd64 && modavd_unity_lab

package emu

import (
	"os"
	"path/filepath"
	"strconv"
	"strings"

	"golang.org/x/sys/unix"
)

// Count unique open KVM vCPUs, not threads merely called QEMU or busy
// renderer workers. A partially identified thread set must never be pinned.
func kvmCount(dir string) int {
	fds, err := os.ReadDir(filepath.Join(dir, "fd"))
	if err != nil {
		return 0
	}
	ids := make(map[int]bool)
	for _, fd := range fds {
		name, e := os.Readlink(filepath.Join(dir, "fd", fd.Name()))
		if e != nil && !os.IsNotExist(e) {
			return 0
		}
		s, ok := strings.CutPrefix(name, "anon_inode:kvm-vcpu:")
		if !ok {
			continue
		}
		id, err := strconv.Atoi(s)
		if err != nil || id < 0 || strconv.Itoa(id) != s {
			return 0
		}
		ids[id] = true
	}
	return len(ids)
}

func unnamedKVMWorkers(dir string) []frameWorker {
	n := kvmCount(dir)
	if n < 1 || n > 1024 {
		return nil
	}
	tasks, err := os.ReadDir(filepath.Join(dir, "task"))
	if err != nil {
		return nil
	}
	workers := make([]frameWorker, 0, n)
	for _, entry := range tasks {
		if !entry.IsDir() {
			continue
		}
		path := filepath.Join(dir, "task", entry.Name())
		t, ok := readFrameTask(path)
		if !ok || t.guest <= 0 {
			continue
		}
		w := frameWorker{dir: path, task: t}
		if !w.read() || w.task.guest < t.guest {
			return nil
		}
		workers = append(workers, w)
	}
	if len(workers) != n {
		return nil
	}
	return workers
}

type ccdAffinity struct {
	get func(int, *unix.CPUSet) error
	set func(int, *unix.CPUSet) error
}

var nativeCCDAffinity = ccdAffinity{unix.SchedGetaffinity, unix.SchedSetaffinity}

type ccdThread struct {
	task              frameTask
	dir               string
	tid               int
	original, applied unix.CPUSet
}

type ccdBinding struct {
	threads []ccdThread
	groups  []ccdNode
	ops     ccdAffinity
	active  int
}

func (t ccdThread) matches(ops ccdAffinity, expected unix.CPUSet) bool {
	var actual unix.CPUSet
	if ops.get(t.tid, &actual) != nil || actual != expected {
		return false
	}
	live, ok := readFrameTask(t.dir)
	return ok && live.start == t.task.start && live.name == t.task.name && live.guest >= t.task.guest
}

func newCCDBinding(workers []frameWorker, groups []ccdNode, ops ccdAffinity) *ccdBinding {
	b := &ccdBinding{active: -1, ops: ops}
	var common unix.CPUSet
	common.Fill()
	for _, w := range workers {
		id, err := strconv.Atoi(filepath.Base(w.dir))
		t := ccdThread{task: w.task, dir: w.dir, tid: id}
		if err != nil || id <= 1 || w.task.guest <= 0 || ops.get(id, &t.original) != nil || t.original.Count() == 0 {
			return nil
		}
		t.applied = t.original
		common = cpuIntersect(common, t.original)
		b.threads = append(b.threads, t)
	}
	b.groups = eligibleCCDs(groups, common, len(workers))
	if len(b.groups) == 0 {
		return nil
	}
	return b
}

func (b *ccdBinding) intact() bool {
	for _, t := range b.threads {
		if !t.matches(b.ops, t.applied) {
			return false
		}
	}
	return true
}

// Restore only our own last verified selections. Do not undo a later
// taskset, a cpuset restriction, or touch a recycled thread ID.
func (b *ccdBinding) restore() bool {
	ok := true
	for i := range b.threads {
		t := &b.threads[i]
		if t.applied == t.original {
			continue
		}
		if !t.matches(b.ops, t.applied) || b.ops.set(t.tid, &t.original) != nil || !t.matches(b.ops, t.original) {
			ok = false
			continue
		}
		t.applied = t.original
	}
	b.active = -1
	return ok
}

func (b *ccdBinding) bind(id int) bool {
	for _, g := range b.groups {
		if g.ID != id {
			continue
		}
		for i := range b.threads {
			t := &b.threads[i]
			if !t.matches(b.ops, t.applied) || cpuIntersect(g.set, t.original) != g.set {
				b.restore()
				return false
			}
			if t.applied == g.set {
				continue
			}
			if b.ops.set(t.tid, &g.set) != nil {
				b.restore()
				return false
			}
			t.applied = g.set
			if !t.matches(b.ops, t.applied) {
				b.restore()
				return false
			}
		}
		b.active = id
		return true
	}
	return false
}

func activeCCD(workers []frameWorker, groups []ccdNode, ops ccdAffinity) *int {
	if len(workers) == 0 {
		return nil
	}
	var common unix.CPUSet
	for i, w := range workers {
		id, e := strconv.Atoi(filepath.Base(w.dir))
		var set unix.CPUSet
		if e != nil || id <= 1 || ops.get(id, &set) != nil || set.Count() == 0 {
			return nil
		}
		if i == 0 {
			common = set
		} else if set != common {
			return nil
		}
	}
	for _, g := range eligibleCCDs(groups, common, len(workers)) {
		if g.set == common {
			id := g.ID
			return &id
		}
	}
	return nil
}
