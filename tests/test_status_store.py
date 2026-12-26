"""The state store (tools/status_store.py, FEAT.583): events per machine and day, written only for the project's own
repository, and two machines that push without a conflict."""
import fcntl
import io
import json
import subprocess
import sys
import tempfile
import threading
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import status_store  # noqa: E402
from tests.git_store_support import disable_git_store_maintenance  # noqa: E402
from tests.status_support import patch_status_env, status_env  # noqa: E402


def git(folder, *args):
    return subprocess.run(["git", "-C", str(folder), *args], capture_output=True, text=True, check=True).stdout.strip()


class Store(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.base = Path(self.tmp.name)
        self.origin = self.base / "origin.git"
        git(self.base, "init", "-q", "--bare", "-b", "main", str(self.origin))
        disable_git_store_maintenance(self.origin)
        self.one = self.clone("one")
        (self.one / "README.md").write_text("state\n")
        git(self.one, "checkout", "-q", "-B", "main")
        git(self.one, "add", "README.md")
        git(self.one, "commit", "-qm", "first")
        git(self.one, "push", "-q", "-u", "origin", "main")
        self.sessions = self.base / "sessions"
        self.sessions.mkdir()

    def clone(self, name):
        git(self.base, "clone", "-q", str(self.origin), name)
        disable_git_store_maintenance(self.base / name)
        for key, value in (("user.email", "test@example.invalid"), ("user.name", "test")):
            git(self.base / name, "config", key, value)
        return self.base / name

    def env(self, store, machine, **more):
        return patch_status_env(INDEMMA_STATUS_REPO=str(store), INDEMMA_MACHINE=machine,
                                INDEMMA_SESSIONS_DIR=str(self.sessions), **more)

    def test_an_event_goes_to_its_machines_file_of_the_day_and_is_committed(self):
        with self.env(self.one, "one"):
            at = status_store.moment("2026-12-09T10:00:00Z")
            event = status_store.append("gate", {"result": "passed", "branch": "fix/a", "empty": ""}, push=False, at=at)
        lines = (self.one / "events/one/2026-12-09.jsonl").read_text().splitlines()
        self.assertEqual([json.loads(line) for line in lines], [event])
        self.assertEqual(event["machine"], "one")
        self.assertNotIn("empty", event)
        self.assertEqual(git(self.one, "status", "--porcelain"), "")
        self.assertEqual(git(self.one, "log", "-1", "--format=%s"), "one: gate")

    def test_a_failed_add_or_commit_publishes_nothing_and_the_store_remains_usable(self):
        real = status_store.git
        with self.env(self.one, "one"), mock.patch.object(status_store, "push_later") as push:
            status_store.append("kept", push=False)
            status_store.put_machine({"number": 1}, push=False)
            tip = git(self.one, "rev-parse", "HEAD")
            status_store.put_machine({"number": 1}, push=False)
            self.assertEqual(git(self.one, "rev-parse", "HEAD"), tip)
            for operation in ("add", "commit"):
                def refuse(store, *args, failing=operation, **kwargs):
                    if args[0] == failing:
                        return subprocess.CompletedProcess(args, 1, "", "refused")
                    return real(store, *args, **kwargs)

                with self.subTest(operation=operation), mock.patch.object(status_store, "git", refuse):
                    with self.assertRaisesRegex(OSError, f"{operation} failed"):
                        status_store.append("lost")
                    with self.assertRaisesRegex(OSError, f"{operation} failed"):
                        status_store.put_machine({"number": 2})
                    with mock.patch("sys.stderr", io.StringIO()) as err:
                        self.assertIsNone(status_store.emit("report"))
                        self.assertIn("refused", err.getvalue())
                    self.assertEqual(git(self.one, "status", "--porcelain"), "")
                    self.assertEqual(status_store.read_machines(), [{"number": 1}])
                    self.assertEqual([e["kind"] for e in status_store.read_events()], ["kept"])
                    push.assert_not_called()
            status_store.append("recovered", push=False)
            self.assertTrue(status_store.sync()[0])
            self.assertEqual([e["kind"] for e in status_store.read_events()], ["kept", "recovered"])

    def test_a_failed_fetch_or_rebase_never_pushes_a_stale_head(self):
        real = status_store.git
        with self.env(self.one, "one"):
            status_store.append("pending", push=False)
            remote = git(self.origin, "rev-parse", "main")
            for operation in ("fetch", "rebase"):
                def refuse(store, *args, failing=operation, **kwargs):
                    if args[0] == failing:
                        return subprocess.CompletedProcess(args, 1, "", "offline")
                    return real(store, *args, **kwargs)

                with self.subTest(operation=operation), mock.patch.object(status_store, "git", refuse):
                    ok, said = status_store.sync()
                    self.assertFalse(ok)
                    self.assertIn("offline", said)
                    self.assertEqual(git(self.origin, "rev-parse", "main"), remote)
                    self.assertEqual(status_store.read_events()[0]["kind"], "pending")
            self.assertTrue(status_store.sync()[0])
            self.assertEqual(git(self.one, "rev-parse", "HEAD"), git(self.origin, "rev-parse", "main"))

    def test_network_operations_allow_appends_and_push_the_revision_already_checked(self):
        real = status_store.git
        pushed = []

        def overlap(store, *args, **kwargs):
            if args[0] in ("fetch", "push"):
                if args[0] == "push":
                    pushed.append(git(store, "rev-parse", "HEAD"))
                pool.submit(status_store.append, args[0], push=False).result(timeout=10)
            return real(store, *args, **kwargs)

        with self.env(self.one, "one"), ThreadPoolExecutor(max_workers=1) as pool:
            with mock.patch.object(status_store, "git", overlap):
                self.assertTrue(status_store.sync()[0])
            self.assertEqual(pushed, [git(self.origin, "rev-parse", "main")])
            self.assertNotEqual(git(self.one, "rev-parse", "HEAD"), pushed[0])
            self.assertTrue(status_store.sync()[0])
            self.assertEqual(git(self.one, "rev-parse", "HEAD"), git(self.origin, "rev-parse", "main"))
            self.assertEqual([e["kind"] for e in status_store.read_events()], ["fetch", "push"])

    def test_readers_wait_for_reconciliation_and_a_writer_can_read_its_snapshot(self):
        waiting = threading.Barrier(3)
        real = fcntl.flock

        def observe(handle, flags):
            waiting.wait(timeout=10)
            return real(handle, flags)

        with self.env(self.one, "one"), ThreadPoolExecutor(max_workers=2) as pool:
            status_store.put_machine({"machine": "one"}, push=False)
            status_store.append("good", lambda events: {"snapshots": len(status_store.read_machines()), "earlier": len(events)}, push=False)
            expected = status_store.read_events()
            self.assertEqual((expected[0]["snapshots"], expected[0]["earlier"]), (1, 0))
            with status_store.locked(self.one):
                event = next((self.one / "events").glob("*/*.jsonl"))
                snapshot = self.one / "machines/one.json"
                originals = {path: path.read_bytes() for path in (event, snapshot)}
                for path in originals:
                    path.write_text("unsettled\n")
                with mock.patch.object(fcntl, "flock", observe):
                    events = pool.submit(status_store.read_events, self.one)
                    machines = pool.submit(status_store.read_machines, self.one)
                    waiting.wait(timeout=10)
                for path, data in originals.items():
                    path.write_bytes(data)
            self.assertEqual(events.result(timeout=10), expected)
            self.assertEqual(machines.result(timeout=10), [{"machine": "one"}])

    def test_a_store_without_an_origin_commits_without_starting_background_sync(self):
        git(self.one, "remote", "remove", "origin")
        with self.env(self.one, "one"), mock.patch.object(
            status_store, "subprocess", wraps=subprocess, Popen=mock.Mock()
        ) as commands:
            status_store.append("note", {"topic": "board", "text": "ready"})
        self.assertEqual(commands.Popen.call_count, 0)
        self.assertEqual(git(self.one, "log", "-1", "--format=%s"), "one: note")

    def test_a_repository_that_is_not_the_projects_writes_nothing(self):
        scratch = self.clone("scratch")
        before = git(self.one, "rev-parse", "HEAD")
        with patch_status_env():
            self.assertFalse(status_store.live(scratch))
            self.assertIsNone(status_store.append("gate", {"result": "passed"}, root=scratch, store=self.one, push=False))
        self.assertEqual(git(self.one, "rev-parse", "HEAD"), before)

    def test_two_machines_push_and_each_ends_with_both_events(self):
        two = self.clone("two")
        with self.env(self.one, "one"):
            status_store.append("gate", {"result": "passed"}, push=False)
        with self.env(two, "two"):
            status_store.append("landed", {"landed": "abc"}, push=False)
            self.assertEqual(status_store.sync(two), (True, "in step with origin"))
        with self.env(self.one, "one"):
            self.assertEqual(status_store.sync(self.one), (True, "in step with origin"))
            both = status_store.read_events(self.one)
        self.assertEqual(sorted(e["machine"] for e in both), ["one", "two"])
        git(two, "pull", "-q", "--rebase", "origin", "main")
        self.assertEqual(len(status_store.read_events(two)), 2)

    def day_lines(self, store, machine="arch"):
        return sorted((store / f"events/{machine}/2026-12-17.jsonl").read_text().splitlines())

    def two_writers_of_one_machine(self):
        two = self.clone("two")
        at = status_store.moment("2026-12-17T10:00:00Z")
        with self.env(self.one, "arch"):
            status_store.append("gate", {"text": "one first"}, push=False, at=at)
            self.assertEqual(status_store.sync(self.one), (True, "in step with origin"))
        with self.env(two, "arch"):
            self.assertEqual(status_store.sync(two), (True, "in step with origin"))
        written = []
        for store, name in ((self.one, "one"), (two, "two")):
            with self.env(store, "arch"):
                for i in range(3):
                    written.append(status_store.append("note", {"text": f"{name} {i}"}, push=False, at=at))
        return two, written

    def assert_whole(self, stores, written):
        expected = sorted(json.dumps(e, sort_keys=True, ensure_ascii=False) for e in written)
        for store in stores:
            lines = self.day_lines(store)
            self.assertFalse([line for line in lines if line.startswith(("<<<<<<<", "=======", ">>>>>>>"))])
            self.assertEqual([line for line in lines if "one first" not in line], expected)
            self.assertEqual(status_store.unsettled(store), "")
            self.assertEqual(git(store, "rev-parse", "--abbrev-ref", "HEAD"), "main")
            with self.env(store, "arch"):
                self.assertEqual(len(status_store.read_events(store)), len(written) + 1)

    def sync_in_order(self, first_is_one):
        two, written = self.two_writers_of_one_machine()
        first, second = (self.one, two) if first_is_one else (two, self.one)
        for store in (first, second, first):
            with self.env(store, "arch"):
                self.assertEqual(status_store.sync(store), (True, "in step with origin"))
        self.assert_whole((self.one, two), written)

    def test_two_checkouts_of_one_machine_keep_every_line_when_the_first_syncs_first(self):
        self.sync_in_order(first_is_one=True)

    def test_two_checkouts_of_one_machine_keep_every_line_when_the_second_syncs_first(self):
        self.sync_in_order(first_is_one=False)

    def test_a_pull_that_still_conflicts_is_undone_and_reported(self):
        two = self.clone("two")
        with self.env(self.one, "arch"):
            status_store.put_machine({"machine": "arch", "from": "one"}, self.one, push=False)
            self.assertTrue(status_store.sync(self.one)[0])
        with self.env(two, "arch"):
            status_store.put_machine({"machine": "arch", "from": "two"}, two, push=False)
            before = git(two, "rev-parse", "HEAD")
            synced, said = status_store.sync(two)
        self.assertFalse(synced)
        self.assertIn("undone", said)
        self.assertEqual(status_store.unsettled(two), "")
        self.assertEqual(git(two, "rev-parse", "--abbrev-ref", "HEAD"), "main")
        self.assertEqual(git(two, "rev-parse", "HEAD"), before)
        self.assertEqual(json.loads((two / "machines/arch.json").read_text())["from"], "two")

    def test_an_interrupted_rebase_is_undone_even_when_the_network_is_down(self):
        two = self.clone("two")
        with self.env(self.one, "arch"):
            status_store.put_machine({"owner": "first"}, push=False)
            self.assertTrue(status_store.sync()[0])
        with self.env(two, "arch"):
            status_store.put_machine({"owner": "second"}, push=False)
            subprocess.run(["git", "-C", str(two), "pull", "-q", "--rebase", "origin", "main"], capture_output=True)
            self.assertIn("rebase", status_store.unsettled(two))
            git(two, "remote", "set-url", "origin", str(self.base / "offline"))
            self.assertFalse(status_store.sync()[0])
            self.assertEqual(status_store.unsettled(two), "")
            self.assertEqual(status_store.read_machines(), [{"owner": "second"}])
            status_store.append("still writable", push=False)
            self.assertEqual(status_store.read_events()[0]["kind"], "still writable")

    def test_nothing_is_committed_while_a_rebase_is_in_progress(self):
        two = self.clone("two")
        with self.env(self.one, "arch"):
            status_store.put_machine({"machine": "arch", "from": "one"}, self.one, push=False)
            self.assertTrue(status_store.sync(self.one)[0])
        with self.env(two, "arch"):
            status_store.put_machine({"machine": "arch", "from": "two"}, two, push=False)
        subprocess.run(["git", "-C", str(two), "pull", "-q", "--rebase", "origin", "main"], capture_output=True)
        self.assertIn("rebase", status_store.unsettled(two))
        before = git(two, "rev-parse", "HEAD")
        with self.env(two, "arch"):
            with self.assertRaises(status_store.Unsettled):
                status_store.append("note", {"text": "mid-rebase"}, push=False)
            with self.assertRaises(status_store.Unsettled):
                status_store.commit(two, "machines/arch.json", "arch: snapshot")
            with self.assertRaises(status_store.Unsettled):
                status_store.put_machine({"machine": "arch", "from": "again"}, two, push=False)
        self.assertEqual(git(two, "rev-parse", "HEAD"), before)
        self.assertFalse((two / "events").exists())
        with self.env(two, "arch"):
            self.assertFalse(status_store.sync(two)[0])
        self.assertEqual(status_store.unsettled(two), "")

    def appenders(self, stores, count):
        code = ("import sys; sys.path[:0] = [sys.argv[1]]; import status_store\n"
                "at = status_store.moment('2026-12-17T10:00:00Z')\n"
                "for i in range(int(sys.argv[3])):\n"
                "    status_store.append('note', {'text': f'{sys.argv[2]} {i}'}, push=False, at=at)\n")
        running = []
        for number, store in enumerate(stores):
            environment = status_env(INDEMMA_STATUS_REPO=str(store), INDEMMA_MACHINE="arch",
                                     INDEMMA_SESSIONS_DIR=str(self.sessions))
            running.append(subprocess.Popen([sys.executable, "-c", code, str(ROOT / "tools"), f"writer{number}", str(count)],
                                            env=environment))
        self.assertEqual([one.wait(timeout=120) for one in running], [0] * len(stores))
        return {f"writer{number} {i}" for number in range(len(stores)) for i in range(count)}

    def test_two_appenders_to_one_new_day_file_then_sync_keep_every_line_once(self):
        two = self.clone("two")
        texts = self.appenders((self.one, self.one, two), 5)
        for store in (self.one, two, self.one):
            with self.env(store, "arch"):
                self.assertEqual(status_store.sync(store), (True, "in step with origin"))
        for store in (self.one, two):
            lines = self.day_lines(store)
            self.assertFalse([line for line in lines if line.startswith(("<<<<<<<", "=======", ">>>>>>>"))])
            self.assertEqual(sorted(json.loads(line)["text"] for line in lines), sorted(texts))
            self.assertEqual(status_store.unsettled(store), "")

    def test_the_store_carries_the_union_so_a_hand_run_pull_merges_event_logs(self):
        with self.env(self.one, "arch"):
            self.assertTrue(status_store.sync(self.one)[0])
        self.assertIn(status_store.UNION, (self.one / ".gitattributes").read_text().splitlines())
        hand, other = self.clone("hand"), self.clone("other")
        for store in (hand, other):
            day = store / "events/arch/2026-12-17.jsonl"
            day.parent.mkdir(parents=True, exist_ok=True)
            day.write_text(json.dumps({"at": "2026-12-17T10:00:00Z", "kind": "note", "text": store.name}) + "\n")
            git(store, "add", "events")
            git(store, "commit", "-qm", store.name)
        git(other, "push", "-q", "origin", "HEAD:main")
        git(hand, "pull", "-q", "--rebase", "origin", "main")
        self.assertEqual(sorted(json.loads(line)["text"] for line in self.day_lines(hand)), ["hand", "other"])

    def test_a_line_still_being_written_is_not_read(self):
        day = self.one / "events/arch/2026-12-17.jsonl"
        day.parent.mkdir(parents=True)
        day.write_text('{"at": "2026-12-17T10:00:00Z", "kind": "note"}\n{"at": "2026-12-17T10:00:01Z", "ki')
        self.assertEqual([e["kind"] for e in status_store.read_events(self.one)], ["note"])

    def test_a_bad_event_line_is_named_by_file_and_line(self):
        day = self.one / "events/arch/2026-12-17.jsonl"
        day.parent.mkdir(parents=True)
        day.write_text('{"at": "2026-12-17T10:00:00Z", "kind": "note"}\n<<<<<<< HEAD\n')
        with self.assertRaises(status_store.BadEvent) as raised:
            status_store.read_events(self.one)
        self.assertIn(f"{day}:2:", str(raised.exception))

    def test_an_event_names_the_session_that_ran_the_tool(self):
        (self.sessions / "4242.json").write_text(json.dumps({"sessionId": "abc-1", "name": "Bake reshaping"}))
        with self.env(self.one, "one", CLAUDE_PID="4242", CLAUDE_CODE_SESSION_ID="abc-1"):
            event = status_store.append("stage", {"ticket": "FIX.1", "stage": "gate"}, push=False)
        self.assertEqual((event["session"], event["name"]), ("abc-1", "Bake reshaping"))

    def test_codex_events_record_the_current_thread(self):
        with self.env(self.one, "one", CODEX_THREAD_ID="thread", CODEX_SESSION_ID="session", CLAUDE_CODE_SESSION_ID="outer"):
            event = status_store.append("message", {"text": "ready", "id": "note1", "to": "all"}, push=False)
        self.assertEqual(event["session"], "thread")

    def test_events_are_read_in_order_and_from_a_moment_on(self):
        with self.env(self.one, "one"):
            for day, kind in (("2026-12-08T23:00:00Z", "gate"), ("2026-12-09T09:00:00Z", "handover"), ("2026-12-09T08:00:00Z", "stage")):
                status_store.append(kind, {}, push=False, at=status_store.moment(day))
            self.assertEqual([e["kind"] for e in status_store.read_events(self.one)], ["gate", "stage", "handover"])
            since = status_store.moment("2026-12-09T08:30:00Z")
            self.assertEqual([e["kind"] for e in status_store.read_events(self.one, since)], ["handover"])

    def test_a_machines_snapshot_replaces_its_last_one(self):
        with self.env(self.one, "one"):
            status_store.put_machine({"machine": "one", "at": "2026-12-09T08:00:00Z"}, self.one, push=False)
            status_store.put_machine({"machine": "one", "at": "2026-12-09T09:00:00Z"}, self.one, push=False)
            self.assertEqual([m["at"] for m in status_store.read_machines(self.one)], ["2026-12-09T09:00:00Z"])


if __name__ == "__main__":
    unittest.main()
