"""tools/wait_gone.sh: a pattern wait ignores its own shell chain, unlike `while pgrep -f`."""
import subprocess
import time
import unittest
from pathlib import Path

TOOL = Path(__file__).resolve().parent.parent / "tools" / "wait_gone.sh"
MARK = "zz_wait_gone_marker_%d" % time.time_ns()


def wait(args, wrapper=True):
    line = " ".join([str(TOOL), "--poll=0.2", *args])
    # Like an agent's Bash call: the pattern is text in a `bash -c` command line around the wait.
    return subprocess.run(["bash", "-c", line + "; exit $?"] if wrapper else [str(TOOL), *args],
                          capture_output=True, text=True, timeout=30)


class WaitGone(unittest.TestCase):
    def test_own_wrapper_does_not_match(self):
        self.assertEqual(wait(["--timeout=3", "-f", f'"{MARK}"']).returncode, 0)

    def test_waits_for_a_real_match(self):
        job = subprocess.Popen(["bash", "-c", f"exec -a {MARK} sleep 1.5"])
        start = time.monotonic()
        done = wait(["--timeout=10", "-f", f'"{MARK}"'])
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertGreater(time.monotonic() - start, 1.0)
        job.wait()

    def test_pid_times_out(self):
        job = subprocess.Popen(["sleep", "20"])
        try:
            done = wait(["--timeout=1", str(job.pid)])
            self.assertEqual(done.returncode, 124)
        finally:
            job.kill()
            job.wait()

    def test_rejects_a_bare_pattern(self):
        self.assertEqual(wait(["quick_gate"], wrapper=False).returncode, 2)


if __name__ == "__main__":
    unittest.main()
