package ui

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"strconv"
	"strings"
	"sync"

	"modavd/internal/emu"
	"modavd/internal/errs"
	"modavd/internal/logx"
	"modavd/internal/root"
)

// cliBackend delegates instance lifecycle operations (Create, Start, Stop,
// Delete, Clone) to the root's packaged CLI (tools\modavd.exe on Windows,
// modavd on Unix) so the UI always executes the CLI's logic instead of a stale
// embedded copy of emu.Manager.
type cliBackend struct {
	managerBackend
	cliPath string
	log     *logx.Logger
}

var _ backend = cliBackend{}

func newDefaultBackend(r *root.Root, l *logx.Logger) backend {
	base := managerBackend{emu.New(r, l)}
	if cliPath := findRootCLI(r.Dir); cliPath != "" {
		return cliBackend{managerBackend: base, cliPath: cliPath, log: l}
	}
	return base
}

func findRootCLI(rootDir string) string {
	var candidates []string
	if runtime.GOOS == "windows" {
		candidates = []string{
			filepath.Join(rootDir, "tools", "modavd.exe"),
			filepath.Join(rootDir, "modavd.exe"),
		}
	} else {
		candidates = []string{
			filepath.Join(rootDir, "modavd"),
			filepath.Join(rootDir, "tools", "modavd"),
		}
	}
	for _, p := range candidates {
		if st, err := os.Stat(p); err == nil && !st.IsDir() {
			return p
		}
	}
	return ""
}

type cliEnvelope struct {
	OK    bool            `json:"ok"`
	Data  json.RawMessage `json:"data"`
	Error *struct {
		Code    string `json:"code"`
		Message string `json:"message"`
		Advice  string `json:"advice"`
	} `json:"error"`
}

var cliProgressRE = regexp.MustCompile(`(?:新建中|复制中)\s+(\d+)%[：:]\s*(.+)`)

func (b cliBackend) runCLIJSON(ctx context.Context, args []string, progress func(emu.Progress), out any) error {
	fullArgs := append([]string{"--root", b.Root.Dir, "--json"}, args...)
	cmd := exec.CommandContext(ctx, b.cliPath, fullArgs...)
	stdoutPipe, err := cmd.StdoutPipe()
	if err != nil {
		return errs.Wrap(errs.Internal, err, "创建命令行输出管道失败")
	}
	stderrPipe, err := cmd.StderrPipe()
	if err != nil {
		return errs.Wrap(errs.Internal, err, "创建命令行错误管道失败")
	}
	if err := cmd.Start(); err != nil {
		return errs.Wrap(errs.LaunchFailed, err, "启动命令行工具失败: "+b.cliPath)
	}

	var stdout bytes.Buffer
	var stderrLines []string
	var wg sync.WaitGroup
	wg.Add(2)
	go func() {
		defer wg.Done()
		_, _ = io.Copy(&stdout, stdoutPipe)
	}()
	go func() {
		defer wg.Done()
		sc := bufio.NewScanner(stderrPipe)
		sc.Buffer(make([]byte, 0, 16*1024), 256*1024)
		for sc.Scan() {
			line := sc.Text()
			stderrLines = append(stderrLines, line)
			if b.log != nil {
				b.log.Infof("%s", line)
			}
			if progress != nil {
				if m := cliProgressRE.FindStringSubmatch(line); len(m) == 3 {
					if pct, err := strconv.Atoi(m[1]); err == nil {
						progress(emu.Progress{Done: pct * 10, Total: 1000, Message: strings.TrimSpace(m[2])})
					}
				}
			}
		}
	}()

	wg.Wait()
	waitErr := cmd.Wait()

	var env cliEnvelope
	raw := bytes.TrimSpace(stdout.Bytes())
	if len(raw) > 0 {
		if err := json.Unmarshal(raw, &env); err == nil {
			if !env.OK {
				code := errs.Internal
				msg := "命令行执行失败"
				advice := ""
				if env.Error != nil {
					if env.Error.Code != "" {
						code = env.Error.Code
					}
					if env.Error.Message != "" {
						msg = env.Error.Message
					}
					advice = env.Error.Advice
				}
				e := errs.New(code, msg)
				if advice != "" {
					e = e.WithAdvice(advice)
				}
				return e
			}
			if out != nil && len(env.Data) > 0 && string(env.Data) != "null" {
				if err := json.Unmarshal(env.Data, out); err != nil {
					return errs.Wrap(errs.Internal, err, "解析命令行输出失败")
				}
			}
			return nil
		}
	}

	if waitErr != nil {
		msg := waitErr.Error()
		if len(stderrLines) > 0 {
			msg = stderrLines[len(stderrLines)-1]
		}
		return errs.Wrap(errs.Internal, waitErr, msg)
	}
	return nil
}

func (b cliBackend) Create(ctx context.Context, req emu.CreateRequest) (*emu.InstanceInfo, error) {
	args := []string{"create"}
	if req.Resume {
		if req.Index == nil {
			return nil, errs.New(errs.InvalidArgument, "resume 缺少实例编号")
		}
		args = append(args, "--resume", strconv.Itoa(*req.Index))
	} else {
		if req.Index != nil {
			args = append(args, "--index", strconv.Itoa(*req.Index))
		}
		if req.Title != "" {
			args = append(args, "--title", req.Title)
		}
		if req.MemoryMB != nil {
			args = append(args, "--memory", fmt.Sprintf("%d", *req.MemoryMB))
		}
		if req.CPU != nil {
			args = append(args, "--cpu", strconv.Itoa(*req.CPU))
		}
		if req.DataPartitionGB != nil {
			args = append(args, "--data-gb", strconv.Itoa(*req.DataPartitionGB))
		}
		if req.DataEncryption != nil && *req.DataEncryption != "" {
			args = append(args, "--data-encryption", *req.DataEncryption)
		}
		if req.FPS != nil {
			args = append(args, "--fps", strconv.Itoa(*req.FPS))
		}
		if req.Resolution != nil {
			args = append(args, "--resolution", strconv.Itoa(*req.Resolution))
		}
		if req.DPI != nil {
			if *req.DPI == 0 {
				args = append(args, "--dpi", "auto")
			} else {
				args = append(args, "--dpi", strconv.Itoa(*req.DPI))
			}
		}
		if req.Orientation != nil && *req.Orientation != "" {
			args = append(args, "--orientation", *req.Orientation)
		}
		if req.Language != nil && *req.Language != "" {
			args = append(args, "--language", *req.Language)
		}
		if req.TimeZone != nil && *req.TimeZone != "" {
			args = append(args, "--timezone", *req.TimeZone)
		}
		if req.Engine != "" {
			args = append(args, "--engine", string(req.Engine))
		}
		if req.NoBridge {
			args = append(args, "--no-bridge")
		}
		if req.StockInstaller {
			args = append(args, "--stock-installer")
		}
		if req.Timeout > 0 {
			args = append(args, "--timeout", strconv.Itoa(int(req.Timeout.Seconds())))
		}
	}
	var res emu.InstanceInfo
	if err := b.runCLIJSON(ctx, args, req.Progress, &res); err != nil {
		return nil, err
	}
	return &res, nil
}

func (b cliBackend) Start(ctx context.Context, i int, opt emu.StartOptions) (*emu.StartResult, error) {
	args := []string{"start", strconv.Itoa(i)}
	if opt.Window {
		args = append(args, "--window")
	} else if opt.Headless {
		args = append(args, "--headless")
	}
	if opt.Timeout > 0 {
		args = append(args, "--timeout", strconv.Itoa(int(opt.Timeout.Seconds())))
	}
	if opt.NoBridge {
		args = append(args, "--no-bridge")
	}
	if opt.Launch != nil {
		target := opt.Launch.Package
		if opt.Launch.Activity != "" {
			target += "/" + opt.Launch.Activity
		}
		args = append(args, "--launch", target)
	}
	var res emu.StartResult
	if err := b.runCLIJSON(ctx, args, opt.Progress, &res); err != nil {
		return nil, err
	}
	return &res, nil
}

func (b cliBackend) Stop(ctx context.Context, i int, opt emu.StopOptions) (*emu.StopResult, error) {
	args := []string{"stop", strconv.Itoa(i)}
	if opt.Force {
		args = append(args, "--force")
	}
	if opt.CancelCreate {
		args = append(args, "--cancel-create")
	}
	var res emu.StopResult
	if err := b.runCLIJSON(ctx, args, nil, &res); err != nil {
		return nil, err
	}
	return &res, nil
}

func (b cliBackend) Delete(ctx context.Context, i int) (*emu.DeleteResult, error) {
	var res emu.DeleteResult
	if err := b.runCLIJSON(ctx, []string{"delete", strconv.Itoa(i), "--yes"}, nil, &res); err != nil {
		return nil, err
	}
	return &res, nil
}

func (b cliBackend) Clone(ctx context.Context, i int, req emu.CloneRequest) (*emu.CloneResult, error) {
	args := []string{"clone", strconv.Itoa(i)}
	if req.Title != "" {
		args = append(args, "--title", req.Title)
	}
	var res emu.CloneResult
	if err := b.runCLIJSON(ctx, args, req.Progress, &res); err != nil {
		return nil, err
	}
	return &res, nil
}
