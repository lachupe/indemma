"""tools/adr_index.py: the ADR index is rebuilt (tag lists) and merged (parallel branches each adding an entry) by script.

    python3 -m unittest tests/test_adr_index.py
"""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(ROOT / "tools"))
import adr_index  # noqa: E402

INDEX = """# Architecture Decision Records

Intro text.

## First section

- [0001 — One](0001-one.md) · accepted · process, tests
- [0003 — Three](0003-three.md) · accepted · tests

## Second section

- [0002 — Two](0002-two.md) · accepted · bake

## By tag

- **bake**: 0002
- **process**: 0001
- **tests**: 0001, 0003
"""


def entry(num, title, tags):
    return f"- [{num} — {title}]({num}-x.md) · accepted · {tags}"


def add_entry(text, after_line_start, num, tags):
    lines = text.split("\n")
    at = max(i for i, l in enumerate(lines) if l.startswith(after_line_start))
    lines.insert(at + 1, entry(num, "T" + num, tags))
    return "\n".join(lines)


class BuildTest(unittest.TestCase):
    def test_decision_indexes_cover_all_records(self):
        self.assertEqual(adr_index.coverage_errors(ROOT / "docs/adr"), [])

    def test_unlisted_and_mislinked_decisions_are_reported(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            (folder / "INDEX.md").write_text(INDEX)
            for name in ("0001-one.md", "0002-two.md", "0003-wrong.md"):
                (folder / name).touch()
            archive = folder / "archive"
            archive.mkdir()
            (archive / "0004-old.md").touch()
            errors = "\n".join(adr_index.coverage_errors(folder))
            self.assertIn("invalid target for ADR 0003", errors)
            self.assertIn("missing 0003-wrong.md", errors)
            self.assertIn("missing 0004-old.md", errors)

    def test_build_is_stable_and_check_notices_a_stale_list(self):
        self.assertEqual(adr_index.rebuild(INDEX), INDEX)
        stale = INDEX.replace("0001, 0003", "0003")
        self.assertEqual(adr_index.rebuild(stale), INDEX)

    def test_merge_texts_keeps_both_entries_and_numbers(self):
        ours = add_entry(INDEX, "- [0003", "0158", "tests, caves")
        theirs = add_entry(INDEX, "- [0003", "0159", "tests, doors")
        merged = adr_index.merge_texts(INDEX, ours, theirs)
        lines = merged.split("\n")
        self.assertLess(lines.index(entry("0158", "T0158", "tests, caves")), lines.index(entry("0159", "T0159", "tests, doors")))
        self.assertIn("- **tests**: 0001, 0003, 0158, 0159", lines)
        self.assertIn("- **caves**: 0158", lines)
        self.assertIn("- **doors**: 0159", lines)
        self.assertIn("Intro text.", merged)

    def test_the_same_entry_changed_two_ways_is_left_to_hand(self):
        ours = INDEX.replace("0002 — Two", "0002 — Ours")
        theirs = INDEX.replace("0002 — Two", "0002 — Theirs")
        with self.assertRaises(ValueError):
            adr_index.merge_texts(INDEX, ours, theirs)


class RecordsMergeTest(unittest.TestCase):
    """Two writers add 0158 and 0159 with a shared tag; the records branch's merge (tools/records.py) keeps both."""

    def test_two_writers_adding_an_adr_merge_cleanly(self):
        import records  # noqa: PLC0415
        ours = add_entry(INDEX, "- [0003", "0158", "tests, caves")
        theirs = add_entry(INDEX, "- [0003", "0159", "tests, doors")
        text = records.merge3(adr_index.INDEX, INDEX.encode(), ours.encode(), theirs.encode()).decode()
        self.assertNotIn("<<<<<<<", text)
        self.assertIn("0158", text)
        self.assertIn("0159", text)
        self.assertIn("- **tests**: 0001, 0003, 0158, 0159", text.split("\n"))
        self.assertEqual(adr_index.rebuild(text), text)


if __name__ == "__main__":
    unittest.main()


class AdrNumbersTest(unittest.TestCase):
    """One shared ADR counter (the user, 2026-11-29: 0169 and 0171 were each taken twice): `reserve` hands out numbers through
    origin, and the check fails when two ADR files share a number across the records branch and this copy."""

    def test_duplicates(self):
        self.assertEqual(adr_index.duplicates(["0169-a.md", "0169-a.md", "0170-b.md", "INDEX.md"]), {})
        self.assertEqual(adr_index.duplicates(["0169-a.md", "0169-b.md"]), {169: ["0169-a.md", "0169-b.md"]})

    def test_no_adr_number_is_taken_twice_against_the_records_branch(self):
        done = subprocess.run([sys.executable, "tools/adr_index.py", "dupes"], cwd=ROOT, capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stderr)

    def test_reserve_hands_out_each_number_once(self):
        with tempfile.TemporaryDirectory() as tmp:
            env = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}
            import os
            env = {**os.environ, **env}
            origin, a, b = Path(tmp, "origin.git"), Path(tmp, "a"), Path(tmp, "b")
            run = lambda cwd, *args: subprocess.run(args, cwd=cwd, env=env, check=True, capture_output=True, text=True).stdout  # noqa: E731
            run(tmp, "git", "init", "-q", "--bare", "-b", "main", str(origin))
            run(tmp, "git", "clone", "-q", str(origin), str(a))
            (a / "docs" / "adr").mkdir(parents=True)
            (a / "docs" / "adr" / "0007-seven.md").write_text("x\n")
            run(a, "git", "add", "-A")
            run(a, "git", "commit", "-qm", "base")
            run(a, "git", "push", "-q", "origin", "HEAD:main")
            run(tmp, "git", "clone", "-q", str(origin), str(b))
            tool = str(ROOT / "tools" / "adr_index.py")
            first = run(a, sys.executable, tool, "reserve", "One Thing").strip()
            second = run(b, sys.executable, tool, "reserve", "Other thing").strip()
            self.assertEqual(Path(first).name, "0008-one-thing.md")
            self.assertEqual(Path(second).name, "0009-other-thing.md")

    def test_reserve_skips_a_number_only_an_unlanded_branch_holds(self):
        import os
        with tempfile.TemporaryDirectory() as tmp:
            env = {**os.environ, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}
            origin, a, b = Path(tmp, "origin.git"), Path(tmp, "a"), Path(tmp, "b")
            run = lambda cwd, *args: subprocess.run(args, cwd=cwd, env=env, check=True, capture_output=True, text=True).stdout  # noqa: E731
            run(tmp, "git", "init", "-q", "--bare", "-b", "main", str(origin))
            run(tmp, "git", "clone", "-q", str(origin), str(a))
            (a / "docs" / "adr").mkdir(parents=True)
            (a / "docs" / "adr" / "0007-seven.md").write_text("x\n")
            run(a, "git", "add", "-A")
            run(a, "git", "commit", "-qm", "base")
            run(a, "git", "push", "-q", "origin", "HEAD:main")
            run(a, "git", "checkout", "-q", "-b", "side")
            (a / "docs" / "adr" / "0012-twelve.md").write_text("x\n")
            run(a, "git", "add", "-A")
            run(a, "git", "commit", "-qm", "side")
            run(a, "git", "push", "-q", "origin", "side")
            run(tmp, "git", "clone", "-q", str(origin), str(b))
            first = run(b, sys.executable, str(ROOT / "tools" / "adr_index.py"), "reserve", "Next").strip()
            self.assertEqual(Path(first).name, "0013-next.md")
