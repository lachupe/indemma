"""The board's rules (tools/status_board.py, FEAT.583): where a ticket is counted, how events fold into slices, and
each rule of the lost-items report."""
import datetime
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import status_board  # noqa: E402
import status_store  # noqa: E402

NOW = status_store.moment("2026-12-09T12:00:00Z")


def ago(hours: float) -> str:
    return status_store.stamp(NOW - datetime.timedelta(hours=hours))


def branch(name: str, hours: float, sha: str = "a" * 40) -> dict:
    return {"name": name, "sha": sha, "committed": int((NOW - datetime.timedelta(hours=hours)).timestamp())}


def event(kind: str, hours: float, **fields) -> dict:
    return {"at": ago(hours), "machine": "one", "kind": kind, **fields}


def record(ident: str, status: str = "open", **fields) -> dict:
    kind = {"FIX": "fix", "FEAT": "feature", "MAPEDIT": "mapedit", "PERF": "perf"}[ident.split(".")[0]]
    return {"id": ident, "kind": kind, "status": status, "priority": "P2", "title": f"{ident} — a title", **fields}


class Counts(unittest.TestCase):
    def test_a_ticket_is_counted_once_by_its_stage_and_closed_wins(self):
        table = status_board.counts([record("FIX.1"), record("FIX.2", stage="gate"), record("FIX.3", "done", stage="user"),
                                     record("MAPEDIT.4", "needs-verification", stage="user"), record("FEAT.5", "superseded")])
        self.assertEqual((table["fix"]["open"], table["fix"]["gate"], table["fix"]["closed"]), (1, 1, 1))
        self.assertEqual((table["mapedit"]["user"], table["feature"]["closed"]), (1, 1))
        self.assertEqual(sum(sum(row.values()) for row in table.values()), 5)

    def test_what_waits_on_the_user_leaves_closed_tickets_out(self):
        waits = status_board.waits_on_user([record("FIX.1", questions=2), record("FIX.2", "done", questions=1),
                                            record("FIX.3", stage="user"), record("FIX.4", "needs-decision")])
        self.assertEqual({k: [r["id"] for r in v] for k, v in waits.items()},
                         {"questions": ["FIX.1"], "to check": ["FIX.3"], "to decide": ["FIX.4"]})


class Slices(unittest.TestCase):
    def test_events_fold_by_branch_and_a_package_names_all_its_branches(self):
        found = status_board.slices([event("gate", 5, branch="fix/a", result="passed"),
                                     event("stage", 4, branch="fix/a", ticket="FIX.1", stage="gate"),
                                     event("package", 1, package="p", step="merge", branches=["fix/a", "fix/b"])])
        self.assertEqual(found["fix/a"]["gate"]["result"], "passed")
        self.assertEqual(found["fix/a"]["tickets"], ["FIX.1"])
        self.assertEqual(found["fix/b"]["last"]["step"], "merge")


class Lost(unittest.TestCase):
    def test_a_checked_branch_nobody_took_is_listed_until_it_is_queued_or_moves_on(self):
        ready = event("handover", 5, branch="fix/a", sha="a" * 40, result="ok", name="Sounds")
        waiting = status_board.ready_not_taken([branch("fix/a", 6)], status_board.slices([ready]), NOW)
        self.assertEqual([(b["name"], b["by"]) for b in waiting], [("fix/a", "Sounds")])
        queued = status_board.slices([ready, event("queue", 4, package="p", branches=["fix/a"])])
        self.assertEqual(status_board.ready_not_taken([branch("fix/a", 6)], queued, NOW), [])
        moved = [branch("fix/a", 1, sha="b" * 40)]
        self.assertEqual(status_board.ready_not_taken(moved, status_board.slices([ready]), NOW), [])
        fresh = status_board.slices([event("handover", 1, branch="fix/a", sha="a" * 40, result="ok")])
        self.assertEqual(status_board.ready_not_taken([branch("fix/a", 6)], fresh, NOW), [])
        refused = status_board.slices([event("handover", 5, branch="fix/a", sha="a" * 40, result="refused")])
        self.assertEqual(status_board.ready_not_taken([branch("fix/a", 6)], refused, NOW), [])

    def test_a_queued_branch_checked_again_later_waits_again(self):
        found = status_board.slices([event("queue", 9, package="p", branches=["fix/a"]),
                                     event("handover", 5, branch="fix/a", sha="a" * 40, result="ok")])
        self.assertEqual(len(status_board.ready_not_taken([branch("fix/a", 6)], found, NOW)), 1)

    def test_silent_branches_are_the_unlanded_ones_nothing_touched_for_a_day(self):
        branches = [branch("old", 30), branch("fresh", 2), branch("gated", 30), branch("queued", 30), branch("ancient", 24 * 40)]
        found = status_board.slices([event("gate", 3, branch="gated", result="passed"),
                                     event("queue", 26, package="p", branches=["queued"])])
        silent, forgotten = status_board.silent_branches(branches, found, NOW)
        self.assertEqual(([b["name"] for b in silent], forgotten), (["old"], 1))

    def test_a_ticket_in_work_is_adrift_without_a_live_branch(self):
        records = [record("FIX.1", stage="fixing"), record("FIX.2", stage="gate", branch="fix/gone@abc"),
                   record("FIX.3", stage="fixing", branch="fix/quiet"), record("FIX.4", stage="fixing", branch="fix/busy"),
                   record("FIX.5", "done", stage="fixing"), record("FIX.6", stage="user", branch="fix/gone")]
        branches = [branch("fix/quiet", 24 * 5), branch("fix/busy", 24 * 5)]
        found = status_board.slices([event("gate", 2, branch="fix/busy", result="failed")])
        adrift = {r["id"]: r["why"] for r in status_board.tickets_adrift(records, branches, found, NOW)}
        self.assertEqual(sorted(adrift), ["FIX.1", "FIX.2", "FIX.3"])
        self.assertIn("no branch", adrift["FIX.1"])
        self.assertIn("landed or gone", adrift["FIX.2"])
        self.assertIn("silent", adrift["FIX.3"])

    def test_worktrees_and_machines(self):
        day_old = int((NOW - datetime.timedelta(hours=30)).timestamp())
        machines = [{"machine": "one", "at": ago(0.1), "worktrees": [{"name": "a", "dirty": 2, "committed": day_old},
                                                                      {"name": "b", "dirty": 0, "committed": day_old},
                                                                      {"name": "c", "dirty": 1, "committed": int(NOW.timestamp())}]},
                    {"machine": "two", "at": ago(3)}]
        self.assertEqual([w["name"] for w in status_board.dirty_worktrees(machines, NOW)], ["a"])
        self.assertEqual([m["machine"] for m in status_board.silent_machines(machines, NOW)], ["two"])

    def test_the_board_names_what_it_found(self):
        board = {"main": "abc", "notes": [], "records": [record("FIX.1", questions=1)], "branches": [branch("fix/a", 6)],
                 "machines": [], "events": [event("handover", 5, branch="fix/a", sha="a" * 40, result="ok", name="Sounds")]}
        text = status_board.render(board, NOW, NOW - datetime.timedelta(hours=8))
        for expected in ("FIX.1", "fix/a @ aaaaaaaaaa", "by Sounds", "since "):
            self.assertIn(expected, text)


class Topics(unittest.TestCase):
    def test_a_topic_shows_who_leads_it_and_its_last_note(self):
        events = [event("hello", 9, session="s-one", name="Sounds", topics=["sounds", "spells"]),
                  event("note", 5, session="s-one", name="Sounds", topic="sounds", text="the first"),
                  event("note", 2, session="s-two", name="Later", topic="sounds", text="mix landed; next the beds"),
                  event("note", 1, session="s-two", name="Later", topic="release", text="waits for the key")]
        self.assertEqual([n["text"] for n in status_board.notes_of(events)["sounds"]], ["the first", "mix landed; next the beds"])
        self.assertEqual(status_board.leads(events), {"sounds": ["Sounds"], "spells": ["Sounds"]})
        board = {"main": "abc", "notes": [], "records": [], "branches": [], "machines": [], "events": events}
        text = status_board.render(board, NOW)
        self.assertIn("sounds: led by Sounds; note", text)
        self.assertIn("by Later: mix landed; next the beds", text)
        self.assertIn("release: led by nobody; note", text)
        self.assertIn("spells: led by Sounds; no note", text)


class Records(unittest.TestCase):
    def test_records_are_read_from_the_named_commit_not_from_the_folder(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)

            def git(*args):
                subprocess.run(["git", "-C", tmp, "-c", "user.email=test@example.invalid", "-c", "user.name=test", *args],
                               check=True, capture_output=True)
            git("init", "-q", "-b", "main")
            folder = root / "docs/tasks/backlog/fixes"
            folder.mkdir(parents=True)
            front = '---\nid: "FIX.7"\nkind: "fix"\nstatus: "open"\npriority: "P1"\nstage: "gate"\n---\n\n'
            (folder / "FIX.7.md").write_text(front + "# FIX.7 — a door\n\n## Question for the user\n\n- Left or right?\n- Oak or iron?\n")
            (folder / "README.md").write_text("generated\n")
            git("add", ".")
            git("commit", "-qm", "one")
            git("update-ref", "refs/remotes/origin/main", "HEAD")
            (folder / "FIX.7.md").write_text(front.replace("gate", "user") + "# FIX.7 — a door\n")
            rows = status_board.records_at(root)
        self.assertEqual([(r["id"], r["stage"], r["questions"], r["title"]) for r in rows], [("FIX.7", "gate", 2, "FIX.7 — a door")])


if __name__ == "__main__":
    unittest.main()


class Queue(unittest.TestCase):
    def test_the_kind_of_a_job_comes_from_its_command(self):
        for command, kind in (("tools/land_package.sh s1", "bake"), ("tools/land.sh fix/a", "landing"), ("tools/quick_gate.sh", "tests"),
                              ("python3 -m unittest tests.x", "tests"), ("tools/verify_tickets.py capture", "screenshots"),
                              ("tools/release.sh", "bake"), ("du -sh", "other")):
            self.assertEqual(status_board.kind_of(command), kind, command)

    def board(self, events: list[dict], jobs: list[dict]) -> dict:
        goals = "| Goal | Tickets |\n|---|---|\n| **Stabilize** | FIX.1 |\n"
        return {"records": [record("FIX.1"), record("FIX.2")], "branches": [], "goals": goals, "bake_track": "FIX.2",
                "events": events, "machines": [{"machine": "one", "at": ago(0), "sessions": [{"id": "s1", "name": "Caves"}], "jobs": jobs}]}

    def test_running_and_waiting_are_longest_first_and_a_job_without_a_session_is_unknown(self):
        jobs = [{"name": "a", "minutes": 5, "what": "tools/quick_gate.sh", "session": "s1", "branch": "fix/FIX.1-x"},
                {"name": "b", "minutes": 50, "what": "tools/run_all.sh"},
                {"name": "c", "minutes": 9, "what": "tools/land_package.sh p", "branch": "fix/FIX.2-y", "waiting": True}]
        found = status_board.queue(self.board([], jobs), NOW)
        self.assertEqual([i["what"].split(":")[0] for i in found["in progress"]], ["b", "a"])
        first, second = found["in progress"]
        self.assertEqual((first["session"], first["track"], first["tickets"]), ("unknown", "unknown", []))
        self.assertEqual((second["session"], second["kind"], second["tickets"], second["track"], second["about"]),
                         ("Caves", "tests", ["FIX.1"], "Stabilize", "a title"))
        self.assertEqual([(i["kind"], i["track"]) for i in found["waiting"]], [("bake", "bake track")])

    def test_only_the_last_landings_are_shown_newest_first(self):
        events = [event("landed", 10 - n, branch=f"fix/FIX.{n}", landed="b" * 40) for n in range(8)]
        found = status_board.queue(self.board(events, []), NOW)["landed"]
        self.assertEqual(len(found), status_board.LANDED_SHOWN)
        self.assertEqual(found[0]["tickets"], ["FIX.7"])
        self.assertEqual([i["hours"] for i in found], sorted(i["hours"] for i in found))
