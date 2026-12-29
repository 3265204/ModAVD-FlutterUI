//go:build windows

package ui

import (
	"modavd/internal/emu"
	"modavd/internal/errs"
	"net/http"
	"testing"
)

func TestGamePerformanceHTTP(t *testing.T) {
	h := newHarness(t, nil)
	for _, on := range []bool{true, false} {
		var r emu.UpdateResult
		expect(t, h.do("PATCH", "/api/instances/3", map[string]any{"game_performance": on}), http.StatusOK, &r)
		if r.Applied["game_performance"] != on || r.Instance.Config.GamePerformance == nil || *r.Instance.Config.GamePerformance != on {
			t.Fatalf("game performance response: %+v", r)
		}
	}
	expectError(t, h.do("PATCH", "/api/instances/3", `{"game_performance":144}`), http.StatusBadRequest, errs.InvalidArgument)
}

func TestWindowFPSSettingsHTTP(t *testing.T) {
	h := newHarness(t, nil)
	for _, on := range []bool{true, false} {
		var r emu.UpdateResult
		expect(t, h.do("PATCH", "/api/instances/3", map[string]any{"show_window_fps": on}), http.StatusOK, &r)
		if r.Applied["show_window_fps"] != on || r.Instance.Config.ShowWindowFPS != on {
			t.Fatalf("window FPS switch response: %+v", r)
		}
	}
	expectError(t, h.do("PATCH", "/api/instances/3", `{"show_window_fps":"yes"}`), http.StatusBadRequest, errs.InvalidArgument)
}
