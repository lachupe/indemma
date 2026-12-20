import datetime
import json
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
        self.event = {"kind": "message", "at": status_store.stamp(), "machine": "test", "id": "request", "to": "coordinator", "text": "PLEASE LAND"}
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
