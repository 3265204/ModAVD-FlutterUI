"""No SDK, signed inputs, user directories or real devices are needed for these tests."""

import os
from pathlib import Path
import plistlib
import subprocess
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

import build
import bundle
import dmg
import local_peer


class ImageTests(unittest.TestCase):
    disk = Path("build.dmg")
    mount = Path("/Volumes/ModAVD Flutter")
    slice = {"dev-entry": "/dev/disk22s2", "mount-point": str(mount)}
    whole = {"dev-entry": "/dev/disk22"}

    def setUp(self):
        self.images = []
        self.ejected = []

        def command(tool, action, target):
            if action == "verify":
                self.assertEqual((tool, target), (dmg.HDIUTIL, self.disk))
            elif action == "info":
                self.assertEqual((tool, target), (dmg.HDIUTIL, "-plist"))
                return plistlib.dumps({"images": self.images})
            elif action in ("eject", "detach"):
                self.ejected.append((tool, target))
                if self.busy and action == "eject":
                    raise RuntimeError()
                self.images.clear()
            else:
                self.fail("unexpected operation")

        self.busy = False
        self.enterContext(patch.object(dmg, "run", command))
        self.is_mount = self.enterContext(patch("os.path.ismount", return_value=True))
        self.stat = self.enterContext(patch("os.statvfs", return_value=SimpleNamespace(f_flag=os.ST_RDONLY)))
        self.attach = self.enterContext(patch("subprocess.run"))

    def reply(self, nodes, *, raw=None, returncode=0):
        def attach(args, capture_output):
            self.assertIn("--readOnly", args)
            self.assertTrue(capture_output)
            self.images.append({"image-path": str(self.disk), "system-entities": nodes})
            data = plistlib.dumps({"system-entities": nodes}) if raw is None else raw
            return subprocess.CompletedProcess(args, returncode, stdout=data)
        self.attach.side_effect = attach

    def test_finds_whole_disk_even_when_last_and_ejects_on_error(self):
        self.reply([self.slice, {}, self.whole])
        with self.assertRaisesRegex(ValueError, "seal"):
            with dmg.mounted(self.disk) as volume:
                self.assertEqual(volume, self.mount)
                raise ValueError("seal")
        self.assertEqual(self.ejected, [(dmg.DISKUTIL, "/dev/disk22")])

    def test_mount_without_device(self):
        self.reply([{"mount-point": str(self.mount)}])
        with dmg.mounted(self.disk) as volume:
            self.assertEqual(volume, self.mount)
        self.assertEqual(self.ejected, [(dmg.DISKUTIL, str(self.mount))])

    def test_invalid_mount_uses_actual_slice_and_never_guesses_disk(self):
        self.reply([{"dev-entry": "disk33s5s1"}])
        with self.assertRaisesRegex(ValueError, "mount"):
            with dmg.mounted(self.disk):
                self.fail()
        self.assertEqual(self.ejected, [(dmg.DISKUTIL, "disk33s5s1")])

    def test_malformed_attach_plist_recovers_by_exact_image_path(self):
        self.images.append({"image-path": str(Path("other") / self.disk), "system-entities": [self.whole]})
        self.reply([self.slice], raw=b"not a plist")
        with self.assertRaises(plistlib.InvalidFileException):
            with dmg.mounted(self.disk):
                self.fail()
        self.assertEqual(self.ejected, [(dmg.DISKUTIL, str(self.mount))])

    def test_detaches_after_failed_attach_that_mounted_anyway(self):
        self.reply([self.whole], returncode=1)
        with self.assertRaisesRegex(ValueError, "attachment failed"):
            with dmg.mounted(self.disk):
                self.fail()
        self.assertEqual(self.ejected, [(dmg.DISKUTIL, "/dev/disk22")])

    def test_never_unmount_an_existing_volume(self):
        self.images.append({"image-path": str(self.disk), "system-entities": [self.whole]})
        with self.assertRaisesRegex(ValueError, "already mounted"):
            with dmg.mounted(self.disk):
                self.fail()
        self.attach.assert_not_called()
        self.assertFalse(self.ejected)

    def test_writable_volume_rejected_and_busy_eject_uses_nonforced_detach(self):
        self.reply([self.slice, self.whole])
        self.busy = True
        self.stat.return_value = SimpleNamespace(f_flag=0)
        with self.assertRaisesRegex(ValueError, "read-only"):
            with dmg.mounted(self.disk):
                self.fail()
        self.assertEqual(self.ejected[-1], (dmg.HDIUTIL, "/dev/disk22"))

    def test_unsafe_device_names_ignored(self):
        self.assertEqual(dmg.candidates([
            "disk1", {}, {"dev-entry": "not-disk0"}, {"dev-entry": "-force"},
            {"mount-point": "/Volumes/.."}, {"mount-point": "/tmp/test"},
        ]), [])


class BundleTests(unittest.TestCase):
    def setUp(self):
        self.root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.bundle = self.root / bundle.APP
        self.bundle.mkdir()
        self.framework = self.bundle / "Contents/Frameworks/App.framework"
        self.framework.mkdir(parents=True)

    def test_version_and_notices(self):
        for value in ("0.55.0", "0.55.0-beta.5", "0.55.0-preview", "0.55.0-rc.1", "0.55.0-flutterui.1"):
            self.assertEqual(build.bundle_version(value), "0.55.0")
        for value in ("v1.0.0", "1.2.3-", "1.2.3-beta.", "1.2.3-rc..1", "1.2.3-.1",
                      "1.2.3-rc/1", "1.2.3-rc.1\n", "1.2.3-rc.1+build", "../1.2.3"):
            with self.assertRaises(ValueError):
                build.bundle_version(value)
        for name in ("LICENSE.md", "LICENSE.txt", "COPYING"):
            path = self.root / name
            path.write_text("notice")
            self.assertEqual(build.license_file(self.root), path)
            path.unlink()
        with self.assertRaises(ValueError):
            build.license_file(self.root)

    def test_peer_reuse_and_scoped_retirement(self):
        pins = b"a" * 40 + b"\n" + b"b" * 40 + b"\n"
        other = pins.replace(b"a", b"c")
        self.root.chmod(0o700)
        local_peer.update(self.root, other)
        local_peer.update(self.root, pins)
        (self.root / ("mv.peer." + "d" * 16)).mkdir()
        (self.root / ("mv.peer." + "e" * 16)).symlink_to(self.bundle)
        local_peer.update(self.root, pins)
        def contents():
            return sorted(p.read_bytes() for p in self.root.glob("mv.peer.*") if p.is_file())
        self.assertEqual(contents(), [pins, other])
        local_peer.update(self.root, pins, retire=True)
        self.assertEqual(contents(), [other])

    def test_only_relative_framework_links_are_allowed(self):
        binary = self.framework / "Versions/A/App"
        binary.parent.mkdir(parents=True)
        binary.write_bytes(b"code")
        link = self.framework / "App"
        link.symlink_to("Versions/A/App")
        files = bundle.fingerprint(self.bundle, ())
        self.assertEqual(files[link.relative_to(self.bundle)], ("link", "Versions/A/App"))
        for target in (binary, "../../../ModAVD.app", "../App.framework/Versions/A/App"):
            link.unlink()
            link.symlink_to(target)
            with self.assertRaises(ValueError):
                bundle.fingerprint(self.bundle, ())

    def test_aot_requires_package_uri_and_refuses_build_paths(self):
        binary = self.framework / "App"
        package = b"package:modavd_generated/dart_plugin_registrant.dart"
        binary.write_bytes(package)
        build.verify_aot(binary, self.root)
        binary.write_bytes(package + self.root.as_uri().encode())
        with self.assertRaisesRegex(ValueError, "source path"):
            build.verify_aot(binary, self.root)
        binary.write_bytes(b"file:///project/.dart_tool/flutter_build/dart_plugin_registrant.dart")
        with self.assertRaisesRegex(ValueError, "plugin URI"):
            build.verify_aot(binary, self.root)
        with self.assertRaisesRegex(ValueError, "leak"):
            bundle.fingerprint(self.bundle, ())

    def test_reject_link_outside_framework_and_local_state(self):
        state = self.bundle / "mv.peer.private"
        state.touch()
        with self.assertRaises(ValueError):
            bundle.fingerprint(self.bundle, ())
        state.unlink()
        (self.bundle / "Tools").symlink_to("Contents")
        with self.assertRaises(ValueError):
            bundle.fingerprint(self.bundle, ())

    def test_detects_pin_crossing_a_chunk_boundary(self):
        forbidden = b"f" * 40
        (self.bundle / "asset").write_bytes(b"x" * ((1 << 20) - 39) + forbidden)
        with self.assertRaisesRegex(ValueError, "leak"):
            bundle.fingerprint(self.bundle, (forbidden,))

    def test_mounted_app_is_inventoried_once_and_only_expected_files_are_accepted(self):
        (self.root / "Applications").symlink_to("/Applications")
        for name in (".DS_Store", ".VolumeIcon.icns", ".background.tiff"):
            (self.root / name).write_bytes(b"x")
        with patch.object(dmg, "verify", return_value={"main": b"same"}) as verify:
            dmg.check_volume(self.root, {"main": b"same"})
            verify.assert_called_once_with(self.bundle)
            with self.assertRaisesRegex(ValueError, "differs"):
                dmg.check_volume(self.root, {})
            (self.root / "mas-avd.json").touch()
            with self.assertRaises(ValueError):
                dmg.check_volume(self.root, {"main": b"same"})


if __name__ == "__main__":
    unittest.main()
