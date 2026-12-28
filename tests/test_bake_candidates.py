"""The candidates of the next bake (tools/bake_candidates.py, BAKE.189), in a repository of their own.

    python3 -m unittest tests.test_bake_candidates
"""
# guards: tools/bake_candidates.py tools/gate_results.py
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PASSED = {"status": 0, "kind": "landing", "full_gate": True, "reds": [], "bake_reds": [], "main_known": True, "recorded": 1}
COPIED = ("tools/bake_candidates.py", "tools/gate_results.py", "bake/__init__.py", "bake/shared/__init__.py", "bake/shared/paths.py", "bake/shared/code_ran.py")


class Candidates(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(self.enterContext(tempfile.TemporaryDirectory(prefix="bake-candidates-test-")))
        self.repo = self.tmp / "main"
        for name in COPIED:
            (self.repo / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / name, self.repo / name)
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "MUME"))}
        self.git("init", "-q", "--bare", "-b", "main", str(self.tmp / "origin.git"))
        self.git("init", "-q", "-b", "main")
        self.git("remote", "add", "origin", str(self.tmp / "origin.git"))
        self.push("fix/a")

    def git(self, *args):
        return subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t", *args], cwd=self.repo, env=self.env, capture_output=True, text=True, check=True).stdout.strip()

    def push(self, branch):
        self.git("commit", "-q", "--allow-empty", "-m", "a change")
        self.git("push", "-q", "origin", f"HEAD:refs/heads/{branch}")
        return self.git("rev-parse", "HEAD")

    def tool(self, *args, code=0):
        done = subprocess.run([sys.executable, "tools/bake_candidates.py", *args], cwd=self.repo, env=self.env, capture_output=True, text=True)
        self.assertEqual(done.returncode, code, done.stderr)
        return done.stdout

    def record(self, **fields):
        folder = self.repo / ".git/gate-results"
        folder.mkdir(exist_ok=True)
        (folder / f"{self.git('rev-parse', 'HEAD')}.json").write_text(json.dumps({**PASSED, **fields}))

    def test_an_untested_branch_names_the_command_and_its_gate_record_makes_it_green(self):
        self.assertRegex(self.tool("add", "origin/fix/a"), r"^not tested: fix/a @ \w{10} \(no gate record of this commit\); test it: .*/rented/rented\.sh gate fix/a --landing")
        self.assertIn("not tested", self.tool("warn", "fix/a", "fix/other"))
        self.record()
        self.assertTrue(self.tool("list").startswith("green: fix/a @ "))
        self.assertEqual(self.tool("warn", "fix/a"), "")

    def test_a_red_that_only_waits_for_the_new_world_is_told_from_a_real_one(self):
        self.tool("add", "fix/a")
        for fields, verdict in (({"reds": ["entrances_smoke"], "bake_reds": ["entrances_smoke"]}, "waits for the bake: fix/a"),
                                ({"reds": ["entrances_smoke"], "bake_reds": ["entrances_smoke"], "main_known": False, "status": 1}, "waits for the bake: fix/a"),
                                ({"reds": ["entrances_smoke", "x_smoke"], "bake_reds": ["entrances_smoke"], "status": 1}, "red: fix/a"),
                                ({"reds": ["x_smoke"], "shared_reds": ["x_smoke"]}, "green: fix/a"),
                                ({"status": 1, "checks_failed": True, "bad_checks": ["ruff"], "bake_reds": ["entrances_smoke"]}, "red: fix/a")):
            self.record(**fields)
            self.assertTrue(self.tool("list").startswith(verdict), (fields, self.tool("list")))

    def test_a_gate_that_was_not_whole_is_no_test(self):
        self.tool("add", "fix/a")
        for fields in ({"dirty": True}, {"full_gate": False, "kind": "worker"}, {"full_gate": False, "named": ["x_smoke"]}, {"status": 75}, {"not_run": ["x_smoke"], "status": 1}):
            self.record(**fields)
            self.assertTrue(self.tool("list").startswith("not tested: fix/a"), fields)

    def test_a_moved_branch_is_not_tested_until_it_is_added_again(self):
        self.record()
        self.assertTrue(self.tool("add", "fix/a").startswith("green"))
        self.push("fix/a")
        self.record()
        self.assertRegex(self.tool("list"), r"^not tested: fix/a .*the branch moved to")
        self.assertTrue(self.tool("add", "fix/a").startswith("green"))

    def test_a_dropped_branch_is_gone_and_an_unpushed_one_is_not_taken(self):
        self.tool("add", "fix/a")
        self.tool("drop", "fix/a")
        self.assertEqual(self.tool("add", "fix/nowhere", code=1), "")
        self.assertEqual(self.tool("list"), "")


if __name__ == "__main__":
    unittest.main()
