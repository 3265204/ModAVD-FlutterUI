package update

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"slices"

	"golang.org/x/sys/unix"
)

// renameat2 exchanges a complete unit with its backup without ever removing
// the launcher. A process interruption between exchanges is recoverable even
// if the last syscall succeeded just before the interruption: use the two
// inode identities rather than a counter of completed steps.
const exchangeDir = ".modavd-updating"
const exchangeRecord = "exchange.json"

type bundleExchange struct {
	PID       int
	Units     map[string][2]uint64
	Manifests [2]string
}

func unitID(path string) (uint64, error) {
	var st unix.Stat_t
	if err := unix.Lstat(path, &st); err != nil {
		return 0, err
	}
	if st.Mode&unix.S_IFMT != unix.S_IFREG && st.Mode&unix.S_IFMT != unix.S_IFDIR {
		return 0, fmt.Errorf("不能替换链接或特殊文件 %s", path)
	}
	return st.Ino, nil
}

func (b *LinuxBundle) planExchange(work string) error {
	if _, err := os.Lstat(filepath.Join(b.root, exchangeDir)); !errors.Is(err, os.ErrNotExist) {
		return fmt.Errorf("上次更新尚未完成，请重新启动管理器")
	}
	// Probe both rename operations on this filesystem before shutting down
	// a single instance. No files from the installation are involved.
	first, second := filepath.Join(work, "probe-a"), filepath.Join(work, "probe-b")
	if err := os.Mkdir(first, 0700); err != nil {
		return err
	}
	if err := unix.Renameat2(unix.AT_FDCWD, first, unix.AT_FDCWD, second, unix.RENAME_NOREPLACE); err != nil {
		return err
	}
	if err := os.Mkdir(first, 0700); err != nil {
		return err
	}
	if err := unix.Renameat2(unix.AT_FDCWD, first, unix.AT_FDCWD, second, unix.RENAME_EXCHANGE); err != nil {
		return err
	}
	if err := errors.Join(os.Remove(first), os.Remove(second)); err != nil {
		return err
	}
	if err := unix.Access(filepath.Join(b.root, "ui"), unix.W_OK|unix.X_OK); err != nil {
		return err
	}
	plan := bundleExchange{PID: os.Getpid(), Units: make(map[string][2]uint64)}
	for side, dir := range []string{b.root, work} {
		for _, name := range bundleUnits {
			ino, err := unitID(filepath.Join(dir, name))
			if err != nil {
				return err
			}
			pair := plan.Units[name]
			pair[side] = ino
			plan.Units[name] = pair
		}
		digest, err := bundleHash(context.Background(), filepath.Join(dir, bundleManifest))
		if err != nil {
			return err
		}
		plan.Manifests[side] = digest
	}
	raw, err := json.Marshal(plan)
	if err != nil {
		return err
	}
	return os.WriteFile(filepath.Join(work, exchangeRecord), raw, 0600)
}

// All names come from the updater, never from a persisted journal.
func (b *LinuxBundle) exchangePlan(dir string) (*bundleExchange, error) {
	if !bundleDirectory(dir) || !bundleDirectory(filepath.Join(dir, "ui")) || !bundleDirectory(filepath.Join(b.root, "ui")) {
		return nil, fmt.Errorf("更新目录无效，已保留回退文件")
	}
	name := filepath.Join(dir, exchangeRecord)
	info, err := os.Lstat(name)
	if err != nil || !info.Mode().IsRegular() || info.Size() > 16384 {
		return nil, fmt.Errorf("缺少更新记录")
	}
	raw, err := os.ReadFile(name)
	if err != nil {
		return nil, err
	}
	var plan bundleExchange
	if json.Unmarshal(raw, &plan) != nil || plan.PID <= 0 || len(plan.Units) != len(bundleUnits) {
		return nil, fmt.Errorf("更新记录无效")
	}
	return &plan, nil
}

func (b *LinuxBundle) exchanged(dir, name string, plan *bundleExchange) (bool, error) {
	live, err := unitID(filepath.Join(b.root, name))
	if err != nil {
		return false, err
	}
	backup, err := unitID(filepath.Join(dir, name))
	if err != nil {
		return false, err
	}
	switch plan.Units[name] {
	case [2]uint64{live, backup}:
		return false, nil
	case [2]uint64{backup, live}:
		return true, nil
	default:
		return false, fmt.Errorf("更新期间 %s 已更改，已保留回退文件", name)
	}
}

func (b *LinuxBundle) exchange(dir string, plan *bundleExchange, forward bool) error {
	units := slices.Clone(bundleUnits)
	if !forward {
		slices.Reverse(units)
	}
	for _, name := range units {
		switched, err := b.exchanged(dir, name, plan)
		if err != nil {
			return err
		}
		if switched == forward {
			continue
		}
		if err := unix.Renameat2(unix.AT_FDCWD, filepath.Join(b.root, name), unix.AT_FDCWD, filepath.Join(dir, name), unix.RENAME_EXCHANGE); err != nil {
			return fmt.Errorf("无法交换 %s: %w", name, err)
		}
	}
	return nil
}

// Retire the journal before removing any backup. An interrupted cleanup must
// not cause the just-confirmed installation to roll back on the next start.
func retireExchange(dir string) error {
	tmp, err := os.MkdirTemp(filepath.Dir(dir), ".modavd-retired-")
	if err != nil {
		return err
	}
	if err := os.Rename(dir, filepath.Join(tmp, "retired")); err != nil {
		os.Remove(tmp)
		return err
	}
	// Only the rename decides whether this transaction is still pending.
	// A cleanup failure must never undo a successful startup.
	_ = os.RemoveAll(tmp)
	return nil
}

func (b *LinuxBundle) rollback() error {
	dir := filepath.Join(b.root, exchangeDir)
	plan, err := b.exchangePlan(dir)
	if err != nil {
		return err
	}
	if err := b.exchange(dir, plan, false); err != nil {
		return err
	}
	return retireExchange(dir)
}

// Recover runs under the single-manager lock before launching any frontend.
// Exec preserves the PID. Any other process is recovering an interrupted run.
func (b *LinuxBundle) Recover() (restart bool, err error) {
	dir := filepath.Join(b.root, exchangeDir)
	if _, err := os.Lstat(dir); errors.Is(err, os.ErrNotExist) {
		return false, nil
	}
	plan, err := b.exchangePlan(dir)
	if err != nil {
		return false, err
	}
	if plan.PID == os.Getpid() {
		done, err := b.exchanged(dir, "modavd-gui", plan)
		if err != nil {
			return false, err
		}
		if done {
			b.awaitingFrontend = true
			return false, nil
		}
	}
	return true, b.rollback()
}

// The new Flutter client has reached its authenticated startup handshake.
func (b *LinuxBundle) Connected() error {
	b.mu.Lock()
	defer b.mu.Unlock()
	if !b.awaitingFrontend {
		return nil
	}
	if err := retireExchange(filepath.Join(b.root, exchangeDir)); err != nil {
		return err
	}
	b.awaitingFrontend = false
	return nil
}

func (b *LinuxBundle) install(work string) error {
	defer os.RemoveAll(work)
	plan, err := b.exchangePlan(work)
	if err != nil {
		return err
	}
	for side, dir := range []string{b.root, work} {
		m, err := readBundle(dir)
		if err != nil {
			return err
		}
		got, err := bundleHash(context.Background(), filepath.Join(dir, bundleManifest))
		if err != nil || got != plan.Manifests[side] {
			return fmt.Errorf("更新期间清单已变化")
		}
		if err := verifyBundle(context.Background(), dir, m); err != nil {
			return err
		}
	}
	if err := b.Busy(); err != nil {
		return err
	}
	dir := filepath.Join(b.root, exchangeDir)
	if err := unix.Renameat2(unix.AT_FDCWD, work, unix.AT_FDCWD, dir, unix.RENAME_NOREPLACE); err != nil {
		return err
	}
	if err := b.exchange(dir, plan, true); err != nil {
		return errors.Join(err, b.rollback())
	}
	return nil
}

// Finish runs after the server has drained and the launcher closed its
// control socket. A successful exec never returns. If the new executable
// fails or its Flutter child exits before connecting, restore the old units.
func (b *LinuxBundle) Finish(childExited bool, restart func() error, warn func(error)) error {
	b.mu.Lock()
	defer b.mu.Unlock()
	if !b.awaitingFrontend && b.stage == "" {
		return nil
	}
	if !childExited {
		if b.stage != "" {
			os.RemoveAll(b.stage)
		}
		return fmt.Errorf("Flutter 窗口尚未退出，未切换文件")
	}
	if !b.awaitingFrontend {
		if err := b.install(b.stage); err != nil {
			warn(err)
			if _, stateErr := os.Lstat(filepath.Join(b.root, exchangeDir)); !errors.Is(stateErr, os.ErrNotExist) {
				return err
			}
			return restart()
		}
		if err := restart(); err != nil {
			warn(err)
		}
	}
	if err := b.rollback(); err != nil {
		return err
	}
	return restart()
}
