"""Recorded jobs and the one way to wait for them (tools/lib/job.sh, tools/job.sh, tools/wait_for.sh; 2026-11-15: `pgrep -f`
waiters matched their own command line and hung for hours, others polled for a DONE line a killed job never wrote).

    python3 -m unittest tests.test_jobs_wait
"""
import fcntl
import os
import re
import shutil
import signal
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


class JobsWait(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="jobs-test-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.env = dict(os.environ, JOBS_DIR=str(self.tmp), MUME_RUN_RECORDS_DIR=str(self.tmp / "run-records"),
                        WORK_SLICE="0", GODOT_SLOT_PLAYER="0", JOB_START_POLL="0.02")

    def tool(self, name, *args, timeout=30):
        done = subprocess.run([str(ROOT / "tools" / name), *args], env=self.env, capture_output=True, text=True, timeout=timeout)
        return done.returncode, done.stdout + done.stderr

    def pid(self, name):
        return int((self.tmp / f"{name}.job").read_text().split()[0])

    def test_a_job_that_ended_well_is_done(self):
        self.assertEqual(self.tool("job.sh", "run", "ok", "--", "true")[0], 0)
        code, said = self.tool("wait_for.sh", "ok")
        self.assertEqual(code, 0, said)
        self.assertIn("ok DONE", said)

    def test_a_job_that_failed_is_failed_with_its_code(self):
        self.assertEqual(self.tool("job.sh", "run", "bad", "--", "sh", "-c", "exit 7")[0], 7)
        code, said = self.tool("wait_for.sh", "bad")
        self.assertEqual(code, 1, said)
        self.assertIn("FAILED: exit 7", said)

    def test_a_job_without_a_slot_is_no_failure_and_a_failed_one_beside_it_is(self):
        self.assertEqual(self.tool("job.sh", "run", "noslot", "--", "sh", "-c", "exit 75")[0], 75)
        self.tool("job.sh", "run", "bad", "--", "false")
        self.tool("job.sh", "run", "ok", "--", "true")
        code, said = self.tool("wait_for.sh", "noslot", "ok")
        self.assertEqual(code, 75, said)
        self.assertIn("noslot NO SLOT: exit 75", said)
        self.assertNotIn("FAILED", said)
        for names in (("noslot", "bad"), ("bad", "noslot")):
            self.assertEqual(self.tool("wait_for.sh", *names)[0], 1)

    def test_a_detached_job_is_waited_for(self):
        self.tool("job.sh", "start", "slow", "--", "sleep", "0.2")
        code, said = self.tool("wait_for.sh", "--poll=0.05", "slow")
        self.assertEqual(code, 0, said)

    def test_a_killed_job_ends_the_wait_as_failed(self):
        self.tool("job.sh", "start", "killed", "--", "sleep", "60")
        os.kill(self.pid("killed"), signal.SIGKILL)
        began = time.time()
        code, said = self.tool("wait_for.sh", "--poll=0.05", "killed")
        self.assertEqual(code, 1, said)
        self.assertIn("died without a status", said)
        self.assertLess(time.time() - began, 10)

    def test_a_stopped_job_says_so_at_once(self):
        self.tool("job.sh", "start", "termed", "--", "sleep", "60")
        os.kill(self.pid("termed"), signal.SIGTERM)
        deadline = time.time() + 10
        while not (self.tmp / "termed.status").exists():
            self.assertLess(time.time(), deadline)
            time.sleep(0.02)
        code, said = self.tool("wait_for.sh", "--poll=0.05", "termed")
        self.assertEqual(code, 1, said)
        self.assertIn("FAILED: exit 143", said)

    def test_a_stop_is_passed_to_the_command_and_waited_for(self):
        ready, flushed = self.tmp / "ready", self.tmp / "flushed"
        script = f'trap \'sleep 0.15; echo yes > "{flushed}"; exit 7\' TERM; echo yes > "{ready}"; while :; do sleep 0.05; done'
        self.tool("job.sh", "start", "stopping", "--", "bash", "-c", script)
        deadline = time.time() + 20
        while not ready.exists():
            self.assertLess(time.time(), deadline)
            time.sleep(0.02)
        os.kill(self.pid("stopping"), signal.SIGINT)
        code, said = self.tool("wait_for.sh", "--poll=0.05", "stopping")
        self.assertEqual(code, 1, said)
        self.assertIn("FAILED: exit 7", said)
        self.assertTrue(flushed.exists())

    def test_a_package_waiting_past_the_wake_wakes_the_waiter_once(self):
        """R7 (Fable's exits3 review, 2026-12-04): a package sat 49 min in the landing queue while the waiter said nothing."""
        storage = self.tmp / "storage"
        folder = storage / "packages" / "w"
        folder.mkdir(parents=True)
        (folder / "steps.log").write_text("== 10:00 merged fix/a\n== 10:01 land.sh --gate --bake (merged: fix/a)\n")
        since = int(time.time()) - 400
        (folder / "land.log").write_text(f"land.sh: waiting in the landing queue behind: RC: other 2026-12-04 00:00 fix/b (land.sh pid 9) (since {since})\n")
        (self.tmp / "slots").mkdir()
        self.env.update(MUME_STORAGE=str(storage), GODOT_SLOT_DIR=str(self.tmp / "slots"))
        self.tool("job.sh", "start", "package-w", "--", "sleep", "30")
        self.addCleanup(lambda: os.kill(self.pid("package-w"), signal.SIGTERM))
        code, said = self.tool("wait_for.sh", "--poll=0.05", "package-w")
        self.assertEqual(code, 3, said)
        self.assertIn("package-w WAITING: waiting in the landing queue behind RC: other", said)
        self.assertIn("for 6 min", said)
        code, said = self.tool("wait_for.sh", "--poll=0.05", "--timeout=0.2", "package-w")
        self.assertEqual(code, 124, said)
        code, said = self.tool("wait_for.sh", "--poll=0.05", "--timeout=0.2", "--wake=0", "package-w")
        self.assertEqual(code, 124, said)

    def test_one_slot_starvation_wakes_once_not_once_per_waiter(self):
        """Fable's r127 review F2: when the oldest waiter gets its slot the next is oldest, also over 5 min."""
        storage = self.tmp / "storage"
        (storage / "packages" / "s").mkdir(parents=True)
        (storage / "packages" / "s" / "steps.log").write_text("== 10:00 merged fix/a\n")
        slots = self.tmp / "slots"
        (slots / "queue").mkdir(parents=True)
        self.env.update(MUME_STORAGE=str(storage), GODOT_SLOT_DIR=str(slots))
        self.tool("job.sh", "start", "package-s", "--", "sleep", "60")
        pid = self.pid("package-s")
        self.addCleanup(lambda: os.kill(pid, signal.SIGTERM))
        start = Path(f"/proc/{pid}/stat").read_text().rsplit(") ", 1)[1].split()[19]
        live = open(slots / "package.live", "a")
        self.addCleanup(live.close)
        fcntl.flock(live, fcntl.LOCK_EX)
        (slots / "package").write_text(f"{pid} {start} s\n")

        def ticket(joined):
            (slots / "queue" / f"p{joined * 10 ** 6:016d}{pid % 10 ** 8:08d}").write_text(f"{pid} {start}\n")
            return slots / "queue" / f"p{joined * 10 ** 6:016d}{pid % 10 ** 8:08d}"

        now = int(time.time())
        first = ticket(now - 600)
        ticket(now - 500)
        code, said = self.tool("wait_for.sh", "--poll=0.05", "package-s")
        self.assertEqual(code, 3, said)
        first.unlink()
        code, said = self.tool("wait_for.sh", "--poll=0.05", "--timeout=0.2", "package-s")
        self.assertEqual(code, 124, said)
        (self.tmp / "package-s.woke").write_text(f"slots {now - 600} {now - 400}\n")
        for old in (slots / "queue").iterdir():
            old.unlink()
        ticket(now - 390)
        code, said = self.tool("wait_for.sh", "--poll=0.05", "package-s")
        self.assertEqual(code, 3, said)
        self.assertIn("waiting for slots 6 min", said)

    def test_the_wait_has_a_timeout_and_leaves_the_job_alone(self):
        self.tool("job.sh", "start", "long", "--", "sleep", "30")
        self.addCleanup(lambda: os.kill(self.pid("long"), signal.SIGTERM))
        code, said = self.tool("wait_for.sh", "--poll=0.05", "--timeout=0.2", "long")
        self.assertEqual(code, 124, said)
        os.kill(self.pid("long"), 0)

    def test_a_job_never_started_is_no_record_not_a_wait_for_ever(self):
        code, said = self.tool("wait_for.sh", "--poll=0.05", "--appear=0.15", "package-nothere")
        self.assertEqual(code, 4, said)

    def test_a_waiter_named_like_its_job_does_not_keep_itself_alive(self):
        """The self-match trap: the waiter's own command line holds the job's name; the job is gone."""
        self.tool("job.sh", "run", "land_package.sh-m1114p13", "--", "true")
        code, said = self.tool("wait_for.sh", "--poll=0.05", "--timeout=5", "land_package.sh-m1114p13")
        self.assertEqual(code, 0, said)

    def test_a_new_run_of_a_name_forgets_the_old_status(self):
        self.tool("job.sh", "run", "again", "--", "false")
        self.tool("job.sh", "start", "again", "--", "sleep", "30")
        self.addCleanup(lambda: os.kill(self.pid("again"), signal.SIGTERM))
        code, said = self.tool("wait_for.sh", "--poll=0.05", "--timeout=0.2", "again")
        self.assertEqual(code, 124, said)

    def test_an_argument_with_a_space_reaches_the_job_whole_and_the_record_says_so(self):
        """FIX.856: `--session "Release train"` must arrive as one argument, and the record and the log must show it so."""
        script = self.tmp / "args.sh"
        script.write_text('#!/usr/bin/env bash\nfor a in "$@"; do echo "ARG<$a>"; done\nexit 5\n')
        script.chmod(0o755)
        self.tool("job.sh", "start", "spaced", "--", str(script), "--session", "Release train", "--gate")
        code, said = self.tool("wait_for.sh", "--poll=0.05", "--timeout=20", "spaced")
        self.assertEqual(code, 1, said)
        log = (self.tmp / "spaced.log").read_text()
        self.assertEqual([line for line in log.splitlines() if line.startswith("ARG<")],
                         ["ARG<--session>", "ARG<Release train>", "ARG<--gate>"])
        self.assertIn("--session Release\\ train --gate", (self.tmp / "spaced.job").read_text())

    def test_a_job_that_dies_at_once_without_output_leaves_its_end_in_the_log(self):
        """FIX.856: a command refused in 0 s with nothing on stdout or stderr still leaves a line: its code and command."""
        self.tool("job.sh", "start", "silent", "--", "sh", "-c", "exit 5")
        self.tool("wait_for.sh", "--poll=0.05", "--timeout=20", "silent")
        log = (self.tmp / "silent.log").read_text()
        self.assertIn("silent ended with exit 5", log)
        self.assertIn("sh -c exit\\ 5", log)

    def test_no_tool_waits_with_pgrep_f(self):
        """wait_gone.sh is the one place a command-line match is allowed (it leaves its own chain out)."""
        found = []
        for path in sorted((ROOT / "tools").glob("*.sh")):
            if path.name == "wait_gone.sh":
                continue
            for number, line in enumerate(path.read_text().splitlines(), 1):
                code = line.split("#", 1)[0]
                if "pgrep -f" in code or "pkill -f" in code:
                    found.append(f"{path.name}:{number}")
        self.assertEqual(found, [], "pgrep/pkill -f in tools: wait on a job record (tools/wait_for.sh) or a pid")


class WhenFree(unittest.TestCase):
    """FIX.967: `job.sh start --when-free` is the one queue for "start this when the machine is free": first come, first
    served by the queue's records, never by a job's name (two hand-written loops over `job.sh list` each matched the other's
    name and waited 91 and 64 minutes)."""

    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="jobs-queue-test-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        (self.tmp / "slots").mkdir()
        self.env = dict(os.environ, JOBS_DIR=str(self.tmp), MUME_RUN_RECORDS_DIR=str(self.tmp / "run-records"),
                        JOB_QUEUE_POLL="0.03", JOB_START_POLL="0.02", WORK_SLICE="0", GODOT_SLOT_PLAYER="0",
                        GODOT_SLOT_DIR=str(self.tmp / "slots"),
                        GODOT_SLOT_PRESSURE=str(self.tmp / "no-pressure-file"))

    def job(self, *args):
        done = subprocess.run([str(ROOT / "tools" / "job.sh"), *args], env=self.env, capture_output=True, text=True, timeout=30)
        return done.returncode, done.stdout + done.stderr

    def wait(self, name):
        done = subprocess.run([str(ROOT / "tools" / "wait_for.sh"), "--poll=0.05", name], env=self.env, capture_output=True, text=True,
                              timeout=60)
        return done.returncode

    def marks(self, name, release=None):
        stamp = self.tmp / "stamps"
        hold = f'while [ -d "{self.tmp}" ] && [ ! -e "{release}" ]; do sleep 0.02; done' if release else "true"
        return ["sh", "-c", f'echo "{name} start $(date +%s%N)" >> "{stamp}"; {hold}; echo "{name} end $(date +%s%N)" >> "{stamp}"']

    def test_two_gates_run_one_after_the_other_whatever_their_names(self):
        release = self.tmp / "release"
        self.addCleanup(lambda: release.parent.exists() and release.touch())
        self.assertEqual(self.job("start", "--when-free", "g47d", "--", *self.marks("g47d", release))[0], 0)
        self.assertEqual(self.job("start", "--when-free", "voices542-gate2", "--", *self.marks("voices542-gate2"))[0], 0)
        deadline = time.time() + 10
        listed = ""
        while time.time() < deadline:
            _, listed = self.job("list")
            if re.search(r"voices542-gate2\s+WAITING 2/2", listed):
                break
            time.sleep(0.02)
        self.assertRegex(listed, r"voices542-gate2\s+WAITING 2/2", listed)
        release.touch()
        self.assertEqual(self.wait("g47d"), 0)
        self.assertEqual(self.wait("voices542-gate2"), 0)
        lines = [line.split() for line in (self.tmp / "stamps").read_text().splitlines()]
        self.assertEqual([(n, w) for n, w, _ in lines],
                         [("g47d", "start"), ("g47d", "end"), ("voices542-gate2", "start"), ("voices542-gate2", "end")])
        self.assertEqual(list((self.tmp / "queue").iterdir()), [], "an ended job leaves the queue")

    def test_a_holder_that_died_does_not_block_the_queue(self):
        (self.tmp / "queue").mkdir()
        gone = subprocess.Popen(["true"])
        gone.wait()
        (self.tmp / "queue" / "dead").write_text(f"1 {gone.pid} 12345 running\n")
        began = time.time()
        self.assertEqual(self.job("run", "--when-free", "after", "--", "true")[0], 0)
        self.assertLess(time.time() - began, 10)
        self.assertFalse((self.tmp / "queue" / "dead").exists())

    def test_a_loop_over_the_job_list_is_refused(self):
        code, said = self.job("start", "gate2", "--", "bash", "-c",
                              "until ! tools/job.sh list | grep -q gate; do sleep 30; done; true")
        self.assertEqual(code, 2, said)
        self.assertIn("--when-free", said)
        self.assertFalse((self.tmp / "gate2.job").exists())


if __name__ == "__main__":
    unittest.main()
