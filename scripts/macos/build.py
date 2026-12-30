#!/usr/bin/env python3
"""Apple Silicon FlutterUI local build. Standalone HTTP client and Maa adapter."""

from __future__ import annotations

import argparse
import base64
import json
import os
from pathlib import Path
import platform
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from bundle import APP, MAA_ROLE, MIN_OS, UI_ROLE, require, run, verify

REPO = HERE.parent.parent
UI = REPO / "ui/flutter"
SWIFT = UI / "macos"
REVISION = dict(line.split("=", 1) for line in (HERE.parent / "flutter-sdk.env").read_text().splitlines())["FLUTTER_REVISION"]


def sign(path, role=None):
    args = ["--identifier", role] if role else []
    run("/usr/bin/codesign", "--force", "--sign", "-", "--timestamp=none", *args, path)


def compile_swift(sources, target, *flags):
    subprocess.run(["/usr/bin/xcrun", "swiftc", "-warnings-as-errors", "-O", "-target",
                    f"arm64-apple-macos{MIN_OS}", *flags, *sorted(sources), "-o", target], check=True)


def shared():
    return list((SWIFT / "Shared").glob("*.swift"))


def maa(target):
    compile_swift([*shared(), SWIFT / "MaaADB/main.swift"], target)
    sign(target, MAA_ROLE)


def native_tests():
    with tempfile.TemporaryDirectory() as work:
        folder = Path(work)
        helper, tests = folder / "maa-adb", folder / "tools/modavd-manager"
        tests.parent.mkdir()
        maa(helper)
        primary = folder / "ModAVD.app/Contents/MacOS/ModAVD"
        primary.parent.mkdir(parents=True)
        shutil.copy2(helper, primary)
        compile_swift([*shared(), SWIFT / "Runner/MaaExport.swift", SWIFT / "Runner/PlayCover.swift",
                       SWIFT / "Runner/BundledTools.swift", SWIFT / "Tests/main.swift"], tests,
                      "-import-objc-header", SWIFT / "Runner/Owner.h")
        sign(tests, "org.modavd.manager-cli")
        subprocess.run([tests, helper], check=True)


def flutter_source(stage, tool, *, offline=False):
    # Flutter retains its generated plugin registrant URI in the AOT snapshot.
    # Provide a package URI for that source in a disposable build tree. Never
    # edit the user's package config or patch a compiled binary.
    source = stage / "ui"
    source.mkdir()
    (source / "macos").mkdir()
    for name in ("pubspec.yaml", "pubspec.lock", "l10n.yaml", "analysis_options.yaml"):
        shutil.copyfile(UI / name, source / name)
    for name in ("lib", "assets"):
        shutil.copytree(UI / name, source / name)
    subprocess.run(tool + ["pub", "get", "--enforce-lockfile"] + (["--offline"] if offline else []), cwd=source, check=True)
    path = source / ".dart_tool/package_config.json"
    packages = json.loads(path.read_bytes())
    require(packages["configVersion"] == 2)
    name = "modavd_generated"
    require(all(p["name"] != name for p in packages["packages"]))
    packages["packages"].append({
        "name": name, "rootUri": "flutter_build/", "packageUri": "", "languageVersion": "3.10",
    })
    path.write_text(json.dumps(packages), encoding="utf-8")
    return source


def verify_aot(binary, source):
    data = binary.read_bytes()
    require(b"package:modavd_generated/dart_plugin_registrant.dart" in data,
            "Missing portable Flutter plugin URI")
    for path in (source, UI, Path.home()):
        require(os.fsencode(path) not in data and path.as_uri().encode() not in data,
                "Local source path in App.framework")


def frameworks(stage, sdk, version, *, offline=False):
    require(run("git", "-C", sdk, "rev-parse", "HEAD").decode().strip() == REVISION, "Wrong Flutter revision")
    target = stage / "aot"
    tool = [sdk / "bin/flutter", "--no-version-check"]
    source = flutter_source(stage, tool, offline=offline)
    define = base64.b64encode(f"FLUTTERUI_VERSION={version}".encode()).decode("ascii")
    subprocess.run(tool + ["assemble", f"--output={target}", "-dTargetPlatform=darwin", "-dDarwinArchs=arm64",
                          "-dBuildMode=release", f"-dDartDefines={define}", "-dTargetFile=lib/main.dart", "-dTreeShakeIcons=false",
                          "-dTrackWidgetCreation=false", "-dDartObfuscation=false",
                          "release_macos_bundle_flutter_assets"], cwd=source, check=True)
    verify_aot(target / "App.framework/App", source)
    return target


def runner(aot, destination, *, local_peer=False):
    # Resolve the native file selector from the lockfile-backed, disposable
    # package config, not an arbitrary directory in the global pub cache.
    from urllib.parse import urlparse, unquote
    config = aot.parent / "ui/.dart_tool/package_config.json"
    plugin, = [entry for entry in json.loads(config.read_bytes())["packages"]
               if entry["name"] == "file_selector_macos"]
    uri = urlparse(plugin["rootUri"])
    require(uri.scheme == "file" and not uri.netloc)
    directory = Path(unquote(uri.path)) / "macos/file_selector_macos/Sources/file_selector_macos"
    sources = [*shared(), *(SWIFT / "Runner").glob("*.swift"), *directory.glob("*.swift")]
    flags = ["-D", "LOCAL_PEER"] if local_peer else []
    compile_swift(sources, destination, *flags, "-import-objc-header", SWIFT / "Runner/Owner.h",
                  "-F", aot, "-framework", "FlutterMacOS", "-Xlinker", "-rpath",
                  "-Xlinker", "@executable_path/../Frameworks")
    return directory / "Resources/PrivacyInfo.xcprivacy"


def bundle_version(version):
    match = re.fullmatch(r"([0-9]+\.[0-9]+\.[0-9]+)(?:-[0-9A-Za-z]+(?:\.[0-9A-Za-z]+)*)?", version)
    require(match, "Expected X.Y.Z with an optional dot-separated alphanumeric prerelease suffix")
    return match[1]


def license_file(folder):
    for name in ("LICENSE", "LICENSE.md", "LICENSE.txt", "COPYING", "COPYING.md", "COPYING.txt"):
        path = folder / name
        if path.is_file() and not path.is_symlink() and path.stat().st_size:
            return path
    raise ValueError("Missing license notice")


def icon(stage, resources):
    iconset = stage / "ModAVD.iconset"
    iconset.mkdir()
    for point in (16, 32, 128, 256, 512):
        for factor, suffix in ((1, ""), (2, "@2x")):
            file = iconset / f"icon_{point}x{point}{suffix}.png"
            size = str(point * factor)
            run("sips", "-s", "format", "png", "-z", size, size, UI / "assets/modavd-icon-256.png", "--out", file)
    run("iconutil", "-c", "icns", iconset, "-o", resources / "ModAVD.icns")


def assemble(stage, sdk, version, *, local_peer=False, offline=False):
    aot = frameworks(stage, sdk, version, offline=offline)
    bundle = stage / APP
    contents = bundle / "Contents"
    frameworks_dir = contents / "Frameworks"
    resources = contents / "Resources"
    tools = resources / "Tools"
    binary = contents / "MacOS/ModAVD"
    binary.parent.mkdir(parents=True)
    tools.mkdir(parents=True)
    frameworks_dir.mkdir()
    privacy = runner(aot, binary, local_peer=local_peer)
    shutil.copyfile(privacy, resources / "PrivacyInfo.xcprivacy")
    maa(tools / "maa-adb")
    for name in ("App", "FlutterMacOS"):
        framework = frameworks_dir / (name + ".framework")
        shutil.copytree(aot / framework.name, framework, symlinks=True)
        os.chmod(framework / name, 0o755)
        sign(framework)
    icon(stage, resources)
    shutil.copyfile(license_file(REPO), resources / "FlutterUI-LICENSE.txt")
    shutil.copyfile(REPO / "NOTICE", resources / "FlutterUI-NOTICE.txt")
    shutil.copyfile(license_file(sdk), resources / "Flutter-LICENSE.txt")
    # Version belongs to the standalone frontend. The Manager version is
    # reported by /api/info, never inferred from the DMG or a bundled CLI.
    numeric = bundle_version(version)
    (contents / "Info.plist").write_bytes(plistlib.dumps(dict(
        CFBundleName="ModAVD", CFBundleDisplayName="ModAVD", CFBundleExecutable="ModAVD",
        CFBundleIdentifier=UI_ROLE, CFBundleInfoDictionaryVersion="6.0", CFBundlePackageType="APPL",
        CFBundleIconFile="ModAVD.icns", CFBundleShortVersionString=numeric, CFBundleVersion=numeric,
        ModAVDFrontendVersion=version,
        CFBundleDevelopmentRegion="zh-Hans", CFBundleLocalizations=["zh-Hans", "en"],
        LSMinimumSystemVersion=MIN_OS, NSHighResolutionCapable=True, NSPrincipalClass="NSApplication",
    )))
    sign(bundle)
    return bundle, version


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native-tests", action="store_true")
    parser.add_argument("--runner-test", action="store_true")
    parser.add_argument("--version", help="Frontend version (defaults to pubspec.yaml)")
    parser.add_argument("--offline", action="store_true", help="Resolve the lockfile from a prepared pub cache")
    parser.add_argument("--local-peer", action="store_true", help="Allow an existing local Manager/display pair")
    parser.add_argument("--flutter", type=Path, default=os.environ.get("FLUTTER_ROOT"))
    parser.add_argument("--output", type=Path)
    parser.add_argument("--dmg", action="store_true", help="Publish a local disk image instead of an app directory")
    args = parser.parse_args()
    require(platform.system() == "Darwin" and platform.machine() == "arm64", "Requires Apple Silicon")
    os.umask(0o077)
    for key in list(os.environ):
        if key.startswith(("MODAVD_", "DYLD_")):
            del os.environ[key]
    if args.native_tests:
        native_tests()
        return
    require(args.flutter is not None, "Set FLUTTER_ROOT or pass --flutter")
    sdk = args.flutter.resolve(strict=True)
    version = args.version or re.search(r"(?m)^version:\s*([^+\s]+)", (UI / "pubspec.yaml").read_text())[1]
    bundle_version(version)
    if args.runner_test:
        with tempfile.TemporaryDirectory() as work:
            runner(frameworks(Path(work), sdk, version, offline=args.offline), Path(work) / "ModAVD", local_peer=args.local_peer)
        return
    if not args.output:
        parser.error("provide a fresh --output directory")
    output = args.output.absolute()
    require(not os.path.lexists(output), "Use a new output directory")
    output.parent.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory(prefix=".flutter-stage-", dir=output.parent) as temporary:
        stage = Path(temporary)
        app, version = assemble(stage, sdk, version, local_peer=args.local_peer, offline=args.offline)
        files = verify(app)
        product = stage / "product"
        product.mkdir()
        if args.dmg:
            import dmg
            dmg.create(app, version, files, product)
        else:
            app.rename(product / APP)
        # A staging directory on the same filesystem. Never merge into an existing product.
        require(not os.path.lexists(output))
        product.rename(output)
    print("Local Flutter build verified.")


if __name__ == "__main__":
    main()
