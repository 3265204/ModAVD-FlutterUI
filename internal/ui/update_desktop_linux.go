//go:build linux && amd64

package ui

import (
	"bufio"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"io"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"sync"
	"syscall"
	"time"

	"modavd/internal/errs"
	"modavd/internal/update"
)

var linuxPythonReady = sync.OnceValue(func() bool {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	return exec.CommandContext(ctx, "/usr/bin/python3", "-I", "-B", "-c",
		"import sys; sys.exit(sys.version_info < (3,11))").Run() == nil
})

// A standalone FlutterUI can check releases, but only a manager running from its
// own Linux desktop bundle can hand control to that bundle's local installer.
func (s *server) linuxDesktopStatus(st *update.Status) bool {
	st.Source, st.CDKSet, st.GitHubTokenSet = update.SourceGitHub, false, false
	st.PreparedVersion = ""
	st.NotUpdatableReason = "请先安装带更新程序的 Linux x64 整包，再从整包目录启动管理器"
	st.Updatable = false
	if s.reopen == nil || st.CurrentVersion == "" || s.reopen.Exe != filepath.Join(s.root.Dir, "modavd-gui") {
		return true
	}
	var m struct {
		Format   string `json:"format"`
		Platform string `json:"platform"`
		Version  string `json:"version"`
		Files    map[string]struct {
			SHA256 string `json:"sha256"`
		} `json:"files"`
	}
	info, err := os.Lstat(s.root.ManifestPath())
	if err != nil || !info.Mode().IsRegular() || info.Size() > 2<<20 {
		return true
	}
	content, err := os.ReadFile(s.root.ManifestPath())
	if err != nil || len(content) > 2<<20 || json.Unmarshal(content, &m) != nil ||
		m.Format != "modavd-linux-desktop-v1" || m.Platform != "linux-x64" || "v"+m.Version != st.CurrentVersion {
		return true
	}
	helper := filepath.Join(s.root.Dir, "update.py")
	fi, err := os.Lstat(helper)
	if err != nil || !fi.Mode().IsRegular() || fi.Size() > 1<<20 {
		return true
	}
	data, err := os.ReadFile(helper)
	sum := sha256.Sum256(data)
	if err != nil || len(data) == 0 || hex.EncodeToString(sum[:]) != m.Files["update.py"].SHA256 {
		return true
	}
	dir, err := os.Stat(s.root.Dir)
	if err != nil || os.Geteuid() == 0 || dir.Sys().(*syscall.Stat_t).Uid != uint32(os.Geteuid()) {
		st.NotUpdatableReason = "请用拥有安装目录的普通用户更新"
		return true
	}
	if !linuxPythonReady() {
		st.NotUpdatableReason = "请先安装 Python 3.11 或更高版本再更新"
		return true
	}
	st.NotUpdatableReason, st.Updatable = "", true
	return true
}

func (s *server) checkForUpdates(ctx context.Context) (*update.Status, error) {
	st, err := s.updater().CheckLinuxDesktop(ctx)
	if err == nil {
		s.linuxDesktopStatus(st)
	}
	return st, err
}

func (s *server) applyLinuxDesktop(w http.ResponseWriter, confirmed *[]int, version string) bool {
	s.upd.mu.Lock()
	checked, checking := s.upd.checked, s.upd.checking
	s.upd.mu.Unlock()
	if confirmed == nil || checking || checked == nil || !checked.UpdateAvailable || !checked.Updatable ||
		version == "" || version != checked.LatestVersion {
		writeError(w, errs.New(errs.NotReady, "请重新检查 Linux 更新并确认要安装的版本"))
		return true
	}
	s.respondJob(w)(s.startRootJob(kindUpdate, func(ctx context.Context, j *job, b backend) (any, error) {
		return s.linuxUpdateJob(ctx, j, b, checked, confirmed)
	}))
	return true
}

func (s *server) linuxUpdateJob(ctx context.Context, j *job, b backend, checked *update.Status, confirmed *[]int) (any, error) {
	u := update.New(s.root, s.log, update.Options{Progress: func(p update.Progress) {
		s.setDiagProgress(j, updateProgress(p))
	}})
	file, err := os.CreateTemp(s.root.Dir, ".modavd-download-*")
	if err != nil {
		return nil, err
	}
	defer file.Close()
	// Never reopen this download by name. The child inherits it as descriptor 3.
	if err := os.Remove(file.Name()); err != nil {
		return nil, err
	}
	digest, err := u.DownloadLinuxDesktop(ctx, checked, file)
	if err != nil {
		return nil, err
	}
	if _, err := file.Seek(0, io.SeekStart); err != nil {
		return nil, err
	}
	current := u.Status()
	s.linuxDesktopStatus(current)
	if !current.Updatable || current.CurrentVersion != checked.CurrentVersion {
		return nil, errs.New(errs.NotReady, "请重新检查 Linux 更新并确认要安装的版本")
	}
	version := strings.TrimPrefix(checked.LatestVersion, "v")
	s.setProgress(j, jobProgress{Step: "verifying", Message: "正在核对 Linux 桌面包"})
	pipe, err := s.prepareLinuxInstall(ctx, file, digest, version)
	if err != nil {
		return nil, err
	}
	defer pipe.Close() // EOF without commit aborts the installer.
	if err := s.enterUpdateExclusive(ctx, j, version); err != nil {
		return nil, linuxShutdownError(err)
	}
	s.pausePolling()
	defer func() {
		if !s.handingOff.Load() {
			s.resumePolling()
		}
	}()
	stopped, err := s.stopForUpdate(ctx, j, b, version, confirmed)
	if err != nil {
		return nil, linuxShutdownError(err)
	}
	s.jobs.mu.Lock()
	defer s.jobs.mu.Unlock()
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	if _, err := io.WriteString(pipe, "commit\n"); err != nil {
		return nil, err
	}
	s.handingOff.Store(true)
	go s.handoffExit(j)
	return &updateResult{Handoff: true, Version: checked.LatestVersion, Stopped: stopped,
		Message: "管理器会关闭，换上 " + version + " 后自动重新打开"}, nil
}

func linuxShutdownError(err error) error {
	if errs.CodeOf(err) == errs.Busy {
		e := *errs.As(err)
		return e.WithAdvice("请等其他任务完成，重新确认要关的实例后再下载更新")
	}
	return err
}

// The installed helper verifies and unpacks the already checked archive before
// the user-approved shutdown. Only a commit lets it swap after our exit.
func (s *server) prepareLinuxInstall(ctx context.Context, file *os.File, digest, version string) (io.WriteCloser, error) {
	args := []string{"-I", "-B", filepath.Join(s.root.Dir, "update.py"), "--handoff", version, digest}
	cmd := exec.Command("/usr/bin/python3", append(args, s.reopen.Args...)...)
	cmd.Dir = s.root.Dir
	cmd.ExtraFiles = []*os.File{file}
	cmd.SysProcAttr = &syscall.SysProcAttr{Setsid: true}
	input, err := cmd.StdinPipe()
	if err != nil {
		return nil, err
	}
	output, err := cmd.StdoutPipe()
	if err != nil {
		input.Close()
		return nil, err
	}
	if err := cmd.Start(); err != nil {
		input.Close()
		output.Close()
		return nil, err
	}
	ready := make(chan bool, 1)
	go func() {
		line, err := bufio.NewReader(io.LimitReader(output, 32)).ReadString('\n')
		ready <- err == nil && line == "ready\n"
		_ = cmd.Wait()
	}()
	select {
	case ok := <-ready:
		if ok {
			return input, nil
		}
	case <-ctx.Done():
		input.Close()
		return nil, ctx.Err()
	case <-time.After(2 * time.Minute):
	}
	input.Close()
	return nil, errs.New(errs.NotReady, "Linux 桌面包校验失败，请检查本机程序、下载包和可用空间")
}
