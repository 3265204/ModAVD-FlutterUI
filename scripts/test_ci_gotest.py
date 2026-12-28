"""Exercise the Windows CI test runner with a throwaway Go module (requires pwsh and Go)."""

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path


RUNNER = Path(__file__).resolve().with_name("ci-gotest.ps1")
# These Windows fixtures share the console and ADB ports of the 21000 plan.
PORT_TESTS = [
    "TestQemuMatchedByPortPlan", "TestInstanceSettingsLaunchPlan",
    "TestLaunchPlanPorts", "TestLaunchPlanFPS", "TestLaunchPlanSound",
    "TestRegionalLaunchPlanEnv", "TestRegionalLaunchPlanNext",
    "TestLaunchPlanNextSavedFPS", "TestStartNextAdoptsHeadless",
    "TestStartNextWindowProgramLateExitKeepsBoot", "TestStartNextHeadlessIgnoresOldWindowRecord",
]
EMU_TESTS = """package emu

import (
    "os"
    "testing"
    "time"
)

func TestOne(t *testing.T) {}
func TestTwo(t *testing.T) {}
func TestThree(t *testing.T) {}
func TestFour(t *testing.T) {}

func TestProbe(t *testing.T) {
    t.Run("child", func(t *testing.T) {
        mode := os.Getenv("PROBE")
        if mode == "pass" || mode == "skip" { return }
        marker := os.Getenv("PROBE_MARKER")
        if _, err := os.Stat(marker); err == nil && mode != "fail" { return }
        if err := os.WriteFile(marker, nil, 0600); err != nil { t.Fatal(err) }
        switch mode {
        case "panic": panic("must not be retried")
        case "timeout": time.Sleep(10 * time.Second)
        default: t.Error("first run failed")
        }
    })
}
"""


class TestGoRunner(unittest.TestCase):
    def run_case(self, mode, rule, code, retry):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            emu = root / "internal" / "emu"
            emu.mkdir(parents=True)
            (root / "go.mod").write_text("module modavd\n\ngo 1.26.0\n")
            port_cases = "".join(
                f'func {name}(t *testing.T) {{ if os.Getenv("PROBE") == "skip" {{ t.Skip("busy") }} }}\n'
                for name in PORT_TESTS)
            (emu / "emu_test.go").write_text(EMU_TESTS + port_cases)
            (root / "other_test.go").write_text(
                'package other\nimport "testing"\nfunc TestOther(t *testing.T) {}\n')
            if mode == "build":
                (root / "bad.go").write_text("package other\nvar _ = missing\n")
            allow = root / "allow.txt"
            allow.write_text(rule + "\n")
            result = subprocess.run(
                ["pwsh", "-NoProfile", "-NonInteractive", "-File", RUNNER,
                 "-ParallelEmu", "-JsonDir", root, "-SummaryPath", root / "summary.md",
                 "-AllowlistPath", allow, "-Timeout", "1s" if mode == "timeout" else "30s"],
                cwd=root, timeout=120, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                env=dict(os.environ, GOWORK="off", PROBE=mode, PROBE_MARKER=str(root / "marker")))
            self.assertEqual(result.returncode, code, result.stdout)
            self.assertEqual(len(list(root.glob("gotest-rerun-*.json"))), int(retry), result.stdout)
            if mode == "pass":
                tests = []
                for group in ("emu-1", "emu-2", "other"):
                    with (root / f"gotest-{group}.json").open(encoding="utf-8") as f:
                        events = [json.loads(line) for line in f]
                    passed = [e["Test"] for e in events if e["Action"] == "pass" and "Test" in e]
                    tests.extend(passed)
                    if group == "emu-1":
                        self.assertCountEqual([name for name in passed if name in PORT_TESTS], PORT_TESTS)
                self.assertCountEqual(tests, ["TestOne", "TestTwo", "TestThree", "TestFour",
                                              "TestProbe", "TestProbe/child", "TestOther"] + PORT_TESTS)

    def test_partition_and_retry_policy(self):
        for case in [
            ("pass", "", 0, False),
            ("skip", "", 1, False),
            ("flaky", "TestProbe", 0, True),
            ("unlisted", "", 1, True),
            ("never", "!TestProbe", 1, False),
            ("fail", "TestProbe", 1, True),
            ("panic", "TestProbe", 1, False),
            ("timeout", "TestProbe", 1, False),
            ("build", "", 1, False),
        ]:
            with self.subTest(mode=case[0]):
                self.run_case(*case)


if __name__ == "__main__":
    unittest.main()
