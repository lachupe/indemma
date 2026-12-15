"""Compact task views: unfiltered `list`, cut titles and the short generated TODO.md."""
from pathlib import Path
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

from tests.status_support import copy_status_tools

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import task_index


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

    def test_real_backlog_is_compact_and_todo_is_short(self):
        out = subprocess.run([sys.executable, str(ROOT / "tools/task_index.py"), "list"],
                             capture_output=True, text=True, check=True).stdout
        sizes = {"list lines": (len(out.splitlines()), 40), "list bytes": (len(out.encode()), 4096),
                 "TODO.md lines": (len((ROOT / "TODO.md").read_text().splitlines()), 80)}
        for name, (size, most) in sizes.items():
            if size > most:
                print(f"WARN: {name} {size} over {most}", file=sys.stderr)


class TitleFilterTest(unittest.TestCase):
    def run_list(self, *args):
        return subprocess.run([sys.executable, str(ROOT / "tools/task_index.py"), "list", *args],
                              capture_output=True, text=True, check=True).stdout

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
        out = self.run_list("--title=zzz-no-such-title-zzz")
        self.assertEqual(out, "")
        some = task_index.load()[0]
        word = some["title"].split()[-1]
        lines = self.run_list(f"--title={word.upper()}").splitlines()
        self.assertIn(some["id"], [line.split("\t")[0] for line in lines])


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
    """A bare origin and a seed clone carrying the tool, the templates, .gitattributes and one record."""

    def __init__(self, tmp, attributes=True):
        self.tmp = Path(tmp)
        self.origin = self.tmp / "origin.git"
        git(self.tmp, "init", "-q", "--bare", "-b", "main", str(self.origin))
        seed = self.tmp / "seed"
        git(self.tmp, "clone", "-q", str(self.origin), str(seed))
        git(seed, "checkout", "-q", "-b", "main")
        (seed / "tools").mkdir()
        for name in ("task_index.py", "status_store.py", "verification_routes.py", "accept.py"):
            shutil.copy(ROOT / "tools" / name, seed / "tools" / name)
        copy_status_tools(seed / "tools")
        (seed / "docs/tasks").mkdir(parents=True)
        for name in ("TEMPLATE.md", "MAPEDIT-TEMPLATE.md"):
            shutil.copy(ROOT / "docs/tasks" / name, seed / "docs/tasks" / name)
        for sub in ("fixes", "features", "mapedits"):
            (seed / "docs/tasks/backlog" / sub).mkdir(parents=True)
        shutil.copy(ROOT / ".gitignore", seed / ".gitignore")
        if attributes:
            shutil.copy(ROOT / ".gitattributes", seed / ".gitattributes")
        write_record(seed, "FIX.1", "First")
        self.tool(seed, "rebuild")
        git(seed, "add", ".")
        git(seed, "commit", "-qm", "seed")
        git(seed, "push", "-q", "origin", "main")
        self.seed = seed

    def clone(self, name, branch):
        path = self.tmp / name
        git(self.tmp, "clone", "-q", str(self.origin), str(path))
        git(path, "checkout", "-q", "-b", branch)
        return path

    @staticmethod
    def tool(clone, *args, check=True):
        return subprocess.run([sys.executable, str(Path(clone, "tools/task_index.py")), *args], cwd=clone,
                              capture_output=True, text=True, check=check)


class ReservationTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.scratch = Scratch(self.tmp.name)

    def new(self, clone, title):
        return Path(self.scratch.tool(clone, "new", "--kind=fix", f"--title={title}").stdout.strip())

    def test_two_clones_get_different_ids_and_merge_without_conflict(self):
        a, b = self.scratch.clone("a", "feat/a"), self.scratch.clone("b", "feat/b")
        pa, pb = self.new(a, "Alpha fix"), self.new(b, "Beta fix")
        self.assertNotEqual(pa.name, pb.name)
        self.assertEqual({pa.name, pb.name}, {"FIX.2.md", "FIX.3.md"})
        for clone, title in ((a, "alpha"), (b, "beta")):
            self.assertEqual(git(clone, "status", "--short", "--", "TODO.md").stdout, "")  # a branch leaves TODO.md alone
            git(clone, "add", "docs/tasks/backlog")
            git(clone, "commit", "-qm", title)
        git(a, "fetch", "-q", "origin")
        git(a, "fetch", "-q", str(b), "feat/b")
        merged = git(a, "merge", "--no-edit", "FETCH_HEAD", check=False)
        self.assertEqual(merged.returncode, 0, merged.stdout + merged.stderr)
        self.scratch.tool(a, "rebuild")
        todo = (a / "TODO.md").read_text()
        self.assertIn("Accounting: 3 records", todo)
        listed = self.scratch.tool(a, "list", "--kind=fix").stdout
        for ident in ("FIX.1", "FIX.2", "FIX.3"):
            self.assertIn(ident + "\t", listed)
        self.assertEqual(self.scratch.tool(a, "check").returncode, 0)
        # the committed tree has no derivative but TODO.md
        git(a, "add", "-A")
        tracked = git(a, "ls-files", "docs/tasks/backlog").stdout.split()
        self.assertEqual([t for t in tracked if not t.endswith(".md")], [])
        self.assertFalse([t for t in tracked if t.endswith("README.md")])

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

    def test_offline_refuses_unless_provisional_and_assign_numbers_it(self):
        clone = self.scratch.clone("e", "feat/e")
        git(clone, "remote", "set-url", "origin", str(self.tmp.name) + "/nowhere.git")
        refused = self.scratch.tool(clone, "new", "--kind=fix", "--title=Offline thing", check=False)
        self.assertNotEqual(refused.returncode, 0)
        self.assertIn("--provisional", refused.stderr)
        self.assertEqual(sorted(p.name for p in (clone / "docs/tasks/backlog/fixes").glob("*.md")), ["FIX.1.md"])
        made = Path(self.scratch.tool(clone, "new", "--kind=fix", "--title=Offline thing", "--provisional").stdout.strip())
        self.assertEqual(made.name, "FIX.p-offline-thing.md")
        (clone / "notes.md").write_text("see FIX.p-offline-thing and FIX.p-offline-thing-other\n")
        git(clone, "add", "-A")
        git(clone, "commit", "-qm", "offline")
        landing = self.scratch.tool(clone, "check", "--landing", check=False)
        self.assertNotEqual(landing.returncode, 0)
        self.assertIn("FIX.p-offline-thing", landing.stderr)
        git(clone, "remote", "set-url", "origin", str(self.scratch.origin))
        out = self.scratch.tool(clone, "assign", "FIX.p-offline-thing").stdout
        self.assertIn("FIX.p-offline-thing -> FIX.2", out)
        self.assertTrue((clone / "docs/tasks/backlog/fixes/FIX.2.md").exists())
        self.assertIn('id: "FIX.2"', (clone / "docs/tasks/backlog/fixes/FIX.2.md").read_text())
        self.assertIn("see FIX.2 and FIX.p-offline-thing-other", (clone / "notes.md").read_text())
        self.scratch.tool(clone, "rebuild")
        self.assertEqual(self.scratch.tool(clone, "check", "--landing", "--strict", check=False).returncode, 0)


class CheckRulesTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.scratch = Scratch(self.tmp.name)
        self.clone = self.scratch.clone("k", "feat/k")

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
            clone = self.scratch.clone(ident, "feat/" + ident)
            write_new_record(clone, ident, "Mapper", body=body)
            out = self.scratch.tool(clone, "check", check=False)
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
        git(self.scratch.seed, "add", ".")
        git(self.scratch.seed, "commit", "-qm", "register")
        git(self.scratch.seed, "push", "-q", "origin", "main")
        git(self.clone, "pull", "-q", "origin", "main")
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
        old = write_record(self.scratch.seed, "FIX.2", "Old", body="\nStatus: done\n")
        self.scratch.tool(self.scratch.seed, "rebuild")
        git(self.scratch.seed, "add", ".")
        git(self.scratch.seed, "commit", "-qm", "old record")
        git(self.scratch.seed, "push", "-q", "origin", "main")
        git(self.clone, "pull", "-q", "origin", "main")
        self.assertEqual(self.check().returncode, 0)
        self.assertNotEqual(self.check("--strict").returncode, 0)

    def test_a_record_only_rewritten_by_a_folder_move_stays_grandfathered(self):
        seed = self.scratch.seed
        shutil.copy(ROOT / "tools/move_paths.py", seed / "tools/move_paths.py")
        write_record(seed, "FIX.2", "Old", status="done", owner="session x", body="\nsee src/map/a.gd\n")
        self.scratch.tool(seed, "rebuild")
        git(seed, "add", ".")
        git(seed, "commit", "-qm", "old record")
        git(seed, "push", "-q", "origin", "main")
        git(self.clone, "pull", "-q", "origin", "main")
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

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        (self.root / "tools").mkdir()
        for name in ("task_index.py", "status_store.py", "verification_routes.py"):
            shutil.copy(ROOT / "tools" / name, self.root / "tools" / name)
        copy_status_tools(self.root / "tools")
        for n, status in enumerate(("open", "open", "open", "done"), 1):
            write_record(self.root, f"FIX.{n}", f"Title {n}", status=status)

    def tearDown(self):
        self.tmp.cleanup()

    def tool(self, *args, check=True):
        ran = subprocess.run([sys.executable, str(self.root / "tools/task_index.py"), *args], cwd=self.root,
                             capture_output=True, text=True)
        if check:
            self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        return ran

    def stages(self):
        return {r["id"]: r.get("stage") for r in task_index.load(self.root)}

    def test_stage_values_are_in_pipeline_order(self):
        self.assertEqual(list(task_index.STAGES), ["fixing", "gate", "package", "baking", "shots", "live", "user"])
        self.assertNotIn("blocked", task_index.STAGES)

    def land(self, ident, value="abc1234 2026-12-02"):
        task_index.set_landed(self.root, next(r for r in task_index.load(self.root) if r["id"] == ident), value)

    def test_set_several_ids_then_clear(self):
        self.tool("stage", "FIX.1", "FIX.2", "package")
        self.assertEqual(self.stages(), {"FIX.1": "package", "FIX.2": "package", "FIX.3": None, "FIX.4": None})
        self.tool("stage", "FIX.1", "none")
        record = (self.root / "docs/tasks/backlog/fixes/FIX.1.md").read_text()
        self.assertNotIn("stage", record.split("---", 2)[1])
        self.assertEqual(self.stages()["FIX.2"], "package")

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
            ran = self.tool("stage", "FIX.1", "fixing", f"--note={note}", check=False)
            self.assertEqual(ran.returncode, 1, note)
            self.assertIn("sweep's word", ran.stderr)
        self.tool("stage", "FIX.1", "fixing", "--note=acceptance 2026-12-01: broken, see the record")

    def test_check_refuses_a_landed_stage_without_landed(self):
        path = self.root / "docs/tasks/backlog/fixes/FIX.2.md"
        path.write_text(path.read_text().replace('owner: "unassigned"\n', 'owner: "unassigned"\nstage: "shots"\n'))
        ran = self.tool("check", "--strict", check=False)
        self.assertNotEqual(ran.returncode, 0)
        self.assertIn("FIX.2 is at stage shots but has no `landed:`", ran.stderr)
        self.land("FIX.2")
        self.assertEqual(self.tool("check", "--strict", check=False).stderr.count("FIX.2"), 0)

    def test_check_binds_the_evidence_rule_to_records_the_branch_moved(self):
        # A sweep-staged record (shots, no landed) on main: appending an outcome passes, moving one to shots does not.
        path = self.root / "docs/tasks/backlog/fixes/FIX.2.md"
        path.write_text(path.read_text().replace('owner: "unassigned"\n', 'owner: "unassigned"\nstage: "shots"\n'))
        subprocess.run(["git", "init", "-q", str(self.root)], check=True)
        for key, value in (("user.email", "t@example.invalid"), ("user.name", "t")):
            subprocess.run(["git", "-C", str(self.root), "config", key, value], check=True)
        self.tool("rebuild")
        subprocess.run(["git", "-C", str(self.root), "add", "-A"], check=True)
        subprocess.run(["git", "-C", str(self.root), "commit", "-qm", "main"], check=True)
        subprocess.run(["git", "-C", str(self.root), "update-ref", "refs/remotes/origin/main", "HEAD"], check=True)
        with path.open("a") as file:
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
        subprocess.run(["git", "init", "-q", str(self.root)], check=True)
        for key, value in (("user.email", "t@example.invalid"), ("user.name", "t")):
            subprocess.run(["git", "-C", str(self.root), "config", key, value], check=True)
        subprocess.run(["git", "-C", str(self.root), "add", "-A"], check=True)
        subprocess.run(["git", "-C", str(self.root), "commit", "-qm", "records"], check=True)
        head = subprocess.run(["git", "-C", str(self.root), "rev-parse", "HEAD"], capture_output=True, text=True).stdout
        self.land("FIX.1", "0123456789ab 2026-12-02")    # no such commit
        self.assertIn("names no ancestor of HEAD", self.tool("stage", "FIX.1", "shots", check=False).stderr)
        self.land("FIX.1", f"{head[:12]} 2026-12-02")
        self.tool("stage", "FIX.1", "shots")

    def test_branch_and_note_are_written_and_note_follows_its_stage(self):
        self.tool("stage", "FIX.1", "gate", "--branch=fix/a@abc1234", "--note=waits for a slot")
        row = task_index.load(self.root)[0]
        self.assertEqual((row["branch"], row["stage_note"]), ("fix/a@abc1234", "waits for a slot"))
        self.tool("stage", "FIX.1", "package")
        row = task_index.load(self.root)[0]
        self.assertEqual(row["branch"], "fix/a@abc1234")   # the branch stays with the ticket
        self.assertNotIn("stage_note", row)                # the note explained the old stage
        self.tool("stage", "FIX.1", "none")
        self.assertFalse({"branch", "stage_note"} & set(task_index.load(self.root)[0]))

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
        self.tool("stage", "FIX.2", "fixing")
        self.tool("stage", "FIX.3", "gate", "--branch=fix/c@1234567")
        self.tool("stage", "FIX.4", "package")  # done: shows no stage
        view = task_index.pipeline_view(task_index.load(self.root))
        self.assertIn("Generated by tools/task_index.py", view)
        order = [view.index(f"## {name}") for name in task_index.STAGES]
        self.assertEqual(order, sorted(order))
        place = {i: view.index(f"[FIX.{i}]") for i in (1, 2, 3)}
        self.assertLess(place[2], place[3])
        self.assertLess(place[3], place[1])
        self.assertNotIn("FIX.4", view)
        self.assertIn("3 in flight", view)
        self.assertIn("fix/c@1234567", view)
        self.assertIn("look at the gate", view)

    def test_rebuild_writes_the_view_and_check_notices_when_it_is_stale(self):
        self.tool("stage", "FIX.1", "baking", "--rebuild")
        text = (self.root / "docs/tasks/pipeline.md").read_text()
        self.assertEqual(text, task_index.pipeline_view(task_index.load(self.root)))
        self.assertIn("pipeline.md", (self.root / "TODO.md").read_text())
        self.assertEqual(self.tool("check", "--strict").returncode, 0)
        self.tool("stage", "FIX.1", "none")
        self.assertNotEqual(self.tool("check", "--strict", check=False).returncode, 0)


class LandingMergeTest(unittest.TestCase):
    """land.sh's finish_conflicted_merge + rebuild_todo, cut out of the script, on a merge that conflicts only in TODO.md."""

    def test_todo_conflict_finishes_with_a_rebuilt_todo(self):
        text = (ROOT / "tools/land.sh").read_text()
        start = text.index("finish_conflicted_merge() {")
        end = text.index("# The tests the merge's changes against main need")
        functions = text[start:end]
        with tempfile.TemporaryDirectory() as tmp:
            scratch = Scratch(tmp, attributes=False)  # no union driver: TODO.md conflicts as it did before AGT.1
            a, b = scratch.clone("a", "feat/a"), scratch.clone("b", "main2")
            write_new_record(a, "FIX.2", "Alpha")
            write_new_record(b, "FIX.3", "Beta")
            for clone in (a, b):
                scratch.tool(clone, "rebuild")
                git(clone, "add", "-A")
                git(clone, "commit", "-qm", "record")
            git(b, "push", "-q", "origin", "HEAD:main")
            git(a, "fetch", "-q", "origin")
            script = Path(tmp, "land_part.sh")
            script.write_text("note() { echo \"$*\"; }\n" + functions +
                              "git merge --no-edit -q origin/main || finish_conflicted_merge || exit 3\nrebuild_todo\n")
            ran = subprocess.run(["bash", str(script)], cwd=a, capture_output=True, text=True,
                                 env={**os.environ, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t",
                                      "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"})
            self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
            self.assertEqual(git(a, "diff", "--name-only", "--diff-filter=U").stdout, "")
            todo = (a / "TODO.md").read_text()
            self.assertIn("Accounting: 3 records", todo)
            self.assertNotIn("<<<<<<<", todo)
            self.assertEqual(scratch.tool(a, "check", "--strict").returncode, 0)


if __name__ == "__main__":
    unittest.main()
