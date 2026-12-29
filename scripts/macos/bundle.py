"""Integrity and local peer checks shared by assembly and mounted-image QA."""

from __future__ import annotations

from contextlib import contextmanager
import hashlib
import os
from pathlib import Path
import plistlib
import re
import secrets
import stat
import subprocess

APP = "ModAVD.app"
DISPLAY = "NextDisplay.app"
DISPLAY_ROLE = "org.modavd.NextDisplay.lab"
CLI_ROLE = "org.modavd.cli"
MAA_ROLE = "org.modavd.maa-adb"
UI_ROLE = "org.modavd.flutter"
MIN_OS = "13.0"
LEGAL = {"abseil", "c-ares", "grpc-NOTICE", "grpc-utf8_range", "grpc", "openssl",
         "protobuf-utf8_range", "protobuf", "re2"}


def require(value, reason="Unexpected application contents"):
    if not value:
        raise ValueError(reason)


def run(*args, **options):
    result = subprocess.run([str(s) for s in args], capture_output=True, **options)
    if result.returncode:
        # Never expose a peer identifier or a user's staging path.
        raise RuntimeError(f"{Path(args[0]).name} exited with status {result.returncode}")
    return result.stdout


def signature(path, role):
    run("/usr/bin/codesign", "--verify", "--deep", "--strict", path)
    detail = subprocess.run(["/usr/bin/codesign", "-dvvv", path], capture_output=True, check=True)
    lines = detail.stderr.splitlines()
    require(b"Identifier=" + role.encode() in lines and b"Signature=adhoc" in lines, "Wrong code identity")
    hashes = [line[7:] for line in lines if re.fullmatch(rb"CDHash=[a-f0-9]{40}", line)]
    require(len(hashes) == 1)
    return hashes[0]


def display_input(app):
    require(app.name == DISPLAY and app.is_dir() and not app.is_symlink())
    signature(app, DISPLAY_ROLE)
    info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    require(info.get("LSMinimumSystemVersion") == MIN_OS and info.get("CFBundleExecutable") == "NextDisplay")
    legal = app / "Contents/Resources/Legal"
    require(all((legal / (key + ".txt")).stat().st_size > 0 for key in LEGAL), "Missing display notices")
    binary = app / "Contents/MacOS/NextDisplay"
    require(run("lipo", "-archs", binary).strip() == b"arm64")
    payload = binary.read_bytes()
    require(not any(key in payload for key in (b"--probe", b"--lab", b"--fail-setup")), "Test display")
    require(not any(p.is_symlink() for p in app.rglob("*")))


def fingerprint(bundle, forbidden):
    """Inspect and hash each regular file in one pass. Keep link text in the inventory."""
    require(bundle.is_dir() and not bundle.is_symlink())
    files = {}
    forbidden = (*forbidden, b"/.dart_tool/flutter_build/dart_plugin_registrant.dart")
    overlap = max(map(len, forbidden)) - 1
    for path in bundle.rglob("*"):
        name = path.relative_to(bundle)
        require(not path.name.startswith(("mv.peer.", "mv.ui.", ".next-session")),
                "Development state inside the app")
        if path.is_symlink():
            parts = name.parts
            require(len(parts) >= 4 and parts[:2] == ("Contents", "Frameworks")
                    and parts[2] in {"App.framework", "FlutterMacOS.framework"}, "Unexpected symlink")
            link = os.readlink(path)
            framework = bundle / Path(*parts[:3])
            require(not os.path.isabs(link) and ".." not in Path(link).parts
                    and path.resolve(strict=True).is_relative_to(framework.resolve(strict=True)),
                    "Framework link escapes its bundle")
            files[name] = ("link", link)
        elif path.is_file():
            digest = hashlib.sha256()
            tail = b""
            with path.open("rb") as stream:
                for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                    digest.update(chunk)
                    window = tail + chunk
                    require(not any(secret in window for secret in forbidden), "Development metadata leak")
                    tail = window[-overlap:]
            files[name] = ("file", digest.digest(), stat.S_IMODE(path.stat().st_mode) & 0o111)
        else:
            require(path.is_dir(), "Unexpected special file")
    return files


def verify(bundle):
    info = plistlib.loads((bundle / "Contents/Info.plist").read_bytes())
    require(info.get("CFBundleIdentifier") == UI_ROLE and info.get("CFBundleExecutable") == "ModAVD"
            and info.get("LSMinimumSystemVersion") == MIN_OS)
    signature(bundle, UI_ROLE)
    tools = bundle / "Contents/Resources/Tools"
    require({p.name for p in tools.iterdir()} == {"modavd", "maa-adb", DISPLAY})
    signature(tools / "maa-adb", MAA_ROLE)
    pins = (signature(tools / "modavd", CLI_ROLE), signature(tools / DISPLAY, DISPLAY_ROLE))
    require(pins[0] != pins[1])
    frameworks = bundle / "Contents/Frameworks"
    require({p.name for p in frameworks.iterdir()} == {"App.framework", "FlutterMacOS.framework"})
    for name in ("App", "FlutterMacOS"):
        require(run("lipo", "-archs", frameworks / (name + ".framework") / name).strip() == b"arm64")
    return fingerprint(bundle, pins), b"\n".join(pins) + b"\n"


@contextmanager
def development_peer(pins):
    """Only the local builder can issue a pair. Never store its label in the app or the DMG."""
    require(re.fullmatch(rb"[0-9a-f]{40}\n[0-9a-f]{40}\n", pins) and pins[:40] != pins[41:81])
    root = Path(run("/usr/bin/getconf", "DARWIN_USER_TEMP_DIR").decode().strip()).resolve(strict=True)
    require(Path("/private/var/folders") in root.parents)
    parent = os.open(root, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW | os.O_CLOEXEC)
    try:
        st = os.fstat(parent)
        require(st.st_uid == os.getuid() and stat.S_IMODE(st.st_mode) == 0o700)
        name = "mv.peer." + secrets.token_hex(8)
        fd = os.open(name, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW | os.O_CLOEXEC,
                     0o600, dir_fd=parent)
        own = os.fstat(fd)
        try:
            require(stat.S_IMODE(own.st_mode) == 0o600 and own.st_uid == os.getuid() and own.st_nlink == 1)
            require(os.write(fd, pins) == len(pins))
            os.fsync(fd)
            yield
        except BaseException:
            if os.path.samestat(own, os.stat(name, dir_fd=parent, follow_symlinks=False)):
                os.unlink(name, dir_fd=parent)
            raise
        finally:
            os.close(fd)
    finally:
        os.close(parent)
