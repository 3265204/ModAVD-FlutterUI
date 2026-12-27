package ui

import (
	"context"
	"net/http"

	"modavd/internal/emu"
	"modavd/internal/errs"
	"modavd/internal/update"
)

// PackageUpdater is supplied only by the Linux Flutter launcher. There is
// no CLI handoff: after the server and Flutter child exit, the launcher
// exchanges the verified files and execs itself under the root lock.
type PackageUpdater interface {
	Status() *update.Status
	Check(context.Context) (*update.Status, error)
	Prepare(context.Context, string, func(update.Progress)) (func(commit bool), error)
	Busy() error
	Connected() error
}

func (s *server) packageView() updateView {
	st := s.packages.Status()
	p := s.upd
	p.mu.Lock()
	defer p.mu.Unlock()
	if c := p.checked; c != nil && c.CurrentVersion == st.CurrentVersion && st.Updatable {
		cached := *c
		st = &cached
	}
	return updateView{Status: st, LinuxPackage: true, CanInstall: st.Updatable, Checking: p.checking, Error: p.err}
}

func (s *server) applyPackage(w http.ResponseWriter, id string, confirmed *[]int) {
	v := s.packageView()
	if confirmed == nil || v.Checking || !v.CanInstall || !v.UpdateAvailable || id == "" || id != v.PackageID {
		writeError(w, errs.New(errs.NotReady, "请重新检查并确认 Linux 整包更新"))
		return
	}
	s.respondJob(w)(s.startRootJob(kindUpdate, func(ctx context.Context, j *job, b backend) (result any, jobErr error) {
		// A discarded stage cannot be installed again. Restore the check
		// button without erasing a later check for a different release.
		defer func() {
			if jobErr == nil {
				return
			}
			p := s.upd
			p.mu.Lock()
			if p.checked != nil && p.checked.PackageID == id {
				p.checked = nil
				if ctx.Err() == nil {
					p.err = newErrorBody(jobErr)
				}
			}
			p.mu.Unlock()
			s.hub.broadcast("update", s.updateView())
		}()
		finish, err := s.packages.Prepare(ctx, id, func(p update.Progress) {
			s.setDiagProgress(j, updateProgress(p))
		})
		if err != nil {
			return nil, err
		}
		commit := false
		defer func() { finish(commit) }()
		if err := s.enterUpdateExclusive(ctx, j, v.LatestVersion); err != nil {
			return nil, err
		}
		s.pausePolling()
		defer func() {
			if !commit {
				s.resumePolling()
			}
		}()
		list, err := b.List(ctx)
		if err != nil {
			return nil, err
		}
		for _, in := range list.Instances {
			if in.Status == emu.StatusCreating {
				return nil, errs.Newf(errs.Busy, "实例 %d 正在新建，请稍后再更新", in.Index)
			}
		}
		stopped, err := s.stopForUpdate(ctx, j, b, v.LatestVersion, confirmed)
		if err != nil {
			return nil, err
		}
		if targets, err := b.StopTargets(ctx); err != nil {
			return nil, err
		} else if len(targets) != 0 {
			return nil, errs.New(errs.Busy, "还有实例在运行，未切换整包")
		}
		if err := s.packages.Busy(); err != nil {
			return nil, err
		}
		// cancelJob uses this same lock. Never exchange a canceled job.
		s.jobs.mu.Lock()
		if err := ctx.Err(); err != nil {
			s.jobs.mu.Unlock()
			return nil, err
		}
		s.handingOff.Store(true)
		commit = true
		s.jobs.mu.Unlock()
		go s.handoffExit(j)
		return &updateResult{Handoff: true, Version: v.LatestVersion, Stopped: stopped,
			Message: "管理器将关闭，安装 " + v.LatestVersion + " 后自动重新打开"}, nil
	}))
}
