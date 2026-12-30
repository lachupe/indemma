"""The landing queue batches by default (tools/landing_queue.py; 2026-11-15: five small packages each paid a bake).

    python3 -m unittest tests.test_landing_queue
"""
import concurrent.futures
import contextlib
import io
import os
import shlex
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
import landing_queue  # noqa: E402
import package_status  # noqa: E402


class LandingQueue(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.addCleanup(self.end_the_watcher)
        self.queue = Path(self.tmp.name) / "landing-queue.txt"

    @staticmethod
    def state_and_parent(pid):
        stat = package_status.read(f"/proc/{pid}/stat")
        return stat.rsplit(") ", 1)[-1].split()[:2] if stat and ") " in stat else []

    def end_the_watcher(self):
        try:
            pid, at = (Path(self.tmp.name) / "jobs" / "landing-hold.job").read_text().split()[:2]
        except (OSError, ValueError):
            return
        if package_status.proc_start(pid) != at:
            return
        family = [int(pid)]
        for each in family:
            for entry in os.listdir("/proc"):
                if entry.isdigit() and self.state_and_parent(entry)[1:] == [str(each)]:
                    family.append(int(entry))
        for each in reversed(family):
            with contextlib.suppress(ProcessLookupError):
                os.kill(each, signal.SIGKILL)
        deadline = time.monotonic() + 10
        while time.monotonic() < deadline:
            if all(self.state_and_parent(each)[:1] in ([], ["Z"]) for each in family):
                return
            time.sleep(0.02)
        self.fail(f"the watcher of the test and its children did not end: {family}")

    def quiet(self):
        return {"JOBS_DIR": str(Path(self.tmp.name) / "jobs"), "GODOT_SLOT_DIR": str(Path(self.tmp.name) / "slots"), "GODOT_SLOT_LOAD": "0",
                "GODOT_SLOT_GB": "0", "GODOT_SLOT_MEM_GB": "6", "GODOT_SLOT_MEMINFO": str(Path(self.tmp.name) / "meminfo"),
                "GODOT_SLOT_THERMAL_DIR": self.tmp.name, "GODOT_SLOT_PRESSURE": "/nonexistent", "GODOT_SLOT_PLAYER": "0",
                "LANDING_HOLD_POLL": "0.2", "MUME_RUN_RECORDS_DIR": str(Path(self.tmp.name) / "run-records")}

    def memory(self, gb):
        fresh = Path(self.tmp.name) / "meminfo.new"
        fresh.write_text(f"MemTotal: 31457280 kB\nMemAvailable: {int(gb * 1048576)} kB\n")
        fresh.rename(Path(self.tmp.name) / "meminfo")

    def hold(self, *line, **more):
        return self.run_tool("hold", "--reason=x needs 7.5 GB", "--key=tests/x.gd", "--", *(line or ("--resume", "p")), **more)

    def run_tool(self, *args, running=True, **more):
        """A package runs unless `running` is False; a start writes its arguments to started.txt instead of landing."""
        self.started = Path(self.tmp.name) / "started.txt"
        recorder = Path(self.tmp.name) / "record.sh"
        recorder.write_text(f'#!/bin/sh\necho "$@" >> {self.started}\n')
        recorder.chmod(0o755)
        env = {**os.environ, "LANDING_QUEUE_STATUS": "true" if running else "false", "LANDING_QUEUE_START": str(recorder), **self.quiet(), **more}
        done = subprocess.run([sys.executable, str(ROOT / "tools/landing_queue.py"), f"--queue={self.queue}", *args],
                              capture_output=True, text=True, env=env)
        self.assertEqual(done.returncode, 0, done.stderr)
        return done.stdout.splitlines()

    def test_the_recorded_job_ends_after_its_child_has_stopped_writing(self):
        child = ("import pathlib, signal, sys, time\n"
                 "out = pathlib.Path(sys.argv[1])\n"
                 "def stop(*a):\n"
                 "    time.sleep(0.5)\n"
                 "    out.write_text('stopped')\n"
                 "    sys.exit(0)\n"
                 "signal.signal(signal.SIGTERM, stop)\n"
                 "out.write_text('running')\n"
                 "time.sleep(30)\n")
        with tempfile.TemporaryDirectory() as folder:
            out = Path(folder) / "out"
            job = subprocess.Popen(["bash", "-c", landing_queue.RECORDED, "made-job", str(landing_queue.ROOT), str(Path(folder) / "log"),
                                    sys.executable, "-c", child, str(out)], env={**os.environ, "JOBS_DIR": folder})
            self.addCleanup(job.kill)
            until = time.monotonic() + 30
            while not (out.exists() and out.read_text() == "running"):
                self.assertLess(time.monotonic(), until)
                time.sleep(0.02)
            job.send_signal(signal.SIGTERM)
            self.assertEqual(job.wait(30), 143)
            self.assertEqual(out.read_text(), "stopped")

    def test_held_arguments_survive_start_and_matching(self):
        self.memory(2)
        words = ["--resume", "p", "--changelog-file=/x/John's notes [12]*.md", "--rehearsal=warn:  two words ? *", "fix/a"]
        self.hold(*words)
        self.run_tool("began", "--", "--resume", "p", "fix/a")
        self.assertEqual(len(self.lines()), 1)
        recorder = self.queue.parent / "write.sh"
        recorder.write_text("""printf '%s\\n' "$@" > "$STARTED"\n""")
        self.run_tool("start", running=False, LANDING_QUEUE_START=shlex.join(["sh", str(recorder)]), STARTED=str(self.started))
        self.assertEqual(self.wait_started(), words)
        self.run_tool("add", *words, "--no-start")
        self.run_tool("began", "--", *words)
        self.assertEqual(self.lines(), [])

    def test_old_lines_are_literal_when_absorbed_with_new_options(self):
        self.queue.write_text("p --changelog-file=John's\\book.md fix/a\n")
        self.run_tool("add", "q", "--spec-order= a * [b] ", "fix/b")
        self.assertEqual(self.run_tool("absorb"), ["from p", "changelog John's\\book.md", "order  a * [b] ", "branch fix/a", "branch fix/b"])

    def test_failed_replace_leaves_the_queue_and_does_not_dispatch(self):
        self.run_tool("add", "p", "fix/a")
        original = self.queue.read_bytes()
        times = landing_queue.load_times(self.queue)
        replace = os.replace

        def fail_queue(src, dst):
            if dst == self.queue:
                raise OSError("no space")
            replace(src, dst)

        output = io.StringIO()
        with (mock.patch.object(sys, "argv", ["queue", f"--queue={self.queue}", "pop-argv"]),
              mock.patch.object(os, "replace", fail_queue), contextlib.redirect_stdout(output), self.assertRaisesRegex(OSError, "no space")):
            landing_queue.main()
        self.assertEqual(output.getvalue(), "")
        self.assertEqual(self.queue.read_bytes(), original)
        self.assertEqual(landing_queue.load_times(self.queue), times)
        self.assertEqual(self.run_tool("pop-argv"), [f"{times['p']}\0p\0fix/a\0"])

    def test_concurrent_adds_share_the_lock_across_replacements(self):
        def enqueue(i):
            subprocess.run([sys.executable, str(ROOT / "tools/landing_queue.py"), f"--queue={self.queue}",
                            "add", "--no-start", "p", f"fix/{i}"], capture_output=True, check=True)

        enqueue(0)
        lock = self.queue.with_name(self.queue.name + ".lock")
        inode = lock.stat().st_ino
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            list(pool.map(enqueue, range(1, 9)))
        self.assertEqual(lock.stat().st_ino, inode)
        self.assertCountEqual(self.queue.read_text().split(), ["p", *(f"fix/{i}" for i in range(9))])

    def test_add_batches_into_the_waiting_line(self):
        self.run_tool("add", "m1", "fix/a", "fix/b")
        self.run_tool("add", "m2", "--changelog-file=/x/c.md", "fix/b", "feat/c")
        self.assertEqual(self.queue.read_text(), "m1 --changelog-file=/x/c.md fix/a fix/b feat/c\n")

    def test_a_resume_line_keeps_its_branches_when_the_queue_is_written_back(self):
        # 2026-12-03: "--resume doors fix/way-object2-794" became "--resume doors" after an add, and the resume never merged
        # the branch's fix
        self.queue.write_text("--resume doors fix/way-object2-794\n")
        self.run_tool("add", "w9", "fix/a")
        self.assertEqual(self.queue.read_text().splitlines(), ["--resume doors fix/way-object2-794", "w9 fix/a"])

    def test_alone_lines_stay_apart(self):
        self.run_tool("add", "m1", "fix/a")
        self.run_tool("add", "risky", "--alone", "feat/big")
        self.run_tool("add", "m3", "fix/d")
        self.assertEqual(self.queue.read_text().splitlines(), ["m1 fix/a fix/d", "risky --alone feat/big"])

    def test_absorb_takes_every_waiting_line_but_the_alone_ones(self):
        self.queue.write_text("m1115j --spec-order=/o.txt fix/doors fix/walls\nrisky --alone feat/big\nm1115k feat/causeway fix/doors\n")
        said = self.run_tool("absorb", "--have=fix/walls")
        self.assertEqual(said, ["from m1115j", "order /o.txt", "branch fix/doors", "from m1115k", "branch feat/causeway"])
        self.assertEqual(self.queue.read_text(), "risky --alone feat/big\n")

    def wait_started(self):
        for _ in range(50):
            if self.started.exists() and self.started.read_text():
                return self.started.read_text().splitlines()
            import time; time.sleep(0.1)
        return []

    # FIX.789: a line added while no package runs starts at once; while one runs it waits for that one's end.
    def test_add_with_no_package_running_starts_the_line(self):
        said = self.run_tool("add", "ledge", "fix/ledge", running=False)
        self.assertTrue(any("started ledge" in line for line in said), said)
        self.assertEqual(self.wait_started(), ["ledge fix/ledge"])
        self.assertEqual(self.queue.read_text(), "", "the started line has left the queue")

    def test_add_while_a_package_runs_only_queues(self):
        self.run_tool("add", "ledge", "fix/ledge", running=True)
        self.assertEqual(self.queue.read_text(), "ledge fix/ledge\n")
        self.assertFalse(self.started.exists(), "nothing started behind a running package")

    def test_no_start_only_queues_and_start_starts_later(self):
        self.run_tool("add", "--no-start", "ledge", "fix/ledge", running=False)
        self.assertEqual(self.queue.read_text(), "ledge fix/ledge\n")
        self.run_tool("start", running=False)
        self.assertEqual(self.wait_started(), ["ledge fix/ledge"])
        self.assertEqual(self.queue.read_text(), "")

    # FIX.791 9c: a package that dropped its red branches resumes first, alone: never absorbed, never batched into.
    def test_resume_goes_first_and_alone(self):
        self.run_tool("add", "m1", "fix/a")
        self.run_tool("resume", "hand774b", "--no-start")
        self.run_tool("add", "m2", "fix/b")
        self.assertEqual(self.queue.read_text().splitlines(), ["--resume hand774b", "m1 fix/a fix/b"])
        self.assertEqual(self.run_tool("absorb"), ["from m1", "branch fix/a", "branch fix/b"])
        self.assertEqual(self.queue.read_text(), "--resume hand774b\n")
        self.run_tool("start", running=False)
        self.assertEqual(self.wait_started(), ["--resume hand774b"])

    def test_a_held_resume_line_keeps_every_option_when_the_queue_is_written_back(self):
        self.memory(2)
        self.queue.write_text("m1 fix/a\n--resume p\n")
        self.hold("--resume", "p", "--changelog-file=/x/c.md", "--spec-order=/o.txt", "--sides-probe=warn:two words", "--bake-from=6e", "--bake-manual")
        self.run_tool("add", "m2", "fix/b")
        first = "--argv --resume p --changelog-file=/x/c.md --spec-order=/o.txt '--sides-probe=warn:two words' --bake-from=6e --bake-manual"
        self.assertEqual(self.lines(), [first, "m1 fix/a fix/b"])

    def test_nothing_starts_while_the_queue_is_held_until_start_now(self):
        self.memory(2)
        said = self.hold(running=False)
        self.assertIn("NO SLOT at x needs 7.5 GB", said[0])
        for command in (("add", "m1", "fix/a"), ("start",), ("resume", "q")):
            said = self.run_tool(*command, running=False)
            self.assertTrue(any("HELD since" in line for line in said), said)
        self.assertEqual(self.run_tool("pop", running=False), [])
        self.assertFalse(self.started.exists())
        self.assertIn("asking until", self.run_tool("show")[0])
        self.run_tool("start", "--now", running=False)
        self.assertEqual(self.wait_started(), ["--resume p"])
        self.assertEqual(self.run_tool("show"), ["--resume q", "m1 fix/a"])

    def test_room_lifts_the_hold_and_starts_the_first_line_or_leaves_it_to_a_running_package(self):
        self.memory(2)
        self.hold(running=False)
        time.sleep(1)
        self.assertFalse(self.started.exists())
        self.memory(12)
        self.assertEqual(self.wait_started(), ["--resume p"])
        self.assertEqual(self.queue.read_text(), "")
        self.started.unlink()
        self.hold(running=True)
        for _ in range(100):
            if not self.run_tool("show")[0].startswith("landing_queue: HELD"):
                break
            time.sleep(0.1)
        self.assertEqual(self.run_tool("show"), ["--resume p"])
        self.assertFalse(self.started.exists())
        self.assertRegex(self.run_tool("pop")[0], r"^\d+ --resume p$")

    def test_a_hold_whose_job_was_killed_says_so_and_start_renews_it(self):
        self.memory(2)
        self.hold(running=False)
        jobs = Path(self.tmp.name) / "jobs"
        pid = int((jobs / "landing-hold.job").read_text().split()[0])
        os.kill(pid, signal.SIGTERM)
        for _ in range(100):
            if (jobs / "landing-hold.status").exists():
                break
            time.sleep(0.1)
        self.assertIn("its job landing-hold is gone", self.run_tool("show")[0])
        self.assertIn("asking until", self.run_tool("start", running=False)[0])
        self.memory(12)
        self.assertEqual(self.wait_started(), ["--resume p"])

    def lines(self):
        return [line for line in self.run_tool("show") if not line.startswith("landing_queue: ")]

    def test_a_held_line_that_took_in_more_branches_is_left_to_the_package_started_by_hand(self):
        self.memory(2)
        self.hold("pa", "fix/a")
        self.run_tool("add", "other", "--sides-probe=warn:rooms", "fix/b")
        self.assertEqual(self.lines(), ["pa --sides-probe=warn:rooms fix/a fix/b"])
        self.assertEqual(self.run_tool("began", "--", "pa", "origin/fix/a"), [])
        self.assertEqual(self.run_tool("absorb", "--have=fix/a"), ["from pa", "option --sides-probe=warn:rooms", "branch fix/b"])
        self.assertEqual(self.lines(), [])

    def test_a_line_that_names_more_than_the_start_stays_queued_and_is_said(self):
        for waiting, start, missing in (("--resume doors --changelog-file=/f fixB", ("--resume", "doors"), "--changelog-file=/f fixB"),
                                        ("pa --alone fix/a fix/b", ("pa", "--alone", "fix/a"), "fix/b"),
                                        ("pa fix/a fix/b", ("pa", "--alone", "fix/a"), "fix/b")):
            with self.subTest(waiting=waiting):
                self.queue.write_text(waiting + "\n")
                self.assertEqual(self.run_tool("began", "--", *start), [f"stays queued: {waiting} (not in this start: {missing})"])
                self.assertEqual(self.queue.read_text(), waiting + "\n")
                self.assertEqual(self.run_tool("began", "--", *waiting.split(), "fix/more"), [])
                if "--alone" not in waiting and "--resume" not in waiting:
                    self.assertEqual(self.queue.read_text(), waiting + "\n", "left to absorb")
                    self.run_tool("absorb")
                self.assertEqual(self.queue.read_text(), "")

    def test_the_put_back_of_a_package_keeps_its_waiting_resume_with_a_fix_branch(self):
        self.memory(2)
        self.queue.write_text("--resume p fixB\n--resume p\n")
        self.hold()
        self.assertEqual(self.lines(), ["--resume p", "--resume p fixB"])
        self.run_tool("start", "--now")
        self.run_tool("resume", "p", "--no-start")
        self.assertEqual(self.lines(), ["--resume p", "--resume p fixB"])

    def test_the_queue_file_does_not_show_the_held_line_to_an_older_reader(self):
        self.memory(2)
        self.queue.write_text("m1 fix/a\n")
        self.hold("--resume", "p", "--bake-from=8f", "--rehearsal=warn:known red of today")
        self.run_tool("add", "m2", "fix/b")
        self.assertEqual(self.queue.read_text(), "m1 fix/a fix/b\n")
        self.assertEqual(self.lines(), ["--argv --resume p --bake-from=8f '--rehearsal=warn:known red of today'", "m1 fix/a fix/b"])
        self.assertEqual(landing_queue.waiting(self.queue), self.lines())
        self.run_tool("start", "--now")
        self.assertEqual(self.queue.read_text().splitlines(), ["--argv --resume p --bake-from=8f '--rehearsal=warn:known red of today'", "m1 fix/a fix/b"])

    def job_in(self, state, asked_s_ago):
        last = time.time() - asked_s_ago
        os.utime(landing_queue.hold_path(self.queue), (last, last))
        stack = [mock.patch.object(package_status, "job_state", return_value=state), mock.patch.object(landing_queue, "start_watcher"),
                 mock.patch.object(landing_queue, "notify", lambda _queue, line, to=None: self.notices.append(line))]
        self.addCleanup(mock.patch.stopall)
        return [patch.start() for patch in stack][1]

    def test_a_job_that_cannot_be_seen_from_here_is_left_alone_while_it_asks(self):
        self.notices = []
        before = self.refuse()
        self.notices.clear()
        started = self.job_in("UNKNOWN 5 (owner x y not visible here)", 200)
        self.assertIn("cannot be seen from here", landing_queue.hold_text(self.queue))
        landing_queue.renew(self.queue)
        landing_queue.tell_if_lost(self.queue)
        self.assertEqual(landing_queue.load_hold(self.queue), before)
        started.assert_not_called()
        self.assertEqual(self.notices, [])

    def test_a_held_queue_whose_job_is_gone_is_told_once_and_the_next_start_renews_it(self):
        for state, asked in (("DIED 5", 200), ("UNKNOWN 5 (owner x y not visible here)", 700)):
            with self.subTest(state=state):
                landing_queue.save_hold(self.queue, {})
                self.notices = []
                self.refuse()
                self.notices.clear()
                self.job_in(state, 30)
                landing_queue.tell_if_lost(self.queue)
                self.assertEqual(self.notices, [], "a hold just made may still be starting its job")
                started = self.job_in(state, asked)
                for _ in range(3):
                    landing_queue.waiting(self.queue)
                self.assertEqual(len(self.notices), 1)
                self.assertIn("its job landing-hold is gone", self.notices[0])
                landing_queue.renew(self.queue)
                started.assert_called()
                mock.patch.stopall()

    def test_the_notice_of_a_lost_hold_never_stands_where_a_package_line_is_read(self):
        self.notices = []
        self.refuse()
        self.job_in("DIED 5", 200)
        mock.patch.stopall()
        out, err = io.StringIO(), io.StringIO()
        with mock.patch.object(landing_queue, "watcher", return_value="gone"), contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            landing_queue.tell_if_lost(self.queue)
        self.assertEqual(out.getvalue(), "")
        self.assertIn("its job landing-hold", err.getvalue())

    def refuse(self, name="p"):
        with mock.patch.object(landing_queue, "start_watcher"), mock.patch.object(landing_queue, "watcher", return_value="live"), \
                mock.patch.object(landing_queue, "notify", lambda _queue, line, to=None: self.notices.append(line)):
            landing_queue.hold_queue(self.queue, ["--reason=no room", "--", "--resume", name])
        return landing_queue.load_hold(self.queue)

    def asked(self, *answers, seconds=21600):
        pending = iter(answers)
        hold = landing_queue.load_hold(self.queue)
        landing_queue.save_hold(self.queue, {**hold, "until": time.time() + seconds})
        with mock.patch.object(landing_queue, "ask", side_effect=pending), mock.patch.object(landing_queue, "begin") as begin, \
                mock.patch.object(landing_queue, "package_running", return_value=False), mock.patch.object(landing_queue, "watcher", return_value="live"), \
                mock.patch.object(landing_queue, "notify", lambda _queue, line, to=None: self.notices.append(line)), \
                mock.patch.dict(os.environ, LANDING_HOLD_POLL="0.01"):
            code = landing_queue.watch(self.queue, hold["id"])
        return code, list(pending), begin.call_count

    def test_the_job_wants_room_twice_running_and_gives_up_with_one_notice_each_time(self):
        yes, no, never, broken = (0, ""), (1, "2 GB available"), (3, "it has 30 GB"), (2, "no answer")
        self.notices = []
        self.refuse()
        self.assertEqual(self.asked(yes, no, yes, broken, yes, yes), (0, [], 1))
        for answers, seconds, why in (((no, never), 600, "it can never fit: it has 30 GB"), ((no, no), 0, "at last: 2 GB available"),
                                      ((broken, broken, no, *[broken] * 5), 600, "failed 5 times: no answer")):
            with self.subTest(why=why):
                landing_queue.save_hold(self.queue, {})
                self.refuse()
                self.notices.clear()
                self.assertEqual(self.asked(*answers, seconds=seconds)[::2], (1, 0))
                self.assertEqual(len(self.notices), 1)
                self.assertIn(why, self.notices[0])
                self.assertIn("start --now", self.notices[0])
                self.assertEqual(landing_queue.load_hold(self.queue)["state"], "stopped")

    def test_the_third_refusal_running_of_one_package_stops_the_asking_and_another_ending_counts_anew(self):
        self.notices = []
        yes = (0, "")
        for tries in (1, 2):
            self.assertEqual((self.refuse()["tries"], self.asked(yes, yes)[0]), (tries, 0))
        third = self.refuse()
        self.assertEqual((third["tries"], third["state"]), (3, "stopped"))
        self.assertEqual(len(self.notices), 3)
        self.assertIn("refused 3 times running", self.notices[-1])
        landing_queue.save_hold(self.queue, {**third, "state": "lifted"})
        self.run_tool("pop")
        self.assertEqual(self.refuse()["tries"], 1)

    def test_a_package_that_begins_by_hand_takes_its_own_waiting_line_out(self):
        self.notices = []
        self.queue.write_text("m1 fix/a\n")
        self.refuse()
        self.run_tool("began", "--", "--resume", "other")
        self.assertEqual(landing_queue.load_hold(self.queue)["state"], "asking")
        self.run_tool("began", "--", "--resume", "p")
        self.assertEqual(landing_queue.load_hold(self.queue)["state"], "lifted")
        self.assertEqual(self.queue.read_text(), "m1 fix/a\n")

    def test_the_package_status_of_a_held_package_names_the_hold(self):
        self.notices = []
        self.refuse()
        folder = Path(self.tmp.name) / "packages/p"
        folder.mkdir(parents=True)
        (folder / "steps.log").write_text("== 10:00 merged fix/a\n== 10:02 NO SLOT: land.sh exit 75 (land.log): no room\n")
        with mock.patch.dict(os.environ, self.quiet()):
            said = package_status.status("p", self.tmp.name, str(Path(self.tmp.name) / "jobs"))
        self.assertIn("the queue is HELD since", said["next"])

    def test_absorb_of_an_empty_queue_is_nothing(self):
        self.assertEqual(self.run_tool("absorb"), [])


if __name__ == "__main__":
    unittest.main()
