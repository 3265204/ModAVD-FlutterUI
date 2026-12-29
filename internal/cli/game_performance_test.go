package cli

import (
	"testing"

	"modavd/internal/errs"
)

func TestGamePerformanceFlag(t *testing.T) {
	parseGameFlag := func(value string) *invocation {
		t.Helper()
		inv, err := parseArgs([]string{"set", "3", "--game-performance=" + value})
		if err != nil {
			t.Fatal(err)
		}
		return inv
	}
	for _, value := range []string{"on", "OFF"} {
		req, err := buildUpdateRequest(parseGameFlag(value))
		if err != nil || req.GamePerformance == nil || *req.GamePerformance != (value == "on") || req.FPS != nil || req.DeviceProfile != nil || req.ShowWindowFPS != nil {
			t.Fatalf("game performance %s: %+v, %v", value, req, err)
		}
	}
	if _, err := buildUpdateRequest(parseGameFlag("144")); errs.CodeOf(err) != errs.InvalidArgument {
		t.Fatalf("invalid game mode: %v", err)
	}
}
