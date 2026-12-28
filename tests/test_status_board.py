"""The board's rules (tools/status_board.py, FEAT.583): where a ticket is counted, how events fold into slices, and
each rule of the lost-items report."""
import ast
import datetime
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import status_board  # noqa: E402
import status_run_records  # noqa: E402
import status  # noqa: E402
import status_page  # noqa: E402
import status_store  # noqa: E402
import status_wake  # noqa: E402
import ticket_ids  # noqa: E402
from tests.status_support import patch_status_env, status_env  # noqa: E402

NOW = status_store.moment("2026-12-09T12:00:00Z")


def ago(hours: float) -> str:
    return status_store.stamp(NOW - datetime.timedelta(hours=hours))


def branch(name: str, hours: float, sha: str = "a" * 40) -> dict:
    return {"name": name, "sha": sha, "committed": int((NOW - datetime.timedelta(hours=hours)).timestamp())}


def event(kind: str, hours: float, **fields) -> dict:
    return {"at": ago(hours), "machine": "one", "kind": kind, **fields}


def record(ident: str, status: str = "open", **fields) -> dict:
    kind = next(name for name, kind in ticket_ids.KINDS.items() if kind.prefix == ident.split(".")[0])
    return {"id": ident, "kind": kind, "status": status, "priority": "P2", "title": f"{ident} — a title", **fields}


class Counts(unittest.TestCase):
    def test_a_ticket_is_counted_once_by_its_stage_and_closed_wins(self):
        table = status_board.counts([record("FIX.1"), record("FIX.2", stage="gate"), record("FIX.3", "done", stage="user"),
                                     record("MAPEDIT.4", "needs-verification", stage="user"), record("FEAT.5", "superseded"),
                                     record("FIX.6", stage="in-progress"), record("FIX.7", stage="handed-over")])
        self.assertEqual((table["fix"]["open"], table["fix"]["in-progress"], table["fix"]["handed-over"], table["fix"]["closed"]),
                         (1, 1, 2, 1))
        self.assertEqual((table["mapedit"]["user"], table["feature"]["closed"]), (1, 1))
        self.assertEqual(sum(sum(row.values()) for row in table.values()), 7)

    def test_render_lists_in_progress_and_handed_over_with_assignment(self):
        board = {"main": "abc", "notes": [], "branches": [], "events": [], "machines": [],
                 "records": [record("FIX.1", stage="in-progress", owner="Caves", worktree="wt-caves", branch="fix/1"),
                             record("FIX.2", stage="handed-over", owner="Doors", worktree="wt-doors", branch="fix/2")]}
        rendered = status_board.render(board, NOW)
        for expected in ("in-progress", "handed-over", "in progress: 1", "handed over: 1",
                         "FIX.1 P2 · Caves · wt-caves · fix/1", "FIX.2 P2 · Doors · wt-doors · fix/2"):
            self.assertIn(expected, rendered)

    def test_what_waits_on_the_user_leaves_closed_tickets_out(self):
        waits = status_board.waits_on_user([record("FIX.1", blocked_on="user", questions=2),
                                            record("FIX.2", "done", blocked_on="user", questions=1),
                                            record("FIX.3", stage="user"), record("FIX.4", "needs-decision"),
                                            record("FIX.5", "blocked", blocked_on="user"), record("FIX.6", "blocked"),
                                            record("FIX.7", questions=1), record("FIX.8", stage="ask-user", questions=1)])
        self.assertEqual({k: [r["id"] for r in v] for k, v in waits.items()},
                         {"questions": ["FIX.1", "FIX.8"], "to check": ["FIX.3"], "to decide": ["FIX.4", "FIX.5"]})

    def test_waits_on_you_excludes_questions_the_user_asked(self):
        events = [event("message", 1, id="first", type="question", to="all", actor="user", text="From the user?"),
                  event("message", 1, id="second", type="question", to="all", session="s1", text="From a session?")]
        board = {"main": "abc", "notes": [], "records": [], "branches": [], "events": events, "machines": []}
        rendered = status_board.render(board, NOW)
        self.assertIn("communication questions: 1", rendered)
        self.assertIn("From a session?", rendered)
        self.assertNotIn("From the user?", rendered)


class Slices(unittest.TestCase):
    def test_events_fold_by_branch_and_a_package_names_all_its_branches(self):
        found = status_board.slices([event("gate", 5, branch="fix/a", result="passed"),
                                     event("stage", 4, branch="fix/a", ticket="FIX.1", stage="gate"),
                                     event("package", 1, package="p", step="merge", branches=["fix/a", "fix/b"])])
        self.assertEqual(found["fix/a"]["gate"]["result"], "passed")
        self.assertEqual(found["fix/a"]["tickets"], ["FIX.1"])
        self.assertEqual(found["fix/b"]["last"]["step"], "merge")


class Lost(unittest.TestCase):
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
        board = {"main": "abc", "notes": [], "records": [record("FIX.1", blocked_on="user", questions=1)], "branches": [branch("fix/a", 6)],
                 "machines": [], "events": [event("message", 5, id="r", request=True, to="coordinator",
                                                   text="PLEASE LAND fix/a @ aaaaaaaaaa", name="Sounds")]}
        text = status_board.render(board, NOW)
        for expected in ("FIX.1", "== landings and queue", "== sessions"):
            self.assertIn(expected, text)
        for gone in ("== slices in flight", "== topics", "== lost?", "== since"):
            self.assertNotIn(gone, text)
        page_html = status_page.page(board, NOW)
        self.assertNotIn('data-tab="journal"', page_html)
        self.assertNotIn('id="panel-journal"', page_html)
        self.assertNotIn('data-tab="workers"', page_html)
        self.assertNotIn('id="panel-workers"', page_html)


class InFlight(unittest.TestCase):
    def test_an_open_ticket_with_no_stage_is_never_in_flight(self):
        self.assertFalse(status_board.in_flight(record("MAPEDIT.1")))
        self.assertFalse(status_board.in_flight(record("MAPEDIT.2", status="done", stage="shots")))
        self.assertTrue(status_board.in_flight(record("MAPEDIT.3", stage="fixing")))
        records = [record("MAPEDIT.1"), record("MAPEDIT.3", stage="fixing"), record("MAPEDIT.4", stage="handed-over"),
                   record("MAPEDIT.5", stage="baking"), record("MAPEDIT.6", status="needs-verification", stage="shots")]
        text = status_page.page({"main": "abc", "notes": [], "records": records, "branches": [], "machines": [], "events": []}, NOW)
        row = text.split('id="tickets"', 1)[1].split('scope="row">map edits</th>', 1)[1].split("</tr>", 1)[0]
        self.assertIn('<td class="number">1</td><td class="number">0</td><td class="number">1</td><td class="number">1</td><td class="number">1</td><td class="number">1</td>', row)


class Assigned(unittest.TestCase):
    def test_open_with_a_track_is_assigned_and_status_and_stage_keep_their_places(self):
        tracked = {f"FIX.{n}": "House kit" for n in range(1, 10)}
        records = [record("FIX.1", track="House kit"),
                   record("FIX.2", owner="House kit"),
                   record("FIX.3", stage="in-progress", track="House kit"),
                   record("FIX.4", "blocked", track="House kit"),
                   record("FIX.5", "needs-decision", track="House kit"),
                   record("FIX.6", "needs-verification", track="House kit"),
                   record("FIX.7", "needs-review", track="House kit"),
                   record("FIX.8", "parked", track="House kit"),
                   record("FIX.9", "done", track="House kit")]
        table = status_board.counts(records, tracked)["fix"]
        self.assertEqual((table["open"], table["assigned"], table["in-progress"], table["closed"]), (5, 2, 1, 1))
        self.assertEqual(status_board.set_aside(records, tracked)["fix"], 5)
        self.assertEqual([r["id"] for r in status_board.assigned_by_track(records, tracked)["House kit"]], ["FIX.1", "FIX.2"])
        self.assertEqual([r["id"] for r in status_board.not_started(records, tracked)["fix"]], [])
        self.assertEqual([r["id"] for r in status_board.in_stage(records, ("in-progress",), tracked)], ["FIX.3"])

    def test_track_resolution_prefers_field_then_goals_then_bake_then_owner(self):
        goals = ("| # | Goal | Tickets | Owner |\n|---|---|---|---|\n"
                 "| 1 | **House kit track** | FIX.1 | House Kit |\n"
                 "| 2 | **Performance track** | FIX.2 | perf |\n")
        records = [record("FIX.1"), record("FIX.2", owner="Graphics"), record("FIX.3", owner="House kit"),
                   record("FIX.4", track="Bugfixing", owner="House kit"), record("FIX.5"),
                   record("FIX.6")]
        tracked = status_board.track_of({"goals": goals, "bake_track": "FIX.6", "records": records})
        self.assertEqual(tracked, {"FIX.1": "House kit track", "FIX.2": "Performance track",
                                   "FIX.3": "House kit track", "FIX.4": "Bugfixing", "FIX.6": "bake track"})

    def test_the_board_shows_the_assigned_column_list_and_track(self):
        goals = "| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 1 | **House kit track** | FIX.1 | House Kit |\n"
        records = [record("FIX.1", title="FIX.1 — a wall"), record("FIX.2", track="Bugfixing", title="FIX.2 — a door")]
        data = {"main": "abc", "notes": [], "branches": [], "machines": [], "events": [], "records": records, "goals": goals}
        text = status_page.page(data, NOW)
        for expected in ("Assigned</th>", 'id="assigned-tickets"', "House kit track: 1 assigned", "Bugfixing: 1 assigned"):
            self.assertIn(expected, text)
        rendered = status_board.render(data, NOW)
        self.assertIn("assigned to House kit track: 1", rendered)
        self.assertIn("assigned to Bugfixing: 1", rendered)


class Topics(unittest.TestCase):
    def test_the_notes_of_a_topic_are_in_their_order(self):
        events = [event("note", 5, session="s-one", name="Sounds", topic="sounds", text="the first"),
                  event("note", 2, session="s-two", name="Later", topic="sounds", text="mix landed; next the beds")]
        self.assertEqual([n["text"] for n in status_board.notes_of(events)["sounds"]], ["the first", "mix landed; next the beds"])


class Sessions(unittest.TestCase):
    GOALS = "| Group | What | Tickets | Who |\n|---|---|---|---|\n| Caves | ways | FIX.5, FIX.6 | Caves; UI Fixes (roughness) |\n"

    def board(self, sessions: list[dict], records: list[dict], events: list[dict] = (), place: str = "the test machine") -> dict:
        return {"main": "abc", "notes": [], "records": records, "branches": [], "goals": self.GOALS, "events": list(events),
                "machines": [{"machine": "one", "place": place, "at": ago(0), "sessions": sessions}]}

    def records(self, count: int) -> list[dict]:
        return [record(f"FIX.{n}", owner="Caves session", priority=f"P{n % 3}") for n in range(10, 10 + count)]

    def test_the_machine_is_shown_by_its_place(self):
        one = status_board.sessions_of(self.board([{"id": "s1", "name": "Caves"}], []), NOW)[0]
        self.assertEqual((one["machine"], one["place"]), ("one", "the test machine"))
        self.assertIn("on the test machine (one)", status_board.session_lines(one)[0])
        bare = {**self.board([{"id": "s1", "name": "Caves"}], []), "machines": [{"machine": "two", "at": ago(0), "sessions": [{"id": "s1"}]}]}
        self.assertEqual(status_board.sessions_of(bare, NOW)[0]["place"], "unknown")

    def test_only_sessions_in_the_project_folders_are_ours(self):
        for folder in ("/srv/x/mume", "/srv/x/mume/mume3d-caves", "/srv/x/mume3d", "/srv/x/indemma-knowledge", "/srv/x/mume/storage"):
            self.assertTrue(status_store.ours(folder), folder)
        for folder in ("/srv/x/plat", "/srv/x", "/srv/x/mumble", "/srv/game"):
            self.assertFalse(status_store.ours(folder), folder)

    def test_cli_backlog_separates_landing_stage_from_job_activity(self):
        records = [record("FIX.5", stage="baking"), record("FIX.6", stage="handed-over")]
        data = self.board([{"id": "s1", "name": "Caves"}], records)
        text = "\n".join(status_board.session_lines(status_board.sessions_of(data, NOW)[0]))
        self.assertIn(" landing: ", text)
        self.assertNotIn(" baking: ", text)
        self.assertIn(" handed-over: ", text)
        self.assertFalse(any(row["id"] == "FIX.5" for row in status_board.lost(data, NOW)["tickets adrift"]))

    def test_the_backlog_shows_three_and_counts_the_rest(self):
        one = status_board.sessions_of(self.board([{"id": "s1", "name": "Caves"}], self.records(5)), NOW)[0]
        self.assertEqual([t["priority"] for t in one["backlog"]], sorted(t["priority"] for t in one["backlog"]))
        text = status_board.session_lines(one)
        self.assertEqual(sum(1 for line in text if line.startswith("    FIX.")), status_board.BACKLOG_SHOWN)
        self.assertIn("    +2 more", text)

    def test_closed_tickets_are_not_in_the_backlog_and_the_goals_who_links_a_track(self):
        records = [record("FIX.5"), record("FIX.6", status="done"), record("FIX.7", owner="Caves", status="done")]
        one = status_board.sessions_of(self.board([{"id": "s1", "name": "Caves"}], records), NOW)[0]
        self.assertEqual(([t["id"] for t in one["backlog"]], one["link"], one["topic"]), (["FIX.5"], "goals Who", "Caves"))
        fixes = status_board.sessions_of(self.board([{"id": "s1", "name": "UI Fixes"}], records), NOW)[0]
        self.assertEqual([t["id"] for t in fixes["backlog"]], ["FIX.5"])

    def test_the_current_ticket_comes_from_the_sessions_last_event(self):
        events = [event("gate", 1, session="s1", branch="fix/5-door", result="passed")]
        one = status_board.sessions_of(self.board([{"id": "s1", "name": "Caves"}], [record("FIX.5")], events), NOW)[0]
        self.assertEqual(one["current"], "FIX.5 — a title")

    def test_gate_and_handover_events_inherit_the_ticket_from_the_branchs_stage_event(self):
        branch_name = "feat/status-board"
        for kind in ("gate", "handover"):
            with self.subTest(kind=kind):
                events = [event("stage", 2, session="s1", branch=branch_name, ticket="FEAT.583", stage="gate"),
                          event(kind, 1, session="s1", branch=branch_name, result="ok")]
                board = self.board([{"id": "s1", "name": "Tools"}], [record("FEAT.583")], events)
                one = status_board.sessions_of(board, NOW)[0]
                self.assertEqual(one["current"], "FEAT.583 — a title")
                self.assertEqual(one["last"]["kind"], kind)

    def test_unknown_when_nothing_is_recorded(self):
        one = status_board.sessions_of(self.board([{"id": "s1", "name": "Nobody"}], [], place=""), NOW)[0]
        self.assertEqual((one["place"], one["topic"], one["current"], one["backlog"], one["link"]),
                         ("unknown", "unknown", "unknown", [], "unknown"))
        self.assertIn("  backlog: unknown", status_board.session_lines(one))


    def test_an_appended_event_reaches_the_sessions_of_the_same_board(self):
        board = self.board([{"id": "s1", "name": "Caves"}], [record("FIX.5")])
        self.assertEqual(status_board.sessions_of(board, NOW)[0]["current"], "unknown")
        board["events"].append(event("stage", 1, session="s1", ticket="FIX.5", stage="gate"))
        self.assertEqual(status_board.sessions_of(board, NOW)[0]["current"], "FIX.5 — a title")


class Records(unittest.TestCase):
    def test_records_are_read_from_the_records_branch_not_from_the_folder(self):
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
            (folder / "FIX.8.md").write_text(front.replace("FIX.7", "FIX.8") + "# FIX.8 — a wall\n\n## Question for the user\n\nNone.\n")
            (folder / "README.md").write_text("generated\n")
            git("add", ".")
            git("commit", "-qm", "one")
            git("update-ref", f"refs/remotes/{status_board.records.REF}", "HEAD")
            (folder / "FIX.7.md").write_text(front.replace("gate", "user") + "# FIX.7 — a door\n")
            rows = status_board.records_at(root)
        self.assertEqual([(r["id"], r["stage"], r["questions"], r["title"]) for r in rows],
                         [("FIX.7", "gate", 2, "FIX.7 — a door"), ("FIX.8", "gate", 0, "FIX.8 — a wall")])

    def test_an_edited_or_deleted_record_is_read_again_from_the_next_commit(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)

            def git(*args):
                subprocess.run(["git", "-C", tmp, "-c", "user.email=test@example.invalid", "-c", "user.name=test", *args],
                               check=True, capture_output=True)

            def commit(message):
                git("add", "-A")
                git("commit", "-qm", message)
                git("update-ref", f"refs/remotes/{status_board.records.REF}", "HEAD")
                return [(r["id"], r["stage"], r["title"]) for r in status_board.records_at(root)]

            git("init", "-q", "-b", "main")
            folder = root / "docs/tasks/backlog/fixes"
            folder.mkdir(parents=True)
            front = '---\nid: "FIX.7"\nkind: "fix"\nstatus: "open"\npriority: "P1"\nstage: "gate"\n---\n\n'
            (folder / "FIX.7.md").write_text(front + "# FIX.7 — a door\n")
            (folder / "FIX.8.md").write_text(front.replace("FIX.7", "FIX.8") + "# FIX.8 — a wall\n")
            self.assertEqual(commit("one"), [("FIX.7", "gate", "FIX.7 — a door"), ("FIX.8", "gate", "FIX.8 — a wall")])
            (folder / "FIX.7.md").write_text(front.replace("gate", "user") + "# FIX.7 — an oak door\n")
            self.assertEqual(commit("two"), [("FIX.7", "user", "FIX.7 — an oak door"), ("FIX.8", "gate", "FIX.8 — a wall")])
            (folder / "FIX.8.md").unlink()
            self.assertEqual(commit("three"), [("FIX.7", "user", "FIX.7 — an oak door")])

class Queue(unittest.TestCase):
    def test_the_kind_of_a_job_comes_from_its_command(self):
        for command, kind in (("tools/land_package.sh s1", "landing"), ("tools/land.sh fix/a", "landing"), ("tools/quick_gate.sh", "gate"),
                              ("python3 -m unittest tests.x", "tests"), ("tools/verify_tickets.py capture", "screenshots"),
                              ("tools/release.sh", "bake"), ("du -sh", "other"), ("storage/rented.sh gate claude/x --landing", "gate"),
                              (r"bash -c cd\ /x\ \&\&\ rented.sh\ tests\ perf/next_bake\ shots_smoke", "tests"),
                              ("storage/rented.sh shots claude/x ./run.sh --script tools/probe.gd", "screenshots")):
            self.assertEqual(status_board.kind_of(command), kind, command)

    def board(self, events: list[dict], jobs: list[dict]) -> dict:
        goals = "| Goal | Tickets |\n|---|---|\n| **Stabilize** | FIX.1 |\n"
        return {"records": [record("FIX.1"), record("FIX.2")], "branches": [], "goals": goals, "bake_track": "FIX.2",
                "events": events, "machines": [{"machine": "one", "at": ago(0), "sessions": [{"id": "s1", "name": "Caves"}], "jobs": jobs}]}

    def test_only_active_landing_requests_for_the_exact_remote_tip_wait(self):
        request = event("message", 3, id="r", request=True, to="coordinator", about="FIX.1",
                        text="Updated. PLEASE LAND docs/a @ aaaaaaaaaa (text only)")
        checked = event("handover", 9, branch="docs/a", sha="a" * 40, result="ok")

        def waiting(*events):
            data = dict(self.board(list(events), []), branches=[branch("docs/a", 10)])
            return status_board.queue(data, NOW)["waiting"]

        self.assertEqual(waiting(checked), [])
        self.assertEqual(waiting(dict(request, to="worker")), [])
        self.assertIn("rewritten", waiting(dict(request, text="PLEASE LAND docs/a @ bbbbbbbbbb"))[0]["moved"])
        self.assertEqual(waiting(request, event("package", 1, branches=["docs/a"], step="merge")), [])
        for state in ("blocked", "superseded", "done"):
            self.assertEqual(waiting(checked, request, event("message_state", 2, of="r", state=state)), [])
        active = waiting(request, event("ack", 2, of=["r"]), event("message_state", 1, of="r", state="working"))
        self.assertEqual([(i["what"], i["hours"], i["tickets"]) for i in active], [("handed over docs/a @ aaaaaaaaaa", 3, ["FIX.1"])])

    def test_queued_package_preserves_handover_until_pickup(self):
        request = event("message", 3, id="r", request=True, to="coordinator",
                        text="LAND PLEASE: docs/a @ aaaaaaaaaa and PLEASE LAND docs/b @ bbbbbbbbbb")
        queued = event("queue", 2, package="p", branches=["docs/a"])
        data = dict(self.board([request, queued], []), branches=[branch("docs/a", 10), branch("docs/b", 10, "b" * 40), branch("other", 10, "c" * 40)])
        data["machines"][0]["queue"] = ["p docs/a"]
        found = status_board.queue(data, NOW)
        self.assertEqual(len(found["job queue"]), 1)
        self.assertEqual([r["what"] for r in found["waiting"]],
                         ["handed over docs/a @ aaaaaaaaaa", "handed over docs/b @ bbbbbbbbbb"])
        data["events"].append(event("package", 1, package="p", branches=["docs/a"], step="STARTED"))
        self.assertEqual(len(status_board.queue(data, NOW)["waiting"]), 1)

    def test_finished_slot_runs_remain_visible_between_samples(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            self.assertEqual(status.recent_slot_runs(folder), [])
            (folder / "runs.log").write_text("2026-12-16T00:01:02 waited=0.1 ran=1.2 code=0 peak=23 wt=x sha=y cmd=<draw>\n"
                                             "2026-12-16T00:01:03 waited=3 ran=- code=75 peak=- wt=x sha=y cmd=timeout\n")
            recent = status.recent_slot_runs(folder)
            self.assertEqual(len(recent), 1)
            html = status_page.slot_view(dict(machine="one", slots=dict(limit=6, occupied=0, held=[], recent=recent)))
            self.assertIn("1.2s", html)
            self.assertIn("&lt;draw&gt;", html)

    def test_running_and_waiting_are_longest_first_and_a_job_without_a_session_is_unknown(self):
        jobs = [{"name": "a", "minutes": 5, "what": "tools/quick_gate.sh", "session": "s1", "branch": "fix/FIX.1-x"},
                {"name": "b", "minutes": 50, "what": "tools/run_all.sh"},
                {"name": "c", "minutes": 9, "what": "tools/land_package.sh p", "branch": "fix/FIX.2-y", "waiting": True}]
        found = status_board.queue(self.board([], jobs), NOW)
        self.assertEqual(list(found), ["waiting", "waiting for a bake", "in progress", "landed", "job queue"])
        self.assertEqual([i["what"].split(":")[0] for i in found["in progress"]], ["b", "a"])
        first, second = found["in progress"]
        self.assertEqual((first["session"], first["track"], first["tickets"]), ("unknown", "unknown", []))
        self.assertEqual((second["session"], second["kind"], second["tickets"], second["track"], second["about"]),
                         ("Caves", "gate", ["FIX.1"], "Stabilize", "a title"))
        self.assertEqual(found["waiting"], [])
        self.assertEqual([(i["kind"], i["track"]) for i in found["job queue"]], [("landing", "bake track")])

    def test_one_preview_with_live_step_and_an_unrelated_preview(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            (folder / "logs").mkdir()
            (folder / "logs/land.log").write_text("[2p] people (bake/people)\n[8c] side tiles (bake/tiles)\n")
            log = folder / "launcher.log"
            log.write_text(f"preview_bake: output {folder} (the client reads it here)\n[land] bake/release.sh --run\n")
            (folder / "outer.job").write_text(f"42 100 1 {log} tools/preview_bake.sh")
            (folder / "preview-inner.job").write_text("43 200 1 - preview_bake ")
            (folder / "preview-other.job").write_text("44 300 1 - preview_bake --stale")
            with patch_status_env(JOBS_DIR=tmp), mock.patch.object(
                status, "started", side_effect={"42": "100", "43": "200", "44": "300"}.get
            ), mock.patch.object(status, "preview_launcher", side_effect=lambda pid, jobs: jobs["42"] if pid == "43" else None):
                jobs = status.jobs_here()
            self.assertEqual({j["name"] for j in jobs}, {"outer", "preview-other"})
            board = self.board([], jobs)
            running = status_board.queue(board, NOW)["in progress"]
            row = next(item for item in running if item["job"] == "outer")
            self.assertEqual((row["activity"], row["detail"]), ("Baking", "step 8c side tiles"))
            self.assertIn("step 8c side tiles", status_page.work_row(board, row, "in progress"))
            self.assertIs(status.preview_launcher(str(os.getpid()), {str(os.getppid()): row}), row)

    def test_preview_checks_and_capture_are_not_bakes(self):
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / "preview.log"
            for line, verb in (("[capture] room 1 into DIR", "Taking screenshots"),
                               ("[smoke] run on DIR", "Testing"), ("[world_verify] verify", "Testing"),
                               ("[verify] on DIR (no new bake)\n    done in 2 s", "Testing")):
                log.write_text(line)
                phase = status.preview_phase({"said": status.last_said(log)}, log, 1)
                self.assertEqual(status_board.activity({"phase": phase})[0], verb)
        for args in ("", " --no-bake --then=capture:1"):
            self.assertEqual(status_board.activity({"what": "preview_bake" + args})[0], "Running")

    def test_negative_bake_messages_and_checks_are_not_active_bakes(self):
        for phase, verb in (("Preflight checks", "Preparing"), ("No world bake needed", "Landing"),
                            ("Landing checks · no world bake needed", "Testing"), ("World bake requested", "Preparing"),
                            ("Godot checks finished · gate continues · no world bake needed", "Testing")):
            self.assertEqual(status_board.activity({"phase": phase})[0], verb)
        self.assertEqual(status_board.activity({"what": "tools/verify_capture.sh", "said": "capture after bake"})[0],
                         "Taking screenshots")
        self.assertEqual(status_board.stage_label("baking"), "landing")

    def test_package_launcher_uses_command_identity_and_confirmed_gate_phase(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp)
            (path / "steps.log").write_text("== 01:38 land.sh --gate --bake (merged: feat/topic)")
            (path / "land.log").write_text("land.sh: no bake needed: fresh\nquick_gate: tests: 2 of 2 passed\n")
            phase = status.package_phase(path)
            self.assertIn("no world bake needed", phase)
            self.assertIn("Godot checks finished", phase)
            (path / "steps.log").write_text("== 02:05 preflight: tools/preflight.sh")
            self.assertEqual(status.package_phase(path), "Preflight checks")
        jobs = [dict(name="coord-x", minutes=1, what="tools/land_package.sh --resume p feat/topic"),
                dict(name="package-p", minutes=1, what="land_package p", phase=phase),
                dict(name="coord-y", minutes=1, what="tools/land_package.sh other feat/other")]
        running = status_board.queue(self.board([], jobs), NOW)["in progress"]
        self.assertEqual([j["kind"] for j in running], ["landing", "landing"])
        self.assertIn(phase, running[0]["what"])
        self.assertIn("feat/topic", running[0]["what"])
        self.assertIn("other", running[1]["what"])

    def test_only_the_last_landings_are_shown_newest_first(self):
        events = [event("landed", 10 - n, branch=f"fix/FIX.{n}", landed=f"{n:010x}") for n in range(8)]
        found = status_board.queue(self.board(events, []), NOW)["landed"]
        self.assertEqual(len(found), status_board.LANDED_SHOWN)
        self.assertEqual(found[0]["tickets"], ["FIX.7"])
        self.assertEqual([i["hours"] for i in found], sorted(i["hours"] for i in found))

    def test_a_packages_landing_is_counted_once_and_excludes_dropped_branches(self):
        events = [event("landed", 2, branch="land/p", landed="da34561"),
                  event("package", 1, package="p", branch="land/p", branches=["fix/1", "fix/2"], step="LANDED da34561; dropped: fix/2")]
        found = status_board.queue(self.board(events, []), NOW)["landed"]
        self.assertEqual([(entry["what"], entry["tickets"]) for entry in found], [("package p", ["FIX.1"])])

    def test_landed_event_accepts_sha_fallback_and_skips_missing_commit(self):
        events = [event("landed", 1, branch="HEAD", package="p1", sha="4e798780dc", tickets="FEAT.685"),
                  event("landed", 2, branch="HEAD", package="p2")]
        found = status_board.recent_landings(events, 5)
        self.assertEqual([entry["sha"] for entry in found], ["4e798780dc"])

    def test_silent_machines_do_not_supply_live_jobs_or_sessions(self):
        board = self.board([], [{"name": "stopped", "minutes": 2}])
        board["machines"][0]["at"] = ago(3)
        self.assertEqual(status_board.queue(board, NOW)["in progress"], [])
        self.assertEqual(status_board.sessions_of(board, NOW), [])
        self.assertEqual(status_board.silent_machines(board["machines"], NOW)[0]["machine"], "one")

    def test_job_snapshot_reads_attribution_and_wait_state_for_the_current_job(self):
        with tempfile.TemporaryDirectory() as tmp:
            jobs = Path(tmp)
            (jobs / "queue").mkdir()
            began = int(NOW.timestamp()) - 120
            command = "tools/quick_gate.sh " + "x" * 100
            (jobs / "fresh.job").write_text(f"42 100 {began} - {command}")
            (jobs / "fresh.who").write_text(f"42 100 {began}\ns1\nfix-worktree\n")
            os.utime(jobs / "fresh.who", (began - 1, began - 1))
            (jobs / "queue" / "fresh").write_text("1000 42 100 waiting")
            (jobs / "reused.job").write_text(f"43 200 {began} - tools/run_all.sh")
            (jobs / "reused.who").write_text(f"43 199 {began}\nold\nold-worktree\n")
            os.utime(jobs / "reused.who", (began + 1, began + 1))
            (jobs / "queue" / "reused").write_text("1001 43 199 waiting")
            with patch_status_env(JOBS_DIR=tmp), mock.patch.object(
                status, "started", side_effect={"42": "100", "43": "200"}.get
            ), mock.patch.object(status_store, "now", return_value=NOW):
                found = status.jobs_here()
        self.assertEqual(found[0], {"name": "fresh", "minutes": 2, "what": command, "session": "s1",
                                    "folder": "fix-worktree", "waiting": True})
        self.assertNotIn("session", found[1])
        self.assertFalse(found[1]["waiting"])

    def test_a_job_snapshot_skips_invalid_queue_entries(self):
        with tempfile.TemporaryDirectory() as tmp:
            jobs = Path(tmp)
            queue = jobs / "queue"
            queue.mkdir()
            (jobs / "example.job").write_text(f"42 100 {int(NOW.timestamp())} - probe\n")
            with patch_status_env(JOBS_DIR=tmp), mock.patch.object(status, "started", return_value="100"):
                for bad in (b"", b"short", b"bad 42 100 waiting", b"1 42 100 waiting extra", b"\xff"):
                    with self.subTest(record=bad):
                        (queue / "example").write_bytes(bad)
                        job, = status.jobs_here()
                        self.assertFalse(job["waiting"])

    def test_the_job_runner_records_the_session_and_cleans_the_owner_record(self):
        with tempfile.TemporaryDirectory() as tmp:
            env = status_env(JOBS_DIR=tmp, MUME_RUN_RECORDS_DIR=str(Path(tmp) / "run-records"),
                             WORK_SLICE="0", NICE="0", GODOT_SLOT_PLAYER="0",
                             CODEX_THREAD_ID="thread", CLAUDE_CODE_SESSION_ID="outer",
                             PYTHONPATH=str(ROOT / "tools"))
            probe = 'import json, status; print(json.dumps(status.jobs_here()))'
            run = ["bash", "tools/job.sh", "run", "example", "--", sys.executable, "-B", "-c", probe]
            done = subprocess.run(run, env=env, cwd=ROOT, capture_output=True, text=True, timeout=10, check=True)
            job, = json.loads(done.stdout)
            self.assertEqual((job["session"], job["folder"]), ("thread", ROOT.name))

            env.update(CODEX_THREAD_ID="", CLAUDE_CODE_SESSION_ID="")
            done = subprocess.run(run, env=env, cwd=ROOT, capture_output=True, text=True, timeout=10, check=True)
            job, = json.loads(done.stdout)
            self.assertNotIn("session", job)
            owner = Path(tmp) / "example.who"
            self.assertEqual(owner.read_bytes(), b"")
            subprocess.run(["bash", "tools/job.sh", "clean", "--older=0"], env=env, cwd=ROOT, capture_output=True,
                           timeout=10, check=True)
            self.assertFalse(owner.exists())
            self.assertTrue((Path(tmp) / "old" / owner.name).is_file())

    def test_exclusive_import_reserves_the_configured_capacity_despite_old_lock_files(self):
        with tempfile.TemporaryDirectory() as tmp, mock.patch.object(status_store, "git", return_value=mock.Mock(stdout=tmp)), \
                mock.patch.object(status.subprocess, "run", return_value=mock.Mock(stdout="6")), \
                mock.patch.object(status_run_records, "locked_slots", return_value=list(range(12))):
            slots = status.runs_here()["slots"]
            self.assertEqual(slots["held"], list(range(6)))
            self.assertEqual(slots["occupied"], 6)

    def test_slots_count_held_work_locks_and_exclude_waiters_and_other_locks(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            for name in ("slot.1", "slot.2", "start.lock"):
                (folder / name).touch()
            (folder / "slot.3").symlink_to(folder / "gone")

            def device(name):
                file = (folder / name).stat()
                return f"{os.major(file.st_dev):02x}:{os.minor(file.st_dev):02x}:{file.st_ino}"

            locks = "\n".join(["", "1:", "1: FLOCK", "1: FLOCK ADVISORY WRITE 42 invalid 0 EOF",
                               f"1: FLOCK ADVISORY WRITE 42 {device('slot.1')} 0 EOF",
                               f"1: -> FLOCK ADVISORY WRITE 43 {device('slot.1')} 0 EOF",
                               f"2: POSIX ADVISORY WRITE 43 {device('slot.2')} 0 EOF",
                               f"3: FLOCK ADVISORY WRITE 42 {device('start.lock')} 0 EOF"])
            self.assertEqual(status_run_records.locked_slots(folder, locks), [1])

    def test_slot_holders_keep_minutes_and_gb_and_the_snapshot_keeps_godots(self):
        found = {
            "runs": [{"kind": "gate", "seconds": 120,
                      "slots": [{"folder": "", "slot": 0, "what": "door.gd", "seconds": 95, "gb": 2.5}]}],
            "folders": [{"name": "", "limit": 2, "held": [0]}],
            "waiters": [],
        }
        with tempfile.TemporaryDirectory() as tmp, \
                mock.patch.object(status_store, "git", return_value=mock.Mock(stdout=tmp)), \
                mock.patch.object(status.subprocess, "run", return_value=mock.Mock(stdout="6")), \
                mock.patch.object(status_run_records, "listed", return_value=found), \
                mock.patch.object(status, "godots_here", return_value=[{"kind": "game", "minutes": 1, "gb": 2.0, "in_slot": False}],
                                  create=True):
            got = status.runs_here()
        holder, = got["slots"]["holders"]
        self.assertEqual((holder["minutes"], holder["gb"]), (1, 2.5))
        self.assertIsInstance(got["godots"], list)
        self.assertEqual(got["godots"][0]["gb"], 2.0)

    def test_a_fault_in_the_list_of_runs_leaves_the_snapshot_with_the_reason(self):
        with tempfile.TemporaryDirectory() as tmp, \
                mock.patch.object(status_store, "git", return_value=mock.Mock(stdout=tmp)), \
                mock.patch.object(status.subprocess, "run", return_value=mock.Mock(stdout="6")), \
                mock.patch.object(status_run_records, "listed", side_effect=OSError("records unreadable")):
            got = status.runs_here()
        self.assertNotIn("runs", got)
        self.assertIn("records unreadable", got["runs_error"])


def unfiltered_env_uses(source: str, name: str) -> list[str]:
    found = []
    for node in ast.walk(ast.parse(source, filename=name)):
        if isinstance(node, ast.Attribute) and node.attr == "environ" and isinstance(node.value, ast.Name) and node.value.id == "os":
            found.append(f"{name}:{node.lineno}")
        elif isinstance(node, ast.ImportFrom) and node.module == "os" and any(alias.name == "environ" for alias in node.names):
            found.append(f"{name}:{node.lineno}")
    return found


class EnvironmentIsolation(unittest.TestCase):
    def test_status_env_drops_live_session_variables_and_keeps_explicit_overrides(self):
        base = {
            "PATH": "/usr/bin",
            "INDEMMA_SESSION_ID": "live-id",
            "INDEMMA_SESSION_NAME": "live-name",
            "INDEMMA_WAKE": "adapter",
            "INDEMMA_STATUS_REPO": "/live/repo",
            "INDEMMA_HARNESS": "codex",
            "INDEMMA_COORDINATOR_RUN": "1",
            "INDEMMA_EXTRA": "extra",
            "CLAUDE_CODE_SESSION_ID": "claude-id",
            "CLAUDE_PID": "999",
            "CODEX_THREAD_ID": "codex-thread",
            "CODEX_SESSION_ID": "codex-session",
        }
        cleaned = status_env({"INDEMMA_MACHINE": "one"}, base=base, CUSTOM="ok")
        self.assertEqual(cleaned, {"PATH": "/usr/bin", "INDEMMA_MACHINE": "one", "CUSTOM": "ok"})

    def test_patch_status_env_clears_live_session_identity_and_wake_mode(self):
        with patch_status_env(INDEMMA_SESSION_ID="live-test", INDEMMA_SESSION_NAME="live-test", INDEMMA_WAKE="adapter"):
            self.assertEqual(status_store.session(), {"session": "live-test", "name": "live-test"})
            self.assertTrue(status_wake.controller_wakes())
            with patch_status_env():
                self.assertEqual(status_store.session(), {"session": "", "name": ""})
                self.assertFalse(status_wake.controller_wakes())
            self.assertEqual(status_store.session(), {"session": "live-test", "name": "live-test"})

    def test_no_status_test_passes_os_environ_unfiltered(self):
        found = []
        for path in sorted((ROOT / "tests").glob("test_status_*.py")):
            found += unfiltered_env_uses(path.read_text(encoding="utf-8"), path.name)
        self.assertEqual(found, [], "use tests/status_support.py status_env() or patch_status_env() instead of os.environ")

    def test_the_env_rule_sees_the_shapes_it_forbids(self):
        for line in ('env = {**os.environ, "X": "1"}', 'env = dict(os.environ, X="1")', 'env = os.environ.copy()',
                     'mock.patch.dict(os.environ, {"X": "1"})', 'subprocess.run(["x"], env=os.environ)',
                     'from os import environ'):
            self.assertEqual(len(unfiltered_env_uses(line, "x")), 1, line)
        for line in ('env = status_env(X="1")', 'patch_status_env(X="1")', 'script = \'os.environ["CAPTURE"]\''):
            self.assertEqual(unfiltered_env_uses(line, "x"), [], line)


if __name__ == "__main__":
    unittest.main()
