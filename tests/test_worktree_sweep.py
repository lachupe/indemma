# guards: tools/worktree_sweep.py
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FILES = ("tools/worktree_sweep.py", "tools/worktree_remove.py", "tools/records.py", "bake/__init__.py",
         "bake/shared/__init__.py", "bake/shared/paths.py", "bake/shared/code_ran.py")
LONG_AGO = 1_700_000_000


def git(repo, *args):
    return subprocess.run(["git", "-c", "core.hooksPath=", "-c", "user.name=Test", "-c", "user.email=test@example.com", *args],
                          cwd=repo, capture_output=True, text=True, check=True).stdout.strip()


class WorktreeSweep(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.tmp = Path(folder.name).resolve()
        self.main = self.tmp / "main"
        for name in FILES:
            (self.main / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / name, self.main / name)
        (self.main / ".gitignore").write_text(".records\n__pycache__\n")
        git(self.main, "init", "-qb", "main")
        git(self.main, "add", ".")
        git(self.main, "commit", "-qm", "seed")
        git(self.tmp, "init", "-q", "--bare", "origin")
        git(self.main, "remote", "add", "origin", str(self.tmp / "origin"))
        self.push()

    def push(self, *refs):
        git(self.main, "push", "-q", "origin", *(refs or ["main"]))

    def tree(self, name, branch=None):
        path = self.tmp / name
        git(self.main, "worktree", "add", "-q", "-b", branch or name, str(path))
        self.age(path)
        return path

    def age(self, path):
        private = Path(git(path, "rev-parse", "--absolute-git-dir"))
        for place in (private / "HEAD", private / "logs/HEAD", path):
            os.utime(place, (LONG_AGO, LONG_AGO))

    def commit(self, path, name, text="x"):
        (path / name).write_text(text)
        git(path, "add", name)
        git(path, "commit", "-qm", name)
        self.age(path)

    def sweep(self, *args, code=0, env=None):
        done = subprocess.run([sys.executable, "-B", "tools/worktree_sweep.py", *args], cwd=self.main, capture_output=True, text=True,
                              env={**os.environ, "MUME_STORAGE": str(self.tmp / "storage"), "MUME_STORE_REPO": str(self.tmp / "store"), **(env or {})})
        self.assertEqual(done.returncode, code, done.stdout + done.stderr)
        return done.stdout

    def branches(self):
        return git(self.main, "branch", "--format=%(refname:short)").split()

    def test_a_landed_idle_worktree_goes_with_its_branch_and_leaves_its_sha(self):
        path = self.tree("done")
        self.commit(path, "new")
        sha = git(path, "rev-parse", "HEAD")
        git(self.main, "merge", "-q", "--no-ff", "done")
        self.push()
        self.assertIn(f"would remove {path}", self.sweep())
        self.assertTrue(path.exists())
        self.sweep("--apply")
        self.assertFalse(path.exists())
        self.assertEqual(self.branches(), ["main"])
        self.assertIn(f"done {sha} {path}", (self.main / ".git/swept-worktrees.log").read_text())

    def test_the_same_change_landed_under_another_commit_counts_as_landed(self):
        path = self.tree("picked")
        self.commit(path, "new")
        self.commit(self.main, "other")
        git(self.main, "cherry-pick", "picked")
        self.push()
        self.sweep("--apply")
        self.assertFalse(path.exists())

    def test_work_that_is_not_on_main_stays_and_is_named(self):
        self.commit(self.tree("local"), "a")
        self.commit(self.tree("pushed"), "b")
        self.push("pushed")
        (self.tree("dirty") / "c").write_text("unsaved")
        self.age(self.tmp / "dirty")
        said = self.sweep("--apply")
        self.assertIn(f"1 commit(s) only on this machine: {self.tmp / 'local'}", said)
        self.assertIn(f"landed, but 1 uncommitted file(s): {self.tmp / 'dirty'}", said)
        self.assertNotIn(str(self.tmp / "pushed"), said)
        self.assertIn("1 clean and pushed, not landed yet", said)
        for name in ("local", "pushed", "dirty"):
            self.assertTrue((self.tmp / name).exists())
            self.assertIn(name, self.branches())

    def landed(self, name):
        path = self.tree(name)
        self.commit(path, name + "-file")
        git(self.main, "merge", "-q", "--no-ff", "-m", name, name)
        self.push()
        return path

    def test_a_worktree_with_another_one_inside_stays(self):
        path = self.landed("outer")
        with (self.main / ".git/info/exclude").open("a") as rules:
            rules.write("nested\n")
        git(self.main, "worktree", "add", "-q", "-b", "inner", str(path / "nested/inner"))
        (path / "nested/inner/unsaved").write_text("mine")
        self.age(path)
        self.assertIn("another worktree lies inside it", self.sweep("--apply"))
        self.assertTrue((path / "nested/inner/unsaved").exists())

    def test_ignored_files_of_the_user_hold_the_worktree(self):
        with (self.main / ".git/info/exclude").open("a") as rules:
            rules.write(".records.kept\ndata\n")
        for name in (".records.kept/docs/FIX.1.md.1200", "data/mapedit_requests/one.json", "data/captures/a.png"):
            with self.subTest(name):
                path = self.landed("holds" + str(len(name)))
                (path / name).parent.mkdir(parents=True)
                (path / name).write_text("mine")
                (path / name).with_name(".gdignore").touch()
                self.age(path)
                self.assertIn(name, self.sweep("--apply"))
                (path / name).unlink()
                self.sweep("--apply")
                self.assertFalse(path.exists())

    def test_another_worktree_whose_folder_is_away_keeps_its_registration(self):
        away, path = self.tree("away"), self.landed("done")
        git(self.main, "worktree", "add", "-q", "--detach", str(path / ".records"), "origin/main")
        self.age(path)
        away.rename(self.tmp / "elsewhere")
        self.sweep("--apply")
        self.assertFalse(path.exists())
        (self.tmp / "elsewhere").rename(away)
        self.assertEqual(git(away, "branch", "--show-current"), "away")
        self.assertNotIn(str(path), git(self.main, "worktree", "list"))

    def test_a_branch_without_a_commit_of_its_own_gets_a_day(self):
        path = self.tree("prepared")
        moment = time.time() - 6 * 3600
        private = Path(git(path, "rev-parse", "--absolute-git-dir"))
        for place in (private / "HEAD", private / "logs/HEAD", path):
            os.utime(place, (moment, moment))
        self.assertIn("no commit of its own yet", self.sweep("--apply"))
        self.age(path)
        self.sweep("--apply")
        self.assertFalse(path.exists())

    def test_an_untracked_file_counts_whatever_git_is_set_to_show(self):
        path = self.landed("quiet")
        git(self.main, "config", "status.showUntrackedFiles", "no")
        (path / "unsaved").write_text("mine")
        self.age(path)
        self.assertIn("1 uncommitted file(s)", self.sweep("--apply"))

    def test_a_process_given_a_relative_path_holds_the_worktree(self):
        path = self.landed("relative")
        with subprocess.Popen([sys.executable, "-c", "import time; time.sleep(60)", "--path", "relative"], cwd=self.tmp) as worker:
            self.addCleanup(worker.kill)
            self.assertIn("a process works in it", self.sweep("--apply"))
            worker.kill()
        self.assertTrue(path.exists())

    def test_a_worktree_in_use_or_just_active_stays(self):
        path = self.landed("used")
        with subprocess.Popen(["sleep", "60"], cwd=path) as worker:
            self.addCleanup(worker.kill)
            self.assertIn("a process works in it", self.sweep("--apply"))
            worker.kill()
        os.utime(path)
        self.assertIn("active 0.0 h ago", self.sweep("--apply"))
        self.sweep("--apply", "--idle-hours=0", f"--only={path}")
        self.assertFalse(path.exists())

    def test_kept_worktrees_are_never_swept(self):
        kept = [self.tree("main-retain-1"), self.tree("landing", "land/nb1"), self.tree("locked"), self.tmp / "detached"]
        git(self.main, "worktree", "lock", str(kept[2]))
        git(self.main, "worktree", "add", "-q", "--detach", str(kept[3]))
        self.age(kept[3])
        self.sweep("--apply", "--idle-hours=0")
        for path in kept:
            self.assertTrue(path.exists(), path)

    def test_unpublished_records_hold_the_worktree_and_generated_views_do_not(self):
        path = self.tree("ticket")
        copy = path / ".records"
        git(self.main, "worktree", "add", "-q", "--detach", str(copy), "origin/main")
        (copy / "docs/tasks/backlog/fixes").mkdir(parents=True)
        (copy / "docs/tasks/backlog/fixes/README.md").write_text("a view")
        (copy / "docs/tasks/FIX.1.md").write_text("mine")
        self.age(path)
        self.assertIn("unpublished records: docs/tasks/FIX.1.md", self.sweep("--apply"))
        (copy / "docs/tasks/FIX.1.md").unlink()
        self.sweep("--apply")
        self.assertFalse(path.exists())
        self.assertNotIn("ticket", git(self.main, "worktree", "list"))

    def test_only_refuses_a_path_that_is_no_worktree(self):
        self.sweep("--only=/nowhere", "--apply", code=2)

    def test_unlanded_branch_stays_even_when_base_is_another_branch(self):
        path = self.tree("feature")
        self.commit(path, "feat-file")
        self.push("feature")
        git(self.main, "branch", "integration", "feature")
        self.push("integration")
        self.sweep("--base=integration", "--apply")
        self.assertTrue(path.exists())
        self.assertIn("feature", self.branches())

    def test_ignored_assets_not_in_store_pack_hold_the_worktree(self):
        with (self.main / ".gitignore").open("a") as rules:
            rules.write("/assets/props/\n/assets/mountain/\n")
        (self.main / "data").mkdir(parents=True, exist_ok=True)
        (self.main / "data/store.json").write_text(json.dumps({
            "packs": {
                "props": {"folder": "assets/props", "store": "packs/props"},
                "mountain": {"folder": "assets/mountain", "store": "packs/mountain"},
            }
        }))
        git(self.main, "add", ".gitignore", "data/store.json")
        git(self.main, "commit", "-qm", "store-manifest")
        self.push()
        store = self.tmp / "store"
        (store / "packs").mkdir(parents=True)
        git(store, "init", "-qb", "main")
        old_mtn = b"old-pack"
        new_mtn = b"new-pack-v2"
        backed_bytes = b"1234"
        (store / "packs/props.json").write_text(json.dumps({
            "files": {"backed/ok.glb": {"bytes": len(backed_bytes), "sha256": hashlib.sha256(backed_bytes).hexdigest()}}
        }))
        (store / "packs/mountain.json").write_text(json.dumps({
            "files": {"cave_stones_albedo_height.png": {"bytes": len(old_mtn), "sha256": hashlib.sha256(old_mtn).hexdigest()}}
        }))
        git(store, "add", ".")
        git(store, "commit", "-qm", "v1")
        (store / "packs/mountain.json").write_text(json.dumps({
            "files": {"cave_stones_albedo_height.png": {"bytes": len(new_mtn), "sha256": hashlib.sha256(new_mtn).hexdigest()}}
        }))
        git(store, "add", "packs/mountain.json")
        git(store, "commit", "-qm", "v2")
        main_copy = self.main / "assets/props/shared/same.glb"
        main_copy.parent.mkdir(parents=True)
        main_copy.write_bytes(b"same-copy")
        path = self.landed("asset-wt")
        unpacked = path / "assets/props/own-rock/rock.glb"
        backed = path / "assets/props/backed/ok.glb"
        sidecar_imp = path / "assets/props/own-rock/rock.glb.import"
        sidecar_uid = path / "assets/props/own-rock/rock.glb.uid"
        older_pack = path / "assets/mountain/cave_stones_albedo_height.png"
        duplicated = path / "assets/props/shared/same.glb"
        for f in (unpacked, backed, sidecar_imp, sidecar_uid, older_pack, duplicated):
            f.parent.mkdir(parents=True, exist_ok=True)
        unpacked.write_bytes(b"new-model")
        backed.write_bytes(b"remade-door-model")
        sidecar_imp.write_text("import")
        sidecar_uid.write_text("uid")
        older_pack.write_bytes(old_mtn)
        duplicated.write_bytes(b"same-copy")
        self.age(path)
        said = self.sweep("--apply")
        self.assertIn("assets/props/own-rock/rock.glb", said)
        self.assertIn("assets/props/backed/ok.glb", said)
        self.assertNotIn("rock.glb.import", said)
        self.assertNotIn("rock.glb.uid", said)
        self.assertNotIn("cave_stones_albedo_height.png", said)
        self.assertNotIn("same.glb", said)
        self.assertTrue(path.exists())
        unpacked.unlink()
        said = self.sweep("--apply")
        self.assertIn("assets/props/backed/ok.glb", said)
        self.assertTrue(path.exists())
        backed.write_bytes(backed_bytes)
        self.sweep("--apply")
        self.assertFalse(path.exists())


if __name__ == "__main__":
    unittest.main()
