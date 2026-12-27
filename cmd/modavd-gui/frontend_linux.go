//go:build linux && amd64 && modavd_flutter

package main

import (
	"bytes"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"

	"golang.org/x/sys/unix"

	"modavd/internal/host"
	"modavd/internal/logx"
	"modavd/internal/root"
	"modavd/internal/ui"
	"modavd/internal/update"
)

func frontendRoot(flag string) (*root.Root, error) {
	exe, err := os.Executable()
	if err != nil {
		return nil, err
	}
	own := filepath.Dir(exe)
	if flag != "" {
		other, err := filepath.Abs(flag)
		if err != nil {
			return nil, err
		}
		resolved, err := filepath.EvalSymlinks(other)
		if err != nil || resolved != own {
			return nil, fmt.Errorf("同包文件位置无效：%s。请检查目录链接", other)
		}
	}
	return root.New(own)
}

// An abstract Unix socket needs no filesystem cleanup and works with long paths.
// The address is public. Authenticate both endpoints using kernel credentials.
func frontendAddress(r *root.Root) string {
	return fmt.Sprintf("@modavd-flutter-%d-%s", os.Geteuid(), host.ManagerRootKey(r.Dir))
}

func verifyClient(r *root.Root, c net.Conn) bool {
	u, ok := c.(*net.UnixConn)
	if !ok {
		return false
	}
	raw, err := u.SyscallConn()
	if err != nil {
		return false
	}
	var peer *unix.Ucred
	err = raw.Control(func(fd uintptr) { peer, _ = unix.GetsockoptUcred(int(fd), unix.SOL_SOCKET, unix.SO_PEERCRED) })
	if err != nil || peer == nil || peer.Pid <= 0 || peer.Uid != uint32(os.Geteuid()) {
		return false
	}
	own, err := os.Executable()
	if err != nil || filepath.Dir(own) != r.Dir {
		return false
	}
	other, err := os.Readlink(fmt.Sprintf("/proc/%d/exe", peer.Pid))
	return err == nil && other == own
}

func reopenFrontend(r *root.Root, a guiArgs, log *logx.Logger) int {
	deadline := time.Now().Add(5 * time.Second)
	for {
		c, err := net.DialTimeout("unix", frontendAddress(r), time.Second)
		if err == nil {
			defer c.Close()
			if !verifyClient(r, c) {
				fatal("本机通道不是这个目录的管理器，已拒绝连接。")
				return 1
			}
			return sendFrontend(c, a, log)
		}
		// An explicitly requested browser/headless run uses the usual private state.
		if _, e := os.Stat(statePath(r)); e == nil {
			return reopen(r, a.noWindow, true, log, a.handoffID, a.start)
		}
		if time.Now().After(deadline) {
			fatalErr("读取本机管理器通道失败", err)
			return 1
		}
		time.Sleep(50 * time.Millisecond)
	}
}

func configureFrontend(r *root.Root, log *logx.Logger, opt *ui.Options) (func(), error) {
	bundle := update.NewLinuxBundle(r.Dir)
	restart := func() error {
		exe := filepath.Join(r.Dir, "modavd-gui")
		args := []string{exe, "--root", r.Dir}
		if opt.Reopen != nil {
			args = append([]string{exe}, opt.Reopen.Args...)
		}
		return unix.Exec(exe, args, os.Environ())
	}
	if again, err := bundle.Recover(); err != nil {
		return nil, err
	} else if again {
		return nil, restart()
	}
	if !opt.OpenWindow {
		return func() {}, nil
	}
	exe := filepath.Join(r.Dir, "ui", "flutter", "modavd_fluent")
	actual, err := filepath.EvalSymlinks(exe)
	if err != nil || actual != exe {
		return nil, fmt.Errorf("同包文件位置无效：%s。请检查目录链接", exe)
	}
	listener, err := net.Listen("unix", frontendAddress(r))
	if err != nil {
		return nil, fmt.Errorf("不能创建管理器本机通道: %w", err)
	}
	opt.Desktop = nil
	var mu sync.Mutex
	var child *ui.Window
	var control *os.File
	opt.PackageUpdater = bundle
	cleanup, err := serveFrontend(r, opt, listener, &ui.NativeWindowOptions{
		Open: func(base, token string) (*ui.Window, error) {
			mu.Lock()
			defer mu.Unlock()
			if child != nil {
				return child, nil
			}
			port, err := strconv.Atoi(strings.TrimSuffix(strings.TrimPrefix(base, "http://127.0.0.1:"), "/"))
			if err != nil {
				return nil, err
			}
			packet, err := bootstrapPacket(state{URL: base, Port: port, Token: token, PID: os.Getpid(), Root: r.Dir})
			if err != nil {
				return nil, err
			}
			// stdin is one-shot. fd 3 only carries focus requests and EOF on exit.
			read, write, err := os.Pipe()
			if err != nil {
				return nil, err
			}
			defer read.Close()
			cmd := exec.Command(exe, "--managed-session")
			cmd.Dir = filepath.Dir(exe)
			cmd.Stdin = bytes.NewReader(packet)
			cmd.ExtraFiles = []*os.File{read}
			cmd.Stderr = os.Stderr
			if err := cmd.Start(); err != nil {
				write.Close()
				return nil, fmt.Errorf("打不开 Flutter 窗口: %w", err)
			}
			done := make(chan struct{})
			control = write
			child = &ui.Window{Native: true, PID: uint32(cmd.Process.Pid), Started: time.Now(), Done: done}
			go func() {
				if err := cmd.Wait(); err != nil {
					log.Warnf("modavd_fluent: %v", err)
				}
				mu.Lock()
				defer mu.Unlock()
				write.Close()
				child = nil
				control = nil
				close(done)
			}()
			return child, nil
		},
		Change: func(pid uint32, _ bool) (bool, error) {
			mu.Lock()
			defer mu.Unlock()
			if child == nil || child.PID != pid {
				return false, nil
			}
			_ = control.SetWriteDeadline(time.Now().Add(time.Second))
			_, err := control.Write([]byte{'F'})
			return true, err
		},
		Close: func(pid uint32) error {
			mu.Lock()
			defer mu.Unlock()
			if child == nil || child.PID != pid {
				return nil
			}
			return control.Close()
		},
	})
	if err != nil {
		return nil, err
	}
	return func() {
		cleanup()
		mu.Lock()
		exited := child == nil
		mu.Unlock()
		warn := func(err error) { log.Warnf("Linux 整包切换失败：%v", err) }
		if err := bundle.Finish(exited, restart, warn); err != nil {
			warn(err)
			fatalErr("无法切换 Linux 整包，请重新打开管理器", err)
		}
	}, nil
}
