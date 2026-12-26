"""Board messages wake a waiting session (tools/status_wake.py, FEAT.608): what the hooks print, when a stop is
blocked, who a message may be sent to, and when the waiter ends."""
import datetime
import io
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import status  # noqa: E402
import status_messages  # noqa: E402
import status_store  # noqa: E402
import status_wake  # noqa: E402
from tests.status_support import patch_status_env  # noqa: E402

NOW = status_store.moment("2026-12-13T12:00:00Z")


def ago(hours: float) -> str:
    return status_store.stamp(NOW - datetime.timedelta(hours=hours))


def entry(ident: str, to: str, hours: float, **fields) -> dict:
    return {"at": ago(hours), "machine": "one", "kind": "message", "id": ident, "to": to, "text": f"text {ident}",
            "session": "s-sender", "acks": [], "responses": [], **fields}


class TurnLines(unittest.TestCase):
    def test_directed_first_recent_broadcasts_then_a_count(self):
        found = [entry("old", "all", 30), entry("new", "all", 1), entry("mine", "tools", 2)]
        lines = status_wake.turn_lines(found, NOW, True)
        self.assertIn("1 message(s) to you", lines[0])
        self.assertIn("mine", lines[1])
        self.assertTrue(any("new" in line for line in lines[2:4]))
        self.assertFalse(any("text old" in line for line in lines))
        self.assertIn("1 older broadcast(s)", lines[-1])

    def test_missing_waiter_is_said_last(self):
        self.assertEqual(status_wake.turn_lines([], NOW, False), [])
        self.assertEqual(status_wake.turn_lines([], NOW, True), [])
        self.assertEqual(status_wake.turn_lines([], NOW, None), [])


class StopReason(unittest.TestCase):
    def test_a_broadcast_with_a_waiter_never_blocks(self):
        self.assertEqual(status_wake.stop_reason([entry("b", "all", 1)], True), "")

    def test_a_directed_message_blocks(self):
        reason = status_wake.stop_reason([entry("d", "tools", 1)], True)
        self.assertIn("text d", reason)
        self.assertNotIn(status_wake.WAITER_LINE, reason)

    def test_no_waiter_blocks(self):
        self.assertEqual(status_wake.stop_reason([], False), "")


class Beat(unittest.TestCase):
    def run_beat(self, said: dict, found: list[dict], waiting: bool, **env) -> str:
        out = io.StringIO()
        with patch_status_env(**env), tempfile.TemporaryDirectory() as folder, \
                mock.patch.object(status, "hook_input", return_value=said), \
                mock.patch.object(status.store, "live", return_value=True), \
                mock.patch.object(status.store, "store_root", return_value=Path(folder)), \
                mock.patch.object(status.store, "ready", return_value=True), \
                mock.patch.object(status.store, "session", return_value={"session": "s-tools", "name": "Tools"}), \
                mock.patch.object(status, "unread_here", return_value=found), \
                mock.patch.object(status_wake, "waiting", return_value=waiting), \
                mock.patch.object(status.store, "now", return_value=NOW), \
                mock.patch.object(status, "snapshot_now", return_value={"at": status_store.stamp(NOW)}), \
                mock.patch.object(status, "worktrees_here", return_value=[]), \
                mock.patch.object(status.store, "put_machine"), \
                mock.patch.object(status.store, "append"), \
                mock.patch("sys.stdout", out):
            status.beat({})
        return out.getvalue()

    def test_stop_blocks_on_a_directed_message(self):
        printed = self.run_beat({"hook_event_name": "Stop"}, [entry("d", "tools", 1)], True)
        said = json.loads(printed)
        self.assertEqual(said["decision"], "block")
        self.assertIn("text d", said["reason"])

    def test_stop_already_continued_never_blocks_again(self):
        printed = self.run_beat({"hook_event_name": "Stop", "stop_hook_active": True}, [entry("d", "tools", 1)], False)
        self.assertEqual(printed, "")

    def test_stop_with_nothing_to_say_prints_nothing(self):
        self.assertEqual(self.run_beat({"hook_event_name": "Stop"}, [entry("b", "all", 1)], True), "")

    def test_a_run_the_controller_wakes_is_never_asked_for_a_waiter(self):
        self.assertEqual(self.run_beat({"hook_event_name": "Stop"}, [], False, INDEMMA_WAKE="adapter"), "")
        self.assertNotIn(status_wake.WAITER_LINE,
                         self.run_beat({"hook_event_name": "UserPromptSubmit"}, [], False, INDEMMA_WAKE="adapter"))

    def test_the_prompt_acks_only_the_broadcasts_it_printed(self):
        with mock.patch.object(status_messages, "ack") as acked:
            self.run_beat({"hook_event_name": "UserPromptSubmit"}, [entry("new", "all", 1), entry("old", "all", 30)], True)
        acked.assert_called_once()
        self.assertEqual(acked.call_args[0][0], ["new"])

    def test_prompt_prints_the_turn_lines(self):
        printed = self.run_beat({"hook_event_name": "UserPromptSubmit"}, [entry("d", "tools", 1)], False)
        self.assertIn("text d", printed)
        self.assertNotIn(status_wake.WAITER_LINE, printed)


class HeldNames(unittest.TestCase):
    def test_current_names_roles_machines_and_ids(self):
        events = [
            {"at": ago(50), "machine": "one", "kind": "message", "session": "s-gone-0001", "name": "Gone"},
            {"at": ago(10), "machine": "one", "kind": "message", "session": "s-tools-0001", "name": "Old title"},
            {"at": ago(2), "machine": "two", "kind": "hello", "session": "s-tools-0001", "name": "Tools", "role": "Coordinator"},
        ]
        held = status_messages.held_names(events, [], NOW)
        self.assertTrue({"tools", "coordinator", "s-tools-0001", "s-tools-", "one", "two", "all", "user"} <= held)
        self.assertNotIn("old title", held)
        self.assertNotIn("gone", held)

    def test_the_snapshot_name_wins(self):
        events = [{"at": ago(1), "machine": "one", "kind": "message", "session": "s-1", "name": "Before"}]
        machines = [{"machine": "one", "sessions": [{"id": "s-1", "name": "After"}]}]
        held = status_messages.held_names(events, machines, NOW)
        self.assertIn("after", held)
        self.assertNotIn("before", held)


class Say(unittest.TestCase):
    def test_an_unknown_receiver_is_refused(self):
        with tempfile.TemporaryDirectory() as folder, \
                mock.patch.object(status.store, "store_root", return_value=Path(folder)), \
                mock.patch.object(status.store, "ready", return_value=True), \
                mock.patch.object(status.store, "read_events", return_value=[]), \
                mock.patch.object(status.store, "read_machines", return_value=[{"machine": "one", "sessions": []}]), \
                mock.patch.object(status_messages, "post") as post, \
                mock.patch("sys.stderr", io.StringIO()) as err:
            self.assertEqual(status.say({"to": "nobody"}, ["hi"]), 2)
            post.assert_not_called()
            self.assertIn("one", err.getvalue())


class Waiter(unittest.TestCase):
    def setUp(self):
        env = patch_status_env()
        env.start()
        self.addCleanup(env.stop)

    def test_the_record_names_a_live_process_only(self):
        with tempfile.TemporaryDirectory() as folder:
            store = Path(folder)
            (store / ".git").mkdir()
            self.assertFalse(status_wake.waiting(store, "s-1"))
            status_wake.record(store, "s-1", os.getpid())
            self.assertTrue(status_wake.waiting(store, "s-1"))
            (status_wake.waiters_dir(store) / "s-1").write_text(json.dumps({"pid": os.getpid(), "start": "0"}))
            self.assertFalse(status_wake.waiting(store, "s-1"))

    def test_ends_on_a_new_directed_message_only(self):
        rounds = [[entry("seen", "tools", 1)], [entry("seen", "tools", 1), entry("b", "all", 0)],
                  [entry("seen", "tools", 1), entry("new", "tools", 0)]]
        with tempfile.TemporaryDirectory() as folder:
            store = Path(folder)
            (store / ".git").mkdir()
            with mock.patch.object(status_store, "session", return_value={"session": "s-tools", "name": "Tools"}), \
                    mock.patch.object(status_store, "store_root", return_value=store), \
                    mock.patch.object(status_wake, "pull_if_stale"), \
                    mock.patch.object(status_wake, "unread_now", side_effect=[rounds[0], *rounds]), \
                    mock.patch.object(status_wake.time, "sleep"), \
                    mock.patch("sys.stdout", io.StringIO()) as out:
                self.assertEqual(status_wake.wait(minutes=60), 0)
            self.assertIn("text new", out.getvalue())
            self.assertNotIn("text seen", out.getvalue())

    def test_an_unreadable_event_line_does_not_stop_the_waiter(self):
        bad = status_store.BadEvent("events/arch/2026-12-17.jsonl:2: not an event line")
        with tempfile.TemporaryDirectory() as folder:
            store = Path(folder)
            (store / ".git").mkdir()
            with mock.patch.object(status_store, "session", return_value={"session": "s-tools", "name": "Tools"}), \
                    mock.patch.object(status_store, "store_root", return_value=store), \
                    mock.patch.object(status_wake, "pull_if_stale"), \
                    mock.patch.object(status_wake, "unread_now", side_effect=[bad, bad, [entry("new", "tools", 0)]]), \
                    mock.patch.object(status_wake.time, "sleep"), \
                    mock.patch("sys.stderr", io.StringIO()) as err, mock.patch("sys.stdout", io.StringIO()) as out:
                self.assertEqual(status_wake.wait(minutes=60), 0)
            self.assertIn("text new", out.getvalue())
            self.assertEqual(err.getvalue().count("not an event line"), 1)

    def test_refuses_outside_a_session(self):
        with mock.patch.object(status_store, "session", return_value={"session": "", "name": ""}), \
                mock.patch("sys.stderr", io.StringIO()):
            self.assertEqual(status_wake.wait(minutes=1), 2)

    def test_a_failed_pull_leaves_the_store_stale_and_reports_local_only(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch("sys.stderr", io.StringIO()) as err:
            store = Path(folder)
            (store / ".git").mkdir()
            with mock.patch.object(status_store, "pull", side_effect=[("", "offline"), ("revision", "")]):
                status_wake.pull_if_stale(store)
                self.assertFalse((store / ".git/pulled-at").exists())
                self.assertIn("offline", err.getvalue())
                status_wake.pull_if_stale(store)
                self.assertTrue((store / ".git/pulled-at").is_file())

    def test_pulls_once_a_minute_per_store(self):
        with tempfile.TemporaryDirectory() as folder:
            store = Path(folder)
            (store / ".git").mkdir()
            with mock.patch.object(status_store, "pull", return_value=("revision", "")) as pull:
                status_wake.pull_if_stale(store)
                status_wake.pull_if_stale(store)
            self.assertEqual(pull.call_count, 1)


if __name__ == "__main__":
    unittest.main()
