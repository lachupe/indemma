"""The workspace links (tools/workspace_links.py, FEAT.656), in a temporary workspace: every harness's link is made
relative to the workflow checkout, a second run changes nothing, a wrong link is moved, a real folder is kept, and
--advance brings a clean checkout to origin/main and refuses one with changes.

    python3 -m unittest tests.test_workspace_links
"""
# guards: tools/workspace_links.py
import contextlib
import io
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT / "tools")]
import workspace_links  # noqa: E402


def git(where, *args):
    return subprocess.run(["git", "-C", str(where), "-c", "user.name=t", "-c", "user.email=t@t", *args],
                          capture_output=True, text=True, check=True).stdout.strip()


class Links(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.workspace = Path(self.tmp.name) / "workspace"
        self.source = Path(self.tmp.name) / "source"
        self.source.mkdir(parents=True)
        git(self.source, "init", "-q", "-b", "main")
        for name in workspace_links.LINKS:
            (self.source / name).mkdir(parents=True)
            (self.source / name / "one").write_text("1\n")
        git(self.source, "add", ".")
        git(self.source, "commit", "-q", "-m", "first")
        self.checkout = self.workspace / ".indemma-workflow"
        subprocess.run(["git", "clone", "-q", str(self.source), str(self.checkout)], check=True)
        git(self.checkout, "checkout", "-q", "--detach")

    def tearDown(self):
        self.tmp.cleanup()

    def run_tool(self, *extra):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = workspace_links.main([f"--workspace={self.workspace}", *extra])
        return code, out.getvalue()

    def test_every_link_is_made_relative_and_a_second_run_changes_nothing(self):
        code, out = self.run_tool()
        self.assertEqual(code, 0)
        for name in workspace_links.LINKS:
            with self.subTest(name=name):
                place = self.workspace / name
                self.assertFalse(os.path.isabs(os.readlink(place)))
                self.assertEqual((place / "one").read_text(), "1\n")
                self.assertIn(f"{name} -> ", out)
        self.assertEqual(self.run_tool(), (0, ""))

    def test_a_wrong_link_is_moved_and_a_real_folder_is_kept(self):
        (self.workspace / ".claude").mkdir()
        (self.workspace / ".claude/skills").symlink_to("elsewhere")
        (self.workspace / ".codex/agents").mkdir(parents=True)
        code, out = self.run_tool()
        self.assertEqual(code, 1)
        self.assertIn(".claude/skills -> ../.indemma-workflow/.claude/skills (moved)", out)
        self.assertIn(".codex/agents is a real file or folder", out)
        self.assertTrue((self.workspace / ".codex/agents").is_dir())
        self.assertFalse((self.workspace / ".codex/agents").is_symlink())

    def test_advance_brings_a_clean_checkout_to_main_and_refuses_one_with_changes(self):
        (self.source / ".claude/skills/two").write_text("2\n")
        git(self.source, "add", ".")
        git(self.source, "commit", "-q", "-m", "second")
        code, out = self.run_tool("--advance")
        self.assertEqual(code, 0)
        self.assertEqual(git(self.checkout, "rev-parse", "HEAD"), git(self.source, "rev-parse", "HEAD"))
        self.assertIn(".indemma-workflow at ", out)
        self.assertEqual((self.workspace / ".claude/skills/two").read_text(), "2\n")
        self.assertIn("already at", self.run_tool("--advance")[1])
        (self.checkout / "stray").write_text("x\n")
        code, out = self.run_tool("--advance")
        self.assertEqual(code, 1)
        self.assertIn("has changes: not moved", out)


if __name__ == "__main__":
    unittest.main()
