"""The board as a page (tools/status_page.py, FEAT.583): its sections, what the events say shown as text, and the
server answering with the page."""
import http.client
import io
import sys
import threading
import unittest
from contextlib import closing
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import status_board  # noqa: E402
import status_page  # noqa: E402
import status_store  # noqa: E402

NOW = status_store.moment("2026-12-09T12:00:00Z")


def board(text: str = "plain") -> dict:
    return {"main": "abc", "notes": ["origin could not be fetched"], "records": [], "branches": [], "machines": [],
            "events": [{"at": "2026-12-09T11:00:00Z", "machine": "one", "kind": "note", "topic": "board", "text": text}]}


class Page(unittest.TestCase):
    def test_the_page_draws_its_sections_and_none_of_the_removed_ones(self):
        text = status_page.page(board(), NOW)
        for name in ("machines", "waits-on-you", "tickets", "landing", "sessions", "tracks", "landings"):
            self.assertIn(f'id="{name}"', text)
        for gone in ("slices in flight", "Topics (led", "lost?", "since "):
            self.assertNotIn(gone, text)
        self.assertIn("origin could not be fetched", text)

    def test_the_queue_shows_waiting_then_in_progress_then_landed(self):
        text = status_page.page(board(), NOW)
        self.assertLess(text.index("<h3>waiting"), text.index("<h3>in progress"))
        self.assertLess(text.index("<h3>in progress"), text.index("<h3>landed"))

    def test_a_session_card_holds_its_place_three_items_and_the_whole_backlog_behind_a_click(self):
        records = [{"id": f"FIX.{n}", "kind": "fix", "status": "open", "priority": "P1", "owner": "Caves", "title": f"FIX.{n} — item {n}"}
                   for n in range(1, 6)]
        machines = [{"machine": "one", "place": "the edit machine", "at": "2026-12-09T11:59:00Z", "sessions": [{"id": "s1", "name": "Caves"}]}]
        text = status_page.page({**board(), "records": records, "machines": machines}, NOW)
        card = text[text.index('<section id="sessions"'):]
        summary, whole = card.split("</summary>", 1)
        self.assertIn("the edit machine (one)", summary)
        self.assertEqual(summary.count("item "), status_board.BACKLOG_SHOWN)
        self.assertIn("+2 more", summary)
        self.assertIn("whole backlog", whole)
        self.assertEqual(whole.split("</details>", 1)[0].count("item "), 5)

    def test_words_from_an_event_are_shown_as_text_never_as_markup(self):
        said = "<script>alert(1)</script>"
        machines = [{"machine": "one", "at": "2026-12-09T11:59:00Z", "sessions": [{"id": "s1", "name": said}]}]
        text = status_page.page({**board(said), "machines": machines}, NOW)
        self.assertNotIn("<script>alert", text)
        self.assertIn("&lt;script&gt;", text)

    def test_open_questions_are_first_and_answers_and_replies_remain_in_their_threads(self):
        def message(ident, at, **fields):
            return {"kind": "message", "machine": "one", "at": f"2026-12-09T11:{at}:00Z", "id": ident, **fields}

        events = [
            message("earlier", "31", type="question", to="user", name="Tools", text="Earlier question?"),
            message("open", "38", type="question", to="user", name="Tools", text="Open question?", options=["First <pick>", "Second"]),
            message("clarification", "40", type="reply", parent="open", name="Sounds", text="More context"),
            message("answer", "42", type="answer", parent="earlier", to="s-tools", name="Operator", text="An answer"),
            {"kind": "note", "at": "2026-12-09T11:46:00Z", "machine": "one", "name": "Tools", "topic": "Board", "text": "Note for board"},
            message("news", "48", to="all", name="Sounds", topic="Release", text="Latest <broadcast>"),
            message("reaction", "50", type="reply", parent="news", name="Tools", text="Following up"),
        ]
        text = status_page.page({**board(), "events": events}, NOW)
        waiting, history = text.split('<section id="comms">', 1)
        self.assertLess(waiting.index("Open question?"), waiting.index("More context"))
        self.assertLess(waiting.index("First &lt;pick&gt; <b>Recommended"), waiting.index("Second"))
        self.assertNotIn("Earlier question?", waiting)
        self.assertLess(history.index("Latest &lt;broadcast&gt;"), history.index("Note for board"))
        self.assertLess(history.index("Latest &lt;broadcast&gt;"), history.index("Following up"))
        self.assertLess(history.index("Earlier question?"), history.index("An answer"))
        self.assertIn("Operator", history)
        self.assertIn(">12 min ago</time>", history)
        self.assertNotIn('<meta http-equiv="refresh"', text)
        self.assertNotIn('id="refresh"', text)

    def test_a_user_question_appears_in_communications_outside_waits_on_you(self):
        at = "2026-12-09T11:50:00Z"
        events = [{"kind": "message", "machine": "one", "at": at, "id": "user-ask",
                   "type": "question", "to": "all", "actor": "user", "text": "A question from the user?"},
                  {"kind": "message", "machine": "one", "at": at, "id": "session-ask",
                   "type": "question", "to": "all", "session": "s1", "text": "A question for the user?"}]
        text = status_page.page({**board(), "events": events}, NOW)
        waiting = text.split('<section id="waits-on-you"', 1)[1].split('</section>', 1)[0]
        communications = text.split('<section id="comms"', 1)[1].split('</section>', 1)[0]
        self.assertIn("1 communication questions", waiting)
        self.assertIn("A question for the user?", waiting)
        self.assertNotIn("A question from the user?", waiting)
        self.assertIn("A question from the user?", communications)


class Drawn(unittest.TestCase):
    def test_a_track_shows_its_tickets_by_their_stage(self):
        goals = "| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 1 | **Stabilize** (first) | FIX.1, FIX.2 and FIX.9 | Cities |\n\n" \
                "| Topic | What is still open | Tickets | Who |\n|---|---|---|---|\n| Caves | ways | FEAT.3 | Caves |\n"
        records = [{"id": "FIX.1", "kind": "fix", "status": "done", "priority": "P2", "title": "FIX.1 — one"},
                   {"id": "FIX.2", "kind": "fix", "status": "open", "stage": "gate", "priority": "P2", "title": "FIX.2 — two"},
                   {"id": "FEAT.3", "kind": "feature", "status": "open", "priority": "P2", "title": "FEAT.3 — three"}]
        found = status_board.tracks(goals, records)
        self.assertEqual([(t["level"], t["name"], t["who"]) for t in found], [("goal", "Stabilize", "Cities"), ("topic", "Caves", "Caves")])
        self.assertEqual([(t["id"], t["column"]) for t in found[0]["tickets"]], [("FIX.1", "closed"), ("FIX.2", "gate"), ("FIX.9", "unknown")])
        text = status_page.page({**board(), "records": records, "goals": goals}, NOW)
        for expected in ("Stabilize", "1 of 3 closed", "FIX.2</span> two", "stage <b>gate</b>", "FEAT.3</span> three"):
            self.assertIn(expected, text)

    def test_landings_fold_by_package_with_the_tickets_the_landing_named(self):
        log = "\n".join(["c3\t300\tPipeline: landed tickets to shots (FIX.1 PERF.2)",
                         "c2\t200\tMerge remote-tracking branch 'origin/fix/b' into land/one",
                         "c1\t100\tMerge remote-tracking branch 'origin/fix/a' into land/one",
                         "c0\t50\tMerge remote-tracking branch 'origin/fix/z' into land/zero"])
        found = status_board.landings_of(log)
        self.assertEqual([(p["package"], p["branches"], p["tickets"]) for p in found],
                         [("zero", ["fix/z"], []), ("one", ["fix/a", "fix/b"], ["FIX.1", "PERF.2"])])
        text = status_page.page({**board(), "landings": [{**found[1], "at": int(NOW.timestamp()) - 3600}]}, NOW)
        self.assertIn("fix/a, fix/b", text)
        self.assertIn("2 branch(es) landed", text)

    def test_only_named_work_merges_are_counted(self):
        log = "\n".join(["c6\t600\tPipeline: landed tickets to shots (FIX.1)",
                         "c5\t550\tv0.2.1: merge a1b2c3d4",
                         "c4\t500\tv0.2.1: merge fix/release abc123",
                         "c3\t350\tMerge main into land/one",
                         "c2\t300\tMerge fix/another into land/one",
                         "c1\t200\tMerge remote-tracking branch 'origin/fix/quoted' into land/one"])
        self.assertEqual([(p["package"], p["branches"]) for p in status_board.landings_of(log)],
                         [("one", ["fix/quoted", "fix/another"]), ("v0.2.1", ["fix/release"])])

    def test_a_range_of_tickets_on_the_goals_page_names_each_of_them(self):
        goals = "| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 1 | **Stabilize** | FIX.7-9 | all |\n"
        self.assertEqual([t["id"] for t in status_board.tracks(goals, [])[0]["tickets"]], ["FIX.7", "FIX.8", "FIX.9"])

    def test_bare_numbers_after_a_ticket_take_its_kind(self):
        goals = "| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 1 | **Release** | FEAT.418, 424, 425, FIX.760, PERF.50 (PERF.14, 3), FEAT.456/457 | all |\n"
        self.assertEqual([t["id"] for t in status_board.tracks(goals, [])[0]["tickets"]],
                         ["FEAT.418", "FEAT.424", "FEAT.425", "FIX.760", "PERF.50", "PERF.14", "PERF.3", "FEAT.456", "FEAT.457"])

    def test_the_topics_sit_inside_the_goal_that_holds_them(self):
        goals = "| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 1 | **Stabilize** | FIX.1 | a |\n| 2 | **Finish the unfinished topics** | | b |\n\n" \
                "| Topic | What is still open | Tickets | Who |\n|---|---|---|---|\n| Caves | ways | FEAT.3 | Caves |\n"
        text = status_page.tracks({**board(), "goals": goals}, NOW)
        inside = text[text.index("Finish the unfinished topics"):]
        self.assertIn("Caves", inside[: inside.index("</details></div></details>") + 1])
        self.assertNotIn("Caves", text[: text.index("Finish the unfinished topics")])

    def test_a_group_table_counts_as_topics_of_the_unfinished_goal(self):
        goals = "| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 2 | **Finish the unfinished topics** | | b |\n\n" \
                "| Group | What is still open | Tickets | Who |\n|---|---|---|---|\n| Caves | ways | FEAT.3 | Caves |\n"
        found = status_board.tracks(goals, [])
        self.assertEqual([(t["level"], t["name"]) for t in found], [("goal", "Finish the unfinished topics"), ("topic", "Caves")])

    def test_the_landing_section_holds_what_runs_what_waits_and_what_landed(self):
        sha = "a" * 40
        events = [{"at": "2026-12-09T10:00:00Z", "machine": "one", "kind": "handover", "branch": "fix/a", "sha": sha, "result": "ok", "name": "Caves", "session": "s1"},
                  {"at": "2026-12-09T10:00:00Z", "machine": "one", "kind": "handover", "branch": "fix/b", "sha": sha, "result": "ok"},
                  {"at": "2026-12-09T10:30:00Z", "machine": "one", "kind": "queue", "branch": "fix/b", "package": "p"}]
        branches = [{"name": "fix/a", "sha": sha, "committed": 0}, {"name": "fix/b", "sha": sha, "committed": 0}]
        machines = [{"machine": "one", "at": "2026-12-09T11:59:00Z", "package": "p: baking", "queue": ["q fix/c"], "memory_free_gb": 2,
                     "memory_total_gb": 30, "disk_free_gb": 90, "disk_total_gb": 900, "load": 3.0, "cores": 12,
                     "sessions": [{"id": "s1", "name": "Caves", "status": "busy"}],
                     "godots": [{"kind": "screenshots", "folder": "mume3d-caves", "what": "capture.gd", "minutes": 4, "gb": 6.8}] * 2,
                     "slots": {"limit": 2, "occupied": 1, "waiting": 3, "longest_wait": 11,
                               "holders": [{"minutes": 12, "gb": 12.0, "what": "godot_slot.sh run_all.sh"}]},
                     "jobs": [{"name": "gate-a", "minutes": 2, "what": "quick_gate", "session": "s1"}]}]
        full = {**board(), "events": events, "branches": branches, "machines": machines}
        found = status_board.queue(full, NOW)
        self.assertEqual(([i["what"] for i in found["in progress"]], [i["what"] for i in found["waiting"]]),
                         (["gate-a: quick_gate"], ["handed over fix/a @ aaaaaaaaaa", "queued package q fix/c"]))
        text = status_page.page(full, NOW)
        for expected in ("tests · Caves", "queued package q fix/c", "landing · Caves", "memory low", "Sessions: 1 open, 1 working", "1 of 2 slots, 3 waiting for one",
                         "<b>screenshots</b> mume3d-caves", "<b>job</b> gate-a",
                         "3 wait for a slot, the longest 11 min, and 1 of 2 are unoccupied", "<b>holds a slot</b> 12 min, 12.0 GB", "last event: handover fix/a"):
            self.assertIn(expected, text)


class Connection:
    def __init__(self, path):
        self.request = io.BytesIO(f"GET {path} HTTP/1.0\r\n\r\n".encode())
        self.response = io.BytesIO()

    def makefile(self, mode, buffering):
        return self.request

    def sendall(self, data):
        self.response.write(data)


class Served(unittest.TestCase):
    def setUp(self):
        self.calls = 0

        def collect():
            self.calls += 1
            return board()

        source = status_page.Source(collect=collect)
        try:
            self.served = status_page.server(source, "127.0.0.1", 0)
        except PermissionError:
            self.served = None
            self.handler = status_page.handler(source)
        else:
            self.addCleanup(self.served.server_close)
            thread = threading.Thread(target=self.served.serve_forever, kwargs={"poll_interval": 0.01}, daemon=True)
            thread.start()
            self.addCleanup(thread.join, 2)
            self.addCleanup(self.served.shutdown)

    def get(self, path, status=200):
        if self.served:
            with closing(http.client.HTTPConnection(*self.served.server_address, timeout=2)) as connection:
                connection.request("GET", path)
                response = connection.getresponse()
                code, headers, body = response.status, response.headers, response.read()
        else:
            connection = Connection(path)
            self.handler(connection, ("127.0.0.1", 0), None)
            head, body = connection.response.getvalue().split(b"\r\n\r\n", 1)
            first, _, rest = head.partition(b"\r\n")
            code, headers = int(first.split()[1]), http.client.parse_headers(io.BytesIO(rest + b"\r\n\r\n"))
        self.assertEqual(code, status)
        if status == 200:
            self.assertEqual(headers["Content-Type"], "text/html; charset=utf-8")
            self.assertEqual(headers["Content-Length"], str(len(body)))
        return body.decode()

    def test_the_server_answers_with_the_page_and_collects_once_while_it_is_fresh(self):
        for _ in range(2):
            page = self.get("/")
            self.assertIn("Indemma status", page)
            self.assertIn('<meta http-equiv="refresh"', page)
        self.assertEqual(self.calls, 1)

    def test_the_refresh_button_collects_again_at_once(self):
        for path in ("/", "/?now="):
            self.assertIn('id="refresh"', self.get(path))
        self.assertEqual(self.calls, 2)

    def test_the_reader_can_pause_refresh_and_refresh_once_while_paused(self):
        page = self.get("/?pause=&now=")
        self.assertNotIn('<meta http-equiv="refresh"', page)
        self.assertIn('name="pause"', page)
        self.assertIn("Resume", page)

    def test_any_other_path_is_not_found(self):
        self.get("/events", status=404)


if __name__ == "__main__":
    unittest.main()
