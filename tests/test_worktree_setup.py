"""tools/worktree_setup.sh (--check and the fill) with a fake main checkout and a real `git worktree` of it (S1b).

    python3 -m unittest tests.test_worktree_setup
"""
import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent


class WorktreeSetup(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="wt-setup-test-"))
        self.main = self.tmp / "main"
        (self.main / "tools").mkdir(parents=True)
        (self.main / "data").mkdir()
        (self.main / "tools/lib").mkdir()
        for name in ("tools/worktree_setup.sh", "tools/quick_gate.sh", "tools/import_cache.py", "tools/machine.sh", "tools/lib/machine.sh"):
            shutil.copy2(REAL / name, self.main / name)
        (self.main / "tools/store.sh").write_text("#!/bin/bash\nexit 0\n")
        (self.main / "tools/store.sh").chmod(0o755)
        (self.main / "data/store.json").write_text(json.dumps(
            {"packs": {"items": {"folder": "assets/items", "files": 20}}}))
        (self.main / ".gitignore").write_text(".godot/\nassets/items/\nnative/bin/\n")
        self.env = {**os.environ, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t",
                    "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}
        self.env.pop("WORKTREE_READY_SKIP", None)
        self.git(self.main, "init", "-q", "-b", "main")
        self.git(self.main, "add", "-A")
        self.git(self.main, "commit", "-q", "-m", "first")
        imported = self.main / ".godot/imported"
        imported.mkdir(parents=True)
        for i in range(50):
            (imported / f"f{i}.ctex").write_text("main")
            # the live files: an .import with an existing source names each (tools/import_cache.py)
            (self.main / "assets/src").mkdir(parents=True, exist_ok=True)
            (self.main / f"assets/src/s{i}.png").write_text("src")
            (self.main / f"assets/src/s{i}.png.import").write_text(
                f'[remap]\npath="res://.godot/imported/f{i}.ctex"\n[deps]\nsource_file="res://assets/src/s{i}.png"\n'
                f'dest_files=["res://.godot/imported/f{i}.ctex"]\n[params]\n')
        (self.main / ".godot/uid_cache.bin").write_text("main-uids")
        (self.main / "assets/items").mkdir(parents=True)
        for i in range(20):
            (self.main / f"assets/items/i{i}.glb").write_text("x")
        (self.main / "native/bin").mkdir(parents=True)
        (self.main / "native/bin/libx.so").write_text("so")
        self.wt = self.tmp / "wt"
        self.git(self.main, "worktree", "add", "-q", "-b", "side", str(self.wt))

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def git(self, cwd, *args):
        return subprocess.run(["git", *args], cwd=cwd, env=self.env, capture_output=True, text=True, check=True).stdout

    def sh(self, *args, cwd=None):
        return subprocess.run(["bash", *args], cwd=cwd or self.wt, env=self.env, capture_output=True, text=True, timeout=120)

    def test_check_keeps_shared_measurements_and_lock(self):
        folder = self.main / ".git/bake-pools"
        folder.mkdir(exist_ok=True)
        for file in ("peaks.json", "peaks.json.lock"):
            (folder / file).write_text("held")
        inode = (folder / "peaks.json.lock").stat().st_ino
        self.sh("tools/worktree_setup.sh", "--check")
        self.assertEqual((folder / "peaks.json").read_text(), "held")
        self.assertEqual((folder / "peaks.json.lock").stat().st_ino, inode)

    def test_main_checkout_is_always_ready(self):
        self.assertEqual(self.sh("tools/worktree_setup.sh", "--check", cwd=self.main).returncode, 0)

    def test_fresh_worktree_is_not_ready_and_the_line_names_what(self):
        done = self.sh("tools/worktree_setup.sh", "--check")
        self.assertEqual(done.returncode, 3)
        self.assertEqual(len(done.stdout.strip().splitlines()), 1)
        for word in ("import cache", "pack items", "libx.so", "tools/worktree_setup.sh"):
            self.assertIn(word, done.stdout)

    def test_setup_fills_a_near_empty_cache_without_overwriting(self):
        own = self.wt / ".godot/imported"
        own.mkdir(parents=True)
        (own / "f0.ctex").write_text("own newer")
        (self.wt / ".godot/uid_cache.bin").write_text("own-uids")
        self.assertEqual(self.sh("tools/worktree_setup.sh").returncode, 0)
        self.assertEqual((own / "f0.ctex").read_text(), "own newer")
        self.assertEqual(len(list(own.iterdir())), 50)
        self.assertEqual((self.wt / ".godot/uid_cache.bin").read_text(), "own-uids")
        # the cache is now fine; the pack and the library are not (store.sh is a stub here)
        done = self.sh("tools/worktree_setup.sh", "--check")
        self.assertNotIn("import cache", done.stdout)
        self.assertIn("pack items", done.stdout)

    def test_ready_when_everything_is_there(self):
        shutil.copytree(self.main / ".godot", self.wt / ".godot")
        shutil.copytree(self.main / "assets/items", self.wt / "assets/items")
        (self.wt / "native/bin").mkdir(parents=True)
        (self.wt / "native/bin/libx.so").write_text("so")
        self.assertEqual(self.sh("tools/worktree_setup.sh", "--check").returncode, 0)

    def test_quick_gate_stops_with_5_when_setup_cannot_make_it_ready(self):
        done = self.sh("tools/quick_gate.sh")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("NOT READY", done.stderr)


if __name__ == "__main__":
    unittest.main()
