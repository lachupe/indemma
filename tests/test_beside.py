"""bake/shared/beside.py: a part of a step's work in a process of its own while the step goes on. It gives what the same work gives in
order, the step's record names all it read and ran, and a part that fails or is stopped leaves neither a passed step nor a process behind."""
import contextlib
import io
import os
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import step_folders  # noqa: E402
from bake.shared import beside as beside_step  # noqa: E402
from bake.shared import code_ran, piece_runner, pool_size, slot_charge, store, surface_resume  # noqa: E402
from tests import test_step_ran_keys as steps  # noqa: E402

ENTRY = """\
import os
import subprocess
import sys
from bake.shared import beside as beside_step
from bake.shared import call_cache, piece_runner, step_record
from {pkg} import far, put


def plan(path, made):
    size = 0
    for name in (path, os.path.join(call_cache.CHECKOUT, "data", "vocab", "directions.json")):
        with open(name) as handle:
            size += len(handle.read())
    with open(made + ".part", "w") as handle:
        handle.write("made")
    os.replace(made + ".part", made)
    print("planned here")
    return far.away(size)


def part(path, made):
    size = call_cache.kept("beside_case", ["one"], [made], lambda: plan(path, made))
    put.put(size)
    return [size, put.seen(), far.limit()]


def main(out, data):
    answer = os.path.join(os.path.dirname(os.path.dirname(out)), "tmp", "answer.txt")
    made = os.path.join(os.path.dirname(out), "made.txt")
    question = step_record.asked("{pkg}.question", answer, "3")
    beside = beside_step.Beside()
    if os.environ.get("IN_ORDER"):
        value = part(data, made)
        squares = piece_runner.map_ordered(far.square, range(20), 2)
        subprocess.run(question, check=True)
    else:
        beside.begin("part", lambda: part(data, made))
        squares = piece_runner.map_ordered(far.square, range(20), 2)
        value = beside.take("part")
        beside.start("question", lambda **more: subprocess.Popen(question, **more))
        beside.settle()
    with open(made) as handle:
        value.append(handle.read())
    os.remove(made)
    with open(answer) as handle:
        value.append(int(handle.read()))
    with open(out, "w") as handle:
        handle.write("%s %s\\n" % (value, squares))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
"""
FAR = """\
from . import farther
from .tables import LIMIT


def limit():
    return LIMIT


def away(x):
    return x + farther.more()


def square(x):
    return x * x
"""


class Recorded(unittest.TestCase):
    """The same step with its work in order and beside it."""
    asks_for_bake, write, edit, command, run_step, why, name, held = (getattr(steps.RanKeys, name) for name in (
        "asks_for_bake", "write", "edit", "command", "run_step", "why", "name", "held"))
    asks = staticmethod(steps.RanKeys.asks)

    def setUp(self):
        steps.RanKeys.setUp(self)
        os.environ["ASK_THEN_PUT"] = "1"
        kinds = mock.patch.object(step_folders, "kind_writes", lambda tag: ("thing",) if tag == "a" else ())
        kinds.start()
        self.addCleanup(kinds.stop)
        self.write("far.py", FAR)
        self.write("farther.py", "def more():\n    return 40\n")
        self.write("entry.py", ENTRY.format(pkg=self.pkg))

    def ran(self, **env):
        with contextlib.suppress(FileNotFoundError):
            os.remove(os.environ["MUME_BAKE_STORE"])
        with mock.patch.dict(os.environ, env):
            self.run_step("a", self.data)
        with open(os.path.join(self.work, "a", step_folders.LOG)) as handle:
            self.log = handle.read()
        with open(os.path.join(self.work, "a", "out", "one.txt")) as handle:
            return handle.read(), self.held()

    def test_a_part_beside_the_step_gives_the_same_and_is_recorded_the_same(self):
        for how, planned in (("made", 1), ("read back", 0)):
            in_order, first = self.ran(IN_ORDER="1", MUME_CACHE=os.path.join(self.tmp, "first"))
            self.assertEqual(self.log.count("planned here"), planned)
            beside, second = self.ran(MUME_CACHE=os.path.join(self.tmp, "second"))
            self.assertEqual(self.log.count("planned here"), planned)
            self.assertEqual(beside, in_order)
            for name in ("reads", "data", "code", "layers", "kinds", "written", "transformers", "asked"):
                self.assertEqual(second[name], first[name], "%s, %s" % (name, how))
            self.assertIn(self.name("farther.py"), second["code"])
            self.assertIn(self.name("put.py"), second["code"])
            self.assertIn(self.name("tables.py"), second["code"], "a value the part reads: only code_ran.settle() in its worker hands it on")
            self.assertIn("data/vocab/directions.json", {*second["data"], *(row[1] for row in second["reads"])})
            self.assertNotIn("made.txt", str(second["reads"]))
            self.assertIn("thing", second["written"])
            self.assertIn(self.name("asked_more.py"), second["asked"][0]["code"])

    def test_an_edit_of_what_only_the_part_ran_or_read_runs_the_step(self):
        self.ran()
        self.edit("farther.py", "return 40", "return 41")
        self.assertIn(self.name("farther.py"), self.why("a", self.data))
        self.edit("farther.py", "return 41", "return 40")
        self.assertEqual(self.why("a", self.data), "")
        with open(self.data, "w") as handle:
            handle.write('{"moved": 1}\n')
        self.assertIn("data/extra.json", self.why("a", self.data))


def gone(pid):
    try:
        with open("/proc/%d/stat" % pid) as handle:
            return handle.read().rsplit(") ", 1)[1].split()[0] == "Z"
    except OSError:
        return True


class Beside(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder, self.said = folder.name, []
        for patch in (mock.patch.dict(os.environ, {"GODOT_SLOT_DIR": folder.name, pool_size.RECORD_ENV: ""}),
                      mock.patch.object(pool_size, "mem_available_mb", return_value=64000)):
            patch.start()
            self.addCleanup(patch.stop)
        self.beside = beside_step.Beside(self.said.append)
        self.addCleanup(self.beside.stop)

    def path(self, name):
        return os.path.join(self.folder, name)

    def test_a_part_sees_the_state_at_its_start_and_pools_run_meanwhile(self):
        state = {"n": 1, "big": list(range(200000))}
        self.beside.begin("part", lambda: (state["n"], os.getpid(), state["big"]))
        state["n"], state["big"] = 2, []
        self.assertEqual(piece_runner.map_ordered(lambda k: k * state["n"], range(20), 2), [2 * k for k in range(20)])
        n, pid, big = self.beside.take("part")
        self.assertEqual((n, big), (1, list(range(200000))))
        self.assertNotEqual(pid, os.getpid())
        self.assertIn("beside the step: part, ", self.said[-1])

    def test_a_part_that_fails_or_is_killed_fails_the_step_by_its_name(self):
        def broken():
            raise SystemExit("the sheet has no water")
        for name, fn, said in (("sheet", broken, "the sheet has no water"), ("killed", lambda: os.kill(os.getpid(), signal.SIGKILL), "code -9")):
            self.beside.begin(name, fn)
            with contextlib.redirect_stderr(io.StringIO()), self.assertRaisesRegex(RuntimeError, "%s, beside the step, failed: (.|\n)*%s" % (name, said)):
                self.beside.settle()
            self.beside = beside_step.Beside(self.said.append)
        self.beside.start("program", lambda **more: subprocess.Popen([sys.executable, "-c", "raise SystemExit(3)"], **more))
        with self.assertRaisesRegex(RuntimeError, "program, beside the step, failed: .*code 3"):
            self.beside.take("program")

    def test_a_stop_leaves_no_process_and_no_promise(self):
        self.beside.begin("part", lambda: time.sleep(60))
        self.beside.start("program", lambda **more: subprocess.Popen(["sleep", "60"], **more))
        pids = [running.part.process.pid for running in self.beside.running.values()]
        self.assertEqual(len(slot_charge.pools(self.folder)), 1)
        self.beside.stop()
        self.assertTrue(all(map(gone, pids)))
        self.assertEqual(slot_charge.pools(self.folder), [])

    def test_a_step_that_dies_takes_its_parts_with_it(self):
        script = ("import os, signal, subprocess, sys, time\nfrom bake.shared import beside as beside_step\nbeside = beside_step.Beside()\n"
                  "beside.begin('part', lambda: time.sleep(60))\nbeside.start('program', lambda **more: subprocess.Popen(['sleep', '60'], **more))\n"
                  "print(*[running.part.process.pid for running in beside.running.values()], flush=True)\nos.kill(os.getpid(), signal.%s)\n")
        for name in ("SIGKILL", "SIGTERM"):
            done = subprocess.run([sys.executable, "-c", script % name], cwd=ROOT, stdout=subprocess.PIPE, text=True, timeout=60, env=dict(os.environ, BAKE_PIECE_WORKERS="2"))
            self.assertLess(done.returncode, 0)
            pids, until = [int(word) for word in done.stdout.split()], time.monotonic() + 20
            while not all(map(gone, pids)) and time.monotonic() < until:
                time.sleep(0.05)
            self.assertEqual([pid for pid in pids if not gone(pid)], [], name)

    def test_the_memory_of_parts_and_pools_is_one_sum(self):
        self.beside.begin("people", lambda: time.sleep(60))
        with pool_size.promised("rooms", 3):
            ((promise, _held),) = slot_charge.pools(self.folder)
            self.assertAlmostEqual(promise, (pool_size.FLOOR_MB["people"] + 3 * pool_size.FLOOR_MB["rooms"]) / 1024, places=2)
        ((promise, _held),) = slot_charge.pools(self.folder)
        self.assertAlmostEqual(promise, pool_size.FLOOR_MB["people"] / 1024, places=2)

    def promised(self):
        return sum(promise for promise, _held in slot_charge.pools(self.folder))

    def until(self, holds):
        end = time.monotonic() + 20
        while not holds() and time.monotonic() < end:
            time.sleep(0.02)
        self.assertTrue(holds())

    def test_a_part_that_is_done_is_received_before_the_next_pool_is_sized(self):
        big, one = "x" * 4000000, pool_size.DEFAULT_MB / 1024
        self.beside.begin("other", lambda: time.sleep(60))
        self.beside.begin("part", lambda: big, held=True)
        self.beside.start("program", lambda **more: subprocess.Popen(["sleep", "0.3"], **more))
        self.beside.let_go("part")
        done = [self.beside.running[name].part for name in ("part", "program")]
        self.until(lambda: all(part.done() for part in done))
        self.assertAlmostEqual(self.promised(), 3 * one, places=2)
        for promised in piece_runner.map_ordered(lambda _k: self.promised(), range(20), 2):
            self.assertAlmostEqual(promised, 3 * one, places=2, msg="the other part and the pool's two workers")
        self.assertAlmostEqual(self.promised(), one, places=2)
        self.assertTrue(all(map(gone, [part.process.pid for part in done])))
        self.assertEqual((self.beside.take("part"), self.beside.take("program")), (big, None))
        self.assertEqual(list(self.beside.running), ["other"])

    def test_a_part_that_failed_fails_the_step_at_its_next_pool(self):
        self.beside.begin("state", lambda: 1 / 0, keeps=True)
        self.until(self.beside.running["state"].part.done)
        with self.assertRaisesRegex(RuntimeError, "state, beside the step, failed: (.|\n)*division by zero"):
            piece_runner.map_ordered(abs, range(20), 2)
        self.beside.keep()
        self.assertEqual(self.said, [], "it is told once")
        self.assertEqual(self.promised(), 0)
        with self.assertRaisesRegex(RuntimeError, "division by zero"):
            self.beside.settle()

    def test_when_a_part_ends_is_no_part_of_the_code_a_result_was_made_by(self):
        def made():
            with surface_resume.making("a kept result") as (_made, record):
                piece_runner.map_ordered(abs, range(20), 2)
            return record.code()
        alone = made()
        self.beside.begin("part", os.getpid)
        self.until(self.beside.running["part"].part.done)
        self.assertEqual(made(), alone)
        self.assertEqual(self.promised(), 0)
        self.assertNotIn("bake/shared/beside.py", str(alone))

    def test_without_room_the_step_waits_for_the_part_at_once(self):
        with mock.patch.object(pool_size, "mem_available_mb", return_value=pool_size.RESERVE_MB):
            self.beside.begin("part", os.getpid)
        self.assertEqual(self.beside.running, {})
        self.assertNotEqual(self.beside.take("part"), os.getpid())
        self.assertIn("no room for part", self.said[0])

    def test_a_part_over_a_store_this_process_has_open_runs_here(self):
        path = self.path("pieces.sqlite")
        held = store.Store(path)
        self.beside.begin("part", os.getpid, store=path)
        self.assertEqual(self.beside.take("part"), os.getpid())
        held.close()
        self.beside.begin("part", os.getpid, store=path)
        self.assertNotEqual(self.beside.take("part"), os.getpid())

    def test_no_part_starts_inside_an_inner_record(self):
        with surface_resume.making("a kept result"), self.assertRaisesRegex(RuntimeError, "a record inside the step's own runs"):
            self.beside.begin("part", os.getpid)
        with code_ran.span("release step", release=True):
            self.beside.begin("part", os.getpid)
            self.beside.settle()

    def test_a_held_part_begins_when_the_step_lets_it_go_with_the_state_of_its_start(self):
        state = {"n": 1}

        def begun():
            open(self.path("begun"), "w").close()
            return state["n"]
        for let_go in (True, False):
            self.beside.begin("state", begun, held=True)
            state["n"] = 2
            time.sleep(0.3)
            self.assertFalse(os.path.exists(self.path("begun")))
            if let_go:
                self.beside.let_go("state")
                until = time.monotonic() + 20
                while not os.path.exists(self.path("begun")) and time.monotonic() < until:
                    time.sleep(0.02)
                self.assertTrue(os.path.exists(self.path("begun")))
            self.assertEqual(self.beside.take("state"), 1)
            state["n"] = 1
            os.remove(self.path("begun"))
        self.beside.let_go("state")

    def test_a_step_that_fails_waits_for_what_keeps_and_kills_the_rest(self):
        def keep():
            time.sleep(0.5)
            open(self.path("kept"), "w").close()

        def broken():
            raise OSError("no space left")
        self.beside.begin("state", keep, keeps=True)
        self.beside.begin("broken", broken, keeps=True)
        self.beside.begin("part", lambda: time.sleep(60))
        self.beside.keep()
        self.assertTrue(os.path.exists(self.path("kept")))
        self.assertIn("no space left", " ".join(self.said))
        self.assertEqual(list(self.beside.running), ["part"])


if __name__ == "__main__":
    unittest.main()
