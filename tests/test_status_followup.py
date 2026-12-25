import datetime
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import status_board
import status_dispatch
import status_followup
import status_messages
import status_overview
import status_store


class Followup(unittest.TestCase):
    def setUp(self):
        self.now = status_store.moment("2026-12-15T12:00:00Z")
        self.since = self.at(90)
        self.events = []
        self.machines = []
        self.hello("worker", "worker")

    def at(self, minutes):
        return status_store.stamp(self.now - datetime.timedelta(minutes=minutes))

    def event(self, kind, minutes=15, **fields):
        row = dict(at=self.at(minutes), machine="arch", kind=kind, **fields)
        self.events.append(row)
        return row

    def hello(self, owner, role):
        self.event("hello", 60, role=role, session=owner, topics=["Doors"])

    def due(self):
        return list(status_followup.due(self.events, self.machines, self.now, self.since))

    def save(self, kind, fields, **_):
        return self.event(kind, 0, **fields(self.events))

    def enqueue(self):
        with mock.patch.object(status_store, "append", self.save):
            return status_followup.enqueue(None, list(self.events), self.machines, self.now, self.since)

    def test_answer_ack_without_pickup_causes_one_request(self):
        self.event("message", 60, type="question", session="worker", id="q", to="user", topic="Doors")
        self.assertFalse(self.due())
        answer = self.event("message", 3, type="answer", parent="q", id="a", to="worker", actor="user")
        self.assertFalse(self.due())
        answer["at"] = self.at(12)
        self.event("ack", 5, session="worker", of=["a"])
        self.assertEqual(self.due()[0]["followup_of"], "a")
        saved = self.enqueue()
        self.assertFalse(status_dispatch.signals(saved, []))
        self.assertFalse(self.due())
        self.event("message_state", 0, of=saved[-1]["id"], state="blocked")
        self.assertFalse(status_dispatch.signals(self.events, []))
        self.assertFalse(self.due())

    def test_dispatch_defers_followup_and_does_not_backfill(self):
        self.event("message", 60, type="question", session="worker", id="q", to="user", topic="Doors")
        self.event("message", 12, type="answer", parent="q", id="a", to="worker", actor="user")
        with tempfile.TemporaryDirectory() as tmp, mock.patch.object(status_dispatch, "folder", return_value=Path(tmp)), \
                mock.patch.object(status_store, "now", return_value=self.now), mock.patch.object(status_store, "append") as write:
            home = Path(tmp)
            status_dispatch.save(home / "config.json", {"enabled": True, "adapter": "command",
                                                        "command": [sys.executable, "-c", "import sys; sys.stdin.read()"]})
            status_dispatch.tick(home, list(self.events), [], now=100)
            write.assert_not_called()
            status_dispatch.save(home / "state.json", {"followup_since": self.since})
            write.side_effect = lambda kind, fields, **options: self.save(kind, fields) if callable(fields) else None
            result = status_dispatch.tick(home, list(self.events), [], now=101)
            self.assertNotIn("run", result)
            self.assertEqual(self.events[-1]["followup_of"], "a")
            with mock.patch.object(status_dispatch.subprocess, "Popen") as run:
                status_dispatch.tick(home, list(self.events), [], now=102)
                run.assert_not_called()

    def test_handoff_requires_explicit_continuation_and_defers_for_job(self):
        item = self.event("note", handoff=True, id="h", session="worker", topic="Doors", next="Fix hinges")
        self.assertFalse(self.due())
        item["resume"] = True
        self.event("session", 12, session="worker", state="closed")
        self.assertEqual(self.due()[0]["followup_of"], "h")
        self.machines = [dict(machine="arch", at=self.at(0), jobs=[dict(session="worker")])]
        self.assertFalse(self.due())
        self.machines = []
        self.event("topic", 3, id="p", session="other", topic="Doors", state="done")
        self.assertFalse(self.due())

    def test_watch_does_not_resurrect_history_or_holds(self):
        item = self.event("topic", 40, id="t", session="worker", topic="Doors", state="working", next="Check")
        self.assertTrue(self.due())
        self.since = self.at(35)
        self.assertFalse(self.due())
        self.since = self.at(60)
        item["blocked"] = "Wait for approval"
        self.assertFalse(self.due())
        item["blocked"] = "None"
        self.event("session", 10, session="worker", state="waiting")
        self.assertFalse(self.due())

    def live(self, advisor=True):
        self.event("session", 35, session="worker", state="working", branch="fix/doors")
        workers = ["worker"]
        if advisor:
            self.hello("critic", "advisor")
            workers.append("critic")
        self.machines = [dict(machine="arch", at=self.at(0), sessions=[
            dict(id=who, updated=self.now.timestamp(), status="working") for who in workers])]

    def resolve(self, who, item, state, evidence):
        with mock.patch.object(status_store, "session", return_value={"session": who, "name": who}):
            status_messages.resolve(item["id"], state, evidence, write=self.save)

    def test_independent_assessments_and_branch_scoped_stop(self):
        self.live()
        self.enqueue()
        worker, critic = self.events[-2:]
        self.assertEqual([worker["to"], critic["to"]], ["worker", "critic"])
        self.assertFalse(self.due())
        with self.assertRaises(ValueError):
            self.resolve("worker", critic, "done", "self review")
        with self.assertRaises(ValueError):
            self.resolve("critic", critic, "done", "")
        self.resolve("worker", worker, "done", "Checked plan, hinge next")
        self.resolve("critic", critic, "blocked", "Missing <hinge> test")
        self.assertEqual(len(self.due()), 1)
        self.assertTrue(status_followup.review_holds(self.events, "fix/doors"))
        self.assertFalse(status_followup.review_holds(self.events, "fix/other"))
        data = dict(records=[], events=self.events, machines=[], branches=[])
        html = status_overview.issues(data, self.now, found=status_board.attention(data, self.now))
        self.assertIn("Missing &lt;hinge&gt; test", html)
        self.assertNotIn("Checked plan", html)
        with self.assertRaises(ValueError):
            self.resolve("critic", critic, "working", "Looking again")
        self.resolve("critic", critic, "done", "Hinge test passes")
        self.assertFalse(status_followup.review_holds(self.events, "fix/doors"))
        self.assertFalse(self.due())
        self.now += datetime.timedelta(minutes=31)
        self.live()
        self.assertEqual(len(self.due()), 2)

    def test_unfinished_session_without_topic_report_and_unknown_machine_activity(self):
        self.live(False)
        self.events[-1]["next"] = "Fix hinge"
        self.machines[0]["sessions"][0]["status"] = "unknown"
        requests = self.due()
        self.assertEqual(len(requests), 1)
        self.assertTrue(requests[0]["followup_of"].startswith("session-"))
        self.event("session", 2, state="closed", session="worker")
        self.assertFalse(self.due())

    def test_advisor_fallback_timeout_and_deduplication(self):
        self.live(False)
        self.enqueue()
        self.assertEqual(self.events[-1]["to"], "coordinator")
        self.now += datetime.timedelta(minutes=11)
        self.assertEqual(len(self.due()), 1)
        self.enqueue()
        self.assertFalse(self.due())
