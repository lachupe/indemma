# guards: tools/*.sh tools/*.py
from pathlib import Path
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
TOOL = Path("tools/worktree_remove.py")


def git(repo, *args):
    return subprocess.run(
        ["git", "-c", "core.hooksPath=", "-c", "user.name=Test", "-c", "user.email=test@example.com", *args],
        cwd=repo, capture_output=True, text=True, check=True,
    ).stdout


def add_worktree(repo, path):
    git(repo, "worktree", "add", "-q", "--detach", path)
    return path


def make_store(storage, checkout):
    folder = storage / "bake-store" / checkout.name
    (folder / "keep").mkdir(parents=True)
    (folder / "keep/state").write_text("kept state")
    (folder / "pieces.sqlite").write_text("piece store")
    return folder


def remove(repo, worktree, *flags, tool_checkout=None):
    return subprocess.run(
        [sys.executable, "-B", (tool_checkout or repo) / TOOL, *flags, worktree],
        cwd=repo, capture_output=True, text=True,
    )


class WorktreeRemove(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        tmp_path = Path(self.tmp.name)
        main = tmp_path / "main"
        main.mkdir()
        files = [TOOL, *(Path(name) for name in ("bake/__init__.py", "bake/shared/__init__.py", "bake/shared/paths.py",
                                                "bake/shared/code_ran.py", "bake/shared/worker_report.py"))]
        for path in files:
            (main / path).parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / path, main / path)
        git(main, "init", "-q")
        git(main, "add", *files)
        git(main, "commit", "-qm", "seed")
        self.env(MUME_STORAGE=str(tmp_path / "scratch"), MUME_BAKE_STORE=None)
        self.repo = main

    def env(self, **values):
        for key, value in values.items():
            old = os.environ.get(key)
            self.addCleanup(lambda k=key, o=old: os.environ.__setitem__(k, o) if o is not None else os.environ.pop(k, None))
            if value is None:
                os.environ.pop(key, None)
            else:
                os.environ[key] = value

    def test_removes_checkout_and_its_store_only(self):
        target = add_worktree(self.repo, self.repo.parent / "landing tree")
        sibling = add_worktree(self.repo, self.repo.parent / "other")
        storage = self.repo.parent / "scratch"
        target_store = make_store(storage, target)
        main_store = make_store(storage, self.repo)
        sibling_store = make_store(storage, sibling)

        done = remove(self.repo, Path("..") / target.name, tool_checkout=target)
        assert done.returncode == 0, done.stderr
        assert not target.exists()
        assert str(target) not in git(self.repo, "worktree", "list", "--porcelain")
        assert not target_store.exists()
        assert (main_store / "pieces.sqlite").read_text() == "piece store"
        assert (sibling_store / "keep/state").read_text() == "kept state"

    def test_dirty_worktree_keeps_its_store_until_forced(self):
        target = add_worktree(self.repo, self.repo.parent / "dirty")
        store = make_store(self.repo.parent / "scratch", target)
        (target / "untracked").write_text("unsaved")

        done = remove(self.repo, target)
        assert done.returncode != 0
        assert (target / "untracked").read_text() == "unsaved"
        assert (store / "pieces.sqlite").exists()

        done = remove(self.repo, target, "--force")
        assert done.returncode == 0, done.stderr
        assert not target.exists()
        assert not store.exists()

    def test_resolves_default_storage_from_the_bake_checkout(self):
        self.env(MUME_STORAGE=None)
        target = add_worktree(self.repo, self.repo / "nested" / "trial")
        store = make_store(self.repo.parent / "storage", target)

        done = remove(self.repo, target, tool_checkout=target)
        assert done.returncode == 0, done.stderr
        assert not store.exists()

    def test_resolves_relative_storage_from_the_target_checkout(self):
        target = add_worktree(self.repo, self.repo.parent / "nested" / "trial")
        store = make_store(target.parent / "scratch", target)
        same_name = make_store(self.repo.parent / "scratch", target)
        self.env(MUME_STORAGE="../scratch")

        done = remove(self.repo, target)
        assert done.returncode == 0, done.stderr
        assert not store.exists()
        assert (same_name / "pieces.sqlite").exists()

    def test_can_remove_a_checkout_that_has_no_store(self):
        target = add_worktree(self.repo, self.repo.parent / "trial")

        done = remove(self.repo, target)
        assert done.returncode == 0, done.stderr
        assert not target.exists()

    def test_leaves_the_main_checkout_and_its_store(self):
        store = make_store(self.repo.parent / "scratch", self.repo)

        assert remove(self.repo, self.repo, "--force").returncode != 0
        assert self.repo.is_dir()
        assert (store / "keep/state").exists()


    def test_leaves_store_shared_by_worktrees_with_the_same_name(self):
        for other_checkout_name in ["main", "other"]:
            with self.subTest(other_checkout_name):
                self.setUp()
                if other_checkout_name != self.repo.name:
                    add_worktree(self.repo, self.repo.parent / other_checkout_name)
                target = add_worktree(self.repo, self.repo / "nested" / other_checkout_name)
                store = make_store(self.repo.parent / "scratch", target)

                done = remove(self.repo, target)
                assert done.returncode == 0, done.stderr
                assert not target.exists()
                assert (store / "keep/state").exists()

    def test_leaves_shared_override(self):
        target = add_worktree(self.repo, self.repo.parent / "trial")
        store = make_store(self.repo.parent / "scratch", self.repo)
        self.env(MUME_BAKE_STORE=str(store / "pieces.sqlite"))

        done = remove(self.repo, target)
        assert done.returncode == 0, done.stderr
        assert not target.exists()
        assert (store / "pieces.sqlite").exists()

    def test_leaves_symlinked_store(self):
        target = add_worktree(self.repo, self.repo.parent / "trial")
        storage = self.repo.parent / "scratch"
        main_store = make_store(storage, self.repo)
        link = main_store.with_name(target.name)
        link.symlink_to(main_store, target_is_directory=True)

        done = remove(self.repo, target)
        assert done.returncode == 0, done.stderr
        assert not target.exists()
        assert (main_store / "keep/state").exists()

    def test_unregistered_paths_cannot_remove_a_store(self):
        unknown = self.repo.parent / "unknown"
        store = make_store(self.repo.parent / "scratch", unknown)
        assert remove(self.repo, unknown).returncode != 0
        assert remove(self.repo, unknown, "--missing-ok").returncode == 0
        unknown.mkdir()
        assert remove(self.repo, unknown, "--force", "--missing-ok").returncode != 0
        assert (store / "pieces.sqlite").exists()
        assert unknown.is_dir()

    def test_cleans_store_for_registered_worktree_with_missing_directory(self):
        target = add_worktree(self.repo, self.repo.parent / "trial")
        store = make_store(self.repo.parent / "scratch", target)
        shutil.rmtree(target)

        done = remove(self.repo, target, "--force", "--missing-ok")
        assert done.returncode == 0, done.stderr
        assert not store.exists()

    def test_tools_use_one_worktree_removal_command(self):
        bare_git = re.compile(r"\bgit\b[^\n;&|]*?\bworktree\s+remove\b")
        git_argv = re.compile(r"""['"]worktree['"]\s*,\s*['"]remove['"]""")
        forbidden = []
        for script in sorted((ROOT / "tools").iterdir()):
            if script.suffix not in {".sh", ".py"} or script == ROOT / TOOL:
                continue
            text = script.read_text().replace("\\\n", "")
            if bare_git.search(text) or git_argv.search(text):
                forbidden.append(str(script.relative_to(ROOT)))
        assert not forbidden, f"Use {TOOL} in {', '.join(forbidden)}"


if __name__ == "__main__":
    unittest.main()
