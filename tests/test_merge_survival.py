"""tools/merge_survival.py: a line a branch added that the integration merge dropped is reported (2026-11-22, HS.685-687)."""
from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "tools"))

import merge_survival  # noqa: E402


def run(cwd: str, *args: str) -> None:
    subprocess.run(["git", *args], cwd=cwd, check=True, capture_output=True)


class MergeSurvival(unittest.TestCase):
    def setUp(self) -> None:
        self.dir = tempfile.TemporaryDirectory()
        d = self.dir.name
        run(d, "init", "-q", "-b", "main")
        run(d, "config", "user.email", "t@t")
        run(d, "config", "user.name", "t")
        with open(os.path.join(d, "hand.json"), "w") as f:
            f.write('{"id": "HS.1", "depth": 4}\n')
        run(d, "add", ".")
        run(d, "commit", "-qm", "base")
        run(d, "checkout", "-qb", "bumps")
        with open(os.path.join(d, "hand.json"), "w") as f:
            f.write('{"id": "HS.1", "depth": 7}\n{"id": "HS.2", "depth": 3}\n')
        run(d, "commit", "-qam", "bumps")
        self.cwd = os.getcwd()
        os.chdir(d)

    def tearDown(self) -> None:
        os.chdir(self.cwd)
        self.dir.cleanup()

    def test_a_changed_line_dropped_by_the_merge_is_lost(self) -> None:
        run(".", "checkout", "-qb", "integrate", "main")
        with open("hand.json", "w") as f:  # a hand resolution that kept only the new id
            f.write('{"id": "HS.1", "depth": 4}\n{"id": "HS.2", "depth": 3}\n')
        run(".", "commit", "-qam", "integrate")
        lost = merge_survival.lost_lines("bumps", "integrate", "main")
        self.assertEqual(lost, {"hand.json": ['{"id": "HS.1", "depth": 7}']})

    def test_a_clean_merge_keeps_everything(self) -> None:
        run(".", "checkout", "-qb", "integrate", "main")
        run(".", "merge", "-q", "--no-edit", "bumps")
        self.assertEqual(merge_survival.lost_lines("bumps", "integrate", "main"), {})


if __name__ == "__main__":
    unittest.main()
