//go:build linux && amd64

package emu

import (
	"encoding/json"
	"strconv"
	"strings"
	"testing"
	"time"

	"modavd/internal/adb"
	"modavd/internal/avd"
	"modavd/internal/engine"
	"modavd/internal/errs"
	"modavd/internal/root"
)

// The guest is a pure in-memory stub. No command is executed by this test.
func TestUnityPolicyAtBoot(t *testing.T) {
	spec, ok := engine.For(engine.Next)
	if !ok {
		t.Fatal("missing Next")
	}
	in := &avd.Instance{Index: 3, Engine: engine.Next, Config: avd.NewIni()}
	in.Config.Set("target", "android-37.0")
	in.Config.Set("abi.type", "x86_64")
	in.Config.Set("image.sysdir.1", spec.ImageSysdir)
	for k, v := range spec.ConfigKeys {
		in.Config.Set(k, v)
	}
	never := guestIO{shell: func(string, time.Duration) adb.Result { t.Fatal("unexpected guest access"); return adb.Result{} }}
	if root.CurrentPlatform().UnityRefreshLab() {
		for _, mode := range []int{2, 0, 1} {
			value := strconv.Itoa(mode)
			in.Config.Set("modavd.experimental.unityRefreshMode", value)
			for _, reply := range []adb.Result{{Out: value + "\r\n"}, {Code: 1, Out: value}, {Out: ""}, {Out: "unexpected\n" + value}, {Out: strconv.Itoa((mode + 1) % 3)}} {
				calls := 0
				guest := guestIO{shell: func(cmd string, timeout time.Duration) adb.Result {
					calls++
					want := unityLabCheck + "settings --user 0 put secure modavd_unity_refresh " + value + " && settings --user 0 get secure modavd_unity_refresh"
					if cmd != want || timeout <= 0 {
						t.Fatal("wrong mode or missing lab guard")
					}
					return reply
				}}
				err := applyUnityRefreshLab(in, guest)
				if calls != 1 || (err == nil) != (reply.Code == 0 && reply.Out == value+"\r\n") {
					t.Fatalf("mode %d, calls %d, error %v", mode, calls, err)
				}
				if err != nil && (errs.CodeOf(err) != errs.NotReady || strings.Contains(err.Error(), "unexpected")) {
					t.Fatal("unexpected guest error details")
				}
			}
		}
		in.Config.Set("tag.id", "google_apis_playstore")
	}
	if err := applyUnityRefreshLab(in, never); errs.CodeOf(err) != errs.NotReady {
		t.Fatalf("foreign instance: %v", err)
	}
}

func TestUnityPolicyJSON(t *testing.T) {
	m := bootTestManager(t)
	m.ADB = nil // An offline config/status operation must not use a transport.
	i := 7
	if _, err := m.Create(t.Context(), CreateRequest{Index: &i, filesOnly: true}); err != nil {
		t.Fatal(err)
	}
	lab := root.CurrentPlatform().UnityRefreshLab()
	for _, v := range []int{1, 2, 0, 2, 1, 0} {
		update, err := m.Update(t.Context(), i, UpdateRequest{UnityRefresh: &v})
		if !lab && errs.CodeOf(err) != errs.Unsupported || lab && err != nil {
			t.Fatalf("mode %d: %v", v, err)
		}
		in, err := m.instance(i)
		if err != nil {
			t.Fatal(err)
		}
		cfg, _ := m.instanceConfig(in)
		data, err := json.Marshal(cfg)
		if err != nil {
			t.Fatal(err)
		}
		var back InstanceConfig
		if err := json.Unmarshal(data, &back); err != nil {
			t.Fatal(err)
		}
		if lab {
			if back.UnityRefresh == nil || *back.UnityRefresh != v || update.Applied["unity_refresh"] != v {
				t.Fatalf("round trip lost mode %d", v)
			}
		} else if back.UnityRefresh != nil || strings.Contains(string(data), "unity_refresh") {
			t.Fatal("production JSON changed")
		}
	}
	_, err := m.ReadUnityRefresh(t.Context(), i)
	if lab && errs.CodeOf(err) != errs.NotReady || !lab && errs.CodeOf(err) != errs.Unsupported {
		t.Fatalf("offline query: %v", err)
	}
}
