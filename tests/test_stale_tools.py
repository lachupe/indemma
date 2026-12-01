"""Stale landing tools (FIX.705): tools/lib/stale_tools.sh, which tools/land_package.sh and tools/land.sh call once at their start.
A checkout that lacks tools/ or bake/ changes main made is stale; data, docs and tests never count, nor the checkout's own newer
tool changes (a branch).

    python3 -m unittest tests/test_stale_tools.py
"""
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HELPER = ROOT / "tools" / "lib" / "stale_tools.sh"
ENV = {**os.environ, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}


def git(cwd, *args):
    return subprocess.run(["git", *args], cwd=cwd, env=ENV, check=True, capture_output=True, text=True).stdout


def commit(cwd, path, text, message):
    p = Path(cwd) / path
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text)
    git(cwd, "add", path)
    git(cwd, "commit", "-qm", message)


def stale(checkout):
    out = subprocess.run(["bash", "-c", f'source "{HELPER}"; stale_tools . origin/main tools/ bake/'], cwd=checkout, env=ENV,
                         check=True, capture_output=True, text=True).stdout
    return out.split()


class StaleToolsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.origin = Path(self.tmp.name) / "origin.git"
        self.main = Path(self.tmp.name) / "main"
        self.mine = Path(self.tmp.name) / "mine"
        git(self.tmp.name, "init", "-q", "--bare", "-b", "main", str(self.origin))
        git(self.tmp.name, "clone", "-q", str(self.origin), str(self.main))
        commit(self.main, "tools/land_package.sh", "v1\n", "base")
        git(self.main, "push", "-q", "origin", "HEAD:main")
        git(self.tmp.name, "clone", "-q", str(self.origin), str(self.mine))

    def tearDown(self):
        self.tmp.cleanup()

    def advance_main(self, path, text):
        commit(self.main, path, text, f"main changes {path}")
        git(self.main, "push", "-q", "origin", "HEAD:main")
        git(self.mine, "fetch", "-q", "origin")

    def test_current_checkout_is_not_stale(self):
        git(self.mine, "fetch", "-q", "origin")
        self.assertEqual(stale(self.mine), [])

    def test_main_changed_a_landing_tool_the_checkout_lacks(self):
        self.advance_main("tools/land_package.sh", "v2 with the adr hook\n")
        self.advance_main("bake/stage.py", "x = 1\n")
        self.assertEqual(sorted(stale(self.mine)), ["bake/stage.py", "tools/land_package.sh"])

    def test_data_docs_and_tests_never_count(self):
        for path in ("data/world.json", "docs/manual/landing.md", "tests/test_x.py"):
            self.advance_main(path, "new\n")
        self.assertEqual(stale(self.mine), [])

    def test_the_checkouts_own_newer_tools_do_not_count(self):
        commit(self.mine, "tools/new_tool.py", "print(1)\n", "a branch's own tool")
        git(self.mine, "fetch", "-q", "origin")
        self.assertEqual(stale(self.mine), [])

    def test_a_merge_of_main_makes_it_current(self):
        self.advance_main("tools/land_package.sh", "v2\n")
        git(self.mine, "merge", "-q", "--no-edit", "origin/main")
        self.assertEqual(stale(self.mine), [])

    def test_refusal_names_checkout_count_and_fix(self):
        text = subprocess.run(["bash", "-c", f'source "{HELPER}"; stale_tools_refusal "$PWD" origin/main 3'], cwd=self.mine, env=ENV,
                              check=True, capture_output=True, text=True).stdout
        self.assertIn(str(self.mine), text)
        self.assertIn("3 tool file(s)", text)
        self.assertIn("checkout --detach origin/main", text)
        self.assertIn("--allow-stale-tools", text)


if __name__ == "__main__":
    unittest.main()
