//go:build linux && amd64

package ui

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"reflect"
	"strconv"
	"strings"
	"testing"

	"modavd/internal/emu"
)

// Exercise the real UI -> CLI -> settings path on a file-only Play instance.
// No lab build tag, Unity service, SDK or guest is used.
func TestCCDPlaySettings(t *testing.T) {
	r, cli, _ := newRealCLIBackend(t, buildRealModavdBinary(t))
	seedOfflineInstance(t, r, 4, "next")
	seedOfflineInstance(t, r, 3, "next")
	s := server{root: r, mgr: cli, hub: newHub()}
	info := func(index int) emu.InstanceInfo {
		t.Helper()
		res, err := cli.Info(t.Context(), index)
		if err != nil {
			t.Fatal(err)
		}
		return *res
	}
	patch := func(body string, want int) *httptest.ResponseRecorder {
		t.Helper()
		req := httptest.NewRequest(http.MethodPatch, "/api/instances/4", strings.NewReader(body))
		req.SetPathValue("i", "4")
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		s.handleUpdate(w, req)
		if w.Code != want {
			t.Fatalf("status %d for %s: %s", w.Code, body, w.Body.String())
		}
		return w
	}
	first, other := info(4), info(3)
	for _, bad := range []string{`0`, `true`, `"0-7,16-23"`, `"01"`, `""`} {
		patch(`{"fps":144,"ccd_affinity":`+bad+`}`, http.StatusBadRequest)
	}
	if !reflect.DeepEqual(info(4).Config, first.Config) {
		t.Fatal("failed update wrote settings")
	}
	modes := []string{"off"}
	if groups := first.Config.CCDGroups; groups != nil && len(*groups) >= 2 {
		modes = []string{strconv.Itoa((*groups)[0].ID), "auto", strconv.Itoa((*groups)[1].ID), "off"}
	}
	for _, mode := range modes {
		w := patch(`{"ccd_affinity":"`+mode+`"}`, http.StatusOK)
		var update emu.UpdateResult
		if err := json.Unmarshal(w.Body.Bytes(), &update); err != nil || len(update.Applied) != 1 || update.Applied["ccd_affinity"] != mode || update.AppliesNextBoot {
			t.Fatalf("unexpected update %s", w.Body.String())
		}
		want := first.Config
		if mode != "off" {
			want.CCDAffinity = mode
		}
		if latest := info(4); latest.Running || latest.CCD != nil || !reflect.DeepEqual(latest.Config, want) {
			t.Fatalf("mode %s, got %+v", mode, latest.Config)
		}
		if !reflect.DeepEqual(info(3).Config, other.Config) {
			t.Fatal("other instance changed")
		}
	}
}
