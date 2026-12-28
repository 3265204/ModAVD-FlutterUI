"""Assemble a Linux x64 package from FlutterUI, Fishtank and verified Next guest components."""

import argparse
from contextlib import redirect_stdout
import gzip
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
# The release workflow uses isolated Python (-I).
sys.path.insert(0, str(HERE))
import guest_components

PLATFORM = "linux-x64"
WINDOW_MANIFEST = "window-runtime-manifest.json"
PROGRAMS = {"modavd", "modavd-gui", "install-desktop.sh", "ui/flutter/modavd_fluent", "ui/fishtank/fishtank"}
REQUIRED = PROGRAMS | {
    "LICENSE", "NOTICE", "ui/flutter/lib/libapp.so", "ui/flutter/lib/libflutter_linux_gtk.so",
    "ui/flutter/data/icudtl.dat", "ui/flutter/data/flutter_assets/NOTICES.Z",
    "ui/fishtank/lib64/libandroid-emu-protos.so", "ui/fishtank/lib64/qt/lib/libQt6WidgetsAndroidEmu.so.6",
    "ui/fishtank/lib64/qt/plugins/platforms/libqxcbAndroidEmu.so", "LICENSES/Fishtank-NOTICE.txt",
}


def window_archives(pin):
    """Reject other platforms and previously assembled packages as window inputs."""
    if (not pin or pin["repo"] != "ModAVD/ModAVDPrebuilts"
            or not re.fullmatch(r"window-linux-x64-v[0-9]+\.[0-9]+\.[0-9]+", pin["tag"])):
        raise ValueError("Register linux-x64.window from ModAVD/ModAVDPrebuilts in package-inputs.json")
    names = set(pin["files"]) - {"SHA256SUMS.txt"}
    binaries = [n for n in names if n.endswith(".tar.gz") and not n.endswith("-sources.tar.gz")]
    if len(binaries) == 1:
        binary = binaries[0]
        source = binary.removesuffix(".tar.gz") + "-sources.tar.gz"
        if names == {binary, source, WINDOW_MANIFEST}:
            return binary, source
    raise ValueError(f"linux-x64.window needs a .tar.gz, its -sources.tar.gz and {WINDOW_MANIFEST}")


def unpack(archive, root, *, window=False):
    """Copy only the component's files. Create sibling library links last, never extract through one."""
    prefix = None
    links = {}
    with tarfile.open(archive, "r|gz") as stream:
        for item in stream:
            if item.isdir():
                continue
            name = item.name.removeprefix("./")
            if "\\" in name or ":" in name or any(p in ("", ".", "..") for p in name.split("/")):
                raise ValueError(f"Unsafe path: {item.name}")
            if window:
                # The prebuilt has one enclosing folder. The preview is archived from inside its root.
                folder, _, name = name.partition("/")
                prefix = prefix or folder
                allowed = prefix == folder and name.startswith(("ui/fishtank/", "LICENSES/"))
            else:
                allowed = (name in {"modavd", "modavd-gui", "install-desktop.sh", "LICENSE", "NOTICE"}
                           or name.startswith("ui/flutter/"))
                if name == guest_components.GUEST or name.startswith(guest_components.GUEST + "/"):
                    allowed = False
            if not allowed:
                raise ValueError(f"Unexpected file in {archive.name}: {item.name}")
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            if item.issym() and name.startswith("ui/fishtank/lib64/"):
                if path in links or not re.fullmatch(r"[\w+-]+\.so(?:\.\d+)*", item.linkname):
                    raise ValueError(f"Invalid library link: {name} -> {item.linkname}")
                links[path] = item.linkname
            elif item.isfile():
                with path.open("xb") as target:
                    shutil.copyfileobj(stream.extractfile(item), target)
                path.chmod(0o755 if item.mode & 0o111 else 0o644)
            else:
                raise ValueError(f"Unsupported archive entry: {item.name}")
    for path, target in links.items():
        if not path.with_name(target).is_file():
            raise ValueError(f"Missing library target: {target}")
        path.symlink_to(target)


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def inventory(root):
    for name in sorted(REQUIRED):
        path = root / name
        if not path.is_file() or not path.stat().st_size or (name in PROGRAMS and not path.stat().st_mode & 0o111):
            raise ValueError(f"Missing, empty or non-executable package file: {name}")
    files = {}
    for path in sorted(root.rglob("*")):
        name = path.relative_to(root).as_posix()
        if path.is_symlink():
            files[name] = {"link": path.readlink().as_posix()}
        elif path.is_file():
            files[name] = {"size": path.stat().st_size, "sha256": digest(path)}
    return files


def archive(root, dest):
    def normalize(info):
        info.uid = info.gid = info.mtime = 0
        info.uname = info.gname = ""
        return info

    with dest.open("xb") as raw, gzip.GzipFile("", "wb", fileobj=raw, mtime=0) as compressed:
        with tarfile.open(fileobj=compressed, mode="w|") as output:
            output.add(root, arcname=root.name, filter=normalize)


def git_head(repo):
    return subprocess.check_output(["git", "-C", repo, "rev-parse", "HEAD"], text=True).strip()


def assemble(version, preview, window, pin, upstream, output):
    binary, source = window_archives(pin)
    commit = git_head(ROOT)
    inputs = {"flutterui": {"repo": "ModAVD/ModAVD-FlutterUI", "commit": commit,
                            "files": {preview.name: digest(preview)}},
              "window": pin, "modavd_commit": git_head(upstream)}
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as work:
        root = Path(work) / f"ModAVD-{version}-{PLATFORM}"
        (root / "sdk").mkdir(parents=True)
        unpack(preview, root)
        unpack(window / binary, root, window=True)
        for name in ("README.md", "README.en.md"):
            shutil.copyfile(ROOT / name, root / name)
        sources = Path(work) / (root.name + "-sources")
        sources.mkdir()
        pins, versions = guest_components.stage(ROOT, commit, Path(work), root, sources)
        inputs.update(pins)
        files = inventory(root)
        manifest = {"version": version, "platform": PLATFORM, "inputs": inputs, "files": files,
                    "components": guest_components.components(versions, files)}
        (root / "modavd-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

        (sources / "inputs.json").write_text(json.dumps(inputs, indent=2) + "\n", encoding="utf-8")
        for name in (source, WINDOW_MANIFEST):
            shutil.copyfile(window / name, sources / name)
        subprocess.run(["git", "-C", ROOT, "archive", "--format=tar.gz", "--prefix=FlutterUI/",
                        "-o", sources / "FlutterUI.tar.gz", commit], check=True)
        archive(root, output / (root.name + ".tar.gz"))
        archive(sources, output / (sources.name + ".tar.gz"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--modavd", required=True, type=Path, help="checkout of ModAVD/ModAVD")
    parser.add_argument("--version", required=True)
    parser.add_argument("--preview", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()

    # Use the same pin validation, downloads and final checks as the repository accepting the package.
    sys.path.insert(0, str(args.modavd.resolve() / "tools/pubrel"))
    import desktop_package
    import package_inputs

    if not re.fullmatch(desktop_package.VERSION, args.version):
        parser.error("--version must be X.Y.Z")
    raw = package_inputs.PINS.read_text(encoding="utf-8")
    registered = json.loads(raw).get(PLATFORM, {}).get("version")
    if not registered:
        parser.error("Register linux-x64.window in ModAVD/ModAVD tools/pubrel/config/package-inputs.json first")
    # The input may be from the last release. Do not require a preparatory version bump on each reuse.
    _, parts = package_inputs.load_pins(raw, registered, PLATFORM)
    pin = parts.get("window")
    _, source = window_archives(pin)
    with tempfile.TemporaryDirectory() as temp, redirect_stdout(sys.stderr):
        window = Path(temp) / "window"
        package_inputs.download({"window": pin}, Path(temp))
        desktop_package.check_archive(window / source)
        manifest = json.loads((window / WINDOW_MANIFEST).read_text(encoding="utf-8"))
        if not isinstance(manifest, dict) or not manifest or manifest.get("platform", PLATFORM) != PLATFORM:
            parser.error(f"Invalid Linux window manifest: {WINDOW_MANIFEST}")
        assemble(args.version, args.preview, window, pin, args.modavd, args.output)
    notes = args.modavd / "ports/linux/RELEASE-NOTES.md"
    hashes = desktop_package.check(args.version, args.output, notes if notes.is_file() else HERE / notes.name)
    package = {"repo": "ModAVD/ModAVD-FlutterUI", "tag": f"package-linux-x64-v{args.version}", "files": hashes}
    print(json.dumps({PLATFORM: {"version": args.version, "window": pin, "package": package}}, indent=2))


if __name__ == "__main__":
    main()
