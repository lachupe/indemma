"""tools/uid_check.py: a new or renamed script needs its .uid tracked (2026-11-28), in a scratch repository.

    python3 -m unittest tests.test_uid_check
"""
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REAL / "tools"))
import uid_check  # noqa: E402


class UidCheck(unittest.TestCase):
    def setUp(self):
        self.repo = Path(tempfile.mkdtemp(prefix="uid-check-test-"))
        self.addCleanup(shutil.rmtree, self.repo, True)
        self.env = {**os.environ, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}
        self.git("init", "-q", "-b", "main")
        (self.repo / "old.gd").write_text("extends Node\n# a long enough body so the rename is detected\n" * 5)
        (self.repo / "old.gd.uid").write_text("uid://old\n")
        self.commit("first")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        self.git("checkout", "-q", "-b", "work")

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.repo, env=self.env, capture_output=True, text=True, check=True).stdout.strip()

    def commit(self, message):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", message)

    def missing(self, committed=True):
        return uid_check.untracked_uids(self.repo, uid_check.merge_base(self.repo), committed)

    def test_a_new_script_without_its_uid_is_named_and_with_it_passes(self):
        (self.repo / "new.gd").write_text("extends Node\n")
        (self.repo / "shade.gdshader").write_text("shader_type spatial;\n")
        self.commit("scripts only")
        self.assertEqual(self.missing(), ["new.gd.uid", "shade.gdshader.uid"])
        done = subprocess.run([sys.executable, str(REAL / "tools/uid_check.py"), "--root", str(self.repo), "--committed"],
                              capture_output=True, text=True)
        self.assertEqual(done.returncode, 1)
        self.assertIn("new.gd.uid", done.stdout)
        (self.repo / "new.gd.uid").write_text("uid://new\n")
        (self.repo / "shade.gdshader.uid").write_text("uid://shade\n")
        self.commit("the uids")
        self.assertEqual(self.missing(), [])

    def test_a_uid_on_disk_but_untracked_still_counts_missing(self):
        (self.repo / "new.gd").write_text("extends Node\n")
        self.commit("script")
        (self.repo / "new.gd.uid").write_text("uid://new\n")
        self.assertEqual(self.missing(), ["new.gd.uid"])
        self.assertEqual(uid_check.absent_on_disk(self.repo, self.missing()), [])

    def test_the_working_tree_counts_untracked_scripts_too(self):
        (self.repo / "loose.gd").write_text("extends Node\n")
        self.assertEqual(self.missing(committed=False), ["loose.gd.uid"])
        self.assertEqual(uid_check.absent_on_disk(self.repo, self.missing(committed=False)), ["loose.gd.uid"])

    def test_a_renamed_script_with_its_uid_passes_and_without_fails(self):
        self.git("mv", "old.gd", "moved.gd")
        self.commit("rename the script only")
        self.assertEqual(self.missing(), ["moved.gd.uid"])
        self.git("mv", "old.gd.uid", "moved.gd.uid")
        self.commit("rename the uid")
        self.assertEqual(self.missing(), [])

    def test_an_edited_script_needs_nothing(self):
        (self.repo / "old.gd").write_text("extends Node3D\n")
        self.commit("edit")
        self.assertEqual(self.missing(), [])


if __name__ == "__main__":
    unittest.main()
