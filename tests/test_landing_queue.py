"""The landing queue batches by default (tools/landing_queue.py; 2026-11-15: five small packages each paid a bake).

    python3 -m unittest tests.test_landing_queue
"""
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


class LandingQueue(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.queue = Path(self.tmp.name) / "landing-queue.txt"

    def run_tool(self, *args, running=True):
        """A package runs unless `running` is False; a start writes its arguments to started.txt instead of landing."""
        self.started = Path(self.tmp.name) / "started.txt"
        recorder = Path(self.tmp.name) / "record.sh"
        recorder.write_text(f'#!/bin/sh\necho "$@" >> {self.started}\n')
        recorder.chmod(0o755)
        env = {**os.environ, "LANDING_QUEUE_STATUS": "true" if running else "false", "LANDING_QUEUE_START": str(recorder)}
        done = subprocess.run([sys.executable, str(ROOT / "tools/landing_queue.py"), f"--queue={self.queue}", *args],
                              capture_output=True, text=True, env=env)
        self.assertEqual(done.returncode, 0, done.stderr)
        return done.stdout.splitlines()

    def test_add_batches_into_the_waiting_line(self):
        self.run_tool("add", "m1", "fix/a", "fix/b")
        self.run_tool("add", "m2", "--changelog-file=/x/c.md", "fix/b", "feat/c")
        self.assertEqual(self.queue.read_text(), "m1 --changelog-file=/x/c.md fix/a fix/b feat/c\n")

    def test_a_resume_line_keeps_its_branches_when_the_queue_is_written_back(self):
        # 2026-12-03: "--resume doors fix/way-object2-794" became "--resume doors" after an add, and the resume never merged
        # the branch's fix
        self.queue.write_text("--resume doors fix/way-object2-794\n")
        self.run_tool("add", "w9", "fix/a")
        self.assertEqual(self.queue.read_text().splitlines(), ["--resume doors fix/way-object2-794", "w9 fix/a"])

    def test_alone_lines_stay_apart(self):
        self.run_tool("add", "m1", "fix/a")
        self.run_tool("add", "risky", "--alone", "feat/big")
        self.run_tool("add", "m3", "fix/d")
        self.assertEqual(self.queue.read_text().splitlines(), ["m1 fix/a fix/d", "risky --alone feat/big"])

    def test_absorb_takes_every_waiting_line_but_the_alone_ones(self):
        self.queue.write_text("m1115j --spec-order=/o.txt --specs-applied=/s.txt fix/doors fix/walls\nrisky --alone feat/big\nm1115k feat/causeway fix/doors\n")
        said = self.run_tool("absorb", "--have=fix/walls")
        self.assertEqual(said, ["from m1115j", "order /o.txt", "stated /s.txt", "branch fix/doors", "from m1115k", "branch feat/causeway"])
        self.assertEqual(self.queue.read_text(), "risky --alone feat/big\n")

    def wait_started(self):
        for _ in range(50):
            if self.started.exists() and self.started.read_text():
                return self.started.read_text().splitlines()
            import time; time.sleep(0.1)
        return []

    # FIX.789: a line added while no package runs starts at once; while one runs it waits for that one's end.
    def test_add_with_no_package_running_starts_the_line(self):
        said = self.run_tool("add", "ledge", "fix/ledge", running=False)
        self.assertTrue(any("started ledge" in line for line in said), said)
        self.assertEqual(self.wait_started(), ["ledge fix/ledge"])
        self.assertEqual(self.queue.read_text(), "", "the started line has left the queue")

    def test_add_while_a_package_runs_only_queues(self):
        self.run_tool("add", "ledge", "fix/ledge", running=True)
        self.assertEqual(self.queue.read_text(), "ledge fix/ledge\n")
        self.assertFalse(self.started.exists(), "nothing started behind a running package")

    def test_no_start_only_queues_and_start_starts_later(self):
        self.run_tool("add", "--no-start", "ledge", "fix/ledge", running=False)
        self.assertEqual(self.queue.read_text(), "ledge fix/ledge\n")
        self.run_tool("start", running=False)
        self.assertEqual(self.wait_started(), ["ledge fix/ledge"])
        self.assertEqual(self.queue.read_text(), "")

    # FIX.791 9c: a package that dropped its red branches resumes first, alone: never absorbed, never batched into.
    def test_resume_goes_first_and_alone(self):
        self.run_tool("add", "m1", "fix/a")
        self.run_tool("resume", "hand774b", "--no-start")
        self.run_tool("add", "m2", "fix/b")
        self.assertEqual(self.queue.read_text().splitlines(), ["--resume hand774b", "m1 fix/a fix/b"])
        self.assertEqual(self.run_tool("absorb"), ["from m1", "branch fix/a", "branch fix/b"])
        self.assertEqual(self.queue.read_text(), "--resume hand774b\n")
        self.run_tool("start", running=False)
        self.assertEqual(self.wait_started(), ["--resume hand774b"])

    def test_absorb_of_an_empty_queue_is_nothing(self):
        self.assertEqual(self.run_tool("absorb"), [])


if __name__ == "__main__":
    unittest.main()
