"""tools/status_run_records.py: the machine's list of runs, with `sleep` as the runs, a records folder and slot folders of its own.

    python3 -m unittest tests.test_status_run_records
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
sys.path[:0] = [str(ROOT / "tools"), str(ROOT)]

import status_machine  # noqa: E402
import status_run_records  # noqa: E402

from tests.status_support import patch_status_env, status_env  # noqa: E402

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
        self.env = status_env(MUME_MACHINE_CONF=str(self.root / "machine.conf"), INDEMMA_SESSION_ID="s1")
        patched = patch_status_env(MUME_MACHINE_CONF=self.env["MUME_MACHINE_CONF"])
        patched.start()
        self.addCleanup(patched.stop)

    def run_script(self, script: str, cwd=None, **env):
        process = subprocess.Popen(["bash", "-c", LIB + script], cwd=cwd or self.tree, env={**self.env, **env}, start_new_session=True,
                                   stdout=subprocess.PIPE, text=True)
        self.addCleanup(process.stdout.close)
        self.addCleanup(process.wait)
        self.addCleanup(lambda: process.poll() is None and os.killpg(process.pid, signal.SIGKILL))
        self.assertEqual(process.stdout.readline(), "ready\n")
        return process

    def listed(self, limit=3):
        return status_run_records.listed(self.slots, limit)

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
            {"pid": os.getpid(), "start": "1", "namespace": status_run_records.namespace(), "asked": 1, "started": 1, "kind": "gate"}))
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
            (self.slots / "charge.2").write_text(f"{holder.pid} {status_run_records.stat(holder.pid)[1]} 4.5\n")
            found = self.listed()
        run, = found["runs"]
        self.assertEqual((run["kind"], run["slots"][0]["slot"], run["slots"][0]["charged_gb"]), ("", 2, 4.5))
        self.assertEqual(found["folders"][0]["held"], [2])

    def test_a_waiters_look_at_the_free_slots_takes_none(self):
        (self.slots / "slot.0").touch()
        with mock.patch.object(status_run_records, "locked_slots", side_effect=[[0, 1], [1], [0, 1], [1]]):
            self.assertEqual(self.listed()["folders"][0]["held"], [1])

    def test_a_record_that_cannot_be_written_does_not_stop_a_run(self):
        began = time.time()
        done = subprocess.run(["bash", "-c", LIB + "set -e; run_record started --kind=gate; run_record nonsense; echo went on"], cwd=self.tree,
                              env={**self.env, "MUME_MACHINE_CONF": "/dev/null"}, capture_output=True, text=True, timeout=20)
        self.assertEqual((done.returncode, done.stdout, done.stderr), (0, "went on\n", ""))
        self.assertLess(time.time() - began, 10)

    def test_a_raw_command_is_never_a_runs_name(self):
        for key, kind in (("bash -c tools/quick_gate.sh --landing; g=$?", ("tool", "")), ("import", ("import", "")),
                          ("tests/door_smoke.gd", ("tests", "door_smoke.gd")), ("tools/capture_console.gd", ("screenshots", "capture_console.gd"))):
            self.assertEqual(status_run_records.kind_of(key), kind)

    def test_a_job_wrapper_with_a_recorded_gate_and_an_unrecorded_slot_waiter_does_not_break_the_list(self):
        table = {"20": ("1", "100", 10), "30": ("20", "101", 10), "40": ("20", "102", 10)}
        records = {
            "20": {"pid": "20", "start": "100", "namespace": status_run_records.namespace(), "asked": 1, "started": 1,
                   "kind": "job", "name": "j", "tree": "t"},
            "30": {"pid": "30", "start": "101", "namespace": status_run_records.namespace(), "asked": 1, "started": 1,
                   "kind": "gate", "tree": "t"},
        }
        (self.slots / "charge.2").write_text("40 102 4.5\n")
        with mock.patch.object(status_run_records, "processes", return_value=table), \
                mock.patch.object(status_run_records, "read", return_value=records), \
                mock.patch.object(status_run_records, "locked_slots", return_value=[2]):
            found = self.listed()
        run, = found["runs"]
        self.assertEqual((run["kind"], run["slots"][0]["slot"], run["slots"][0]["charged_gb"]), ("gate", 2, 4.5))

    def test_the_reader_keeps_the_record_of_a_live_run_missed_by_its_process_table(self):
        folder = self.root / "run-records"
        folder.mkdir()
        start = status_run_records.stat(str(os.getpid()))[1]
        file = folder / f"{os.getpid()}-{start}.json"
        file.write_text(json.dumps({"pid": str(os.getpid()), "start": start, "namespace": status_run_records.namespace(),
                                    "asked": 1, "started": 1, "kind": "gate"}))
        self.assertEqual(status_run_records.read({}), {})
        self.assertTrue(file.exists())

    def test_an_old_record_of_another_namespace_and_an_old_temporary_file_are_removed(self):
        folder = self.root / "run-records"
        folder.mkdir()
        old = time.time() - 2 * 86400
        other = folder / "999999-1.json"
        other.write_text(json.dumps({"pid": "999999", "start": "1", "namespace": "pid:[1]", "asked": 1, "started": 1, "kind": "gate"}))
        temporary = folder / ".999999-1.json.777"
        temporary.write_text("{}")
        fresh = folder / ".999999-2.json.778"
        fresh.write_text("{}")
        os.utime(other, (old, old))
        os.utime(temporary, (old, old))
        self.assertEqual(status_run_records.read({}), {})
        self.assertFalse(other.exists())
        self.assertFalse(temporary.exists())
        self.assertTrue(fresh.exists())

    def test_a_started_package_or_bake_keeps_its_running_line_when_a_child_waits_for_memory(self):
        for kind in ("package", "bake"):
            with self.subTest(kind=kind):
                marker = self.root / f"{kind}.child"
                process = self.run_script(
                    f'run_record started --kind={kind} --name=n; '
                    f'bash -c \'{LIB}run_record asked --key=tests/x.gd "--folder={self.slots}" --limit=3 "--for=memory"; '
                    f'touch "{marker}"; sleep 60\' & '
                    f'while [[ ! -e "{marker}" ]]; do sleep 0.05; done; echo ready; sleep 60; :')
                found = self.listed()
                self.assertEqual([run["kind"] for run in found["runs"]], [kind])
                self.assertNotIn("for", found["runs"][0])
                rows = status_machine.card({"events": [], "records": []},
                                           {"machine": "one", "runs": found["runs"], "slots": {"folders": found["folders"]}})
                self.assertTrue(any(row["head"] == "running" for row in rows))
                self.assertFalse(any(row["head"] == "waiting" for row in rows))
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()

    def test_an_ancestors_given_branch_wins_in_a_detached_worktree_and_names_its_ticket(self):
        repo = Path(tempfile.mkdtemp(prefix="run-records-git-"))
        self.addCleanup(shutil.rmtree, repo, True)
        main = repo / "main"
        main.mkdir()
        git = ["git", "-c", "user.email=t@t", "-c", "user.name=t"]
        subprocess.run([*git, "init", "-q", "-b", "main"], cwd=main, check=True)
        subprocess.run([*git, "commit", "-q", "--allow-empty", "-m", "seed"], cwd=main, check=True)
        detached = repo / "detached"
        subprocess.run(git + ["worktree", "add", "-q", "--detach", str(detached), "HEAD"], cwd=main, check=True)
        marker = self.root / "gate.child"
        self.run_script(
            'run_record asked --kind=job --branch=fix/FIX.7-door "--for=waiting"; '
            f'bash -c \'{LIB}run_record started --kind=gate; touch "{marker}"; sleep 60\' & '
            f'while [[ ! -e "{marker}" ]]; do sleep 0.05; done; echo ready; sleep 60; :', cwd=detached)
        run, = self.listed()["runs"]
        self.assertEqual((run["kind"], run["branches"]), ("gate", ["fix/FIX.7-door"]))
        board = {"events": [], "records": [{"id": "FIX.7", "title": "FIX.7 — a door", "status": "open", "priority": "P1"}]}
        rows = status_machine.card(board, {"machine": "one", "runs": [run], "slots": {"folders": [{"name": "", "limit": 3, "held": []}]}})
        self.assertTrue(any("FIX.7" in row["text"] for row in rows))

    def test_the_records_folder_follows_its_own_environment_setting(self):
        custom = self.root / "custom-records"
        with patch_status_env(MUME_RUN_RECORDS_DIR=str(custom)):
            self.assertEqual(status_run_records.records_dir(), custom)


class Card(unittest.TestCase):
    def rows(self, runs, folders=({"name": "", "limit": 2, "held": [0]},), **more):
        records = [{"id": "FIX.1", "title": "FIX.1 — a door", "status": "open", "priority": "P1"}]
        machine = {"machine": "one", "sessions": [{"id": "s1", "name": "Caves"}], "runs": runs, "slots": {"folders": list(folders)}, **more}
        return [(row["head"], row.get("badge", ""), row["text"]) for row in status_machine.card({"events": [], "records": records}, machine)]

    def test_slots_then_bake_and_package_then_waiters(self):
        gate = {"kind": "gate", "branches": ["fix/FIX.1-door"], "session": "s1", "seconds": 600,
                "slots": [{"folder": "", "slot": 0, "what": "door_smoke.gd", "seconds": 180, "gb": 2.1}]}
        package = {"kind": "package", "name": "nb1", "branches": ["a", "b", "c"], "seconds": 3600, "slots": [], "part": {"kind": "bake", "seconds": 720}}
        waiting = {"kind": "gate", "branches": ["fix/x"], "seconds": 60, "slots": [], "for": "a gate token, 2 ahead", "wait_seconds": 60}
        older = {"kind": "", "slots": [], "for": "a slot", "wait_seconds": 120}
        self.assertEqual(self.rows([gate, package, waiting, older, older], package="package nb1 runs (pid 3): packages first"), [
            ("slot 1", "Gate", "fix/FIX.1-door · FIX.1 · Caves · door_smoke.gd · 3 min · 2.1 GB"),
            ("slot 2", "", "free"),
            ("running", "Landing", "nb1 · a, b and 1 more · 1 h · now: bake, 12 min"),
            ("waiting", "Gate", "fix/x · for a gate token, 2 ahead · 1 min"),
            ("waiting", "Other", "2 started by an older script, no record · for a slot · longest 2 min")])

    def test_a_held_slot_nothing_tells_of_is_not_free(self):
        rows = self.rows([{"kind": "", "slots": [{"folder": "", "slot": 0, "what": ""}]}])
        self.assertEqual(rows, [("slot 1", "Other", "started by an older script, no record"), ("slot 2", "", "free")])

    def test_every_slot_folder_is_shown(self):
        rows = self.rows([], [{"name": "", "limit": 1, "held": []}, {"name": "slots-tests", "limit": 2, "held": []}])
        self.assertEqual([head for head, _, _ in rows], ["slot 1", "slots-tests slot 1", "slots-tests slot 2"])

    def test_a_snapshot_without_the_list_says_so(self):
        rows = status_machine.card({"events": [], "records": []}, {"machine": "old", "godots": [{}]})
        self.assertIn("not reported", rows[0]["text"])

    def test_the_text_board_shows_the_same_rows(self):
        machine = {"runs": [], "slots": {"folders": [{"name": "", "limit": 1, "held": []}]}}
        self.assertEqual(status_machine.lines({"events": [], "records": []}, machine), ["    0 of 1 slots taken", "      slot 1  free"])

    def test_a_recorded_job_takes_its_badge_from_its_command_and_an_unknown_one_shows_it(self):
        jobs = [{"kind": "job", "name": name, "command": command, "seconds": 60, "slots": []} for name, command in
                (("g1", "rented.sh gate claude/x"), ("s1", "shots_queue.sh rock"), ("p1", "python3 packs.py"))]
        self.assertEqual([row[1:] for row in self.rows(jobs) if row[0] == "no slot"],
                         [("Gate", "g1 · 1 min"), ("Screenshots", "s1 · 1 min"), ("Other", "p1 · python3 packs.py · 1 min")])

    def test_every_recorded_kind_has_a_plain_badge(self):
        kinds = ("package", "bake", "trial bake", "preview", "gate", "tests", "screenshots", "import", "tool")
        self.assertNotIn("Other", [status_run_records.label(kind) for kind in kinds])

    def test_godots_outside_the_slots_are_one_line_per_kind_from_the_process_list(self):
        rows = self.rows([{"kind": "", "slots": []}], godots=[
            {"kind": "game", "minutes": 5, "gb": 4.2, "in_slot": False},
            {"kind": "tests", "minutes": 2, "gb": 2.0, "in_slot": True},
            {"kind": "tests", "minutes": 1, "gb": 1.3, "in_slot": False}])
        lines = [(badge, text) for head, badge, text in rows if head == "outside the slots"]
        self.assertEqual(lines, [("Game", "1 Godot, 4.2 GB"), ("Test", "1 Godot, 1.3 GB")])

    def test_a_fault_in_the_list_is_one_line_naming_the_fault(self):
        rows = status_machine.card({"events": [], "records": []}, {"machine": "one", "runs_error": "records unreadable", "godots": []})
        self.assertIn("not reported", rows[0]["text"])
        self.assertIn("records unreadable", rows[0]["text"])


if __name__ == "__main__":
    unittest.main()
