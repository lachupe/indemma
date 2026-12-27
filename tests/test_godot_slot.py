"""tools/godot_slot.sh without Godot: the queue, the limit, the stagger, the gates and --exclusive, with `sleep` and
`true` as the commands, a slots directory of its own (GODOT_SLOT_DIR), a made-up /sys/class/thermal
(GODOT_SLOT_THERMAL_DIR) and a made-up `powerprofilesctl` first on the PATH.

    python3 -m unittest tests.test_godot_slot        (or tests/run_all.sh python_unittests)
"""
import fcntl
import json
import os
import re
import select
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

from bake.shared import paths as store_paths
from tests.parallel_suite import ParallelSuite

ROOT = Path(store_paths.ROOT)
HELPER = str(ROOT / "tools" / "godot_slot.sh")


class GodotSlot(unittest.TestCase):
    _SEQUENTIAL = frozenset({
        "test_the_game_is_found_among_the_processes",
        "test_the_runs_log_holds_the_most_memory_the_command_took",
    })

    @classmethod
    def setUpClass(cls):
        cls._board_tpl = Path(tempfile.mkdtemp(prefix="godot-slot-board-tpl-"))
        subprocess.run(["git", "init", "-q", str(cls._board_tpl)], check=True)

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls._board_tpl, ignore_errors=True)

    def setUp(self):
        self.root = Path(tempfile.mkdtemp(prefix="godot-slot-test-"))
        self.board = self.root / "board"
        shutil.copytree(self._board_tpl, self.board)
        self.slots = self.root / "slots"
        self.thermal = self.root / "thermal"
        self.bin = self.root / "bin"
        for d in (self.slots, self.thermal, self.bin):
            d.mkdir()
        self.profile = self.root / "profile"
        self.profile.write_text("balanced\n")
        fake = self.bin / "powerprofilesctl"
        fake.write_text(f'#!/bin/sh\ncat "{self.profile}"\n')
        fake.chmod(0o755)
        self.log = self.root / "log"
        self.started = []
        self._releases = []
        self.env = {k: v for k, v in os.environ.items() if k not in ("BAKE_LOCK_HELD", "GODOT_SLOT_PACKAGE", "LANDING_QUEUE_HELD")}
        for name in list(self.env):
            if name.startswith(("GODOT_SLOT", "MUME_MACHINE", "STAGGER", "GODOT_BIN", "PLAYER_", "WORK_")) or name in ("NICE", "PRESSURE_MAX"):
                del self.env[name]
        (self.root / "cgroup").write_text("0::/user.slice/a-test.scope\n")
        self.pressure = self.root / "pressure"
        self.pressure.write_text("some avg10=0.00 avg60=0.00 avg300=0.00 total=0\nfull avg10=0.00 avg60=0.00 avg300=0.00 total=0\n")
        self.conf = self.root / "machine.conf"
        self.settings = {}
        self.env.update(
            INDEMMA_STATUS_REPO=str(self.board), PATH=f"{self.bin}:{self.env['PATH']}", GODOT_SLOT_DIR=str(self.slots), MUME_MACHINE_CONF=str(self.conf),
            GODOT_SLOT_THERMAL_DIR=str(self.thermal), GODOT_SLOT_LOAD="100000", GODOT_SLOT_MEM_GB="0", GODOT_SLOT_GB="0",
            STAGGER="0", GODOT_SLOT_POLL="0.02", GODOT_SLOT_WAIT="30", WORK_SLICE="0", GODOT_SLOT_PLAYER="0",
            GODOT_SLOT_PRESSURE=str(self.pressure), GODOT_SLOT_CGROUP=str(self.root / "cgroup"), SCRATCH=str(self.root))

    def tearDown(self):
        for release in self._releases:
            if release.parent.exists():
                release.touch()
        for process in self.started:
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except (ProcessLookupError, PermissionError):
                if process.poll() is None:
                    process.kill()
            process.wait()
            for stream in (process.stdout, process.stderr):
                if stream:
                    stream.close()
        self.doCleanups()
        shutil.rmtree(self.root, ignore_errors=True)

    def setting(self, key, value):
        # The machine's settings are one file (machine.conf); the test's own, named by MUME_MACHINE_CONF.
        self.settings[key] = value
        self.conf.write_text("".join(f"{k}={v}\n" for k, v in self.settings.items()))

    def limit(self, n):
        self.setting("GODOT_SLOTS", n)

    def zone(self, index, kind, millidegrees):
        z = self.thermal / f"thermal_zone{index}"
        z.mkdir(exist_ok=True)
        (z / "type").write_text(kind + "\n")
        (z / "temp").write_text(f"{millidegrees}\n")

    def start(self, *command, reset_interrupt=False, **env):
        cwd = env.pop("cwd", str(self.root))
        prefix = ["env", "--default-signal=INT"] if reset_interrupt else []
        process = subprocess.Popen([*prefix, HELPER, *command], cwd=cwd, env={**self.env, **env}, stdout=subprocess.PIPE,
                                   stderr=subprocess.PIPE, text=True, start_new_session=True)
        self.started.append(process)
        return process

    def release_file(self, name="release"):
        path = self.root / name
        self._releases.append(path)
        return path

    def held(self, name, release, *flags, **env):
        if release not in self._releases:
            self._releases.append(release)
        script = f'echo "{name} start $(date +%s.%N)" >> "{self.log}"; while [ -d "{self.root}" ] && [ ! -e "{release}" ]; do sleep 0.02; done; echo "{name} end $(date +%s.%N)" >> "{self.log}"'
        return self.start(*flags, "sh", "-c", script, **env)

    def until_locked(self, path):
        deadline = time.time() + 10
        while time.time() < deadline:
            if path.exists():
                fd = os.open(path, os.O_RDWR)
                try:
                    fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    return
                finally:
                    os.close(fd)
            time.sleep(0.02)
        self.fail(f"{path} was never locked")

    def marked(self, name, seconds=0.0, *flags, **env):
        """A command that writes `name start T` and `name end T` to the log, `seconds` apart."""
        script = f'echo "{name} start $(date +%s.%N)" >> "{self.log}"; sleep {seconds}; echo "{name} end $(date +%s.%N)" >> "{self.log}"'
        return self.start(*flags, "sh", "-c", script, **env)

    def finish(self, *processes, within=30):
        for process in processes:
            process.wait(timeout=within)

    def events(self):
        out = {}
        for line in self.log.read_text().splitlines():
            name, what, at = line.split()
            out[(name, what)] = float(at)
        return out

    def waiting(self):
        queue = self.slots / "queue"
        return sorted(p.name for p in queue.iterdir() if p.name[0].isdigit()) if queue.is_dir() else []

    def until_waiting(self, count):
        deadline = time.time() + 10
        while len(self.waiting()) < count:
            self.assertLess(time.time(), deadline, "the waiters never queued")
            time.sleep(0.02)

    def until_logged(self, name, what):
        deadline = time.time() + 10
        while (name, what) not in (self.events() if self.log.exists() else {}):
            self.assertLess(time.time(), deadline, f"{name} never logged {what}")
            time.sleep(0.02)

    def until_queued(self, process):
        deadline = time.time() + 10
        while not any(name.endswith(f"{process.pid:08d}") for name in self.waiting()):
            self.assertLess(time.time(), deadline, "the waiter never queued")
            time.sleep(0.02)

    def until_waiting_for(self, process, reason):
        deadline = time.time() + 10
        records = self.root / "run-records"
        while time.time() < deadline:
            if process.poll() is not None:
                self.fail(f"process ended (code {process.returncode}) before waiting for {reason!r}")
            if records.is_dir():
                for path in records.glob(f"{process.pid}-*.json"):
                    try:
                        data = json.loads(path.read_text())
                    except (OSError, ValueError):
                        continue
                    if data.get("for") == reason and "started" not in data:
                        return
            time.sleep(0.02)
        self.fail(f"process never waited for {reason!r}")

    def until_big_mark(self):
        deadline = time.time() + 10
        queue = self.slots / "queue"
        while time.time() < deadline:
            if queue.is_dir():
                for path in queue.glob(".big.*"):
                    try:
                        words = path.read_text().split()
                    except OSError:
                        continue
                    if words and words[0].isdigit():
                        return int(words[0])
            time.sleep(0.02)
        self.fail("waiter never wrote its .big mark")

    def until_starved(self, process):
        said, deadline = "", time.time() + 10
        while "waiting out of line" not in said:
            left = deadline - time.time()
            self.assertGreater(left, 0, f"it never left the line for memory no slot holds: {said}")
            if select.select([process.stderr], [], [], left)[0]:
                got = os.read(process.stderr.fileno(), 4096).decode()
                self.assertTrue(got, f"it ended: {said}")
                said += got

    def test_first_come_first_served(self):
        self.limit(1)
        release = self.root / "release"
        holder = self.held("holder", release)
        self.until_logged("holder", "start")
        waiters = []
        for i in range(5):
            waiters.append(self.marked(f"w{i}"))
            self.until_waiting(i + 1)
        release.touch()
        self.finish(holder, *waiters)
        order = [line.split()[0] for line in self.log.read_text().splitlines() if " start " in line]
        self.assertEqual(order, ["holder", "w0", "w1", "w2", "w3", "w4"])
        self.assertEqual(self.waiting(), [])

    def test_a_package_goes_first_and_others_wait_for_its_end(self):
        release = self.release_file("pkg-release")
        package = self.start("--package=pkg", "sh", "-c", f'while [ -d "{self.root}" ] && [ ! -e "{release}" ]; do sleep 0.02; done')
        deadline = time.time() + 10
        while not (self.slots / "package").exists():
            self.assertLess(time.time(), deadline, "the package never wrote its mark")
            time.sleep(0.02)
        outsider = self.marked("outsider")
        inside = self.marked("inside", 0.0, GODOT_SLOT_PACKAGE=str(package.pid))
        status = subprocess.run([HELPER, "--package-status"], env=self.env, capture_output=True, text=True)
        self.assertEqual(status.returncode, 0, status.stderr)
        self.assertIn("package pkg runs", status.stdout)
        own = subprocess.run([HELPER, "--package-status"], env={**self.env, "GODOT_SLOT_PACKAGE": str(package.pid)},
                             capture_output=True, text=True)
        self.assertEqual(own.returncode, 1, own.stdout)
        self.finish(inside)
        release.touch()
        self.finish(package, outsider)
        e = self.events()
        self.assertLess(e[("inside", "start")], e[("outsider", "start")])
        self.assertFalse((self.slots / "package").exists())
        after = subprocess.run([HELPER, "--package-status"], env=self.env, capture_output=True, text=True)
        self.assertEqual(after.returncode, 1)

    def package_marked(self, *command):
        package = self.start("--package=pkg", *command)
        deadline = time.time() + 10
        while not (self.slots / "package").exists():
            self.assertLess(time.time(), deadline, "the package never wrote its mark")
            time.sleep(0.02)
        return package

    def status(self, *prefix, **env):
        return subprocess.run([*prefix, HELPER, "--package-status"], env={**self.env, **env}, capture_output=True, text=True)

    def test_a_reader_in_another_pid_namespace_sees_the_package_and_leaves_its_record(self):
        if subprocess.run(["unshare", "-Urpf", "--mount-proc", "true"], capture_output=True).returncode:
            self.skipTest("no user and pid namespaces here")
        package = self.package_marked("sleep", "30")
        record = (self.slots / "package").read_text()
        inside = self.status("unshare", "-Urpf", "--mount-proc")
        self.assertEqual(inside.returncode, 0, inside.stdout + inside.stderr)
        self.assertIn("package pkg runs", inside.stdout)
        self.assertEqual((self.slots / "package").read_text(), record)
        host = self.status()
        self.assertEqual(host.returncode, 0, host.stdout + host.stderr)
        package.kill()

    def test_a_record_naming_a_gone_pid_is_live_while_the_package_runs(self):
        package = self.package_marked("sleep", "30")
        (self.slots / "package").write_text("999999999 1 pkg\n")
        status = self.status()
        self.assertEqual(status.returncode, 0, status.stdout + status.stderr)
        self.assertTrue((self.slots / "package").exists())
        package.kill()

    def test_what_a_package_leaves_running_does_not_keep_it_live(self):
        package = self.package_marked("bash", "-c", "sleep 30 > /dev/null 2>&1 & sleep 0.1")
        self.finish(package, within=10)
        status = self.status()
        self.assertEqual(status.returncode, 1, status.stdout)
        waiter = self.start("--package-wait=5")
        self.finish(waiter, within=10)
        self.assertEqual(waiter.returncode, 0)

    def test_a_second_package_waits_for_the_first_and_then_is_live(self):
        release = self.release_file("first-release")
        first = self.package_marked("sh", "-c", f'while [ -d "{self.root}" ] && [ ! -e "{release}" ]; do sleep 0.02; done')
        second = self.start("--package=next", "sleep", "30")
        self.until_waiting_for(second, "package pkg")
        self.assertIn("package pkg runs", self.status().stdout)
        release.touch()
        self.finish(first, within=10)
        deadline = time.time() + 10
        while "package next runs" not in self.status().stdout:
            self.assertLess(time.time(), deadline, "the second package never went live")
            time.sleep(0.02)
        second.kill()

    def test_limit_is_machine_conf_two_when_unset_and_environment_cannot_raise_it(self):
        out = subprocess.run([HELPER, "--limit"], env={**self.env, "GODOT_SLOTS": "8"}, capture_output=True, text=True)
        self.assertEqual(out.stdout.strip(), "2")
        self.assertFalse((self.slots / "limit").exists(), "no limit file is made any more (AGT.7)")
        self.limit(3)
        for asked, got in (("8", "3"), ("1", "1"), ("", "3")):
            out = subprocess.run([HELPER, "--limit"], env={**self.env, "GODOT_SLOTS": asked}, capture_output=True, text=True)
            self.assertEqual(out.stdout.strip(), got, f"GODOT_SLOTS={asked}")

    def test_the_limit_is_the_slot_count_whatever_the_memory(self):
        meminfo = self.root / "meminfo"
        meminfo.write_text("MemTotal:       31457280 kB\nMemAvailable:   20000000 kB\n")
        self.limit(12)
        for gb in ("4.5", "8", "0", "64"):
            out = subprocess.run([HELPER, "--limit"], env={**self.env, "GODOT_SLOT_MEMINFO": str(meminfo), "GODOT_SLOT_GB": gb},
                                 capture_output=True, text=True)
            self.assertEqual(out.stdout.strip(), "12", f"GODOT_SLOT_GB={gb}: {out.stderr}")

    def test_beside_a_busy_slot_another_starts_only_into_free_memory(self):
        """The second Godot waits while MemAvailable less the player's reserve and less the growth the first still owes (its
        charge less what it holds now) is under its own charge, and starts once it fits."""
        self.limit(3)
        env = self.memory(13)
        body = (f'echo "first start $(date +%s.%N)" >> "{self.log}"; for i in $(seq 400); do grep -q "second start" "{self.log}" && break; '
                f'sleep 0.02; done; echo "first end $(date +%s.%N)" >> "{self.log}"')
        first = self.start("sh", "-c", body, **env)
        self.until_logged("first", "start")
        second = self.marked("second", 0, **env)
        self.until_waiting_for(second, "memory")
        self.assertNotIn(("second", "start"), self.events(), "13 GB less 8 kept less the 4.5 the first still owes is under 4.5")
        self.memory(15)
        time.sleep(0.25)
        self.assertNotIn(("second", "start"), self.events(), "15 GB less 8 kept less the 4.5 GB the first still owes is under 4.5")
        self.memory(18)
        self.finish(first, second)
        got = self.events()
        self.assertLess(got[("second", "start")], got[("first", "end")], "the second waited for the first instead of the memory")

    def test_no_start_while_the_memory_pressure_is_high(self):
        """FIX.827: /proc/pressure/memory `some avg10` over PRESSURE_MAX (10 unless set) holds every start; 0 turns it off."""
        self.limit(2)
        self.pressure.write_text("some avg10=42.50 avg60=10.00 avg300=1.00 total=9\nfull avg10=30.00 avg60=1 avg300=1 total=9\n")
        held = self.marked("held", 0)
        self.until_waiting_for(held, "memory")
        self.assertFalse(self.log.exists(), "a Godot started under memory pressure 42.5")
        self.pressure.write_text("some avg10=2.00 avg60=10.00 avg300=1.00 total=9\n")
        self.finish(held)
        free = self.marked("free", 0, PRESSURE_MAX="0")
        self.finish(free)
        self.assertIn(("free", "end"), self.events())

    def fake_systemd(self):
        """systemd-run and systemctl that write what they were asked to a log; systemd-run then runs the command."""
        calls = self.root / "systemd-calls"
        (self.bin / "systemctl").write_text(f'#!/bin/sh\necho "systemctl $*" >> "{calls}"\n')
        (self.bin / "systemd-run").write_text(f'#!/bin/sh\necho "systemd-run $*" >> "{calls}"\n'
                                              'while [ "$1" != "--" ]; do shift; done; shift; exec "$@"\n')
        for name in ("systemctl", "systemd-run"):
            (self.bin / name).chmod(0o755)
        return calls

    def test_the_command_runs_in_the_work_slice(self):
        """FIX.827: the slice is set (MemoryHigh = MemTotal, less PLAYER_RESERVE_GB while the user plays, and the weights) and the command
        runs in it; a start from inside the slice sets it too, and takes no second scope; WORK_SLICE=0 runs it as before."""
        calls = self.fake_systemd()
        meminfo = self.root / "meminfo"
        meminfo.write_text("MemTotal:       31457280 kB\nMemAvailable:   20000000 kB\n")
        self.limit(1)
        self.setting("WORK_CPU_WEIGHT", 30)
        inside = self.root / "cgroup-inside"
        inside.write_text("0::/user.slice/indemma-work.slice/run-1.scope\n")
        for playing, high in (("1", 31457280 - 6 * 1048576), ("0", 31457280)):
            for cgroup, scoped in ((self.root / "cgroup", True), (inside, False)):
                run = self.start("sh", "-c", "echo ran", WORK_SLICE="1", GODOT_SLOT_MEMINFO=str(meminfo), PLAYER_RESERVE_GB="6",
                                 GODOT_SLOT_PLAYER=playing, GODOT_SLOT_CGROUP=str(cgroup))
                out, err = run.communicate(timeout=30)
                self.assertEqual((run.returncode, out.strip()), (0, "ran"), err)
                lines = calls.read_text().splitlines()
                self.assertIn(f"systemctl --user set-property --runtime indemma-work.slice MemoryHigh={high}K CPUWeight=30 IOWeight=20", lines)
                self.assertEqual(any(l.startswith("systemd-run --user --scope --quiet --collect --slice=indemma-work.slice -- ") for l in lines),
                                 scoped, lines)
                calls.unlink()
        run = self.start("sh", "-c", "echo ran", WORK_SLICE="0")
        run.communicate(timeout=30)
        self.assertFalse(calls.exists(), "WORK_SLICE=0 still went through systemd")

    def test_job_sh_runs_its_command_in_the_work_slice(self):
        calls = self.fake_systemd()
        jobs = self.root / "jobs"
        done = subprocess.run([str(ROOT / "tools" / "job.sh"), "run", "slice-test", "--", "sh", "-c", "exit 4"],
                              env={**self.env, "WORK_SLICE": "1", "JOBS_DIR": str(jobs)},
                              capture_output=True, text=True, timeout=30)
        self.assertEqual(done.returncode, 4, done.stderr)
        self.assertIn("--slice=indemma-work.slice", calls.read_text())

    def test_while_the_user_plays_work_runs_lower(self):
        """FIX.827: a game running (GODOT_SLOT_PLAYER=1 stands for one) puts the command at PLAYER_NICE (never below NICE);
        else at NICE."""
        own = os.nice(0)
        self.limit(1)
        for env, want in (({"GODOT_SLOT_PLAYER": "0", "NICE": "3"}, 3), ({"GODOT_SLOT_PLAYER": "1", "NICE": "3", "PLAYER_NICE": "12"}, 12),
                          ({"GODOT_SLOT_PLAYER": "1", "NICE": "14", "PLAYER_NICE": "12"}, 14)):
            run = self.start("sh", "-c", "nice", **env)
            out, err = run.communicate(timeout=30)
            self.assertEqual(int(out.strip()), min(19, own + want), f"{env}: {err}")

    def test_no_niceness_is_written_into_the_tools(self):
        """Nice comes from machine.conf (NICE, PLAYER_NICE), never a number in the slot or job tools."""
        for name in ("tools/godot_slot.sh", "tools/job.sh", "tools/lib/machine.sh"):
            text = (ROOT / name).read_text()
            self.assertNotRegex(text, r"nice -n [0-9]", name)

    def test_no_more_at_once_than_the_limit(self):
        self.limit(2)
        script = f'''echo "$1 start $(date +%s.%N)" >> "{self.log}"
            for _ in $(seq 200); do [ "$(grep -c " start " "{self.log}")" -ge 2 ] && break; sleep 0.02; done
            sleep 0.12; echo "$1 end $(date +%s.%N)" >> "{self.log}"'''
        runs = [self.start("sh", "-c", script, "sh", f"r{i}", GODOT_SLOTS="8") for i in range(5)]
        self.finish(*runs)
        events = self.events()
        most = 0
        for (name, what), at in events.items():
            if what == "start":
                most = max(most, sum(1 for i in range(5) if events[(f"r{i}", "start")] <= at < events[(f"r{i}", "end")]))
        self.assertEqual(most, 2)

    def test_lower_limit_takes_effect_on_waiters(self):
        self.limit(1)
        release = self.root / "release"
        holder = self.held("holder", release)
        self.until_logged("holder", "start")
        waiter = self.marked("waiter", 0.05)
        self.until_waiting(1)
        self.limit(2)
        self.finish(waiter)
        release.touch()
        self.finish(holder)
        events = self.events()
        self.assertLess(events[("waiter", "start")], events[("holder", "end")])

    def granted(self):
        lines = (self.slots / "runs.log").read_text().splitlines()
        return sorted(int(re.search(r" granted=(\d+) ", line).group(1)) for line in lines)

    def test_stagger(self):
        self.limit(3)
        runs = [self.marked(f"r{i}", 0.05, STAGGER="1") for i in range(3)]
        self.finish(*runs)
        self.assertEqual([run.returncode for run in runs], [0, 0, 0])
        granted = self.granted()
        self.assertEqual(len(granted), 3)
        self.assertGreaterEqual(granted[1] - granted[0], 1_000_000)
        self.assertGreaterEqual(granted[2] - granted[1], 1_000_000)

    def test_stagger_is_the_machines_setting_and_off_by_default(self):
        future = int(time.time() * 1_000_000) + 3_600_000_000
        (self.slots / "last-start").write_text(f"{future}\n")
        del self.env["STAGGER"]
        off = self.start("true", GODOT_SLOT_WAIT="0.2")
        self.finish(off)
        self.assertEqual(off.returncode, 0)
        (self.slots / "last-start").write_text(f"{future}\n")
        self.setting("STAGGER", 2)
        held = self.start("true", GODOT_SLOT_WAIT="0.2")
        self.finish(held)
        self.assertEqual(held.returncode, 75)
        self.assertIn("stagger", held.stderr.read())
        lowered = self.start("true", GODOT_SLOT_WAIT="0.2", STAGGER="0")
        self.finish(lowered)
        self.assertEqual(lowered.returncode, 0)

    def test_exclusive_waits_for_all_and_keeps_others_out(self):
        self.limit(2)
        release = self.log.with_name("release")
        first = self.held("first", release)
        self.until_logged("first", "start")
        whole = self.marked("whole", 0.15, "--exclusive")
        self.until_queued(whole)
        later = self.marked("later", 0.05)
        self.until_queued(later)
        release.touch()
        self.finish(first, whole, later)
        events = self.events()
        self.assertGreaterEqual(events[("whole", "start")], events[("first", "end")])
        self.assertGreaterEqual(events[("later", "start")], events[("whole", "end")])
        self.assertIn("exclusive=1", (self.slots / "runs.log").read_text())

    def test_exclusive_from_inside_a_slot_does_not_wait_for_itself(self):
        self.limit(1)
        outer = self.start("sh", "-c", f'"{HELPER}" --exclusive sh -c \'echo "inner slot $GODOT_SLOT_HELD"\'')
        self.finish(outer, within=10)
        self.assertEqual(outer.returncode, 0)
        self.assertIn("inner slot 0", outer.stdout.read())

    def test_a_nested_exclusive_waiter_releases_new_slots_when_a_gate_refuses(self):
        self.limit(2)
        meminfo = self.root / "nested-memory"
        meminfo.write_text("MemAvailable: 0 kB\n")
        outer = self.start("sh", "-c", 'GODOT_SLOT_MEM_GB=1 GODOT_SLOT_MEMINFO="$1" "$2" --exclusive true',
                           "nested", str(meminfo), HELPER)
        deadline = time.time() + 10
        while time.time() < deadline:
            records = list((self.root / "run-records").glob("*.json"))
            if any(json.loads(path.read_text()).get("for") == "memory" for path in records):
                break
            time.sleep(0.02)
        else:
            self.fail("nested exclusive never reported waiting for memory")
        busy = 0
        with (self.slots / "start.lock").open("a") as start_lock:
            fcntl.flock(start_lock, fcntl.LOCK_EX)
            for path in self.slots.glob("slot.*"):
                with path.open("a") as slot:
                    try:
                        fcntl.flock(slot, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    except BlockingIOError:
                        busy += 1
        meminfo.write_text("MemAvailable: 2097152 kB\n")
        self.finish(outer, within=10)
        self.assertEqual(busy, 1, "only the outer caller owns a slot while the nested waiter is refused")
        self.assertEqual(outer.returncode, 0, outer.stderr.read())

    def test_an_unrelated_locked_slot_does_not_make_a_stale_environment_nested(self):
        self.limit(1)
        release = self.release_file()
        holder = self.held("unrelated", release)
        self.until_logged("unrelated", "start")
        for flags in (("--exclusive",), ()):
            stale = self.start(*flags, "true", GODOT_SLOT_WAIT="0.3", GODOT_SLOT_HELD="0")
            self.finish(stale, within=10)
            self.assertEqual(stale.returncode, 75, stale.stderr.read())
        release.touch()
        self.finish(holder)
        following = self.start("true", GODOT_SLOT_HELD="0")
        self.finish(following)
        self.assertEqual(following.returncode, 0, following.stderr.read())

    def test_a_nested_exclusive_uses_ancestor_locks_and_ignores_unrelated_claims(self):
        self.limit(2)
        release = self.release_file()
        holder = self.held("unrelated", release)
        self.until_logged("unrelated", "start")
        code = ('import os, subprocess, sys; '
                'os.environ["GODOT_SLOT_HELD"] += " 0 9"; '
                'sys.exit(subprocess.run([sys.argv[1], "--exclusive", "sh", "-c", "echo $GODOT_SLOT_HELD"]).returncode)')
        outer = self.start(sys.executable, "-c", code, HELPER)
        self.finish(outer, within=10)
        self.assertEqual(outer.returncode, 0, outer.stderr.read())
        slots = outer.stdout.read().split()
        self.assertIn("1", slots)
        self.assertNotIn("0", slots)
        self.assertNotIn("9", slots)
        release.touch()
        self.finish(holder)

    def test_wrapped_slot_taking_command_is_told_to_run_directly(self):
        self.limit(1)
        command = self.bin / "slot-taking-tests"
        command.write_text('#!/bin/sh\nexec "$@"\n')
        command.chmod(0o755)
        outer = self.start("slot-taking-tests", HELPER, "true", GODOT_SLOT_WAIT="2")
        self.finish(outer, within=10)
        self.assertEqual(outer.returncode, 2)
        self.assertIn("run slot-taking-tests directly", outer.stderr.read())
        runs = (self.slots / "runs.log").read_text().splitlines()
        self.assertEqual(len(runs), 1)
        following = self.start("true")
        self.finish(following, within=10)
        self.assertEqual(following.returncode, 0)

    def test_stale_charge_and_package_markers_leave_the_queue_moving(self):
        self.limit(2)
        meminfo = self.root / "meminfo"
        meminfo.write_text("MemTotal: 16777216 kB\nMemAvailable: 16777216 kB\n")
        engine = self.bin / "stub-godot"
        engine.write_text('#!/bin/sh\necho started\n')
        engine.chmod(0o755)
        gone = subprocess.Popen(["true"])
        self.addCleanup(gone.wait)
        os.waitid(os.P_PID, gone.pid, os.WEXITED | os.WNOWAIT)
        stat = Path(f"/proc/{gone.pid}/stat").read_text()
        identity = f"{gone.pid} {stat.rsplit(') ', 1)[1].split()[19]}"
        package = self.slots / "package"
        busy_charge = self.slots / "charge.0"
        free_charge = self.slots / "charge.3"

        with (self.slots / "slot.0").open("a") as legacy_holder:
            fcntl.flock(legacy_holder, fcntl.LOCK_EX)
            for marker in ("", f"{identity} ended-package\n"):
                with self.subTest(marker=marker):
                    package.write_text(marker)
                    busy_charge.write_text(f"{identity} 1000\n")
                    free_charge.write_text(f"{identity} 1000\n")
                    run = self.start(str(engine), GODOT_SLOT_GB="4", GODOT_SLOT_MEMINFO=str(meminfo),
                                     GODOT_SLOT_WAIT="2", PLAYER_RESERVE_GB="0")
                    self.finish(run, within=10)
                    self.assertEqual(run.returncode, 0, run.stderr.read())
                    self.assertEqual(run.stdout.read().strip(), "started")
                    for record in (busy_charge, free_charge):
                        self.assertFalse(record.exists(), record.name)
                    self.assertEqual(self.waiting(), [])

    def test_a_yielding_waiter_lets_later_ones_go_first(self):
        self.limit(1)
        release = self.root / "release"
        holder = self.held("holder", release)
        self.until_logged("holder", "start")
        background = self.marked("background", 0.05, GODOT_SLOT_YIELD="1")
        deadline = time.time() + 10
        while not list((self.slots / "queue").glob("y*")):
            self.assertLess(time.time(), deadline, "yielding waiter never queued")
            time.sleep(0.02)
        self.assertEqual(self.waiting(), [], "a yielding ticket must not be one the others count")
        later = [self.marked(f"later{i}", 0.08) for i in range(2)]
        self.until_waiting(2)
        release.touch()
        self.finish(holder, background, *later)
        order = [line.split()[0] for line in self.log.read_text().splitlines() if " start " in line]
        self.assertEqual(order[0], "holder")
        self.assertEqual(order[-1], "background")
        self.assertEqual([p.name for p in (self.slots / "queue").iterdir()], [])

    def test_two_yielding_waiters_keep_their_order(self):
        self.limit(1)
        release = self.root / "release"
        holder = self.held("holder", release)
        self.until_logged("holder", "start")
        first = self.marked("first", 0.05, GODOT_SLOT_YIELD="1")
        deadline = time.time() + 10
        while len(list((self.slots / "queue").glob("y*"))) < 1:
            self.assertLess(time.time(), deadline)
            time.sleep(0.02)
        second = self.marked("second", 0.05, GODOT_SLOT_YIELD="1")
        while len(list((self.slots / "queue").glob("y*"))) < 2:
            self.assertLess(time.time(), deadline)
            time.sleep(0.02)
        release.touch()
        self.finish(holder, first, second)
        order = [line.split()[0] for line in self.log.read_text().splitlines() if " start " in line]
        self.assertEqual(order, ["holder", "first", "second"])

    def test_dead_waiters_ticket_does_not_block(self):
        self.limit(1)
        gone = subprocess.Popen(["true"])
        gone.wait()
        queue = self.slots / "queue"
        queue.mkdir(exist_ok=True)
        (queue / f"{1:016d}{gone.pid:08d}").write_text(f"{gone.pid} 12345\n")
        # A live process under a ticket another process wrote (the pid given out again): its start time differs.
        (queue / f"{2:016d}{os.getpid():08d}").write_text(f"{os.getpid()} 1\n")
        began = time.time()
        run = self.start("true")
        self.finish(run, within=10)
        self.assertEqual(run.returncode, 0)
        self.assertLess(time.time() - began, 5)
        self.assertEqual(self.waiting(), [])

    def test_hot_board_sensor_waits_then_releases(self):
        self.limit(2)
        self.zone(0, "x86_pkg_temp", 72000)
        self.zone(1, "SEN3", 75000)
        run = self.marked("run")
        self.until_waiting_for(run, "the machine to cool down")
        self.assertFalse(self.log.exists(), "started although SEN3 was over 70")
        self.zone(1, "SEN3", 55000)
        self.finish(run, within=10)
        self.assertEqual(run.returncode, 0)
        self.assertTrue(self.log.exists())

    def test_hot_cpu_waits_and_gives_up_waiting_when_nothing_runs(self):
        self.limit(2)
        self.zone(0, "x86_pkg_temp", 91000)
        self.zone(1, "SEN1", 40000)
        began = time.time()
        run = self.marked("run", 0.0, GODOT_SLOT_HOT_WAIT="0.4")
        self.finish(run, within=10)
        self.assertGreaterEqual(time.time() - began, 0.3)
        self.assertEqual(run.returncode, 0)
        self.assertIn("starting anyway", run.stderr.read())

    def test_hot_wait_does_not_run_out_while_a_godot_runs(self):
        self.limit(2)
        release = self.release_file("hot-release")
        holder = self.held("holder", release)
        self.until_logged("holder", "start")
        self.zone(0, "SEN2", 78000)
        run = self.marked("run", 0.0, GODOT_SLOT_HOT_WAIT="0.4")
        self.until_waiting_for(run, "the machine to cool down")
        time.sleep(0.5)
        release.touch()
        self.finish(holder, run)
        events = self.events()
        self.assertGreaterEqual(events[("run", "start")], events[("holder", "end")] + 0.3)

    def test_no_readable_zone_is_no_gate(self):
        (self.thermal / "thermal_zone0").mkdir()
        run = self.start("true")
        self.finish(run, within=10)
        self.assertEqual(run.returncode, 0)

    def test_old_style_holder_is_respected(self):
        """The older script holds flock on slot.N itself, and knows no queue: its slots count."""
        self.limit(2)
        self.slots.joinpath("queue").mkdir(exist_ok=True)
        holders = [subprocess.Popen(["flock", str(self.slots / f"slot.{i}"), "sleep", "0.4"],
                                    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) for i in (0, 3)]
        self.until_locked(self.slots / "slot.0")
        self.until_locked(self.slots / "slot.3")
        began = time.time()
        run = self.marked("run")
        self.finish(run)
        for holder in holders:
            holder.wait()
        self.assertGreaterEqual(time.time() - began, 0.25)
        self.assertEqual(run.returncode, 0)

    def test_old_style_holder_leaves_the_other_slot(self):
        self.limit(2)
        holder = subprocess.Popen(["flock", str(self.slots / "slot.0"), "sleep", "10"],
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        self.started.append(holder)
        self.until_locked(self.slots / "slot.0")
        began = time.time()
        run = self.marked("run")
        self.finish(run)
        self.assertLess(time.time() - began, 5)
        holder.kill()
        holder.wait()

    def test_headless_gpu_run_starts_no_godot_without_a_slot(self):
        script = str(Path(HELPER).parent / "headless_gpu_run.sh")
        env = {k: v for k, v in self.env.items() if k != "GODOT_SLOT_HELD"}
        bare = subprocess.run([script, "--out=/nonexistent"], env=env, capture_output=True, text=True)
        self.assertEqual(bare.returncode, 75, bare.stderr)
        self.assertIn("no slot held: run through tools/godot_slot.sh", bare.stderr)
        # Through the helper the slot is held: it gets on to its own checks (here: no --method, exit 2), not exit 75.
        held = subprocess.run([HELPER, script, "--out=/nonexistent"], env=env, capture_output=True, text=True)
        self.assertEqual(held.returncode, 2, held.stderr)
        self.assertIn("--method", held.stderr)

    def test_performance_profile_means_one(self):
        self.limit(3)
        self.profile.write_text("performance\n")
        out = subprocess.run([HELPER, "--limit"], env=self.env, capture_output=True, text=True)
        self.assertEqual(out.stdout.strip(), "1")
        runs = [self.marked(f"r{i}", 0.15) for i in range(2)]
        self.finish(*runs)
        events = self.events()
        first, second = sorted(("r0", "r1"), key=lambda n: events[(n, "start")])
        self.assertGreaterEqual(events[(second, "start")], events[(first, "end")])
        self.assertIn("performance", runs[0].stderr.read())

    def test_exit_codes_and_the_runs_log(self):
        self.limit(1)
        run = self.start("sh", "-c", "exit 7")
        self.finish(run)
        self.assertEqual(run.returncode, 7)
        cut = self.start("sleep", "5", GODOT_SLOT_TIMEOUT="0.2")
        self.finish(cut)
        self.assertEqual(cut.returncode, 124)
        release = self.root / "release"
        holder = self.held("holder", release)
        self.until_logged("holder", "start")
        never = self.start("true", "--headless", "--script", "tests/some_smoke.gd", GODOT_SLOT_WAIT="0.2")
        self.finish(never)
        release.touch()
        self.finish(holder)
        self.assertEqual(never.returncode, 75)
        lines = (self.slots / "runs.log").read_text().splitlines()
        self.assertEqual(len(lines), 4)
        self.assertRegex(lines[0], r"^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d waited=[\d.]+ ran=[\d.]+ code=7 peak=\d+ granted=\d+ wt=\S+ sha=\S+ cmd=sh -c exit_7$")
        self.assertIn("code=124", lines[1])
        self.assertRegex(lines[2], r"ran=- code=75 .* granted=- .* cmd=tests/some_smoke.gd$")

    def signal_running_command(self, number, *flags):
        pids = self.root / "child-pids"
        pids.unlink(missing_ok=True)
        body = 'setsid sleep 10 & child=$!; printf "%s %s\\n" "$$" "$child" > "$1"; wait "$child"'
        timeout = "20" if number == signal.SIGTERM else "0"
        run = self.start(*flags, "sh", "-c", body, "child", str(pids), reset_interrupt=True,
                         GODOT_SLOT_TIMEOUT=timeout, GODOT_SLOT_TIMEOUT_MAX="0")
        deadline = time.time() + 10
        while time.time() < deadline:
            if pids.exists() and len(pids.read_text().split()) == 2:
                break
            time.sleep(0.02)
        else:
            self.fail("command never wrote its child PID")
        children = [int(pid) for pid in pids.read_text().split()]

        def running(pid):
            try:
                return Path(f"/proc/{pid}/stat").read_text().rsplit(") ", 1)[1][0] not in "ZX"
            except FileNotFoundError:
                return False

        try:
            deadline = time.time() + 5
            while os.getsid(children[-1]) != children[-1]:
                self.assertLess(time.time(), deadline, "the descendant never started its separate session")
                time.sleep(0.02)
            run.send_signal(number)
            self.finish(run, within=10)
            deadline = time.time() + 3
            while time.time() < deadline and any(running(pid) for pid in children):
                time.sleep(0.02)
            self.assertFalse(any(running(pid) for pid in children), "the signalled wrapper left commands running")
            self.assertEqual(run.returncode, 128 + number)
            self.assertEqual(list((self.root / "run-records").glob(f"{run.pid}-*.json")), [])
            self.assertEqual(list((self.slots / "queue").glob(f".peak.{run.pid}")), [])
            return run
        finally:
            for pid in children:
                if running(pid):
                    os.kill(pid, signal.SIGKILL)

    def test_a_signalled_slot_stops_its_command_and_cleans_the_run(self):
        self.limit(1)
        unrelated = subprocess.Popen(["sleep", "40"], start_new_session=True)
        self.started.append(unrelated)
        for number in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
            with self.subTest(signal=number):
                self.signal_running_command(number)
                self.assertIsNone(unrelated.poll(), "the slot supervisor stopped an unrelated process")
                self.assertIn(f"code={128 + number}", (self.slots / "runs.log").read_text().splitlines()[-1])
                following = self.start("true")
                self.finish(following)
                self.assertEqual(following.returncode, 0)

    def test_a_signalled_package_stops_its_command_and_cleans_the_mark(self):
        for number in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
            with self.subTest(signal=number):
                self.signal_running_command(number, "--package=pkg")
                self.assertFalse((self.slots / "package").exists())
                self.assertEqual(self.status().returncode, 1)
                following = self.start("--package=next", "true")
                self.finish(following)
                self.assertEqual(following.returncode, 0)

    def test_an_interrupted_package_waiter_leaves_the_live_package_alone(self):
        first = self.package_up()
        record = (self.slots / "package").read_text()
        waiting = self.start("--package=next", "true")
        self.until_waiting_for(waiting, "package pkg")
        waiting.terminate()
        self.finish(waiting, within=10)
        self.assertEqual(waiting.returncode, 143)
        self.assertIsNone(first.poll())
        self.assertEqual((self.slots / "package").read_text(), record)
        self.assertEqual(list((self.root / "run-records").glob(f"{waiting.pid}-*.json")), [])
        first.terminate()
        self.finish(first, within=10)

    def test_supervised_commands_keep_the_callers_input(self):
        for flags in ((), ("--package=pkg",)):
            run = subprocess.run([HELPER, *flags, "cat"], env=self.env, cwd=self.root, input="input to command\n",
                                 text=True, capture_output=True, timeout=10)
            self.assertEqual((run.returncode, run.stdout), (0, "input to command\n"), run.stderr)

    @unittest.skipUnless(shutil.which("choom"), "no choom (util-linux) here")
    def test_the_runs_log_holds_the_most_memory_the_command_took(self):
        """PERF.51 slot rule B: peak= is the largest resident set of the command's processes, in MB."""
        grow = "import time; b = bytearray(200 * 1024 * 1024); b[::4096] = b'x' * len(b[::4096]); time.sleep(0.2)"
        job = self.start("sh", "-c", f'python3 -c "{grow}"; exit 3')
        self.finish(job)
        self.assertEqual(job.returncode, 3)
        line = (self.slots / "runs.log").read_text().splitlines()[-1]
        peak = int(re.search(r" peak=(\d+) ", line).group(1))
        self.assertGreaterEqual(peak, 200, line)
        self.assertLess(peak, 400, line)
        self.assertEqual([p.name for p in (self.slots / "queue").iterdir() if p.name.startswith(".peak")], [])

    def peaks(self, **mb):
        (self.slots / "peaks.json").write_text(json.dumps({f"tests/{k}.gd": [v] for k, v in mb.items()}))

    def run_together(self, prefix, script, n, *, fits):
        meminfo = self.root / "meminfo"
        meminfo.write_text("MemTotal:       31457280 kB\nMemAvailable:   31457280 kB\n")
        env = {"GODOT_SLOT_MEMINFO": str(meminfo), "GODOT_SLOT_GB": "8"}
        release = self.release_file(f"{prefix}-release")
        jobs = []
        for i in range(n):
            name = f"{prefix}{i}"
            body = (f'echo "{name} start $(date +%s.%N)" >> "{self.log}"; '
                    f'while [ -d "{self.root}" ] && [ ! -e "{release}" ]; do sleep 0.02; done; '
                    f'echo "{name} end $(date +%s.%N)" >> "{self.log}"')
            jobs.append(self.start("sh", "-c", body, "_", "--headless", "--script", f"tests/{script}.gd", **env))
            if fits or i < n - 1:
                self.until_logged(name, "start")
            else:
                self.until_waiting_for(jobs[-1], "memory")
        release.touch()
        self.finish(*jobs)
        e = self.events()
        starts = sorted(e[(f"{prefix}{i}", "start")] for i in range(n))
        first_end = min(e[(f"{prefix}{i}", "end")] for i in range(n))
        return starts[-1] < first_end

    def queue_behind_a_holder(self, **env):
        """While the user plays a 10 GB holder runs; a 13 GB command and then a 1 GB one queue behind it, with room for the small one only."""
        meminfo = self.root / "meminfo"
        meminfo.write_text("MemTotal:       31457280 kB\nMemAvailable:   31457280 kB\n")
        self.limit(6)
        self.peaks(holder=9000, big=12600, small=800)
        env = {"GODOT_SLOT_MEMINFO": str(meminfo), "GODOT_SLOT_GB": "10", "GODOT_SLOT_PLAYER": "1", **env}
        release = self.release_file("holder-release")

        def run(name, seconds):
            body = f'echo "{name} start $(date +%s.%N)" >> "{self.log}"; sleep {seconds}; echo "{name} end $(date +%s.%N)" >> "{self.log}"'
            return self.start("sh", "-c", body, "_", "--headless", "--script", f"tests/{name}.gd", **env)

        holder = self.start("sh", "-c", f'echo "holder start $(date +%s.%N)" >> "{self.log}"; while [ -d "{self.root}" ] && [ ! -e "{release}" ]; do sleep 0.02; done; echo "holder end $(date +%s.%N)" >> "{self.log}"',
                            "_", "--headless", "--script", "tests/holder.gd", **env)
        self.until_logged("holder", "start")
        big = run("big", 0.05)
        self.until_big_mark()
        small = run("small", 0.05)
        if env.get("GODOT_SLOT_PASS_S") == "0":
            self.until_waiting_for(small, "a slot, 1 ahead")
        else:
            self.until_logged("small", "end")
        release.touch()
        self.finish(holder, big, small)
        return self.events()

    def test_a_waiter_that_fits_starts_past_one_the_memory_rule_refuses(self):
        got = self.queue_behind_a_holder()
        self.assertLess(got[("small", "start")], got[("holder", "end")], "the small command waited behind the refused one")
        self.assertGreaterEqual(got[("big", "start")], got[("holder", "end")], "the big command started into memory it had no room in")

    def test_a_refused_waiter_holds_the_line_again_once_it_was_passed_long_enough(self):
        got = self.queue_behind_a_holder(GODOT_SLOT_PASS_S="0")
        self.assertGreaterEqual(got[("small", "start")], got[("big", "start")], "the small command passed a waiter that holds the line")

    def test_each_command_is_charged_its_measured_peak_within_the_budget(self):
        self.limit(6)
        self.peaks(small=2000, big=10000)
        self.assertTrue(self.run_together("small", "small", 4, fits=True), "four measured 2 GB commands fit the 24 GB budget at once")
        self.assertFalse(self.run_together("big", "big", 3, fits=False), "three of 11.5 GB each would pass the 24 GB budget")
        self.assertFalse(self.run_together("new", "never_measured", 4, fits=False), "a command never measured counts GODOT_SLOT_GB")

    def memory(self, available_gb, **env):
        meminfo = self.root / "meminfo"
        fresh = self.root / "meminfo.new"
        fresh.write_text(f"MemTotal:       31457280 kB\nMemAvailable:   {int(available_gb * 1048576)} kB\n")
        fresh.rename(meminfo)
        return {"GODOT_SLOT_MEMINFO": str(meminfo), "GODOT_SLOT_GB": "4.5", "GODOT_SLOT_PLAYER": "1", **env}

    def keyed(self, name, seconds=0.0, **env):
        return self.marked(name, seconds, GODOT_SLOT_KEY=f"tests/{name.rstrip('0123456789')}.gd", **env)

    def test_into_an_empty_slot_a_command_waits_for_its_measured_peak(self):
        self.limit(1)
        self.peaks(big=8143)
        env = self.memory(12)
        run = self.keyed("big", **env)
        self.until_starved(run)
        time.sleep(0.2)
        self.assertFalse(self.log.exists(), "a 9.2 GB charge started into 4 GB beside the player's 8")
        self.memory(18)
        self.finish(run)
        self.assertIn(("big", "end"), self.events(), "a charge over the one slot's 4.5 GB starts once it fits")

    def game(self, runs):
        """Whether the user's game runs now, as every waiter sees it at its next look."""
        fresh = self.root / "game.new"
        fresh.write_text(f"{int(runs)}\n")
        fresh.rename(self.root / "game")
        return {"GODOT_SLOT_PLAYER": str(self.root / "game")}

    def test_with_no_game_running_nothing_is_kept_for_it(self):
        self.limit(1)
        self.peaks(big=8143)
        run = self.keyed("big", GODOT_SLOT_WAIT="5", **{**self.memory(9.5), **self.game(False)})
        _, said = run.communicate(timeout=20)
        self.assertEqual(run.returncode, 0, said)

    def test_a_game_started_while_a_test_waits_holds_it_and_its_end_lets_it_start(self):
        self.limit(1)
        self.peaks(big=8143)
        run = self.keyed("big", **{**self.memory(5), **self.game(False)})
        self.until_starved(run)
        self.game(True)
        self.memory(12)
        time.sleep(0.2)
        self.assertFalse(self.log.exists(), "a 9.2 GB charge started into 4 GB beside the running game's 8")
        self.game(False)
        self.finish(run, within=10)
        self.assertIn(("big", "end"), self.events())

    def test_a_game_started_while_a_test_runs_lets_it_end_and_holds_the_next(self):
        self.limit(2)
        self.peaks(big=3000, next=3000)
        env = {**self.memory(8), **self.game(False)}
        release = self.release_file("big-release")
        running = self.held("big", release, GODOT_SLOT_KEY="tests/big.gd", **env)
        self.until_logged("big", "start")
        self.game(True)
        following = self.keyed("next", **env)
        release.touch()
        self.finish(running)
        self.assertEqual(running.returncode, 0)
        self.until_starved(following)
        self.assertNotIn(("next", "start"), self.events(), "a 3.4 GB charge started into the running game's 8 GB")
        self.game(False)
        self.finish(following, within=10)
        self.assertEqual(following.returncode, 0)

    def test_a_charge_refused_only_for_the_running_game_waits_for_its_end(self):
        self.limit(1)
        self.peaks(big=21000)
        run = self.keyed("big", **{**self.memory(29), **self.game(True)})
        self.until_starved(run)
        time.sleep(0.15)
        self.assertIsNone(run.poll(), "23.6 GB of 30 fit once the game has ended")
        self.game(False)
        self.finish(run, within=10)
        self.assertEqual(run.returncode, 0)

    def test_the_game_is_found_among_the_processes(self):
        self.limit(1)
        self.peaks(big=8143)
        engine = self.bin / "Godot_v4.7.2-fake"
        engine.write_text("#!/bin/sh\nsleep 60\n")
        engine.chmod(0o755)
        other = subprocess.run(["bash", "-c", f'source "{ROOT}/tools/lib/machine.sh"; player_playing'],
                               env={**self.env, "GODOT_SLOT_PLAYER": ""}).returncode == 0
        game = subprocess.Popen([str(engine)], env=self.env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        self.started.append(game)
        run = self.keyed("big", **{**self.memory(12), "GODOT_SLOT_PLAYER": ""})
        self.until_starved(run)
        game.kill()
        if not other:
            self.finish(run, within=10)
            self.assertEqual(run.returncode, 0, "the killed game, not yet reaped, still counts")

    def test_a_command_too_big_for_the_machine_stops_at_once_and_names_the_peak(self):
        self.limit(1)
        self.peaks(big=8000)
        (self.slots / "peaks-failed.json").write_text(json.dumps({"tests/big.gd": [29500, 2]}))
        env = self.memory(30)
        for left in (1, 0):
            run = self.keyed("big", **env)
            _, said = run.communicate(timeout=10)
            self.assertEqual(run.returncode, 75, said)
            self.assertIn("can never offer 30.3 GB", said)
            self.assertIn("29500 MB in a failed run", said)
            self.assertIn(f"{left} more tries", said)
        self.assertFalse(self.log.exists())
        self.assertRegex((self.slots / "runs.log").read_text().splitlines()[-1], r"ran=- code=75 .* cmd=tests/big.gd$")
        self.finish(self.keyed("big", **env))
        self.assertIn(("big", "end"), self.events(), "the failed run's charge has fallen to the passed run's")

    def refusal(self, since=0, **env):
        done = subprocess.run([HELPER, f"--refusal={since}"], cwd=self.root, env={**self.env, **env}, capture_output=True, text=True)
        return done.returncode, done.stdout

    def test_each_75_leaves_its_reason_and_the_worktrees_largest_is_said(self):
        self.limit(1)
        self.assertEqual(self.refusal(), (1, ""))
        self.peaks(small=8000, big=9000)
        for name in ("big", "small"):
            run = self.keyed(name, **{**self.memory(5), "GODOT_SLOT_PLAYER": "0"}, GODOT_SLOT_WAIT="0")
            _, said = run.communicate(timeout=10)
            self.assertEqual(run.returncode, 75, said)
        code, said = self.refusal()
        self.assertEqual(code, 0)
        key, _, reason = said.strip().partition("\t")
        self.assertEqual(key, "tests/big.gd")
        self.assertIn("5.0 GB available", reason)
        self.assertIn("under this 9.3 GB", reason)
        self.assertEqual(self.refusal(int(time.time()) + 60), (1, ""))
        log = self.slots / "refused.log"
        log.write_text(log.read_text().replace("\t9.3\t", "\t1.0\t"))
        self.assertTrue(self.refusal()[1].startswith("tests/small.gd\t"))
        other = subprocess.run([HELPER, "--refusal=0"], env=self.env, cwd="/", capture_output=True, text=True)
        self.assertEqual((other.returncode, other.stdout), (1, ""), "another folder's refusals are not this one's")

    def test_room_is_asked_of_the_real_rule_and_takes_nothing(self):
        self.limit(1)
        self.peaks(big=9000, held=4000, never=40000)
        env = {**self.memory(12), "GODOT_SLOT_PLAYER": "0"}
        room = lambda key, **more: subprocess.run([HELPER, f"--room=tests/{key}.gd"], cwd=self.root, env={**self.env, **env, **more},
                                                  capture_output=True, text=True)
        self.assertEqual(room("big").returncode, 0)
        never = room("never")
        self.assertEqual(never.returncode, 3, never.stdout + never.stderr)
        self.assertIn("can never offer", never.stdout)
        release = self.root / "held-release"
        holder = self.held("held", release, GODOT_SLOT_KEY="tests/held.gd", **env)
        self.until_logged("held", "start")
        self.assertEqual(room("big").returncode, 0, "the slots' own command ends")
        self.memory(5)
        low = room("big")
        self.assertEqual(low.returncode, 1, low.stdout + low.stderr)
        self.assertIn("5.0 GB available", low.stdout)
        self.assertEqual(room("small", GODOT_SLOT_GB="1", GODOT_SLOT_MEM_GB="6").returncode, 1, "the floor holds for a small job")
        self.assertEqual(room("small", GODOT_SLOT_GB="1").returncode, 0)
        self.assertEqual(self.waiting(), [])
        release.touch()
        self.finish(holder)
        self.assertEqual(len((self.slots / "runs.log").read_text().splitlines()), 1)
        self.assertFalse((self.slots / "refused.log").exists())

    def test_the_refusals_kept_are_the_last_fifty(self):
        log = self.slots / "refused.log"
        log.write_text("".join(f"{n}\t/w\t1\tk\twhy\n" for n in range(60)))
        self.limit(1)
        release = self.root / "release"
        holder = self.held("holder", release)
        self.until_logged("holder", "start")
        self.finish(self.start("true", GODOT_SLOT_WAIT="0"))
        release.touch()
        self.finish(holder)
        kept = log.read_text().splitlines()
        self.assertEqual(len(kept), 50)
        self.assertEqual(kept[0].split("\t")[0], "11")
        self.assertIn("no slot for 0 s", kept[-1])

    def test_a_failed_run_above_its_charge_raises_the_next(self):
        self.limit(1)
        self.peaks(leak=50)
        grow = "b = bytearray(200 * 1024 * 1024); b[::4096] = b'x' * len(b[::4096]); raise SystemExit(1)"
        self.finish(self.start("python3", "-c", grow, GODOT_SLOT_KEY="tests/leak.gd", **self.memory(30)))
        peak, tries = json.loads((self.slots / "peaks-failed.json").read_text())["tests/leak.gd"]
        self.assertGreaterEqual(peak, 200)
        self.assertEqual(tries, 5)
        self.assertEqual(json.loads((self.slots / "peaks.json").read_text()), {"tests/leak.gd": [50]})

    def test_a_small_command_passes_while_nothing_runs(self):
        self.limit(1)
        self.peaks(big=11000, small=800)
        env = self.memory(12, GODOT_SLOT_PASS_S="1")
        big = self.keyed("big", **env)
        self.until_starved(big)
        time.sleep(1.2)
        small = self.keyed("small", **env)
        self.finish(small, within=10)
        self.assertNotIn(("big", "start"), self.events())
        self.memory(30)
        self.finish(big)
        self.assertIn(("big", "end"), self.events())

    def starved_big(self, **env):
        self.peaks(big=11000, small=800, holder=8500)
        env = {**self.memory(12), **env}
        big = self.keyed("big", **env)
        self.until_starved(big)
        return big

    def test_an_exclusive_command_and_those_behind_it_run_past_one_refused_for_memory_no_slot_holds(self):
        self.limit(1)
        big = self.starved_big()
        importer = self.marked("importer", 0.15, "--exclusive", **self.memory(12))
        self.until_logged("importer", "start")
        small = self.keyed("small", **self.memory(12))
        self.finish(importer, small, within=15)
        self.assertEqual((importer.returncode, small.returncode), (0, 0))
        self.assertNotIn(("big", "start"), self.events())
        self.memory(30)
        self.finish(big)
        self.assertEqual(big.returncode, 0)

    def test_a_yielding_command_runs_past_one_refused_for_memory_no_slot_holds(self):
        self.limit(1)
        self.starved_big()
        small = self.keyed("small", GODOT_SLOT_YIELD="1", **self.memory(12))
        self.finish(small, within=15)
        self.assertNotIn(("big", "start"), self.events())

    def test_a_packages_job_refused_for_memory_no_slot_holds_stops_nobody(self):
        self.limit(4)
        package = self.package_up()
        inside = {"GODOT_SLOT_PACKAGE": str(package.pid)}
        big = self.starved_big(**inside)
        outside = self.keyed("small1", **self.memory(12))
        self.finish(outside, within=15)
        own = self.keyed("small2", **self.memory(12), **inside)
        self.finish(own, within=15)
        self.assertEqual((outside.returncode, own.returncode), (0, 0))
        self.assertNotIn(("big", "start"), self.events())
        self.memory(30)
        self.finish(big)
        self.assertEqual(big.returncode, 0)
        package.kill()

    def test_a_packages_job_goes_first_where_a_slot_holds_the_memory(self):
        self.limit(4)
        self.peaks(big=11000, small=800, holder=8500)
        package = self.package_up()
        env = self.memory(22, GODOT_SLOT_GB="10")
        release = self.root / "holder-release"
        holder = self.held("holder", release, GODOT_SLOT_KEY="tests/holder.gd", BAKE_LOCK_HELD="1", **env)
        self.until_logged("holder", "start")
        big = self.keyed("big", GODOT_SLOT_PACKAGE=str(package.pid), **env)
        deadline = time.time() + 10
        while not list((self.slots / "queue").glob("p*")):
            self.assertLess(time.time(), deadline, "the package's job never queued")
            time.sleep(0.02)
        outside = self.keyed("small", **env)
        self.until_queued(outside)
        release.touch()
        self.finish(holder, big, outside)
        got = self.events()
        self.assertGreaterEqual(got[("big", "start")], got[("holder", "end")])
        self.assertGreaterEqual(got[("small", "start")], got[("big", "start")])
        package.kill()

    def test_a_packages_job_gives_up_soon_on_memory_no_slot_holds_and_says_why(self):
        self.limit(4)
        self.peaks(big=11000)
        package = self.package_up()
        big = self.keyed("big", GODOT_SLOT_PACKAGE=str(package.pid), GODOT_SLOT_PACKAGE_MEM_WAIT="1", **self.memory(12))
        _, said = big.communicate(timeout=20)
        self.assertEqual(big.returncode, 75, said)
        for part in ("NO MEMORY: package pkg's job was not started", "12.0 GB available less 8 kept for the player", "11000 MB"):
            self.assertIn(part, said)
        self.assertIn("NO MEMORY", (self.slots / "runs.log").read_text())
        self.assertIn("NO MEMORY", self.notices())
        self.assertFalse(self.log.exists())
        package.kill()

    def test_a_memory_rule_that_cannot_run_starts_one_command_and_says_so_to_the_next(self):
        self.limit(2)
        fake = self.bin / "python3"
        fake.write_text(f'#!/bin/sh\ncase " $* " in *" admit "*) exit 1 ;; esac\nexec "{sys.executable}" "$@"\n')
        fake.chmod(0o755)
        env = self.memory(30)
        release = self.root / "holder-release"
        holder = self.held("holder", release, GODOT_SLOT_KEY="tests/holder.gd", **env)
        self.until_logged("holder", "start")
        beside = self.keyed("small", GODOT_SLOT_WAIT="0.2", **env)
        _, said = beside.communicate(timeout=20)
        self.assertEqual(beside.returncode, 75, said)
        self.assertIn("slot_charge.py gave no answer", said)
        release.touch()
        self.finish(holder)

    def test_small_commands_that_keep_the_slots_busy_do_not_pass_for_ever(self):
        self.limit(2)
        self.peaks(big=11800, small=8000)
        env = self.memory(30, GODOT_SLOT_GB="10", GODOT_SLOT_PASS_S="2")
        r0, r1, r2 = (self.release_file(f"small{n}-release") for n in range(3))
        small0 = self.held("small0", r0, GODOT_SLOT_KEY="tests/small.gd", **env)
        self.until_logged("small0", "start")
        small1 = self.held("small1", r1, GODOT_SLOT_KEY="tests/small.gd", **env)
        self.until_logged("small1", "start")
        big = self.keyed("big", 0.0, **env)
        self.until_queued(big)
        r0.touch()
        self.finish(small0, within=20)
        since = self.until_big_mark()
        small2 = self.held("small2", r2, GODOT_SLOT_KEY="tests/small.gd", **env)
        self.until_logged("small2", "start")
        wait = since + 2.1 - time.time()
        if wait > 0:
            time.sleep(wait)
        small3 = self.keyed("small3", 0.0, **env)
        self.until_queued(small3)
        r1.touch()
        r2.touch()
        self.finish(small1, small2, big, small3, within=20)
        got = self.events()
        self.assertLess(got[("small2", "start")], got[("big", "start")], "no small command passed at first")
        self.assertGreater(got[("small3", "start")], got[("big", "start")], "the big command started only after every small one")

    def test_a_passed_run_keeps_its_peak_and_a_failed_one_does_not(self):
        self.limit(2)
        self.finish(self.start("sh", "-c", "exit 0", "_", "--script", "tests/passed.gd"),
                    self.start("sh", "-c", "exit 1", "_", "--script", "tests/failed.gd"))
        record = json.loads((self.slots / "peaks.json").read_text())
        self.assertIn("tests/passed.gd", record)
        self.assertNotIn("tests/failed.gd", record)

    def test_the_load_gate_is_a_machine_key_and_zero_turns_it_off(self):
        """PERF.51 slot rule A: GODOT_SLOT_LOAD comes from machine.conf (the environment beats it); 0 is no gate."""
        env = {k: v for k, v in self.env.items() if k != "GODOT_SLOT_LOAD"}
        self.setting("GODOT_SLOT_LOAD", "0.0001")
        held = subprocess.run([HELPER, "sh", "-c", "true"], env={**env, "GODOT_SLOT_WAIT": "0.2"}, capture_output=True, text=True)
        self.assertEqual(held.returncode, 75, held.stderr)
        self.assertIn("the load is over 0.0001", held.stderr)
        self.setting("GODOT_SLOT_LOAD", "0")
        free = subprocess.run([HELPER, "sh", "-c", "true"], env={**env, "GODOT_SLOT_WAIT": "5"}, capture_output=True, text=True)
        self.assertEqual(free.returncode, 0, free.stderr)

    def test_the_package_reserve_is_a_machine_key(self):
        """PERF.51 slot rule C: GODOT_SLOT_PACKAGE_RESERVE=1 in machine.conf leaves three of four slots beside a package."""
        self.limit(4)
        self.setting("GODOT_SLOT_PACKAGE_RESERVE", "1")
        package = self.package_up()
        release = self.release_file("reserve-release")
        light = [self.held(f"light{n}", release) for n in range(3)]
        for n in range(3):
            self.until_logged(f"light{n}", "start")
        light.append(self.marked("light3", 0.0))
        self.until_waiting_for(light[3], "package pkg")
        self.assertNotIn(("light3", "start"), self.events(), "the fourth waits: one slot stays for the package")
        release.touch()
        self.finish(*light, within=20)
        e = self.events()
        starts = sorted(e[(f"light{n}", "start")] for n in range(4))
        ends = sorted(e[(f"light{n}", "end")] for n in range(4))
        self.assertLess(starts[2], ends[0], "three fit beside the package")
        self.assertGreaterEqual(starts[3], ends[0] - 0.05, "the fourth waits: one slot stays for the package")
        package.kill()

    def test_the_oom_killer_takes_a_slots_job_first(self):
        """2026-12-01 OOM: a slot's command and its children carry a raised oom_score_adj, so the kernel kills a Godot,
        not the desktop; GODOT_SLOT_OOM_ADJ sets it, 0 leaves the inherited one."""
        self.limit(1)
        own = int(Path("/proc/self/oom_score_adj").read_text())
        for env, want in (({}, max(own, 500)), ({"GODOT_SLOT_OOM_ADJ": "700"}, max(own, 700)), ({"GODOT_SLOT_OOM_ADJ": "0"}, own)):
            run = self.start("sh", "-c", "sh -c 'cat /proc/self/oom_score_adj'", **env)
            out, _ = run.communicate(timeout=30)
            self.assertEqual(int(out.strip()), want, env)

    def test_a_light_jobs_timeout_is_capped_unless_package_or_uncapped(self):
        self.limit(2)
        for requested in ("100", "0"):
            capped = self.start("sleep", "5", GODOT_SLOT_TIMEOUT=requested, GODOT_SLOT_TIMEOUT_MAX="0.2")
            self.finish(capped)
            self.assertEqual(capped.returncode, 124, requested)
        free = self.start("sleep", "0.4", GODOT_SLOT_TIMEOUT="100", GODOT_SLOT_TIMEOUT_MAX="0.2", GODOT_SLOT_UNCAPPED="1")
        self.finish(free)
        self.assertEqual(free.returncode, 0)

    def test_an_exclusive_waiter_holds_no_slot_while_it_waits(self):
        self.limit(2)
        release = self.release_file("release")
        first = self.start("sh", "-c", f'echo "first start 0" >> "{self.log}"; while [ -d "{self.root}" ] && [ ! -e "{release}" ]; do sleep 0.02; done')
        deadline = time.time() + 10
        while not self.log.exists():
            self.assertLess(time.time(), deadline, "the first job never started")
            time.sleep(0.02)
        whole = self.marked("whole", 0.05, "--exclusive")
        self.until_waiting_for(whole, "all slots to be free")
        free = 0
        with (self.slots / "start.lock").open("a") as start_lock:
            fcntl.flock(start_lock, fcntl.LOCK_EX)
            for n in (0, 1):
                fd = os.open(self.slots / f"slot.{n}", os.O_RDWR | os.O_CREAT)
                try:
                    fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    free += 1
                except OSError:
                    pass
                finally:
                    os.close(fd)
        self.assertEqual(free, 1, "only the first job may hold a slot")
        release.touch()
        self.finish(first, whole)

    def package_up(self, **env):
        package = self.start("--package=pkg", "sleep", "40", **env)
        deadline = time.time() + 10
        while not (self.slots / "package").exists():
            self.assertLess(time.time(), deadline, "the package never wrote its mark")
            time.sleep(0.02)
        return package

    def test_the_bake_locks_holder_gets_a_slot_while_a_package_runs(self):
        """The deadlock of 2026-11-14: a preview held the bake lock and waited for a slot, the package waited for the lock."""
        self.limit(1)
        package = self.package_up()
        holder = self.marked("holder", 0.0, BAKE_LOCK_HELD="1")
        self.finish(holder, within=15)
        self.assertEqual(holder.returncode, 0)
        outsider = self.marked("outsider", 0.0, GODOT_SLOT_WAIT="0.2")
        self.finish(outsider, within=15)
        self.assertEqual(outsider.returncode, 75, "anyone else still waits for the package")
        package.kill()

    def test_an_outside_exclusive_waiter_holds_no_place_in_line_while_a_package_runs(self):
        """The deadlock of 2026-11-29: a fresh worktree's import (--exclusive) took the head of the queue while package s1129p ran;
        it waited for the package, a gate test (an outside job the package lets beside it) waited behind its ticket, and the
        package's land.sh waited in the landing queue behind that gate."""
        self.limit(4)
        release = self.release_file("pkg-release")
        package = self.start("--package=pkg", "sh", "-c", f'while [ -d "{self.root}" ] && [ ! -e "{release}" ]; do sleep 0.02; done')
        deadline = time.time() + 10
        while not (self.slots / "package").exists():
            self.assertLess(time.time(), deadline, "the package never wrote its mark")
            time.sleep(0.02)
        importer = self.marked("import", 0.0, "--exclusive", GODOT_SLOT_WAIT="60")
        self.until_waiting_for(importer, "package pkg")
        self.assertEqual(self.waiting(), [], "the --exclusive waiter keeps no ticket while the package runs")
        gate = self.marked("gate", 0.0, GODOT_SLOT_WAIT="10")
        self.finish(gate, within=15)
        self.assertEqual(gate.returncode, 0, "an outside job beside the package is not stuck behind the import")
        self.assertIsNone(importer.poll(), "the import still waits for the package")
        release.touch()
        self.finish(package, importer, within=40)
        self.assertEqual(importer.returncode, 0, "the import runs once the package has ended")

    def test_the_landing_queues_holder_gets_a_slot_while_a_package_runs(self):
        """The deadlock of 2026-11-16: a landing held the landing queue and waited for a slot, the package waited in the queue."""
        self.limit(1)
        package = self.package_up()
        holder = self.marked("holder", 0.0, LANDING_QUEUE_HELD="1")
        self.finish(holder, within=15)
        self.assertEqual(holder.returncode, 0)
        outsider = self.marked("outsider", 0.0, GODOT_SLOT_WAIT="0.2")
        self.finish(outsider, within=15)
        self.assertEqual(outsider.returncode, 75, "anyone else still waits for the package")
        package.kill()

    def test_a_light_job_runs_beside_a_package_within_the_reserve(self):
        """The user, 2026-11-17: sessions' tests do not wait for the whole bake; GODOT_SLOT_PACKAGE_RESERVE slots stay for it."""
        self.limit(4)
        package = self.package_up()
        release = self.release_file("beside-release")
        light = [self.held(f"light{n}", release) for n in range(2)]
        for n in range(2):
            self.until_logged(f"light{n}", "start")
        light.append(self.marked("light2", 0.0))
        self.until_waiting_for(light[2], "package pkg")
        release.touch()
        self.finish(*light, within=20)
        self.assertTrue(all(p.returncode == 0 for p in light))
        e = self.events()
        starts = sorted(e[(f"light{n}", "start")] for n in range(3))
        ends = sorted(e[(f"light{n}", "end")] for n in range(3))
        self.assertLess(starts[1], ends[0])
        self.assertGreaterEqual(starts[2], ends[0] - 0.05)
        package.kill()

    def test_beside_a_package_an_exclusive_job_and_a_small_limit_still_wait(self):
        self.limit(4)
        package = self.package_up()
        importer = self.marked("import", 0.0, "--exclusive", GODOT_SLOT_WAIT="0.2")
        self.finish(importer, within=15)
        self.assertEqual(importer.returncode, 75, "an outside --exclusive job waits for the package's end")
        self.limit(2)
        light = self.marked("light", 0.0, GODOT_SLOT_WAIT="0.2")
        self.finish(light, within=15)
        self.assertEqual(light.returncode, 75, "a limit of 2 keeps both slots for the package")
        package.kill()

    def test_user_checkout_exclusive_runs_at_package_step_boundary(self):
        self.limit(4)
        package = self.package_up()
        pkg_env = {"GODOT_SLOT_PACKAGE": str(package.pid)}
        release = self.root / "pkg1-release"
        pkg1 = self.held("pkg1", release, **pkg_env)
        self.until_logged("pkg1", "start")
        pkg2 = self.marked("pkg2", 0.08, "--exclusive", **pkg_env)
        deadline = time.time() + 10
        while not list((self.slots / "queue").glob(f"p*{pkg2.pid:08d}")):
            self.assertLess(time.time(), deadline, "pkg2 never queued")
            time.sleep(0.02)
        pkg3 = self.marked("pkg3", 0.08, "--exclusive", **pkg_env)
        deadline = time.time() + 10
        while not list((self.slots / "queue").glob(f"p*{pkg3.pid:08d}")):
            self.assertLess(time.time(), deadline, "pkg3 never queued")
            time.sleep(0.02)
        user_import = self.marked("user_import", 0.08, "--exclusive", cwd=str(self.board))
        while not list((self.slots / "queue").glob(f"u*{user_import.pid:08d}")):
            self.assertLess(time.time(), deadline, "user_import never queued")
            time.sleep(0.02)
        release.touch()
        self.finish(pkg1, user_import, pkg2, pkg3, within=20)
        self.assertEqual(user_import.returncode, 0, user_import.stderr.read())
        self.assertEqual(pkg2.returncode, 0, pkg2.stderr.read())
        self.assertEqual(pkg3.returncode, 0, pkg3.stderr.read())
        self.assertIsNone(package.poll(), "the package is still live when the user import finishes")
        e = self.events()
        self.assertGreaterEqual(e[("user_import", "start")], e[("pkg1", "end")] - 0.05)
        self.assertGreaterEqual(e[("pkg2", "start")], e[("user_import", "end")] - 0.05)
        self.assertGreaterEqual(e[("pkg3", "start")], e[("pkg2", "end")] - 0.05)
        package.kill()

    def test_worker_worktree_exclusive_still_waits_behind_package(self):
        subprocess.run(["git", "-C", str(self.board), "config", "user.email", "test@example.com"], check=True)
        subprocess.run(["git", "-C", str(self.board), "config", "user.name", "Test"], check=True)
        (self.board / "f").write_text("x\n")
        subprocess.run(["git", "-C", str(self.board), "add", "f"], check=True)
        subprocess.run(["git", "-C", str(self.board), "commit", "-q", "-m", "init"], check=True)
        wt = self.root / "wt"
        subprocess.run(["git", "-C", str(self.board), "worktree", "add", "-q", "-b", "w", str(wt)], check=True)
        self.limit(4)
        package = self.package_up()
        worker_import = self.marked("worker_import", 0.0, "--exclusive", cwd=str(wt), GODOT_SLOT_WAIT="0.2")
        self.finish(worker_import, within=15)
        self.assertEqual(worker_import.returncode, 75, "a worker worktree --exclusive job waits for the package's end")
        user_import = self.marked("user_import", 0.0, "--exclusive", cwd=str(self.board), GODOT_SLOT_WAIT="5")
        self.finish(user_import, within=15)
        self.assertEqual(user_import.returncode, 0, user_import.stderr.read())
        self.assertIsNone(package.poll())
        package.kill()

    def test_user_checkout_exclusive_drains_light_jobs_and_respects_memory_gate(self):
        self.limit(4)
        meminfo = self.root / "meminfo"
        meminfo.write_text("MemTotal:       31457280 kB\nMemAvailable:   1048576 kB\n")
        package = self.package_up()
        release = self.release_file("light1-release")
        light1 = self.held("light1", release)
        self.until_logged("light1", "start")
        user_import = self.marked("user_import", 0.08, "--exclusive", cwd=str(self.board),
                                  GODOT_SLOT_MEM_GB="4", GODOT_SLOT_MEMINFO=str(meminfo))
        deadline = time.time() + 10
        while not list((self.slots / "queue").glob(f"u*{user_import.pid:08d}")):
            self.assertLess(time.time(), deadline, "user_import never queued")
            time.sleep(0.02)
        light2 = self.marked("light2", 0.0)
        self.until_queued(light2)
        release.touch()
        self.finish(light1, within=15)
        self.until_waiting_for(user_import, "memory")
        self.assertIsNone(user_import.poll(), "user_import waits while MemAvailable is under GODOT_SLOT_MEM_GB")
        self.assertIsNone(light2.poll(), "light2 waits behind the queued user_import")
        self.assertNotIn(("user_import", "start"), self.events(), "user_import started while MemAvailable was under GODOT_SLOT_MEM_GB")
        meminfo.write_text("MemTotal:       31457280 kB\nMemAvailable:   16777216 kB\n")
        self.finish(user_import, light2, within=15)
        self.assertEqual(user_import.returncode, 0, user_import.stderr.read())
        self.assertEqual(light2.returncode, 0, light2.stderr.read())
        e = self.events()
        self.assertGreaterEqual(e[("user_import", "start")], e[("light1", "end")] - 0.05)
        self.assertGreaterEqual(e[("light2", "start")], e[("user_import", "end")] - 0.05)
        package.kill()

    def test_beside_a_package_a_light_job_yields_to_the_packages_waiter(self):
        self.limit(4)
        package = self.package_up()
        ticket = self.slots / "queue" / ("p%016d%08d" % (time.time_ns() // 1000, package.pid))
        ticket.write_text("%d %s\n" % (package.pid, subprocess.run(
            ["sh", "-c", "cut -d' ' -f22 /proc/%d/stat" % package.pid], capture_output=True, text=True).stdout.strip()))
        light = self.marked("light", 0.0, GODOT_SLOT_WAIT="0.2")
        self.finish(light, within=15)
        self.assertEqual(light.returncode, 75, "the package's own waiter goes first")
        ticket.unlink()
        package.kill()

    def test_package_wait_returns_when_the_package_is_gone_and_gives_up_in_time(self):
        release = self.release_file("pkg-release")
        package = self.start("--package=pkg", "sh", "-c", f'while [ -d "{self.root}" ] && [ ! -e "{release}" ]; do sleep 0.02; done')
        deadline = time.time() + 10
        while not (self.slots / "package").exists():
            self.assertLess(time.time(), deadline)
            time.sleep(0.02)
        short = self.start("--package-wait=0.2")
        _, error = short.communicate(timeout=20)
        self.assertEqual(short.returncode, 75, error)
        records = self.root / "run-records"
        self.assertEqual(list(records.glob(f"{short.pid}-*.json")), [])
        stopped = self.start("--package-wait=30")
        self.until_waiting_for(stopped, "package pkg")
        stopped.terminate()
        stopped.communicate(timeout=20)
        self.assertNotEqual(stopped.returncode, 0)
        self.assertEqual(list(records.glob(f"{stopped.pid}-*.json")), [])
        waited = self.start("--package-wait=30")
        self.until_waiting_for(waited, "package pkg")
        release.touch()
        _, waited_err = waited.communicate(timeout=40)
        self.assertEqual(waited.returncode, 0, waited_err)
        self.assertIn("waiting for its end", waited_err)
        self.assertEqual(list(records.glob(f"{waited.pid}-*.json")), [])
        self.finish(package)
        idle = subprocess.run([HELPER, "--package-wait"], env=self.env, capture_output=True, text=True, timeout=20)
        self.assertEqual(idle.returncode, 0)

    def notices(self):
        events = [json.loads(line) for path in self.board.glob("events/*/*.jsonl") for line in path.read_text().splitlines()]
        return " ".join(e["text"] for e in events if e.get("to") == "coordinator" and e["topic"] == "slots")

    def test_a_waiting_package_stops_a_hung_light_job(self):
        self.limit(1)
        job = self.start("sleep", "40", GODOT_SLOT_TIMEOUT="3000", GODOT_SLOT_TIMEOUT_MAX="100000")
        self.until_locked(self.slots / "slot.0")
        time.sleep(2.1)
        package = self.package_up()
        mine = self.marked("pkgjob", 0.0, GODOT_SLOT_PACKAGE=str(package.pid), GODOT_SLOT_TIMEOUT_MAX="1")
        self.finish(job, mine, within=40)
        self.assertNotEqual(job.returncode, 0)
        self.assertEqual(mine.returncode, 0)
        self.assertIn("HANG: stopped", self.notices())
        self.assertIn("for package pkg", self.notices())
        self.assertIn("HANG: stopped", (self.slots / "runs.log").read_text())
        package.kill()

    def test_a_waiting_package_targets_the_command_and_not_its_older_lease_heartbeat(self):
        self.limit(1)
        boot = Path("/proc/sys/kernel/random/boot_id").read_text().strip()
        (self.slots / "machine-lease.json").write_text(json.dumps({"package": "pkg", "who": "fixture", "why": "test",
                                                                  "since": time.time(), "boot": boot}))
        job = self.marked("hung", 40, MACHINE_LEASE="pkg", GODOT_SLOT_TIMEOUT_MAX="100000")
        self.until_logged("hung", "start")
        time.sleep(2.1)
        package = self.package_up()
        mine = self.marked("pkgjob", 0, GODOT_SLOT_PACKAGE=str(package.pid), GODOT_SLOT_TIMEOUT_MAX="1", GODOT_SLOT_WAIT="5")
        self.finish(job, mine, within=10)
        self.assertEqual(job.returncode, 143, job.stderr.read())
        self.assertEqual(mine.returncode, 0, mine.stderr.read())
        package.terminate()
        self.finish(package, within=10)

    def test_a_waiting_package_leaves_a_young_light_job_alone(self):
        self.limit(1)
        release = self.release_file("young-release")
        job = self.held("young", release)
        self.until_logged("young", "start")
        package = self.package_up()
        mine = self.marked("pkgjob", 0.0, GODOT_SLOT_PACKAGE=str(package.pid))
        self.until_waiting_for(mine, "a slot")
        release.touch()
        self.finish(job, mine)
        self.assertEqual(job.returncode, 0)
        self.assertNotIn("HANG", self.notices())
        self.assertGreaterEqual(self.events()[("pkgjob", "start")], self.events()[("young", "end")])
        package.kill()

    def test_a_waiting_package_counts_a_jobs_running_time_not_its_wait(self):
        """2026-12-04: the stopper read the helper's age, so a job that waited 3501.7 s and ran 36.9 s was stopped as
        "running 3537 s" the moment it got its slot. The age is the command's, since it got its slot."""
        self.limit(1)
        meminfo = self.root / "meminfo"
        meminfo.write_text("MemTotal: 104857600 kB\nMemAvailable: 0 kB\n")
        release = self.release_file("waited-release")
        job = self.held("waited", release, GODOT_SLOT_MEM_GB="1", GODOT_SLOT_MEMINFO=str(meminfo))
        time.sleep(2.3)
        meminfo.write_text("MemTotal: 104857600 kB\nMemAvailable: 104857600 kB\n")
        self.until_logged("waited", "start")
        package = self.package_up()
        mine = self.marked("pkgjob", 0.0, GODOT_SLOT_PACKAGE=str(package.pid), GODOT_SLOT_TIMEOUT_MAX="2")
        self.until_waiting_for(mine, "a slot")
        release.touch()
        self.finish(job, mine, within=40)
        self.assertEqual(job.returncode, 0, job.stderr.read())
        self.assertEqual(mine.returncode, 0)
        self.assertNotIn("HANG", self.notices())
        package.kill()

    def test_a_waiting_package_stops_an_exclusive_waiter_that_holds_slots(self):
        self.limit(1)
        fake = self.bin / "godot_slot.sh"
        fake.write_text('#!/usr/bin/env bash\nexec 9>> "$2"; flock -n 9; read -r -t 40\n')
        fake.chmod(0o755)
        holder = subprocess.Popen([str(fake), "--exclusive", str(self.slots / "slot.0")], env=self.env, stdin=subprocess.PIPE,
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        self.addCleanup(holder.stdin.close)
        self.started.append(holder)
        self.until_locked(self.slots / "slot.0")
        package = self.package_up()
        mine = self.marked("pkgjob", 0.0, GODOT_SLOT_PACKAGE=str(package.pid))
        self.finish(mine, holder, within=40)
        self.assertIn("an --exclusive waiter holding slots", self.notices())
        package.kill()

    @unittest.skipUnless(shutil.which("taskset"), "no taskset")
    def test_cores(self):
        show = "grep Cpus_allowed_list /proc/self/status"
        allowed = sorted(os.sched_getaffinity(0))
        one = self.start("sh", "-c", show, GODOT_SLOT_CPUS=str(allowed[-1]))
        self.finish(one)
        self.assertEqual(one.stdout.read().split()[-1], str(allowed[-1]))
        everything = subprocess.run(["sh", "-c", show], capture_output=True, text=True).stdout.split()[-1]
        # Not headless: every core, whatever the machine's cores are; and headless with `all`.
        for command, env in ((("sh", "-c", show), {}), (("sh", "-c", show, "x", "--headless"), {"GODOT_SLOT_CPUS": "all"})):
            run = self.start(*command, **env)
            self.finish(run)
            self.assertEqual(run.stdout.read().split()[-1], everything)


LIB = ROOT / "tools" / "lib" / "machine.sh"
CONF = """# a comment
GODOT_SLOTS = 5
NICE='7'
STAGGER="3"
GATE_JOBS=4
BAKE_JOBS=2
DEV_MODE=1
SCRATCH=/x/y
GODOT_BIN=/opt/godot
ROLE=integrator
SCREEN=bogus
"""


AGENT_KEYS = ("INDEMMA_AGENT", "INDEMMA_HARNESS", "INDEMMA_SESSION_NAME", "INDEMMA_SESSION_ID", "INDEMMA_TICKET", "CLAUDECODE",
              "CODEX_THREAD_ID", "CODEX_SANDBOX", "ANTIGRAVITY_CLI_ALIAS", "ANTIGRAVITY_EDITOR_APP_ROOT")


class MachineLib(unittest.TestCase):
    """tools/lib/machine.sh, the helpers the gate scripts share (AGT.7): a fixture machine.conf, made-up processes."""
    KEYS = tuple(re.search(r"for machine_key in (GODOT_SLOTS [A-Z_ ]+); do", (ROOT / "tools/machine.sh").read_text()).group(1).split())

    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="machine-lib-test-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.conf = self.tmp / "machine.conf"
        self.conf.write_text(CONF)
        self.env = {k: v for k, v in os.environ.items() if k not in (*self.KEYS, *AGENT_KEYS, "TMPDIR")}
        self.env.update(MUME_MACHINE_CONF=str(self.conf), INDEMMA_TICKET="FIX.7")
        self.procs = []

    def tearDown(self):
        for p in self.procs:
            try:
                os.killpg(p.pid, signal.SIGKILL)
            except (ProcessLookupError, PermissionError):
                p.kill()
            p.wait()

    def sh(self, snippet, **extra):
        return subprocess.run(["bash", "-c", f'source "{LIB}"; {snippet}'], env={**self.env, **extra},
                              capture_output=True, text=True, check=True).stdout.strip()

    def spawn(self, name):
        script = self.tmp / name
        script.write_text("#!/bin/sh\nsleep 60\n")
        script.chmod(0o755)
        process = subprocess.Popen([str(script)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        self.procs.append(process)
        deadline = time.time() + 5
        while time.time() < deadline and Path(f"/proc/{process.pid}/comm").read_text().strip() != name[:15]:
            time.sleep(0.02)
        return process

    def test_player_playing_is_a_godot_neither_headless_nor_a_slots(self):
        """FIX.827: the user's game is a Godot that is not headless, runs no --script and has no GODOT_SLOT_HELD."""
        self.assertEqual(self.sh("player_playing && echo yes || echo no", GODOT_SLOT_PLAYER="1"), "yes")
        self.assertEqual(self.sh("player_playing && echo yes || echo no", GODOT_SLOT_PLAYER="0"), "no")
        for args, env, want in ((["--headless"], {}, "no"), (["--script", "x.gd"], {}, "no"), ([], {"GODOT_SLOT_HELD": "1"}, "no"), ([], {}, "yes")):
            script = self.tmp / "Godot_v4.7.2-fake"
            script.write_text("#!/bin/sh\nsleep 60\n")
            script.chmod(0o755)
            process = subprocess.Popen([str(script), *args], env={**self.env, **env}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
            self.procs.append(process)
            deadline = time.time() + 5
            while time.time() < deadline and Path(f"/proc/{process.pid}/comm").read_text().strip() != "Godot_v4.7.2-fa":
                time.sleep(0.02)
            got = self.sh("player_playing && echo yes || echo no")
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except (ProcessLookupError, PermissionError):
                process.kill()
            process.wait()
            self.procs.remove(process)
            # Another Godot of this machine (a real game) would say yes on its own: only a "no" that says yes here is wrong.
            if want == "yes":
                self.assertEqual(got, "yes", args)
            elif not self.sh("player_playing && echo yes || echo no").startswith("yes"):
                self.assertEqual(got, "no", (args, env))

    def test_conf_get_reads_the_fixture(self):
        self.assertEqual(self.sh("conf_get GODOT_SLOTS"), "5")
        self.assertEqual(self.sh("conf_get NICE"), "7")
        self.assertEqual(self.sh("conf_get STAGGER"), "3")
        self.assertEqual(self.sh("conf_get NOSUCH"), "")

    def test_machine_export_resolves_every_key_with_its_default(self):
        exported = dict(line.split("=", 1) for line in self.sh("machine_export").splitlines())
        self.assertEqual(sorted(exported), sorted(self.KEYS))
        self.assertEqual((exported["GODOT_SLOTS"], exported["NICE"], exported["STAGGER"], exported["GATE_JOBS"]), ("5", "7", "3", "4"))
        self.assertEqual((exported["PYTHON_JOBS"], exported["BAKE_WORKERS"], exported["SCRATCH"], exported["GODOT_BIN"]),
                         ("6", "", f"/x/y/manual/{ROOT.name}/FIX.7", "/opt/godot"))
        agent = dict(line.split("=", 1) for line in self.sh("machine_export", INDEMMA_AGENT="tester",
                                                            INDEMMA_SESSION_NAME="one").splitlines())
        self.assertEqual(agent, {**exported, "SCRATCH": "/x/y/tester/one/FIX.7"}, "an agent session changes the scratch folder only")
        # role and screen facts (AGT.3): a valid value is read, an invalid one falls back to the safe default
        self.assertEqual((exported["ROLE"], exported["SCREEN"], exported["CAPTURES"], exported["TEST_HOST"]), ("integrator", "ask", "ask", ""))
        self.conf.write_text("")
        exported = dict(line.split("=", 1) for line in self.sh("machine_export").splitlines())
        self.assertEqual(exported["ROLE"], "worker")
        self.assertEqual((exported["GODOT_SLOTS"], exported["STAGGER"], exported["NICE"]), ("2", "0", "0"))
        self.assertTrue(exported["GODOT_BIN"].endswith("Godot_v4.7.2-stable_linux.x86_64"))
        # The environment beats the file, except GODOT_SLOTS, which it may only lower per caller (godot_slot.sh).
        self.conf.write_text(CONF)
        got = dict(line.split("=", 1) for line in self.sh("machine_export", NICE="19", GODOT_SLOTS="1").splitlines())
        self.assertEqual((got["NICE"], got["GODOT_SLOTS"]), ("19", "5"))
        self.assertEqual(self.sh("engine_path", GODOT_BIN="/elsewhere/godot"), "/elsewhere/godot")

    def test_store_paths_and_machine_show_agree_with_the_export(self):
        sys.path.insert(0, str(ROOT))
        from bake.shared import paths as store_paths
        exported = dict(line.split("=", 1) for line in self.sh("machine_export").splitlines())
        old = dict(os.environ)
        try:
            for key in (*self.KEYS, *AGENT_KEYS, "TMPDIR", "MUME_MACHINE_CONF"):
                os.environ.pop(key, None)
            os.environ.update(MUME_MACHINE_CONF=str(self.conf), INDEMMA_TICKET="FIX.7")
            for key, value in exported.items():
                self.assertEqual(store_paths.machine(key) or "", value, key)
            show = subprocess.run([str(ROOT / "tools/machine.sh"), "--show"], env=self.env, capture_output=True, text=True).stdout
        finally:
            os.environ.clear()
            os.environ.update(old)
        shown = {line.split()[0]: line.split()[1] for line in show.splitlines()[1:]}
        for key, value in exported.items():
            if value:
                self.assertEqual(shown[key], value, key)

    def test_proc_start_survives_a_comm_with_a_space_and_a_parenthesis(self):
        process = self.spawn("we ird) x")
        stat = Path(f"/proc/{process.pid}/stat").read_text()
        self.assertIn(")", stat.split(" ", 2)[1] + stat.rsplit(")", 1)[0])
        expected = stat.rsplit(") ", 1)[1].split()[19]
        self.assertEqual(self.sh(f"proc_start {process.pid}"), expected)
        self.assertEqual(self.sh(f"proc_parent {process.pid}"), str(os.getpid()))
        self.assertEqual(self.sh("proc_start 999999999"), "")

    def test_godot_count_counts_godot_processes_and_not_the_slot_helper(self):
        before = int(self.sh("godot_count"))
        self.spawn("Godot_fake")
        self.spawn("godot_slot.sh")
        self.assertEqual(int(self.sh("godot_count")), before + 1)
        self.assertEqual(self.sh("godot_young 100 && echo young || echo old"), "young")   # the fake Godot is seconds old

    def test_hottest_zone_and_power_profile(self):
        for index, (kind, milli) in enumerate((("x86_pkg_temp", 61000), ("SEN3", 72500), ("acpitz", 40000))):
            zone = self.tmp / "thermal" / f"thermal_zone{index}"
            zone.mkdir(parents=True)
            (zone / "type").write_text(kind + "\n")
            (zone / "temp").write_text(f"{milli}\n")
        self.assertEqual(self.sh(f'hottest_zone "{self.tmp}/thermal"'), "SEN3 72500")
        self.assertEqual(self.sh(f'hottest_zone "{self.tmp}/none"'), "")
        fake = self.tmp / "bin"
        fake.mkdir()
        (fake / "powerprofilesctl").write_text("#!/bin/sh\necho performance\n")
        (fake / "powerprofilesctl").chmod(0o755)
        self.assertEqual(self.sh("power_profile", PATH=f"{fake}:{self.env['PATH']}"), "performance")


class GpuRunStopsItsGodot(unittest.TestCase):
    """FIX.985: tools/headless_gpu_run.sh starts Godot in a session of its own (setsid); when godot_slot.sh's timeout
    stops the runner, the Godot it started must end with it, or it runs on outside any slot."""

    def test_a_stopped_runner_takes_its_godot_with_it(self):
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            project = root / "project"
            project.mkdir()
            (project / "project.godot").write_text('config/name="stub"\n')
            pidfile = root / "godot.pid"
            godot = root / "godot"
            godot.write_text(f'#!/usr/bin/env bash\necho $$ > "{pidfile}"\nexec sleep 60\n')
            godot.chmod(0o755)
            device = root / "device"
            device.write_text("")
            env = {**os.environ, "GODOT_SLOT_HELD": "1", "DISPLAY": ":0"}
            runner = subprocess.Popen(
                [str(Path(HELPER).parent / "headless_gpu_run.sh"), f"--out={root / 'out'}", "--method=forward_plus",
                 "--display=window", f"--godot={godot}", f"--project={project}", f"--render-node={device}",
                 f"--vk-icd={device}", f"--egl-vendor={device}", "--timeout=60"],
                env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            deadline = time.time() + 20
            while not (pidfile.exists() and pidfile.read_text().strip()) and time.time() < deadline:
                time.sleep(0.1)
            pid = int(pidfile.read_text())
            runner.terminate()
            runner.wait(timeout=20)
            deadline = time.time() + 10
            while Path(f"/proc/{pid}").exists() and time.time() < deadline:
                time.sleep(0.1)
            self.assertFalse(Path(f"/proc/{pid}").exists(), "the Godot outlived its stopped runner")


def load_tests(loader, standard_tests, pattern):
    return ParallelSuite(
        standard_tests,
        sequential_classes=(MachineLib, GpuRunStopsItsGodot),
        sequential_methods=GodotSlot._SEQUENTIAL,
        max_workers=4,
    )


if __name__ == "__main__":
    unittest.main()
