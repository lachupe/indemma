"""The knowledge push (tools/knowledge_push.sh, FEAT.665) on a temporary bare origin: local commits on main are rebased
onto origin/main and pushed, main fast-forwards to a named branch, and a branch that is not a fast-forward, a rebase
with conflicts or changes in the tree holding main are refused with origin unchanged.

    python3 -m unittest tests.test_knowledge_push
"""
# guards: tools/knowledge_push.sh
import os
import subprocess
import tempfile
import unittest
from unittest import mock
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOL = ROOT / "tools/knowledge_push.sh"
IDENTITY = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}


def git(where, *args):
    return subprocess.run(["git", "-C", str(where), *args], capture_output=True, text=True, check=True,
                          env={**os.environ, **IDENTITY}).stdout.strip()


def commit(where, name, text):
    (Path(where) / name).write_text(text)
    git(where, "add", name)
    git(where, "commit", "-q", "-m", name)
    return git(where, "rev-parse", "HEAD")


class KnowledgePush(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        base = Path(self.tmp.name)
        self.origin = base / "origin.git"
        git(base, "init", "-q", "--bare", "-b", "main", str(self.origin))
        self.repo = base / "knowledge"
        self.other = base / "other"
        git(base, "clone", "-q", str(self.origin), str(self.repo))
        git(self.repo, "checkout", "-q", "-b", "main")
        commit(self.repo, "README.md", "knowledge\n")
        git(self.repo, "push", "-q", "-u", "origin", "main")
        git(base, "clone", "-q", str(self.origin), str(self.other))

    def tearDown(self):
        self.tmp.cleanup()

    def push(self, *args):
        env = {**os.environ, **IDENTITY, "MUME_KNOWLEDGE_REPO": str(self.repo)}
        return subprocess.run([str(TOOL), *args], capture_output=True, text=True, env=env)

    def origin_main(self):
        return git(self.origin, "rev-parse", "main")

    def test_concurrent_local_commit_stays_local(self):
        target = commit(self.repo, "ready.md", "ready\n")
        wrapper = Path(self.tmp.name) / "git"
        wrapper.write_text(
            '#!/bin/sh\n'
            'PATH="$ORIGINAL_PATH"\n'
            'if [ "$3" = push ]; then git -C "$2" commit --allow-empty -qm concurrent || exit 1; fi\n'
            'exec git "$@"\n'
        )
        wrapper.chmod(0o755)
        path = os.environ["PATH"]
        with mock.patch.dict(os.environ, PATH=f"{wrapper.parent}{os.pathsep}{path}", ORIGINAL_PATH=path):
            result = self.push()
        self.assertEqual(git(self.repo, "rev-parse", "HEAD^"), target)
        self.assertEqual(self.origin_main(), target)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_local_commits_are_rebased_onto_a_moved_origin_and_pushed(self):
        theirs = commit(self.other, "theirs.md", "theirs\n")
        git(self.other, "push", "-q", "origin", "main")
        commit(self.repo, "mine.md", "mine\n")
        result = self.push()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.origin_main(), git(self.repo, "rev-parse", "main"))
        self.assertEqual(git(self.origin, "rev-parse", "main~1"), theirs)
        self.assertEqual(git(self.origin, "show", "main:mine.md"), "mine")

    def test_main_fast_forwards_to_a_branch_while_the_checkout_stays_on_it(self):
        git(self.repo, "checkout", "-q", "-b", "readings/looks-1218")
        tip = commit(self.repo, "reading.md", "reading\n")
        result = self.push("readings/looks-1218")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.origin_main(), tip)
        self.assertEqual(git(self.repo, "rev-parse", "--abbrev-ref", "HEAD"), "readings/looks-1218")
        self.assertEqual(git(self.repo, "worktree", "list").count("\n"), 0)

    def test_a_branch_that_is_not_a_fast_forward_is_refused(self):
        git(self.repo, "checkout", "-q", "-b", "readings/old")
        commit(self.repo, "old.md", "old\n")
        git(self.repo, "checkout", "-q", "main")
        commit(self.other, "theirs.md", "theirs\n")
        git(self.other, "push", "-q", "origin", "main")
        before = self.origin_main()
        result = self.push("readings/old")
        self.assertEqual(result.returncode, 1)
        self.assertIn("not a fast-forward", result.stderr)
        self.assertEqual(self.origin_main(), before)

    def test_a_conflicting_rebase_is_aborted_and_nothing_pushed(self):
        commit(self.other, "README.md", "theirs\n")
        git(self.other, "push", "-q", "origin", "main")
        mine = commit(self.repo, "README.md", "mine\n")
        before = self.origin_main()
        result = self.push()
        self.assertEqual(result.returncode, 1)
        self.assertIn("rebase aborted", result.stderr)
        self.assertEqual(self.origin_main(), before)
        self.assertEqual(git(self.repo, "rev-parse", "main"), mine)
        self.assertEqual(git(self.repo, "status", "--porcelain"), "")

    def test_changes_in_the_tree_holding_main_are_refused(self):
        commit(self.repo, "mine.md", "mine\n")
        (self.repo / "README.md").write_text("half done\n")
        before = self.origin_main()
        result = self.push()
        self.assertEqual(result.returncode, 1)
        self.assertIn("has changes", result.stderr)
        self.assertEqual(self.origin_main(), before)

    def test_a_current_main_pushes_nothing(self):
        result = self.push()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("already at", result.stdout)


if __name__ == "__main__":
    unittest.main()
