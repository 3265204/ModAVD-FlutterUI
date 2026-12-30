"""Check the Linux desktop launcher without touching the user's menu."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


@unittest.skipUnless(sys.platform == "linux", "Linux launcher")
class DesktopLauncherTest(unittest.TestCase):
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
            icon = Path("ui/flutter/data/flutter_assets/assets/modavd-icon-256.png")
            (first / icon).parent.mkdir(parents=True)
            (first / icon).touch()
            (first / "modavd-flutterui").touch(mode=0o755)
            shutil.copy(Path(__file__).with_name("install-desktop.sh"), first)
            run(first)
            if shutil.which("desktop-file-validate"):
                subprocess.run(["desktop-file-validate", entry], check=True)
            self.assertIn(f"Icon={first / icon}\n", entry.read_text())
            self.assertIn('ModAVD 100%%/modavd-flutterui"', entry.read_text())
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
