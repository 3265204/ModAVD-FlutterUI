"""Check the Linux bundle and desktop launcher in isolated directories."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


@unittest.skipUnless(sys.platform == "linux", "Linux launcher")
class DesktopLauncherTest(unittest.TestCase):
    def test_build_requires_empty_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            src = Path(__file__).resolve().parents[1]
            (project / "scripts").mkdir()
            for name in ("build.sh", "scripts/install-desktop.sh", "LICENSE", "NOTICE"):
                shutil.copy(src / name, project / name)
            bundle = project / "ui/flutter/build/linux/x64/release/bundle"
            bundle.mkdir(parents=True)
            (bundle / "modavd_fluent").write_text("new client")
            flutter = project / "flutter"
            flutter.write_text('#!/bin/sh\ntouch "$OUT_DIR/../flutter-called"\n')
            flutter.chmod(0o755)
            out = project / "output dir"
            out.mkdir()
            env = dict(os.environ, OUT_DIR=str(out), PATH=f"{project}:{os.environ['PATH']}")

            def build():
                return subprocess.run([project / "build.sh"], env=env,
                                      capture_output=True, text=True)

            for name in ("modavd-gui", ".hidden"):
                old = out / name
                old.write_text("keep")
                result = build()
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("empty OUT_DIR", result.stderr)
                self.assertEqual(old.read_text(), "keep")
                self.assertEqual(list(out.iterdir()), [old])
                self.assertFalse((project / "flutter-called").exists())
                old.unlink()

            result = build()
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual((out / "modavd_fluent").read_text(), "new client")
            self.assertTrue((out / "install-desktop.sh").is_file())

    def test_install_move_and_remove(self):
        with tempfile.TemporaryDirectory() as tmp:
            data = Path(tmp) / "share"
            env = dict(os.environ, XDG_DATA_HOME=str(data))
            entry = data / "applications/com.modavd.modavd_fluent.desktop"

            def run(bundle, *args, check=True):
                return subprocess.run([bundle / "install-desktop.sh", *args],
                                      env=env, check=check, capture_output=True)

            first = Path(tmp) / "ModAVD 100%"
            second = Path(tmp) / "another copy"
            icon = Path("data/flutter_assets/assets/modavd-icon-256.png")
            (first / icon).parent.mkdir(parents=True)
            (first / icon).touch()
            (first / "modavd_fluent").touch(mode=0o755)
            shutil.copy(Path(__file__).with_name("install-desktop.sh"), first)
            run(first)
            if shutil.which("desktop-file-validate"):
                subprocess.run(["desktop-file-validate", entry], check=True)
            self.assertIn(f"Icon={first / icon}\n", entry.read_text())
            self.assertIn('ModAVD 100%%/modavd_fluent"', entry.read_text())
            self.assertIn(f"StartupWMClass={entry.stem}\n", entry.read_text())

            shutil.copytree(first, second)
            run(second)
            run(first, "--uninstall")
            self.assertIn(f"Icon={second / icon}\n", entry.read_text())
            run(second, "--uninstall")
            self.assertFalse(entry.exists())
            self.assertTrue((second / icon).is_file())

            entry.write_text("unrelated")
            for args in [(), ("--uninstall",)]:
                self.assertNotEqual(run(first, *args, check=False).returncode, 0)
                self.assertEqual(entry.read_text(), "unrelated")


if __name__ == "__main__":
    unittest.main()
