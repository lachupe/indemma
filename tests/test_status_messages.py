"""Messages in the state store (tools/status_messages.py, FEAT.583): who a message reaches, when it counts as read
and when the board calls it unanswered."""
import datetime
import json
import subprocess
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
from tests.git_store_support import disable_git_store_maintenance  # noqa: E402
from tests.status_support import patch_status_env, status_env  # noqa: E402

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


class Requests(unittest.TestCase):
    def test_only_sender_recipient_coordinator_or_user_can_resolve_a_request(self):
        events = [message("action", "Tools", 5, request=True)]
        def write(kind, fields, **kwargs):
            value = fields(events)
            events.append({"kind": kind, "at": ago(0), **value})
            return events[-1]
        with mock.patch.object(status_messages, "me", return_value=OTHER):
            with self.assertRaises(ValueError):
                status_messages.resolve("action", "done", write=write)
        with mock.patch.object(status_messages, "me", return_value=TOOLS):
            status_messages.resolve("action", "working", write=write)
            self.assertEqual(len(status_messages.Messages(events).pending_requests()), 1)
            status_messages.resolve("action", "done", write=write)
            self.assertEqual(status_messages.Messages(events).pending_requests(), [])
        self.assertEqual(len([e for e in events if e["kind"] == "message_state"]), 2)

    def test_new_reply_raises_an_old_conversation_without_deleting_history(self):
        events = [message("old", "Tools", 20), message("new", "Tools", 10),
                  message("reply", "Tools", 1, parent="old", type="reply")]
        threads = status_messages.Messages(events).threads()
        self.assertEqual([entry["id"] for entry in threads], ["old", "new"])
        self.assertEqual(threads[0]["responses"][0]["id"], "reply")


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

    def test_a_message_pinned_to_a_session_is_read_only_by_that_sessions_ack(self):
        events = [message("a", "s-tools", 5, session_to=True), ack(["a"], "s-other", machine="two")]
        self.assertEqual([m["id"] for m in status_messages.unread(events, TOOLS, NOW)], ["a"])
        events.append(ack(["a"], "s-tools"))
        self.assertEqual(status_messages.unread(events, TOOLS, NOW), [])

    def test_a_message_to_everyone_is_read_per_session(self):
        events = [message("a", "all", 5), ack(["a"], "s-other", machine="two")]
        self.assertEqual([m["id"] for m in status_messages.unread(events, TOOLS, NOW)], ["a"])
        self.assertEqual(status_messages.unread(events, OTHER, NOW), [])


class Address(unittest.TestCase):
    def machines(self, *sessions):
        return [{"machine": "one", "sessions": [{"id": ident, "name": name} for ident, name in sessions]}]

    def test_a_name_one_live_session_holds_is_pinned_to_its_id(self):
        self.assertEqual(status_messages.address("Tools", [], self.machines(("s-tools", "Tools")), NOW), "s-tools")

    def test_a_name_two_live_sessions_hold_is_refused(self):
        with self.assertRaises(ValueError) as said:
            status_messages.address("mume-bf", [], self.machines(("s-a", "mume-bf"), ("s-b", "mume-bf")), NOW)
        self.assertIn("s-a", str(said.exception))
        self.assertIn("s-b", str(said.exception))

    def test_roles_machines_and_everyone_stay_group_addresses(self):
        events = [{"at": ago(5), "machine": "one", "kind": "hello", "session": "s-c", "name": "Coordinator", "role": "coordinator"}]
        machines = self.machines(("s-c", "Coordinator"))
        for to in ("coordinator", "one", "all"):
            self.assertEqual(status_messages.address(to, events, machines, NOW), to)

    def test_a_session_named_like_a_machine_or_everyone_does_not_capture_it(self):
        machines = self.machines(("s-a", "one"), ("s-b", "All"))
        self.assertEqual(status_messages.address("one", [], machines, NOW), "one")
        self.assertEqual(status_messages.address("all", [], machines, NOW), "all")

    def test_a_stale_machine_snapshot_holds_no_name(self):
        stale = [{"machine": "two", "at": ago(60 * 48), "sessions": [{"id": "s-old", "name": "Tools"}]}]
        self.assertEqual(status_messages.address("Tools", [], self.machines(("s-tools", "Tools")) + stale, NOW), "s-tools")

    def test_an_unknown_name_is_not_found(self):
        with self.assertRaises(LookupError):
            status_messages.address("nobody", [], self.machines(), NOW)


class Unanswered(unittest.TestCase):
    def test_a_pinned_message_acked_by_another_session_stays_unanswered(self):
        events = [message("p", "s-tools", 45, session_to=True), ack(["p"], "s-other")]
        self.assertEqual([m["id"] for m in status_messages.unanswered(events, NOW)], ["p"])

    def test_only_an_addressed_message_without_any_ack_and_past_the_wait_is_unanswered(self):
        events = [message("old", "Sounds", 45), message("new", "Sounds", 5), message("read", "Sounds", 45),
                  message("wide", "all", 45), ack(["read"], "s-other")]
        self.assertEqual([m["id"] for m in status_messages.unanswered(events, NOW)], ["old"])

    def test_answers_and_replies_wait_for_ack_and_open_questions_wait_for_an_answer(self):
        events = [message("closed", "Sounds", 55, type="question"),
                  message("answer", "s-sender", 50, type="answer", parent="closed"),
                  message("reply", "s-sender", 45, type="reply", parent="answer"),
                  message("open", "Sounds", 42, type="question"),
                  message("read-reply", "s-sender", 40, type="reply", parent="open"),
                  ack(["open", "read-reply"], "s-other")]
        self.assertEqual([m["id"] for m in status_messages.unanswered(events, NOW)], ["answer", "reply", "open"])
        events.append(ack(["answer", "reply"], "s-sender"))
        self.assertEqual([m["id"] for m in status_messages.unanswered(events, NOW)], ["open"])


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
        (self.store / "machines").mkdir()
        (self.store / "machines" / "one.json").write_text(json.dumps({"machine": "one", "sessions": [
            {"id": "s-tools", "name": "Tools"}, {"id": "s-other", "name": "Sounds"}]}))

    def env(self, ident: str, **more) -> dict:
        return status_env({"INDEMMA_STATUS_REPO": str(self.store), "INDEMMA_MACHINE": "one",
                           "INDEMMA_SESSIONS_DIR": str(self.sessions), "CLAUDE_CODE_SESSION_ID": ident,
                           "LOGNAME": "operator"}, **more)

    def run_as(self, ident: str, *words: str) -> subprocess.CompletedProcess:
        return subprocess.run([sys.executable, "-B", str(ROOT / "tools/status.py"), *words], capture_output=True,
                              text=True, env=self.env(ident))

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

    def test_tool_alert_reaches_its_own_coordinator_and_reports_do_not_wake(self):
        self.run_as("s-tools", "hello", "--role=coordinator")
        self.assertEqual(self.run_as("s-tools", "notify", "package", "failed at merge").returncode, 0)
        self.assertEqual(self.run_as("", "notify", "--report", "capture", "started views").returncode, 0)
        inbox = self.run_as("s-tools", "inbox").stdout
        self.assertIn("failed at merge", inbox)
        self.assertNotIn("started views", inbox)
        self.assertNotIn("failed at merge", self.run_as("s-other", "inbox").stdout)
        self.assertIn("started views", self.run_as("s-other", "comms", "--no-fetch").stdout)
        self.assertNotIn("started views", self.run_as("s-other", "notes").stdout)

    def test_handoff_replaces_earlier_one_only_in_the_current_brief(self):
        for text in ("yesterday", "today"):
            result = self.run_as("s-tools", "handoff", "--topic=cOordinator", "--about=FIX.11",
                                 "--done=" + text, "--next=confirm merge", "--blocked=none")
            self.assertEqual(result.returncode, 0, result.stderr)
        self.run_as("s-other", "note", "--topic=coordinator", "unrelated progress")
        brief = self.run_as("s-other", "brief", "--topic=coordinator", "--no-fetch")
        self.assertEqual(brief.returncode, 0, brief.stderr)
        for word in ("today", "FIX.11", "confirm merge", "none"):
            self.assertIn(word, brief.stdout)
        for word in ("yesterday", "unrelated progress"):
            self.assertNotIn(word, brief.stdout)
            self.assertIn(word, self.run_as("s-other", "notes", "coordinator").stdout)

    def test_invalid_handoffs_leave_the_board_unchanged(self):
        good = ["--topic=coordinator", "--done=checked", "--next=ship", "--blocked=none"]
        for args in (good[:-1], [*good, "--about=bad"], [*good, "--done=" + "x" * 600], ["--topic=typo", *good[1:]]):
            self.assertEqual(self.run_as("s-tools", "handoff", *args).returncode, 2)
        self.assertFalse(status_store.read_events(self.store))

    def test_a_state_note_is_read_back_by_its_topic(self):
        self.assertEqual(self.run_as("s-tools", "note", "--topic=board", "slice 2 handed over;", "next the page").returncode, 0)
        told = self.run_as("s-other", "notes", "board").stdout
        self.assertIn("Tools: slice 2 handed over; next the page", told)

    def test_a_session_cannot_broadcast_without_alert_and_a_broadcast_is_shown_once(self):
        refused = self.run_as("s-tools", "say", "--to=all", "landed X")
        self.assertEqual(refused.returncode, 2)
        self.assertIn("note --topic", refused.stderr)
        self.assertEqual(self.run_as("s-tools", "say", "--to=all", "--alert", "main is red").returncode, 0)
        self.assertIn("main is red", self.run_as("s-other", "beat").stdout)
        self.assertNotIn("main is red", self.run_as("s-other", "beat").stdout)

    def test_alert_goes_with_all_only(self):
        self.assertEqual(self.run_as("s-tools", "say", "--to=Sounds", "--alert", "x").returncode, 2)

    def test_a_message_to_a_name_is_pinned_and_another_ack_leaves_it_unread(self):
        said = self.run_as("s-tools", "say", "--to=Sounds", "for you")
        self.assertIn("(s-other)", said.stdout)
        ident = said.stdout.split()[2]
        self.run_as("s-tools", "ack", ident)
        self.assertIn("for you", self.run_as("s-other", "inbox").stdout)

    def test_the_hook_prints_the_unread_messages_and_only_the_waiter_line_when_there_are_none(self):
        alone = status_wake.WAITER_LINE + "\n"
        self.assertEqual(self.run_as("s-other", "beat").stdout, alone)
        self.run_as("s-tools", "say", "--to=all", "--alert", "main is red")
        self.assertIn("main is red", self.run_as("s-other", "beat").stdout)
        self.run_as("s-other", "ack", "--all")
        self.assertEqual(self.run_as("s-other", "beat").stdout, alone)

    def test_the_user_can_answer_a_question_and_the_answer_reaches_the_asker(self):
        asked = self.run_as("s-tools", "ask", "--to=user", "--options=Publish|Wait", "--topic=release", "Ship today?")
        self.assertEqual(asked.returncode, 0, asked.stderr)
        ident = asked.stdout.split()[2]
        self.assertIn("Ship today?", self.run_as("", "inbox").stdout)
        self.assertIn("1. Publish (recommended)", self.run_as("", "inbox").stdout)
        self.assertNotIn("Ship today?", self.run_as("s-other", "inbox").stdout)
        self.assertNotEqual(self.run_as("s-other", "answer", ident, "Wait").returncode, 0)
        self.assertEqual(self.run_as("", "ack", ident).returncode, 0)
        self.assertIn(ident, self.run_as("", "inbox").stdout)
        answered = self.run_as("", "answer", ident, "Publish after the build")
        self.assertEqual(answered.returncode, 0, answered.stderr)
        self.assertNotIn("Ship today?", self.run_as("", "inbox").stdout)
        self.assertIn("Publish after the build", self.run_as("s-tools", "inbox").stdout)
        self.assertNotEqual(self.run_as("", "answer", ident, "Wait").returncode, 0)
        events = status_store.read_events(self.store)
        messages = status_messages.Messages(events)
        self.assertEqual(messages.open_questions(), [])
        answer = messages.by_id[ident]["answer"]
        self.assertEqual((answer["name"], answer["text"], answer["to"]), ("operator", "Publish after the build", "s-tools"))
        self.assertIn("at", answer)
        printed = self.run_as("", "comms", "--no-fetch", "--topic=release").stdout
        self.assertIn("open questions: 0", printed)
        self.assertLess(printed.index("Ship today?"), printed.index("Publish after the build"))

    def test_a_session_closes_a_question_the_user_decided_elsewhere(self):
        asked = self.run_as("s-tools", "ask", "--to=user", "--options=Keep|Drop", "Keep the brush doors?")
        ident = asked.stdout.split()[2]
        self.assertNotEqual(self.run_as("s-other", "answer", ident, "Keep").returncode, 0)
        relayed = self.run_as("s-other", "decided", ident, "The user in chat: 'Keep them as they are'")
        self.assertEqual(relayed.returncode, 0, relayed.stderr)
        messages = status_messages.Messages(status_store.read_events(self.store))
        self.assertEqual(messages.open_questions(), [])
        answer = messages.by_id[ident]["answer"]
        self.assertTrue(answer["relayed"])
        self.assertEqual(answer["to"], "s-tools")
        self.assertNotIn("Keep the brush doors?", self.run_as("", "inbox").stdout)
        self.assertNotEqual(self.run_as("s-other", "decided", ident, "again").returncode, 0)
        said = self.run_as("s-tools", "ask", "--to=Sounds", "A peer question?")
        self.assertNotEqual(self.run_as("s-other", "decided", said.stdout.split()[2], "no").returncode, 0)

    def test_the_user_cannot_receive_or_answer_their_own_question(self):
        said = self.run_as("", "say", "--to=all", "My broadcast")
        asked = self.run_as("", "ask", "--to=all", "My question?")
        self.assertEqual((said.returncode, asked.returncode), (0, 0), said.stderr + asked.stderr)
        ident = asked.stdout.split()[2]
        self.assertIn("no unread", self.run_as("", "inbox").stdout)
        answered = self.run_as("", "answer", ident, "My own answer")
        self.assertEqual(answered.returncode, 1)
        self.assertIn("addressed to all", answered.stderr)
        inbox = self.run_as("s-other", "inbox").stdout
        self.assertIn("My broadcast", inbox)
        self.assertIn("My question?", inbox)

    def test_replies_to_your_own_reports_and_questions_reach_the_original_audience(self):
        for author in ("s-tools", ""):
            for kind, target, audience in (("say", "--to=all", "all"), ("ask", "--to=all", "all"),
                                           ("note", "--topic=board", "all"), ("say", "--to=Sounds", "s-other")):
                with self.subTest(author=author, kind=kind, target=target):
                    subject = status_messages.ident()
                    alert = ["--alert"] if target == "--to=all" else []
                    written = self.run_as(author, kind, target, *alert, subject)
                    self.assertEqual(written.returncode, 0, written.stderr)
                    parent = next(e for e in status_store.read_events(self.store) if e["text"] == subject)
                    text = f"Follow-up for {subject}"
                    replied = self.run_as(author, "reply", parent["id"], text)
                    self.assertEqual(replied.returncode, 0, replied.stderr)
                    reply = status_messages.Messages(status_store.read_events(self.store)).by_id[parent["id"]]["responses"][0]
                    self.assertEqual(reply["to"], audience)
                    self.assertIn(text, self.run_as("s-other", "inbox").stdout)
                    self.assertNotIn(text, self.run_as(author, "inbox").stdout)

    def test_answer_and_reply_sync_a_parent_written_on_another_machine(self):
        def git(folder, *args):
            subprocess.run(["git", "-C", str(folder), *args], check=True, capture_output=True)

        base = Path(self.tmp.name)
        origin, peer = base / "origin.git", base / "peer"
        git(base, "init", "-q", "--bare", "-b", "main", str(origin))
        disable_git_store_maintenance(origin)
        git(self.store, "commit", "-qm", "initial", "--allow-empty")
        git(self.store, "remote", "add", "origin", str(origin))
        git(self.store, "push", "-q", "origin", "main")
        git(base, "clone", "-q", str(origin), str(peer))
        disable_git_store_maintenance(peer)
        for key, value in (("user.email", "test@example.invalid"), ("user.name", "test")):
            git(peer, "config", key, value)

        with mock.patch.object(status_store, "push_later"):
            for kind in ("answer", "reply"):
                with self.subTest(kind=kind):
                    parent = f"remote-{kind}"
                    git(peer, "pull", "-q", "--rebase", "origin", "main")
                    with patch_status_env(self.env("s-other", INDEMMA_MACHINE="two")):
                        status_store.append("message", {"id": parent, "type": "question", "to": "s-tools", "text": "Ready?"},
                                            store=peer, push=False)
                    git(peer, "push", "-q", "origin", "main")
                    self.assertNotIn(parent, status_messages.Messages(status_store.read_events(self.store)).by_id)
                    with patch_status_env(self.env("s-tools")):
                        self.assertEqual(status.main([kind, parent, "Ready"]), 0)
                    messages = status_messages.Messages(status_store.read_events(self.store))
                    response, = messages.by_id[parent]["responses"]
                    self.assertEqual((response["type"], response["to"]), (kind, "s-other"))

    def test_replies_follow_their_parent_and_appear_in_the_addressees_inbox(self):
        asked = self.run_as("s-tools", "ask", "--to=Sounds", "Which mix?")
        self.assertEqual(asked.returncode, 0, asked.stderr)
        ident = asked.stdout.split()[2]
        self.assertIn("Which mix?", self.run_as("s-other", "inbox").stdout)
        replied = self.run_as("s-other", "reply", ident, "I need another take")
        self.assertEqual(replied.returncode, 0, replied.stderr)
        reply_id = replied.stdout.split()[2]
        self.assertEqual(self.run_as("s-tools", "reply", reply_id, "It is ready").returncode, 0)
        self.assertIn("I need another take", self.run_as("s-tools", "inbox").stdout)
        self.assertIn("It is ready", self.run_as("s-other", "inbox").stdout)
        self.assertEqual(self.run_as("s-other", "ack", "--all").returncode, 0)
        inbox = self.run_as("s-other", "inbox").stdout
        self.assertNotIn("It is ready", inbox)
        self.assertIn("Which mix?", inbox)
        printed = self.run_as("s-tools", "comms", "--no-fetch").stdout
        question, reply, followup = [next(line for line in printed.splitlines() if phrase in line)
                                    for phrase in ("Which mix?", "I need another take", "It is ready")]
        self.assertTrue(question.startswith("  "))
        self.assertTrue(reply.startswith("    "))
        self.assertTrue(followup.startswith("      "))
        self.assertLess(printed.index(question), printed.index(reply))
        self.assertLess(printed.index(reply), printed.index(followup))

    def test_legacy_messages_can_receive_replies_and_latest_reports_are_first(self):
        at = status_store.stamp()
        file = self.store / "events" / "one" / f"{at[:10]}.jsonl"
        file.parent.mkdir(parents=True)
        legacy = {"at": at, "kind": "message", "machine": "one", "session": "s-tools", "name": "Tools",
                  "id": "abc123", "to": "Sounds", "text": "Can you check this?"}
        file.write_text(json.dumps(legacy) + "\n")
        self.assertIn("Can you check this?", self.run_as("s-other", "inbox").stdout)
        self.assertEqual(self.run_as("s-other", "reply", "abc123", "Checked").returncode, 0)
        self.assertEqual(self.run_as("s-tools", "note", "--topic=release", "Build is waiting").returncode, 0)
        self.assertEqual(self.run_as("s-other", "say", "--to=all", "--alert", "--topic=release", "Build passed").returncode, 0)
        printed = self.run_as("s-tools", "comms", "--no-fetch").stdout
        self.assertLess(printed.index("Can you check this?"), printed.index("Checked"))
        self.assertLess(printed.index("Build passed"), printed.index("Build is waiting"))
        filtered = self.run_as("s-tools", "comms", "--no-fetch", "--topic=release", "--session=Sounds").stdout
        self.assertIn("Build passed", filtered)
        self.assertNotIn("Build is waiting", filtered)

    def test_old_open_questions_remain_in_the_inbox_until_answered(self):
        question = message("a", "Tools", 60 * 24 * 8, type="question")
        events = [question, ack(["a"], "s-tools")]
        self.assertEqual([entry["id"] for entry in status_messages.unread(events, TOOLS, NOW)], ["a"])
        events.append(message("b", "s-sender", 1, session="s-tools", type="answer", parent="a"))
        self.assertEqual(status_messages.unread(events, TOOLS, NOW), [])


if __name__ == "__main__":
    unittest.main()
