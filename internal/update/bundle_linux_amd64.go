package update

import (
	"context"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"sync"

	"modavd/internal/download"
	"modavd/internal/errs"
	"modavd/internal/host"
)

// LinuxBundle is owned by the Flutter launcher under its per-root manager
// lock. A standalone CLI or a system SDK must never enable this updater.
type LinuxBundle struct {
	root             string
	client           *download.Client
	mu               sync.Mutex
	stage            string
	awaitingFrontend bool
}

func NewLinuxBundle(dir string) *LinuxBundle {
	client := download.NewHTTPClient(0)
	client.CheckRedirect = func(req *http.Request, via []*http.Request) error {
		u := req.URL
		if len(via) >= download.MaxRedirects || u.Scheme != "https" || u.User != nil ||
			(u.Host != "github.com" && u.Host != "api.github.com" && !strings.HasSuffix(u.Host, ".githubusercontent.com")) {
			return fmt.Errorf("Linux 整包下载地址无效")
		}
		return nil
	}
	return &LinuxBundle{root: dir, client: &download.Client{HTTP: client}}
}

func (b *LinuxBundle) Status() *Status {
	st := &Status{Root: b.root, Source: SourceGitHub, Phase: "idle", Notices: []string{}}
	m, err := readBundle(b.root)
	if err != nil {
		st.NotUpdatableReason = "请先安装 ModAVD Linux x64 整包，单独的预览版或 SDK 无法更新"
		return st
	}
	st.CurrentVersion = "v" + m.Version
	st.Updatable = true
	return st
}

type linuxRelease struct {
	Tag        string `json:"tag_name"`
	Draft      bool
	Prerelease bool
	Assets     []struct {
		Name   string
		Size   int64
		Digest string
		State  string
	}
}

// /latest may name a Windows-only release. Only accept the exact runtime
// asset on a canonical stable tag; never use a URL supplied by the client.
func linuxCandidate(raw []byte, installed Version) (*release, error) {
	var releases []linuxRelease
	if err := json.Unmarshal(raw, &releases); err != nil || releases == nil {
		return nil, fmt.Errorf("无法读取 GitHub 发布列表")
	}
	var best *release
	for _, r := range releases {
		v, ok := ParseVersion(r.Tag)
		if !ok || v.String() != r.Tag || r.Draft || r.Prerelease || !installed.Less(v) || (best != nil && v.Less(best.version)) {
			continue
		}
		name := "ModAVD-" + v.Display() + "-linux-x64.tar.gz"
		for _, a := range r.Assets {
			if a.Name != name || a.State != "uploaded" {
				continue
			}
			if best != nil && best.version == v {
				return nil, fmt.Errorf("GitHub 上存在重复的 Linux 整包")
			}
			best = &release{version: v, tag: r.Tag, assetName: name, size: a.Size, sha256: a.Digest,
				url: "https://github.com/ModAVD/ModAVD/releases/download/" + r.Tag + "/" + name}
		}
	}
	if best != nil {
		digest, ok := strings.CutPrefix(best.sha256, "sha256:")
		sum, err := hex.DecodeString(digest)
		if !ok || err != nil || len(sum) != 32 || best.size <= 0 || best.size >= 2<<30 {
			return nil, fmt.Errorf("GitHub 上的 Linux 整包缺少有效的大小或 SHA-256")
		}
		best.sha256 = strings.ToLower(digest)
	}
	return best, nil
}

func (b *LinuxBundle) latest(ctx context.Context) (*Status, *release, error) {
	st := b.Status()
	if !st.Updatable {
		return st, nil, errs.New(errs.NotReady, st.NotUpdatableReason)
	}
	current, _ := ParseVersion(st.CurrentVersion)
	raw, err := b.client.Bytes(ctx, githubReleases+"?per_page=100", "GitHub 发布列表", 16<<20, apiTimeout)
	if err != nil {
		return st, nil, errs.Wrap(errs.UpdateUnavailable, err, "无法检查 Linux 整包更新："+err.Error())
	}
	r, err := linuxCandidate(raw, current)
	if err != nil {
		return st, nil, errs.Wrap(errs.UpdateRejected, err, err.Error())
	}
	st.Checked = true
	st.LatestSource = SourceGitHub
	if r == nil {
		st.Message = "没有找到更新的 Linux x64 整包"
	} else {
		st.LatestVersion = r.tag
		st.UpdateAvailable = true
		st.ReleaseURL = "https://github.com/ModAVD/ModAVD/releases/tag/" + r.tag
		// The Flutter client redacts 64 hex digits as a possible session
		// token. Send the verified public digest in unpadded base64url.
		digest, _ := hex.DecodeString(r.sha256)
		st.PackageID = r.tag + "@" + base64.RawURLEncoding.EncodeToString(digest)
	}
	return st, r, nil
}

func (b *LinuxBundle) Check(ctx context.Context) (*Status, error) {
	st, _, err := b.latest(ctx)
	return st, err
}

// Prepare keeps the verified files private. The caller must either discard
// them or queue them for exchange *after* the native window has exited.
func (b *LinuxBundle) Prepare(ctx context.Context, id string, report func(Progress)) (func(bool), error) {
	report(Progress{Stage: "checking", Percent: -1, Message: "正在核对 Linux 整包版本"})
	st, r, err := b.latest(ctx)
	if err != nil {
		return nil, err
	}
	if r == nil || id != st.PackageID {
		return nil, errs.New(errs.NotReady, "发布内容已变化，请重新检查更新")
	}
	work, err := os.MkdirTemp(b.root, ".modavd-download-")
	if err != nil {
		return nil, errs.Wrap(errs.NotReady, err, "无法写入安装目录，请检查权限和磁盘空间")
	}
	keep := false
	defer func() {
		if !keep {
			os.RemoveAll(work)
		}
	}()
	archive := filepath.Join(work, "download.tar.gz")
	var last int64 = -1
	err = b.client.File(ctx, download.FileOptions{URL: r.url, Path: archive, Size: r.size, Label: r.assetName, Progress: func(n int64) {
		percent := n * 100 / r.size
		if percent != last {
			report(Progress{Stage: "downloading", Message: "正在下载 " + r.assetName, Done: n, Total: r.size, Percent: float64(percent)})
			last = percent
		}
	}})
	if err != nil {
		return nil, errs.Wrap(errs.UpdateUnavailable, err, "下载 Linux 整包失败："+err.Error())
	}
	report(Progress{Stage: "verifying", Message: "正在校验 Linux 整包", Percent: -1})
	digest, err := bundleHash(ctx, archive)
	if err != nil || digest != r.sha256 {
		return nil, errs.Wrap(errs.UpdateRejected, err, "Linux 整包 SHA-256 校验失败")
	}
	f, err := os.Open(archive)
	if err != nil {
		return nil, err
	}
	report(Progress{Stage: "extracting", Message: "正在解压并核对文件清单", Percent: -1})
	err = unpackBundle(ctx, f, work, r.version)
	f.Close()
	if err != nil {
		return nil, errs.Wrap(errs.UpdateRejected, err, "无法验证 Linux 整包："+err.Error())
	}
	if err := os.Remove(archive); err != nil {
		return nil, err
	}
	m, err := readBundle(b.root)
	if err != nil || "v"+m.Version != st.CurrentVersion {
		return nil, errs.New(errs.NotReady, "当前整包已变化，请重新检查更新")
	}
	if err := verifyBundle(ctx, b.root, m); err != nil {
		return nil, errs.Wrap(errs.NotReady, err, "当前整包有本地变更："+err.Error())
	}
	if err := b.planExchange(work); err != nil {
		return nil, errs.Wrap(errs.NotReady, err, "无法准备回退副本："+err.Error())
	}
	keep = true
	return func(commit bool) {
		if !commit {
			os.RemoveAll(work)
			return
		}
		b.mu.Lock()
		b.stage = work
		b.mu.Unlock()
	}, nil
}

// Do not swap a separate CLI, Fishtank or SDK process that is still in use.
// The managed Flutter child is closed by the manager after confirmation.
func (b *LinuxBundle) Busy() error {
	procs, err := host.ListProcesses()
	if err != nil {
		return err
	}
	for _, p := range procs {
		if int(p.PID) == os.Getpid() {
			continue
		}
		exe, err := p.ImagePath()
		if err != nil {
			continue
		}
		name, err := filepath.Rel(b.root, exe)
		if err != nil {
			continue
		}
		if name == "modavd" || name == "modavd-gui" || strings.HasPrefix(name, "ui/fishtank/") ||
			strings.HasPrefix(name, "sdk/emulator/") || (name == "ui/flutter/modavd_fluent" && int(p.PPID) != os.Getpid()) {
			return errs.Newf(errs.Busy, "还有进程在使用 %s，请先关闭再更新", name)
		}
	}
	return nil
}
