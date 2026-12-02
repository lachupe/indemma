"""tools/merge_task_views.py: what land_package.sh resolves by script when a merge conflicts only in task bookkeeping.

    python3 -m unittest tests.test_merge_task_views
"""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(HERE))
import merge_task_views  # noqa: E402
from test_task_index import git, write_record  # noqa: E402

TOOL = str(ROOT / "tools/merge_task_views.py")
STAGE = '\nstage: "package"\nbranch: "x@abc"\nstage_note: "waits"'


class Resolve(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.repo = Path(self.tmp.name)
        git(self.repo, "init", "-q", "-b", "main")
        self.record = write_record(self.repo, "FIX.1", body="body\n")
        git(self.repo, "add", ".")
        git(self.repo, "commit", "-qm", "base")

    def edit(self, branch, fn, base="main"):
        git(self.repo, "checkout", "-q", "-B", branch, base)
        text = self.record.read_text()
        self.record.write_text(fn(text))
        git(self.repo, "commit", "-qam", branch)

    def merge(self, other):
        """Merge `other` into the current branch; the CLI's exit code, or None when git merged it alone."""
        if git(self.repo, "merge", "--no-edit", other, check=False).returncode == 0:
            return None
        files = git(self.repo, "diff", "--name-only", "--diff-filter=U").stdout.split()
        self.assertEqual(files, ["docs/tasks/backlog/fixes/FIX.1.md"])
        return subprocess.run([sys.executable, TOOL, "record", files[0]], cwd=self.repo).returncode

    def test_done_beats_a_stage_line_added_by_the_branch_and_the_stale_lines_go(self):
        self.edit("worker", lambda t: t.replace('status: "open"', 'status: "open"' + STAGE))
        self.edit("main", lambda t: t.replace('status: "open"', 'status: "done"'), base="main")
        git(self.repo, "checkout", "-q", "main")
        self.assertEqual(self.merge("worker"), 0)
        text = self.record.read_text()
        self.assertIn('status: "done"', text)
        self.assertNotRegex(text, r"(?m)^(stage|branch|stage_note):")
        self.assertNotIn("<<<<", text)

    def test_the_branchs_further_status_wins_over_mains_stage_lines(self):
        git(self.repo, "checkout", "-q", "-b", "side")
        self.edit("worker", lambda t: t.replace('status: "open"', 'status: "needs-verification"'))
        git(self.repo, "checkout", "-q", "main")
        self.edit("main", lambda t: t.replace('status: "open"', 'status: "open"' + STAGE), base="main")
        self.assertEqual(self.merge("worker"), 0)
        text = self.record.read_text()
        self.assertIn('status: "needs-verification"', text)
        self.assertNotIn("stage_note", text)

    def test_a_conflict_in_the_body_keeps_both_sides_mains_first(self):
        self.edit("worker", lambda t: t.replace("body", "theirs"))
        self.edit("main", lambda t: t.replace("body", "ours"), base="main")
        git(self.repo, "checkout", "-q", "main")
        self.assertEqual(self.merge("worker"), 0)
        text = self.record.read_text()
        self.assertLess(text.index("ours"), text.index("theirs"))
        self.assertNotRegex(text, r"(?m)^(<<<<<<<|=======|>>>>>>>)")

    def test_sections_appended_on_both_sides_are_both_kept(self):
        self.edit("worker", lambda t: t + "\n## Unstaged 2026-12-02 (FIX.791)\n\nback to the pool\n")
        self.edit("main", lambda t: t + "\n## Findings\n\nmeasured\n", base="main")
        git(self.repo, "checkout", "-q", "main")
        self.assertEqual(self.merge("worker"), 0)
        text = self.record.read_text()
        self.assertIn("## Findings", text)
        self.assertIn("## Unstaged 2026-12-02 (FIX.791)", text)

    def test_mains_landed_evidence_and_stage_win_and_the_branchs_keys_join(self):
        self.edit("worker", lambda t: t.replace('status: "open"', 'status: "open"\nverified_before: "2026-12-02"'))
        self.edit("main", lambda t: t.replace('status: "open"', 'status: "needs-verification"\nlanded: "abc 2026-12-02"' + STAGE), base="main")
        git(self.repo, "checkout", "-q", "main")
        self.assertEqual(self.merge("worker"), 0)
        text = self.record.read_text()
        for line in ('status: "needs-verification"', 'landed: "abc 2026-12-02"', 'stage: "package"', 'verified_before: "2026-12-02"'):
            self.assertIn(line, text)

    def test_a_body_conflict_next_to_a_frontmatter_one_resolves_both(self):
        self.edit("worker", lambda t: t.replace('status: "open"', 'status: "open"' + STAGE).replace("body", "theirs"))
        self.edit("main", lambda t: t.replace('status: "open"', 'status: "done"').replace("body", "ours"), base="main")
        git(self.repo, "checkout", "-q", "main")
        self.assertEqual(self.merge("worker"), 0)
        text = self.record.read_text()
        self.assertIn('status: "done"', text)
        self.assertNotRegex(text, r"(?m)^(stage|branch|stage_note):")
        self.assertIn("ours", text)
        self.assertIn("theirs", text)

    def test_another_frontmatter_key_takes_mains_side(self):
        self.edit("worker", lambda t: t.replace('owner: "unassigned"', 'owner: "w1"'))
        self.edit("main", lambda t: t.replace('owner: "unassigned"', 'owner: "w2"'), base="main")
        git(self.repo, "checkout", "-q", "main")
        self.assertEqual(self.merge("worker"), 0)
        self.assertIn('owner: "w2"', self.record.read_text())
        self.assertNotIn('owner: "w1"', self.record.read_text())

    def test_a_frontmatter_line_that_is_no_key_is_not_resolved(self):
        text = "---\nid: x\n<<<<<<< HEAD\n  - a list item\n=======\nowner: b\n>>>>>>> w\n---\nbody\n"
        self.assertIsNone(merge_task_views.resolve_text(text, "", ""))

    def test_a_diff3_base_section_is_neither_side(self):
        text = "---\nid: x\n---\n<<<<<<< HEAD\nours\n||||||| base\nold\n=======\ntheirs\n>>>>>>> w\n"
        self.assertEqual(merge_task_views.resolve_text(text, "", ""), "---\nid: x\n---\nours\ntheirs\n")


class Views(unittest.TestCase):
    def test_generated_views(self):
        for path in ("TODO.md", "docs/tasks/pipeline.md", "docs/tasks/backlog/fixes/README.md"):
            self.assertTrue(merge_task_views.is_view(path), path)
        for path in ("docs/tasks/backlog/fixes/FIX.1.md", "docs/tasks/TEMPLATE.md", "README.md", "docs/manual/landing.md"):
            self.assertFalse(merge_task_views.is_view(path), path)
        self.assertEqual(subprocess.run([sys.executable, TOOL, "is-view", "TODO.md"]).returncode, 0)
        self.assertEqual(subprocess.run([sys.executable, TOOL, "is-view", "x.md"]).returncode, 1)


if __name__ == "__main__":
    unittest.main()
