//go:build !linux || !amd64

package ui

import (
	"context"
	"net/http"

	"modavd/internal/update"
)

func (s *server) linuxDesktopStatus(*update.Status) bool { return false }
func (s *server) checkForUpdates(ctx context.Context) (*update.Status, error) {
	return s.updater().Check(ctx)
}
func (s *server) applyLinuxDesktop(http.ResponseWriter, *[]int, string) bool { return false }
