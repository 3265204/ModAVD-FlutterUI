//go:build windows && modavd_flutter

package main

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"time"
	"unsafe"

	"github.com/Microsoft/go-winio"
	"golang.org/x/sys/windows"

	"modavd/internal/host"
	"modavd/internal/logx"
	"modavd/internal/root"
	"modavd/internal/ui"
	"modavd/internal/win"
)

const (
	flutterChild = "modavd_fluent.exe"
	flutterClass = "FLUTTER_RUNNER_WIN32_WINDOW"
)

// The packaged executable owns precisely the directory it runs from. Ignore
// cwd, PATH, registry and MODAVD_ROOT; --root may restate this same directory.
func frontendRoot(flag string) (*root.Root, error) {
	executable, err := os.Executable()
	if err != nil {
		return nil, err
	}
	canonical, err := filepath.EvalSymlinks(executable)
	if err != nil {
		return nil, err
	}
	own := filepath.Dir(canonical)
	if strings.TrimSpace(flag) != "" {
		other, err := filepath.EvalSymlinks(strings.Trim(strings.TrimSpace(flag), string(rune(34))))
		if err != nil || !strings.EqualFold(filepath.Clean(other), own) {
			return nil, errors.New("这个管理器只能管理它所在的 ModAVD 目录。请双击目标目录自己的 ModAVD.exe")
		}
	}
	if filepath.VolumeName(own) == "" || strings.HasPrefix(own, "\\"+"\\") {
		return nil, errors.New("请将 ModAVD 完整解压到本地磁盘后运行")
	}
	for _, name := range []string{"sdk", "tools"} {
		if err := packagedFile(own, name, true); err != nil {
			return nil, err
		}
	}
	if err := packagedFile(own, "tools/modavd.exe", false); err != nil {
		return nil, err
	}
	return root.New(own)
}

func packagedFile(base, relative string, dir bool) error {
	path := filepath.Join(base, filepath.FromSlash(relative))
	f, err := os.Lstat(path)
	if err != nil || (dir && !f.IsDir()) || (!dir && !f.Mode().IsRegular()) {
		return fmt.Errorf("ModAVD 文件不完整：%s。请重新完整解压到同一目录", relative)
	}
	actual, err := filepath.EvalSymlinks(path)
	if err != nil || !strings.EqualFold(actual, path) {
		return fmt.Errorf("同包文件位置无效：%s。请检查目录链接", relative)
	}
	return nil
}

func packageWindow(r *root.Root, session state) (*ui.Window, error) {
	exe := filepath.Join(r.Dir, "ui", "flutter", flutterChild)
	packet, err := bootstrapPacket(session)
	if err != nil {
		return nil, err
	}
	command := exec.Command(exe, "--managed-session")
	command.Dir = filepath.Dir(exe)
	command.Stdin = bytes.NewReader(packet)
	if err := command.Start(); err != nil {
		return nil, fmt.Errorf("打不开 Flutter 窗口: %w", err)
	}
	done, processResult := make(chan struct{}), make(chan error, 1)
	go func() {
		processResult <- command.Wait()
		close(done)
	}()
	current := &ui.Window{Native: true, PID: uint32(command.Process.Pid), Started: time.Now(), Done: done}
	wait := time.NewTimer(8 * time.Second)
	tick := time.NewTicker(80 * time.Millisecond)
	defer wait.Stop()
	defer tick.Stop()
	for {
		select {
		case err := <-processResult:
			if err != nil {
				return nil, fmt.Errorf("Flutter 窗口没有启动: %w", err)
			}
			return nil, errors.New("Flutter 窗口在显示前退出")
		case <-tick.C:
			windows, err := win.ProcessWindows(current.PID, flutterClass)
			if err == nil {
				for _, w := range windows {
					if w.Visible() {
						return current, nil
					}
				}
			}
		case <-wait.C:
			// Keep tracking this child instead of spawning a second window when loading slowly.
			return current, nil
		}
	}
}

func flutterWindows(pid uint32, toggle bool) (bool, error) {
	list, err := win.ProcessWindows(pid, flutterClass)
	if err != nil || len(list) == 0 {
		return false, err
	}
	on := true
	if toggle {
		for _, w := range list {
			if w.Visible() && !w.Minimized() {
				on = false
				break
			}
		}
	}
	var failure error
	for _, w := range list {
		failure = errors.Join(failure, w.SetVisible(on))
	}
	if on {
		list[0].Foreground()
	}
	return true, failure
}

func closeFlutterWindows(pid uint32) error {
	list, err := win.ProcessWindows(pid, flutterClass)
	if err != nil {
		return err
	}
	for _, w := range list {
		err = errors.Join(err, w.Close())
	}
	return err
}

func pipeIdentity(dir string) (string, string, error) {
	user, err := windows.GetCurrentProcessToken().GetTokenUser()
	if err != nil {
		return "", "", err
	}
	sid := user.User.Sid.String()
	return "\\\\.\\pipe\\ModAVD-Flutter-" + sid + "-" + host.ManagerRootKey(dir), sid, nil
}

func verifyClient(r *root.Root, c net.Conn) bool { return verifyPeer(r, c, getPipeClient) }

var (
	kernel        = windows.NewLazySystemDLL("kernel32.dll")
	getPipeClient = kernel.NewProc("GetNamedPipeClientProcessId")
	getPipeServer = kernel.NewProc("GetNamedPipeServerProcessId")
)

func verifyPeer(r *root.Root, conn net.Conn, check *windows.LazyProc) bool {
	// The pipe DACL already checks the account. Also check the pipe's OS
	// endpoint, never a PID supplied by our wire data. Verify the full image
	// path to the same (not another) package. Reject remote/unqueryable peers.
	f, ok := conn.(interface{ Fd() uintptr })
	if !ok {
		return false
	}
	var pid uint32
	okCode, _, _ := check.Call(f.Fd(), uintptr(unsafe.Pointer(&pid)))
	if okCode == 0 || pid == 0 {
		return false
	}
	proc, err := windows.OpenProcess(windows.PROCESS_QUERY_LIMITED_INFORMATION, false, pid)
	if err != nil {
		return false
	}
	defer windows.CloseHandle(proc)
	var path [32768]uint16
	n := uint32(len(path))
	if windows.QueryFullProcessImageName(proc, 0, &path[0], &n) != nil {
		return false
	}
	// Require another launch of this exact manager, not the official manager
	// beside it or another executable from the same directory.
	own, err := os.Executable()
	if err != nil {
		return false
	}
	own, err = filepath.EvalSymlinks(own)
	return err == nil && strings.EqualFold(filepath.Dir(own), r.Dir) &&
		strings.EqualFold(windows.UTF16ToString(path[:n]), own)
}

func configureFrontend(r *root.Root, _ *logx.Logger, opt *ui.Options) (func(), error) {
	for _, file := range []string{"ui/flutter/" + flutterChild, "ui/flutter/flutter_windows.dll", "ui/flutter/data/app.so", "ui/flutter/data/icudtl.dat", "ui/flutter/file_selector_windows_plugin.dll"} {
		if err := packagedFile(r.Dir, file, false); err != nil {
			return nil, err
		}
	}
	pipe, sid, err := pipeIdentity(r.Dir)
	if err != nil {
		return nil, err
	}
	// Protected DACL for the current Windows account alone. go-winio creates
	// a local, non-remote listening pipe. The same official root lock remains
	// held, including when a legacy manager already owns that root.
	listener, err := winio.ListenPipe(pipe, &winio.PipeConfig{SecurityDescriptor: "D:P(A;;GA;;;" + sid + ")"})
	if err != nil {
		return nil, fmt.Errorf("不能创建管理器本机通道: %w", err)
	}
	return serveFrontend(r, opt, listener, &ui.NativeWindowOptions{
		Open: func(base, token string) (*ui.Window, error) {
			p, _ := strconv.Atoi(strings.TrimSuffix(strings.TrimPrefix(base, "http://127.0.0.1:"), "/"))
			return packageWindow(r, state{URL: base, Port: p, Token: token, PID: os.Getpid(), Root: r.Dir})
		},
		Change: flutterWindows, Close: closeFlutterWindows,
	})
}

func reopenFrontend(r *root.Root, a guiArgs, log *logx.Logger) int {
	pipe, _, err := pipeIdentity(r.Dir)
	if err != nil {
		fatalErr("读取本机管理器通道失败", err)
		return 1
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	c, err := winio.DialPipeContext(ctx, pipe)
	if err != nil {
		fatal("这个目录已被另一个管理器打开。请从它的托盘退出后再试；没有连接到其他安装。")
		return 1
	}
	defer c.Close()
	if !verifyPeer(r, c, getPipeServer) {
		fatal("本机通道不是这个目录的管理器，已拒绝连接。")
		return 1
	}
	return sendFrontend(c, a, log)
}
