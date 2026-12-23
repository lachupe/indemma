"""The status page keeps what the user opened across a refresh, takes the user's priority for a ticket and a quick message to
a session (tools/status_page.py, tools/status_priority.py, FEAT.583): every expandable part has an id that two renders of
the same board share; a priority click is one event to the ticket's owner, pending until the record carries it, and
`priorities --apply` writes it through tools/task_index.py; a session card sends a plain message."""
import datetime
import http.client
import json
import re
import sys
import tempfile
import threading
import unittest
from contextlib import closing
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import status_messages  # noqa: E402
import status_page  # noqa: E402
import status_priority  # noqa: E402
import status_store  # noqa: E402
import task_index  # noqa: E402

NOW = status_store.moment("2026-12-09T12:00:00Z")
GOALS = ("| # | Goal | Tickets | Owner |\n|---|---|---|---|\n| 1 | **Stabilize** | FIX.1, FIX.2 | Caves |\n\n"
         "| Topic | What is still open | Tickets | Who |\n|---|---|---|---|\n| Caves | ways | FIX.2 | Caves |\n")
RECORDS = [{"id": "FIX.1", "kind": "fix", "status": "open", "priority": "P2", "owner": "Caves", "title": "FIX.1 — one"},
           {"id": "FIX.2", "kind": "fix", "status": "open", "priority": "P3", "owner": "unassigned", "title": "FIX.2 — two",
            "questions": 1, "asked": ["Which door?"]}]
MACHINES = [{"machine": "one", "place": "the edit machine", "at": "2026-12-09T11:59:00Z",
             "sessions": [{"id": "s1", "name": "Caves"}, {"id": "s2", "name": "Bake"}]}]


def board(events=None, records=None) -> dict:
    said = [{"kind": "message", "machine": "one", "at": "2026-12-09T11:30:00Z", "id": f"m{n}", "to": "user", "name": "Caves",
             "text": "word " * 200} for n in range(status_page.THREADS_SHOWN + 2)]
    return {"main": "abc", "notes": [], "records": records or RECORDS, "branches": [], "machines": MACHINES, "goals": GOALS,
            "events": [*said, *(events or [])],
            "landings": [{"package": "one", "sha": "c1", "branches": ["fix/a"], "tickets": [], "at": int(NOW.timestamp()) - 60,
                          "changes": ["a", "b"]}]}


def ids(text: str) -> list[str]:
    return re.findall(r'<details[^>]*\bid="([^"]+)"', text)


class KeptOpen(unittest.TestCase):
    def test_every_expandable_part_has_an_id_and_two_renders_share_them(self):
        first = status_page.page(board(), NOW, token="t")
        later = status_page.page(board(), NOW + datetime.timedelta(minutes=3), token="t")
        self.assertEqual(first.count("<details"), len(ids(first)))
        self.assertGreater(len(ids(first)), 8)
        self.assertEqual(len(ids(first)), len(set(ids(first))))
        self.assertEqual(ids(first), ids(later))

    def test_the_parts_a_refresh_swaps_have_ids(self):
        text = status_page.page(board(), NOW, token="t")
        for part in ("head", "notes", "sessions", "tracks", "comms", "accept", "waits-on-you"):
            self.assertIn(f'id="{part}"', text)


class Store:
    def __init__(self):
        self.events = []

    def append(self, kind, fields, **_):
        if callable(fields):
            fields = fields(self.events)
        event = {"at": "2026-12-09T11:59:00Z", "machine": "one", "kind": kind, **fields}
        self.events.append({k: v for k, v in event.items() if v not in ("", None, [], {})})
        return self.events[-1]


class Priority(unittest.TestCase):
    def setUp(self):
        self.store = Store()
        self.records = [dict(r) for r in RECORDS]
        machines = [{**MACHINES[0], "at": status_store.stamp()}]
        self.source = status_page.Source(collect=lambda: {**board(), "records": self.records, "events": [], "machines": machines},
                                         say=status_page.send, prioritize=status_priority.request,
                                         writer=self.store.append, fresh=0, quick=0)
        self.served = status_page.server(self.source, "127.0.0.1", 0)
        self.port = self.served.server_address[1]
        threading.Thread(target=self.served.serve_forever, kwargs={"poll_interval": 0.01}, daemon=True).start()
        self.addCleanup(self.served.server_close)
        self.addCleanup(self.served.shutdown)

    def post(self, body, path="/priority", token=None, headers=None):
        data = json.dumps({"token": self.source.token if token is None else token, **body})
        head = {"Content-Type": "application/json", "Host": f"127.0.0.1:{self.port}", **(headers or {})}
        with closing(http.client.HTTPConnection("127.0.0.1", self.port, timeout=2)) as connection:
            connection.request("POST", path, data, head)
            reply = connection.getresponse()
            return reply.status, reply.read().decode()

    def test_alert_actions_are_scoped_to_the_current_blocker_and_recipient(self):
        stamp = status_store.stamp()
        events = self.store.events
        events.extend([{"at": stamp, "machine": "one", "kind": "message", "id": "original", "text": "Land",
                        "to": "coordinator", "request": True, "about": "FIX.1"},
                       {"at": stamp, "machine": "one", "kind": "message_state", "of": "original",
                        "state": "blocked", "text": "Missing input"},
                       {"at": stamp, "machine": "one", "kind": "session", "session": "worker", "state": "working",
                        "name": "Caves"}])
        self.source.collect = lambda: board(events)
        text = self.source.text()
        key = re.search('data-alert="([^"]+)"', text)[1]
        self.assertIn('data-alert-action="clarify"', text)
        self.assertNotIn("data-alert-action", status_page.status_overview.issues(board(events), status_store.now()))
        ack = {"key": key, "action": "acknowledge"}
        self.assertEqual(self.post(ack, "/alert", token="bad")[0], 403)
        self.assertEqual(self.post(ack, "/alert")[0], 200)
        self.assertEqual(self.post(ack, "/alert")[0], 409)
        self.assertIn('<span class="dim">Seen</span>', self.source.text())
        message = status_messages.Messages(events).by_id["original"]
        self.assertEqual((message["acks"], message["resolution"]["state"]), ([], "blocked"))
        request = {"key": key, "action": "clarify", "to": "worker"}
        self.assertEqual(self.post({**request, "to": "all"}, "/alert")[0], 400)
        self.assertEqual(self.post(request, "/alert")[0], 200)
        self.assertEqual(self.post(request, "/alert")[0], 409)
        task = events[-1]
        self.assertEqual((task["to"], task["actor"], task["request"]), ("worker", "user", True))
        self.assertIn("Missing input", task["text"])
        self.assertIn("original", task["text"])
        events.append({"at": stamp, "machine": "one", "kind": "message_state", "of": task["id"],
                       "state": "blocked", "text": "Waiting on the owner"})
        self.assertIn("1 new · 1 open", self.source.text())
        self.assertIn("Waiting on the owner", self.source.text())
        events.append({"at": stamp, "machine": "one", "kind": "message_state", "of": task["id"],
                       "state": "done", "text": "Report supplied"})
        card = self.source.text().split('id="issues"', 1)[1].split("</section>", 1)[0]
        self.assertIn("Report supplied", card)
        self.assertIn("Missing input", card)
        events.append({"at": stamp, "machine": "one", "kind": "message_state", "of": "original",
                       "state": "blocked", "text": "New problem"})
        self.assertEqual(self.post(request, "/alert")[0], 409)
        self.assertNotIn('<span class="dim">Seen</span>', self.source.text().split('id="issues"', 1)[1].split("</section>", 1)[0])
        events.append({"at": stamp, "machine": "one", "kind": "message_state", "of": "original", "state": "done"})
        self.assertIn("0 new · 0 open", self.source.text())

    def test_a_click_is_one_event_to_the_owner_and_the_page_shows_it_pending_at_once(self):
        code, said = self.post({"ticket": "FIX.1", "priority": "P0"})
        self.assertEqual(code, 200, said)
        [event] = self.store.events
        self.assertEqual((event["kind"], event["ticket"], event["priority"], event["from"], event["to"], event["actor"]),
                         ("priority", "FIX.1", "P0", "P2", "Caves", "user"))
        caves = {"session": "s1", "name": "Caves", "role": "", "machine": "one"}
        self.assertEqual([m["id"] for m in status_messages.answers_of(status_messages.unread(self.store.events, caves, NOW))],
                         [event["id"]])
        text = self.source.text()
        self.assertIn('data-prio="P0" aria-pressed="false" class="asked"', text)
        self.assertIn('data-prio="P2" aria-pressed="true"', text)
        self.post({"ticket": "FIX.2", "priority": "P1"})
        self.assertEqual(self.store.events[-1]["to"], "coordinator")

    def test_the_mark_goes_when_the_record_moves(self):
        self.post({"ticket": "FIX.1", "priority": "P0"})
        for moved in ("P0", "P1"):
            self.records[0]["priority"] = moved
            self.source.forget()
            self.assertNotIn('class="asked"', self.source.text(force=True))

    def test_a_request_the_record_cannot_take_is_refused_and_writes_nothing(self):
        for body in ({"ticket": "FIX.1", "priority": "P2"}, {"ticket": "FIX.9", "priority": "P1"},
                     {"ticket": "FIX.1", "priority": "P5"}, {"ticket": ["FIX.1"], "priority": "P1"}):
            self.assertEqual(self.post(body)[0], 400, body)
        self.assertEqual(self.post({"ticket": "FIX.1", "priority": "P1"}, token="wrong")[0], 403)
        self.assertEqual(self.post({"ticket": "FIX.1", "priority": "P1"}, headers={"Origin": "http://evil.example"})[0], 403)
        self.assertEqual(self.store.events, [])

    def test_the_user_can_take_a_request_back(self):
        self.post({"ticket": "FIX.1", "priority": "P0"})
        self.assertEqual(self.post({"ticket": "FIX.1", "priority": "P2"})[0], 200)
        self.assertEqual(status_priority.pending(self.store.events, {"FIX.1": "P2"}), {})

    def test_the_message_form_still_addresses_a_session_and_there_is_no_quick_card(self):
        text = self.source.text()
        self.assertIn('<form id="send"', text)
        self.assertNotIn('class="quick"', text)
        self.assertIn('value="s1"', text)
        self.assertEqual(self.post({"to": "s1", "text": "look at FIX.1 first"}, path="/say")[0], 200)
        caves = {"session": "s1", "name": "Caves", "role": "", "machine": "one"}
        [said] = status_messages.unread(self.store.events, caves, NOW)
        self.assertEqual((said["text"], said.get("type"), said["actor"]), ("look at FIX.1 first", None, "user"))

    def test_priority_buttons_are_in_the_topics_tab_only(self):
        self.records[0]["stage"] = "in-progress"
        self.source.refresh()
        text = self.source.text(force=True)
        panels = re.findall(r'<div class="tab-panel" id="panel-([a-z-]+)" role="tabpanel"(?: hidden)?>', text)
        starts = [text.index(f'<div class="tab-panel" id="panel-{name}"') for name in panels] + [text.index("</main>")]
        parts = {name: text[starts[n]:starts[n + 1]] for n, name in enumerate(panels)}
        self.assertIn("data-prio=", parts["topics"])
        for name in ("overview", "communication", "acceptance", "landed"):
            self.assertNotIn("data-prio=", parts[name], name)
        self.assertIn("<b>P2</b>", parts["overview"])


class Apply(unittest.TestCase):
    def test_pending_requests_are_written_into_the_records_and_then_none_is_left(self):
        events = [{"at": "2026-12-09T11:00:00Z", "kind": "priority", "actor": "user", "id": "p1", "ticket": "FIX.1", "from": "P2",
                   "priority": "P3"},
                  {"at": "2026-12-09T11:10:00Z", "kind": "priority", "actor": "user", "id": "p2", "ticket": "FIX.1", "from": "P2",
                   "priority": "P0"},
                  {"at": "2026-12-09T11:20:00Z", "kind": "priority", "session": "s1", "id": "p3", "ticket": "FIX.2", "from": "P3",
                   "priority": "P0"}]
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp, "docs/tasks/backlog/fixes")
            folder.mkdir(parents=True)
            for row in RECORDS:
                (folder / f"{row['id']}.md").write_text(
                    f'---\nid: "{row["id"]}"\nkind: "fix"\nstatus: "open"\npriority: "{row["priority"]}"\nowner: "x"\n---\n\n# {row["title"]}\n')
            rows = task_index.load(Path(tmp))
            wanted = status_priority.to_apply(events, rows)
            self.assertEqual([(w["ticket"], w["priority"]) for w in wanted], [("FIX.1", "P0")])
            task_index.set_priority(Path(tmp), next(r for r in rows if r["id"] == "FIX.1"), "P0")
            rows = task_index.load(Path(tmp))
            self.assertEqual({r["id"]: r["priority"] for r in rows}, {"FIX.1": "P0", "FIX.2": "P3"})
            self.assertEqual(status_priority.to_apply(events, rows), [])


class Blockers(unittest.TestCase):
    def test_a_seen_blocker_blocked_again_leads_and_seen_ones_fold_last(self):
        def issue(name, acknowledged=False, state=""):
            return {"key": name, "title": name, "text": "why", "acknowledged": acknowledged,
                    "assignment": {"id": "a", "to": "worker", "resolution": {"state": state}} if state else None}
        found = [issue("quiet", True), *(issue(f"new{n}") for n in range(6)), issue("again", True, "blocked")]
        with mock.patch.object(status_page.status_board, "attention", return_value=found):
            text = status_page.status_overview.issues({}, status_store.now())
        self.assertIn("7 new · 8 open", text)
        self.assertLess(text.index('id="issue-again"'), text.index('id="issue-new0"'))
        folded = text.split('id="more-issues"', 1)[1]
        self.assertIn("2 new · 1 seen", folded)
        self.assertIn('id="issue-quiet"', folded)
        self.assertNotIn('id="issue-again"', folded)


if __name__ == "__main__":
    unittest.main()
