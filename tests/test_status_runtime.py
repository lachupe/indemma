import datetime
import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import status_harnesses
import status_runtime
import status_store
from tests.status_support import patch_status_env

NOW = status_store.moment("2026-12-15T12:00:00Z")


class Runtime(unittest.TestCase):
    def test_explicit_resumption_clears_a_previous_blocker_but_registration_does_not(self):
        events = [self.event(state="blocked", blocked="Coordinator integration."), self.event(role="worker")]
        def current():
            return status_runtime.sessions(events, "test", [], NOW)[0]
        self.assertEqual(current()["blocked"], "Coordinator integration.")
        events.append(self.event(state="working"))
        self.assertNotIn("blocked", current())
        events.append(self.event(state="waiting", blocked="Review"))
        self.assertEqual(current()["blocked"], "Review")

    def event(self, **fields):
        return dict(kind="session", session="s", machine="test", at="2026-12-15T11:59:00Z", **fields)

    def test_explicit_report_wins_in_event_time_order_and_expired_work_is_unknown(self):
        events = [self.event(state="working", doing="new"), dict(self.event(state="idle"), at="2026-12-15T11:00:00Z")]
        one = status_runtime.sessions(events, "test", [], NOW)[0]
        self.assertEqual((one["status"], one["doing"]), ("working", "new"))
        one = status_runtime.sessions(events, "test", [], NOW + datetime.timedelta(hours=1))[0]
        self.assertEqual(one["status"], "unknown")
        observed = status_runtime.sessions(events, "test", [], NOW + datetime.timedelta(hours=1), [{"session": "s", "name": "gate"}])[0]
        self.assertEqual(observed["status"], "working")
        self.assertEqual(observed["observed_jobs"], ["gate"])

    def test_what_a_session_said_it_does_fades_after_some_hours_and_a_new_saying_replaces_it_whole(self):
        events = [self.event(state="working", doing="bake", next="land")]
        one = status_runtime.sessions(events, "test", [], NOW)[0]
        self.assertEqual((one["doing"], one["next"]), ("bake", "land"))
        events.append(dict(self.event(doing="review"), at="2026-12-15T11:59:30Z"))
        one = status_runtime.sessions(events, "test", [], NOW)[0]
        self.assertEqual((one["doing"], one.get("next")), ("review", None))
        later = NOW + datetime.timedelta(hours=status_runtime.SAID_HOURS + 1)
        one = status_runtime.sessions(events, "test", [], later, [{"session": "s", "name": "gate"}])[0]
        self.assertEqual(one["status"], "working")
        self.assertNotIn("doing", one)
        self.assertNotIn("doing", status_runtime.sessions([], "test", [{"id": "s", "status": "busy", "doing": "old"}], NOW)[0])

    def test_recent_metadata_cannot_renew_expired_work(self):
        now = NOW + datetime.timedelta(hours=1)
        native = [{"id": "s", "updated": now.timestamp(), "status": "unknown"}]
        rows = status_runtime.sessions([self.event(state="working")], "test", native, now)
        self.assertFalse(status_runtime.current(rows[0]))

    def test_idle_process_must_still_be_alive(self):
        with tempfile.TemporaryDirectory() as home:
            folder = Path(home)
            (folder / "1.json").write_text('{"pid":1,"sessionId":"s","status":"idle","updatedAt":1000}')
            for alive in (True, False):
                native = status_harnesses.claude_sessions(folder, lambda cwd: True, lambda pid: alive)
                rows = status_runtime.sessions([], "test", native, NOW)
                self.assertEqual([r["status"] for r in rows], ["idle"] if alive else [])

    def test_neutral_service_identity_and_provider_metadata_are_one_session(self):
        events = [self.event(harness_session="native", state="working", name="Coordinator run")]
        native = [{"id": "native", "name": "CLI task", "status": "unknown", "harness": "codex"}]
        rows = status_runtime.sessions(events, "test", native, NOW)
        self.assertEqual(len(rows), 1)
        self.assertEqual((rows[0]["id"], rows[0]["name"], rows[0]["status"]), ("s", "Coordinator run", "working"))

    def test_service_events_cannot_register_a_session_and_closed_stays_closed(self):
        self.assertEqual(status_runtime.sessions([self.event(actor="tool")], "test", [], NOW), [])
        one = status_runtime.sessions([self.event(state="closed")], "test", [], NOW + datetime.timedelta(hours=1))[0]
        self.assertEqual(one["status"], "closed")

    def test_report_uses_neutral_identity_and_validates_fields(self):
        with patch_status_env(INDEMMA_SESSION_ID="neutral", INDEMMA_HARNESS="example"):
            write = mock.Mock()
            status_runtime.report({"state": "blocked", "blocked": "Needs input", "topics": "UX, Sound"}, write=write)
            fields = write.call_args.args[1]
            self.assertEqual(fields["topics"], ["UX", "Sound"])
            self.assertEqual(fields["harness"], "example")
            for fields in ({"state": "alive"}, {"doing": True}, {"wake": "magic"}):
                with self.assertRaises(ValueError):
                    status_runtime.report(fields, write=write)

    def test_codex_metadata_never_claims_an_unconfirmed_agent_is_working(self):
        with tempfile.TemporaryDirectory() as home:
            path = Path(home)
            with sqlite3.connect(path / "state_5.sqlite") as db:
                db.execute("CREATE TABLE threads(id TEXT, title TEXT, cwd TEXT, updated_at INTEGER, archived INTEGER)")
                db.executemany("INSERT INTO threads VALUES(?,?,?,?,?)", [("a", "Open", "project", 100, 0), ("b", "Closed", "project", 100, 1)])
            rows = status_harnesses.codex_sessions(path, lambda cwd: cwd == "project", 0)
            self.assertEqual([row["status"] for row in rows], ["unknown", "closed"])
            self.assertFalse(rows[0]["model"])
            with sqlite3.connect(path / "state_5.sqlite") as db:
                db.execute("ALTER TABLE threads ADD COLUMN model TEXT")
                db.execute("UPDATE threads SET model = 'model-a' WHERE id = 'a'")
            rows = status_harnesses.codex_sessions(path, lambda cwd: True, 0)
            self.assertEqual({row["id"]: row["model"] for row in rows}, {"a": "model-a", "b": ""})
