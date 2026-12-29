//go:build linux && amd64 && modavd_unity_lab

package emu

import (
	"os"
	"unsafe"

	"golang.org/x/sys/unix"
)

// The x86_64 KVM UAPI supplies supported virtual CPU capabilities separately
// from host CPUID. Query just the system device. Do not create a VM.
type labCPUIDEntry struct {
	leaf, index, flags uint32
	eax, ebx, ecx, edx uint32
	padding            [3]uint32
}

func supportsLabInstructions(entries []labCPUIDEntry) bool {
	const avx = 1<<12 | 1<<26 | 1<<28   // FMA, XSAVE and AVX
	const extended = 1<<3 | 1<<5 | 1<<8 // BMI1, AVX2 and BMI2
	var basic, full bool
	for _, e := range entries {
		if e.index != 0 {
			continue
		}
		switch e.leaf {
		case 1:
			basic = e.ecx&avx == avx
		case 7:
			full = e.ebx&extended == extended
		}
	}
	return basic && full
}

func kvmLabInstructions() bool {
	const getSupportedCPUID = 0xc008ae05 // _IOWR(KVMIO, 0x05, struct kvm_cpuid2)
	fd, err := os.OpenFile("/dev/kvm", os.O_RDWR, 0)
	if err != nil {
		return false
	}
	defer fd.Close()
	var ids struct {
		count, pad uint32
		entries    [512]labCPUIDEntry
	}
	ids.count = uint32(len(ids.entries))
	_, _, errno := unix.Syscall(unix.SYS_IOCTL, fd.Fd(), getSupportedCPUID, uintptr(unsafe.Pointer(&ids)))
	return errno == 0 && ids.count <= uint32(len(ids.entries)) && supportsLabInstructions(ids.entries[:ids.count])
}
