package guesttune

import (
	"context"
	"strings"
	"time"
)

const (
	getMatchContentRate     = "cmd display get-match-content-frame-rate-pref"
	disableMatchContentRate = "cmd display set-match-content-frame-rate-pref 0"
	matchContentRateNever   = "Match content frame rate type: 0"
)

func (m Service) readRefreshPolicy(ctx context.Context, i int) (string, bool) {
	r := m.Shell(ctx, i, getMatchContentRate, 5*time.Second)
	return strings.TrimSpace(r.Out), r.Code == 0
}

func knownRefreshPolicy(v string) bool {
	return v == matchContentRateNever || v == "Match content frame rate type: 1" || v == "Match content frame rate type: 2"
}

// pinRenderMode uses Android's running DisplayModeDirector switching policy,
// not a game process modification. With min and peak already normalized to the
// virtual panel rate, SWITCHING_TYPE_NONE pins both primary and app-requested
// render ranges to the chosen physical mode instead of allowing divisors.
// It is intentionally a runtime-only binder call: AOSP's setModeSwitchingType
// does not persist MATCH_CONTENT_FRAME_RATE; a cold boot at <=60 Hz therefore
// uses the guest's original preference. Do not write that secure setting.
// This does not change game targets or explicitly modify battery/thermal settings.
func (m Service) pinRenderMode(ctx context.Context, i int) bool {
	ctx, cancel := context.WithTimeout(ctx, 5*time.Second)
	defer cancel()
	current, ok := m.readRefreshPolicy(ctx, i)
	if !ok || !knownRefreshPolicy(current) {
		return false
	}
	if current == matchContentRateNever {
		return true
	}
	if r := m.Shell(ctx, i, disableMatchContentRate, 5*time.Second); r.Code != 0 {
		return false
	}
	got, ok := m.readRefreshPolicy(ctx, i)
	return ok && got == matchContentRateNever
}
