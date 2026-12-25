"""The board as a page (tools/status_page.py, FEAT.583): its tabs and sections, what the events say shown as text, the
server answering with the page, and a message the user sends from it reaching the receiver's inbox."""
import datetime
import http.client
import http.server
import io
import json
import re
import socket
import sys
import threading
import time
import unittest
import urllib.parse
from contextlib import closing
from functools import partial
from unittest import mock
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import status  # noqa: E402
import status_board  # noqa: E402
import status_messages  # noqa: E402
import status_overview  # noqa: E402
import status_page  # noqa: E402
import status_store  # noqa: E402

NOW = status_store.moment("2026-12-09T12:00:00Z")


def board(text: str = "plain") -> dict:
    return {"main": "abc", "notes": ["origin could not be fetched"], "records": [], "branches": [], "machines": [],
            "events": [{"at": "2026-12-09T11:00:00Z", "machine": "one", "kind": "note", "topic": "board", "text": text}]}


class Page(unittest.TestCase):
    def test_team_waits_and_checks_stay_off_the_overview(self):
        base = dict(at="2026-12-09T11:59:00Z", machine="one", session="lead")
        events = [dict(base, kind="session", state="working", blocked="Coordinator integration."),
                  dict(base, kind="message", id="a", to="coordinator", request=True, about="FIX.1", text="Land"),
                  dict(base, kind="message_state", of="a", state="blocked", text="Internal gate note"),
                  dict(base, kind="verdict", ticket="FIX.1", verdict="accepted")]
        for side in ("worker", "advisor"):
            events.extend([dict(base, kind="message", actor="tool", id=side, checkpoint="review", side=side,
                                topic="Mine cart review", to="worker", request=True, text="Check"),
                           dict(base, kind="message_state", of=side, state="done", text="Checked")])
        data = dict(board(), events=events, records=[dict(id="FIX.1", title="Mine cart", status="done")])
        text = status_page.status_overview.issues(data, NOW, True)
        self.assertNotIn('id="team-followup"', text)
        self.assertEqual(text, "")
        for value in ("Coordinator integration.", "Internal gate note", "Mine cart review", "0 open · 1 complete"):
            self.assertNotIn(value, text)
        journal = status_page.status_worker_ui.journal(data)
        self.assertNotIn("Internal gate note", journal)
        self.assertIn("Accepted", journal)
        self.assertIn("FIX.1 · Mine cart", journal)
        events.append(dict(base, kind="note", topic="Maps", handoff=True, done="Cart fits", blocked="Old wait"))
        journal = status_page.status_worker_ui.journal(data)
        self.assertIn("Cart fits", journal)
        self.assertNotIn("Old wait", journal.split("<details>")[0])
        self.assertIn("Old wait", journal.split("<details>")[1])
        events.append(dict(base, kind="message_state", of="a", state="done"))
        self.assertNotIn("Internal gate note", status_page.status_overview.issues(data, NOW))

    def test_the_page_shows_no_provider_or_model_reading_and_keeps_message_addresses(self):
        rows = [{"id": "native", "name": "Run", "harness": "codex", "model": "model-<a>"},
                {"id": "idle", "name": "Small arch", "harness": "claude", "status": "idle", "live_idle": True},
                {"id": "old", "name": "Finished", "harness": "codex", "model": "past", "status": "closed"}]
        event = {"kind": "session", "machine": "one", "at": NOW.strftime(status_store.STAMP), "session": "lead",
                 "harness_session": "native", "state": "working", "name": "Coordinator"}
        data = {**board(), "machines": [{"machine": "one", "at": NOW.strftime(status_store.STAMP), "sessions": rows}], "events": [event]}
        text = status_page.page(data, NOW, token="t")
        for gone in ("Codex", "Claude", "model-", "past", "session-agent"):
            self.assertNotIn(gone, text)
        receivers = dict(status_page.receivers_of(data, NOW))
        self.assertIn("lead", receivers)
        self.assertNotIn("native", receivers)


    def test_idle_offline_machine_is_quiet_but_missing_work_or_service_is_visible(self):
        machine = {"machine": "laptop", "place": "the edit machine", "at": "2026-12-09T08:00:00Z",
                   "memory_free_gb": 1, "sessions": [{"id": "stopped", "status": "working"}]}
        data = {**board(), "machines": [machine]}
        self.assertEqual(status_board.attention(data, NOW), [])
        text = status_page.machines(data, NOW)
        self.assertIn("Offline", text)
        self.assertNotIn("memory low", text)
        for key, value in (("jobs", [{"name": "bake"}]), ("queue", ["gate"]), ("package", "batch"),
                           ("service", {"state": "online"}), ("place", "the test machine")):
            with self.subTest(key=key):
                data["machines"] = [{**machine, key: value}]
                self.assertEqual(len(status_board.attention(data, NOW)), 1)

    def test_closed_runs_and_working_requests_are_not_issues(self):
        base = {"at": "2026-12-09T11:59:00Z", "machine": "one"}
        events = [{**base, "kind": "session", "session": "old", "state": "closed", "blocked": "Old hold"},
                  {**base, "kind": "note", "topic": "Track", "handoff": True, "blocked": "Historical note"},
                  {**base, "kind": "message", "id": "a", "to": "coordinator", "request": True, "text": "Land branch"},
                  {**base, "kind": "message_state", "of": "a", "state": "working", "text": "Gate running"}]
        data = {**board(), "events": events}
        self.assertEqual(status_board.attention(data, NOW), [])
        self.assertIn("Gate running", status_page.page(data, NOW))
        events.append({**base, "kind": "message_state", "of": "a", "state": "blocked", "text": "Needs a merge"})
        data["service"] = {"state": "degraded", "coordinator": {"failed": True}}
        text = status_page.page(data, NOW)
        self.assertEqual(len(status_board.attention(data, NOW)), 3)
        self.assertNotIn('id="issues"', text)
        events.append({**base, "kind": "message_state", "of": "a", "state": "blocked", "text": "Needs the user's choice of texture"})
        text = panels(status_page.page(data, NOW))["acceptance"]["text"]
        self.assertIn("1 new · 1 open", text)
        self.assertIn("the user&#x27;s choice", text.split('id="issues"', 1)[1].split("</section>", 1)[0])
        events.append({**base, "kind": "message_state", "of": "a", "state": "done"})
        self.assertEqual(len(status_board.attention(data, NOW)), 2)
        self.assertNotIn('id="issues"', status_page.page(data, NOW))


    def test_only_confirmed_sessions_count_in_the_overview_cards_and_topics(self):
        rows = [{"id": "old", "name": "Old chat", "status": "unknown", "updated": NOW.timestamp()},
                {"id": "busy", "name": "Bake", "status": "working", "updated": NOW.timestamp()},
                {"id": "idle", "name": "Small arch", "status": "idle", "live_idle": True, "updated": 1},
                {"id": "done", "name": "Finished", "status": "closed", "updated": NOW.timestamp()}]
        data = {**board(), "machines": [{"machine": "one", "at": "2026-12-09T11:59:00Z",
                                         "sessions": [dict(row, topics=["Track"]) for row in rows]}]}
        text = status_page.page(data, NOW)
        self.assertIn("2 open · 1 working", text)
        self.assertIn("1 unconfirmed · 1 archived", text)
        self.assertNotIn("Unconfirmed sessions", text)
        track = next(row for row in status_board.topic_reports(data, NOW) if row["name"] == "Track")
        self.assertEqual({row["id"] for row in track["sessions"]}, {"idle", "busy"})

    def test_the_page_draws_its_sections_and_none_of_the_removed_ones(self):
        text = status_page.page(board(), NOW)
        for name in ("machines", "accept", "tickets", "landing", "machine-board", "work", "session-stats", "ticket-states", "tracks", "landings"):
            self.assertIn(f'id="{name}"', text)
        for gone in ("slices in flight", "Topics (led", "lost?", "since "):
            self.assertNotIn(gone, text)
        for gone in ("Accounts", "5h", "weekly", "capacity"):
            self.assertNotIn(gone, text)
        self.assertIn("origin could not be fetched", text)

    def test_the_landings_tab_shows_the_two_queues_then_machines_then_landed(self):
        text = status_page.page(board(), NOW)
        self.assertLess(text.index('id="landing"'), text.index('id="machine-board"'))
        self.assertLess(text.index('id="machine-board"'), text.index('id="landings"'))
        landing = text.split('<section id="landing"', 1)[1].split("</section>", 1)[0]
        self.assertIn('<div class="queues">', landing)
        self.assertLess(landing.index('id="normal-queue"'), landing.index('id="bake-queue"'))
        self.assertIn("Without a bake", landing)
        self.assertIn("Next bake", landing)
        self.assertIn("Waiting", landing)

    def test_the_overview_lists_work_by_track_and_topic_once_with_state_since_and_detail(self):
        goals = ("| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 1 | **Stabilize** | FIX.1, FIX.2, FIX.3, FIX.4, FIX.5 | Caves |\n\n"
                 "| Topic | What is still open | Tickets | Who |\n|---|---|---|---|\n| Caves | ways | FIX.1 | Caves |\n")
        records = [
            {"id": "FIX.1", "kind": "fix", "status": "open", "stage": "in-progress", "priority": "P1", "owner": "Caves",
             "title": "FIX.1 — doorway", "branch": "fix/1", "assignment": {"session": "s1", "name": "Caves", "started": "2026-12-09T10:00:00Z"}},
            {"id": "FIX.2", "kind": "fix", "status": "open", "stage": "handed-over", "priority": "P2", "owner": "Doors", "title": "FIX.2 — frame"},
            {"id": "FIX.3", "kind": "fix", "status": "open", "stage": "user", "priority": "P2", "owner": "Doors", "title": "FIX.3 — portrait"},
            {"id": "FIX.4", "kind": "fix", "status": "open", "stage": "in-progress", "priority": "P3", "owner": "Caves",
             "title": "FIX.4 — oven", "branch": "fix/4"},
            {"id": "FIX.5", "kind": "fix", "status": "open", "stage": "in-progress", "priority": "P3", "owner": "Caves",
             "title": "FIX.5 — turnstile", "branch": "fix/5"},
        ]
        events = [{"kind": "stage", "ticket": ident, "stage": row["stage"], "branch": row.get("branch", ""),
                   "at": "2026-12-09T11:00:00Z", "machine": "one"} for ident, row in zip(("FIX.2", "FIX.3"), records[1:3], strict=True)]
        machines = [{"machine": "one", "at": "2026-12-09T11:59:00Z",
                     "sessions": [{"id": "s1", "name": "Caves", "status": "working", "updated": NOW.timestamp()},
                                  {"id": "s2", "name": "Loose", "status": "working", "updated": NOW.timestamp()}],
                     "runs": [{"kind": "gate", "seconds": 120, "branches": ["fix/1"], "session": "s1"},
                              {"kind": "bake", "seconds": 60, "branches": ["fix/4"], "session": "s1"},
                              {"kind": "gate", "seconds": 30, "branches": ["fix/5"], "session": "s1", "for": "a gate token, 2 ahead",
                               "wait_seconds": 30}]}]
        workers = {"settings": {"limit": 1}, "jobs": [{"ticket": "FIX.1", "state": "running", "topic": "Caves"}]}
        data = {**board(), "records": records, "goals": goals, "machines": machines, "events": events, "workers": workers}
        text = status_page.page(data, NOW, token="t")
        work = text.split('<section id="work"', 1)[1].split("</section>", 1)[0]
        self.assertIn("Stabilize · Caves", work)
        self.assertIn("Stabilize", work)
        for title in ("doorway", "frame", "portrait", "oven", "turnstile"):
            self.assertEqual(work.count(title), 1, title)
        for state in ("testing", "waiting to land", "waits on the user", "baking", "waiting for a gate"):
            self.assertIn(state, work)
        self.assertIn("since", work)
        self.assertNotIn("session Caves", work)
        self.assertIn("worker running", work)
        self.assertNotIn("data-prio", work)
        self.assertNotIn("Sessions:", text)
        self.assertNotIn("Loose", panels(text)["overview"]["text"])

    def test_the_send_route_remains_the_session_id_without_a_session_card(self):
        title = "Provider prompt " * 40
        machines = [{"machine": "one", "place": "the test machine", "at": "2026-12-09T11:59:00Z",
                     "sessions": [{"id": "s1", "name": title, "status": "idle", "updated": NOW.timestamp(), "topics": ["Bake track"]}]}]
        data = {**board(), "machines": machines}
        receivers = dict(status_page.receivers_of(data, NOW))
        self.assertIn("s1", receivers)
        self.assertNotIn(title, receivers)
        self.assertNotIn('class="quick"', status_page.page(data, NOW, token="t"))

    def test_tickets_nobody_works_on_are_counted_apart_from_set_aside_ones_and_listed_by_priority(self):
        rows = [("FIX.1", "open", "P2"), ("FIX.2", "open", "P0"), ("FIX.3", "parked", "P1"), ("FIX.4", "needs-verification", "P1")]
        records = [{"id": i, "kind": "fix", "status": st, "priority": pr, "title": f"{i} — t"} for i, st, pr in rows]
        text = status_page.page({**board(), "records": records}, NOW)
        table = text.split('<section id="tickets"', 1)[1].split("</tbody>", 1)[0]
        self.assertRegex(table, r'fixes</th><td class="number">2</td><td class="number">0</td><td class="number">0</td><td class="number">0</td><td class="number">0</td><td class="number">0</td><td class="number"[^>]*>2</td>')
        listed = text[text.index("Open tickets"):]
        self.assertIn("fixes: 2 open (P0 1, P2 1)", listed)
        self.assertLess(listed.index("FIX.2"), listed.index("FIX.1"))
        self.assertNotIn("FIX.3", listed.split("</details>", 1)[0])

    def test_a_question_to_the_user_shows_its_options_a_you_decide_button_and_an_answer_field_on_the_served_page(self):
        ask = {"kind": "message", "machine": "one", "at": "2026-12-09T11:00:00Z", "id": "q9", "type": "question", "to": "user",
               "session": "s-caves", "name": "Caves", "text": "Ship?", "options": ["Yes", "No"]}
        reply = {"kind": "message", "machine": "one", "at": "2026-12-09T11:10:00Z", "id": "m9", "to": "user", "session": "s-caves",
                 "name": "Caves", "text": "fyi"}
        text = status_page.page({**board(), "events": [ask, reply]}, NOW, token="t")
        form = text[text.index('<form class="inline" data-parent="q9"'):]
        form = form[:form.index("</form>")]
        for choice in ("Yes", "No", "You decide"):
            self.assertIn(f'data-pick="{choice}"', form)
        self.assertIn('data-kind="answer"', form)
        self.assertIn('<input name="text"', form)
        self.assertNotIn('data-kind="reply"', text)
        self.assertIn('data-respond="reply" data-parent="m9"', text)
        self.assertNotIn('class="inline"', status_page.page({**board(), "events": [ask]}, NOW))

    def test_an_old_snapshot_with_capacity_and_without_runs_does_not_crash(self):
        machine = {"machine": "old", "place": "the edit machine", "at": "2026-12-09T11:59:00Z",
                   "capacity": {"codex": {"installed": True, "windows": {"5h": {"used": 10, "reset": 9999999999, "at": 1}}}},
                   "slots": {"limit": 2, "occupied": 1, "held": [1], "waiting": 0, "longest_wait": 0,
                             "holders": [{"slot": 1, "seconds": 30, "what": "old run"}]},
                   "jobs": [{"name": "gate-a", "minutes": 1, "what": "tools/quick_gate.sh"}],
                   "sessions": [{"id": "s1", "name": "Caves", "status": "idle", "updated": NOW.timestamp()}]}
        text = status_page.page({**board(), "machines": [machine]}, NOW)
        self.assertIn("the edit machine", text)
        self.assertIn("not reported", text)
        for gone in ("5h", "weekly", "Codex", "CLI", "capacity"):
            self.assertNotIn(gone, text)

    def test_the_layout_editor_is_a_served_button_that_starts_it_only_by_post(self):
        self.assertNotIn('<button type="button" data-layout-editor>', status_page.page(board(), NOW))
        live = status_page.page(board(), NOW, token="t")
        self.assertIn('<button type="button" data-layout-editor>', live)
        self.assertNotIn('href="/layout-editor"', live)
        with mock.patch.object(status_page, "launch_layout_editor", return_value="http://127.0.0.1:8765/") as launch:
            source = status_page.Source(collect=board, say=lambda: None)
            served = status_page.server(source, "127.0.0.1", 0)
            thread = threading.Thread(target=served.serve_forever, kwargs={"poll_interval": 0.01}, daemon=True)
            thread.start()
            self.addCleanup(served.server_close)
            self.addCleanup(served.shutdown)
            port = served.server_address[1]
            with closing(http.client.HTTPConnection("127.0.0.1", port, timeout=2)) as connection:
                connection.request("GET", "/layout-editor", headers={"Host": f"127.0.0.1:{port}"})
                reply = connection.getresponse()
                self.assertEqual(reply.status, 405)
                reply.read()
            launch.assert_not_called()
            def post(token, headers=None):
                body = json.dumps({"token": token})
                head = {"Content-Type": "application/json", "Host": f"127.0.0.1:{port}", **(headers or {})}
                with closing(http.client.HTTPConnection("127.0.0.1", port, timeout=2)) as connection:
                    connection.request("POST", "/layout-editor", body, head)
                    reply = connection.getresponse()
                    return reply.status, reply.getheader("Location"), reply.read().decode()
            self.assertEqual(post("wrong")[0], 403)
            self.assertEqual(post(source.token, headers={"Origin": "http://evil.example"})[0], 403)
            self.assertEqual(post(source.token, headers={"Sec-Fetch-Site": "cross-site"})[0], 403)
            self.assertEqual(post(source.token, headers={"Host": "evil.example"})[0], 403)
            launch.assert_not_called()
            self.assertEqual(post(source.token, headers={"Origin": f"http://127.0.0.1:{port}", "Sec-Fetch-Site": "same-origin"}),
                             (200, None, "http://127.0.0.1:8765/"))
            launch.assert_called_once_with()

    def test_a_failed_layout_editor_start_is_a_plain_error_not_a_redirect(self):
        with mock.patch.object(status_page, "launch_layout_editor",
                               side_effect=status_page.LayoutEditorError("Layout editor did not start on port 8765.")):
            source = status_page.Source(collect=board, say=lambda: None)
            served = status_page.server(source, "127.0.0.1", 0)
            thread = threading.Thread(target=served.serve_forever, kwargs={"poll_interval": 0.01}, daemon=True)
            thread.start()
            self.addCleanup(served.server_close)
            self.addCleanup(served.shutdown)
            port = served.server_address[1]
            body = json.dumps({"token": source.token})
            with closing(http.client.HTTPConnection("127.0.0.1", port, timeout=2)) as connection:
                connection.request("POST", "/layout-editor", body,
                                   {"Content-Type": "application/json", "Host": f"127.0.0.1:{port}"})
                reply = connection.getresponse()
                said = reply.read().decode()
                self.assertEqual(reply.status, 503)
                self.assertIsNone(reply.getheader("Location"))
                self.assertTrue(reply.getheader("Content-Type").startswith("text/plain"))
                self.assertEqual(said, "Layout editor did not start on port 8765.")

    def test_legacy_multi_recipient_messages_have_unique_disclosure_ids(self):
        event = {"kind": "message", "machine": "one", "at": "2026-12-09T11:00:00Z", "id": "legacy", "text": "Long message " * 100}
        text = status_page.page({**board(), "events": [{**event, "to": "first"}, {**event, "to": "second"}]}, NOW)
        ids = re.findall(r' id="([^"]+)"', text)
        self.assertEqual(len(ids), len(set(ids)))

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
        waiting = text.split('<section id="waits-on-you"', 1)[1].split('</section>', 1)[0]
        history = text.split('<section id="comms">', 1)[1].split('<div class="tab-panel" id="panel-acceptance"', 1)[0]
        self.assertLess(waiting.index("Open question?"), waiting.index("More context"))
        self.assertLess(waiting.index("First &lt;pick&gt; <b>Recommended"), waiting.index("Second"))
        self.assertNotIn("Earlier question?", waiting)
        self.assertIn("Note for board", history)
        self.assertLess(history.index("Latest &lt;broadcast&gt;"), history.index("Following up"))
        self.assertLess(history.index("Earlier question?"), history.index("An answer"))
        self.assertIn("Operator", history)
        self.assertIn(">12 min ago</time>", history)
        self.assertNotIn('data-refresh=', text)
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
        self.assertIn('<h2>Questions from sessions</h2><span class="dim">1</span>', waiting)
        self.assertIn("A question for the user?", waiting)
        self.assertNotIn("A question from the user?", waiting)
        self.assertIn("A question from the user?", communications)


class WorkOverview(unittest.TestCase):
    def test_machine_jobs_waiting_for_a_slot_are_not_waiting_to_land(self):
        records = [{"id": f"FIX.{n}", "kind": "fix", "title": f"FIX.{n} — title", "status": "open", "priority": "P2"}
                   for n in range(1, 5)]
        events = [
            {"at": "2026-12-09T11:00:00Z", "machine": "one", "kind": "queue", "package": "p", "branches": ["fix/a"],
             "name": "Caves", "session": "s1"},
            {"at": "2026-12-09T11:00:00Z", "machine": "one", "kind": "stage", "ticket": "FIX.1", "branch": "fix/a",
             "stage": "handed-over"},
            {"at": "2026-12-09T11:00:00Z", "machine": "one", "kind": "stage", "ticket": "FIX.2", "branch": "fix/b",
             "stage": "gate"},
            {"at": "2026-12-09T11:00:00Z", "machine": "one", "kind": "stage", "ticket": "FIX.3", "branch": "fix/c",
             "stage": "gate"},
            {"at": "2026-12-09T11:00:00Z", "machine": "one", "kind": "stage", "ticket": "FIX.4", "branch": "feat/d",
             "stage": "package"},
        ]
        machine = {"machine": "one", "at": "2026-12-09T11:59:00Z", "queue": ["p fix/a"], "sessions": [],
                   "jobs": [
                       {"name": "gate-b", "what": "tools/quick_gate.sh", "minutes": 5, "branch": "fix/b", "session": "s1",
                        "waiting": True, "wait_seconds": 300},
                       {"name": "bake-c", "what": "bake/release.sh", "minutes": 2, "branch": "fix/c", "session": "s1"},
                       {"name": "package-p", "what": "tools/land_package.sh p feat/d", "phase": "Testing · Godot checks",
                        "minutes": 1, "branch": "feat/d", "session": "s1"},
                   ]}
        data = {**board(), "records": records, "events": events, "machines": [machine]}
        found = status_overview.ticket_work(data, NOW)
        self.assertEqual(found["FIX.1"]["state"], "waiting to land")
        self.assertEqual(found["FIX.2"]["state"], "waiting for a slot")
        self.assertEqual(found["FIX.3"]["state"], "baking")
        self.assertEqual(found["FIX.4"]["state"], "testing")

    def test_a_ticket_queued_for_a_managed_worker_is_listed_as_work(self):
        records = [{"id": "FIX.1", "kind": "fix", "title": "FIX.1 — title", "status": "open", "priority": "P2"}]
        workers = {"jobs": [{"ticket": "FIX.1", "state": "queued", "topic": "Doors", "queued": NOW.timestamp() - 600}]}
        data = {**board(), "records": records, "workers": workers}
        found = status_overview.ticket_work(data, NOW)
        self.assertIn("FIX.1", found)
        self.assertEqual(found["FIX.1"]["state"], "waiting for a worker")
        self.assertIn("worker queued", found["FIX.1"]["details"])
        self.assertEqual(found["FIX.1"]["since"], NOW - datetime.timedelta(seconds=600))
        text = status_page.page(data, NOW)
        work = text.split('<section id="work"', 1)[1].split("</section>", 1)[0]
        self.assertIn("FIX.1", work)
        self.assertIn("worker queued", work)

    def test_a_session_mentions_only_whole_ticket_ids(self):
        records = [{"id": "FIX.1", "kind": "fix", "title": "FIX.1 — title", "status": "open",
                    "stage": "in-progress", "priority": "P2"}]
        machines = [{"machine": "one", "at": "2026-12-09T11:59:00Z",
                     "sessions": [{"id": "s1", "name": "Worker", "status": "working", "updated": NOW.timestamp(),
                                   "doing": "FIX.12 — another ticket"}]}]
        data = {**board(), "records": records, "machines": machines}
        found = status_overview.ticket_work(data, NOW)
        self.assertNotIn("session Worker", found["FIX.1"]["details"])

    def test_a_ticket_waiting_on_an_open_question_is_since_that_question(self):
        records = [{"id": "FIX.1", "kind": "fix", "title": "FIX.1 — title", "status": "open", "priority": "P2"}]
        question = {"kind": "message", "machine": "one", "at": "2026-12-09T10:00:00Z", "id": "q1",
                    "type": "question", "to": "user", "session": "s1", "name": "Caves", "text": "Which door?",
                    "about": "FIX.1"}
        data = {**board(), "records": records, "events": [question],
                "created": {"FIX.1": status_store.moment("2026-12-09T08:00:00Z").timestamp()}}
        found = status_overview.ticket_work(data, NOW)
        self.assertEqual(found["FIX.1"]["state"], "waits on the user")
        self.assertEqual(found["FIX.1"]["since"], status_store.moment("2026-12-09T10:00:00Z"))


class TicketsAndSessions(unittest.TestCase):
    PICTURE = [{"name": "finds/after-pictures/FIX.2/a.webp", "label": "after the fix"}]

    def test_a_ticket_naming_a_room_shows_a_goto_chip_and_its_pictures_wherever_it_is_listed(self):
        goals = "| Topic | What is still open | Tickets | Who |\n|---|---|---|---|\n| Caves | ways | FIX.2, FIX.3 | Caves |\n"
        records = [{"id": "FIX.2", "kind": "fix", "status": "open", "stage": "gate", "priority": "P1", "owner": "Caves",
                    "title": "FIX.2 — two", "rooms": ["105752", "105754"], "pictures": self.PICTURE},
                   {"id": "FIX.3", "kind": "fix", "status": "open", "priority": "P1", "owner": "Caves", "title": "FIX.3 — no room"}]
        machines = [{"machine": "one", "place": "the edit machine", "at": "2026-12-09T11:59:00Z", "sessions": [{"id": "s1", "name": "Caves", "status": "idle", "updated": NOW.timestamp()}]}]
        text = status_page.page({**board(), "records": records, "goals": goals, "machines": machines}, NOW)
        for part in ('<section id="tracks"', '<section id="work"'):
            section = text[text.index(part):].split("</section>", 1)[0]
            self.assertIn('data-copy="#goto 105752"', section)
            self.assertIn('data-copy="#goto 105754"', section)
            self.assertIn('src="/pic/FIX.2/0?thumb', section)
            self.assertEqual(section.count('data-copy="#goto'), 2 * section.count('data-copy="#goto 105752"'))
        self.assertNotIn("/pic/FIX.3/", text)

    def test_many_rooms_show_the_first_few_and_a_count(self):
        chips = status_page.status_accept.goto([str(n) for n in range(100, 106)])
        self.assertEqual(chips.count("data-copy="), status_page.status_accept.GOTO_SHOWN)
        self.assertIn(f"+{6 - status_page.status_accept.GOTO_SHOWN}", chips)
        self.assertEqual(status_page.status_accept.goto([]), "")

    def test_a_session_silent_past_the_offline_threshold_is_left_out_and_its_messages_stay(self):
        hours = lambda n: int(NOW.timestamp() - n * 3600)
        sessions = [{"id": "s-old", "name": "Oldie", "updated": hours(status_board.OFFLINE_HOURS + 4)},
                    {"id": "s-new", "name": "Fresh", "updated": hours(10)},
                    {"id": "s-woke", "name": "Woke", "updated": hours(status_board.OFFLINE_HOURS + 4)}]
        machines = [{"machine": "one", "place": "the test machine", "at": "2026-12-09T11:59:00Z", "sessions": sessions}]
        events = [{"kind": "message", "machine": "one", "at": "2026-12-07T08:00:00Z", "id": "m1", "session": "s-old", "name": "Oldie",
                   "to": "all", "text": "from long ago"},
                  {"kind": "note", "machine": "one", "at": "2026-12-09T09:00:00Z", "session": "s-woke", "name": "Woke", "text": "back"},
                  {"kind": "hello", "machine": "one", "at": "2026-12-07T08:00:00Z", "session": "s-old", "role": "gone-role"}]
        full = {**board(), "machines": machines, "events": events}
        listed = [one["name"] for one in status_board.sessions_of(full, NOW)]
        self.assertEqual(sorted(listed), ["Fresh", "Woke"])
        receivers = [name for name, _ in status_page.receivers_of(full, NOW)]
        self.assertIn("Fresh", receivers)
        self.assertNotIn("Oldie", receivers)
        self.assertNotIn("gone-role", receivers)
        text = status_page.page(full, NOW)
        self.assertIn("from long ago", text)
        self.assertNotIn("Oldie", panels(text)["overview"]["text"])

    def test_sessions_and_senders_carry_their_machine_tag_and_the_user_is_you(self):
        machines = [{"machine": "lap", "place": "the edit machine", "at": "2026-12-09T11:59:00Z", "sessions": [{"id": "s1", "name": "Caves", "status": "idle", "updated": NOW.timestamp()}]},
                    {"machine": "box", "place": "the test machine", "at": "2026-12-09T11:59:00Z", "sessions": [{"id": "s2", "name": "Bake", "status": "idle", "updated": NOW.timestamp()}]}]
        events = [{"kind": "message", "machine": "box", "at": "2026-12-09T11:10:00Z", "id": "m1", "session": "s2", "name": "Bake",
                   "to": "Caves", "text": "from the bake"},
                  {"kind": "message", "machine": "lap", "at": "2026-12-09T11:20:00Z", "id": "m2", "actor": "user", "name": "someone",
                   "to": "Bake", "text": "from the user"}]
        text = status_page.page({**board(), "machines": machines, "events": events}, NOW, token="t")
        comms = text[text.index('<section id="comms"'):]
        self.assertIn('<span><span class="tag">arch</span> Bake → Caves</span>', comms)
        self.assertIn("<span>you → Bake</span>", comms)
        self.assertIn('label="laptop · Caves"', comms)

    def test_the_sessions_a_session_view_finds_are_live_and_fresh_like_the_page(self):
        ident = "0123abcd-0000-4000-8000-00000000beef"
        calls = []

        def collect():
            calls.append(1)
            return board()

        def live(seen, at="2026-12-09T11:59:00Z"):
            return {**seen, "machines": [{"machine": "box", "place": "the test machine", "at": at,
                                          "sessions": [{"id": ident, "name": "New"}]}]}

        source = status_page.Source(collect=collect, live=live, fresh=60)
        with mock.patch.object(status_store, "now", return_value=NOW):
            self.assertEqual([one["id"] for one in source.sessions()], [ident])
            source.sessions()
        self.assertEqual(len(calls), 1)
        source.live = lambda seen: live(seen, "2026-12-09T12:00:30Z")
        with mock.patch.object(status_store, "now", return_value=NOW + datetime.timedelta(seconds=61)):
            self.assertEqual([one["id"] for one in source.sessions()], [ident])
        self.assertEqual(len(calls), 2)


def panels(text: str) -> dict:
    found = re.findall(r'<div class="tab-panel" id="panel-([a-z-]+)" role="tabpanel"( hidden)?>', text)
    starts = [text.index(f'<div class="tab-panel" id="panel-{name}"') for name, _ in found] + [text.index("</main>")]
    return {name: {"hidden": bool(hidden), "text": text[starts[n]:starts[n + 1]]} for n, (name, hidden) in enumerate(found)}


class Tabs(unittest.TestCase):
    def test_each_view_is_a_tab_and_tickets_and_machines_are_shown_first(self):
        text = status_page.page(board(), NOW)
        found = panels(text)
        self.assertEqual(list(found), [name for name, _ in status_page.TABS])
        self.assertEqual([name for name, one in found.items() if not one["hidden"]], ["overview"])
        for name in found:
            self.assertIn(f'href="#{name}"', text)
        where = {"overview": ("project-pulse", "machines", "work", "ticket-states", "session-stats"), "acceptance": ("accept",), "communication": ("comms",),
                 "landed": ("tickets-summary", "landing", "machine-board", "landings"), "topics": ("tickets", "tracks", "topics-reports")}
        self.assertNotIn("operations", found)
        for gone in ('id="issues"', 'id="waits-on-you"', 'id="work-requests"', 'class="quick"'):
            self.assertNotIn(gone, found["overview"]["text"])
        for name, sections in where.items():
            for section in sections:
                self.assertIn(f'<section id="{section}"', found[name]["text"])
        self.assertEqual(len(re.findall(r' id="([^"]+)"', text)), len(set(re.findall(r' id="([^"]+)"', text))))

    def test_the_tickets_block_leads_the_landings_tab(self):
        found = panels(status_page.page(board(), NOW))
        landed = found["landed"]["text"]
        self.assertLess(landed.index('id="tickets-summary"'), landed.index('id="landing"'))
        self.assertNotIn('id="tickets-summary"', found["topics"]["text"])

    def test_topics_show_only_the_current_handoff_and_escape_its_words(self):
        data = board()
        data["goals"] = "| Goal | Tickets | Owner |\n|---|---|---|\n| Caves | FIX.1 | team |\n"
        data["events"] = [dict(data["events"][0], topic="Caves", text=text, handoff=True)
                          for text in ("old handoff", "new <handoff>")]
        text = status_page.tracks(data, NOW)
        self.assertIn("new &lt;handoff&gt;", text)
        self.assertNotIn("old handoff", text)

    def test_the_tracks_of_the_goals_page_are_on_the_topics_tab(self):
        goals = ("| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 5 | **Performance track** | PERF.1 | the laptop |\n"
                 "| 6 | **UX & UI track** | FEAT.2 | Neon |\n| 7 | **Bake reshaping track** | FEAT.3 | Bake split |\n")
        text = panels(status_page.page({**board(), "goals": goals}, NOW))["topics"]["text"]
        for name in ("Performance track", "UX &amp; UI track", "Bake reshaping track"):
            self.assertIn(name, text)

    def test_messages_are_listed_newest_first_and_the_users_unread_are_marked(self):
        events = [{"kind": "message", "machine": "one", "at": "2026-12-09T11:10:00Z", "id": "old1", "to": "user", "name": "Caves", "text": "older"},
                  {"kind": "message", "machine": "one", "at": "2026-12-09T11:20:00Z", "id": "new1", "to": "Neon", "name": "Caves", "text": "newer"}]
        text = panels(status_page.page({**board(), "events": events}, NOW))["communication"]["text"]
        self.assertIn("newer", text)
        self.assertIn("older", text)
        self.assertIn('class="entry kind-message unread"', text.split("newer", 1)[1])
        self.assertIn("Caves → Neon", text)

    def test_old_messages_stay_off_the_page_and_are_found_by_search_a_page_at_a_time(self):
        count = status_page.THREADS_SHOWN + status_page.OLDER_PAGE + 5
        events = [{"kind": "message", "machine": "one", "at": f"2026-12-09T{n // 60:02}:{n % 60:02}:00Z", "id": f"m{n}", "to": "Neon",
                   "name": "Caves", "text": f"said <b>{n}</b>."} for n in range(count)]
        text = status_page.page({**board(), "events": events}, NOW, token="t")
        self.assertIn(f"&lt;b&gt;{count - 1}&lt;", text)
        self.assertNotIn("&lt;b&gt;0&lt;", text)
        first = status_page.older(events, NOW, "", status_page.OLDER_PAGE, {})
        self.assertEqual(status_page.OLDER_PAGE, first.count("<article"))
        self.assertIn(f'data-more="{2 * status_page.OLDER_PAGE}">5 more', first)
        last = status_page.older(events, NOW, "", 2 * status_page.OLDER_PAGE, {})
        self.assertIn("&lt;b&gt;0&lt;", last)
        self.assertNotIn("data-more", last)
        self.assertEqual(1, status_page.older(events, NOW, "SAID <B>0<", 30, {}).count("<article"))
        self.assertIn("No messages found", status_page.older(events, NOW, "nothing like it", 30, {}))

    def test_every_thread_is_listed_once_and_an_unread_one_stays_on_the_page(self):
        count = status_page.THREADS_SHOWN + 8
        events = [{"kind": "message", "machine": "one", "at": f"2026-12-09T10:{n:02}:00Z", "id": f"m{n}", "to": "user" if n == 2 else "Neon",
                   "session": "s-caves", "name": "Caves", "text": f"line {n}."} for n in range(count)]
        events += [{"kind": "note", "machine": "one", "at": f"2026-12-09T09:0{n}:00Z", "id": f"n{n}", "topic": "Board", "name": "Tools",
                    "text": f"note {n}."} for n in range(3)]
        page = panels(status_page.page({**board(), "events": events}, NOW, token="t"))["communication"]["text"]
        rest = status_page.older(events, NOW, "", 500, {})
        for ident in [*(f"m{n}" for n in range(count)), "n0", "n1", "n2"]:
            self.assertEqual(1, (page + rest).count(f'<article class="entry kind-{"note" if ident[0] == "n" else "message"}{" unread" if ident == "m2" else ""}" title="{ident}"'), ident)
        self.assertIn('unread" title="m2"', page)
        self.assertIn("Mark 1 read", page)

    def test_the_search_finds_a_ticket_and_a_session(self):
        events = [{"kind": "message", "machine": "one", "at": "2026-12-09T11:00:00Z", "id": "a", "to": "Neon", "session": "5e55-one", "text": "x"},
                  {"kind": "message", "machine": "one", "at": "2026-12-09T11:01:00Z", "id": "b", "to": "Neon", "ticket": "FIX.77", "text": "y"}]
        self.assertIn('title="a"', status_page.older(events, NOW, "5e55-ONE", 30, {}))
        self.assertIn('title="b"', status_page.older(events, NOW, "fix.77", 30, {}))

    def test_a_long_thread_shows_its_last_replies_and_folds_the_rest(self):
        events = [{"kind": "message", "machine": "one", "at": "2026-12-09T11:00:00Z", "id": "top", "to": "Neon", "name": "Caves", "text": "start"}]
        events += [{"kind": "message", "machine": "one", "at": f"2026-12-09T11:0{n}:00Z", "id": f"r{n}", "type": "reply", "parent": "top",
                    "name": "Neon", "text": f"reply {n}."} for n in range(1, 5)]
        folded = status_page.page({**board(), "events": events}, NOW).split("2 earlier</summary>", 1)[1]
        self.assertLess(folded.index("reply 2."), folded.index("</details>"))
        self.assertGreater(folded.index("reply 3."), folded.index("</details>"))

    def test_the_send_form_is_on_the_served_page_alone(self):
        self.assertIn('<form id="send"', status_page.page(board(), NOW, token="t"))
        self.assertNotIn('<form id="send"', status_page.page(board(), NOW))


class Store:
    def __init__(self, events=None):
        self.events = list(events or [])

    def append(self, kind, fields, **_):
        if callable(fields):
            fields = fields(self.events)
        event = {"at": "2026-12-09T11:59:00Z", "machine": "one", **status_store.session(), "kind": kind, **fields}
        self.events.append({k: v for k, v in event.items() if v not in ("", None, [], {})})
        return self.events[-1]


class Sending(unittest.TestCase):
    QUESTION = {"kind": "message", "machine": "one", "at": "2026-12-09T11:00:00Z", "id": "q1", "type": "question", "to": "user",
                "session": "s-caves", "name": "Caves", "text": "Which door?"}

    def setUp(self):
        clock = mock.patch.object(status_store, "now", return_value=NOW)
        clock.start()
        self.addCleanup(clock.stop)
        self.store = Store([self.QUESTION])
        self.synced = []
        send = partial(status_page.send, sync=lambda: self.synced.append(True))
        self.source = status_page.Source(collect=lambda: {**board(), "events": list(self.store.events)}, say=send,
                                         writer=self.store.append, fresh=0, quick=0)
        self.served = status_page.server(self.source, "127.0.0.1", 0)
        self.port = self.served.server_address[1]
        threading.Thread(target=self.served.serve_forever, kwargs={"poll_interval": 0.01}, daemon=True).start()
        self.addCleanup(self.served.server_close)
        self.addCleanup(self.served.shutdown)

    def post(self, body, headers=None, token=None, path="/say"):
        data = json.dumps({"token": self.source.token if token is None else token, **body})
        head = {"Content-Type": "application/json", "Host": f"127.0.0.1:{self.port}", **(headers or {})}
        with closing(http.client.HTTPConnection("127.0.0.1", self.port, timeout=2)) as connection:
            connection.request("POST", path, data, head)
            reply = connection.getresponse()
            return reply.status, reply.read().decode()

    def test_a_message_sent_from_the_page_reaches_the_receivers_inbox_as_the_users(self):
        with mock.patch.object(status_store, "session", return_value={"session": "s-server", "name": "Started the page"}):
            code, said = self.post({"to": "Neon", "about": "FEAT.2", "text": "Please look at the fight bar"},
                                   headers={"Origin": f"http://127.0.0.1:{self.port}", "Sec-Fetch-Site": "same-origin"})
        self.assertEqual(code, 200, said)
        neon = {"session": "s-neon", "name": "Neon", "role": "", "machine": "two"}
        found = status_messages.unread(self.store.events, neon, NOW)
        self.assertEqual([m["text"] for m in found], ["Please look at the fight bar"])
        self.assertEqual((found[0]["actor"], found[0]["about"], found[0].get("session")), ("user", "FEAT.2", None))
        self.assertIn("Please look at the fight bar", status_messages.line(found[0]))

    def test_the_user_answers_a_question_from_the_page_and_it_closes(self):
        self.assertEqual(self.post({"parent": "q1", "kind": "answer", "text": "The north one"})[0], 200)
        self.assertEqual(self.synced, [True])
        messages = status_messages.Messages(self.store.events)
        self.assertEqual(messages.by_id["q1"]["answer"]["text"], "The north one")
        self.assertEqual(messages.by_id["q1"]["answer"]["to"], "s-caves")
        self.assertEqual(messages.open_questions(), [])

    def test_the_user_marks_messages_read(self):
        self.store.events.append({"kind": "message", "machine": "one", "at": "2026-12-09T11:30:00Z", "id": "m1", "to": "user",
                                  "session": "s-caves", "text": "for the user"})
        self.assertEqual(self.post({"action": "ack", "ids": ["m1\n"]})[0], 400)
        self.assertEqual(self.post({"action": "ack", "ids": ["q1"]})[0], 400)
        self.assertEqual(self.post({"action": "ack", "ids": ["m1"]})[0], 200)
        self.assertEqual((self.store.events[-1]["kind"], self.store.events[-1]["of"]), ("ack", ["m1"]))

    def test_a_message_only_the_live_events_hold_can_be_marked_read(self):
        fresh = {"kind": "message", "machine": "one", "at": "2026-12-09T11:30:00Z", "id": "m3", "to": "user", "session": "s-caves", "text": "new"}
        self.source.live = lambda data: {**data, "events": [*data["events"], fresh]}
        self.source.refresh()
        self.assertEqual(200, self.post({"action": "ack", "ids": ["m3"]})[0])

    def test_another_sessions_message_cannot_be_marked_read_by_the_user(self):
        self.store.events.append({"kind": "message", "machine": "one", "at": "2026-12-09T11:30:00Z", "id": "m2", "to": "Neon",
                                  "session": "s-caves", "text": "not for the user"})
        self.assertEqual(self.post({"action": "ack", "ids": ["m2"]})[0], 400)
        self.assertNotIn("ack", [e["kind"] for e in self.store.events])

    def test_an_address_of_this_server_is_taken_and_a_name_is_not(self):
        for host in (f"192.168.1.5:{self.port}", f"[::1]:{self.port}", f"localhost:{self.port}"):
            self.assertEqual(self.post({"to": "Neon", "text": "x"}, headers={"Host": host, "Origin": f"http://{host}"})[0], 200, host)
        for host in (f"rebind.example:{self.port}", "127.0.0.1:1", "127.0.0.1"):
            self.assertEqual(self.post({"to": "Neon", "text": "x"}, headers={"Host": host})[0], 403, host)

    def raw(self, head: dict, body: bytes) -> int:
        with closing(http.client.HTTPConnection("127.0.0.1", self.port, timeout=2)) as connection:
            connection.putrequest("POST", "/say", skip_host=True, skip_accept_encoding=True)
            for key, value in {"Host": f"127.0.0.1:{self.port}", "Content-Type": "application/json", **head}.items():
                connection.putheader(key, value)
            connection.endheaders(body)
            return connection.getresponse().status

    def test_a_message_just_sent_is_on_the_page_or_in_the_search_once(self):
        self.assertEqual(200, self.post({"to": "Neon", "text": "only once"})[0])
        self.assertEqual(1, self.source.older("only once", 30).count("<article"))
        self.assertEqual(1, self.source.text(force=True).split('<section id="comms">')[1].count("only once"))
        self.assertEqual(1, self.source.older("only once", 30).count("<article"))

    def test_the_message_search_answers_this_address_alone_and_refuses_a_bad_page(self):
        def ask(path, host=f"127.0.0.1:{self.port}"):
            with closing(http.client.HTTPConnection("127.0.0.1", self.port, timeout=2)) as connection:
                connection.request("GET", path, headers={"Host": host})
                reply = connection.getresponse()
                return reply.status, reply.read().decode()
        self.assertEqual(200, ask("/messages")[0])
        self.assertIn(self.QUESTION["text"], ask("/messages?" + urllib.parse.urlencode({"q": self.QUESTION["text"][:8]}))[1])
        self.assertEqual(400, ask("/messages?show=-1")[0])
        self.assertEqual(403, ask("/messages", host="rebind.example:1")[0])

    def test_a_post_that_is_not_the_pages_own_is_refused_and_writes_nothing(self):
        good = {"to": "Neon", "text": "x"}
        self.assertEqual(self.post(good, token="wrong")[0], 403)
        self.assertEqual(self.post(good, headers={"Origin": "http://evil.example"})[0], 403)
        self.assertEqual(self.post(good, headers={"Sec-Fetch-Site": "cross-site"})[0], 403)
        self.assertEqual(self.post(good, headers={"Host": "evil.example"})[0], 403)
        self.assertEqual(self.post(good, headers={"Content-Type": "text/plain"})[0], 403)
        self.assertEqual(self.post(good, path="/run")[0], 403)
        self.assertEqual(self.post({"to": "", "text": "x"})[0], 400)
        self.assertEqual(self.post({"to": "Neon", "text": ""})[0], 400)
        self.assertEqual(self.post({"to": "Neon\nall", "text": "x"})[0], 400)
        self.assertEqual(self.post({"to": "Neon", "text": "x" * (status_page.MAX_TEXT + 1)})[0], 400)
        self.assertEqual(self.post({"to": ["Neon"], "text": "x"})[0], 400)
        self.assertEqual(self.post({"to": "Neon", "text": 5})[0], 400)
        self.assertEqual(self.post({"to": "Neon", "about": "FEAT\n2", "text": "x"})[0], 400)
        self.assertEqual(self.post({"to": "Neon", "text": "x"}, token=5)[0], 403)
        body = json.dumps({"token": self.source.token, "to": "Neon", "text": "x"}).encode()
        self.assertEqual(self.raw({"Content-Length": "abc"}, body), 403)
        self.assertEqual(self.raw({"Content-Length": str(status_page.MAX_BODY + 1)}, body), 403)
        self.assertEqual(self.store.events, [self.QUESTION])

    def test_the_page_answers_without_a_token_when_nothing_can_be_sent(self):
        self.assertEqual(status_page.Source(collect=board).token, "")


class Drawn(unittest.TestCase):
    def test_a_track_shows_its_tickets_by_their_stage(self):
        goals = "| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 1 | **Stabilize** (first) | FIX.1, FIX.2 and FIX.9 | Cities |\n\n" \
                "| Topic | What is still open | Tickets | Who |\n|---|---|---|---|\n| Caves | ways | FEAT.3 | Caves |\n"
        records = [{"id": "FIX.1", "kind": "fix", "status": "done", "priority": "P2", "title": "FIX.1 — one"},
                   {"id": "FIX.2", "kind": "fix", "status": "open", "stage": "gate", "priority": "P2", "title": "FIX.2 — two"},
                   {"id": "FEAT.3", "kind": "feature", "status": "open", "priority": "P2", "title": "FEAT.3 — three"}]
        found = status_board.tracks(goals, records)
        self.assertEqual([(t["level"], t["name"], t["who"]) for t in found], [("goal", "Stabilize", "Cities"), ("topic", "Caves", "Caves")])
        self.assertEqual([(t["id"], t["column"]) for t in found[0]["tickets"]], [("FIX.1", "closed"), ("FIX.2", "handed-over"), ("FIX.9", "unknown")])
        text = status_page.page({**board(), "records": records, "goals": goals}, NOW)
        for expected in ("Stabilize", "1 of 3 closed", "FIX.2</a></span> two", "stage <b>handed-over</b>", "FEAT.3</a></span> three"):
            self.assertIn(expected, text)

    def test_pending_landing_never_claims_a_live_bake(self):
        goals = "| Topic | What is still open | Tickets | Who |\n|---|---|---|---|\n| Caves | ways | FIX.2 | Caves |\n"
        records = [{"id": "FIX.2", "kind": "fix", "status": "open", "stage": "baking", "priority": "P1",
                    "owner": "Caves", "title": "FIX.2 — one"}]
        text = status_page.page({**board(), "records": records, "goals": goals}, NOW)
        self.assertIn("· landing</span>", text)
        self.assertNotIn("· baking</span>", text)
        self.assertNotIn("baking · Caves", text)
        self.assertNotIn("package, baking", text)

    def test_tickets_tab_separates_in_progress_and_handed_over_with_metadata(self):
        records = [{"id": "FIX.1", "kind": "fix", "status": "open", "stage": "in-progress", "priority": "P1",
                    "owner": "Caves", "worktree": "wt-caves", "branch": "fix/1", "title": "FIX.1 — one",
                    "assignment": {"session": "s1", "name": "Caves", "worktree": "wt-caves"}},
                   {"id": "FIX.2", "kind": "fix", "status": "open", "stage": "handed-over", "priority": "P0",
                    "owner": "Doors", "worktree": "wt-doors", "branch": "fix/2@abc", "title": "FIX.2 — two",
                    "stage_note": "ready to land",
                    "assignment": {"session": "s2", "name": "Doors", "worktree": "wt-doors"}}]
        text = status_page.page({**board(), "records": records}, NOW)
        for expected in ('href="#tickets-in-progress"', 'href="#tickets-handed-over"',
                         "In progress (1)", "Handed over (1)", "wt-caves", "fix/1",
                         "wt-doors", "fix/2@abc", "ready to land", "Caves", "Doors"):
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

    def test_branch_activity_separates_unmerged_tips_and_current_edits_from_waiting(self):
        old = dict(name="feature/<one>", sha="a"*40, committed=NOW.timestamp()-86400)
        fresh = dict(old, sha="b"*40, committed=NOW.timestamp())
        machine = dict(machine="online", at=status_store.stamp(NOW), worktrees=[
            dict(name="<dirty>", dirty=2, branch="detached"), dict(name="clean", dirty=0, branch="clean")])
        data = dict(board(), branches=[old, dict(fresh, name="paired")], local_branches=[fresh, dict(fresh, name="paired")],
                    machines=[machine, dict(machine, machine="offline", at="2026-12-01T00:00:00Z")])
        panel = status_page.branch_activity(data, NOW)
        for label in ("Quiet for 24+ hours · 1", "Active in the last 24 hours · 2", "origin · local",
                      "Worktrees with tracked edits · 1", "&lt;dirty&gt;", "&lt;one&gt;"):
            self.assertIn(label, panel)
        self.assertNotIn("offline", panel)
        self.assertNotIn("<one>", panel)
        self.assertFalse(status_board.queue(data, NOW)["waiting"])
        data["events"].append(dict(kind="stage", branch=old["name"], sha=old["sha"], at=status_store.stamp(NOW), ticket="FIX.2"))
        self.assertEqual(len(status_board.branch_activity(data, NOW)["recent"]), 3)

    def test_the_landing_section_holds_what_runs_what_waits_and_what_landed(self):
        sha = "a" * 40
        events = [{"at": "2026-12-09T10:00:00Z", "machine": "one", "kind": "handover", "branch": "fix/a", "sha": sha, "result": "ok", "name": "Caves", "session": "s1"},
                  {"at": "2026-12-09T10:00:00Z", "machine": "one", "kind": "handover", "branch": "fix/b", "sha": sha, "result": "ok"},
                  {"at": "2026-12-09T10:30:00Z", "machine": "one", "kind": "queue", "branch": "fix/b", "package": "p"}]
        events.append(dict(at=events[0]["at"], machine="one", name="Caves", kind="message", id="request",
                           request=True, to="coordinator", text=f"PLEASE LAND fix/a @ {sha}"))
        branches = [{"name": "fix/a", "sha": sha, "committed": 0}, {"name": "fix/b", "sha": sha, "committed": 0}]
        machines = [{"machine": "one", "at": "2026-12-09T11:59:00Z", "package": "p: baking", "queue": ["q fix/c"], "memory_free_gb": 2,
                     "memory_total_gb": 30, "disk_free_gb": 90, "disk_total_gb": 900, "load": 3.0, "cores": 12,
                     "sessions": [{"id": "s1", "name": "Caves", "status": "busy"}],
                     "runs": [{"kind": "screenshots", "branches": ["fix/c"], "session": "s1", "seconds": 300,
                               "slots": [{"folder": "", "slot": 1, "what": "capture.gd", "seconds": 240, "gb": 6.8}]}],
                     "slots": {"limit": 2, "occupied": 1, "held": [1], "waiting": 3, "longest_wait": 11,
                               "folders": [{"name": "", "limit": 2, "held": [1]}]},
                     "jobs": [{"name": "gate-a", "minutes": 2, "what": "quick_gate", "session": "s1"}]}]
        full = {**board(), "events": events, "branches": branches, "machines": machines}
        found = status_board.queue(full, NOW)
        self.assertEqual(([i["what"] for i in found["in progress"]], [i["what"] for i in found["waiting"]]),
                         (["gate-a: quick_gate"], ["handed over fix/a @ aaaaaaaaaa"]))
        self.assertEqual([i["what"] for i in found["job queue"]], ["queued package q fix/c"])
        text = status_page.page(full, NOW)
        for expected in ("Packages queued here · 1", "<b>Waiting</b> for the coordinator to take it", "memory low",
                         "1 of 2 slots, 3 waiting for one", "1 running, 0 waiting, 1 package queued, a package runs",
                         "Waiting to land · 1", "What runs here",
                         "<b>slot 1</b> free",
                         '<span class="job-kind screenshots">Screenshots</span><b>slot 2</b> fix/c · Caves · capture.gd · 4 min · 6.8 GB',
                         '<span class="job-kind landing">Landing</span><b>queued</b> q fix/c',
                         '<span class="job-kind landing">Landing</span><b>running</b> p: baking',
                         '<span class="job-kind landing">Landing</span><b>Waiting</b>',
                         "3 wait for a slot, the longest 11 min, and 1 of 2 are unoccupied"):
            self.assertIn(expected, text)
        board_text = text.split('<section id="machine-board"', 1)[1].split("</section>", 1)[0]
        self.assertLess(board_text.index("<b>slot 2</b>"), board_text.index("Packages queued here · 1"))

    def test_a_machine_shows_its_swap(self):
        shown = lambda **swap: status_page.health({"machine": "one", **swap}, NOW)
        self.assertIn("13.0 GB free of 30.0", shown(swap_free_gb=13.0, swap_total_gb=30.0))
        self.assertIn('<div class="meter warn"><span>Swap</span>', shown(swap_free_gb=1.0, swap_total_gb=30.0))
        self.assertIn("none set up", shown(swap_free_gb=0.0, swap_total_gb=0.0))
        self.assertIn('<span>Swap</span><div class="track2"><i style="width:0%"></i></div><span class="dim">no data</span>', shown())

    def test_the_snapshot_reads_memory_and_swap(self):
        read = status.memory_gb("MemTotal: 2097152 kB\nMemAvailable: 1048576 kB\nSwapTotal: 4194304 kB\nSwapFree: 3145728 kB\n")
        self.assertEqual(read, {"memory_free_gb": 1.0, "memory_total_gb": 2.0, "swap_free_gb": 3.0, "swap_total_gb": 4.0})

    def test_a_landing_shows_where_it_landed_how_long_it_took_and_its_failures(self):
        sha = "b" * 40
        package = lambda at, step: {"at": at, "machine": "box", "kind": "package", "package": "nb9", "step": step}
        events = [package("2026-12-09T10:00:00Z", "STARTED nb9 (2 branches)"), package("2026-12-09T10:05:00Z", "FAILED: preflight"),
                  package("2026-12-09T10:20:00Z", f"LANDED {sha[:10]}")]
        landings = [{"package": "nb9", "branches": ["fix/a", "fix/b"], "tickets": ["FIX.1"], "changes": ["Doors open."],
                     "at": int(NOW.timestamp()) - 3600, "sha": sha, "shots": False}]
        machines = [{"machine": "box", "place": "the rented machine", "at": "2026-12-09T11:59:00Z"}]
        text = status_page.landed_list({**board(), "events": events, "landings": landings, "machines": machines}, NOW, 12)
        for mark in ("the rented machine", "2 branches", "1 ticket", "took 20m 00s", "failed 1\u00d7 and resumed", "Doors open."):
            self.assertIn(mark, text)


class WorkLines(unittest.TestCase):
    def test_a_job_says_what_it_does_not_its_command(self):
        cases = [({"phase": "Baking · step 7 world bake"}, ("Baking", "step 7 world bake")),
                 ({"said": "land.sh: package bake9 runs (pid 1): packages first; waiting OUTSIDE the landing queue for its end"},
                  ("Waiting", "for package bake9 to finish")),
                 ({"said": "land.sh: waiting in the landing queue (no worktree made yet) behind: Coordinator x land/bake9 (land.sh pid 2)"},
                  ("Waiting", "in the landing queue behind land/bake9")),
                 ({"what": "tools/quick_gate.sh"}, ("Testing", "")),
                 ({"what": "run.sh --headless --import"}, ("Building", "")),
                 ({"what": "tools/verify_tickets.py capture"}, ("Taking screenshots", ""))]
        for job, expected in cases:
            self.assertEqual(status_board.activity(job), expected, job)

    def test_a_running_landing_names_its_tickets_priority_and_short_title(self):
        sha = "c" * 40
        records = [{"id": "FIX.9", "priority": "P1", "status": "open", "title": "FIX.9 — " + "a door that needs both of its faces drawn"}]
        machines = [{"machine": "one", "at": "2026-12-09T11:59:00Z", "sessions": [],
                     "jobs": [{"name": "land-x", "minutes": 5, "what": f"tools/land.sh --sha={sha}", "sha": sha, "fixes": ["FIX.9"],
                               "session": "s9", "usual_minutes": 8, "usual_kind": "landing"}]}]
        full = {**board(), "records": records, "machines": machines, "branches": [{"name": "fix/9-door", "sha": sha, "committed": 0}]}
        one = status_board.queue(full, NOW)["in progress"][0]
        self.assertEqual(one["branches"], ["fix/9-door"])
        self.assertEqual([(t["id"], t["priority"]) for t in one["ticket_facts"]], [("FIX.9", "P1")])
        self.assertLessEqual(len(one["ticket_facts"][0]["title"]), status_board.TITLE_SHOWN)
        row = status_page.work_row(full, one, "in progress")
        for expected in ('href="/ticket/FIX.9"', "P1", "fix/9-door", sha, "a landing usually takes 8 min"):
            self.assertIn(expected, row)

    def test_the_ticket_route_answers_through_the_live_source(self):
        records = [{"id": "FIX.9", "priority": "P1", "status": "open", "title": "FIX.9 — doors", "path": "docs/tasks/backlog/fixes/FIX.9.md"}]
        source = status_page.Source(collect=lambda: {**board(), "records": records})
        answered = []
        thread = threading.Thread(target=lambda: answered.append(source.ticket_report("FIX.9")), daemon=True)
        thread.start()
        thread.join(5)
        self.assertTrue(answered and b"FIX.9" in answered[0])

    def test_the_ticket_page_shows_the_record_and_its_board_history(self):
        records = [{"id": "FIX.9", "priority": "P1", "status": "open", "stage": "handed-over",
                    "owner": "Caves", "worktree": "wt-caves", "branch": "fix/9", "stage_note": "gated",
                    "assignment": {"session": "s9", "name": "Caves", "worktree": "wt-caves"},
                    "title": "FIX.9 — doors", "path": "docs/tasks/backlog/fixes/FIX.9.md"}]
        events = [{"at": "2026-12-09T10:00:00Z", "kind": "stage", "ticket": "FIX.9", "stage": "handed-over", "name": "Caves"}]
        page = status_page.ticket_page({"records": records, "events": events}, "FIX.9", lambda row: "# FIX.9 <body>").decode()
        for expected in ("FIX.9 — doors", "P1", "handed-over", "Assigned", "Caves", "wt-caves", "fix/9", "gated", "# FIX.9 &lt;body&gt;"):
            self.assertIn(expected, page)
        self.assertIsNone(status_page.ticket_page({"records": records, "events": []}, "FIX.10"))


class LayoutEditorLaunch(unittest.TestCase):
    def free_port(self):
        with closing(socket.socket()) as listener:
            listener.bind(("127.0.0.1", 0))
            return listener.getsockname()[1]

    def handler(self, payload):
        class Handler(http.server.BaseHTTPRequestHandler):
            def do_GET(self):
                body = json.dumps(payload).encode()
                self.send_response(200)
                self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, *args):
                pass
        return Handler

    def serve(self, port, payload):
        server = http.server.ThreadingHTTPServer(("127.0.0.1", port), self.handler(payload))
        threading.Thread(target=server.serve_forever, kwargs={"poll_interval": 0.01}, daemon=True).start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        return server

    def test_an_existing_layout_editor_is_reused(self):
        port = self.free_port()
        self.serve(port, {"editor": "layout-editor"})
        with mock.patch("subprocess.Popen") as spawn:
            self.assertEqual(status_page.launch_layout_editor(port=port, timeout=0.2), f"http://127.0.0.1:{port}/")
        spawn.assert_not_called()

    def test_an_unrelated_listener_is_not_taken_for_the_layout_editor(self):
        port = self.free_port()
        self.serve(port, {"editor": "other"})
        with mock.patch("subprocess.Popen") as spawn, \
                self.assertRaisesRegex(status_page.LayoutEditorError, "something other than the layout editor"):
            status_page.launch_layout_editor(layout=ROOT / "layout.json", port=port, timeout=0.2)
        spawn.assert_not_called()

    def test_launch_waits_until_the_started_editor_answers(self):
        port = self.free_port()
        holder = {}
        class FakeProcess:
            def poll(self):
                return None
        def spawn(argv, **kwargs):
            self.assertIn(f"--port={port}", argv)
            handler = self.handler({"editor": "layout-editor"})
            def run():
                time.sleep(0.1)
                server = http.server.ThreadingHTTPServer(("127.0.0.1", port), handler)
                holder["server"] = server
                server.serve_forever(poll_interval=0.01)
            threading.Thread(target=run, daemon=True).start()
            return FakeProcess()
        with mock.patch("subprocess.Popen", side_effect=spawn):
            started = time.monotonic()
            self.assertEqual(status_page.launch_layout_editor(layout=ROOT / "layout.json", port=port, timeout=2),
                             f"http://127.0.0.1:{port}/")
            self.assertGreaterEqual(time.monotonic() - started, 0.09)
        server = holder["server"]
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)

    def test_a_start_that_never_listens_is_a_plain_error(self):
        port = self.free_port()
        class FakeProcess:
            terminated = False
            killed = False
            def poll(self):
                return None
            def terminate(self):
                self.terminated = True
            def wait(self, timeout=None):
                return 0
            def kill(self):
                self.killed = True
        process = FakeProcess()
        with mock.patch("subprocess.Popen", return_value=process), \
                self.assertRaisesRegex(status_page.LayoutEditorError, f"did not start on port {port}"):
            status_page.launch_layout_editor(layout=ROOT / "layout.json", port=port, timeout=0.15)
        self.assertTrue(process.terminated)


class Overview(unittest.TestCase):
    def test_ticket_states_are_fix_perf_mapedit_and_bake(self):
        records = [{"id": f"{kind.upper()}.1", "kind": kind, "status": "open", "priority": "P2", "title": "x"}
                   for kind in status_board.KINDS]
        text = panels(status_page.page({**board(), "records": records}, NOW))["overview"]["text"]
        states = text.split('<section id="ticket-states"', 1)[1].split("</section>", 1)[0]
        self.assertEqual(re.findall(r'<th scope="row">([^<]+)</th>', states),
                         [status_board.KINDS[name] for name in status_page.OVERVIEW_KINDS])
        order = [text.index(f'<section id="{name}"') for name in ("machines", "ticket-states", "work", "session-stats")]
        self.assertEqual(order, sorted(order))

    def test_session_stats_count_by_machine_and_state_without_naming_a_session(self):
        rows = [{"id": "a", "name": "Caves", "status": "working", "updated": NOW.timestamp()},
                {"id": "b", "name": "Doors", "status": "idle", "live_idle": True, "updated": NOW.timestamp()},
                {"id": "c", "name": "Gone", "status": "closed", "updated": NOW.timestamp()}]
        data = {**board(), "machines": [{"machine": "one", "place": "the test machine", "at": "2026-12-09T11:59:00Z", "sessions": rows}]}
        text = status_page.status_overview.session_stats(data, NOW)
        row = text.split('<th scope="row">the test machine</th>', 1)[1].split("</tr>", 1)[0]
        self.assertEqual(re.findall(r'<td class="number">(?:<b>)?(\d+)', row), ["1", "0", "0", "1", "2"])
        self.assertIn("1 archived", text)
        for name in ("Caves", "Doors", "Gone"):
            self.assertNotIn(name, text)


class ForYou(unittest.TestCase):
    def test_the_for_you_refresh_reads_the_last_board_and_the_events_written_since(self):
        calls = []
        source = status_page.Source(collect=board, live=lambda data: calls.append(1) or data, say=lambda: None, quick=0,
                                    writer=lambda kind, fields, **named: {"kind": kind, **fields})
        source.text()
        built = len(calls)
        source.write("message", {"machine": "one", "at": "2026-12-09T11:50:00Z", "id": "late", "type": "question",
                                 "to": "user", "session": "s1", "text": "Asked after the board was built?"})
        self.assertIn("Asked after the board was built?", json.loads(source.for_you())["html"])
        self.assertEqual(len(calls), built)

    def test_only_a_blocker_that_waits_on_the_user_reaches_for_you(self):
        for text, wanted in (("FEAT.453 needs a user decision: new textures or tints", True),
                             ("Waiting on the user's question 2c8efcf8bc39.", True), ("User: Freesound previews yes or no", True),
                             ("The user, 2026-12-22: the code stays, probably continued later", False),
                             ("Worker capacity is available. The launcher stops before pickup", False)):
            self.assertEqual(status_page.status_overview.needs_user({"text": text}), wanted, text)

    def test_the_for_you_part_is_the_panel_alone_with_its_count(self):
        events = [{"kind": "message", "machine": "one", "at": "2026-12-09T11:50:00Z", "id": "ask", "type": "question",
                   "to": "user", "session": "s1", "text": "Tints or new textures?"}]
        part = json.loads(status_page.for_you_part({**board(), "events": events}, NOW, "t"))
        self.assertEqual({"html", "count"}, set(part))
        self.assertEqual(part["count"], 1)
        self.assertIn("Tints or new textures?", part["html"])
        self.assertNotIn("<main", part["html"])

    def test_the_send_dialog_sits_outside_the_swapped_main(self):
        text = status_page.page(board(), NOW, token="t")
        self.assertLess(text.index("</main>"), text.index('<dialog class="send-dialog"'))
        self.assertIn("data-compose", text)
        self.assertNotIn('<dialog class="send-dialog"', status_page.page(board(), NOW))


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
            self.assertIn('<body data-refresh="15">', page)
        self.assertEqual(self.calls, 1)

    def test_the_refresh_button_collects_again_at_once(self):
        for path in ("/", "/?now="):
            self.assertIn('id="refresh"', self.get(path))
        self.assertEqual(self.calls, 2)

    def test_the_reader_can_pause_refresh_and_refresh_once_while_paused(self):
        page = self.get("/?pause=&now=")
        self.assertNotIn('data-refresh=', page)
        self.assertIn('name="pause"', page)
        self.assertIn("Resume", page)

    def test_a_page_that_cannot_write_serves_no_messages(self):
        self.get("/messages", status=404)

    def test_any_other_path_is_not_found(self):
        self.get("/events", status=404)

    def test_the_removed_usage_and_efficiency_pages_are_not_found(self):
        self.get("/usage", status=404)
        self.get("/efficiency", status=404)


if __name__ == "__main__":
    unittest.main()
