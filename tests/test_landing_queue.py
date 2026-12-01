"""The landing queue batches by default (tools/landing_queue.py; 2026-11-15: five small packages each paid a bake).

    python3 -m unittest tests.test_landing_queue
"""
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

    def run_tool(self, *args):
        done = subprocess.run([sys.executable, str(ROOT / "tools/landing_queue.py"), f"--queue={self.queue}", *args],
                              capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stderr)
        return done.stdout.splitlines()

    def test_add_batches_into_the_waiting_line(self):
        self.run_tool("add", "m1", "fix/a", "fix/b")
        self.run_tool("add", "m2", "--changelog-file=/x/c.md", "fix/b", "feat/c")
        self.assertEqual(self.queue.read_text(), "m1 --changelog-file=/x/c.md fix/a fix/b feat/c\n")

    def test_alone_lines_stay_apart(self):
        self.run_tool("add", "m1", "fix/a")
        self.run_tool("add", "risky", "--alone", "feat/big")
        self.run_tool("add", "m3", "fix/d")
        self.assertEqual(self.queue.read_text().splitlines(), ["m1 fix/a fix/d", "risky --alone feat/big"])

    def test_absorb_takes_every_waiting_line_but_the_alone_ones(self):
        self.queue.write_text("m1115j --spec-order=/o.txt fix/doors fix/walls\nrisky --alone feat/big\nm1115k feat/causeway fix/doors\n")
        said = self.run_tool("absorb", "--have=fix/walls")
        self.assertEqual(said, ["from m1115j", "order /o.txt", "branch fix/doors", "from m1115k", "branch feat/causeway"])
        self.assertEqual(self.queue.read_text(), "risky --alone feat/big\n")

    def test_absorb_of_an_empty_queue_is_nothing(self):
        self.assertEqual(self.run_tool("absorb"), [])


if __name__ == "__main__":
    unittest.main()
