"""Offline Linux packaging tests. All binaries and the source checkout are temporary fixtures."""

import io
import json
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "ports/linux"))
import package
import guest_components as guests


def tar(path, files, links=()):
    with tarfile.open(path, "w:gz") as stream:
        for name in files:
            info = tarfile.TarInfo(name)
            info.size = 3
            info.mode = 0o755 if name.removeprefix("window/") in package.PROGRAMS else 0o644
            stream.addfile(info, io.BytesIO(b"abc"))
        for name, target in links:
            info = tarfile.TarInfo(name)
            info.type, info.linkname = tarfile.SYMTYPE, target
            stream.addfile(info)


class LinuxPackageTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.work = Path(temp.name)
        self.preview = self.work / "preview.tar.gz"
        self.runtime = self.work / "window.tar.gz"
        self.source = self.work / "window-sources.tar.gz"
        self.pin = {"repo": "ModAVD/ModAVDPrebuilts", "tag": "window-linux-x64-v1.0.0",
                    "files": {name: "a" * 64 for name in (self.runtime.name, self.source.name, package.WINDOW_MANIFEST)}}

    def test_only_the_registered_linux_window(self):
        self.assertEqual(package.window_archives(self.pin), (self.runtime.name, self.source.name))
        for change in ({"repo": "ModAVD/ModAVD"}, {"tag": "window-win-x64-v1.0.0"},
                       {"files": {self.runtime.name: "a" * 64}},
                       {"files": {**self.pin["files"], "other.tar.gz": "b" * 64}}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                package.window_archives({**self.pin, **change})

    def test_pair_uses_only_committed_source_and_keeps_the_library_link(self):
        repo = self.work / "checkout"
        repo.mkdir()
        git = ["git", "-C", repo]
        subprocess.run([*git, "init", "-q"], check=True)
        for name in ("README.md", "README.en.md", "build.sh"):
            (repo / name).write_text("committed")
        subprocess.run([*git, "add", "."], check=True)
        subprocess.run([*git, "-c", "user.name=test", "-c", "user.email=test@users.noreply.github.com",
                        "commit", "--no-gpg-sign", "-qm", "test"], check=True)
        (repo / "build.sh").write_text("dirty")
        window = {name for name in package.REQUIRED if name.startswith(("ui/fishtank/", "LICENSES/"))}
        lib = "ui/fishtank/lib64/libexample.so"
        tar(self.preview, package.REQUIRED - window)
        tar(self.runtime, ["window/" + name for name in window | {lib + ".1"}],
            [("window/" + lib, "libexample.so.1")])
        tar(self.source, ["src/window.cpp"])
        (self.work / package.WINDOW_MANIFEST).write_text('{"platform":"linux-x64"}')
        assets = self.work / "assets"
        def stage(checkout, commit, work, root, sources):
            self.assertEqual(checkout, repo)
            for name in ("digitalis/SHA256SUMS", "digitalis/system/lib64/libberberis_arm64.so",
                         "digitalis/system/bin/berberis_program_runner_binfmt_misc_arm64",
                         *("kernelsu/3.3.2/android16-6.12/" + n for n in guests.KSU_FILES)):
                path = root / guests.GUEST / name
                path.parent.mkdir(exist_ok=True, parents=True)
                path.write_bytes(b"checked")
            (sources / "KernelSU-v3.3.2.tar.gz").write_bytes(b"source")
            return {"digitalis": {"tag": "v1.2.5"}}, {"digitalis": "1.2.5", "kernelsu": "3.3.2"}

        with patch.object(package, "ROOT", repo), patch.object(guests, "stage", stage):
            package.assemble("1.2.3", self.preview, self.work, self.pin, repo, assets)

        base = "ModAVD-1.2.3-linux-x64"
        self.assertEqual(sorted(p.name for p in assets.iterdir()), [base + "-sources.tar.gz", base + ".tar.gz"])
        with tarfile.open(assets / (base + ".tar.gz")) as runtime:
            manifest = json.load(runtime.extractfile(base + "/modavd-manifest.json"))
            self.assertEqual((manifest["version"], manifest["platform"]), ("1.2.3", "linux-x64"))
            self.assertEqual(manifest["inputs"]["window"], self.pin)
            self.assertEqual(manifest["inputs"]["digitalis"]["tag"], "v1.2.5")
            for component, version in (("digitalis", "1.2.5"), ("kernelsu", "3.3.2")):
                entry = manifest["components"][component]
                self.assertEqual(entry["version"], version)
                self.assertEqual(len(entry["files"]), 3)
                for name, item in entry["files"].items():
                    self.assertTrue(name.startswith(guests.GUEST + "/" + component + "/"))
                    self.assertEqual(manifest["files"][name], item)
                    self.assertEqual(runtime.extractfile(base + "/" + name).read(), b"checked")
            self.assertEqual(runtime.getmember(base + "/" + lib).linkname, "libexample.so.1")
            for name in package.PROGRAMS:
                self.assertEqual(runtime.getmember(base + "/" + name).mode, 0o755)
            self.assertFalse(any(name.startswith(base + "/sdk/") for name in runtime.getnames()))
        with tarfile.open(assets / (base + "-sources.tar.gz")) as sources:
            prefix = base + "-sources/"
            self.assertEqual(json.load(sources.extractfile(prefix + "inputs.json")), manifest["inputs"])
            self.assertEqual(sources.extractfile(prefix + "KernelSU-v3.3.2.tar.gz").read(), b"source")
            self.assertEqual(sources.extractfile(prefix + self.source.name).read(), self.source.read_bytes())
            with tarfile.open(fileobj=sources.extractfile(prefix + "FlutterUI.tar.gz")) as flutter:
                self.assertEqual(flutter.extractfile("FlutterUI/build.sh").read(), b"committed")

    def test_no_cross_component_overwrites_or_user_data(self):
        for name in ("window/modavd", "window/ui/flutter/config", "window/ui/fishtank/../../../bad", "/tmp/bad"):
            with self.subTest(name=name), self.assertRaises(ValueError):
                tar(self.runtime, [name])
                package.unpack(self.runtime, self.work / "root", window=True)
        for name in ("sdk/emulator/emulator", "mas-avd.json", "ui/fishtank/fishtank",
                     guests.GUEST, guests.GUEST + "/digitalis/SHA256SUMS", guests.GUEST + "/kernelsu/ksud"):
            with self.subTest(name=name), self.assertRaises(ValueError):
                tar(self.preview, [name])
                package.unpack(self.preview, self.work / "root")

    def test_kernel_assets_match_the_selected_manager_and_source(self):
        files = {name: {"repo": "ModAVD/ModAVDKernelSU",
                        "tag": "v1.0.0" if name == "kernelsu.ko" else "upstream-v3.3.2",
                        "asset": name, "sha256": "1" * 64}
                 for name in guests.KSU_FILES}
        files["manager.apk"] = {}
        pins = guests.guest_inputs({"files": files})
        self.assertEqual(pins["kernelsu"]["files"]["kernelsu.ko"], "1" * 64)
        self.assertEqual(pins["kernelsu-upstream"]["files"]["ksuinit"], "1" * 64)
        self.assertNotIn("manager.apk", pins["kernelsu-upstream"]["files"])
        for key, value in (("repo", "another/repo"), ("tag", "v9.9.9")):
            with self.subTest(key=key), self.assertRaisesRegex(ValueError, "source pin"):
                guests.guest_inputs({"files": {**files, "ksud": {**files["ksud"], key: value}}})

    def test_incomplete_components_rejected(self):
        for names in ([], ["digitalis/SHA256SUMS"],
                      ["digitalis/SHA256SUMS", "digitalis/system/lib64/libberberis_arm64.so",
                       "digitalis/system/bin/berberis_program_runner_binfmt_misc_arm64", "kernelsu/ksud"]):
            files = {guests.GUEST + "/" + path: {} for path in names}
            with self.subTest(names=names), self.assertRaisesRegex(ValueError, "Incomplete"):
                guests.components({"digitalis": "1.2.5", "kernelsu": "3.3.2"}, files)

    def test_links_cannot_escape_or_dangle(self):
        for target in ("../outside", "/outside", "absent.so.1"):
            with self.subTest(target=target), self.assertRaises(ValueError):
                tar(self.runtime, [], [("window/ui/fishtank/lib64/link.so", target)])
                package.unpack(self.runtime, self.work / "root", window=True)

    def test_missing_execute_permission(self):
        for name in package.REQUIRED:
            path = self.work / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b"x")
            path.chmod(0o644 if name == "modavd" else 0o755)
        with self.assertRaisesRegex(ValueError, "modavd$"):
            package.inventory(self.work)
