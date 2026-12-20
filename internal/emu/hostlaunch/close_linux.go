//go:build linux && amd64

package hostlaunch

import (
	"fmt"
	"os"
	"time"

	"github.com/jezek/xgb"
	"github.com/jezek/xgb/xproto"

	"modavd/internal/host"
	"modavd/internal/root"
)

// The SDK's Qt window advertises WM_DELETE_WINDOW but excludes Close from
// its Motif functions. Let the WM send that native request. Never terminate
// the guest or change the desktop's policy for other applications.
func enableWindowClose(p host.Process, index, console int) {
	if os.Getenv("DISPLAY") == "" || p.PID == 0 || p.Created == 0 {
		return
	}
	title := fmt.Sprintf("Android Emulator - %s:%d", root.AvdName(index), console)
	go func() {
		c, err := xgb.NewConn()
		if err != nil {
			return
		}
		defer c.Close()
		a := windowAtoms{}
		for name, dst := range map[string]*xproto.Atom{
			"_NET_CLIENT_LIST": &a.clients, "_NET_WM_PID": &a.pid, "_MOTIF_WM_HINTS": &a.motif,
			"WM_PROTOCOLS": &a.protocols, "WM_DELETE_WINDOW": &a.close,
		} {
			reply, err := xproto.InternAtom(c, false, uint16(len(name)), name).Reply()
			if err != nil {
				return
			}
			*dst = reply.Atom
		}
		screens := xproto.Setup(c).Roots
		if c.DefaultScreen < 0 || c.DefaultScreen >= len(screens) {
			return
		}
		// Mapping the Qt window is asynchronous. Avoid delaying boot if X11
		// is unavailable, the launcher exits, or another SDK changes its layout.
		deadline := time.Now().Add(20 * time.Second)
		for time.Now().Before(deadline) && p.Alive() {
			for _, w := range a.windows(c, screens[c.DefaultScreen].Root) {
				if a.restore(c, w, p, title) {
					return
				}
			}
			time.Sleep(250 * time.Millisecond)
		}
	}()
}

type windowAtoms struct{ clients, pid, motif, protocols, close xproto.Atom }

func property(c *xgb.Conn, w xproto.Window, atom, typ xproto.Atom, format byte, limit uint32) []byte {
	v, err := xproto.GetProperty(c, false, w, atom, typ, 0, limit).Reply()
	if err != nil || v.Type != typ || v.Format != format || v.BytesAfter != 0 {
		return nil
	}
	return v.Value
}

func (a windowAtoms) windows(c *xgb.Conn, rootWindow xproto.Window) []xproto.Window {
	// Reparenting WMs expose client windows here, not directly under the root.
	ids := property(c, rootWindow, a.clients, xproto.AtomWindow, 32, 4096)
	if ids == nil {
		if tree, err := xproto.QueryTree(c, rootWindow).Reply(); err == nil {
			return tree.Children
		}
		return nil
	}
	var windows []xproto.Window
	for ; len(ids) >= 4; ids = ids[4:] {
		windows = append(windows, xproto.Window(xgb.Get32(ids)))
	}
	return windows
}

func (a windowAtoms) restore(c *xgb.Conn, w xproto.Window, p host.Process, title string) bool {
	pid := property(c, w, a.pid, xproto.AtomCardinal, 32, 1)
	if len(pid) != 4 || xgb.Get32(pid) != p.PID {
		return false
	}
	if string(property(c, w, xproto.AtomWmName, xproto.AtomString, 8, 128)) != title {
		return false
	}
	protocols := property(c, w, a.protocols, xproto.AtomAtom, 32, 64)
	for ; len(protocols) >= 4; protocols = protocols[4:] {
		if xproto.Atom(xgb.Get32(protocols)) != a.close {
			continue
		}
		hints := property(c, w, a.motif, a.motif, 32, 5)
		if len(hints) != 20 {
			return false
		}
		if !allowClose(hints) || !p.Alive() {
			return true // the matching window already has a usable policy, or is gone
		}
		return xproto.ChangePropertyChecked(c, xproto.PropModeReplace, w, a.motif, a.motif, 32, 5, hints).Check() == nil
	}
	return false
}

// MWM_FUNC_ALL reverses the other bits: they list exclusions in that case.
func allowClose(hints []byte) bool {
	const functions = 1
	const all = 1
	const closeButton = 1 << 5
	if len(hints) != 20 || xgb.Get32(hints)&functions == 0 {
		return false
	}
	before := xgb.Get32(hints[4:])
	after := before | closeButton
	if before&all != 0 {
		after = before &^ closeButton
	}
	if after == before {
		return false
	}
	xgb.Put32(hints[4:], after)
	return true
}
