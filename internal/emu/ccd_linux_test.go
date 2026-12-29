//go:build linux && amd64

package emu

import (
	"fmt"
	"math"
	"os"
	"path/filepath"
	"reflect"
	"runtime"
	"strconv"
	"strings"
	"testing"
	"time"

	"golang.org/x/sys/unix"
)

func ccdPut(t *testing.T, base, name, content string) {
	t.Helper()
	p := filepath.Join(base, name)
	if e := os.MkdirAll(filepath.Dir(p), 0700); e != nil {
		t.Fatal(e)
	}
	if e := os.WriteFile(p, []byte(content+"\n"), 0600); e != nil {
		t.Fatal(e)
	}
}

func fakeRyzen(t *testing.T, dir string) []ccdNode {
	t.Helper()
	ccdPut(t, dir, "online", "0-7")
	for i := 0; i < 8; i++ {
		path := filepath.Join(dir, fmt.Sprintf("cpu%d", i))
		ccdPut(t, path, "cache/index3/type", "Unified")
		ccdPut(t, path, "cache/index3/level", "3")
		id := i % 4 / 2
		ccdPut(t, path, "cache/index3/id", strconv.Itoa(id))
		ccdPut(t, path, "cache/index3/shared_cpu_list", []string{"0-1,4-5", "2-3,6-7"}[id])
		ccdPut(t, path, "topology/thread_siblings_list", fmt.Sprintf("%d,%d", i%4, i%4+4))
	}
	g := ccdLayout(dir)
	if len(g) != 2 || g[0].Cores != 2 || g[1].Cores != 2 || g[0].CPUs != "0-1,4-5" || g[1].CPUs != "2-3,6-7" {
		t.Fatal(g)
	}
	return g
}
func TestCCDTopology(t *testing.T) {
	for _, invalid := range []string{"", "-1", "1,1", "2-1", "1-", "0-1024", "2,4-6,5", "1,+2", "0-2,", "2-3-4"} {
		if _, ok := cpuList(invalid); ok {
			t.Fatal(invalid)
		}
	}
	dir := t.TempDir()
	g := fakeRyzen(t, dir)
	s, _ := cpuList("0,4,2-3")
	if a := eligibleCCDs(g, s, 2); len(a) != 1 || a[0].ID != 1 || a[0].set.Count() != 2 {
		t.Fatal(a)
	}
	if a := eligibleCCDs(g, s, 3); len(a) != 0 {
		t.Fatal("overcommitted a CCD")
	}
	ccdPut(t, dir, "cpu4/topology/thread_siblings_list", "4")
	if ccdLayout(dir) != nil {
		t.Fatal("accepted asymmetric sibling data")
	}
	ccdPut(t, dir, "cpu4/topology/thread_siblings_list", "0,4")
	ccdPut(t, dir, "cpu1/cache/index3/shared_cpu_list", "0-2,4-5")
	if ccdLayout(dir) != nil {
		t.Fatal("accepted inconsistent topology")
	}
}

func TestCCDChoice(t *testing.T) {
	g := fakeRyzen(t, t.TempDir())
	now := time.Unix(100, 0)
	p := ccdChooser{since: now}
	auto := func(dt int, a, b float64) int {
		return p.choose(g, "auto", 0, map[int]float64{0: a, 1: b}, now.Add(time.Duration(dt)*time.Second))
	}
	if p.choose(g, "auto", -1, map[int]float64{0: .9, 1: .3}, now) != 1 {
		t.Fatal("first assignment")
	}
	for _, n := range []int{2, 4, 6, 28} {
		if auto(n, .9, .1) != 0 {
			t.Fatal("no early switch")
		}
	}
	if auto(30, .9, .1) != 1 {
		t.Fatal("no migration after dwell")
	}
	if auto(32, .8, .1) != 0 || auto(34, .22, .14) != 0 || auto(36, .8, .1) != 0 || auto(38, .8, .1) != 0 || auto(40, .8, .1) != 1 {
		t.Fatal("sustained imbalance")
	}
	if p.choose(g, "auto", 1, nil, now) != 1 || p.choose(g, "1", 0, nil, now) != 1 || p.choose(g, "100", 0, nil, now) != -1 {
		t.Fatal("invalid sample or manual control")
	}
}

func TestCCDLoadAccounting(t *testing.T) {
	g := fakeRyzen(t, t.TempDir())
	a := ccdSample{at: time.Now(), ticks: map[int]cpuUsage{}}
	b := ccdSample{at: a.at.Add(time.Second), run: 2e9, ticks: map[int]cpuUsage{}}
	for i := 0; i < 8; i++ {
		a.ticks[i] = cpuUsage{}
		b.ticks[i] = cpuUsage{100, 65}
		if g[0].set.IsSet(i) {
			b.ticks[i] = cpuUsage{100, 30}
		}
	}
	if got := ccdLoads(g, a, b, 0); math.Abs(got[0]-.20) > .0001 || math.Abs(got[1]-.35) > .0001 {
		t.Fatal(got)
	}
	if got := ccdLoads(g, a, b, -1); math.Abs(got[0]-.70) > .0001 {
		t.Fatal(got)
	}
	delete(b.ticks, 5)
	if ccdLoads(g, a, b, 0) != nil {
		t.Fatal("partial CPU sample")
	}
	if got := ccdTicks("cpu 0\ncpu0 20 1 19 55 1 1 2 1 15 10\n"); got[0] != (cpuUsage{100, 56}) {
		t.Fatal(got)
	}
	if ccdTicks("cpu0 11 2") != nil || ccdTicks("cpu0 0 0 0 0 0 0 0 x") != nil {
		t.Fatal("malformed ticks")
	}
}

func fakeCCDTask(t *testing.T, dir string, tid, start, guest int) {
	t.Helper()
	fields := strings.Fields(strings.Repeat("0 ", 41))
	fields[0], fields[19], fields[40] = "R", strconv.Itoa(start), strconv.Itoa(guest)
	p := filepath.Join(dir, "task", strconv.Itoa(tid))
	ccdPut(t, p, "stat", fmt.Sprintf("%d (qemu-system-x86) %s", tid, strings.Join(fields, " ")))
	ccdPut(t, p, "schedstat", "450000000 3000000 8")
}
func fakeKVM(t *testing.T, dir string) []frameWorker {
	t.Helper()
	if e := os.MkdirAll(filepath.Join(dir, "fd"), 0700); e != nil {
		t.Fatal(e)
	}
	for i := 0; i < 2; i++ {
		if e := os.Symlink("anon_inode:kvm-vcpu:"+strconv.Itoa(i), filepath.Join(dir, "fd", strconv.Itoa(i+5))); e != nil {
			t.Fatal(e)
		}
		fakeCCDTask(t, dir, 51+i, i+1, 3)
	}
	fakeCCDTask(t, dir, 53, 3, 0)
	w := unnamedKVMWorkers(dir)
	if len(w) != 2 {
		t.Fatal("missing anonymous KVM workers")
	}
	return w
}
func TestCCDKVMIdentification(t *testing.T) {
	dir := t.TempDir()
	fakeKVM(t, dir)
	fakeCCDTask(t, dir, 53, 3, 1)
	if unnamedKVMWorkers(dir) != nil {
		t.Fatal("ambiguous guest activity")
	}
	fakeCCDTask(t, dir, 53, 3, 0)
	fakeCCDTask(t, dir, 52, 2, 0)
	if unnamedKVMWorkers(dir) != nil {
		t.Fatal("partial identification")
	}
}

func TestCCDBindRestore(t *testing.T) {
	for _, action := range []string{"manual", "partial", "external", "reused", "narrow"} {
		t.Run(action, func(t *testing.T) {
			dir := t.TempDir()
			workers := fakeKVM(t, dir)
			groups := fakeRyzen(t, t.TempDir())
			original, _ := cpuList("0-7")
			if action == "narrow" {
				original, _ = cpuList("0-3")
			}
			actual := map[int]unix.CPUSet{51: original, 52: original, 53: original}
			ops := ccdAffinity{
				get: func(id int, set *unix.CPUSet) error { *set = actual[id]; return nil },
				set: func(id int, set *unix.CPUSet) error {
					if id == 53 {
						t.Fatal("renderer touched")
					}
					if action == "partial" && id == 52 && *set != original {
						return unix.EPERM
					}
					actual[id] = *set
					return nil
				},
			}
			b := newCCDBinding(workers, groups, ops)
			if b == nil || activeCCD(workers, groups, ops) != nil {
				t.Fatal("unexpected initial state")
			}
			if action == "partial" {
				if b.bind(0) || actual[51] != original || actual[52] != original {
					t.Fatal("no rollback")
				}
				return
			}
			if !b.bind(0) || !b.intact() || !b.bind(1) {
				t.Fatal("cannot bind")
			}
			for _, id := range []int{51, 52} {
				if actual[id] != cpuIntersect(groups[1].set, original) {
					t.Fatal("unexpected CPU mask")
				}
			}
			if active := activeCCD(workers, groups, ops); active == nil || *active != 1 {
				t.Fatal("incorrect readback")
			}
			switch action {
			case "external":
				actual[51] = groups[0].set
			case "reused":
				fakeCCDTask(t, dir, 51, 101, 4)
			}
			was := actual[51]
			clean := b.restore()
			if action == "external" || action == "reused" {
				if clean || actual[51] != was {
					t.Fatal("overwrote a new owner")
				}
			} else if !clean || actual[51] != original {
				t.Fatal("restore failed")
			}
			if actual[52] != original || actual[53] != original {
				t.Fatal("collateral changes")
			}
		})
	}
}

// The only native affinity changes in this test are on this test's own
// locked OS thread. Exercise kernel readback and restore its original mask.
func TestCCDNativeThread(t *testing.T) {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	tid := unix.Gettid()
	var before unix.CPUSet
	if unix.SchedGetaffinity(tid, &before) != nil {
		t.Skip("no native affinity")
	}
	defer func() {
		if e := unix.SchedSetaffinity(tid, &before); e != nil {
			t.Fatal(e)
		}
	}()
	groups := eligibleCCDs(hostCCDs(), before, 1)
	if len(groups) < 2 {
		t.Skip("needs two available groups")
	}
	root := t.TempDir()
	fakeCCDTask(t, root, tid, 77, 9)
	path := filepath.Join(root, "task", strconv.Itoa(tid))
	task, _ := readFrameTask(path)
	workers := []frameWorker{{dir: path, task: task}}
	b := newCCDBinding(workers, groups, nativeCCDAffinity)
	if b == nil {
		t.Fatal("no binding")
	}
	for _, g := range groups {
		if !b.bind(g.ID) {
			t.Fatal("kernel refused")
		}
		if active := activeCCD(workers, groups, nativeCCDAffinity); active == nil || *active != g.ID {
			t.Fatal("readback mismatch")
		}
		t.Log("verified native CPU mask", g.CPUs)
	}
	if !b.restore() {
		t.Fatal("restore refused")
	}
	var after unix.CPUSet
	if unix.SchedGetaffinity(tid, &after) != nil || before != after {
		t.Fatal("incorrect final affinity")
	}
}

func TestCCDSettings(t *testing.T) {
	old := hostCCDs
	groups := fakeRyzen(t, t.TempDir())
	hostCCDs = func() []ccdNode { return groups }
	defer func() { hostCCDs = old }()
	m := bootTestManager(t)
	i := 2
	if _, e := m.Create(t.Context(), CreateRequest{Index: &i, filesOnly: true}); e != nil {
		t.Fatal(e)
	}
	rec, err := m.Info(t.Context(), i)
	if err != nil || rec.Config.CCDAffinity != "off" || rec.Config.CCDGroups == nil || len(*rec.Config.CCDGroups) != 2 {
		t.Fatal("default", err)
	}
	for _, mode := range []string{"", "2", "-1", "01", "+1", "AUTO", "0-7,16-23", "0 --options"} {
		fps := 144
		if _, e := m.Update(t.Context(), i, UpdateRequest{CCDAffinity: &mode, FPS: &fps}); e == nil {
			t.Fatal("accepted", mode)
		}
	}
	for _, mode := range []string{"auto", "1", "0", "off"} {
		res, e := m.Update(t.Context(), i, UpdateRequest{CCDAffinity: &mode})
		if e != nil || res.AppliesNextBoot || res.Instance.Config.CCDAffinity != mode || len(res.Applied) != 1 || res.Applied["ccd_affinity"] != mode {
			t.Fatal("live setting", mode, e)
		}
		cfg := res.Instance.Config
		cfg.CCDAffinity = "off"
		if !reflect.DeepEqual(cfg, rec.Config) {
			t.Fatal("unrelated setting changed")
		}
	}
	if m.Root.InstanceMeta(i).Get(ccdKey) != nil {
		t.Fatal("off left stale metadata")
	}
}

func TestCCDSMTCapacity(t *testing.T) {
	groups := fakeRyzen(t, t.TempDir())
	full, _ := cpuList("0-7")
	choices := []CCDGroup{groups[0].CCDGroup, groups[1].CCDGroup}
	for n := 1; n <= 6; n++ {
		g := eligibleCCDs(groups, full, n)
		if (n <= 4) != (len(g) == 2) || (n > 4) != exceedsCCDCapacity("auto", n, choices) {
			t.Fatal(n, g)
		}
	}
	choices[0].Logical = 2
	if !exceedsCCDCapacity("0", 3, choices) || exceedsCCDCapacity("1", 3, choices) || exceedsCCDCapacity("auto", 3, choices) || exceedsCCDCapacity("off", 9, choices) {
		t.Fatal(choices)
	}
	narrow, _ := cpuList("0,4")
	if len(eligibleCCDs(groups, narrow, 2)) != 0 {
		t.Fatal("one physical core incorrectly counted twice")
	}
}
