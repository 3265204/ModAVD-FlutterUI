//go:build !modavd_flutter || (!windows && !(linux && amd64))

package main

import (
	"modavd/internal/logx"
	"modavd/internal/root"
	"modavd/internal/ui"
)

const flutterDistribution = false

func frontendRoot(flag string) (*root.Root, error) { return root.Resolve(flag) }

func configureFrontend(*root.Root, *logx.Logger, *ui.Options) (func(), error) {
	return func() {}, nil
}

func reopenFrontend(*root.Root, guiArgs, *logx.Logger) int { return 1 }
