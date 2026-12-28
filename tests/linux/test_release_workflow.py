"""Test dispatch inputs without creating a release, tag or network connection."""

import os
from pathlib import Path
import subprocess
import tempfile
import textwrap
import unittest


WORKFLOW = (Path(__file__).resolve().parents[2] / ".github/workflows/release-flutterui.yml").read_text()
SHA = "a" * 40


class ReleaseWorkflowTest(unittest.TestCase):
    def select(self, version="", tag="", title="", *, valid=True):
        # Exercise the Bash that runs on the Linux builder, with a local output file.
        step = WORKFLOW.split("        id: mode\n", 1)[1].split("      - ", 1)[0]
        script = textwrap.dedent(step.split("        run: |\n", 1)[1])
        with tempfile.TemporaryDirectory() as work:
            output = Path(work) / "output"
            output.touch()
            env = dict(os.environ, VERSION=version, TAG=tag, TITLE=title,
                       GITHUB_SHA=SHA, GITHUB_OUTPUT=str(output))
            result = subprocess.run(["bash", "-eu", "-c", script], cwd=work, env=env,
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode == 0, valid, result.stderr + result.stdout)
            return output.read_text().strip()

    def test_package_does_not_need_or_use_a_preview_tag(self):
        self.assertEqual(self.select("0.61.2"), f"archive_id={SHA}")
        self.assertEqual(self.select("0.61.2", "v0.61.1-flutterui.1", "Preview"), f"archive_id={SHA}")

    def test_preview_and_invalid_inputs(self):
        self.assertEqual(self.select("", "v0.61.1-flutterui.1", "Preview"), "archive_id=0.61.1-flutterui.1")
        for args in [(), ("", "v1.2.3", ""), ("", "package-linux-x64-v1.2.3", "Preview"),
                     ("", "v1.2.3\nother=value", "Preview"), ("1.02.3",), ("v1.2.3",), ("1.2",)]:
            with self.subTest(args=args):
                self.assertEqual(self.select(*args, valid=False), "")

    def test_publishers_are_exclusive_and_the_package_needs_no_preview(self):
        builds, releases = WORKFLOW.split("\n  publish:\n")
        preview, package = releases.split("\n  publish-linux:\n")
        self.assertNotIn("contents: write", builds)
        self.assertIn("windows:\n    if: inputs.package_version == ''", builds)
        self.assertIn("linux-package:\n    if: inputs.package_version != ''\n    needs: linux\n", builds)
        self.assertIn("if: inputs.package_version == ''\n    needs: [windows, linux]", preview)
        self.assertIn("if: inputs.package_version != '' && github.repository == 'ModAVD/ModAVD-FlutterUI' "
                      "&& github.ref == 'refs/heads/main'", package)
        self.assertIn("    needs: linux-package\n", package)
        self.assertIn('tag="package-linux-x64-v$VERSION"', package)
        self.assertIn('(.assets | length) == 2', package)
