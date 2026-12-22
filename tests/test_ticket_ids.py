"""Ticket kinds and ids have one owner, a former id finds the ticket that holds it now, and `task_index.py rename` moves a
ticket to another kind in one commit (ADR 0522). Everything runs in scratch repositories with a scratch origin."""
import contextlib
import datetime
import io
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import accept
import land_stages
import records
import status_board
import status_page
import task_index
import ticket_ids
import ticket_rename
import verification_routes as routes

from tests.test_task_index import Scratch, git, write_record

PLAN = "docs/plan" + "/plan.md"
KIND_LIST = re.compile(r"(?:(?:MAPEDIT|FIX|FEAT|PERF)\|){2}(?:MAPEDIT|FIX|FEAT|PERF)|(?:[\"'](?:mapedit|fix|feature|perf|bake)[\"'],\s*){2}[\"'](?:mapedit|fix|feature|perf|bake)[\"']", re.I)
SHELL_TWIN = "tools/lib/machine.sh"


class Ids(unittest.TestCase):
    def test_a_bake_ticket_has_three_digits_and_the_draft_names_are_no_ids(self):
        said = "BAKE.5, BAKE.10 and BAKE.22 are draft names; BAKE.101 and BAKE.1000 are tickets, PERF.7 too"
        self.assertEqual(ticket_ids.TICKET.findall(said), ["BAKE.101", "BAKE.1000", "PERF.7"])
        self.assertEqual(ticket_ids.IN_TRAILER.findall("BAKE.5 x-FIX.3 BAKE.22, BAKE.102"), ["BAKE.102"])
        self.assertEqual(ticket_ids.TICKET.findall(ticket_ids.spelled("BAKE.1-22")), [])

    def test_every_kind_is_read_by_every_pattern(self):
        for name, kind in ticket_ids.KINDS.items():
            ident = f"{kind.prefix}.{kind.first + 7}"
            with self.subTest(kind=name):
                self.assertEqual(ticket_ids.TICKET.findall(f"see {ident}."), [ident])
                self.assertEqual(land_stages.COVERED_LINE.findall(f"Covered by {ident}, its root"), [ident])
                self.assertEqual(ticket_ids.of_branch(f"{kind.prefix.lower()}/{kind.first + 7}-slug"), [ident])
                self.assertIn(name, status_board.KINDS)
                self.assertIn(name, accept.GROUPS)
                shell = subprocess.run(["bash", "-c", f'source "{ROOT}/{SHELL_TWIN}"; git() {{ echo "{kind.prefix.lower()}/{kind.first + 7}-slug"; }}; '
                                        "unset INDEMMA_TICKET; scratch_ticket"], capture_output=True, text=True)
                self.assertEqual(shell.stdout.strip().upper(), ident, shell.stderr)

    def test_the_ticket_summary_and_the_stage_table_have_a_row_for_every_kind(self):
        board = {"records": [], "landings": []}
        now = datetime.datetime(2026, 12, 22, tzinfo=datetime.timezone.utc)
        for name, kind in ticket_ids.KINDS.items():
            row = f'<th scope="row">{kind.many}</th>'
            with self.subTest(kind=name):
                self.assertIn(row, status_page.tickets_widget(board))
                self.assertIn(row, status_page.tickets(board, now))

    def test_a_date_after_bake_in_a_branch_name_is_no_ticket(self):
        self.assertEqual(ticket_ids.of_branch("land/bake1221"), [])
        self.assertEqual(ticket_ids.of_branch("fix/bake-1221-pools"), [])

    def test_no_other_file_keeps_its_own_list_of_kinds(self):
        listed = subprocess.run(["git", "ls-files", "tools", "bake", "tests"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split()
        own = {"tools/ticket_ids.py", "tests/test_ticket_ids.py", SHELL_TWIN}
        found = [name for name in listed if name.endswith((".py", ".sh")) and name not in own and (ROOT / name).is_file()
                 and KIND_LIST.search((ROOT / name).read_text(errors="replace"))]
        self.assertEqual(found, [], "import tools/ticket_ids.py")

    def test_the_first_number_of_a_kind(self):
        self.assertEqual(task_index.next_number("BAKE", [], remote=False), 101)
        self.assertEqual(task_index.next_number("BAKE", [], remote=False, reserved=[101, 104]), 105)
        self.assertEqual(task_index.next_number("FIX", [], remote=False), 1)


class Former(unittest.TestCase):
    ROWS = ({"id": "BAKE.101", "renamed_from": ["FEAT.337", "PERF.9"]}, {"id": "FIX.2", "renamed_from": ["FIX.1"]},
            {"id": "FIX.3", "renamed_from": ["FIX.1", "FIX.2"]})

    def test_a_former_id_finds_its_ticket_unless_it_lives_or_two_claim_it(self):
        held = ticket_ids.ById(self.ROWS)
        self.assertEqual([held[i]["id"] for i in ("BAKE.101", "PERF.9", "FEAT.337", "FIX.2")], ["BAKE.101", "BAKE.101", "BAKE.101", "FIX.2"])
        self.assertNotIn("FIX.1", held)
        self.assertIsNone(held.get("FIX.1"))
        with self.assertRaises(KeyError):
            held["FIX.1"]
        self.assertEqual(held.all_current(["PERF.9", "BAKE.101", "FIX.77"]), ["BAKE.101", "FIX.77"])
        self.assertEqual(len(held), 3)

    def test_events_follow_the_ticket(self):
        held = ticket_ids.ById(self.ROWS)
        self.assertEqual(held.events([{"kind": "stage", "ticket": "PERF.9"}, {"kind": "note", "about": "FIX.2"}]),
                         [{"kind": "stage", "ticket": "BAKE.101"}, {"kind": "note", "about": "FIX.2"}])


class Closing(unittest.TestCase):
    def gaps(self, kind, **fields):
        with tempfile.TemporaryDirectory() as tmp:
            path = write_record(Path(tmp), "FIX.1")
            row = {**task_index.front_of(path.read_text()), "path": path.relative_to(tmp).as_posix(), "kind": kind,
                   "status": "needs-verification", "implementers": ["builder"], "landed": "abcdef0 2026-12-22", **fields}
            (Path(tmp) / "tests").mkdir()
            (Path(tmp) / "tests/test_land.py").write_text("")
            with mock.patch.object(routes, "review_problem", return_value=""):
                return routes.missing(Path(tmp), row)

    def test_a_bake_ticket_closes_on_its_number_or_on_its_named_check(self):
        number, check = {"review": {"day": "2026-12-22", "measured": "67 s to 9 s"}}, {"review": {"day": "2026-12-22", "check": ["test_land.py"]}}
        self.assertEqual(self.gaps("bake", **number), [])
        self.assertEqual(self.gaps("bake", **check), [])
        self.assertEqual(self.gaps("perf", **number), [])
        self.assertEqual(self.gaps("perf", **check), ["the measured number"])
        self.assertEqual(len(self.gaps("fix", **number)), 1)
        gap, = self.gaps("bake", review={"day": "2026-12-22"})
        self.assertIn("a named check", gap)
        self.assertIn("the measured number", gap)


class Rename(unittest.TestCase):
    PLAN = """---
status: current
---
# Plan

## 1. Status, step by step (2026-12-12)

| Step | Ticket | State |
|---|---|---|
| 5 | FIX.4, 5 | open |
| 6 | [FIX.4](../tasks/backlog/fixes/FIX.4.md) | measured 2026-12-12 with FIX.4 |

FIX.4 next, not FIX.40 nor fix/FIX.4-pools.
The user: "FIX.4 first", so FIX.4 is first.
> FIX.4 quoted
FIX.4 runs on in the quote

On 2026-12-10 FIX.4 was slow.
Steps FIX.3-5.
"""

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.scratch = Scratch(folder.name)
        seed = self.scratch.seed
        body = "\n[beside](FIX.5.md)\n\nFIX.4 is this one.\n"
        paths = [write_record(seed, "FIX.4", "Slow land", renamed='["FEAT.9"]', body=body),
                 write_record(seed, "FIX.5", "Beside", body="\nCovered by FIX.4, its root.\n\n## Note 2026-12-20\n\nFIX.4 said so.\n"),
                 write_record(seed, "FIX.6", "Done", status="done", body="\nSee FIX.4 and [it](FIX.4.md).\n")]
        paths[1].write_text(paths[1].read_text().replace("renamed_from", 'covered_by: "FIX.4"\nrenamed_from'))
        plan = seed / PLAN
        plan.parent.mkdir(parents=True, exist_ok=True)
        plan.write_text(self.PLAN)
        self.scratch.publish(*(str(p.relative_to(seed)) for p in [*paths, plan]))
        self.clone = self.scratch.clone("a", "feat/a")

    def text(self, path):
        return (self.clone / path).read_text()

    def rename(self, *args, **kw):
        return self.scratch.tool(self.clone, "rename", *args, "--kind=bake", **kw)

    def test_the_whole_rename_is_one_commit_and_the_old_id_still_works(self):
        before = git(self.clone, "rev-parse", "origin/ledger").stdout.strip()
        self.assertIn("FIX.4 -> BAKE.101", self.rename("FIX.4").stdout)
        self.assertEqual(git(self.clone, "rev-list", "--count", f"{before}..origin/ledger").stdout.strip(), "1")
        self.assertIn("refs/tickets/BAKE.101", git(self.clone, "ls-remote", "origin", "refs/tickets/*").stdout)
        self.assertFalse((self.clone / "docs/tasks/backlog/fixes/FIX.4.md").exists())
        own = self.text("docs/tasks/backlog/bake/BAKE.101.md")
        row = task_index.front_of(own)
        self.assertEqual((row["id"], row["kind"], row["renamed_from"]), ("BAKE.101", "bake", ["FEAT.9", "FIX.4"]))
        for line in ("# BAKE.101 — Slow land", "[beside](../fixes/FIX.5.md)", "BAKE.101 is this one."):
            self.assertIn(line, own)
        beside = self.text("docs/tasks/backlog/fixes/FIX.5.md")
        for line in ('covered_by: "BAKE.101"', "Covered by BAKE.101, its root.", "FIX.4 said so."):
            self.assertIn(line, beside)
        done = self.text("docs/tasks/backlog/fixes/FIX.6.md")
        self.assertIn("See FIX.4 and [it](../bake/BAKE.101.md).", done)
        for old in ("FIX.4", "FEAT.9"):
            self.assertIn('id: "BAKE.101"', self.scratch.tool(self.clone, "show", old).stdout)
        self.scratch.tool(self.clone, "set", "FIX.4", "--priority=P0")
        self.assertIn('priority: "P0"', self.text("docs/tasks/backlog/bake/BAKE.101.md"))
        self.assertEqual(self.scratch.tool(self.clone, "check").returncode, 0)
        self.assertIn("already BAKE.101", self.rename("FIX.4").stdout)
        self.assertIn("Bake", self.text("docs/tasks/backlog/bake/README.md"))

    def test_a_plan_changes_where_it_speaks_of_today(self):
        self.rename("FIX.4")
        said = self.text(PLAN)
        for line in ("| 5 | BAKE.101, FIX.5 | open |",
                     "| 6 | [BAKE.101](../tasks/backlog/bake/BAKE.101.md) | measured 2026-12-12 with FIX.4 |",
                     "BAKE.101 next, not FIX.40 nor fix/FIX.4-pools.", 'The user: "FIX.4 first", so BAKE.101 is first.',
                     "> FIX.4 quoted", "FIX.4 runs on in the quote", "On 2026-12-10 FIX.4 was slow.", "Steps FIX.3, BAKE.101, FIX.5."):
            self.assertIn(line, said)

    def test_the_dry_run_writes_and_reserves_nothing(self):
        before = git(self.clone, "ls-remote", "origin").stdout
        said = self.rename("FIX.4", "FIX.5", "--dry-run").stdout
        for line in ("FIX.4 -> BAKE.101", "FIX.5 -> BAKE.102", "- # FIX.4 — Slow land", "+ # BAKE.101 — Slow land", "+ BAKE.101 is this one.",
                     "+ Covered by BAKE.101, its root.", PLAN + ":", "On 2026-12-10 FIX.4 was slow."):
            self.assertIn(line, said)
        self.assertEqual(git(self.clone, "ls-remote", "origin").stdout, before)
        self.assertEqual(git(self.clone / ".records", "status", "--short").stdout, "")

    def test_a_finished_or_unknown_ticket_is_refused(self):
        for ident in ("FIX.6", "FIX.99"):
            self.assertNotEqual(self.rename("FIX.4", ident, check=False).returncode, 0)
        self.assertTrue((self.clone / "docs/tasks/backlog/fixes/FIX.4.md").exists())

    def test_a_race_on_a_renamed_ticket_publishes_nothing_of_the_rename(self):
        other = self.scratch.clone("b", "feat/b")
        rows = task_index.load(self.clone)
        with (self.assertRaises(records.Conflict), contextlib.redirect_stderr(io.StringIO()),
              records.write("rename", self.clone, whole=True)):
            changed, _ = ticket_rename.plan(self.clone, rows, {"FIX.4": "BAKE.101"}, "bake")
            ticket_rename.write(self.clone, changed)
            self.scratch.tool(other, "set", "FIX.4", "--priority=P0")
        self.assertEqual(git(self.clone / ".records", "status", "--short").stdout, "")
        self.assertIn('priority: "P0"', self.text("docs/tasks/backlog/fixes/FIX.4.md"))
        self.assertNotIn("BAKE.", git(self.clone, "ls-tree", "-r", "--name-only", "origin/ledger").stdout)

    def test_a_refused_push_leaves_nothing_of_the_rename(self):
        hook = self.scratch.origin / "hooks/pre-receive"
        hook.write_text("#!/bin/sh\nwhile read old new ref; do [ $ref != refs/heads/ledger ] || exit 1; done\n")
        hook.chmod(0o755)
        for _ in range(2):
            failed = self.rename("FIX.4", check=False)
            self.assertEqual(failed.returncode, 1)
            self.assertIn("rename: ", failed.stderr)
            self.assertNotIn("Traceback", failed.stderr)
            self.assertEqual(git(self.clone / ".records", "status", "--short").stdout, "")
            self.assertIn('id: "FIX.4"', self.scratch.tool(self.clone, "show", "FIX.4").stdout)
        hook.unlink()
        self.scratch.tool(self.clone, "set", "FIX.5", "--priority=P0")
        self.assertNotIn("BAKE.", git(self.clone, "ls-tree", "-r", "--name-only", "origin/ledger").stdout)

    def test_an_interrupted_publish_puts_the_copy_back(self):
        path = self.clone / "docs/tasks/backlog/fixes/FIX.4.md"
        with (mock.patch.object(records, "publish", side_effect=KeyboardInterrupt), self.assertRaises(KeyboardInterrupt),
              records.write("rename", self.clone, whole=True)):
            path.unlink()
            (path.parent / "FIX.40.md").write_text("new")
        self.assertTrue(path.exists())
        self.assertEqual(git(self.clone / ".records", "status", "--short").stdout, "")

    def test_an_interrupt_right_after_the_files_changed_puts_the_copy_back(self):
        path = self.clone / "docs/tasks/backlog/fixes/FIX.4.md"
        real, calls = records.dirty, []

        def interrupted(copy):
            calls.append(copy)
            if len(calls) == 2:
                raise KeyboardInterrupt
            return real(copy)
        with (mock.patch.object(records, "dirty", side_effect=interrupted), self.assertRaises(KeyboardInterrupt),
              records.write("rename", self.clone, whole=True)):
            path.unlink()
            (path.parent / "FIX.40.md").write_text("new")
        self.assertTrue(path.exists())
        self.assertEqual(git(self.clone / ".records", "status", "--short").stdout, "")

    def test_an_unpublished_edit_in_a_file_of_the_rename_stops_it(self):
        path = self.clone / PLAN
        path.write_text(path.read_text() + "mine\n")
        self.assertIn("unpublished edits", self.rename("FIX.4", check=False).stderr)
        self.assertTrue(path.read_text().endswith("mine\n"))
        self.assertTrue((self.clone / "docs/tasks/backlog/fixes/FIX.4.md").exists())

    def test_a_trailer_with_the_old_id_lands_the_renamed_ticket(self):
        self.rename("FIX.4")
        git(self.clone, "commit", "-q", "--allow-empty", "-m", "Faster\n\nFixes: FIX.4")
        self.assertEqual(land_stages.unknown(self.clone, "HEAD~1"), [])
        git(self.clone, "commit", "-q", "--allow-empty", "-m", "Slip\n\nFixes: BAKE.5")
        self.assertEqual(land_stages.unknown(self.clone, "HEAD~1"), ["BAKE.5"])
        git(self.clone, "reset", "-q", "--hard", "HEAD~1")
        self.assertEqual(list(land_stages.fixes(self.clone, "HEAD~1")), ["BAKE.101"])
        self.assertEqual([r["id"] for r in land_stages.move(self.clone, "HEAD~1")], ["BAKE.101"])
        self.assertIn("landed", task_index.by_id(task_index.load(self.clone))["FIX.4"])
        self.assertEqual(land_stages.tied(self.clone, task_index.load(self.clone), ["BAKE.101"]), {"FIX.5": "BAKE.101"})


class Quotes(unittest.TestCase):
    def test_no_quote_or_block_changes_and_the_words_around_it_do(self):
        kept = ("\"FIX.4 is\nslow, FIX.4\"", "\u201cFIX.4 is\nslow\u201d", "\u201eFIX.4 ist\nlangsam\u201c", "\u00abFIX.4\u00bb", "'FIX.4 isn't\nfast'", "\u2018FIX.4 isn\u2019t\u2019",
                "\n    PROOF of FIX.4\n    and FIX.4\n", "said:\n    PROOF of FIX.4\n", "\n```\nFIX.4\n```", "\n> FIX.4\nFIX.4")
        for quote in kept:
            with self.subTest(quote=quote):
                before, after = f"FIX.4 before {quote}\n\nFIX.4 after", f"BAKE.101 before {quote}\n\nBAKE.101 after"
                self.assertEqual(ticket_rename.live_lines(before, {"FIX.4": "BAKE.101"}, True), after)

    def test_apostrophes_and_nested_lists_are_no_quotes(self):
        for text in ("the bake's FIX.4 and the readings' FIX.4 don't", "- a\n    - FIX.4", "- a\n  b FIX.4"):
            with self.subTest(text=text):
                self.assertNotIn("FIX.4", ticket_rename.live_lines(text, {"FIX.4": "BAKE.101"}, True))


class BoardRows(unittest.TestCase):
    def test_a_report_names_the_ticket_by_its_id_of_today(self):
        rows = [{"id": "BAKE.101", "renamed_from": ["PERF.9"]}]
        held = ticket_ids.ById(rows)
        self.assertEqual(held.events([{"kind": "report", "tickets": ["PERF.9", "FIX.2"]}])[0]["tickets"], ["BAKE.101", "FIX.2"])

    def test_a_branch_names_the_ticket_by_its_id_of_today(self):
        now = datetime.datetime(2026, 12, 22, tzinfo=datetime.UTC)
        branch = {"name": "perf/9-pools", "sha": "a" * 40, "committed": now.timestamp()}
        board = {"records": [{"id": "BAKE.101", "renamed_from": ["PERF.9"]}], "branches": [branch], "events": [], "machines": []}
        self.assertEqual(status_board.branch_activity(board, now)["recent"][0]["tickets"], ["BAKE.101"])


class LaterKind(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.scratch = Scratch(folder.name)

    def publish(self, ident, folder, kind):
        path = write_record(self.scratch.seed, ident, "Of tomorrow")
        text = path.read_text().replace('kind: "fix"', f'kind: "{kind}"').replace('"open"', '"dreaming"')
        path.unlink()
        name = f"docs/tasks/backlog/{folder}/{ident}.md"
        (self.scratch.seed / name).parent.mkdir(exist_ok=True)
        (self.scratch.seed / name).write_text(text)
        self.scratch.publish(name)
        return self.scratch.clone("a", "feat/a"), name

    def test_a_kind_added_later_stops_no_command_and_is_counted(self):
        clone, name = self.publish("DREAM.1", "dreams", "dream")
        shown = self.scratch.tool(clone, "list", "--kind=fix")
        self.assertEqual([line.split("\t")[0] for line in shown.stdout.splitlines()], ["FIX.1"])
        self.assertIn("DREAM.1", shown.stderr)
        self.assertEqual(self.scratch.tool(clone, "new", "--kind=bake", "--title=Next").stdout.strip(), "docs/tasks/backlog/bake/BAKE.101.md")
        self.assertIn("1 of a kind this checkout does not know", self.scratch.tool(clone, "check").stdout)
        with contextlib.redirect_stderr(io.StringIO()):
            board = status_board.collect(clone, store=self.scratch.tmp / "none", fetch=False)
        self.assertEqual({row["id"] for row in board["records"]}, {"FIX.1", "BAKE.101"})
        self.assertEqual(status_board.counts(board["records"])["bake"]["open"], 1)
        self.assertTrue(any("1 of a kind" in note and "DREAM.1" in note for note in board["notes"]))
        with (clone / name).open("a") as record:
            record.write("edited\n")
        self.assertIn("DREAM.1", self.scratch.tool(clone, "check", check=False).stderr)

    def test_a_damaged_kind_beside_a_known_prefix_or_folder_is_refused(self):
        for number, (ident, folder) in enumerate((("FIX.2", "fixes"), ("FIX.3", "dreams"), ("12.7", "fixes"))):
            with self.subTest(ident=ident), tempfile.TemporaryDirectory() as tmp:
                self.scratch = Scratch(tmp)
                clone, name = self.publish(ident, folder, "fxi")
                for command in (("check",), ("list",), ("show", "FIX.1")):
                    refused = self.scratch.tool(clone, *command, check=False)
                    self.assertNotEqual(refused.returncode, 0, number)
                    self.assertIn("invalid task metadata", refused.stderr)
                with self.assertRaisesRegex(ValueError, re.escape(name)):
                    status_board.records_at(clone)


if __name__ == "__main__":
    unittest.main()
