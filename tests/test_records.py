"""The records branch (FEAT.648, ADR 0400): read and write records apart from main, in scratch repositories.

    python3 -m unittest tests.test_records
"""
import contextlib
import fcntl
import io
import shutil
import os
import subprocess
import sys
import tempfile
import threading
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import land_stages  # noqa: E402
import records  # noqa: E402
import request_cameras  # noqa: E402
import task_index  # noqa: E402

ENV = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@example.invalid", "GIT_COMMITTER_NAME": "t",
       "GIT_COMMITTER_EMAIL": "t@example.invalid"}


def git(root: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True,
                          env={**os.environ, **ENV}).stdout.strip()


def fixture_adr(stem: str | int) -> str:
    return (Path("docs/adr") / f"{stem}.md").as_posix()


def record(ident: str, kind: str = "fix", status: str = "open", body: str = "") -> str:
    return (f'---\nid: "{ident}"\nkind: "{kind}"\nstatus: "{status}"\npriority: "P2"\narea: "x"\nrenamed_from: []\n'
            f'owner: "unassigned"\n---\n\n# {ident} — a title\n\n## Handoff / resume\n\nStart\n{body}')


class RecordsBranchTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.base = Path(folder.name)
        os.environ.update(ENV)
        self.addCleanup(lambda: [os.environ.pop(k, None) for k in ENV])
        self.origin = self.base / "origin.git"
        git(self.base, "init", "-q", "--bare", "-b", "main", str(self.origin))
        seed = self.base / "seed"
        git(self.base, "clone", "-q", str(self.origin), str(seed))
        for ident in ("FIX.1", "FIX.2"):
            path = seed / f"docs/tasks/backlog/fixes/{ident}.md"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(record(ident))
        (seed / "docs/adr").mkdir(parents=True)
        (seed / "docs/adr/0001-x.md").write_text("# 0001\n")
        (seed / "code.txt").write_text("code\n")
        git(seed, "add", "-A")
        git(seed, "commit", "-qm", "main with records")
        git(seed, "push", "-q", "origin", "main")
        records.seed(seed, "HEAD")
        self.main_sha = git(seed, "rev-parse", "HEAD")
        git(seed, "rm", "-rq", "docs")
        (seed / ".gitignore").write_text("".join(f"/{name}\n" for name in (*records.LINKS, ".records*", ".rgignore")))
        git(seed, "add", ".gitignore")
        git(seed, "commit", "-qm", "records leave main")
        git(seed, "push", "-q", "origin", "main")
        self.a = self.clone("a")
        self.b = self.clone("b")

    def clone(self, name: str) -> Path:
        path = self.base / name
        git(self.base, "clone", "-q", str(self.origin), str(path))
        records.ensure(path)
        return path

    def kept(self, path: str) -> list[str]:
        name = Path(path)
        return [f.read_text() for f in sorted((self.a / records.KEPT / name.parent).glob(name.name + ".*"))]

    def on_branch(self, path: str) -> str:
        git(self.a, "fetch", "-q", "origin")
        return git(self.a, "show", f"{records.REF}:{path}")

    def test_parallel_first_users_share_one_copy_and_publish_nested_edits_once(self):
        root = self.base / "new"
        git(self.base, "clone", "-q", str(self.origin), str(root))
        barrier = threading.Barrier(4)

        def change(number):
            barrier.wait(timeout=10)
            if number == 0:
                return records.ensure(root)
            if number == 1:
                return records.sync(root)
            with records.write(f"outer {number}", root) as copy:
                with records.write(f"inner {number}", root):
                    self.assertEqual(records.sync(root), copy)
                    (root / fixture_adr(number)).write_text(str(number))
                return copy

        with ThreadPoolExecutor(max_workers=4) as pool:
            self.assertEqual(list(pool.map(change, range(4))), [records.copy_of(root)] * 4)
        self.assertTrue(all((root / path).is_symlink() for path in records.LINKS))
        for number in (2, 3):
            self.assertEqual(self.on_branch(fixture_adr(number)), str(number))
        self.assertCountEqual(git(root, "log", "-2", "--format=%s", records.REF).splitlines(), ["outer 2", "outer 3"])

    def test_failed_fetch_does_not_stamp_the_copy_or_start_a_write(self):
        path = "docs/adr/0001-x.md"
        mine = self.a / path
        mine.write_text("pending")
        records.sync(self.a)
        with patch.object(records, "fetch", return_value=False):
            with self.assertRaises(records.RecordsError):
                records.sync(self.a)
            self.assertFalse((self.a / records.STAMP).exists())
            with contextlib.redirect_stderr(io.StringIO()) as said:
                records.fresh(self.a)
            self.assertIn("fetch", said.getvalue())
            with self.assertRaises(records.RecordsError), records.write("offline", self.a):
                self.fail("write opened on a stale base")
            with self.assertRaises(records.RecordsError):
                records.commit(self.a, [path], "offline")
        self.assertEqual(mine.read_text(), "pending")
        with records.write("online", self.b):
            (self.b / fixture_adr("new")).write_text("new")
        records.fresh(self.a)
        self.assertTrue((self.a / records.STAMP).is_file())
        self.assertEqual((self.a / fixture_adr("new")).read_text(), "new")
        self.assertEqual(mine.read_text(), "pending")

    def test_newer_tracking_ref_survives_an_earlier_writers_push(self):
        original = records.git
        copy = records.copy_of(self.a)

        def race(cwd, *args, **kwargs):
            done = original(cwd, *args, **kwargs)
            if cwd == copy and args[0] == "push" and not done.returncode:
                with records.write("later", self.b):
                    (self.b / fixture_adr("later")).write_text("later")
                self.assertTrue(records.fetch(self.a))
            return done

        with patch.object(records, "git", race), records.write("first", self.a):
            (self.a / fixture_adr("first")).write_text("first")
        self.assertEqual(git(self.a, "rev-parse", records.REF), git(self.origin, "rev-parse", records.BRANCH))
        self.assertEqual((self.a / fixture_adr("later")).read_text(), "later")
        self.assertEqual((self.a / fixture_adr("first")).read_text(), "first")

    def test_single_branch_checkout_also_advances_its_tracking_ref(self):
        git(self.a, "config", "remote.origin.fetch", "+refs/heads/main:refs/remotes/origin/main")
        with records.write("narrow", self.a):
            (self.a / fixture_adr("new")).write_text("new")
        self.assertEqual(git(self.a, "rev-parse", records.REF), git(self.origin, "rev-parse", records.BRANCH))
        self.assertEqual((self.a / fixture_adr("new")).read_text(), "new")

    def test_a_checkout_reads_records_through_its_links(self):
        self.assertTrue((self.a / "docs/tasks").is_symlink())
        self.assertEqual([r["id"] for r in task_index.load(self.a)], ["FIX.1", "FIX.2"])
        self.assertEqual(git(self.a, "status", "--porcelain"), "")
        self.assertTrue((self.a / "TODO.md").is_file())
        self.assertNotIn("docs/tasks", git(self.a, "ls-tree", "-r", "--name-only", "origin/main"))

    def test_a_write_is_pushed_at_once_and_another_checkout_reads_it(self):
        with records.write("FIX.1 stage", self.a):
            row = next(r for r in task_index.load(self.a) if r["id"] == "FIX.1")
            task_index.set_stage(self.a, row, "gate", note="waits")
        self.assertIn('stage: "handed-over"', self.on_branch("docs/tasks/backlog/fixes/FIX.1.md"))
        self.assertEqual(git(self.a / ".records", "status", "--porcelain"), "")
        records.sync(self.b)
        self.assertEqual(next(r for r in task_index.load(self.b) if r["id"] == "FIX.1")["stage"], "handed-over")
        self.assertEqual(git(self.a, "rev-parse", "origin/main"), git(self.b, "rev-parse", "origin/main"))

    def test_two_writers_of_different_tickets_both_land(self):
        with records.write("a", self.a):
            (self.a / "docs/tasks/backlog/fixes/FIX.1.md").write_text(record("FIX.1", status="blocked"))
        with records.write("b", self.b):
            self.assertIn('"blocked"', (self.b / "docs/tasks/backlog/fixes/FIX.1.md").read_text())
            (self.b / "docs/tasks/backlog/fixes/FIX.2.md").write_text(record("FIX.2", status="parked"))
        self.assertIn('"blocked"', self.on_branch("docs/tasks/backlog/fixes/FIX.1.md"))
        self.assertIn('"parked"', self.on_branch("docs/tasks/backlog/fixes/FIX.2.md"))

    def test_a_writer_behind_the_branch_merges_its_change_into_the_newer_record(self):
        stale = self.a / ".records"
        with records.write("b appends", self.b):
            (self.b / "docs/tasks/backlog/fixes/FIX.1.md").write_text(record("FIX.1", body="b's block\n"))
        path = stale / "docs/tasks/backlog/fixes/FIX.1.md"
        path.write_text(record("FIX.1", status="needs-verification", body="a's block\n"))
        records.commit(self.a, ["docs/tasks/backlog/fixes/FIX.1.md"], "a appends")
        text = self.on_branch("docs/tasks/backlog/fixes/FIX.1.md")
        self.assertIn("b's block", text)
        self.assertIn("a's block", text)
        self.assertIn('status: "needs-verification"', text)

    def test_the_same_lines_changed_twice_are_refused_never_lost(self):
        with records.write("b", self.b):
            (self.b / "docs/adr/0001-x.md").write_text("# 0001 b\n")
        (self.a / ".records/docs/adr/0001-x.md").write_text("# 0001 a\n")
        with self.assertRaises(records.Conflict):
            records.commit(self.a, ["docs/adr/0001-x.md"], "a")
        self.assertEqual(self.on_branch("docs/adr/0001-x.md"), "# 0001 b")
        self.assertEqual(self.kept("docs/adr/0001-x.md"), ["# 0001 a\n"])
        self.assertEqual((self.a / ".records/docs/adr/0001-x.md").read_text(), "# 0001 b\n")
        self.assertEqual(git(self.a / ".records", "status", "--porcelain"), "")
        with records.write("a again", self.a):
            (self.a / "docs/tasks/backlog/fixes/FIX.2.md").write_text(record("FIX.2", status="parked"))
        self.assertIn('"parked"', self.on_branch("docs/tasks/backlog/fixes/FIX.2.md"))

    def test_a_sync_over_an_unpublished_edit_never_leaves_the_copy_half_merged(self):
        with records.write("b", self.b):
            (self.b / "docs/adr/0001-x.md").write_text("# 0001 b\n")
            path = self.b / "docs/tasks/backlog/fixes/FIX.1.md"
            path.write_text(path.read_text().replace('priority: "P2"', 'priority: "P1"'))
        (self.a / ".records/docs/adr/0001-x.md").write_text("# 0001 a\n")
        mine = self.a / ".records/docs/tasks/backlog/fixes/FIX.1.md"
        mine.write_text(mine.read_text().replace('area: "x"', 'area: "y"'))
        records.sync(self.a)
        copy = self.a / ".records"
        self.assertEqual(git(copy, "rev-parse", "HEAD"), git(copy, "rev-parse", records.REF))
        self.assertEqual(git(copy, "status", "--porcelain"), "M docs/tasks/backlog/fixes/FIX.1.md")
        self.assertIn('priority: "P1"', mine.read_text())
        self.assertIn('area: "y"', mine.read_text())
        self.assertNotIn("<<<<<<<", (copy / "docs/adr/0001-x.md").read_text())
        self.assertEqual(self.kept("docs/adr/0001-x.md"), ["# 0001 a\n"])
        self.assertEqual(git(self.a, "stash", "list"), "")
        records.commit(self.a, ["docs/tasks/backlog/fixes/FIX.1.md"], "a")
        self.assertIn('area: "y"', self.on_branch("docs/tasks/backlog/fixes/FIX.1.md"))

    def test_a_ref_moved_by_another_checkout_during_a_sync_loses_no_change(self):
        path = "docs/tasks/backlog/fixes/FIX.1.md"
        with records.write("b1", self.b):
            file = self.b / path
            file.write_text(file.read_text().replace('priority: "P2"', 'priority: "P1"'))
        mine = self.a / ".records" / path
        mine.write_text(mine.read_text().replace('area: "x"', 'area: "y"'))
        real, moved = records.merge3, []

        def racing(*args, **kwargs):
            merged = real(*args, **kwargs)
            if not moved:
                moved.append(1)
                with records.write("b2", self.b):
                    row = next(r for r in task_index.load(self.b) if r["id"] == "FIX.1")
                    task_index.set_stage(self.b, row, "gate", note="b")
                records.fetch(self.a)
            return merged
        records.merge3 = racing
        try:
            with contextlib.redirect_stderr(io.StringIO()):
                records.sync(self.a)
        finally:
            records.merge3 = real
        records.commit(self.a, [path], "a")
        text = self.on_branch(path)
        self.assertIn('stage: "handed-over"', text)
        self.assertIn('priority: "P1"', text)
        self.assertIn('area: "y"', text)

    def test_a_second_refused_edit_keeps_the_first_kept_text(self):
        for side in ("b", "c"):
            with records.write(side, self.b):
                (self.b / "docs/adr/0001-x.md").write_text(f"# 0001 {side}\n")
            (self.a / ".records/docs/adr/0001-x.md").write_text(f"# 0001 a{side}\n")
            with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(records.Conflict):
                records.commit(self.a, ["docs/adr/0001-x.md"], "a")
        self.assertEqual(self.kept("docs/adr/0001-x.md"), ["# 0001 ab\n", "# 0001 ac\n"])

    def test_kept_texts_sort_in_the_order_they_were_kept_across_a_second(self):
        second = 1_900_000_000 * 1_000_000_000
        with patch.object(records.time, "time_ns", side_effect=[second + 300_000_000, second + 1_000_000_000 + 1_000]):
            for text in (b"first", b"later"):
                records.keep_aside(self.a, "docs/adr/0001-x.md", text)
        self.assertEqual(self.kept("docs/adr/0001-x.md"), ["first", "later"])

    def test_a_sync_killed_while_the_copy_moves_keeps_the_edits(self):
        path = "docs/tasks/backlog/fixes/FIX.1.md"
        with records.write("b", self.b):
            (self.b / "docs/tasks/backlog/fixes/FIX.2.md").write_text(record("FIX.2", status="parked"))
        mine = self.a / ".records" / path
        mine.write_text(mine.read_text().replace('area: "x"', 'area: "y"'))
        real = records.git

        def killed(cwd, *args, **kwargs):
            if args[:1] == ("merge",):
                raise KeyboardInterrupt
            return real(cwd, *args, **kwargs)
        records.git = killed
        try:
            with self.assertRaises(KeyboardInterrupt):
                records.sync(self.a)
        finally:
            records.git = real
        saved = list((self.a / records.KEPT).glob(f"in-sync-*/{path}.*"))
        self.assertEqual(len(saved), 1)
        self.assertIn('area: "y"', saved[0].read_text())

    def test_a_folder_left_by_a_killed_sync_is_said_to_every_reader(self):
        self.assertEqual(records.leftovers(self.a), [])
        left = self.a / records.KEPT / "in-sync-1-2"
        records.keep_aside(self.a, "docs/tasks/backlog/fixes/FIX.1.md", b"mine", left)
        self.assertEqual(records.leftovers(self.a), [left])
        said = io.StringIO()
        with contextlib.redirect_stderr(said):
            records.fresh(self.a)
        self.assertIn(str(left), said.getvalue())
        shown = io.StringIO()
        with contextlib.redirect_stdout(shown), contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(records.main(["--root", str(self.a), "status"]), 0)
        self.assertIn(str(left), shown.getvalue())
        with records.locked(self.a):
            self.assertEqual(records.leftovers(self.a), [], "a sync holding the lock may be using its folder")
        shutil.rmtree(left)
        self.assertEqual(records.leftovers(self.a), [])

    def test_a_report_on_a_code_tip_finds_its_ticket_on_the_records_branch(self):
        import status_reports
        tip = git(self.a, "rev-parse", "HEAD")
        self.assertEqual(git(self.a, "ls-tree", "-r", "--name-only", tip, "docs"), "", "the code tip carries no record")
        fields = dict(topic="t", tickets="FIX.1", change="c", effect="e", remaining="r", sha=tip)
        with patch.object(status_reports.status_store, "append", return_value={"id": "x"}) as append, \
                patch.object(status_reports.status_store, "place", return_value={}), contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(status_reports.publish(self.a, fields, []), 0)
            self.assertEqual(append.call_args.args[1]["tickets"], ["FIX.1"])
            with self.assertRaisesRegex(ValueError, "FIX.9"):
                status_reports.publish(self.a, dict(fields, tickets="FIX.1,FIX.9"), [])
        self.assertEqual(append.call_count, 1)

    def test_a_merge_of_a_main_that_still_holds_records_moves_them_to_the_branch(self):
        git(self.a, "checkout", "-q", "-b", "old", self.main_sha)
        (self.a / "docs/tasks/backlog/fixes/FIX.1.md").write_text(record("FIX.1", status="parked"))
        (self.a / "docs/tasks/backlog/fixes/FIX.3.md").write_text(record("FIX.3"))
        git(self.a, "add", "docs")
        git(self.a, "commit", "-qm", "records changed on the old main")
        git(self.a, "checkout", "-q", "main")
        for name in records.LINKS:
            path = self.a / name
            if path.is_dir() and not path.is_symlink():
                shutil.rmtree(path)
        records.ensure(self.a)
        merged = subprocess.run(["git", "-C", str(self.a), "merge", "-q", "--no-edit", "old"], capture_output=True,
                                env={**os.environ, **ENV})
        self.assertNotEqual(merged.returncode, 0)
        dropped = records.absorb(self.a, "old")
        self.assertIn("docs/tasks/backlog/fixes/FIX.3.md", dropped)
        self.assertEqual(git(self.a, "ls-files", "--", *records.LINKS), "")
        self.assertEqual(git(self.a, "diff", "--name-only", "--diff-filter=U"), "")
        self.assertTrue((self.a / "docs/tasks").is_symlink())
        self.assertIn('"parked"', self.on_branch("docs/tasks/backlog/fixes/FIX.1.md"))
        self.assertIn("FIX.3", self.on_branch("docs/tasks/backlog/fixes/FIX.3.md"))
        git(self.a, "commit", "-q", "--no-edit")
        self.assertEqual(git(self.a, "ls-tree", "-r", "--name-only", "HEAD", "--", "docs"), "")

    def old_branch(self, change) -> None:
        git(self.a, "checkout", "-q", "-b", "old", self.main_sha)
        change()
        git(self.a, "add", "-A", "docs/tasks", "TODO.md")
        git(self.a, "commit", "-qm", "ticket work on a branch made before the cutover")

    def carried(self) -> None:
        with contextlib.redirect_stderr(io.StringIO()) as said:
            records.carry_branch(self.a, "origin/main")
        self.said = said.getvalue()
        self.assertEqual(git(self.a, "ls-tree", "-r", "--name-only", "HEAD", "--", *records.LINKS), "")
        self.assertTrue((self.a / "docs/tasks").is_symlink())
        merged = subprocess.run(["git", "-C", str(self.a), "merge", "-q", "--no-edit", "origin/main"],
                                capture_output=True, text=True, env={**os.environ, **ENV})
        self.assertEqual(merged.returncode, 0, merged.stdout + merged.stderr)
        self.assertEqual(git(self.a, "ls-tree", "-r", "--name-only", "HEAD", "--", *records.LINKS), "")

    def test_an_old_branch_editing_a_record_carries_it_to_the_records_branch(self):
        path = "docs/tasks/backlog/fixes/FIX.1.md"
        with records.write("b", self.b):
            row = next(r for r in task_index.load(self.b) if r["id"] == "FIX.1")
            task_index.set_stage(self.b, row, "gate")
        self.old_branch(lambda: (self.a / path).write_text((self.a / path).read_text() + "branch note\n"))
        self.carried()
        text = self.on_branch(path)
        self.assertIn("branch note", text)
        self.assertIn('stage: "handed-over"', text)

    def test_an_old_branch_adding_a_ticket_carries_it_to_the_records_branch(self):
        def add():
            (self.a / "docs/tasks/backlog/fixes/FIX.3.md").write_text(record("FIX.3"))
            (self.a / "TODO.md").write_text("a view, never carried\n")
        self.old_branch(add)
        (self.a / "docs/tasks/backlog/fixes/FIX.4.md").write_text(record("FIX.4"))
        (self.a / "docs/tasks/pipeline.md").write_text("a view\n")
        self.carried()
        self.assertEqual(self.kept("docs/tasks/backlog/fixes/FIX.4.md"), [record("FIX.4")])
        self.assertEqual(self.kept("docs/tasks/pipeline.md"), [])
        self.assertNotIn("pipeline.md", self.said)
        self.assertIn('id: "FIX.3"', self.on_branch("docs/tasks/backlog/fixes/FIX.3.md"))
        self.assertNotIn("a view", git(self.a, "show", f"{records.REF}:TODO.md") if "TODO.md" in git(
            self.a, "ls-tree", "--name-only", records.REF) else "")

    def test_a_field_an_old_branch_and_the_records_branch_both_changed_is_told(self):
        path = "docs/tasks/backlog/fixes/FIX.1.md"
        with records.write("b", self.b):
            file = self.b / path
            file.write_text(file.read_text().replace('priority: "P2"', 'priority: "P3"'))
        self.old_branch(lambda: (self.a / path).write_text(
            (self.a / path).read_text().replace('priority: "P2"', 'priority: "P1"')))
        self.carried()
        self.assertIn('priority: "P1"', self.on_branch(path))
        self.assertIn("priority: both changed it", self.said)
        self.assertIn("priority: both changed it", git(self.a, "log", "-1", "--format=%B", records.REF))

    def test_one_field_changed_on_both_sides_is_settled_by_the_rule_and_told(self):
        path = "docs/tasks/backlog/fixes/FIX.1.md"
        with records.write("b", self.b):
            row = next(r for r in task_index.load(self.b) if r["id"] == "FIX.1")
            task_index.set_stage(self.b, row, "review")
            file = self.b / path
            file.write_text(file.read_text().replace('priority: "P2"', 'priority: "P1"'))
        mine = self.a / ".records" / path
        text = mine.read_text().replace('priority: "P2"', 'priority: "P3"').replace('area: "x"', 'area: "z"')
        mine.write_text(text.replace('owner: "unassigned"\n', 'owner: "unassigned"\nstage: "gate"\n'))
        records.commit(self.a, [path], "a")
        merged = self.on_branch(path)
        self.assertIn('stage: "gate"', merged)
        self.assertIn('priority: "P3"', merged)
        self.assertIn('area: "z"', merged)
        told = git(self.a, "log", "-1", "--format=%B", records.REF)
        self.assertIn("priority: both changed it", told)
        self.assertIn("stage: both changed it", told)

    def test_ticket_body_keeps_literal_markers_and_refuses_incomplete_or_failed_merges(self):
        literal = "<" * records.MARKS + " records\n"
        merged = records.merge_body("base\n", literal + "mine\n", "theirs\n")
        self.assertEqual(merged, "theirs\n" + literal + "mine\n")
        for code, text in ((-9, ""), (255, ""), (1, ""), (1, literal + "truncated")):
            result = subprocess.CompletedProcess([], code, stdout=text, stderr="broken")
            with self.subTest(code=code, text=text), patch.object(subprocess, "run", return_value=result), self.assertRaises(records.Conflict):
                records.merge_body("base", "mine", "theirs")

    def test_binary_body_merge_keeps_the_unpublished_ticket(self):
        path = "docs/tasks/backlog/fixes/FIX.1.md"
        with records.write("other", self.b):
            (self.b / path).write_text(record("FIX.1", body="other\n"))
        mine = record("FIX.1", body="mine\x00\n")
        (self.a / path).write_text(mine)
        with self.assertRaises(records.Conflict):
            records.commit(self.a, [path], "broken")
        self.assertEqual(self.kept(path), [mine])
        self.assertEqual(self.on_branch(path), record("FIX.1", body="other\n").strip())

    def test_a_body_with_a_heading_rule_merges_both_sides(self):
        base, mine, theirs = (record("FIX.1") + f"Title\n=======\n\nline{end}\n" for end in ("", " mine", " theirs"))
        merged = records.merge_ticket(base, mine, theirs, [])
        self.assertIn("line theirs", merged)
        self.assertIn("line mine", merged)
        self.assertNotIn("<<<", merged)

    def test_status_never_moves_back_on_a_merge(self):
        path = "docs/tasks/backlog/fixes/FIX.1.md"
        with records.write("b", self.b):
            (self.b / path).write_text(record("FIX.1", status="done"))
        (self.a / ".records" / path).write_text(record("FIX.1", status="parked"))
        said = io.StringIO()
        with contextlib.redirect_stderr(said):
            records.commit(self.a, [path], "a")
        self.assertIn('status: "done"', self.on_branch(path))
        self.assertIn("status: both changed it", said.getvalue())

    def test_parallel_writers_in_threads_all_land(self):
        done = []

        def stamp(where: Path, ident: str):
            with records.write(ident, where):
                path = where / f"docs/tasks/backlog/fixes/{ident}.md"
                path.write_text(path.read_text().replace('"open"', '"parked"'))
            done.append(ident)
        threads = [threading.Thread(target=stamp, args=(self.a, "FIX.1")),
                   threading.Thread(target=stamp, args=(self.b, "FIX.2"))]
        for thread in threads:
            thread.start()
        for thread in threads:
            thread.join()
        self.assertEqual(sorted(done), ["FIX.1", "FIX.2"])
        for ident in ("FIX.1", "FIX.2"):
            self.assertIn('"parked"', self.on_branch(f"docs/tasks/backlog/fixes/{ident}.md"))

    def test_rollback_restores_preexisting_changes_even_when_they_disappear_from_status(self):
        copy = records.copy_of(self.a)
        edited = copy / "docs/adr/0001-x.md"
        removed = copy / "docs/tasks/backlog/fixes/FIX.1.md"
        loose = copy / fixture_adr("draft")
        untouched = copy / "docs/tasks/backlog/fixes/FIX.2.md"
        original, deleted = edited.read_bytes(), removed.read_bytes()
        edited.write_bytes(b"draft\r\n")
        removed.unlink()
        loose.write_bytes(b"")
        for whole in (False, True):
            with (self.subTest(whole=whole), patch.object(records, "publish", side_effect=RuntimeError("publish")),
                  self.assertRaisesRegex(RuntimeError, "publish" if whole else "interrupted"), records.write("broken", self.a, whole=whole)):
                edited.write_bytes(original if whole else b"changed")
                removed.write_bytes(deleted)
                loose.unlink()
                untouched.unlink()
                (copy / fixture_adr("new")).write_text("new")
                if not whole:
                    raise RuntimeError("interrupted")
            self.assertEqual(edited.read_bytes(), b"draft\r\n")
            self.assertFalse(removed.exists())
            self.assertEqual(loose.read_bytes(), b"")
            self.assertTrue(untouched.exists())
            self.assertFalse((copy / fixture_adr("new")).exists())

    def test_a_failed_write_publishes_nothing_and_puts_the_record_back(self):
        path = self.a / "docs/tasks/backlog/fixes/FIX.1.md"
        before = path.read_text()
        with self.assertRaises(RuntimeError):
            with records.write("broken", self.a):
                path.write_text("half")
                raise RuntimeError("tool failed")
        self.assertEqual(path.read_text(), before)
        self.assertEqual(self.on_branch("docs/tasks/backlog/fixes/FIX.1.md") + "\n", before)

    def test_a_records_write_never_touches_the_landing_lock(self):
        common = Path(git(self.a, "rev-parse", "--path-format=absolute", "--git-common-dir"))
        (common / "landing-lock").mkdir()
        (common / "landing-lock/owner").write_text("a bake package\n")
        with open(common / "landing-queue.lock", "w") as queue:
            fcntl.flock(queue, fcntl.LOCK_EX)
            with records.write("while a bake holds the landing", self.a):
                (self.a / "docs/tasks/backlog/fixes/FIX.2.md").write_text(record("FIX.2", status="blocked"))
        self.assertIn('"blocked"', self.on_branch("docs/tasks/backlog/fixes/FIX.2.md"))
        self.assertEqual((common / "landing-lock/owner").read_text(), "a bake package\n")
        source = (ROOT / "tools/records.py").read_text()
        self.assertNotIn("landing-lock", source)
        self.assertNotIn("landing-queue", source)

    def test_a_landed_fixes_trailer_moves_its_ticket_on_the_records_branch(self):
        base = git(self.a, "rev-parse", "HEAD")
        (self.a / "code.txt").write_text("fixed\n")
        git(self.a, "commit", "-qam", "the fix\n\nFixes: FIX.2")
        git(self.a, "push", "-q", "origin", "HEAD:main")
        self.assertEqual(land_stages.main([f"--base={base}", f"--root={self.a}"]), 0)
        text = self.on_branch("docs/tasks/backlog/fixes/FIX.2.md")
        self.assertIn('status: "needs-verification"', text)
        self.assertIn('stage: "live"', text)
        self.assertIn(f'landed: "{git(self.a, "rev-parse", "HEAD")[:12]}', text)
        self.assertNotIn("docs/tasks", git(self.a, "ls-tree", "-r", "--name-only", "origin/main"))

    def test_a_request_camera_of_any_kind_stages_shots_and_nothing_closes_without_a_review(self):
        cam_body = '\n```json\n{"picture": {"camera": {"position": [1, 2, 3], "fov_degrees": 40}}}\n```\n'
        with records.write("camera fixtures", self.a):
            (self.a / "docs/tasks/backlog/fixes/FIX.1.md").write_text(record("FIX.1", status="open").replace('owner: "unassigned"', 'owner: "unassigned"\nstage: "in-progress"') + cam_body)
            (self.a / "docs/tasks/backlog/fixes/FIX.2.md").write_text(record("FIX.2", status="open").replace('owner: "unassigned"', 'owner: "unassigned"\nstage: "in-progress"'))
            (self.a / "docs/tasks/backlog/features").mkdir(parents=True, exist_ok=True)
            feat = record("FEAT.9", status="open").replace('kind: "fix"', 'kind: "feature"') + cam_body
            (self.a / "docs/tasks/backlog/features/FEAT.9.md").write_text(feat)
        self.assertTrue(request_cameras.of_blocks(cam_body, "FIX.1"))
        self.assertFalse(request_cameras.of_blocks("no camera here", "FIX.1"))
        base = git(self.a, "rev-parse", "HEAD")
        (self.a / "code.txt").write_text("camera test\n")
        git(self.a, "commit", "-qam", "land all three\n\nFixes: FIX.1, FIX.2, FEAT.9")
        git(self.a, "push", "-q", "origin", "HEAD:main")
        self.assertEqual(land_stages.main([f"--base={base}", f"--root={self.a}"]), 0)
        fix1 = self.on_branch("docs/tasks/backlog/fixes/FIX.1.md")
        fix2 = self.on_branch("docs/tasks/backlog/fixes/FIX.2.md")
        feat9 = self.on_branch("docs/tasks/backlog/features/FEAT.9.md")
        self.assertIn('status: "needs-verification"', fix1)
        self.assertIn('stage: "shots"', fix1)
        self.assertIn('stage: "live"', fix2)
        self.assertIn('stage: "shots"', feat9)

    def test_mark_advances_open_tickets_to_baking_without_setting_landed(self):
        head_sha = git(self.a, "rev-parse", "HEAD")[:12]
        with records.write("stage fixture", self.a):
            task_index.set_stage(self.a, next(r for r in task_index.load(self.a) if r["id"] == "FIX.2"), "gate", branch="fix/2")
            row1 = next(r for r in task_index.load(self.a) if r["id"] == "FIX.1")
            task_index.set_landed(self.a, row1, f"{head_sha} 2026-12-18")
            task_index.set_stage(self.a, next(r for r in task_index.load(self.a) if r["id"] == "FIX.1"), "shots")
        base = git(self.a, "rev-parse", "HEAD")
        git(self.a, "commit", "-q", "--allow-empty", "-m", "pkg\n\nFixes: FIX.1, FIX.2")
        self.assertEqual(
            land_stages.main(["mark", f"--base={base}", "--stage=baking", "--note=package p1", f"--root={self.a}"]),
            0,
        )
        text2 = self.on_branch("docs/tasks/backlog/fixes/FIX.2.md")
        self.assertIn('stage: "baking"', text2)
        self.assertIn('stage_note: "package p1"', text2)
        self.assertIn('status: "open"', text2)
        self.assertNotIn("landed:", text2)
        text1 = self.on_branch("docs/tasks/backlog/fixes/FIX.1.md")
        self.assertIn('stage: "shots"', text1)

    def test_a_trailer_naming_an_unknown_ticket_is_named(self):
        base = git(self.a, "rev-parse", "HEAD")
        git(self.a, "commit", "-q", "--allow-empty", "-m", "x\n\nFixes: FIX.2, FIX.99")
        self.assertEqual(land_stages.unknown(self.a, base), ["FIX.99"])
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(land_stages.main(["unknown", f"--base={base}", f"--root={self.a}"]), 1)
        git(self.a, "remote", "set-url", "origin", str(self.base / "gone.git"))
        git(self.a, "update-ref", "-d", f"refs/remotes/{records.REF}")
        with contextlib.redirect_stderr(io.StringIO()) as said:
            self.assertEqual(land_stages.main(["unknown", f"--base={base}", f"--root={self.a}"]), 2)
        self.assertIn("could not be read", said.getvalue())

    def test_seed_catches_up_main_and_keeps_the_branch_own_changes(self):
        with records.write("branch side", self.a):
            (self.a / "docs/tasks/backlog/fixes/FIX.2.md").write_text(record("FIX.2", status="parked"))
        old = self.base / "old"
        git(self.base, "clone", "-q", str(self.origin), str(old))
        git(old, "checkout", "-q", self.main_sha)
        (old / "docs/tasks/backlog/fixes/FIX.1.md").write_text(record("FIX.1", status="blocked"))
        git(old, "commit", "-qam", "a records-only landing on main before the cutover")
        records.seed(old, "HEAD")
        git(self.a, "fetch", "-q", "origin")
        self.assertIn('"blocked"', self.on_branch("docs/tasks/backlog/fixes/FIX.1.md"))
        self.assertIn('"parked"', self.on_branch("docs/tasks/backlog/fixes/FIX.2.md"))

    def test_seed_refuses_a_main_without_records(self):
        with self.assertRaises(records.RecordsError):
            records.seed(self.a, "origin/main")

    def test_hand_edits_outside_the_record_paths_are_refused(self):
        with self.assertRaises(records.RecordsError):
            records.commit(self.a, ["code.txt"], "no")


if __name__ == "__main__":
    unittest.main()
