"""Offline tests for the private Linux component smoke session."""

import os
from pathlib import Path
import signal
import sys
import tempfile
import unittest
from unittest.mock import Mock, call, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import linux_component_smoke as smoke


@unittest.skipUnless(sys.platform == "linux", "the smoke test runs on Linux")
class SessionTests(unittest.TestCase):
    def test_manager_exit_still_cleans_up_its_private_group(self):
        # The manager failed before a window appeared. A WebKit process may still be alive.
        proc = Mock(pid=101, returncode=7)
        proc.poll.return_value = 7
        with tempfile.TemporaryDirectory() as d, \
                patch.object(smoke.subprocess, "Popen", return_value=proc) as start, \
                patch.object(smoke.os, "killpg", side_effect=ProcessLookupError) as send, \
                patch.dict(os.environ, MESA_SHADER_CACHE_DISABLE="false"):
            work = Path(d) / "smoke"
            with self.assertRaisesRegex(RuntimeError, "manager exited: 7"):
                smoke.smoke(Path(d) / "dummy", work)
            config = start.call_args.kwargs
            self.assertTrue(config.get("start_new_session"))
            self.assertEqual(config["env"]["HOME"], str(work / "home"))
            self.assertEqual(config["env"]["MESA_SHADER_CACHE_DISABLE"], "true")
            self.assertEqual(os.environ["MESA_SHADER_CACHE_DISABLE"], "false")
            send.assert_called_once_with(proc.pid, signal.SIGTERM)
            proc.wait.assert_called_once()

    def test_waits_for_helpers_even_after_parent_exits(self):
        proc = Mock(pid=102)
        proc.poll.return_value = 0
        with patch.object(smoke.os, "killpg", side_effect=[None, None, ProcessLookupError]) as send, \
                patch.object(smoke.time, "sleep") as sleep:
            smoke.stop_session(proc)
        self.assertEqual(send.call_args_list,
                         [call(proc.pid, signal.SIGTERM), call(proc.pid, 0), call(proc.pid, 0)])
        sleep.assert_called_once()
        proc.wait.assert_called_once()

    def test_stuck_group_is_stopped_after_grace_period(self):
        proc = Mock(pid=103)
        with patch.object(smoke.os, "killpg") as send, \
                patch.object(smoke.time, "monotonic", side_effect=[0, 13]):
            smoke.stop_session(proc)
        self.assertEqual(send.call_args_list,
                         [call(proc.pid, signal.SIGTERM), call(proc.pid, signal.SIGKILL)])
        proc.wait.assert_called_once()


if __name__ == "__main__":
    unittest.main()
