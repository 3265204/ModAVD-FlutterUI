#!/usr/bin/env python3
"""Apple Silicon FlutterUI local build. Requires a reviewed Manager checkout and release NextDisplay."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import platform
import plistlib
import re
import secrets
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from bundle import (APP, CLI_ROLE, DISPLAY, MAA_ROLE, MIN_OS, UI_ROLE, development_peer,
                    display_input, require, run, verify)

REPO = HERE.parent.parent
UI = REPO / "ui/flutter"
SWIFT = UI / "macos"
REVISION = "7ba05ddf9b7af365a5d690bd7c42718d74a17a75"  # Flutter 3.50.2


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
        helper, tests = folder / "maa-adb", folder / "native-tests"
        maa(helper)
        compile_swift([*shared(), SWIFT / "Runner/MaaExport.swift", SWIFT / "Runner/PlayCover.swift",
                       SWIFT / "Tests/main.swift"], tests)
        subprocess.run([tests, helper], check=True)


def flutter_source(stage, tool):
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
    subprocess.run(tool + ["pub", "get", "--enforce-lockfile"], cwd=source, check=True)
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


def frameworks(stage, sdk):
    require(run("git", "-C", sdk, "rev-parse", "HEAD").decode().strip() == REVISION, "Wrong Flutter revision")
    target = stage / "aot"
    tool = [sdk / "bin/flutter", "--no-version-check"]
    source = flutter_source(stage, tool)
    subprocess.run(tool + ["assemble", f"--output={target}", "-dTargetPlatform=darwin", "-dDarwinArchs=arm64",
                          "-dBuildMode=release", "-dTargetFile=lib/main.dart", "-dTreeShakeIcons=false",
                          "-dTrackWidgetCreation=false", "-dDartObfuscation=false",
                          "release_macos_bundle_flutter_assets"], cwd=source, check=True)
    verify_aot(target / "App.framework/App", source)
    return target


def runner(aot, destination):
    compile_swift([*shared(), *(SWIFT / "Runner").glob("*.swift")], destination, "-D", "LOCAL_PEER",
                  "-F", aot, "-framework", "FlutterMacOS", "-Xlinker", "-rpath",
                  "-Xlinker", "@executable_path/../Frameworks")


def manager_tool(repo, dest, resources, serial):
    env = dict(os.environ, MACOSX_DEPLOYMENT_TARGET=MIN_OS, CGO_ENABLED="1", GOOS="darwin", GOARCH="arm64",
               GOWORK="off", GOTOOLCHAIN="local")
    for name in ("CGO_CFLAGS", "CGO_CXXFLAGS", "CGO_LDFLAGS"):
        env[name] = f"-O2 -g -mmacosx-version-min={MIN_OS}"

    def go(*args):
        return run("go", *args, cwd=repo, env=env).decode().strip()

    go("build", "-mod=readonly", "-trimpath", "-buildvcs=false", "-ldflags=-s -w -buildid=" + serial,
       "-o", dest, ".")
    sign(dest, CLI_ROLE)
    modules = go("list", "-mod=readonly", "-deps", "-f",
                 "{{if .Module}}{{if not .Module.Main}}{{.Module.Path}} {{.Module.Version}}{{end}}{{end}}", ".")
    with (resources / "Go-Dependencies.txt").open("w", encoding="utf-8") as report:
        print("Go runtime", go("env", "GOVERSION"), file=report)
        print((Path(go("env", "GOROOT")) / "LICENSE").read_text(), file=report)
        for line in sorted(set(modules.splitlines())):
            if line.strip():
                name, version = line.split()
                folder = Path(go("list", "-mod=readonly", "-m", "-f", "{{.Dir}}", name))
                require(folder.is_absolute())
                print(name, version, file=report)
                print((folder / "LICENSE").read_text(), file=report)
    response = json.loads(run(dest, "--root", ".", "--quiet", "--json", "version",
                              cwd=resources.parent.parent.parent))
    require(response.get("ok") is True and response["data"]["protocol"] == 2)
    version = response["data"]["version"]
    require(re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version))
    return version


def icon(stage, resources):
    iconset = stage / "ModAVD.iconset"
    iconset.mkdir()
    for point in (16, 32, 128, 256, 512):
        for factor, suffix in ((1, ""), (2, "@2x")):
            file = iconset / f"icon_{point}x{point}{suffix}.png"
            size = str(point * factor)
            run("sips", "-s", "format", "png", "-z", size, size, UI / "assets/modavd-icon-256.png", "--out", file)
    run("iconutil", "-c", "icns", iconset, "-o", resources / "ModAVD.icns")


def assemble(stage, manager, display, sdk):
    display_input(display)
    aot = frameworks(stage, sdk)
    bundle = stage / APP
    contents = bundle / "Contents"
    frameworks_dir = contents / "Frameworks"
    resources = contents / "Resources"
    tools = resources / "Tools"
    binary = contents / "MacOS/ModAVD"
    binary.parent.mkdir(parents=True)
    tools.mkdir(parents=True)
    frameworks_dir.mkdir()
    runner(aot, binary)
    maa(tools / "maa-adb")
    for name in ("App", "FlutterMacOS"):
        framework = frameworks_dir / (name + ".framework")
        shutil.copytree(aot / framework.name, framework, symlinks=True)
        os.chmod(framework / name, 0o755)
        sign(framework)
    icon(stage, resources)
    for file in ("LICENSE", "NOTICE"):
        shutil.copyfile(REPO / file, resources / ("FlutterUI-" + file + ".txt"))
        shutil.copyfile(manager / file, resources / ("Manager-" + file + ".txt"))
    shutil.copyfile(sdk / "LICENSE", resources / "Flutter-LICENSE.txt")

    # New local code identities separate builds, including identical sources.
    # The outer app neither stores the peer label nor needs a Finder index.
    serial = str(secrets.randbelow(900000000) + 100000000)
    version = manager_tool(manager, tools / "modavd", resources, serial)
    peer = tools / DISPLAY
    shutil.copytree(display, peer)
    plist = peer / "Contents/Info.plist"
    display_info = plistlib.loads(plist.read_bytes())
    display_info.pop("ModAVDLocalBuildNumber", None)
    display_info["CFBundleVersion"] = serial
    plist.write_bytes(plistlib.dumps(display_info))
    sign(peer)
    (contents / "Info.plist").write_bytes(plistlib.dumps(dict(
        CFBundleName="ModAVD", CFBundleDisplayName="ModAVD", CFBundleExecutable="ModAVD",
        CFBundleIdentifier=UI_ROLE, CFBundleInfoDictionaryVersion="6.0", CFBundlePackageType="APPL",
        CFBundleIconFile="ModAVD.icns", CFBundleShortVersionString=version, CFBundleVersion=version,
        CFBundleDevelopmentRegion="zh-Hans", CFBundleLocalizations=["zh-Hans", "en"],
        LSMinimumSystemVersion=MIN_OS, NSHighResolutionCapable=True, NSPrincipalClass="NSApplication",
    )))
    sign(bundle)
    return bundle, version


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native-tests", action="store_true")
    parser.add_argument("--runner-test", action="store_true")
    parser.add_argument("--manager", type=Path)
    parser.add_argument("--display", type=Path)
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
    if args.runner_test:
        with tempfile.TemporaryDirectory() as work:
            runner(frameworks(Path(work), sdk), Path(work) / "ModAVD")
        return
    if not (args.manager and args.display and args.output):
        parser.error("provide --manager, --display and a fresh --output directory")
    output = args.output.absolute()
    require(not os.path.lexists(output), "Use a new output directory")
    manager = args.manager.resolve(strict=True)
    output.parent.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory(prefix=".flutter-stage-", dir=output.parent) as temporary:
        stage = Path(temporary)
        app, version = assemble(stage, manager, args.display.absolute(), sdk)
        files, pins = verify(app)
        product = stage / "product"
        product.mkdir()
        if args.dmg:
            import dmg
            dmg.create(app, version, files, product)
        else:
            app.rename(product / APP)
        with development_peer(pins):
            # A staging directory on the same filesystem. Never merge into an existing product.
            require(not os.path.lexists(output))
            product.rename(output)
    print("Local Flutter build verified.")


if __name__ == "__main__":
    main()
