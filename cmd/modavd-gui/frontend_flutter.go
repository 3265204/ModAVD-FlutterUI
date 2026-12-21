//go:build modavd_flutter && (windows || (linux && amd64))

package main

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"net"
	"net/http"
	"os"
	"strconv"
	"strings"
	"sync"
	"time"

	"modavd/internal/logx"
	"modavd/internal/root"
	"modavd/internal/ui"
	"modavd/internal/update"
)

const (
	flutterDistribution = true
	pipeLimit           = 8 << 10
	bootVersion         = 1
)

func bootstrapPacket(session state) ([]byte, error) {
	// Bootstrap material is anonymous stdin, not URL arguments, an env var,
	// a browser cookie jar, our single-instance pipe, or a temporary file.
	packet, err := json.Marshal(struct {
		Protocol int `json:"bootstrap"`
		state
	}{bootVersion, session})
	if err != nil || len(packet)+1 > pipeLimit {
		return nil, errors.New("不能建立本地管理器会话")
	}
	return append(packet, '\n'), nil
}

type peerRequest struct {
	Version   int     `json:"version"`
	NoWindow  bool    `json:"no_window,omitempty"`
	Browser   bool    `json:"browser,omitempty"`
	HandoffID string  `json:"handoff_id,omitempty"`
	Start     *string `json:"start,omitempty"`
	Launch    *string `json:"launch,omitempty"`
}
type peerReply struct {
	Error     string `json:"error,omitempty"`
	LoginFile string `json:"login_file,omitempty"`
}

func readPeer(conn net.Conn, body any) error {
	raw := json.NewDecoder(io.LimitReader(conn, pipeLimit))
	raw.DisallowUnknownFields()
	return raw.Decode(body)
}

func serveFrontend(r *root.Root, opt *ui.Options, listener net.Listener, window *ui.NativeWindowOptions) (func(), error) {
	ctx, cancel := context.WithCancel(context.Background())
	// Only an explicit browser or headless request needs a login file. Serialize
	// publication with teardown so it cannot reappear after instance.release.
	var loginMu sync.Mutex
	var page string
	if browserFile {
		page = loginPath(statePath(r))
	}
	publishLogin := func(st state) (string, error) {
		loginMu.Lock()
		defer loginMu.Unlock()
		if err := ctx.Err(); err != nil {
			return "", err
		}
		if err := prepareBrowserDir(); err != nil {
			return "", err
		}
		return page, writeBrowserFile(page, st.URL, st.Token, st.Port)
	}
	opt.Ready = func(base, token string) {
		p, _ := strconv.Atoi(strings.TrimSuffix(strings.TrimPrefix(base, "http://127.0.0.1:"), "/"))
		st := state{URL: base, Port: p, Token: token, PID: os.Getpid(), Root: r.Dir}
		go listenFrontend(ctx, r, listener, st, publishLogin)
	}
	opt.NativeWindow = window
	return func() {
		loginMu.Lock()
		cancel()
		loginMu.Unlock()
		_ = listener.Close()
	}, nil
}

func listenFrontend(ctx context.Context, r *root.Root, l net.Listener, st state, publishLogin func(state) (string, error)) {
	for {
		c, err := l.Accept()
		if err != nil {
			return
		}
		func() {
			defer c.Close()
			_ = c.SetDeadline(time.Now().Add(16 * time.Second))
			if ctx.Err() != nil || !verifyClient(r, c) {
				return
			}
			var q peerRequest
			if readPeer(c, &q) != nil || q.Version != bootVersion || (q.Browser && !browserFile) {
				return
			}
			err := executePeer(st, q)
			answer := peerReply{}
			if err == nil && q.Browser {
				answer.LoginFile, err = publishLogin(st)
			}
			if err != nil {
				answer.Error = err.Error()
			}
			_ = json.NewEncoder(c).Encode(answer)
		}()
	}
}

func executePeer(st state, q peerRequest) error {
	if q.HandoffID != "" {
		id, err := update.ParseHandoffID(q.HandoffID)
		if err != nil {
			return err
		}
		if err := forwardHandoff(st, id); err != nil {
			return err
		}
	}
	arg := func(s *string) string {
		if s == nil {
			return ""
		}
		return *s
	}
	req, err := parseStart(arg(q.Start), arg(q.Launch), q.Start != nil, q.Launch != nil)
	if err != nil {
		return err
	}
	if req != nil {
		if err := forwardStart(st, *req); err != nil {
			return err
		}
	}
	if !q.NoWindow && !q.Browser {
		status, _, err := postManagerWithin(st, "api/window", struct{}{}, 12*time.Second)
		if err != nil {
			return err
		}
		if status != http.StatusNoContent {
			return errors.New("未能打开同包 Flutter 窗口")
		}
	}
	return nil
}

func sendFrontend(c net.Conn, a guiArgs, log *logx.Logger) int {
	q := peerRequest{
		Version: bootVersion, NoWindow: a.noWindow, HandoffID: string(a.handoffID),
		Browser: browserFile && !useDesktop(a.noWindow, a.browser),
	}
	if a.start != nil {
		idx := strconv.Itoa(a.start.Index)
		q.Start = &idx
		if a.start.Launch != "" {
			q.Launch = &a.start.Launch
		}
	}
	_ = c.SetDeadline(time.Now().Add(18 * time.Second))
	if err := json.NewEncoder(c).Encode(q); err != nil {
		fatalErr("转交请求失败", err)
		return 1
	}
	var reply peerReply
	if err := readPeer(c, &reply); err != nil {
		fatalErr("等待同包管理器响应失败", err)
		return 1
	}
	if reply.Error != "" {
		fatal(reply.Error)
		return 1
	}
	if q.Browser {
		// Open in the caller's desktop session. No token travels over this channel.
		if reply.LoginFile == "" {
			fatal("管理器地址不对")
			return 1
		}
		showBrowserFile(reply.LoginFile, a.noWindow)
	}
	log.Infof("已由同一目录的管理器接收打开请求")
	return 0
}
