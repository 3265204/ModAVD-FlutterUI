//go:build linux && amd64 && modavd_unity_lab

package emu

import (
	"os"
	"path/filepath"
	"slices"
	"strconv"
	"strings"
	"sync"

	"golang.org/x/sys/unix"
)

const cpuSystem = "/sys/devices/system/cpu"

type ccdNode struct {
	CCDGroup
	set      unix.CPUSet
	siblings []unix.CPUSet
}

func cpuList(s string) (unix.CPUSet, bool) {
	var set unix.CPUSet
	for _, span := range strings.Split(s, ",") {
		l, h, _ := strings.Cut(span, "-")
		if h == "" {
			h = l
		}
		a, e := strconv.Atoi(l)
		b, f := strconv.Atoi(h)
		if e != nil || f != nil || a < 0 || b < a || b >= 1024 || strconv.Itoa(a) != l || strconv.Itoa(b) != h || strings.HasSuffix(span, "-") {
			return unix.CPUSet{}, false
		}
		for n := a; n <= b; n++ {
			if set.IsSet(n) {
				return unix.CPUSet{}, false
			}
			set.Set(n)
		}
	}
	return set, set.Count() > 0
}

func cpuIntersect(a, b unix.CPUSet) unix.CPUSet {
	for i := range a {
		a[i] &= b[i]
	}
	return a
}

func readCPUText(path string) string {
	b, err := os.ReadFile(path)
	if err != nil {
		return ""
	}
	return strings.TrimSpace(string(b))
}

// On the test Ryzen each CCD is one unified L3. Derive the groups from
// shared_cpu_list instead of assuming a particular core count or SMT order.
// Reject partial, overlapping or asymmetric topology rather than guessing.
func ccdLayout(base string) []ccdNode {
	online, ok := cpuList(readCPUText(filepath.Join(base, "online")))
	if !ok {
		return nil
	}
	nodes := map[int]*ccdNode{}
	var covered, paired unix.CPUSet
	for cpu := 0; cpu < 1024; cpu++ {
		if !online.IsSet(cpu) {
			continue
		}
		dir := filepath.Join(base, "cpu"+strconv.Itoa(cpu))
		caches, _ := filepath.Glob(filepath.Join(dir, "cache", "index[0-9]*"))
		var group *ccdNode
		for _, path := range caches {
			if readCPUText(filepath.Join(path, "level")) != "3" || readCPUText(filepath.Join(path, "type")) != "Unified" {
				continue
			}
			if group != nil {
				return nil
			}
			id, err := strconv.Atoi(readCPUText(filepath.Join(path, "id")))
			raw := readCPUText(filepath.Join(path, "shared_cpu_list"))
			mask, valid := cpuList(raw)
			if err != nil || id < 0 || id > 65535 || !valid || !mask.IsSet(cpu) || cpuIntersect(mask, online) != mask {
				return nil
			}
			group = nodes[id]
			if group == nil {
				if cpuIntersect(covered, mask) != (unix.CPUSet{}) {
					return nil
				}
				group = &ccdNode{CCDGroup: CCDGroup{ID: id, CPUs: raw, Logical: mask.Count()}, set: mask}
				nodes[id] = group
				for j := range mask {
					covered[j] |= mask[j]
				}
			} else if group.set != mask {
				return nil
			}
		}
		if group == nil {
			return nil
		}
		sib, valid := cpuList(readCPUText(filepath.Join(dir, "topology", "thread_siblings_list")))
		if !valid || !sib.IsSet(cpu) || cpuIntersect(group.set, sib) != sib {
			return nil
		}
		if !paired.IsSet(cpu) {
			if cpuIntersect(paired, sib) != (unix.CPUSet{}) {
				return nil
			}
			group.siblings = append(group.siblings, sib)
			group.Cores++
			for j := range sib {
				paired[j] |= sib[j]
			}
		} else if !slices.Contains(group.siblings, sib) {
			return nil
		}
	}
	if covered != online || paired != online || len(nodes) < 2 {
		return nil
	}
	out := make([]ccdNode, 0, len(nodes))
	for _, g := range nodes {
		out = append(out, *g)
	}
	slices.SortFunc(out, func(a, b ccdNode) int { return a.ID - b.ID })
	return out
}

var hostCCDs = sync.OnceValue(func() []ccdNode {
	// No generic NUMA or socket fallback on other vendors.
	if !strings.Contains(readCPUText("/proc/cpuinfo"), "AuthenticAMD") {
		return nil
	}
	return ccdLayout(cpuSystem)
})

func ccdOptions() []CCDGroup {
	var out []CCDGroup
	for _, g := range hostCCDs() {
		out = append(out, g.CCDGroup)
	}
	return out
}

func eligibleCCDs(groups []ccdNode, allowed unix.CPUSet, workers int) []ccdNode {
	var out []ccdNode
	for _, g := range groups {
		g.set = cpuIntersect(g.set, allowed)
		cores := 0
		for _, pair := range g.siblings {
			if cpuIntersect(pair, g.set) != (unix.CPUSet{}) {
				cores++
			}
		}
		// Prefer one physical core per vCPU. Only allow SMT capacity
		// when the request is larger than a complete physical group.
		if workers > 0 && cores >= min(workers, g.Cores) && workers <= g.set.Count() {
			out = append(out, g)
		}
	}
	return out
}
