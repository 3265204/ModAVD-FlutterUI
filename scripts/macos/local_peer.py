"""Explicitly pair or retire two ad-hoc signed development tools on this Mac."""

import argparse
import fcntl
import os
from pathlib import Path
import re
import secrets
import stat
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from bundle import CLI_ROLE, DISPLAY, display_input, require, run, signature


def update(directory, pins, *, retire=False):
    """Reuse a matching private manifest. Never retire other pairs."""
    require(re.fullmatch(rb"[0-9a-f]{40}\n[0-9a-f]{40}\n", pins) and pins[:40] != pins[41:81])
    parent = os.open(directory, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW | os.O_CLOEXEC)
    try:
        st = os.fstat(parent)
        require(st.st_uid == os.getuid() and stat.S_IMODE(st.st_mode) == 0o700)
        fcntl.flock(parent, fcntl.LOCK_EX)
        for name in os.listdir(parent):
            if not re.fullmatch(r"mv\.peer\.[a-f0-9]{16}", name):
                continue
            try:
                fd = os.open(name, os.O_RDONLY | os.O_NOFOLLOW | os.O_CLOEXEC | os.O_NONBLOCK, dir_fd=parent)
            except OSError:
                continue
            try:
                info = os.fstat(fd)
                if (not stat.S_ISREG(info.st_mode) or stat.S_IMODE(info.st_mode) != 0o600 or
                        info.st_uid != os.getuid() or info.st_nlink != 1 or info.st_size != 82 or os.read(fd, 83) != pins):
                    continue
                if not retire:
                    return
                if os.path.samestat(info, os.stat(name, dir_fd=parent, follow_symlinks=False)):
                    os.unlink(name, dir_fd=parent)
            finally:
                os.close(fd)
        if retire:
            return
        name = "mv.peer." + secrets.token_hex(8)
        fd = os.open(name, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW | os.O_CLOEXEC,
                     0o600, dir_fd=parent)
        own = os.fstat(fd)
        try:
            require(stat.S_IMODE(own.st_mode) == 0o600 and own.st_uid == os.getuid() and own.st_nlink == 1)
            require(os.write(fd, pins) == len(pins))
            os.fsync(fd)
        except BaseException:
            if os.path.samestat(own, os.stat(name, dir_fd=parent, follow_symlinks=False)):
                os.unlink(name, dir_fd=parent)
            raise
        finally:
            os.close(fd)
    finally:
        os.close(parent)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", required=True, type=Path)
    parser.add_argument("--retire", action="store_true")
    args = parser.parse_args()
    os.umask(0o077)
    root = args.root.resolve(strict=True)
    manager, display = root / "ModAVD", root / ".modavd-window.noindex" / DISPLAY
    require(not manager.is_symlink() and display.resolve(strict=True) == display)
    pins = b"\n".join((signature(manager, CLI_ROLE), display_input(display))) + b"\n"
    directory = Path(run("/usr/bin/getconf", "DARWIN_USER_TEMP_DIR").decode().strip()).resolve(strict=True)
    require(Path("/private/var/folders") in directory.parents)
    update(directory, pins, retire=args.retire)
    print("Matching development pair retired." if args.retire else "Local development pair verified.")


if __name__ == "__main__":
    main()
