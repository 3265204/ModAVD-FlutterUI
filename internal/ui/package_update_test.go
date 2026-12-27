package ui

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"modavd/internal/emu"
	"modavd/internal/errs"
	"modavd/internal/logx"
	"modavd/internal/root"
	"modavd/internal/update"
)

type packageFixture struct {
	decision      chan bool
	busy          error
	gate          chan struct{}
	checkingError error
}

func (p *packageFixture) Status() *update.Status {
	return &update.Status{Source: "github", CurrentVersion: "v0.61.0", Updatable: true}
}
func (p *packageFixture) Check(context.Context) (*update.Status, error) {
	st := p.Status()
	st.Checked, st.UpdateAvailable = true, true
	st.LatestVersion, st.PackageID = "v0.62.0", "v0.62.0@abc"
	return st, p.checkingError
}
func (p *packageFixture) Prepare(ctx context.Context, id string, report func(update.Progress)) (func(bool), error) {
	if id != "v0.62.0@abc" {
		return nil, errors.New("wrong package")
	}
	report(update.Progress{Stage: "downloading", Total: 2, Done: 1})
	if p.gate != nil {
		select {
		case <-ctx.Done():
			return nil, ctx.Err()
		case <-p.gate:
		}
	}
	return func(install bool) { p.decision <- install }, nil
}
func (p *packageFixture) Busy() error      { return p.busy }
func (p *packageFixture) Connected() error { return nil }

type packageBackend struct {
	backend
	running []int
	stops   int
}

func (b *packageBackend) List(context.Context) (*emu.ListResult, error) {
	return &emu.ListResult{}, nil
}
func (b *packageBackend) StopTargets(context.Context) ([]int, error) { return b.running, nil }
func (b *packageBackend) Stop(ctx context.Context, index int, opt emu.StopOptions) (*emu.StopResult, error) {
	if opt.Force || index != 3 {
		return nil, errors.New("unexpected stop")
	}
	b.stops++
	b.running = nil
	return &emu.StopResult{}, nil
}

func TestPackageUpdateHTTP(t *testing.T) {
	for _, mode := range []string{"success", "new-instance", "busy", "stale", "cancel", "check-failed"} {
		t.Run(mode, func(t *testing.T) {
			p := &packageFixture{decision: make(chan bool, 1)}
			if mode == "busy" {
				p.busy = errs.New(errs.Busy, "busy")
			}
			if mode == "cancel" {
				p.gate = make(chan struct{})
			}
			r, err := root.New(t.TempDir())
			if err != nil {
				t.Fatal(err)
			}
			b := &packageBackend{}
			s, err := newServer(Options{Root: r, PackageUpdater: p, newBackend: func(*logx.Logger) backend { return b }})
			if err != nil {
				t.Fatal(err)
			}
			t.Cleanup(func() { s.cancel(); s.jobCancel(); s.hub.closeAll() })
			s.port = 18181
			send := func(method, path, body string, code int, out any) {
				t.Helper()
				const base = "http://127.0.0.1:18181"
				req := httptest.NewRequest(method, base+path, strings.NewReader(body))
				req.Header.Set("Cookie", s.cookieName()+"="+s.token)
				req.Header.Set("Origin", base)
				req.Header.Set("Content-Type", "application/json")
				resp := httptest.NewRecorder()
				s.ServeHTTP(resp, req)
				if resp.Code != code {
					t.Fatalf("%s: %d %s", path, resp.Code, resp.Body.String())
				}
				if out != nil {
					if err := json.Unmarshal(resp.Body.Bytes(), out); err != nil {
						t.Fatal(err)
					}
				}
			}
			const check = "/api/update/check"
			const apply = "/api/update/apply"
			const request = `{"package_id":"v0.62.0@abc","confirmed":[3]}`
			var v updateView
			send("GET", "/api/update", "", 200, &v)
			if !v.LinuxPackage || v.InstallByCLI || !v.CanInstall || v.UpdateAvailable {
				t.Fatalf("initial: %+v", v)
			}
			send("POST", apply, request, 422, nil)
			send("POST", check, "{}", 200, &v)
			if !v.UpdateAvailable || v.PackageID != "v0.62.0@abc" {
				t.Fatalf("checked: %+v", v)
			}
			send("GET", "/api/update", "", 200, &v)
			if v.PackageID != "v0.62.0@abc" {
				t.Fatal("approval lost on refresh")
			}
			if mode == "stale" {
				for _, body := range []string{`{"confirmed":[]}`, `{"package_id":"other","confirmed":[]}`, `{"package_id":"v0.62.0@abc"}`} {
					send("POST", apply, body, 422, nil)
				}
				return
			}
			if mode == "check-failed" {
				p.checkingError = errs.New(errs.UpdateUnavailable, "offline")
				v = updateView{}
				send("POST", check, "{}", 200, &v)
				if v.UpdateAvailable || v.Error == nil {
					t.Fatalf("stale candidate: %+v", v)
				}
				send("POST", apply, request, 422, nil)
				return
			}
			if mode == "success" || mode == "new-instance" {
				b.running = []int{3}
			}
			if mode == "new-instance" {
				b.running = append(b.running, 4)
			}
			var job jobView
			send("POST", apply, request, http.StatusAccepted, &job)
			if mode == "cancel" {
				if _, err := s.cancelJob(job.ID); err != nil {
					t.Fatal(err)
				}
			}
			j, err := s.jobByID(job.ID)
			if err != nil {
				t.Fatal(err)
			}
			select {
			case <-j.done:
			case <-time.After(5 * time.Second):
				t.Fatal("job timeout")
			}
			end := s.jobView(j)
			if mode == "cancel" {
				if end.State != stateCanceled || s.handingOff.Load() {
					t.Fatalf("cancel: %+v", end)
				}
				return
			}
			success := mode == "success"
			if !success && s.packageView().UpdateAvailable {
				t.Fatal("failed update kept stale selection")
			}
			select {
			case committed := <-p.decision:
				if committed != success || s.handingOff.Load() != success || (end.State == stateDone) != success {
					t.Fatalf("committed=%t job=%+v", committed, end)
				}
			case <-time.After(time.Second):
				t.Fatal("missing stage disposition")
			}

			if success && b.stops != 1 || !success && b.stops != 0 {
				t.Errorf("stops: %d", b.stops)
			}
		})
	}
}
