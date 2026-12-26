//go:build linux && amd64 && modavd_unity_lab

package linux

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func writeScopeFile(t *testing.T, path, value string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(path), 0700); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(path, []byte(value+"\n"), 0600); err != nil {
		t.Fatal(err)
	}
}
func TestLabMemoryHeadroom(t *testing.T) {
	dir := t.TempDir()
	const uid = 123
	const enough = "MemAvailable: 8388608 kB\n"
	const quiet = "some avg10=1.0\nfull avg10=1.99 avg60=2.00 avg300=4.00 total=700"
	if labHasMemory(enough, quiet, dir, uid, 6144) {
		t.Fatal("missing cgroup")
	}
	slice := filepath.Join(dir, labSlice(uid))
	for p := slice; p != dir; p = filepath.Dir(p) {
		writeScopeFile(t, filepath.Join(p, "memory.current"), "1")
		writeScopeFile(t, filepath.Join(p, "memory.high"), "max")
		writeScopeFile(t, filepath.Join(p, "memory.max"), "max")
	}
	if !labHasMemory(enough, quiet, dir, uid, 6144) {
		t.Fatal("headroom boundary")
	}
	for _, raw := range []string{"", enough + enough, "MemAvailable: 8388607 kB", "MemAvailable: -1 kB", "MemAvailable: 99999999 MB"} {
		if labHasMemory(raw, quiet, dir, uid, 6144) {
			t.Fatal("bad available", raw)
		}
	}
	for _, raw := range []string{"", "full avg10=2.0", "full avg10=NaN", "full avg10=-1", "full avg10=0\nfull avg10=0"} {
		if labHasMemory(enough, raw, dir, uid, 6144) {
			t.Fatal("bad pressure", raw)
		}
	}
	for _, mb := range []int{0, 128, -1, 6145, 65537} {
		if labHasMemory(enough, quiet, dir, uid, mb) {
			t.Fatal("bad memory", mb)
		}
	}
	for p := slice; p != dir; p = filepath.Dir(p) {
		for _, file := range []string{"memory.high", "memory.max"} {
			for _, raw := range []string{"8589934592", "8589934593", "0", "error"} {
				writeScopeFile(t, filepath.Join(p, file), raw)
				if labHasMemory(enough, quiet, dir, uid, 6144) != (raw == "8589934593") {
					t.Fatal("ancestor budget", p, file, raw)
				}
			}
			writeScopeFile(t, filepath.Join(p, file), "max")
		}
	}
}
func TestLabScopeVerification(t *testing.T) {
	proc, cg := t.TempDir(), t.TempDir()
	const uid = 323
	const name = "modavd-render-21-3456.scope"
	path := filepath.Join(cg, labSlice(uid), name)
	self := "0::/" + labSlice(uid) + "/" + name
	writeScopeFile(t, filepath.Join(path, "memory.swap.max"), "1073741824")
	writeScopeFile(t, filepath.Join(path, "cgroup.procs"), "77\n18")
	check := func() bool { return labScopeMatches(proc, cg, uid, 77, "") }
	for _, raw := range []string{self + "/child", self + "\n" + self, strings.Replace(self, "user-323", "user-311", 1), self + "/../" + name, self} {
		writeScopeFile(t, filepath.Join(proc, "77/cgroup"), raw)
		if check() != (raw == self) {
			t.Fatal("name validation", raw)
		}
	}
	if labScopeMatches(proc, cg, uid, 77, "modavd-render-22-3456.scope") {
		t.Fatal("unrelated scope")
	}
	writeScopeFile(t, filepath.Join(path, "memory.swap.max"), "max")
	if check() {
		t.Fatal("missing swap cap")
	}
	writeScopeFile(t, filepath.Join(path, "memory.swap.max"), "1073741824")
	writeScopeFile(t, filepath.Join(path, "cgroup.procs"), "771")
	if check() {
		t.Fatal("not a member")
	}
}
