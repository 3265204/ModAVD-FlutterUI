package emu

import (
	"context"
	"errors"
	"time"

	"modavd/internal/emu/layerfps"
	"modavd/internal/errs"
)

// MeasureLayerFPS uses the existing manager transport for one read-only sample.
// The transport can include commands and guest data in errors. Never forward
// or wrap those errors, including on CLI runs with --verbose.
func MeasureLayerFPS(ctx context.Context, i int, shell func(context.Context, int, string, time.Duration) (*ShellResult, error)) (*layerfps.Result, error) {
	result, err := layerfps.Measure(ctx, func(probe context.Context, command string, timeout time.Duration) (string, error) {
		if err := probe.Err(); err != nil {
			return "", err
		}
		reply, err := shell(probe, i, command, timeout)
		if canceled := probe.Err(); canceled != nil {
			return "", canceled
		}
		if err != nil || reply == nil || reply.ExitCode != 0 {
			return "", layerfps.ErrUnavailable
		}
		return reply.Output, nil
	})
	if canceled := ctxErr(ctx); canceled != nil {
		return nil, canceled
	}
	if errors.Is(err, context.DeadlineExceeded) {
		return nil, errs.New(errs.Timeout, "测量前台图层帧率超时")
	}
	if err != nil {
		return nil, errs.New(errs.NotReady, "无法测量前台图层帧率。请确认实例正在运行，保持单个应用全屏显示并重试。")
	}
	return &result, nil
}
