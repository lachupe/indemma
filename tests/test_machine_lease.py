"""The machine lease (BAKE.189): one package has the test machine from the start of its bake until it has landed.

    python3 -m unittest tests.test_machine_lease
"""
# guards: tools/machine_lease.py tools/lib/machine.sh tools/preview_bake.sh tools/godot_slot.sh tools/py_tests.sh tools/package_locks.sh tools/land_package.sh tools/land.sh tools/landing_queue.py run.sh
import concurrent.futures
import fcntl
import io
import json
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from contextlib import redirect_stderr, redirect_stdout, suppress
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

from tests import test_land_queue
from tests.test_land_queue import git

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import machine_lease as lease_mod  # noqa: E402
import package_status as package_status_mod  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DROPPED = ("GIT_", "GODOT", "MUME", "INDEMMA", "MACHINE_LEASE", "LAND_", "BAKE_", "LANDING_", "NICE", "SCRATCH", "STAGGER", "PYTHON_JOBS", "PY_TEST", "JOBS_DIR")
COPIED = ("run.sh", "tools/machine_lease.py", "tools/godot_slot.sh", "tools/py_tests.sh", "tools/package_locks.sh", "tools/python_test_timeout.py", "tools/machine.sh",
          "tools/package_status.py", "tools/store_paths.py", "tools/lib/machine.sh", "tools/lib/peak_rss.py", "tools/lib/job.sh", "tools/preview_bake.sh", "tools/lib/tool_user.sh", "tools/part_cache.py",
          "tools/test_cache.py", "bake/__init__.py", "bake/shared/__init__.py", "bake/shared/paths.py", "bake/shared/slot_charge.py", "bake/shared/code_ran.py")


_LEASE_LOCK = threading.Lock()


def wait_until(predicate, timeout=30.0, what="condition"):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if predicate():
            return
        time.sleep(0.02)
    raise AssertionError(f"timed out waiting for {what}")


class Scratch(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls._template_dir = Path(tempfile.mkdtemp(prefix="machine-lease-tpl-"))
        cls._template_repo = cls._template_dir / "main"
        for name in (*COPIED, *(str(path.relative_to(ROOT)) for path in (ROOT / "tools").glob("status*.py"))):
            (cls._template_repo / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / name, cls._template_repo / name)
        git(cls._template_dir, "init", "-q", "-b", "main", str(cls._template_repo))

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls._template_dir, ignore_errors=True)

    def setUp(self):
        self.tmp = Path(self.enterContext(tempfile.TemporaryDirectory(prefix="machine-lease-test-")))
        self.repo = self.tmp / "main"
        shutil.copytree(self._template_repo, self.repo)
        (self.tmp / "zones").mkdir()
        (self.tmp / "boot").write_text("first\n")
        self.record = self.tmp / "storage/machine-lease.json"
        self.slots = self.repo / ".git/godot-slots"
        self.slots.mkdir()
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(DROPPED)}
        self.env.update(MUME_MACHINE_CONF=str(self.tmp / "machine.conf"), SCRATCH=str(self.tmp), TMPDIR=str(self.tmp), GODOT_SLOT_LOAD="0", GODOT_SLOT_MEM_GB="0",
                        GODOT_SLOT_GB="0", GODOT_SLOT_POLL="0.02", GODOT_SLOT_WAIT="20", GODOT_SLOT_THERMAL_DIR=str(self.tmp / "zones"), GODOT_SLOT_PLAYER="0",
                        GODOT_SLOT_PRESSURE=str(self.tmp / "none"), WORK_SLICE="0", MACHINE_LEASE_POLL="0.03", MACHINE_LEASE_BOOT=str(self.tmp / "boot"),
                        INDEMMA_SESSION_NAME="Coordinator", INDEMMA_SESSION_ID="c1", GIT_CEILING_DIRECTORIES=str(self.tmp))

    def run_in(self, *command, cwd=None, **env):
        return subprocess.run(command, cwd=cwd or self.repo, env={**self.env, **env}, capture_output=True, text=True, timeout=60)

    def start(self, *command, **env):
        process = subprocess.Popen(command, cwd=self.repo, env={**self.env, **env}, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True)
        def stop():
            if process.poll() is None:
                with suppress(ProcessLookupError):
                    os.killpg(process.pid, signal.SIGKILL)
                process.wait(timeout=5)
            for stream in (process.stdout, process.stderr):
                if stream:
                    stream.close()
        self.addCleanup(stop)
        return process

    def lease(self, *args, **env):
        out, err = io.StringIO(), io.StringIO()
        code = 0
        with _LEASE_LOCK:
            old_env = dict(os.environ)
            old_argv = sys.argv
            old_cwd = os.getcwd()
            try:
                os.chdir(self.repo)
                os.environ.clear()
                os.environ.update(self.env, MUME_STORAGE=str(self.tmp / "storage"), **env)
                sys.argv = ["tools/machine_lease.py", *args]
                with mock.patch.object(package_status_mod, "slots_dir", return_value=str(self.slots)), redirect_stdout(out), redirect_stderr(err):
                    try:
                        code = lease_mod.main()
                    except SystemExit as exc:
                        code = exc.code if isinstance(exc.code, int) else 1
            finally:
                os.chdir(old_cwd)
                sys.argv = old_argv
                os.environ.clear()
                os.environ.update(old_env)
        return SimpleNamespace(returncode=code, stdout=out.getvalue(), stderr=err.getvalue())

    def slot(self, *command, **env):
        return self.run_in("tools/godot_slot.sh", *command, **env)

    def idle(self, minutes):
        then = time.time() - minutes * 60
        os.utime(self.record, (then, then))

    def age(self):
        return time.time() - self.record.stat().st_mtime

    def assert_works(self):
        for minutes in (20, 31):
            self.idle(minutes)
            wait_until(lambda: self.age() < 30, 10, "a sign of work while the command runs")

    def assert_kept_while_it_runs(self):
        self.assert_works()
        self.assertEqual(self.lease("take", "other").returncode, 1)
        self.assertEqual(self.slot("true").returncode, 75)

    def assert_left_alone(self):
        self.idle(31)
        time.sleep(0.15)
        self.assertGreater(self.age(), 30 * 60)
        self.assert_free()

    def held_command(self):
        return ("sh", "-c", f"touch {self.tmp}/on; for i in $(seq 1000); do [ ! -e {self.tmp}/end ] || exit 0; sleep 0.02; done")

    def assert_free(self):
        self.assertEqual(self.lease("check").returncode, 0)
        self.assertEqual(self.slot("true").returncode, 0)


class TheLease(Scratch):
    def test_it_lies_in_the_storage_names_its_holder_and_ends_with_its_release(self):
        self.assertEqual(self.lease("take", "wide").returncode, 0)
        self.assertEqual(json.loads(self.record.read_text())["package"], "wide")
        self.assertIn("held for package wide (Coordinator, from its bake to its landing)", self.lease("show").stdout)
        self.lease("release", "other")
        self.assertTrue(self.record.exists())
        self.assertEqual(self.lease("take", "other").returncode, 1)
        self.lease("release", "wide")
        self.assert_free()

    def test_it_ends_30_minutes_after_the_last_sign_of_work(self):
        self.lease("take", "wide")
        self.idle(29)
        self.assertEqual(self.lease("check").returncode, 75)
        self.assertEqual(self.lease("check", MACHINE_LEASE="wide").returncode, 0)
        self.assertLess(time.time() - self.record.stat().st_mtime, 30)
        self.idle(31)
        self.assert_free()
        self.assertEqual(self.lease("check", MACHINE_LEASE="wide").returncode, 0)
        self.assert_free()
        self.assertEqual(self.lease("take", "other").returncode, 0)

    def test_a_running_package_keeps_it_however_long_its_bake_and_the_30_minutes_run_from_its_end(self):
        self.lease("take", "wide")
        package = self.start("tools/godot_slot.sh", "--package=wide", "sh", "-c", f"until [ -e {self.tmp}/end ]; do sleep 0.05; done; exit 1")
        wait_until(lambda: (self.slots / "package").exists(), what="the package is live")
        self.idle(300)
        self.assertEqual(self.lease("check").returncode, 75)
        (self.tmp / "end").touch()
        self.assertEqual(package.wait(timeout=20), 1)
        self.assertEqual(self.lease("check").returncode, 75)
        self.idle(31)
        self.assert_free()

    def test_a_package_of_another_name_does_not_keep_it(self):
        self.lease("take", "wide")
        self.start("tools/godot_slot.sh", "--package=other", "sleep", "4")
        wait_until(lambda: (self.slots / "package").exists(), what="the package is live")
        self.idle(31)
        self.assertEqual(self.lease("check").returncode, 0)

    def test_two_takers_at_once_one_has_it(self):
        for _ in range(8):
            takers = {name: self.start(sys.executable, "tools/machine_lease.py", "take", name) for name in ("wide", "other", "third")}
            codes = {name: taker.wait(timeout=30) for name, taker in takers.items()}
            self.assertEqual(sorted(codes.values()), [0, 1, 1])
            holder = json.loads(self.record.read_text())["package"]
            self.assertEqual(codes[holder], 0)
            self.lease("release", holder)

    def test_a_reboot_ends_it_and_the_resume_has_it_again(self):
        self.lease("take", "wide")
        (self.tmp / "boot").write_text("second\n")
        self.assert_free()
        self.assertEqual(self.lease("renew", "wide").returncode, 0)
        self.assertEqual(self.lease("holds", "wide").returncode, 0)

    def test_a_record_that_cannot_be_read_blocks_nobody_and_is_said_once(self):
        self.record.parent.mkdir()
        for index, body in enumerate(("", "{", "[]", "{}", '{"package": "wide", "who": "", "why": "", "since": "soon", "boot": "first"}')):
            self.record.write_text(body)
            probe = self.slot if index == 0 else self.lease
            arg = "true" if index == 0 else "check"
            first, second = probe(arg), probe(arg)
            self.assertEqual((first.returncode, second.returncode), (0, 0), body + first.stderr)
            self.assertIn("cannot be read", first.stderr, body)
            self.assertNotIn("cannot be read", second.stderr, body)
        self.record.write_text("{}")
        self.record.chmod(0)
        self.assertEqual(self.slot("true").returncode, 0)
        self.assertIn("lies aside", self.lease("show").stdout)
        self.assertEqual(self.lease("take", "wide").returncode, 0)


class AWorkingHolder(Scratch):
    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        names = (
            "_run_slot_command",
            "_run_killed_shell",
            "_run_outsiders_command",
            "_run_python_tests",
            "_run_preview_bake",
        )
        cls._results = {}
        with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
            futures = {name: pool.submit(cls._exec_case, name) for name in names}
            for name, fut in futures.items():
                cls._results[name] = fut.result()

    @classmethod
    def _exec_case(cls, method_name):
        inst = cls(methodName="runTest")
        inst._setup_case()
        try:
            getattr(inst, method_name)()
            return None
        except BaseException as exc:
            return exc
        finally:
            inst.doCleanups()

    def setUp(self):
        pass

    def _setup_case(self):
        Scratch.setUp(self)
        self.env["MACHINE_LEASE_BEAT"] = "0.03"
        self.lease("take", "wide")

    def _check(self, name):
        exc = self._results[name]
        if exc is not None:
            raise exc

    def begin(self, *command, **env):
        process = self.start(*command, **env)
        wait_until((self.tmp / "on").exists, what="the command runs")
        return process

    def test_a_slot_command_longer_than_30_minutes_keeps_it_and_no_longer_than_it_runs(self):
        self._check("_run_slot_command")

    def _run_slot_command(self):
        process = self.begin("tools/godot_slot.sh", *self.held_command(), MACHINE_LEASE="wide", GODOT_SLOT_UNCAPPED="1")
        self.assert_kept_while_it_runs()
        (self.tmp / "end").touch()
        self.assertEqual(process.wait(timeout=20), 0)
        self.assert_left_alone()

    def test_nothing_goes_on_for_a_killed_shell(self):
        self._check("_run_killed_shell")

    def _run_killed_shell(self):
        for package in (False, True):
            (self.tmp / "on").unlink(missing_ok=True)
            self.lease("take", "wide")
            command = ("--package=wide", *self.held_command()) if package else self.held_command()
            process = self.begin("tools/godot_slot.sh", *command, **({} if package else {"MACHINE_LEASE": "wide", "GODOT_SLOTS": "4"}))
            self.assert_works()
            process.kill()
            process.wait(timeout=10)
            self.idle(31)
            time.sleep(0.15)
            self.assertGreater(self.age(), 30 * 60)
            self.assertEqual(self.lease("check").returncode, 0)
        (self.tmp / "end").touch()

    def test_an_outsiders_command_and_a_lease_let_go_are_no_sign_of_work(self):
        self._check("_run_outsiders_command")

    def _run_outsiders_command(self):
        self.lease("release", "wide")
        process = self.begin("tools/godot_slot.sh", "--package=wide", *self.held_command())
        time.sleep(0.15)
        self.assertFalse(self.record.exists())
        self.lease("take", "other", "--wait=0")
        self.idle(20)
        time.sleep(0.15)
        self.assertGreater(self.age(), 19 * 60)
        (self.tmp / "end").touch()
        self.assertEqual(process.wait(timeout=20), 0)

    def test_python_tests_longer_than_30_minutes_keep_it(self):
        self._check("_run_python_tests")

    def _run_python_tests(self):
        (self.repo / "tests").mkdir()
        (self.repo / "tests/test_one.py").write_text("import pathlib, time, unittest\nclass T(unittest.TestCase):\n    def test_it(self):\n"
                                                     f"        pathlib.Path('{self.tmp}/on').touch()\n        while not pathlib.Path('{self.tmp}/end').exists():\n            time.sleep(0.02)\n")
        process = self.begin("tools/py_tests.sh", str(self.tmp / "out"), "test_one.py", MACHINE_LEASE="wide")
        self.assert_kept_while_it_runs()
        (self.tmp / "end").touch()
        self.assertEqual(process.wait(timeout=20), 0)
        self.assert_left_alone()

    def test_a_preview_bake_longer_than_30_minutes_keeps_it(self):
        self._check("_run_preview_bake")

    def _run_preview_bake(self):
        (self.tmp / "map").mkdir()
        for name, text in {"map.conf": "MUME_MAP=/nowhere\n", "bake/release.sh": f"#!/bin/sh\ntouch {self.tmp}/on\nfor i in $(seq 1000); do [ ! -e {self.tmp}/end ] || exit 0; sleep 0.02; done\n",
                           "data/world/one": "", "bake/shared/game_rows.py": "", str(self.tmp / "map/map.txt"): ""}.items():
            (self.repo / name).parent.mkdir(parents=True, exist_ok=True)
            (self.repo / name).write_text(text)
        (self.repo / "bake/release.sh").chmod(0o755)
        process = self.begin("tools/preview_bake.sh", "--steps=land", f"--map={self.tmp}/map", f"--out={self.tmp}/out", MACHINE_LEASE="wide", JOBS_DIR=str(self.tmp / "jobs"))
        self.assert_kept_while_it_runs()
        (self.tmp / "end").touch()
        said, wrong = process.communicate(timeout=30)
        self.assertEqual(process.returncode, 0, said + wrong)
        self.assert_left_alone()


class WhoMayStart(Scratch):
    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        names = (
            "_run_outside_job",
            "_run_python_tests",
            "_run_what_ran_already",
            "_run_take_wait_limit",
            "_run_package_waits_without_lock",
        )
        cls._results = {}
        with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
            futures = {name: pool.submit(cls._exec_case, name) for name in names}
            for name, fut in futures.items():
                cls._results[name] = fut.result()

    @classmethod
    def _exec_case(cls, method_name):
        inst = cls(methodName="runTest")
        Scratch.setUp(inst)
        try:
            getattr(inst, method_name)()
            return None
        except BaseException as exc:
            return exc
        finally:
            inst.doCleanups()

    def setUp(self):
        pass

    def _check(self, name):
        exc = self._results[name]
        if exc is not None:
            raise exc

    def test_an_outside_job_ends_at_once_naming_the_holder_and_the_rented_machine_and_the_holders_runs(self):
        self._check("_run_outside_job")

    def _run_outside_job(self):
        self.lease("take", "wide")
        began = time.monotonic()
        refused = self.slot("true")
        self.assertEqual(refused.returncode, 75)
        self.assertLess(time.monotonic() - began, 10)
        for words in ("held for package wide (Coordinator", "rented machine", "MACHINE_LEASE=wide"):
            self.assertIn(words, refused.stderr)
        self.assertEqual(self.slot("true", MACHINE_LEASE="wide").returncode, 0)
        self.assertEqual(self.slot("true", MACHINE_LEASE="other").returncode, 75)
        status = self.slot("--package-status")
        self.assertEqual(status.returncode, 0)
        self.assertIn("held for package wide", status.stdout)
        self.assertEqual(self.slot("--package-status", MACHINE_LEASE="wide").returncode, 1)
        self.assertEqual(self.slot("--package-wait=0").returncode, 75)

    def test_python_tests_end_the_same_way_and_the_holders_run(self):
        self._check("_run_python_tests")

    def _run_python_tests(self):
        (self.repo / "tests").mkdir()
        (self.repo / "tests/test_one.py").write_text("import unittest\nclass T(unittest.TestCase):\n    def test_it(self):\n        pass\n")
        self.lease("take", "wide")
        refused = self.run_in("tools/py_tests.sh", str(self.tmp / "out"), "test_one.py")
        self.assertEqual(refused.returncode, 75)
        self.assertIn("held for package wide", refused.stderr)
        self.assertFalse((self.tmp / "out/times.txt").exists())
        done = self.run_in("tools/py_tests.sh", str(self.tmp / "out"), "test_one.py", MACHINE_LEASE="wide")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)

    def test_what_ran_already_ends_undisturbed_and_the_take_says_what_it_waits_for(self):
        self._check("_run_what_ran_already")

    def _run_what_ran_already(self):
        running = self.start("tools/godot_slot.sh", "sh", "-c", f"touch {self.tmp}/on; until [ -e {self.tmp}/end ]; do sleep 0.02; done", GODOT_SLOT_KEY="tests/long_smoke.gd",
                             GODOT_SLOTS="1")
        wait_until((self.tmp / "on").exists, what="the job runs")
        waiting = self.start("tools/godot_slot.sh", "true", GODOT_SLOTS="1")
        wait_until(lambda: any(p.name[0].isdigit() for p in (self.slots / "queue").iterdir()), what="the second job waits")
        with open(self.tmp / "take.log", "w") as log:
            take = subprocess.Popen([sys.executable, "tools/machine_lease.py", "take", "wide"], cwd=self.repo, env=self.env, stdout=log, stderr=log)
        self.addCleanup(take.kill)
        wait_until(lambda: "waits for what ran already: long_smoke.gd" in (self.tmp / "take.log").read_text(), what="the take names the job")
        self.assertEqual(waiting.wait(timeout=20), 75)
        self.assertIsNone(running.poll())
        self.assertIsNone(take.poll())
        (self.tmp / "end").touch()
        self.assertEqual(running.wait(timeout=20), 0)
        self.assertEqual(take.wait(timeout=20), 0)

    def test_the_take_does_not_wait_for_ever(self):
        self._check("_run_take_wait_limit")

    def _run_take_wait_limit(self):
        self.start("tools/godot_slot.sh", "sh", "-c", f"touch {self.tmp}/on; sleep 4")
        wait_until((self.tmp / "on").exists, what="the job runs")
        done = self.run_in(sys.executable, "tools/machine_lease.py", "take", "wide", "--wait=0.1")
        self.assertEqual(done.returncode, 0)
        self.assertIn("goes on beside what still runs", done.stdout)

    def test_a_package_that_waited_for_the_bake_lock_waits_on_for_the_lease_without_the_lock(self):
        self._check("_run_package_waits_without_lock")

    def _run_package_waits_without_lock(self):
        self.lease("take", "wide")
        lock = self.tmp / "bake.lock"
        with open(self.tmp / "other.log", "w") as log:
            other = subprocess.Popen(["tools/package_locks.sh", "touch", str(self.tmp / "went")], cwd=self.repo, stderr=log,
                                     env={**self.env, "BAKE_LOCK": str(lock), "MACHINE_LEASE": "other"})
        self.addCleanup(other.kill)
        mark = self.tmp / "package-waiting"
        wait_until(lambda: "waiting without the bake lock" in (self.tmp / "other.log").read_text(), what="the other package waits for the lease")
        self.assertFalse(mark.exists())
        self.assertFalse((self.tmp / "went").exists())
        own = self.run_in("tools/package_locks.sh", "true", BAKE_LOCK=str(lock), MACHINE_LEASE="wide")
        self.assertEqual(own.returncode, 0, own.stderr)
        self.lease("release", "wide")
        self.assertEqual(other.wait(timeout=20), 0)
        self.assertTrue((self.tmp / "went").exists())


class ThePlayer(Scratch):
    def setUp(self):
        super().setUp()
        for name, text in {"map.conf": "MUME_MAP=/nowhere\n", "src/a.gd": "class_name Missing\n", "tools/stale_imports.py": "", "tools/store_check.py": "",
                           "engine.sh": '#!/usr/bin/env bash\necho "$*" >> "$ENGINE_LOG"\n[[ " $* " != *" --import "* ]] || echo \'"class": &"Missing"\' > .godot/global_script_class_cache.cfg\n'}.items():
            (self.repo / name).parent.mkdir(parents=True, exist_ok=True)
            (self.repo / name).write_text(text)
        (self.repo / "engine.sh").chmod(0o755)
        self.env.update(GODOT_BIN=str(self.repo / "engine.sh"), ENGINE_LOG=str(self.tmp / "engine.log"))

    def play(self, folder):
        (self.tmp / "engine.log").write_text("")
        began = time.monotonic()
        done = self.run_in("./run.sh", cwd=folder)
        return done, time.monotonic() - began, (self.tmp / "engine.log").read_text().splitlines()

    def test_the_users_game_starts_at_once_with_and_without_an_import_while_the_machine_is_held(self):
        self.lease("take", "wide")
        for imports in (1, 0):
            done, seconds, ran = self.play(self.repo)
            self.assertEqual(done.returncode, 0, done.stderr)
            self.assertEqual(len(ran), 1 + imports, ran)
            self.assertLess(seconds, 15)
            self.assertNotIn("held for", done.stdout + done.stderr)

    def test_a_game_from_a_worktree_is_not_held_up_either(self):
        git(self.repo, "add", "-A")
        git(self.repo, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "base")
        git(self.repo, "worktree", "add", "-q", "-b", "other", str(self.tmp / "wt"))
        self.lease("take", "wide")
        done, seconds, ran = self.play(self.tmp / "wt")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(len(ran), 2, ran)
        self.assertLess(seconds, 15)
        for still in ('"--import" not in open(os.environ["ENGINE_LOG"]).read()', "1"):
            (self.tmp / "wt/tools/stale_imports.py").write_text(f"import os, sys\nsys.exit({still})\n")
            done, seconds, ran = self.play(self.tmp / "wt")
            self.assertEqual(done.returncode, 0, done.stderr)
            self.assertEqual(["--import" in line for line in ran], [True, False], ran)
            self.assertLess(seconds, 15)


BAKE = {
    "bake/needs.py": 'import os, sys\nif os.path.exists("needs-bake") and not os.path.exists(os.environ["BAKE_DIR"] + "/baked"):\n    print("world: stale")\n    sys.exit(1)\n',
    "bake/bake_inputs.py": "",
    "bake/release.sh": ('#!/usr/bin/env bash\necho "bake" >> "$EVENT_LOG"\nwhile [[ -e "$BAKE_DIR/hold" ]]; do sleep 0.02; done\n'
                        '[[ ! -e "$BAKE_DIR/red" ]] || exit 1\ntouch "$BAKE_DIR/baked"\n'),
}


class APackage(test_land_queue.LandingScratch):
    @classmethod
    def setUpClass(cls):
        cls._tpl = Path(tempfile.mkdtemp(prefix="machine-lease-pkg-tpl-"))
        cls._tpl_origin = cls._tpl / "origin.git"
        git(cls._tpl, "init", "-q", "--bare", "-b", "main", str(cls._tpl_origin))
        cls._tpl_home = cls._tpl / "home"
        git(cls._tpl, "clone", "-q", str(cls._tpl_origin), str(cls._tpl_home))
        git(cls._tpl_home, "checkout", "-q", "-b", "main")
        for rel in test_land_queue.REAL_FILES:
            dest = cls._tpl_home / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(ROOT / rel, dest)
            if rel.endswith(".sh"):
                dest.chmod(0o755)
        for rel, body in {**test_land_queue.STUBS, **BAKE}.items():
            dest = cls._tpl_home / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_text(body)
            if rel.endswith(".sh"):
                dest.chmod(0o755)
        (cls._tpl_home / "CHANGELOG.md").write_text("# Changelog\n\n")
        (cls._tpl_home / ".gitignore").write_text("__pycache__/\n")
        git(cls._tpl_home, "add", "-A")
        git(cls._tpl_home, "commit", "-qm", "base")
        git(cls._tpl_home, "push", "-q", "origin", "main")
        cls._results = {}
        names = (
            "_run_lease_lifecycle",
            "_run_red_test_after_bake",
            "_run_package_without_bake",
            "_run_killed_package",
            "_run_queue_one_waiter",
        )
        with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
            futures = {name: pool.submit(cls._exec_scenario, name) for name in names}
            for name, fut in futures.items():
                cls._results[name] = fut.result()

    @classmethod
    def _exec_scenario(cls, method_name):
        inst = cls(methodName="runTest")
        inst._setup_scratch()
        try:
            getattr(inst, method_name)()
            return None
        except BaseException as exc:
            return exc
        finally:
            inst._teardown_scratch()

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls._tpl, ignore_errors=True)

    def setUp(self):
        pass

    def tearDown(self):
        pass

    def _setup_scratch(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="land-queue-test-"))
        self.origin = self.tmp / "origin.git"
        shutil.copytree(self._tpl_origin, self.origin)
        self.home = self.tmp / "home"
        shutil.copytree(self._tpl_home, self.home)
        git(self.home, "remote", "set-url", "origin", str(self.origin))
        self.storage = self.tmp / "storage"
        self.storage.mkdir()
        self.wt = self.tmp / "landing-wt"
        git(self.home, "worktree", "add", "-q", "-b", "land-seat", str(self.wt), "origin/main")
        self.hold_dir = self.tmp / "hold"
        self.hold_dir.mkdir()
        self.fail_dir = self.tmp / "fail"
        self.fail_dir.mkdir()
        self.event_log = self.tmp / "events.log"
        self.event_log.write_text("")
        self.turn_dir = self.home / ".git/landing-turns"
        self.slots_dir = self.home / ".git/godot-slots"
        self.bake = self.tmp / "bake-state"
        self.bake.mkdir()
        self.record = self.slots_dir / "machine-lease.json"
        (self.tmp / "machine.conf").write_text("GODOT_SLOTS=6\n")
        self.env = {
            k: v for k, v in os.environ.items()
            if not k.startswith(("GIT_", "GODOT_SLOT", "MUME_", "LAND_", "BAKE_", "GATE_", "MACHINE_LEASE"))
        }
        self.env.update(
            ROLE="integrator",
            MUME_MACHINE_CONF=str(self.tmp / "machine.conf"),
            MUME_GATE_STORAGE=str(self.tmp / "gate-store"),
            MUME_STATUS_DIR=str(self.tmp / "status"),
            SCRATCH=str(self.tmp / "scratch"),
            JOBS_DIR=str(self.tmp / "jobs"),
            LAND_WORKTREE=str(self.wt),
            STUB_STORAGE=str(self.storage),
            STUB_MAP=str(self.tmp / "map.xml"),
            BAKE_LOCK=str(self.storage / "bake.lock"),
            BAKE_DIR=str(self.bake),
            DISK_FLOOR_GB="0",
            GODOT_SLOT_DIR=str(self.slots_dir),
            GODOT_SLOT_POLL="0.02",
            GODOT_SLOT_GB="0",
            GODOT_SLOT_LOAD="0",
            GODOT_SLOT_MEM_GB="0",
            GODOT_SLOT_PLAYER="0",
            LAND_TURN_DIR=str(self.turn_dir),
            LAND_TURN_POLL="0.02",
            MACHINE_LEASE_POLL="0.03",
            MACHINE_LEASE_BEAT="0.05",
            WORK_SLICE="0",
            WORKTREE_READY_SKIP="1",
            LAND_EMAIL="t@t",
            EVENT_LOG=str(self.event_log),
            NOTICES=str(self.tmp / "notices"),
            HOLD_DIR=str(self.hold_dir),
            FAIL_DIR=str(self.fail_dir),
            GIT_AUTHOR_NAME="t",
            GIT_AUTHOR_EMAIL="t@t",
            GIT_COMMITTER_NAME="t",
            GIT_COMMITTER_EMAIL="t@t",
        )
        self.procs = []

    def _teardown_scratch(self):
        super().tearDown()
        shutil.rmtree(self.tmp, ignore_errors=True)

    def _check(self, name):
        exc = self._results[name]
        if exc is not None:
            raise exc

    def outside(self, **env):
        return subprocess.run(["tools/godot_slot.sh", "true"], cwd=self.home, env={**self.env, "GODOT_SLOT_WAIT": "5", **env}, capture_output=True, text=True).returncode

    def test_the_lease_begins_with_the_bake_survives_a_red_package_and_its_red_resume_and_ends_with_the_landing(self):
        self._check("_run_lease_lifecycle")

    def _run_lease_lifecycle(self):
        self.make_branch("fix/a", "needs-bake")
        self.make_branch("fix/b", "b.txt")
        landing = self.make_branch("fix/c", "c.txt")
        for name in ("land-pa", "land-pb"):
            (self.hold_dir / name).touch()
        (self.bake / "red").touch()
        first = self.start_package("pa", "--alone", "fix/a")
        wait_until(lambda: "start:land-pa" in self.events(), what="the tests before the bake")
        self.assertFalse(self.record.exists())
        (self.hold_dir / "land-pa").unlink()
        self.ended(first, 1)
        self.assertEqual(self.events().count("bake"), 1)
        self.assertEqual(self.outside(), 75)
        self.assertEqual(self.outside(MACHINE_LEASE="pa"), 0)
        land = self.start_landing(landing)
        wait_until(lambda: len(self.tickets("land")) == 1, what="the landing waits")
        other = self.start_package("pb", "--alone", "fix/b")
        wait_until(lambda: len(self.tickets("pkg")) == 1, what="the other package waits")
        self.ended(self.start_package("--resume", "pa"), 1)
        self.assertEqual(self.outside(), 75)
        self.assertEqual((land.poll(), other.poll(), self.steps("pb")), (None, None, ""))
        self.assertNotIn("start:fix-c", self.events())
        (self.bake / "red").unlink()
        self.ended(self.start_package("--resume", "pa"), 0)
        self.assertFalse(self.record.exists())
        self.ended(land, 0)
        (self.hold_dir / "land-pb").unlink()
        self.ended(other, 0)
        self.assertEqual(self.events().count("bake"), 3)

    def test_a_red_test_after_the_bake_keeps_the_lease_for_the_resume(self):
        self._check("_run_red_test_after_bake")

    def _run_red_test_after_bake(self):
        self.make_branch("fix/a", "needs-bake")
        (self.bake / "hold").touch()
        first = self.start_package("pa", "--alone", "fix/a")
        wait_until(lambda: "bake" in self.events(), what="the bake")
        (self.fail_dir / "land-pa").touch()
        (self.bake / "hold").unlink()
        self.ended(first, 1)
        self.assertEqual(self.outside(), 75)
        (self.fail_dir / "land-pa").unlink()
        self.ended(self.start_package("--resume", "pa"), 0)
        self.assertEqual(self.events().count("bake"), 1)
        self.assertEqual(self.outside(), 0)

    def test_a_package_without_a_bake_never_takes_it_red_resumed_or_landed(self):
        self._check("_run_package_without_bake")

    def _run_package_without_bake(self):
        self.make_branch("fix/a", "a.txt")
        (self.fail_dir / "land-pa").touch()
        self.ended(self.start_package("pa", "--alone", "fix/a"), 1)
        self.assertFalse(self.record.exists())
        self.ended(self.start_package("--resume", "pa"), 1)
        self.assertFalse(self.record.exists())
        (self.fail_dir / "land-pa").unlink()
        (self.hold_dir / "land-pa").touch()
        landing = self.start_package("--resume", "pa")
        wait_until(lambda: self.events()[-1] == "start:land-pa", what="the gate of the resume")
        self.assertFalse(self.record.exists())
        self.assertEqual(self.outside(), 0)
        (self.hold_dir / "land-pa").unlink()
        self.ended(landing, 0)
        self.assertFalse(self.record.exists())

    def test_a_killed_package_leaves_the_lease_to_run_out(self):
        self._check("_run_killed_package")

    def _run_killed_package(self):
        self.make_branch("fix/a", "needs-bake")
        (self.bake / "hold").touch()
        package = self.start_package("pa", "--alone", "fix/a")
        wait_until(lambda: "bake" in self.events(), what="the bake")
        self.assertEqual(self.outside(), 75)
        hours_ago = time.time() - 3 * 3600
        os.utime(self.record, (hours_ago, hours_ago))
        wait_until(lambda: time.time() - self.record.stat().st_mtime < 30, 10, "a sign of work while the package runs")
        package.kill()
        package.wait(timeout=10)
        (self.bake / "hold").unlink()
        wait_until(lambda: not self.locked(self.slots_dir / "package.live"), what="the package's lock is gone")
        self.assertEqual(self.outside(), 75)
        then = time.time() - 31 * 60
        os.utime(self.record, (then, then))
        self.assertEqual(self.outside(), 0)

    @staticmethod
    def locked(path):
        with open(path) as handle:
            try:
                fcntl.flock(handle, fcntl.LOCK_SH | fcntl.LOCK_NB)
            except BlockingIOError:
                return True
        return False

    def test_the_queue_starts_one_waiter_and_keeps_the_later_lines_for_it(self):
        self._check("_run_queue_one_waiter")

    def _run_queue_one_waiter(self):
        for name in "bcd":
            self.make_branch("fix/" + name, name + ".txt")
        subprocess.run([sys.executable, "tools/machine_lease.py", "take", "pa"], cwd=self.home, env=self.env, check=True, capture_output=True)
        self.queue_package("add", "pb", "fix/b")
        wait_until(lambda: len(self.tickets("pkg")) == 1, what="pb waits for the machine")
        self.assertIn("one waits for it already", "\n".join(self.queue_package("add", "pc", "fix/c")))
        self.queue_package("add", "pd", "fix/d")
        self.assertEqual(self.queued(), ["pc fix/c fix/d"])
        self.assertEqual(self.steps("pb"), "")
        subprocess.run([sys.executable, "tools/machine_lease.py", "release", "pa"], cwd=self.home, env=self.env, check=True, capture_output=True)
        wait_until(lambda: "LANDED" in self.steps("pb"), 60, "pb landed")
        self.assertIn("merged: fix/b fix/c fix/d", self.steps("pb"))
        self.assertEqual(self.queued(), [])


if __name__ == "__main__":
    unittest.main()
