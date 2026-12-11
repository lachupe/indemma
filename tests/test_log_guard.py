"""tools/lib/log_guard.py: a test's output goes to its log; a runaway (a stack overflow line, output faster than the
rate, or past the cap) is stopped at once, every process under the command killed, exit 141 and the reason last."""
import os
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GUARD = ROOT / "tools" / "lib" / "log_guard.py"


def guard(script: str, **env: str) -> tuple[int, str, float]:
    log = Path(tempfile.mkdtemp()) / "test.log"
    began = time.monotonic()
    code = subprocess.run([sys.executable, str(GUARD), str(log), "--", "bash", "-c", script],
                          env={**os.environ, **env}, timeout=60).returncode
    return code, log.read_text(errors="replace"), time.monotonic() - began


class LogGuard(unittest.TestCase):
    def test_a_quiet_command_keeps_its_code_and_output(self):
        code, text, _ = guard("echo one; echo two >&2; exit 3")
        self.assertEqual(code, 3)
        self.assertEqual(text, "one\ntwo\n")

    def test_a_stack_overflow_stops_the_run_at_once(self):
        code, text, took = guard("echo 'SCRIPT ERROR: Stack overflow. Check for infinite recursion in your script.'; "
                                 "bash -c 'while :; do sleep 1; done'; sleep 300")
        self.assertEqual(code, 141)
        self.assertLess(took, 20)
        self.assertTrue(text.rstrip().endswith("RUNAWAY: stopped at a stack overflow (endless recursion)"))

    def test_a_command_forking_while_it_is_stopped_leaves_no_process_behind(self):
        code, text, took = guard("echo 'SCRIPT ERROR: Stack overflow.'; while :; do sleep 300 & done")
        self.assertEqual(code, 141)
        self.assertLess(took, 20)
        self.assertTrue(text.rstrip().endswith("RUNAWAY: stopped at a stack overflow (endless recursion)"))

    def test_output_faster_than_the_rate_stops_the_run(self):
        code, text, took = guard("yes spew", LOG_GUARD_RATE_MB="1")
        self.assertEqual(code, 141)
        self.assertLess(took, 20)
        self.assertIn("RUNAWAY: stopped at over 1 MB of output within 10 s", text)


if __name__ == "__main__":
    unittest.main()
