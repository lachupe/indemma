"""Compact task views: unfiltered `list`, cut titles and the short generated TODO.md."""
from pathlib import Path
import contextlib
import datetime
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import traceback
import unittest

from tests.status_support import copy_status_tools, status_env

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import records
import task_index
import ticket_ids


def row(ident, priority="P1", status="open", title="A title", kind="fix"):
    return {"id": ident, "legacy_id": ident, "priority": priority, "status": status, "kind": kind,
            "title": f"{ident} — {title}", "path": f"docs/tasks/backlog/fixes/{ident}.md"}


class CompactListTest(unittest.TestCase):
    def test_p0_first_then_open_p1_and_counts(self):
        rows = [row("FIX.1", "P1"), row("FIX.2", "P0", "needs-verification"), row("FIX.3", "P2"),
                row("FIX.4", "P1", "done"), row("FIX.5", "P1", "needs-review")]
        lines = task_index.compact_list(rows).splitlines()
        self.assertTrue(lines[0].startswith("FIX.2\tP0"))
        self.assertTrue(lines[1].startswith("FIX.1\tP1\topen"))
        text = "\n".join(lines)
        self.assertNotIn("FIX.3\t", text)
        self.assertNotIn("FIX.4\t", text)
        self.assertIn("2 P0/open-P1 of 5 records", text)
        self.assertIn("P2 open 1", text)

    def test_covered_p1_listed_apart(self):
        covered = dict(row("FIX.7"), covered_by="FIX.794")
        rows = [row("FIX.1"), covered, row("FIX.3", "P2")]
        text = task_index.compact_list(rows)
        self.assertNotIn("FIX.7\t", text)
        self.assertIn("1 open P1 covered by root tickets: FIX.794 FIX.7", text)
        self.assertIn("1 P0/open-P1 of 3 records; 1 other active", text)

    def test_limit_adds_a_pointer(self):
        rows = [row(f"FIX.{n}") for n in range(1, 8)]
        lines = task_index.compact_list(rows, limit=3).splitlines()
        self.assertEqual(sum(1 for line in lines if line.startswith("FIX.")), 3)
        self.assertIn("4 more", "\n".join(lines))

    def test_short_title_drops_repeats_and_cuts(self):
        self.assertEqual(task_index.short_title(row("MAPEDIT.9", title="— — Pass")), "Pass")
        self.assertEqual(task_index.short_title(row("FIX.1", title="x" * 300)), "x" * 99 + "…")


class AssignedCategoryTest(unittest.TestCase):
    def row(self, ident="FIX.1", status="open", **fields):
        return {"id": ident, "priority": "P2", "status": status, "kind": "fix", "title": "x", **fields}

    def test_open_with_a_track_is_assigned_while_done_and_set_aside_keep_their_state(self):
        self.assertEqual(task_index.category(self.row()), "open")
        self.assertEqual(task_index.category(self.row(track="House kit")), "assigned")
        self.assertEqual(task_index.category(self.row(owner="House kit")), "assigned")
        self.assertEqual(task_index.category(self.row(assignment={"name": "Bugfixing"})), "assigned")
        self.assertEqual(task_index.category(self.row(track="unassigned")), "open")
        for status in ("done", "superseded", "blocked", "needs-decision", "needs-verification", "needs-review", "parked"):
            self.assertEqual(task_index.category(self.row(status=status, track="House kit")), status)
        self.assertEqual(task_index.category(self.row(stage="in-progress", track="House kit")), "open")

    def test_track_precedence_and_goal_tables(self):
        row = self.row(owner="House kit")
        self.assertEqual(task_index.assigned_track(row), "House kit")
        self.assertEqual(task_index.assigned_track({**row, "track": "Bugfixing"}, {"FIX.1": "House kit"}), "Bugfixing")
        self.assertEqual(task_index.assigned_track(self.row(owner="unassigned"), {"FIX.1": "Performance track"}), "Performance track")
        goals = "| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 1 | **Performance track** | PERF.1-2 | team |\n"
        self.assertEqual(task_index.table_track_map(goals), {"PERF.1": "Performance track", "PERF.2": "Performance track"})

    def test_track_map_reads_goals_bake_and_task_fields(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "docs/plan").mkdir(parents=True)
            (root / "docs/plan/goals.md").write_text("| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 1 | **Stabilize** | FIX.1 | x |\n")
            (root / "docs/plan/bake-track.md").write_text("FIX.2 FIX.3")
            rows = [self.row("FIX.2"), self.row("FIX.4", owner="Caves"),
                    self.row("FIX.5", track="Bugfixing")]
            self.assertEqual(task_index.track_map_for(root, rows),
                             {"FIX.1": "Stabilize", "FIX.2": "bake track", "FIX.3": "bake track",
                              "FIX.4": "Caves", "FIX.5": "Bugfixing"})

    def test_list_status_filter_uses_the_derived_category(self):
        import argparse
        ns = lambda **k: argparse.Namespace(**{"kind": None, "status": None, "priority": None, "title": None, **k})
        assigned = self.row(track="House kit")
        unassigned = self.row("FIX.2")
        self.assertTrue(task_index.matches(assigned, ns(status="assigned")))
        self.assertFalse(task_index.matches(assigned, ns(status="open")))
        self.assertTrue(task_index.matches(unassigned, ns(status="open")))
        self.assertFalse(task_index.matches(unassigned, ns(status="assigned")))


class HiddenListTest(unittest.TestCase):
    TODAY = datetime.date(2026, 12, 21)

    def test_only_tickets_closed_longer_than_the_limit_are_listed(self):
        at_limit = self.TODAY - datetime.timedelta(days=task_index.HIDE_AFTER_DAYS)
        past_limit = at_limit - datetime.timedelta(days=1)
        rows = [dict(row("FIX.1", status="done"), closed=past_limit.isoformat()),
                dict(row("FIX.2", status="superseded"), closed="2026-10-01"),
                dict(row("FIX.3", status="done"), closed=at_limit.isoformat()),
                row("FIX.4", status="done"),
                dict(row("FIX.5", status="done"), closed="long ago"),
                *(dict(row(f"FIX.{n}", status=status), closed="2026-10-01")
                  for n, status in enumerate(sorted(task_index.STATUSES - task_index.FINAL), 6))]
        listed = [line for line in task_index.hidden_list(rows, self.TODAY).splitlines() if not line.startswith("#")]
        self.assertEqual(listed, ["/.records/docs/tasks/backlog/fixes/FIX.1.md", "/.records/docs/tasks/backlog/fixes/FIX.2.md"])


class TitleFilterTest(unittest.TestCase):
    def test_title_is_a_case_insensitive_substring(self):
        import argparse
        ns = lambda **k: argparse.Namespace(**{"kind": None, "status": None, "priority": None, "title": None, **k})
        r = row("FIX.1", title="Mountain Pass")
        self.assertTrue(task_index.matches(r, ns(title="mountain")))
        self.assertTrue(task_index.matches(r, ns(title="N PA")))
        self.assertFalse(task_index.matches(r, ns(title="river")))
        self.assertFalse(task_index.matches(r, ns(title="pass", kind="mapedit")))
        self.assertTrue(task_index.matches(r, ns(title="pass", kind="fix")))

    def test_cli_title_alone_filters_instead_of_the_compact_list(self):
        with tempfile.TemporaryDirectory() as tmp:
            scratch = Scratch(tmp)
            self.assertEqual(scratch.tool(scratch.seed, "list", "--title=zzz-no-such-title-zzz").stdout, "")
            lines = scratch.tool(scratch.seed, "list", "--title=FIRST").stdout.splitlines()
        self.assertIn("FIX.1", [line.split("\t")[0] for line in lines])


class AllocatorTest(unittest.TestCase):
    def test_local_only(self):
        rows = [row("FIX.3"), row("FIX.10"), row("FEAT.99"), row("FIX.2-menu")]
        self.assertEqual(task_index.next_number("FIX", rows, remote=False), 11)
        self.assertEqual(task_index.next_number("MAPEDIT", rows, remote=False), 1)

    def test_origin_main_records_count(self):
        import tempfile
        def git(cwd, *a):
            subprocess.run(["git", *a], cwd=cwd, check=True, capture_output=True)
        with tempfile.TemporaryDirectory() as tmp:
            origin, work = Path(tmp, "origin"), Path(tmp, "work")
            origin.mkdir()
            git(origin, "init", "-q", "-b", "main")
            git(origin, "config", "user.email", "t@t")
            git(origin, "config", "user.name", "t")
            (origin / "docs/tasks/backlog/fixes").mkdir(parents=True)
            (origin / "docs/tasks/backlog/fixes/FIX.40.md").write_text("x")
            git(origin, "add", ".")
            git(origin, "commit", "-qm", "x")
            git(tmp, "clone", "-q", str(origin), str(work))
            rows = [row("FIX.5")]
            self.assertEqual(task_index.next_number("FIX", rows, work), 41)
            self.assertEqual(task_index.next_number("FIX", rows, work, remote=False), 6)
            self.assertEqual(task_index.next_number("FIX", [row("FIX.50")], work), 51)
            # not a git repository: only the local records count
            self.assertEqual(task_index.next_number("FIX", rows, Path(tmp)), 6)


    def test_a_record_on_an_unlanded_remote_branch_counts(self):
        import tempfile
        def git(cwd, *a):
            subprocess.run(["git", *a], cwd=cwd, check=True, capture_output=True)
        with tempfile.TemporaryDirectory() as tmp:
            origin, work = Path(tmp, "origin"), Path(tmp, "work")
            origin.mkdir()
            git(origin, "init", "-q", "-b", "main")
            git(origin, "config", "user.email", "t@t")
            git(origin, "config", "user.name", "t")
            (origin / "docs/tasks/backlog/perf").mkdir(parents=True)
            (origin / "docs/tasks/backlog/perf/PERF.4.md").write_text("x")
            git(origin, "add", ".")
            git(origin, "commit", "-qm", "x")
            git(origin, "checkout", "-q", "-b", "side")
            (origin / "docs/tasks/backlog/perf/PERF.9.md").write_text("x")
            (origin / "docs/adr").mkdir(parents=True)
            (origin / "docs/adr" / f"{300:04d}-side.md").write_text("x")
            git(origin, "add", ".")
            git(origin, "commit", "-qm", "y")
            git(origin, "checkout", "-q", "main")
            git(tmp, "clone", "-q", str(origin), str(work))
            git(work, "fetch", "-q", "origin")  # clone fetches every branch into refs/remotes/origin/*
            self.assertEqual(task_index.next_number("PERF", [row("PERF.2")], work), 10)
            self.assertEqual(max(task_index.remote_numbers("ADR", work)), 300)

# --- AGT.1: the backlog as records only. Everything below runs in scratch repositories with a scratch bare origin;
# --- nothing here may push to the project's own origin.

def git(cwd, *args, check=True):
    return subprocess.run(["git", "-c", "user.email=t@t", "-c", "user.name=t", *args], cwd=cwd, check=check,
                          capture_output=True, text=True)


RECORD = """---
id: "{id}"
kind: "fix"
status: "{status}"
priority: "P2"
area: "fix"
renamed_from: {renamed}
owner: "{owner}"
---

# {id} — {title}
{body}"""


def write_record(clone, ident, title="A title", status="open", owner="unassigned", renamed="[]", body=""):
    path = Path(clone, f"docs/tasks/backlog/fixes/{ident}.md")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(RECORD.format(id=ident, title=title, status=status, owner=owner, renamed=renamed, body=body))
    return path


def write_new_record(clone, ident, title, status="open", body="", **fields):
    path = write_record(clone, ident, title, status=status, body=body, **fields)
    content = path.read_text().replace('area: "fix"', 'area: "fix"\nverification: {"visual": "Bridge is continuous"}\n'
                                       'topic_plan: "self"\nfast_check: "crossing fixture"\ndeep_check: "walk both ways"')
    path.write_text(content + "\n## Acceptance\n\n- Bridge is continuous\n\nCapture rooms: 123\n")
    return path


class Scratch:
    """A bare origin whose main carries the tools and whose records branch (tools/records.py) carries
    one record; the seed clone holds a records copy."""

    TOOLS = ("task_index.py", "status_store.py", "verification_routes.py", "request_cameras.py", "indemma_libs.py", "accept.py", "records.py", "adr_index.py",
             "move_paths.py", "ticket_rename.py")

    def __init__(self, tmp):
        self.tmp = Path(tmp)
        self.origin = self.tmp / "origin.git"
        git(self.tmp, "init", "-q", "--bare", "-b", "main", str(self.origin))
        seed = self.tmp / "seed"
        git(self.tmp, "clone", "-q", str(self.origin), str(seed))
        git(seed, "checkout", "-q", "-b", "main")
        (seed / "tools").mkdir()
        for name in self.TOOLS:
            shutil.copy(ROOT / "tools" / name, seed / "tools" / name)
        copy_status_tools(seed / "tools")
        shutil.copytree(ROOT / "tools/ticket_templates", seed / "tools/ticket_templates")
        for sub in ("fixes", "features", "mapedits"):
            (seed / "docs/tasks/backlog" / sub).mkdir(parents=True)
        shutil.copy(ROOT / ".gitignore", seed / ".gitignore")
        write_record(seed, "FIX.1", "First")
        git(seed, "add", "-f", ".")
        git(seed, "commit", "-qm", "seed with records")
        git(seed, "push", "-q", "origin", "main")
        self.records("seed", "--from=HEAD", root=seed)
        git(seed, "rm", "-rq", "--cached", "docs")
        shutil.rmtree(seed / "docs")
        git(seed, "commit", "-qm", "records leave main")
        git(seed, "push", "-q", "origin", "main")
        self.records("ensure", root=seed)
        self.seed = seed

    @staticmethod
    def records(*args, root):
        out, err = io.StringIO(), io.StringIO()
        old_env = os.environ.copy()
        os.environ.update(AUTHOR)
        try:
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                code = records.main([f"--root={root}", *args])
        finally:
            os.environ.clear()
            os.environ.update(old_env)
        done = subprocess.CompletedProcess([str(Path(root, "tools/records.py")), f"--root={root}", *args],
                                           code, out.getvalue(), err.getvalue())
        if code != 0:
            raise subprocess.CalledProcessError(code, done.args, done.stdout, done.stderr)
        return done

    def publish(self, *paths, root=None):
        """Hand-written records of `root` (the seed) published on the records branch."""
        self.records("commit", "-m", "records by hand", *paths, root=root or self.seed)

    def ledger_sha(self):
        return git(self.origin, "rev-parse", "refs/heads/ledger").stdout.strip()

    def reset(self, sha, *clones):
        git(self.origin, "update-ref", "refs/heads/ledger", sha)
        for ref in git(self.origin, "for-each-ref", "--format=%(refname)", "refs/tickets").stdout.splitlines():
            if ref:
                git(self.origin, "update-ref", "-d", ref)
        for clone in (self.seed, *clones):
            git(clone, "update-ref", "refs/remotes/origin/ledger", sha)
            git(clone / ".records", "reset", "-q", "--hard", sha)
            git(clone / ".records", "clean", "-qfd")

    def clone(self, name, branch):
        path = self.tmp / name
        git(self.tmp, "clone", "-q", str(self.origin), str(path))
        git(path, "checkout", "-q", "-b", branch)
        self.records("ensure", root=path)
        return path

    @staticmethod
    def tool(clone, *args, check=True):
        out, err = io.StringIO(), io.StringIO()
        root = Path(clone)
        old_root, old_backlog = task_index.ROOT, task_index.BACKLOG
        old_load_def, old_find_def = task_index.load.__defaults__, task_index.find.__defaults__
        old_argv, old_cwd = sys.argv, os.getcwd()
        old_env = os.environ.copy()
        os.environ.clear()
        os.environ.update(status_env(AUTHOR))
        task_index.ROOT = root
        task_index.BACKLOG = root / "docs/tasks/backlog"
        task_index.load.__defaults__ = (root, None)
        task_index.find.__defaults__ = (root,)
        sys.argv = [str(root / "tools/task_index.py"), *args]
        ticket_ids.SAID.clear()  # each command is a process of its own; here they share one
        os.chdir(clone)
        code = 0
        try:
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                task_index.main()
        except SystemExit as exc:
            if exc.code is None or exc.code == 0:
                code = 0
            elif isinstance(exc.code, int):
                code = exc.code
            else:
                err.write(str(exc.code))
                code = 1
        except Exception:
            traceback.print_exc(file=err)
            code = 1
        finally:
            os.chdir(old_cwd)
            sys.argv = old_argv
            task_index.ROOT, task_index.BACKLOG = old_root, old_backlog
            task_index.load.__defaults__, task_index.find.__defaults__ = old_load_def, old_find_def
            os.environ.clear()
            os.environ.update(old_env)
        done = subprocess.CompletedProcess([str(root / "tools/task_index.py"), *args],
                                           code, out.getvalue(), err.getvalue())
        if check and code != 0:
            raise subprocess.CalledProcessError(code, done.args, done.stdout, done.stderr)
        return done


AUTHOR = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}


class ReservationTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.scratch = Scratch(cls.tmp.name)
        cls.base_sha = cls.scratch.ledger_sha()

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def setUp(self):
        self.scratch.reset(self.base_sha)

    def new(self, clone, title):
        return Path(self.scratch.tool(clone, "new", "--kind=fix", f"--title={title}").stdout.strip())

    def test_two_clones_get_different_ids_and_both_land_on_the_records_branch(self):
        a, b = self.scratch.clone("a", "feat/a"), self.scratch.clone("b", "feat/b")
        pa, pb = self.new(a, "Alpha fix"), self.new(b, "Beta fix")
        self.assertNotEqual(pa.name, pb.name)
        self.assertEqual({pa.name, pb.name}, {"FIX.2.md", "FIX.3.md"})
        for clone in (a, b):
            self.assertEqual(git(clone, "status", "--short").stdout, "")
        self.scratch.records("sync", root=a)
        listed = self.scratch.tool(a, "list", "--kind=fix").stdout
        for ident in ("FIX.1", "FIX.2", "FIX.3"):
            self.assertIn(ident + "\t", listed)
        self.assertIn("Accounting: 3 records", (a / "TODO.md").read_text())
        self.assertEqual(self.scratch.tool(a, "check").returncode, 0)
        tracked = git(a, "ls-tree", "-r", "--name-only", "origin/ledger", "docs/tasks/backlog").stdout.split()
        self.assertEqual([t for t in tracked if not t.endswith(".md") or t.endswith("README.md")], [])

    def test_existing_reservation_moves_the_number_on(self):
        git(self.scratch.seed, "push", "-q", "origin", "HEAD:refs/tickets/FIX.6")
        clone = self.scratch.clone("c", "feat/c")
        self.assertEqual(self.new(clone, "After the ticket ref").name, "FIX.7.md")
        refs = git(clone, "ls-remote", "origin", "refs/tickets/*").stdout
        self.assertIn("refs/tickets/FIX.7", refs)

    def test_reserve_retries_after_losing_a_race(self):
        clone = self.scratch.clone("d", "feat/d")
        sys.path.insert(0, str(clone / "tools"))
        real = task_index.reserved_numbers
        calls = []
        def stale(prefix, root, remote="origin"):
            calls.append(1)
            if len(calls) == 1:
                git(self.scratch.seed, "push", "-q", "origin", "HEAD:refs/tickets/FIX.2")  # someone is first, unseen by us
                return []
            return real(prefix, root, remote)
        task_index.reserved_numbers = stale
        try:
            self.assertEqual(task_index.reserve("FIX", task_index.load(clone), clone), 3)
        finally:
            task_index.reserved_numbers = real

    def test_offline_refuses_and_writes_nothing(self):
        clone = self.scratch.clone("e", "feat/e")
        git(clone, "remote", "set-url", "origin", str(self.tmp.name) + "/nowhere.git")
        refused = self.scratch.tool(clone, "new", "--kind=fix", "--title=Offline thing", check=False)
        self.assertNotEqual(refused.returncode, 0)
        self.assertEqual(sorted(p.name for p in (clone / "docs/tasks/backlog/fixes").glob("FIX.*.md")), ["FIX.1.md"])


class CheckRulesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.scratch = Scratch(cls.tmp.name)
        cls.clone = cls.scratch.clone("k", "feat/k")
        cls.base_sha = cls.scratch.ledger_sha()

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def setUp(self):
        self.scratch.reset(self.base_sha, self.clone)
        moved = self.clone / "tools/moved_paths.json"
        if moved.exists():
            moved.unlink()

    def check(self, *args):
        return self.scratch.tool(self.clone, "check", *args, check=False)

    def test_mmapper_field_needs_url_branch_and_sha_and_no_other_line_names_an_mmapper_sha(self):
        url = "https://github.com/lachupe/MMapper.git"
        for ident, body, ok in (("FIX.2", f"\nMMapper: {url} db/info-sheet e5c546f6\n", True),
                                ("FIX.3", "\nMMapper: origin/foo abc1234\n", False),
                                ("FIX.4", f"\nMMapper: {url} db/info-sheet\n", False),
                                ("FIX.5", "\nMMapper claude/x 9416e02b\n", False),
                                ("FIX.6", f"\nMMapper: {url} claude/x 9416e02b\nsee also the MMapper commit 29f7c488\n", False),
                                ("FIX.7", "\nMMapper rework, FIX.12 and 20261030 are fine\n", True)):
            path = write_new_record(self.clone, ident, "Mapper", body=body)
            try:
                out = self.check()
            finally:
                path.unlink()
            if ok:
                self.assertEqual(out.returncode, 0, (ident, out.stderr))
            else:
                self.assertNotEqual(out.returncode, 0, ident)
                self.assertIn(f"{ident}.md", out.stderr)
                self.assertIn("MMapper", out.stderr)

    def test_new_records_cannot_opt_out_of_review(self):
        write_record(self.clone, "FIX.2", "Missing route")
        self.assertIn("new tickets require verification", self.check().stderr)
        path = write_new_record(self.scratch.seed, "FIX.3", "Registered")
        self.scratch.publish(path.relative_to(self.scratch.seed).as_posix())
        self.scratch.records("sync", root=self.clone)
        target = self.clone / path.relative_to(self.scratch.seed)
        target.write_text("\n".join(line for line in target.read_text().splitlines() if not line.startswith("verification:")))
        self.assertIn("FIX.3.md: new tickets require verification", self.check().stderr)

    def test_former_id_equal_to_a_live_id(self):
        write_new_record(self.clone, "FIX.2", "Second")
        write_new_record(self.clone, "FIX.3", "Third", renamed='["FIX.2"]')
        for args in (("--strict",), ()):
            out = self.check(*args)
            self.assertNotEqual(out.returncode, 0, args)
            self.assertIn("FIX.3.md", out.stderr)
        self.assertNotIn("FIX.2.md", out.stderr)

    def test_body_status_line_and_owner_on_a_finished_record(self):
        write_record(self.clone, "FIX.2", "Second", body="\nStatus: done\n")
        write_record(self.clone, "FIX.3", "Third", status="done", owner="session x")
        out = self.check("--strict")
        self.assertNotEqual(out.returncode, 0)
        self.assertIn("FIX.2.md", out.stderr)
        self.assertIn("Status:", out.stderr)
        self.assertIn("FIX.3.md", out.stderr)
        self.assertIn("owner", out.stderr)

    def test_old_records_are_grandfathered_unless_strict(self):
        write_record(self.scratch.seed, "FIX.2", "Old", body="\nStatus: done\n")
        self.scratch.publish("docs/tasks/backlog/fixes/FIX.2.md")
        self.scratch.records("sync", root=self.clone)
        self.assertEqual(self.check().returncode, 0)
        self.assertNotEqual(self.check("--strict").returncode, 0)

    def test_a_record_only_rewritten_by_a_folder_move_stays_grandfathered(self):
        write_record(self.scratch.seed, "FIX.2", "Old", status="done", owner="session x", body="\nsee src/map/a.gd\n")
        self.scratch.publish("docs/tasks/backlog/fixes/FIX.2.md")
        self.scratch.records("sync", root=self.clone)
        (self.clone / "tools/moved_paths.json").write_text('{"src/map/a.gd": "src/shared/map/a.gd"}\n')
        record = self.clone / "docs/tasks/backlog/fixes/FIX.2.md"
        record.write_text(record.read_text().replace("src/map/a.gd", "src/shared/map/a.gd"))
        self.assertEqual(self.check().returncode, 0, self.check().stderr)
        record.write_text(record.read_text() + "a real edit\n")
        self.assertNotEqual(self.check().returncode, 0)

    def test_set_status_clears_the_owner_of_a_finished_record(self):
        write_record(self.clone, "FIX.2", "Second", owner="session y")
        self.scratch.tool(self.clone, "set", "FIX.2", "needs-verification")
        text = (self.clone / "docs/tasks/backlog/fixes/FIX.2.md").read_text()
        self.assertIn('status: "needs-verification"', text)
        self.assertIn('owner: "unassigned"', text)
        self.scratch.tool(self.clone, "set", "FIX.2", "open")
        self.assertIn('status: "open"', (self.clone / "docs/tasks/backlog/fixes/FIX.2.md").read_text())

    def test_find_matches_id_former_ids_title_and_body(self):
        write_record(self.clone, "FIX.2", "Mirkwood gate", renamed='["FIX.77"]', body="\nthe narrow zebra crossing\n")
        for needle in ("fix.2", "FIX.77", "MIRKWOOD", "zebra"):
            lines = self.scratch.tool(self.clone, "find", needle).stdout.splitlines()
            self.assertEqual([line.split("\t")[0] for line in lines], ["FIX.2"], needle)
            self.assertEqual(lines[0].split("\t")[1:], ["open", "docs/tasks/backlog/fixes/FIX.2.md"])
        self.assertEqual(self.scratch.tool(self.clone, "find", "no-such-text-anywhere").stdout, "")


class PipelineStageTest(unittest.TestCase):
    """The `stage` field and docs/tasks/pipeline.md, on a made-up records folder."""

    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.scratch = Scratch(cls.tmp.name)
        for n, status in enumerate(("open", "open", "open", "done"), 1):
            write_record(cls.scratch.seed, f"FIX.{n}", f"Title {n}", status=status)
        cls.scratch.publish(*(f"docs/tasks/backlog/fixes/FIX.{n}.md" for n in range(1, 5)))
        cls.root = cls.scratch.clone("work", "feat/work")
        cls.base_sha = cls.scratch.ledger_sha()

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def setUp(self):
        self.scratch.reset(self.base_sha, self.root)

    def tool(self, *args, check=True):
        ran = self.scratch.tool(self.root, *args, check=False)
        if check:
            self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        return ran

    def stages(self):
        return {r["id"]: r.get("stage") for r in task_index.load(self.root)}

    def test_stage_values_are_in_pipeline_order(self):
        self.assertEqual(list(task_index.STAGES), ["in-progress", "handed-over", "package", "baking", "shots", "live", "user"])
        self.assertNotIn("blocked", task_index.STAGES)

    def land(self, ident, value=None):
        value = value or git(self.root, "rev-parse", "--short=12", "HEAD").stdout.strip() + " 2026-12-02"
        task_index.set_landed(self.root, next(r for r in task_index.load(self.root) if r["id"] == ident), value)

    def test_worker_estimate_round_trips_and_rejects_unknown_sizes(self):
        if not (self.root / "tools/agent_types.py").exists():
            shutil.copy(ROOT / "tools/agent_types.py", self.root / "tools")
        if not (self.root / "docs/agents/types").exists():
            shutil.copytree(ROOT / "docs/agents/types", self.root / "docs/agents/types")
        self.tool("set", "FIX.1", "--worker-size=medium")
        self.assertNotEqual(self.tool("set", "FIX.1", "--worker-size=giant", check=False).returncode, 0)
        self.assertEqual(task_index.load(self.root)[0]["worker_size"], "medium")

    def test_set_several_ids_then_clear(self):
        self.tool("stage", "FIX.1", "FIX.2", "package")
        self.assertEqual(self.stages(), {"FIX.1": "package", "FIX.2": "package", "FIX.3": None, "FIX.4": None})
        self.tool("stage", "FIX.1", "none")
        record = (self.root / "docs/tasks/backlog/fixes/FIX.1.md").read_text()
        self.assertNotIn("stage", record.split("---", 2)[1])
        self.assertEqual(self.stages()["FIX.2"], "package")

    def test_assign_sets_the_track_field_and_assigned_is_derived_not_stored(self):
        self.tool("assign", "FIX.1", "FIX.2", "--track=House kit")
        rows = {r["id"]: r for r in task_index.load(self.root)}
        self.assertEqual((rows["FIX.1"]["status"], rows["FIX.1"]["track"]), ("open", "House kit"))
        self.assertEqual(task_index.category(rows["FIX.1"]), "assigned")
        listed = self.tool("list", "--status=assigned").stdout.splitlines()
        self.assertEqual([line.split("\t")[0] for line in listed], ["FIX.1", "FIX.2"])
        self.assertNotEqual(self.tool("set", "FIX.1", "assigned", check=False).returncode, 0)
        self.assertNotEqual(self.tool("assign", "FIX.1", "--track=unassigned", check=False).returncode, 0)
        self.tool("assign", "FIX.1", "--clear")
        self.assertNotIn("track", next(r for r in task_index.load(self.root) if r["id"] == "FIX.1"))
        self.assertEqual(self.tool("list", "--status=assigned").stdout.splitlines()[0].split("\t")[0], "FIX.2")

    def test_a_refused_ticket_is_not_printed_as_done_and_the_others_are_written(self):
        self.land("FIX.1")
        ran = self.tool("stage", "FIX.1", "FIX.2", "shots", check=False)
        self.assertEqual(ran.returncode, 1)
        self.assertIn("FIX.1: stage shots", ran.stdout)
        self.assertNotIn("FIX.2:", ran.stdout)
        self.assertIn("FIX.2", ran.stderr)
        self.assertEqual(self.stages(), {"FIX.1": "shots", "FIX.2": None, "FIX.3": None, "FIX.4": None})
        self.assertIn('stage: "shots"', git(self.root, "show", "origin/ledger:docs/tasks/backlog/fixes/FIX.1.md").stdout)
        self.assertNotIn('stage: "shots"', git(self.root, "show", "origin/ledger:docs/tasks/backlog/fixes/FIX.2.md").stdout)

    def test_close_prints_only_the_tickets_the_ledger_closed(self):
        ran = self.tool("close", "FIX.1", "FIX.4", "--quote=close it", "--day=2026-12-21", "--source=chat", check=False)
        self.assertEqual(ran.returncode, 1)
        self.assertIn("FIX.1: done by the user's word of 2026-12-21", ran.stdout)
        self.assertNotIn("FIX.4:", ran.stdout)
        self.assertIn("FIX.4", ran.stderr)
        statuses = {r["id"]: r["status"] for r in task_index.load(self.root)}
        self.assertEqual(statuses, {"FIX.1": "done", "FIX.2": "open", "FIX.3": "open", "FIX.4": "done"})
        self.assertIn('status: "done"', git(self.root, "show", "origin/ledger:docs/tasks/backlog/fixes/FIX.1.md").stdout)

    def test_landed_stages_need_the_landed_field(self):
        # FIX.791: on 2026-12-01 three sweeps wrote 281 records into `shots` without any landing.
        for stage in ("shots", "live", "user"):
            ran = self.tool("stage", "FIX.1", stage, check=False)
            self.assertEqual(ran.returncode, 1, ran.stdout)
            self.assertIn("has no `landed:`", ran.stderr)
        self.assertIsNone(self.stages()["FIX.1"])
        self.land("FIX.1")
        self.tool("stage", "FIX.1", "shots")
        self.assertEqual(self.stages()["FIX.1"], "shots")
        self.land("FIX.2", "not a sha")
        self.assertIn("is not `<sha> <day>`", self.tool("stage", "FIX.2", "shots", check=False).stderr)

    def test_user_only_with_a_verdicts_pictures(self):
        self.land("FIX.1")
        ran = self.tool("stage", "FIX.1", "user", check=False)
        self.assertEqual(ran.returncode, 1)
        self.assertIn("only from tools/verify_tickets.py apply", ran.stderr)
        row = task_index.load(self.root)[0]
        task_index.set_stage(self.root, row, "user", pictures=["<storage>/shots/FIX.1/1-close.png"])
        self.assertEqual(self.stages()["FIX.1"], "user")

    def test_a_sweeps_note_is_refused_at_any_stage(self):
        for note in ("triage 2026-12-01: a landing or hand spec names it", "likely-fixed sweep 2026-11-27",
                     "landed on main: 5dfbb7d85 names it", "already on main"):
            ran = self.tool("pickup", "FIX.1", "--session=s1", "--name=Worker", f"--note={note}", check=False)
            self.assertEqual(ran.returncode, 1, note)
            self.assertIn("sweep's word", ran.stderr)
        self.tool("pickup", "FIX.1", "--session=s1", "--name=Worker", "--note=acceptance 2026-12-01: broken, see the record")

    def test_check_refuses_a_landed_stage_without_landed(self):
        path = self.root / "docs/tasks/backlog/fixes/FIX.2.md"
        path.write_text(path.read_text().replace('owner: "unassigned"\n', 'owner: "unassigned"\nstage: "shots"\n'))
        ran = self.tool("check", "--strict", check=False)
        self.assertNotEqual(ran.returncode, 0)
        self.assertIn("FIX.2 is at stage shots but has no `landed:`", ran.stderr)
        self.land("FIX.2")
        self.assertEqual(self.tool("check", "--strict", check=False).stderr.count("FIX.2"), 0)

    def test_check_binds_the_evidence_rule_to_records_edited_here(self):
        path = self.scratch.seed / "docs/tasks/backlog/fixes/FIX.2.md"
        path.write_text(path.read_text().replace('owner: "unassigned"\n', 'owner: "unassigned"\nstage: "shots"\n'))
        self.scratch.publish("docs/tasks/backlog/fixes/FIX.2.md")
        self.scratch.records("sync", root=self.root)
        with (self.root / "docs/tasks/backlog/fixes/FIX.2.md").open("a") as file:
            file.write("\n## Outcome\n\nA worker's note.\n")
        ran = self.tool("check", check=False)
        self.assertEqual(ran.returncode, 0, ran.stderr)
        self.assertIn("older rule violations", ran.stdout)
        other = self.root / "docs/tasks/backlog/fixes/FIX.3.md"
        other.write_text(other.read_text().replace('owner: "unassigned"\n', 'owner: "unassigned"\nstage: "shots"\n'))
        ran = self.tool("check", check=False)
        self.assertNotEqual(ran.returncode, 0)
        self.assertIn("FIX.3 is at stage shots", ran.stderr)
        self.assertNotIn("FIX.2", ran.stderr)

    def test_landed_must_name_an_ancestor_inside_a_checkout(self):
        head = git(self.root, "rev-parse", "HEAD").stdout
        self.land("FIX.1", "0123456789ab 2026-12-02")
        self.assertIn("names no ancestor of HEAD", self.tool("stage", "FIX.1", "shots", check=False).stderr)
        self.land("FIX.1", f"{head[:12]} 2026-12-02")
        self.tool("stage", "FIX.1", "shots")

    def test_branch_and_note_are_written_and_note_follows_its_stage(self):
        self.tool("stage", "FIX.1", "gate", "--session=s1", "--name=Worker One",
                  "--branch=fix/a@abc1234", "--note=waits for a slot")
        row = task_index.load(self.root)[0]
        self.assertEqual((row["stage"], row["branch"], row["stage_note"]), ("handed-over", "fix/a@abc1234", "waits for a slot"))
        self.assertEqual((row["owner"], row["worktree"]), ("Worker One", "work"))
        self.assertEqual(row["assignment"]["session"], "s1")
        self.assertEqual(row["assignment"]["name"], "Worker One")
        self.assertEqual(row["assignment"]["worktree"], "work")
        self.tool("stage", "FIX.1", "package")
        row = task_index.load(self.root)[0]
        self.assertEqual(row["branch"], "fix/a@abc1234")
        self.assertNotIn("stage_note", row)
        self.tool("stage", "FIX.1", "none")
        self.assertFalse({"branch", "stage_note", "worktree", "assignment"} & set(task_index.load(self.root)[0]))
        self.assertEqual(task_index.load(self.root)[0]["owner"], "unassigned")

    def test_pickup_handover_release_require_and_track_metadata(self):
        self.assertNotEqual(self.tool("pickup", "FIX.1", check=False).returncode, 0)
        self.assertNotEqual(self.tool("pickup", "FIX.1", "--session=s1", "--branch=HEAD", check=False).returncode, 0)
        multiline = "House Kit\n\n\nLong pasted prompt line\nSecond line"
        self.tool("pickup", "FIX.1", "--session=s1", f"--name={multiline}", "--branch=feat/kit", "--worktree=parent/wt-kit")
        row = task_index.load(self.root)[0]
        self.assertEqual(row["stage"], "in-progress")
        self.assertEqual(row["owner"], "House Kit")
        self.assertEqual(row["worktree"], "wt-kit")
        self.assertEqual(row["branch"], "feat/kit")
        self.assertEqual(row["assignment"]["name"], "House Kit")
        self.assertEqual(row["assignment"]["worktree"], "wt-kit")
        self.tool("handover", "FIX.1", "--note=ready to land")
        row = task_index.load(self.root)[0]
        self.assertEqual(row["stage"], "handed-over")
        self.assertEqual((row["owner"], row["worktree"], row["branch"]), ("House Kit", "wt-kit", "feat/kit"))
        self.tool("release", "FIX.1")
        row = task_index.load(self.root)[0]
        self.assertEqual(row["owner"], "unassigned")
        self.assertFalse(set(task_index.STAGE_FIELDS) & set(row))

    def test_set_done_and_superseded_strip_stage_fields_and_check_catches_bad_records(self):
        self.tool("pickup", "FIX.1", "--session=s1", "--name=Worker", "--branch=fix/1", "--worktree=wt-1")
        self.assertEqual(self.tool("set", "FIX.1", "done", check=False).returncode, 1)
        self.assertEqual(self.tool("close", "FIX.1", "--quote=close it", check=False).returncode, 1)
        self.assertEqual(task_index.load(self.root)[0]["status"], "open")
        self.tool("close", "FIX.1", "--quote=close it", "--day=2026-12-21", "--source=chat")
        row = task_index.load(self.root)[0]
        self.assertEqual((row["status"], row["owner"]), ("done", "unassigned"))
        self.assertFalse(set(task_index.STAGE_FIELDS) & set(row))
        self.tool("supersede", "FIX.2", "--by=FIX.1", "--why=duplicate of FIX.1")
        row2 = next(r for r in task_index.load(self.root) if r["id"] == "FIX.2")
        self.assertEqual((row2["status"], row2["superseded_by"], row2["owner"]), ("superseded", "FIX.1", "unassigned"))
        self.tool("note", "FIX.3", "--heading=Audit 2026-12-20", "Checked against main.")
        self.assertIn("## Audit 2026-12-20\n\nChecked against main.", (self.root / "docs/tasks/backlog/fixes/FIX.3.md").read_text())
        path = self.root / "docs/tasks/backlog/fixes/FIX.3.md"
        path.write_text(path.read_text().replace('owner: "unassigned"\n', 'owner: "unassigned"\nstage: "in-progress"\nworktree: "a/b"\n'))
        ran = self.tool("check", "--strict", check=False)
        self.assertNotEqual(ran.returncode, 0)
        self.assertIn("folder basename", ran.stderr)
        self.assertIn("without branch, owner, assignment", ran.stderr)
        done_path = self.root / "docs/tasks/backlog/fixes/FIX.4.md"
        done_path.write_text(done_path.read_text().replace('owner: "unassigned"\n', 'owner: "unassigned"\nstage: "shots"\n'))
        ran_done = self.tool("check", "--strict", check=False)
        self.assertIn("FIX.4 is done but still has stage fields", ran_done.stderr)

    def test_unknown_stage_or_id_is_refused(self):
        self.assertNotEqual(self.tool("stage", "FIX.1", "blocked", check=False).returncode, 0)
        self.assertNotEqual(self.tool("stage", "FIX.99", "gate", check=False).returncode, 0)
        self.assertNotEqual(self.tool("stage", "gate", check=False).returncode, 0)
        self.assertEqual(self.stages()["FIX.1"], None)

    def test_check_refuses_an_unknown_stage_in_a_record(self):
        path = self.root / "docs/tasks/backlog/fixes/FIX.2.md"
        path.write_text(path.read_text().replace('owner: "unassigned"\n', 'owner: "unassigned"\nstage: "limbo"\n'))
        ran = self.tool("check", "--strict", check=False)
        self.assertNotEqual(ran.returncode, 0)
        self.assertIn("unknown stage", ran.stderr)

    def test_view_orders_by_stage_not_by_id_and_skips_finished_records(self):
        self.land("FIX.1")
        self.tool("stage", "FIX.1", "live", "--note=look at the gate")
        self.tool("pickup", "FIX.2", "--session=s2", "--name=Builder Two", "--branch=fix/b", "--worktree=wt-b")
        self.tool("handover", "FIX.3", "--session=s3", "--name=Builder Three", "--branch=fix/c@1234567", "--worktree=wt-c")
        self.tool("stage", "FIX.4", "package")
        view = task_index.pipeline_view(task_index.load(self.root))
        self.assertIn("Generated by tools/task_index.py", view)
        order = [view.index(f"## {name}") for name in task_index.STAGES]
        self.assertEqual(order, sorted(order))
        place = {i: view.index(f"[FIX.{i}]") for i in (1, 2, 3)}
        self.assertLess(place[2], place[3])
        self.assertLess(place[3], place[1])
        self.assertNotIn("FIX.4", view)
        self.assertIn("3 in flight", view)
        self.assertIn("Builder Two", view)
        self.assertIn("wt-c", view)
        self.assertIn("fix/c@1234567", view)
        self.assertIn("look at the gate", view)

    def test_a_write_publishes_the_stage_and_rebuilds_the_views(self):
        self.tool("pickup", "FIX.1", "--session=s1", "--name=Worker", "--branch=fix/1", "--worktree=wt-1")
        text = (self.root / "docs/tasks/pipeline.md").read_text()
        self.assertEqual(text, task_index.pipeline_view(task_index.load(self.root)))
        self.assertIn("pipeline.md", (self.root / "TODO.md").read_text())
        published = git(self.root, "show", "origin/ledger:docs/tasks/backlog/fixes/FIX.1.md").stdout
        self.assertIn('stage: "in-progress"', published)
        self.assertIn('owner: "Worker"', published)
        self.assertIn('worktree: "wt-1"', published)
        self.assertEqual(git(self.root, "status", "--short").stdout, "")


class ClosedTicketsTest(unittest.TestCase):
    OLD = "docs/tasks/backlog/fixes/FIX.2.md"

    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.scratch = Scratch(cls.tmp.name)
        cls.root = cls.scratch.seed
        for ident in ("FIX.2", "FIX.3"):
            path = write_record(cls.root, ident, "First, long closed", status="done")
            path.write_text(path.read_text().replace('area: "fix"', 'area: "fix"\nclosed: "2020-01-01"'))
        cls.scratch.publish(cls.OLD, cls.OLD.replace("FIX.2", "FIX.3"))
        cls.base_sha = cls.scratch.ledger_sha()

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def setUp(self):
        self.scratch.reset(self.base_sha)
        task_index.write_indexes(task_index.load(self.root), self.root)

    def field(self, ident):
        return next(r for r in task_index.load(self.root) if r["id"] == ident).get("closed")

    def test_closing_writes_the_day_once_and_reopening_drops_it(self):
        def move(ident, status):
            word = {"quote": "close it", "day": "2026-12-21", "source": "chat"} if status == "done" else None
            task_index.set_status(self.root, next(r for r in task_index.load(self.root) if r["id"] == ident), status, word)
        move("FIX.1", "done")
        self.assertEqual(self.field("FIX.1"), datetime.date.today().isoformat())
        move("FIX.2", "superseded")
        self.assertEqual(self.field("FIX.2"), "2020-01-01")
        move("FIX.2", "needs-verification")
        self.assertIsNone(self.field("FIX.2"))
        task_index.return_to_backlog(self.root, next(r for r in task_index.load(self.root) if r["id"] == "FIX.3"))
        self.assertIsNone(self.field("FIX.3"))

    def test_the_list_stays_in_the_checkout_and_out_of_git(self):
        self.scratch.tool(self.root, "note", "FIX.1", "a write")
        self.assertIn(self.OLD, (self.root / ".rgignore").read_text())
        self.assertEqual(git(self.root, "status", "--short").stdout, "")
        self.assertEqual(git(self.root / ".records", "status", "--short").stdout, "")
        self.assertNotIn("rgignore", git(self.root, "ls-tree", "-r", "--name-only", "origin/ledger").stdout)

    @unittest.skipUnless(shutil.which("rg"), "ripgrep is not installed")
    def test_a_plain_search_skips_old_closed_tickets_and_the_tools_still_find_them(self):
        def hits(*args, cwd=self.root):
            found = subprocess.run(["rg", "--no-config", "-l", "First", *args], cwd=cwd, capture_output=True, text=True).stdout
            return sorted(Path(line).name for line in found.splitlines())
        for where in ("docs/tasks/backlog", "docs/tasks", ".records", str(self.root / "docs/tasks/backlog")):
            self.assertEqual(hits(where), ["FIX.1.md"], where)
        self.assertEqual(hits(".", cwd=self.root / ".records"), ["FIX.1.md"])
        self.assertEqual(hits("-uu", "docs/tasks/backlog/fixes", "-g", "FIX*"), ["FIX.1.md", "FIX.2.md", "FIX.3.md"])
        self.assertEqual(hits(self.OLD), [Path(self.OLD).name])
        self.assertIn(self.OLD, self.scratch.tool(self.root, "find", "long closed").stdout)
        self.assertIn("long closed", self.scratch.tool(self.root, "show", "FIX.2").stdout)

    def test_cli_subprocess_handles_argv_and_exit_code(self):
        script = str(self.root / "tools" / "task_index.py")
        ok = subprocess.run([sys.executable, script, "show", "FIX.1"],
                            cwd=self.root, capture_output=True, text=True)
        self.assertEqual(ok.returncode, 0, ok.stderr)
        self.assertIn("FIX.1", ok.stdout)
        bad = subprocess.run([sys.executable, script, "show", "FIX.999999"],
                             cwd=self.root, capture_output=True, text=True)
        self.assertNotEqual(bad.returncode, 0)


if __name__ == "__main__":
    unittest.main()
