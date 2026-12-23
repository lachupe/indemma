"""tools/run_records.py: the machine's list of runs, with `sleep` as the runs, a records folder and slot folders of its own.

    python3 -m unittest tests.test_run_records
"""
import fcntl
import json
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import run_records  # noqa: E402

LIB = f'source "{ROOT}/tools/lib/machine.sh"; '


class RunRecords(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp(prefix="run-records-test-"))
        self.addCleanup(shutil.rmtree, self.root, True)
        self.slots = self.root / "slots"
        self.slots.mkdir()
        self.tree = self.root / "mume3d-caves"
        (self.tree / ".git").mkdir(parents=True)
        (self.tree / ".git/HEAD").write_text("ref: refs/heads/fix/1-door\n")
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("GODOT_SLOT") and k not in run_records.SESSION_KEYS}
        self.env.update(MUME_MACHINE_CONF=str(self.root / "machine.conf"), INDEMMA_SESSION_ID="s1")
        patched = mock.patch.dict(os.environ, {"MUME_MACHINE_CONF": self.env["MUME_MACHINE_CONF"]})
        patched.start()
        self.addCleanup(patched.stop)

    def run_script(self, script: str, **env):
        process = subprocess.Popen(["bash", "-c", LIB + script], cwd=self.tree, env={**self.env, **env}, start_new_session=True,
                                   stdout=subprocess.PIPE, text=True)
        self.addCleanup(process.stdout.close)
        self.addCleanup(process.wait)
        self.addCleanup(lambda: process.poll() is None and os.killpg(process.pid, signal.SIGKILL))
        self.assertEqual(process.stdout.readline(), "ready\n")
        return process

    def listed(self, limit=3):
        return run_records.listed(self.slots, limit)

    def test_a_run_carries_its_branch_and_session_and_vanishes_when_killed(self):
        process = self.run_script("run_record started --kind=gate; echo ready; sleep 60; :")
        run, = self.listed()["runs"]
        self.assertEqual((run["kind"], run["branches"], run["tree"], run["session"]), ("gate", ["fix/1-door"], "mume3d-caves", "s1"))
        os.killpg(process.pid, signal.SIGKILL)
        process.wait()
        self.assertEqual(self.listed()["runs"], [])
        self.assertEqual(list((self.root / "run-records").iterdir()), [], "the reader clears a dead run's record")

    def test_a_record_of_a_reused_pid_is_no_run(self):
        folder = self.root / "run-records"
        folder.mkdir()
        (folder / f"{os.getpid()}-1.json").write_text(json.dumps(
            {"pid": os.getpid(), "start": "1", "namespace": run_records.namespace(), "asked": 1, "started": 1, "kind": "gate"}))
        self.assertEqual(self.listed()["runs"], [])

    def test_a_gate_with_its_tests_and_slots_is_one_run(self):
        slot = (f'bash -c \'{LIB}run_record started --key=tests/door_smoke.gd "--folder={self.slots}" --limit=3 --slots=1; '
                f'echo ready; sleep 60; :\'')
        self.run_script(f"run_record started --kind=job --name=g; bash -c '{LIB}run_record started --kind=gate; "
                        + slot.replace("'", "'\\''") + "; :'; :")
        run, = self.listed()["runs"]
        self.assertEqual(run["kind"], "gate")
        self.assertEqual([(one["slot"], one["what"]) for one in run["slots"]], [(1, "door_smoke.gd")])
        self.assertEqual(self.listed()["folders"], [{"name": "", "limit": 3, "held": [1]}])

    def test_a_waiting_run_says_for_what_until_it_starts(self):
        process = self.run_script('run_record asked --kind=gate "--for=a gate token, 2 ahead"; echo ready; '
                                  'while [[ ! -e go ]]; do sleep 0.05; done; run_record started; echo done; sleep 60; :')
        self.assertEqual(self.listed()["runs"][0]["for"], "a gate token, 2 ahead")
        (self.tree / "go").touch()
        self.assertEqual(process.stdout.readline(), "done\n")
        self.assertNotIn("for", self.listed()["runs"][0])

    def test_a_second_slot_folder_a_run_names_is_listed(self):
        other = self.root / "slots-shots"
        other.mkdir()
        self.run_script(f'run_record started --kind=screenshots --branch=feat/x "--folder={other}" --limit=2 --slots=0; echo ready; sleep 60; :')
        found = self.listed()
        self.assertEqual(found["folders"][1], {"name": "slots-shots", "limit": 2, "held": [0]})
        self.assertEqual((found["runs"][0]["branches"], found["runs"][0]["slots"][0]["folder"]), (["feat/x"], "slots-shots"))

    def test_a_slot_taken_without_a_record_is_taken_and_tells_what_its_charge_does(self):
        holder = self.run_script("echo ready; sleep 60; :")
        with (self.slots / "slot.2").open("w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            (self.slots / "charge.2").write_text(f"{holder.pid} {run_records.stat(holder.pid)[1]} 4.5\n")
            found = self.listed()
        run, = found["runs"]
        self.assertEqual((run["kind"], run["slots"][0]["slot"], run["slots"][0]["charged_gb"]), ("", 2, 4.5))
        self.assertEqual(found["folders"][0]["held"], [2])

    def test_a_record_that_cannot_be_written_does_not_stop_a_run(self):
        began = time.time()
        done = subprocess.run(["bash", "-c", LIB + "set -e; run_record started --kind=gate; run_record nonsense; echo went on"], cwd=self.tree,
                              env={**self.env, "MUME_MACHINE_CONF": "/dev/null"}, capture_output=True, text=True, timeout=20)
        self.assertEqual((done.returncode, done.stdout, done.stderr), (0, "went on\n", ""))
        self.assertLess(time.time() - began, 10)

    def test_a_raw_command_is_never_a_runs_name(self):
        for key, kind in (("bash -c tools/quick_gate.sh --landing; g=$?", ("tool", "")), ("import", ("import", "")),
                          ("tests/door_smoke.gd", ("tests", "door_smoke.gd")), ("tools/capture_console.gd", ("screenshots", "capture_console.gd"))):
            self.assertEqual(run_records.kind_of(key), kind)


if __name__ == "__main__":
    unittest.main()
