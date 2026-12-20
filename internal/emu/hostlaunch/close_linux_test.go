//go:build linux && amd64

package hostlaunch

import (
	"bytes"
	"testing"

	"github.com/jezek/xgb"
)

func TestAllowClose(t *testing.T) {
	for _, tc := range []struct{ flags, before, want uint32 }{
		{1, 0x06, 0x26}, // Android Emulator 37.3.10
		{1, 0x26, 0x26},
		{3, 0x25, 0x05}, // ALL minus Move and Close -> ALL minus Move
		{1, 0x01, 0x01},
		{2, 0x06, 0x06}, // decorations only
	} {
		data := make([]byte, 20)
		xgb.Put32(data, tc.flags)
		xgb.Put32(data[4:], tc.before)
		xgb.Put32(data[8:], 0x77)
		want := bytes.Clone(data)
		xgb.Put32(want[4:], tc.want)
		if allowClose(data) != (tc.before != tc.want) || !bytes.Equal(data, want) || allowClose(data) {
			t.Fatalf("flags=%x before=%x: got %x, want %x", tc.flags, tc.before, data, want)
		}
	}
	for _, n := range []int{0, 4, 16, 19, 21, 24} {
		if allowClose(make([]byte, n)) {
			t.Fatalf("accepted %d-byte property", n)
		}
	}
}
