"""Build a local Mac disk image and verify the actual read-only Finder volume."""

from __future__ import annotations

from contextlib import contextmanager
import hashlib
import os
from pathlib import Path
import plistlib
import re
import subprocess

from bundle import APP, require, run, verify

HDIUTIL = "/usr/bin/hdiutil"
DISKUTIL = "/usr/sbin/diskutil"
VOLUME = "ModAVD Flutter"
BACKGROUND = Path(__file__).with_name("dmg-background.swift")


def active(disk):
    """Only consider mounts of this exact image, never a matching volume name."""
    info = plistlib.loads(run(HDIUTIL, "info", "-plist"))
    result = []
    for image in info["images"]:
        path = image.get("image-path")
        if path and Path(path).resolve() == disk.resolve():
            result.extend(image.get("system-entities", []))
    return result


def candidates(nodes):
    whole, volumes, slices = [], [], []
    for node in nodes:
        if not isinstance(node, dict):
            continue
        device, mount = node.get("dev-entry"), node.get("mount-point")
        if isinstance(device, str) and re.fullmatch(r"(?:/dev/)?disk[0-9]+", device):
            whole.append(device)
        if isinstance(mount, str) and Path(mount).parent == Path("/Volumes") and Path(mount).name not in {".", ".."}:
            volumes.append(mount)
        if isinstance(device, str) and re.fullmatch(r"(?:/dev/)?disk[0-9]+(?:s[0-9]+)+", device):
            slices.append(device)
    return list(dict.fromkeys(whole + volumes + slices))


def detach(disk, nodes):
    # A malformed or incomplete attach plist may already have mounted the
    # volume. In that case recover its nodes using the unique staged path.
    if not candidates(nodes):
        nodes = active(disk)
    for target in candidates(nodes):
        try:
            run(DISKUTIL, "eject", target)
        except (RuntimeError, OSError):
            continue
        if not active(disk):
            return
        break
    # Do not guess a parent identifier from a slice or force-eject a busy disk.
    remaining = active(disk)
    for target in candidates(remaining):
        try:
            run(HDIUTIL, "detach", target)
        except (RuntimeError, OSError):
            continue
        if not active(disk):
            return
    require(not active(disk), "Could not detach the test image")


@contextmanager
def mounted(disk):
    run(HDIUTIL, "verify", disk)
    require(not active(disk), "Image already mounted")
    nodes = []
    try:
        result = subprocess.run([DISKUTIL, "image", "attach", "--readOnly", "--nobrowse",
                                 "--plist", disk], capture_output=True)
        require(result.returncode == 0, "Image attachment failed")
        entities = plistlib.loads(result.stdout).get("system-entities")
        require(isinstance(entities, list), "Invalid attachment metadata")
        nodes = [item for item in entities if isinstance(item, dict)]
        mounts = [Path(item["mount-point"]) for item in nodes if item.get("mount-point")]
        require(len(mounts) == 1 and os.path.ismount(mounts[0]), "Missing or ambiguous mount")
        require(os.statvfs(mounts[0]).f_flag & os.ST_RDONLY, "Expected read-only volume")
        yield mounts[0]
    finally:
        detach(disk, nodes)


def check_volume(mount, expected):
    mandatory = {APP, "Applications", ".DS_Store", ".VolumeIcon.icns", ".background.tiff"}
    system = {".fseventsd", ".Trashes", ".Spotlight-V100", ".TemporaryItems", ".metadata_never_index"}
    require(mandatory <= {p.name for p in mount.iterdir()} <= mandatory | system)
    require(os.readlink(mount / "Applications") == "/Applications")
    for name in mandatory - {APP, "Applications"}:
        p = mount / name
        require(p.is_file() and not p.is_symlink() and p.stat().st_size > 0)
    contents, _ = verify(mount / APP)
    require(contents == expected, "Mounted application differs from the sealed input")


def create(app, version, contents, destination):
    import dmgbuild

    # Whitelist one application. Never include the containing staging tree.
    run("/usr/bin/xcrun", "swift", BACKGROUND, app.parent, "local")
    target = destination / f"ModAVD-FlutterUI-{version}-macOS-arm64-local.dmg"
    require(not os.path.lexists(target))
    settings = {
        "format": "UDZO", "filesystem": "HFS+", "files": [str(app)],
        "symlinks": {"Applications": "/Applications"},
        "background": str(app.parent / "Install.png"),
        "icon": str(app / "Contents/Resources/ModAVD.icns"),
        "window_rect": ((160, 150), (688, 410)), "default_view": "icon-view",
        "icon_locations": {APP: (163, 200), "Applications": (525, 200)},
        # hide_extensions adds FinderInfo to sealed code and breaks strict verification.
        "text_size": 14, "icon_size": 116,
    }
    dmgbuild.build_dmg(str(target), VOLUME, settings=settings)
    with mounted(target) as mount:
        check_volume(mount, contents)
    with target.open("rb") as stream:
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    with target.with_suffix(".dmg.sha256").open("x", encoding="utf-8") as checksum:
        checksum.write(f"{digest}  {target.name}\n")
