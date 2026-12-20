import datetime
import json
import os
import time
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import status_dispatch
import status_store
from tests.status_support import patch_status_env


class Dispatch(unittest.TestCase):
    def setUp(self):
        self.home = tempfile.TemporaryDirectory()
        self.addCleanup(self.home.cleanup)
        self.folder = Path(self.home.name)
        patch = mock.patch.object(status_dispatch, "folder", return_value=self.folder)
        patch.start()
        self.addCleanup(patch.stop)
        self.event = {"kind": "message", "at": status_store.stamp(), "machine": "test", "id": "request", "to": "coordinator", "text": "PLEASE LAND", "request": True}
        self.root = Path(__file__).resolve().parents[1]

    def enable(self, command):
        status_dispatch.save(self.folder / "config.json", {"enabled": True, "adapter": "command", "command": command})

    def test_paused_dispatch_does_not_run_an_agent(self):
        with mock.patch.object(subprocess, "Popen") as run:
            self.assertFalse(status_dispatch.tick(self.root, [self.event], [])["automatic_wake"])
            run.assert_not_called()

    def test_real_command_adapter_receives_prompt_and_single_run_lock_prevents_overlap(self):
        script = self.folder / "adapter.py"
        script.write_text('import sys, os\nfrom pathlib import Path\nPath(os.environ["CAPTURE"]).write_text(sys.stdin.read())\n')
        self.enable([sys.executable, str(script)])
        capture = self.folder / "prompt"
        with patch_status_env(CAPTURE=str(capture)), mock.patch.object(status_store, "append"):
            result = status_dispatch.tick(self.root, [self.event], [], now=100)
            self.assertFalse(result["failed"])
            self.assertIn("ONE bounded run", capture.read_text())
            with mock.patch.object(subprocess, "Popen") as run:
                status_dispatch.tick(self.root, [self.event], [], now=101)
                run.assert_not_called()
            import fcntl
            with open(self.folder / "run.lock", "a") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                self.assertEqual(status_dispatch.tick(self.root, [self.event], [])["state"], "running")

    def test_the_coordinator_works_in_its_own_root_not_the_service_checkout(self):
        work = self.folder / "coordinator-checkout"
        (work / "tools").mkdir(parents=True)
        (work / "tools/status.py").write_text("")
        script = self.folder / "adapter.py"
        script.write_text('import os, sys\nfrom pathlib import Path\nsys.stdin.read()\nPath(os.environ["CAPTURE"]).write_text(os.getcwd())\n')
        with mock.patch.object(status_dispatch.shutil, "which", return_value="codex"):
            status_dispatch.configure("enable", {"adapter": "command", "command": json.dumps([sys.executable, str(script)]), "root": str(work)})
        capture = self.folder / "cwd"
        with patch_status_env(CAPTURE=str(capture)), mock.patch.object(status_store, "append"), \
                mock.patch("builtins.print"):
            status_dispatch.tick(self.root, [self.event], [], now=100)
        self.assertEqual(capture.read_text(), str(work))

    def test_a_coordinator_root_must_be_a_checkout(self):
        with self.assertRaises(ValueError):
            status_dispatch.configure("enable", {"adapter": "command", "command": json.dumps(["x"]), "root": str(self.folder)})

    def test_failed_or_interrupted_run_stops_until_explicit_retry_or_new_work(self):
        self.enable([sys.executable, "-c", "raise SystemExit(4)"])
        with mock.patch.object(status_store, "append") as report:
            result = status_dispatch.tick(self.root, [self.event], [], now=100)
            self.assertTrue(result["failed"])
            self.assertEqual(report.call_args.args[0], "message")
            with mock.patch.object(subprocess, "Popen") as run:
                status_dispatch.tick(self.root, [self.event], [], now=9999999999)
                run.assert_not_called()
        status_dispatch.save(self.folder / "state.json", {"state": "running", "signals": ["request"]})
        with mock.patch.object(subprocess, "Popen") as run:
            result = status_dispatch.tick(self.root, [self.event], [])
            self.assertTrue(result["failed"])
            run.assert_not_called()

    def test_registered_coordinator_receives_direct_replies_without_granting_a_worker_the_role(self):
        hello = {"kind": "hello", "at": self.event["at"], "machine": "test", "session": "lead", "role": "coordinator"}
        worker = {**hello, "session": "worker", "role": "worker"}
        direct = {**self.event, "id": "direct", "to": "lead"}
        other = {**self.event, "id": "other", "to": "worker"}
        self.assertEqual(status_dispatch.signals([hello, worker, self.event, direct, other], []), ["direct", "request"])
        chatter = {"kind": "message", "at": self.event["at"], "machine": "test", "id": "chat", "to": "coordinator", "type": "reply", "text": "thanks"}
        self.assertEqual(status_dispatch.signals([hello, chatter], []), [])

    def test_blocked_request_waits_for_new_input_instead_of_polling_an_agent(self):
        event = {**self.event, "request": True}
        blocked = {"kind": "message_state", "at": event["at"], "of": event["id"], "state": "blocked"}
        self.assertEqual(status_dispatch.signals([event, blocked], []), [])
        answer = {**self.event, "id": "answer", "type": "reply", "parent": event["id"]}
        self.assertEqual(status_dispatch.signals([event, blocked, answer], []), ["answer"])

    def test_ack_is_not_completion_for_an_explicit_action_request(self):
        event = {**self.event, "request": True}
        ack = {"kind": "ack", "at": event["at"], "of": [event["id"]]}
        self.assertIn("request", status_dispatch.signals([event, ack], []))
        resolved = {"kind": "message_state", "at": event["at"], "of": event["id"], "state": "done"}
        self.assertNotIn("request", status_dispatch.signals([event, ack, resolved], []))
        self.assertNotIn("request", status_dispatch.signals([event, resolved], []))

    def test_idle_four_hours_stay_quiet_then_wake_for_incoming_work(self):
        self.enable(["adapter"])
        start = datetime.datetime(2026, 12, 20, 5).timestamp()
        events = [dict(self.event, id=str(n), request=True) for n in range(42)]
        with mock.patch.object(subprocess, "Popen") as run, mock.patch.object(status_store, "append"):
            run.return_value.returncode = 0
            for second in range(0, 4 * 3600, 30):
                status_dispatch.tick(self.root, events, [], now=start + second)
            self.assertEqual(run.call_count, 1)
            status_dispatch.tick(self.root, events + [self.event], [], now=start + second + 1)
            self.assertEqual(run.call_count, 2)
            prompt = run.return_value.communicate.call_args.args[0]
            self.assertIn("request", prompt)

    def test_ack_and_job_start_are_quiet_but_last_job_ending_wakes_once(self):
        self.enable(["adapter"])
        job = dict(session="coordinator-first", name="land-branch")
        machine = dict(machine="arch", jobs=[job], at=status_store.stamp())
        with mock.patch.object(subprocess, "Popen") as run, mock.patch.object(status_store, "append"):
            run.return_value.returncode = 0
            status_dispatch.tick(self.root, [self.event], [], now=100)
            status_dispatch.tick(self.root, [], [machine], now=130)
            status_dispatch.tick(self.root, [], [machine], now=460)
            self.assertEqual(run.call_count, 1)
            status_dispatch.tick(self.root, [], [], now=490)
            status_dispatch.tick(self.root, [], [dict(machine, at="2020-01-01T00:00:00Z")], now=495)
            self.assertEqual(run.call_count, 1)
            status_dispatch.tick(self.root, [], [dict(machine, jobs=[])], now=500)
            self.assertEqual(run.call_count, 2)
            self.assertIn("land-branch", run.return_value.communicate.call_args.args[0])
            status_dispatch.tick(self.root, [], [], now=520)
            self.assertEqual(run.call_count, 2)

    def test_old_timer_unrelated_jobs_queues_and_reminders_stay_quiet(self):
        self.enable(["adapter"])
        status_dispatch.save(self.folder / "state.json", dict(next_check=100, signals=["job:a:bake", "package:a:p"]))
        machine = dict(machine="a", jobs=[dict(session="other", name="bake")], queue=["q"], package="p",
                       at=status_store.stamp())
        reminder = dict(self.event, actor="tool", id="reminder", request=True)
        with mock.patch.object(subprocess, "Popen") as run, mock.patch.object(status_store, "append"):
            run.return_value.returncode = 0
            status_dispatch.tick(self.root, [reminder], [machine], now=100)
            status_dispatch.tick(self.root, [reminder], [], now=4000)
            run.assert_not_called()
            status_dispatch.tick(self.root, [reminder, dict(self.event, actor="user")], [], now=4001)
            run.assert_called_once()
            self.assertEqual(status_dispatch.status_messages.Messages([reminder]).pending_requests()[0]["id"], "reminder")

    def test_cutoffs_wake_on_time_even_when_no_new_message(self):
        for hour in (13, 22):
            cut = datetime.datetime(2026, 12, 20, hour).timestamp()
            self.assertEqual(status_dispatch.next_window(cut - 60), cut)
            state = dict(signals=["old"], next_check=cut + 3000, window=cut)
            self.assertFalse(status_dispatch.wake(state, ["old"], cut - 1)[0])
            self.assertEqual(status_dispatch.wake(state, [], cut)[0], "bake cutoff")
            self.assertEqual(status_dispatch.wake(state, ["new"], cut)[0], "bake cutoff")
            self.assertFalse(status_dispatch.wake(dict(state, failed=True), ["old"], cut)[0])
            self.assertEqual(status_dispatch.wake(dict(next_check=0), [], cut)[0], "retry")

    def test_short_prompt_and_status_preserve_full_journal(self):
        inputs = [str(n) * 1000 for n in range(80)]
        state = dict(summary="a" * 10000, signals=inputs, provider="codex")
        text = status_dispatch.prompt(self.root, inputs, state, focus=["priority"])
        self.assertIn("priority", text)
        self.assertNotIn("a" * 501, text)
        self.assertLess(len(status_dispatch.prompt(self.root, inputs, state)), 5000)
        self.assertEqual(status_dispatch.brief(state), dict(signal_count=80, provider="codex"))
        self.assertEqual(len(state["signals"]), 80)

    def test_short_landing_between_polls_wakes_once(self):
        self.enable(["adapter"])
        landed = dict(kind="landed", session="coordinator-test", at=self.event["at"], landed="abc")
        with mock.patch.object(subprocess, "Popen") as run, mock.patch.object(status_store, "append"):
            run.return_value.returncode = 0
            status_dispatch.tick(self.root, [], [], now=100)
            run.assert_not_called()
            status_dispatch.tick(self.root, [landed], [], now=130)
            status_dispatch.tick(self.root, [landed], [], now=160)
            self.assertEqual(run.call_count, 1)
            self.assertIn("abc", run.return_value.communicate.call_args.args[0])

    def test_outcome_still_wakes_during_unrelated_job(self):
        for result in (dict(kind="landed", landed="abc"), dict(kind="package", package="one", step="FAILED: facts")):
            event = dict(result, session="coordinator-test", at=self.event["at"])
            inputs = ["job:arch:other"]
            state = dict(signals=inputs, outcome="", next_check=999)
            outcome = status_dispatch.last_outcome([event])
            self.assertEqual(status_dispatch.wake(state, inputs, 100, outcome)[0], "change")
            state["outcome"] = outcome
            self.assertFalse(status_dispatch.wake(state, inputs, 130, outcome)[0])

    @unittest.skipUnless(hasattr(time, "tzset"), "local timezone switching unavailable")
    def test_next_cutoff_keeps_local_clock_across_both_dst_transitions(self):
        try:
            with patch_status_env(TZ="Europe/Berlin"):
                time.tzset()
                for evening in (datetime.datetime(2027, 3, 27, 22), datetime.datetime(2027, 10, 30, 22)):
                    next_day = evening + datetime.timedelta(hours=15)
                    self.assertEqual(status_dispatch.next_window(evening.timestamp()), next_day.timestamp())
        finally:
            time.tzset()
