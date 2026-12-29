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
	updates int
	reads   int
}

func (b *unityBackend) Update(_ context.Context, i int, req emu.UpdateRequest) (*emu.UpdateResult, error) {
	b.updates++
	return &emu.UpdateResult{Instance: emu.InstanceInfo{Index: i, Config: emu.InstanceConfig{UnityRefresh: req.UnityRefresh}}}, nil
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
	if b.updates != 3 {
		t.Fatal("invalid PATCH reached backend")
	}
}
