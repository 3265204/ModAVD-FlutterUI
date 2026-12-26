//go:build linux && amd64 && modavd_unity_lab

package emu

import (
	"testing"
	"unsafe"
)

func TestRuntimeKVMCapabilities(t *testing.T) {
	if unsafe.Sizeof(labCPUIDEntry{}) != 40 {
		t.Fatal("x86 KVM layout")
	}
	for bits := uint32(0); bits < 64; bits++ {
		basic := (bits&1)<<12 | ((bits>>1)&1)<<26 | ((bits>>2)&1)<<28
		ext := ((bits>>3)&1)<<3 | ((bits>>4)&1)<<5 | ((bits>>5)&1)<<8
		entries := []labCPUIDEntry{{leaf: 1, ecx: basic}, {leaf: 7, ebx: ext}, {leaf: 7, index: 1, ebx: ^uint32(0)}}
		if supportsLabInstructions(entries) != (bits == 63) {
			t.Fatal(bits)
		}
	}
	if supportsLabInstructions(nil) {
		t.Fatal("empty CPUID")
	}
}
