package ui

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"

	"modavd/internal/emu"
	"modavd/internal/errs"
	"modavd/internal/root"
)

func TestCLIBackendHelperProcess(t *testing.T) {
	if os.Getenv("MODAVD_TEST_CLI_HELPER") != "1" {
		return
	}
	args := os.Args
	idx := -1
	for i, a := range args {
		if a == "--" {
			idx = i + 1
			break
		}
	}
	if idx < 0 {
		os.Exit(2)
	}
	cliArgs := args[idx:]
	joined := strings.Join(cliArgs, " ")
	if strings.Contains(joined, "fail-busy") {
		fmt.Fprintln(os.Stdout, `{"ok":false,"error":{"code":"busy","message":"instance busy","advice":"wait"}}`)
		os.Exit(1)
	}
	fmt.Fprintln(os.Stderr, "新建中 35%：正在准备")
	switch {
	case strings.Contains(joined, " create "):
		_ = json.NewEncoder(os.Stdout).Encode(map[string]any{
			"ok": true,
			"data": emu.InstanceInfo{
				Index: 2,
				Name:  "mas_2",
				Title: joined,
			},
		})
	case strings.Contains(joined, " start "):
		_ = json.NewEncoder(os.Stdout).Encode(map[string]any{
			"ok": true,
			"data": emu.StartResult{
				Launched: true,
				Instance: emu.InstanceInfo{Index: 2, Name: "mas_2"},
			},
		})
	case strings.Contains(joined, " stop "):
		_ = json.NewEncoder(os.Stdout).Encode(map[string]any{
			"ok": true,
			"data": emu.StopResult{
				Index:  2,
				Method: "graceful",
			},
		})
	case strings.Contains(joined, " delete "):
		_ = json.NewEncoder(os.Stdout).Encode(map[string]any{
			"ok": true,
			"data": emu.DeleteResult{
				Index: 2,
				Name:  "mas_2",
			},
		})
	default:
		fmt.Fprintln(os.Stdout, `{"ok":false,"error":{"code":"usage","message":"unexpected args"}}`)
		os.Exit(2)
	}
	os.Exit(0)
}

func makeFakeCLI(t *testing.T, rootDir string) string {
	t.Helper()
	t.Setenv("MODAVD_TEST_CLI_HELPER", "1")
	dir := filepath.Join(rootDir, "tools")
	if err := os.MkdirAll(dir, 0o755); err != nil {
		t.Fatal(err)
	}
	var path string
	var body string
	if runtime.GOOS == "windows" {
		path = filepath.Join(dir, "modavd.cmd")
		body = fmt.Sprintf("@echo off\r\n\"%s\" -test.run=^TestCLIBackendHelperProcess$ -- %%*\r\n", os.Args[0])
	} else {
		path = filepath.Join(dir, "modavd")
		body = fmt.Sprintf("#!/bin/sh\nexec \"%s\" -test.run='^TestCLIBackendHelperProcess$' -- \"$@\"\n", os.Args[0])
	}
	if err := os.WriteFile(path, []byte(body), 0o755); err != nil {
		t.Fatal(err)
	}
	return path
}

func TestCLIBackendDelegatesLifecycle(t *testing.T) {
	rootDir := t.TempDir()
	cliPath := makeFakeCLI(t, rootDir)
	b := cliBackend{
		managerBackend: managerBackend{emu.New(&root.Root{Dir: rootDir}, nil)},
		cliPath:        cliPath,
	}

	enc := "none"
	mem := 2048
	cpu := 2
	var gotPct int
	info, err := b.Create(context.Background(), emu.CreateRequest{
		Title:          "demo",
		MemoryMB:       &mem,
		CPU:            &cpu,
		DataEncryption: &enc,
		Progress: func(p emu.Progress) {
			gotPct = p.Percent()
		},
	})
	if err != nil {
		t.Fatalf("Create failed: %v", err)
	}
	if info.Index != 2 || !strings.Contains(info.Title, "--data-encryption none") || !strings.Contains(info.Title, "--memory 2048") {
		t.Fatalf("unexpected Create result: %+v", info)
	}
	if gotPct != 35 {
		t.Fatalf("progress percent = %d; want 35", gotPct)
	}

	sr, err := b.Start(context.Background(), 2, emu.StartOptions{Window: true})
	if err != nil || !sr.Launched {
		t.Fatalf("Start = %+v, %v", sr, err)
	}

	st, err := b.Stop(context.Background(), 2, emu.StopOptions{Force: true})
	if err != nil || st.Method != "graceful" {
		t.Fatalf("Stop = %+v, %v", st, err)
	}

	dr, err := b.Delete(context.Background(), 2)
	if err != nil || dr.Index != 2 {
		t.Fatalf("Delete = %+v, %v", dr, err)
	}

	_, err = b.Create(context.Background(), emu.CreateRequest{Title: "fail-busy"})
	if errs.CodeOf(err) != errs.Busy {
		t.Fatalf("expected errs.Busy, got %v", err)
	}
}
