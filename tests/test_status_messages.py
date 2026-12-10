"""Messages in the state store (tools/status_messages.py, FEAT.583): who a message reaches, when it counts as read
and when the board calls it unanswered."""
import datetime
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import status_messages  # noqa: E402
import status_store  # noqa: E402
from tests.git_store_support import disable_git_store_maintenance  # noqa: E402

NOW = status_store.moment("2026-12-09T12:00:00Z")


def ago(minutes: float) -> str:
    return status_store.stamp(NOW - datetime.timedelta(minutes=minutes))


def message(ident: str, to: str, minutes: float, session: str = "s-sender", **fields) -> dict:
    return {"at": ago(minutes), "machine": "one", "kind": "message", "id": ident, "to": to, "text": "words",
            "session": session, **fields}


def ack(ids: list[str], session: str, minutes: float = 1, machine: str = "one") -> dict:
    return {"at": ago(minutes), "machine": machine, "kind": "ack", "of": ids, "session": session}


TOOLS = {"session": "s-tools", "name": "Tools", "role": "topic", "machine": "one"}
OTHER = {"session": "s-other", "name": "Sounds", "role": "topic", "machine": "two"}


class Reach(unittest.TestCase):
    def test_a_message_reaches_a_name_a_role_a_machine_and_everyone_but_not_its_sender(self):
        events = [message("a", "tools", 5), message("b", "TOPIC", 5), message("c", "one", 5), message("d", "all", 5),
                  message("e", "Sounds", 5), message("f", "all", 5, session="s-tools")]
        self.assertEqual([m["id"] for m in status_messages.unread(events, TOOLS, NOW)], ["a", "b", "c", "d"])
        self.assertEqual([m["id"] for m in status_messages.unread(events, OTHER, NOW)], ["b", "d", "e", "f"])

    def test_the_role_comes_from_the_sessions_last_hello(self):
        events = [{"at": ago(9), "machine": "one", "kind": "hello", "session": "s-tools", "role": "worker"},
                  {"at": ago(8), "machine": "one", "kind": "hello", "session": "s-tools", "role": "coordinator"}]
        who = status_messages.me(events, {"session": "s-tools", "name": "Tools"}, "one")
        self.assertEqual(who["role"], "coordinator")

    def test_an_old_message_leaves_the_inbox(self):
        events = [message("a", "tools", 60 * 24 * 8)]
        self.assertEqual(status_messages.unread(events, TOOLS, NOW), [])


class Read(unittest.TestCase):
    def test_a_message_to_one_receiver_is_read_by_the_first_ack(self):
        events = [message("a", "topic", 5), ack(["a"], "s-other", machine="two")]
        self.assertEqual(status_messages.unread(events, TOOLS, NOW), [])

    def test_a_message_to_everyone_is_read_per_session(self):
        events = [message("a", "all", 5), ack(["a"], "s-other", machine="two")]
        self.assertEqual([m["id"] for m in status_messages.unread(events, TOOLS, NOW)], ["a"])
        self.assertEqual(status_messages.unread(events, OTHER, NOW), [])


class Unanswered(unittest.TestCase):
    def test_only_an_addressed_message_without_any_ack_and_past_the_wait_is_unanswered(self):
        events = [message("old", "Sounds", 45), message("new", "Sounds", 5), message("read", "Sounds", 45),
                  message("wide", "all", 45), ack(["read"], "s-other")]
        self.assertEqual([m["id"] for m in status_messages.unanswered(events, NOW)], ["old"])


class Commands(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.store = Path(self.tmp.name) / "store"
        self.sessions = Path(self.tmp.name) / "sessions"
        self.sessions.mkdir()
        subprocess.run(["git", "init", "-q", "-b", "main", str(self.store)], check=True)
        disable_git_store_maintenance(self.store)
        for key, value in (("user.email", "test@example.invalid"), ("user.name", "test")):
            subprocess.run(["git", "-C", str(self.store), "config", key, value], check=True)
        for pid, ident, name in (("1", "s-tools", "Tools"), ("2", "s-other", "Sounds")):
            (self.sessions / f"{pid}.json").write_text(json.dumps({"sessionId": ident, "name": name, "pid": 0}))

    def run_as(self, ident: str, *words: str) -> subprocess.CompletedProcess:
        env = {**os.environ, "INDEMMA_STATUS_REPO": str(self.store), "INDEMMA_MACHINE": "one",
               "INDEMMA_SESSIONS_DIR": str(self.sessions), "CLAUDE_CODE_SESSION_ID": ident, "CLAUDE_PID": ""}
        return subprocess.run([sys.executable, "-B", str(ROOT / "tools/status.py"), *words], capture_output=True, text=True, env=env)

    def test_a_message_said_to_a_session_is_in_its_inbox_until_it_acknowledges(self):
        said = self.run_as("s-tools", "say", "--to=Sounds", "--about=FEAT.1", "the", "branch", "is", "ready")
        self.assertEqual(said.returncode, 0, said.stderr)
        ident = said.stdout.split()[2]
        inbox = self.run_as("s-other", "inbox").stdout
        self.assertIn(f"{ident} ", inbox)
        self.assertIn("Tools -> Sounds [FEAT.1]: the branch is ready", inbox)
        self.assertIn("no unread", self.run_as("s-tools", "inbox").stdout)
        self.assertEqual(self.run_as("s-other", "ack", ident).returncode, 0)
        self.assertIn("no unread", self.run_as("s-other", "inbox").stdout)

    def test_a_state_note_is_read_back_by_its_topic(self):
        self.assertEqual(self.run_as("s-tools", "note", "--topic=board", "slice 2 handed over;", "next the page").returncode, 0)
        told = self.run_as("s-other", "notes", "board").stdout
        self.assertIn("Tools: slice 2 handed over; next the page", told)

    def test_the_hook_prints_the_unread_messages_and_nothing_when_there_are_none(self):
        self.assertEqual(self.run_as("s-other", "beat").stdout, "")
        self.run_as("s-tools", "say", "--to=all", "main is red")
        self.assertIn("main is red", self.run_as("s-other", "beat").stdout)
        self.run_as("s-other", "ack", "--all")
        self.assertEqual(self.run_as("s-other", "beat").stdout, "")


if __name__ == "__main__":
    unittest.main()
