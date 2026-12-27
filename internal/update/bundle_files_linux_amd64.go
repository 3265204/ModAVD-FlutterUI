package update

// The Linux distribution is produced by ports/linux/package.py. Neither SDK
// contents nor user data belong to its inventory. Never unpack into a live root.

import (
	"archive/tar"
	"compress/gzip"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

const bundleManifest = "modavd-manifest.json"

// Exchange only these units, with the program that relaunches us last.
// In particular, do not replace ui itself (other frontends can coexist).
var bundleUnits = []string{
	"LICENSE", "NOTICE", "README.md", "README.en.md", "LICENSES",
	"install-desktop.sh", "ui/flutter", "ui/fishtank", "modavd", bundleManifest, "modavd-gui",
}

var bundlePrograms = []string{"modavd", "modavd-gui", "install-desktop.sh", "ui/flutter/modavd_fluent", "ui/fishtank/fishtank"}

// Keep in sync with REQUIRED in ports/linux/package.py. A valid manifest
// cannot make a partial package (e.g. a launcher with no Flutter engine) usable.
var bundleRequired = append([]string{
	"LICENSE", "NOTICE", "ui/flutter/lib/libapp.so", "ui/flutter/lib/libflutter_linux_gtk.so",
	"ui/flutter/data/icudtl.dat", "ui/flutter/data/flutter_assets/NOTICES.Z",
	"ui/fishtank/lib64/libandroid-emu-protos.so", "ui/fishtank/lib64/qt/lib/libQt6WidgetsAndroidEmu.so.6",
	"ui/fishtank/lib64/qt/plugins/platforms/libqxcbAndroidEmu.so", "LICENSES/Fishtank-NOTICE.txt",
}, bundlePrograms...)

var libraryName = regexp.MustCompile(`^[a-zA-Z0-9_+-]+\.so(\.[0-9]+)*$`)

type bundleFile struct {
	Size   int64
	SHA256 string
	Link   string
}
type bundleInventory struct {
	Version  string
	Platform string
	Files    map[string]bundleFile
}

func bundleDirectory(path string) bool {
	info, err := os.Lstat(path)
	return err == nil && info.IsDir()
}

func readBundle(root string) (*bundleInventory, error) {
	name := filepath.Join(root, bundleManifest)
	info, err := os.Lstat(name)
	if err != nil || !info.Mode().IsRegular() || info.Size() > 4<<20 || !bundleDirectory(filepath.Join(root, "ui")) {
		return nil, fmt.Errorf("缺少 Linux x64 整包清单或界面目录")
	}
	raw, err := os.ReadFile(name)
	if err != nil {
		return nil, err
	}
	var m bundleInventory
	if err := json.Unmarshal(raw, &m); err != nil || m.Platform != "linux-x64" || len(m.Files) == 0 {
		return nil, fmt.Errorf("Linux x64 整包清单无效")
	}
	if v, ok := ParseVersion(m.Version); !ok || m.Version != v.Display() {
		return nil, fmt.Errorf("Linux x64 整包版本无效")
	}
	for _, name := range bundleRequired {
		entry, ok := m.Files[name]
		if !ok || entry.Size <= 0 || len(entry.SHA256) != 64 || entry.Link != "" {
			return nil, fmt.Errorf("清单中缺少 %s", name)
		}
	}
	return &m, nil
}

type bundleReader struct {
	ctx context.Context
	io.Reader
}

func (r bundleReader) Read(p []byte) (int, error) {
	if err := r.ctx.Err(); err != nil {
		return 0, err
	}
	return r.Reader.Read(p)
}

func bundleHash(ctx context.Context, path string) (string, error) {
	f, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer f.Close()
	h := sha256.New()
	if _, err := io.Copy(h, bundleReader{ctx, f}); err != nil {
		return "", err
	}
	return hex.EncodeToString(h.Sum(nil)), nil
}

func bundleLink(name, target string) bool {
	return strings.HasPrefix(name, "ui/fishtank/lib64/") && libraryName.MatchString(target)
}

// Walk just the managed units, in both directions: an unlisted local file
// (including one added to a library directory) must not be silently removed.
func verifyBundle(ctx context.Context, dir string, m *bundleInventory) error {
	count := 0
	for _, unit := range bundleUnits {
		if unit == bundleManifest {
			continue
		}
		err := filepath.WalkDir(filepath.Join(dir, unit), func(path string, entry fs.DirEntry, err error) error {
			if err != nil {
				return err
			}
			if err := ctx.Err(); err != nil {
				return err
			}
			if entry.IsDir() {
				return nil
			}
			name, err := filepath.Rel(dir, path)
			if err != nil {
				return err
			}
			info, err := entry.Info()
			if err != nil {
				return err
			}
			want, ok := m.Files[name]
			if !ok {
				return fmt.Errorf("整包目录中有清单以外的文件 %s，请先移出", name)
			}
			count++
			if info.Mode()&os.ModeSymlink != 0 {
				link, err := os.Readlink(path)
				if err != nil || !bundleLink(name, link) || want != (bundleFile{Link: link}) {
					return fmt.Errorf("库链接无效：%s", name)
				}
				dest, err := os.Lstat(filepath.Join(filepath.Dir(path), link))
				if err != nil || !dest.Mode().IsRegular() {
					return fmt.Errorf("库链接目标无效：%s", name)
				}
				return nil
			}
			if !info.Mode().IsRegular() || info.Size() != want.Size || want.Link != "" {
				return fmt.Errorf("文件与整包清单不符：%s", name)
			}
			got, err := bundleHash(ctx, path)
			if err != nil {
				return err
			}
			if got != want.SHA256 {
				return fmt.Errorf("文件校验失败：%s", name)
			}
			return nil
		})
		if err != nil {
			return err
		}
	}
	if count != len(m.Files) {
		return fmt.Errorf("整包文件与清单不完整")
	}
	for _, name := range bundlePrograms {
		info, err := os.Lstat(filepath.Join(dir, name))
		if err != nil || !info.Mode().IsRegular() || info.Mode()&0100 == 0 {
			return fmt.Errorf("缺少可执行程序 %s", name)
		}
	}
	return nil
}

func allowedBundlePath(name string, dir bool) bool {
	if dir && (name == "ui" || name == "sdk") {
		return true
	}
	for _, unit := range bundleUnits {
		tree := unit == "LICENSES" || strings.HasPrefix(unit, "ui/")
		if name == unit {
			return dir == tree
		}
		if tree && strings.HasPrefix(name, unit+"/") {
			return true
		}
	}
	return false
}

func unpackBundle(ctx context.Context, input io.Reader, dest string, version Version) error {
	stream, err := gzip.NewReader(input)
	if err != nil {
		return err
	}
	defer stream.Close()
	// Bound both expanded data and tar metadata, including PAX headers.
	limited := &io.LimitedReader{R: bundleReader{ctx, stream}, N: 4 << 30}
	tr := tar.NewReader(limited)
	prefix := "ModAVD-" + version.Display() + "-linux-x64/"
	seen := map[string]bool{}
	links := map[string]string{}
	for {
		h, err := tr.Next()
		if err == io.EOF {
			break
		}
		if err != nil {
			return err
		}
		dir := h.Typeflag == tar.TypeDir
		if dir && h.Name == prefix {
			continue
		}
		name, ok := strings.CutPrefix(h.Name, prefix)
		if dir {
			name = strings.TrimSuffix(name, "/")
		}
		if !ok || !fs.ValidPath(name) || strings.ContainsAny(name, "\\:") || !allowedBundlePath(name, dir) ||
			seen[name] || len(seen) >= 50000 || h.Size > 1<<30 || (name == bundleManifest && h.Size > 4<<20) {
			return fmt.Errorf("Linux 整包包含非法或重复路径：%q", h.Name)
		}
		seen[name] = true
		target := filepath.Join(dest, name)
		if err := os.MkdirAll(filepath.Dir(target), 0755); err != nil {
			return err
		}
		switch h.Typeflag {
		case tar.TypeDir:
			if err := os.MkdirAll(target, 0755); err != nil {
				return err
			}
		case tar.TypeReg:
			mode := os.FileMode(0644)
			if h.Mode&0111 != 0 {
				mode = 0755
			}
			f, err := os.OpenFile(target, os.O_CREATE|os.O_EXCL|os.O_WRONLY, mode)
			if err != nil {
				return err
			}
			_, err = io.Copy(f, tr)
			if closeErr := f.Close(); err != nil {
				return err
			} else if closeErr != nil {
				return closeErr
			}
		case tar.TypeSymlink:
			if !bundleLink(name, h.Linkname) {
				return fmt.Errorf("非法库链接：%s", name)
			}
			links[target] = h.Linkname
		default:
			return fmt.Errorf("不支持的整包文件类型：%s", name)
		}
	}
	// Read the gzip trailer before accepting a tar EOF. Never write through links.
	if n, err := io.Copy(io.Discard, limited); err != nil || limited.N == 0 || n > 1<<20 {
		return fmt.Errorf("Linux 整包压缩流无效")
	}
	for name, target := range links {
		if err := os.Symlink(target, name); err != nil {
			return err
		}
	}
	m, err := readBundle(dest)
	if err != nil {
		return err
	}
	if m.Version != version.Display() {
		return fmt.Errorf("整包版本与发布版本不一致")
	}
	return verifyBundle(ctx, dest, m)
}
