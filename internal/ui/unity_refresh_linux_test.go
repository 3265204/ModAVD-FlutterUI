//go:build linux && amd64

package ui

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"modavd/internal/emu"
	"modavd/internal/root"
)

// Exercise the method/path table and the JSON boundary without a network or guest.
type unityBackend struct {
	backend
	updates   int
	chosenCCD *string
	reads     int
}

func (b *unityBackend) Update(_ context.Context, i int, req emu.UpdateRequest) (*emu.UpdateResult, error) {
	b.updates++
	b.chosenCCD = req.CCDAffinity
	return &emu.UpdateResult{Instance: emu.InstanceInfo{Index: i, Config: emu.InstanceConfig{UnityRefresh: req.UnityRefresh, FixedCPUPerformance: req.FixedCPUPerformance, GraphicsBackend: req.GraphicsBackend, RuntimePerformance: req.RuntimePerformance}}}, nil
}
func (b *unityBackend) DiagnoseFrames(_ context.Context, i int) (*emu.FrameDiagnosis, error) {
	b.reads++
	return &emu.FrameDiagnosis{Panel: 144000, Present: 60000, WindowMs: 30000, Thermal: 0, Guest: emu.LimitReading{State: "open", Ratio: 1000, Virtual: true}}, nil
}

func TestFrameDiagnosisHTTP(t *testing.T) {
	b := &unityBackend{}
	s := &server{mgr: b, hub: newHub()}
	s.routes()
	w := httptest.NewRecorder()
	s.mux.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/api/instances/3/frame-diagnosis", nil))
	if !root.CurrentPlatform().UnityRefreshLab() {
		if w.Code != http.StatusNotFound || b.reads != 0 {
			t.Fatalf("route leaked: %d", w.Code)
		}
		return
	}
	var d emu.FrameDiagnosis
	if w.Code != 200 || b.reads != 1 || w.Header().Get("Cache-Control") != "no-store" || json.Unmarshal(w.Body.Bytes(), &d) != nil || d.Guest.State != "open" || !d.Guest.Virtual || d.Present != 60000 || d.Panel != 144000 {
		t.Fatal(w.Code, w.Body.String())
	}
}

func (b *unityBackend) ReadUnityRefresh(_ context.Context, i int) (*emu.UnityRefreshSample, error) {
	b.reads++
	return &emu.UnityRefreshSample{Phase: "FIXED", Mode: 1, Panel: 144000}, nil
}
func TestUnityRefreshHTTP(t *testing.T) {
	b := &unityBackend{}
	s := &server{mgr: b, hub: newHub()}
	s.routes()
	request := func(method, path, body string) *httptest.ResponseRecorder {
		w := httptest.NewRecorder()
		r := httptest.NewRequest(method, path, strings.NewReader(body))
		r.Header.Set("Content-Type", "application/json")
		s.mux.ServeHTTP(w, r)
		return w
	}
	const instance = "/api/instances/3"
	w := request("GET", instance+"/unity-refresh", "")
	if !root.CurrentPlatform().UnityRefreshLab() {
		if w.Code != http.StatusNotFound || b.reads != 0 {
			t.Fatalf("unexpected production route: %d", w.Code)
		}
		return
	}
	var data map[string]any
	if w.Code != http.StatusOK || b.reads != 1 || json.Unmarshal(w.Body.Bytes(), &data) != nil || data["phase"] != "FIXED" || data["panel_mhz"] != float64(144000) || data["task_mfps"] != nil {
		t.Fatalf("bad status: %s", w.Body.String())
	}
	for _, v := range []int{2, 0, 1} {
		w = request("PATCH", instance, fmt.Sprintf(`{"unity_refresh":%d}`, v))
		var res emu.UpdateResult
		if w.Code != http.StatusOK || json.Unmarshal(w.Body.Bytes(), &res) != nil || res.Instance.Config.UnityRefresh == nil || *res.Instance.Config.UnityRefresh != v {
			t.Fatalf("bad PATCH: %s", w.Body.String())
		}
	}
	for _, bad := range []string{"null", "1.5", "false", `"1"`, "[]", "{}"} {
		w = request("PATCH", instance, `{"unity_refresh":`+bad+`}`)
		if w.Code != http.StatusBadRequest {
			t.Fatalf("bad input %s: %d", bad, w.Code)
		}
	}
	drivers := []string{"opengl", "vulkan"}
	for _, v := range drivers {
		w = request("PATCH", instance, fmt.Sprintf(`{"graphics_backend":%q}`, v))
		var res emu.UpdateResult
		if w.Code != http.StatusOK || json.Unmarshal(w.Body.Bytes(), &res) != nil || res.Instance.Config.GraphicsBackend == nil || *res.Instance.Config.GraphicsBackend != v || res.Instance.Config.RuntimePerformance != nil || res.Instance.Config.UnityRefresh != nil {
			t.Fatalf("bad backend request %s", w.Body.String())
		}
	}
	for _, bad := range []string{"null", "true", "[]", "1", "{}"} {
		w = request("PATCH", instance, `{"graphics_backend":`+bad+`}`)
		if w.Code != http.StatusBadRequest {
			t.Fatal("bad backend type", bad, w.Code)
		}
	}
	for _, v := range []bool{true, false} {
		w = request("PATCH", instance, fmt.Sprintf(`{"fixed_cpu_performance":%t}`, v))
		var res emu.UpdateResult
		if w.Code != http.StatusOK || json.Unmarshal(w.Body.Bytes(), &res) != nil ||
			res.Instance.Config.FixedCPUPerformance == nil || *res.Instance.Config.FixedCPUPerformance != v {
			t.Fatalf("bad CPU setting: %s", w.Body.String())
		}
	}
	for _, bad := range []string{"null", "0", "1", `"on"`, "[]", "{}"} {
		w = request("PATCH", instance, `{"fixed_cpu_performance":`+bad+`}`)
		if w.Code != http.StatusBadRequest {
			t.Fatalf("bad CPU input %s: %d", bad, w.Code)
		}
	}
	for _, v := range []bool{true, false} {
		w = request("PATCH", instance, fmt.Sprintf(`{"runtime_performance":%t}`, v))
		var res emu.UpdateResult
		if w.Code != http.StatusOK || json.Unmarshal(w.Body.Bytes(), &res) != nil ||
			res.Instance.Config.FixedCPUPerformance != nil || res.Instance.Config.RuntimePerformance == nil || *res.Instance.Config.RuntimePerformance != v {
			t.Fatalf("bad runtime setting: %s", w.Body.String())
		}
	}
	for _, bad := range []string{"null", "0", "1", `"on"`, "[]", "{}"} {
		w = request("PATCH", instance, `{"runtime_performance":`+bad+`}`)
		if w.Code != http.StatusBadRequest {
			t.Fatalf("bad runtime input %s: %d", bad, w.Code)
		}
	}
	for _, v := range []string{"off", "auto", "0", "1"} {
		w = request("PATCH", instance, fmt.Sprintf("{\"ccd_affinity\":%q}", v))
		if w.Code != http.StatusOK || b.chosenCCD == nil || *b.chosenCCD != v {
			t.Fatal(v, w.Code)
		}
	}
	for _, bad := range []string{"null", "0", "false", "[]", "{}"} {
		w = request("PATCH", instance, "{\"ccd_affinity\":"+bad+"}")
		if w.Code != http.StatusBadRequest {
			t.Fatal(bad, w.Code)
		}
	}
	if b.updates != 11+len(drivers) {
		t.Fatal("invalid PATCH reached backend")
	}
}
