//go:build linux && amd64

package cli

import "testing"

func TestCCDAffinityFlag(t *testing.T) {
	for _, s := range []string{"off", "auto", "0", "1"} {
		inv, err := parseArgs([]string{"set", "4", "--ccd-affinity", s})
		if err != nil {
			t.Fatal(err)
		}
		req, err := buildUpdateRequest(inv)
		if err != nil || req.CCDAffinity == nil || *req.CCDAffinity != s || req.CPU != nil || req.FPS != nil || req.GraphicsBackend != nil {
			t.Fatal(s, err)
		}
	}
}
