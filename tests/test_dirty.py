"""bake/shared/dirty.py: the dirty set of a step (cursor, code key, skip, one transaction, the guard).

    python3 -m unittest tests.test_dirty
"""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import store as store_mod  # noqa: E402
from bake.shared.dirty import ALL, Dirty  # noqa: E402
from tests.step_codes import codes  # noqa: E402


class DirtySet(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        with self.store.tx() as tx:
            tx.put_bytes("edge", "a", b"1", "ingest")
            tx.put_bytes("edge", "b", b"2", "ingest")

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def dirty(self, code="c1", kinds=("edge",)):
        with codes({"s": code}):
            return Dirty("s", kinds, self.store)

    def test_a_failed_start_leaves_no_step_record_running(self):
        from unittest import mock
        from bake.shared import code_ran, manifest
        before = list(code_ran._STACK)
        with mock.patch.object(manifest, "static_code", side_effect=RuntimeError("no row")):
            with self.assertRaises(RuntimeError):
                Dirty("s", ["edge"], self.store)
        self.assertEqual(code_ran._STACK, before)

    def test_new_step_is_all_and_runs(self):
        d = self.dirty()
        self.assertIs(d.keys("edge"), ALL)
        self.assertFalse(d.skip)
        self.assertEqual(d.keys_or_all("edge"), ["a", "b"])
        with self.assertRaises(TypeError):
            list(ALL)

    def test_done_moves_cursor_then_skip(self):
        d = self.dirty()
        d.put("out", "x", b"x1")
        self.assertEqual(d.done()["changed"], 1)
        d = self.dirty()
        self.assertTrue(d.skip)
        self.assertEqual(d.keys("edge"), [])

    def test_changes_and_removals_since_cursor(self):
        self.dirty().done()
        with self.store.tx() as tx:
            tx.put_bytes("edge", "b", b"22", "ingest")
            tx.put_bytes("edge", "c", b"3", "ingest")
            tx.remove("edge", "a", "ingest")
            tx.put_bytes("edge", "b", b"22", "ingest")
        d = self.dirty()
        self.assertFalse(d.skip)
        self.assertEqual(d.keys("edge"), ["a", "b", "c"])
        self.assertIsNone(d.get_bytes("edge", "a"))
        self.assertEqual(d.all_bytes("edge"), {"b": b"22", "c": b"3"})

    def test_equal_put_is_no_change(self):
        self.dirty().done()
        with self.store.tx() as tx:
            self.assertFalse(tx.put_bytes("edge", "a", b"1", "ingest"))
        self.assertTrue(self.dirty().skip)

    def test_code_key_change_is_all(self):
        self.dirty("c1").done()
        d = self.dirty("c2")
        self.assertIs(d.keys("edge"), ALL)
        self.assertFalse(d.skip)

    def test_cursor_is_the_read_seq_not_done_time(self):
        d = self.dirty()
        with self.store.tx() as tx:
            tx.put_bytes("edge", "z", b"9", "ingest")
        d.done()
        self.assertEqual(self.dirty().keys("edge"), ["z"])

    def test_nothing_before_done_and_guard(self):
        d = self.dirty()
        d.put("out", "x", b"1")
        with self.store.tx() as tx:
            self.assertIsNone(tx.get_bytes("out", "x"))
        d.done()
        with codes({"t": "c"}):
            other = Dirty("t", ["edge"], self.store)
        with self.assertRaises(store_mod.WrongOwner):
            other.put("out", "y", b"1")
        with self.assertRaises(store_mod.WrongOwner):
            self.dirty().put("edge", "a", b"1")

    def test_a_kind_whose_writing_moved_here_is_taken_from_the_named_step_alone(self):
        with self.store.tx() as tx:
            tx.put_bytes("out", "x", b"1", "old")
            tx.put_bytes("out", "y", b"2", "old")
            seen = tx.seq
        with codes({"s": "c1"}):
            wrong = Dirty("s", ["edge"], self.store, takes={"out": "another"})
            with self.assertRaises(store_mod.WrongOwner):
                wrong.put("out", "x", b"1")
            wrong.close()
            d = Dirty("s", ["edge"], self.store, takes={"out": "old"})
        d.put("out", "x", b"1")
        d.remove("out", "y")
        self.assertEqual(self.store.reader().writers()["out"], "old", "nothing before the commit")
        d.done()
        self.assertEqual({by for by, in self.store.db.execute("SELECT by FROM piece WHERE kind='out'")}, {"s"})
        self.assertEqual(self.store.reader().changed(["out"], seen), [("out", "y")])

    def test_old_membership_changes_with_outputs_and_cursor_even_after_checkpoint(self):
        index = {"tile_of": lambda row: (row["tile"],)}
        d = self.dirty()
        d.put("tile_of", "room", {"tile": "west"})
        d.put("tile_of", "gone", {"tile": "west"})
        d.done(indexes=index)
        d = self.dirty()
        self.assertEqual(d.readers("tile_of", {"west"}), {"room", "gone"})
        d.put("tile_of", "room", {"tile": "east"})
        d.remove("tile_of", "gone")
        d.checkpoint(0)
        d.close()
        d = self.dirty()
        self.assertTrue(d.resuming)
        self.assertEqual(d.readers("tile_of", {"west"}), {"room", "gone"})
        d.done(indexes=index)
        d = self.dirty()
        self.assertEqual(d.readers("tile_of", {"west"}), set())
        self.assertEqual(d.readers("tile_of", {"east"}), {"room"})
        d.close()

    def test_bad_index_rolls_back_both_output_and_cursor(self):
        d = self.dirty()
        d.put("tile_of", "room", {"tile": "east"})
        with self.assertRaises(KeyError):
            d.done(indexes={"tile_of": lambda row: (row["absent"],)})
        d.close()
        self.assertIsNone(self.store.reader().get("tile_of", "room"))
        self.assertIsNone(self.store.reader().step("s")["code"])

    def test_put_value_and_remove(self):
        d = self.dirty()
        d.put("out", "x", {"b": 1, "a": 2})
        d.done()
        d = self.dirty()
        d.remove("out", "x")
        self.assertEqual(d.done()["removed"], 1)
        with self.store.tx() as tx:
            self.assertEqual(tx.keys("out"), [])

    def test_undeclared_kind(self):
        with self.assertRaises(KeyError):
            self.dirty().keys("room")

    def held_rows(self):
        return self.store.db.execute("SELECT COUNT(*) FROM held").fetchone()[0], self.store.db.execute("SELECT COUNT(*) FROM held_key").fetchone()[0]

    def stopped(self, code="c1"):
        d = self.dirty(code)
        d.put("out", "x", b"x1")
        self.assertTrue(d.checkpoint(0))
        d.put("out", "y", b"y1")
        self.assertFalse(d.checkpoint())
        d.close()

    def test_a_stopped_run_keeps_its_checkpoint_and_the_next_extends_it(self):
        self.stopped()
        self.assertEqual(self.store.reader().get_bytes("out", "x"), b"x1")
        self.assertEqual(self.store.reader().get_bytes("out", "y"), b"y1")
        self.assertEqual(self.store.reader().step("s")["code"], None)
        d = self.dirty()
        self.assertTrue(d.resuming)
        self.assertIs(d.keys("edge"), ALL)
        self.assertEqual(d.resumed("out"), {"x", "y"})
        d.put("out", "z", b"z1")
        d.done()
        self.assertEqual(self.held_rows(), (0, 0))
        d = self.dirty()
        self.assertFalse(d.resuming)
        self.assertTrue(d.skip)

    def test_a_moved_input_drops_the_checkpoint(self):
        self.stopped()
        with self.store.tx() as tx:
            tx.put_bytes("edge", "a", b"9", "ingest")
        d = self.dirty()
        self.assertFalse(d.resuming)
        self.assertEqual(d.resumed("out"), set())
        d.done()
        self.assertEqual(self.held_rows(), (0, 0))

    def test_changed_code_drops_the_checkpoint(self):
        self.stopped("c1")
        d = self.dirty("c2")
        self.assertFalse(d.resuming)
        self.assertEqual(d.resumed("out"), set())
        d.put("out", "z", b"z1")
        d.checkpoint(0)
        self.assertEqual(self.held_rows(), (1, 1))
        d.close()

    def test_a_dropped_hold_makes_the_run_all(self):
        self.dirty("c1").done()
        self.stopped("c2")
        d = self.dirty("c1")
        self.assertFalse(d.resuming)
        self.assertIs(d.keys("edge"), ALL)
        d.done()
        self.assertEqual(self.held_rows(), (0, 0))

    def test_a_hold_of_other_code_is_recomputed_as_a_clean_run(self):
        d = self.dirty("c1")
        d.put("out", "x", b"a")
        d.done()
        d = self.dirty("c2")
        d.put("out", "x", b"b")
        d.checkpoint(0)
        d.close()
        d = self.dirty("c1")
        self.assertFalse(d.resuming)
        self.assertIs(d.keys("edge"), ALL)
        self.assertEqual(d.resumed("out"), set())

    def test_forget_drops_the_checkpoint(self):
        self.stopped()
        with self.store.tx() as tx:
            tx.forget(["s"])
        self.assertEqual(self.held_rows(), (0, 0))
        self.assertFalse(self.dirty().resuming)

    def test_checkpoints_count_in_done(self):
        d = self.dirty()
        d.put("out", "x", b"x1")
        d.checkpoint(0)
        d.put("out", "y", b"y1")
        self.assertEqual(d.done()["changed"], 2)


if __name__ == "__main__":
    unittest.main()


STOPPED_STEP = """
import os, sys, time
sys.path.insert(0, {root!r})
from tests.step_codes import codes
from bake.shared import dirty
from bake.shared.store import Store
dirty.HOLD_S = 3600.0
store = Store({path!r})
with codes({{"s": "c1"}}):
    d = dirty.Dirty("s", [], store=store)
try:
    for n in range(5):
        d.put("out", str(n), b"v%d" % n)
        d.checkpoint()
    print("ready", os.getpid(), flush=True)
    time.sleep(600)
finally:
    d.close()
"""

RUNNER = """
import os, signal, subprocess, sys
sys.path.insert(0, {root!r})
from bake import step_folders
with step_folders.bake_lock():
    child = step_folders.start_step([sys.executable, "-c", {script!r}], stdout=subprocess.PIPE, text=True)
    step_folders.wait_stopping(child, ready=lambda: print(child.stdout.readline().strip(), flush=True))
"""


def _sigint_ignored():
    import signal
    signal.signal(signal.SIGINT, signal.SIG_IGN)


def _ended(pid):
    try:
        with open("/proc/%d/stat" % pid) as handle:
            return handle.read().rpartition(")")[2].split()[0] == "Z"
    except (FileNotFoundError, ProcessLookupError):
        return True


class StoppedRun(unittest.TestCase):
    """A step stopped by SIGINT or SIGTERM, or through the runner, commits every result it finished, the ones its last checkpoint() left
    waiting too; the next run takes them up. A job's bash starts its command with SIGINT ignored (tools/job.sh): the stop works the same."""

    def setUp(self):
        from unittest import mock
        self.tmp = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.tmp.name, "p.sqlite")
        store_mod.Store(self.path).close()
        self.lock = os.path.join(self.tmp.name, "bake.lock")
        env = {k: v for k, v in os.environ.items() if k != "BAKE_LOCK_HELD"}
        env["BAKE_LOCK"] = self.lock
        patch = mock.patch.dict(os.environ, env, clear=True)
        patch.start()
        self.addCleanup(patch.stop)

    def tearDown(self):
        self.tmp.cleanup()

    def step(self):
        return STOPPED_STEP.format(root=ROOT, path=self.path)

    def runner(self):
        return RUNNER.format(root=ROOT, script=self.step())

    def started(self, script, detached=False):
        import subprocess
        child = subprocess.Popen([sys.executable, "-c", script], stdout=subprocess.PIPE, text=True, cwd=ROOT,
                                 preexec_fn=_sigint_ignored if detached else None)
        said = child.stdout.readline().split()
        self.assertEqual(said[0], "ready")
        store = store_mod.Store(self.path)
        try:
            self.assertEqual(store.reader().keys("out"), ["0"])
        finally:
            store.close()
        return child, int(said[1])

    def kept_every_key(self):
        store = store_mod.Store(self.path)
        try:
            self.assertEqual(store.reader().keys("out"), ["0", "1", "2", "3", "4"])
            with codes({"s": "c1"}):
                d = Dirty("s", [], store=store)
            self.assertTrue(d.resuming)
            self.assertEqual(d.resumed("out"), {"0", "1", "2", "3", "4"})
            d.close()
        finally:
            store.close()

    def stop(self, sig, script, detached=False):
        child, _step = self.started(script, detached)
        child.send_signal(sig)
        child.wait(timeout=60)
        self.kept_every_key()

    def test_sigint_keeps_every_finished_key(self):
        import signal
        self.stop(signal.SIGINT, self.step())

    def test_sigterm_keeps_every_finished_key(self):
        import signal
        self.stop(signal.SIGTERM, self.step())

    def test_sigint_stops_a_step_that_inherited_it_ignored(self):
        import signal
        self.stop(signal.SIGINT, self.step(), detached=True)

    def test_the_runner_stopped_hands_the_stop_to_the_step(self):
        import signal
        self.stop(signal.SIGINT, self.runner())

    def test_a_detached_runner_hands_sigterm_to_the_step(self):
        import signal
        self.stop(signal.SIGTERM, self.runner(), detached=True)

    def test_a_detached_runner_hands_sigint_to_the_step(self):
        import signal
        self.stop(signal.SIGINT, self.runner(), detached=True)

    def test_a_hangup_of_the_runner_stops_the_step(self):
        import signal
        self.stop(signal.SIGHUP, self.runner(), detached=True)

    def test_a_runner_killed_hard_ends_its_step_which_holds_the_lock_till_it_ended(self):
        import fcntl
        import time
        child, step = self.started(self.runner(), detached=True)
        child.kill()
        child.wait(timeout=60)
        with open(self.lock, "a") as handle:
            deadline = time.monotonic() + 60
            while True:
                try:
                    fcntl.flock(handle.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
                    break
                except BlockingIOError:
                    self.assertLess(time.monotonic(), deadline, "the step never ended")
                    time.sleep(0.05)
            end_deadline = time.monotonic() + 5
            while not _ended(step):
                self.assertLess(time.monotonic(), end_deadline, "the step did not finish exiting after releasing the lock")
                time.sleep(0.01)
            self.assertTrue(_ended(step))
        self.kept_every_key()


class TransformerSkip(unittest.TestCase):
    """A transformer (bake/inputs/transform.py SKIPPABLE) computes nothing when none of its input kinds changed."""

    def setUp(self):
        from unittest import mock
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        env = mock.patch.dict(os.environ, {store_mod.ENV: os.path.join(self.tmp.name, "p.sqlite")})
        env.start()
        self.addCleanup(env.stop)

    def test_a_transformer_skips_when_no_input_changed(self):
        from unittest import mock
        from bake.inputs import transform

        class T:
            NAME, INPUTS, OUTPUT, REACH, SKIPPABLE = "tt", ("k",), "o", transform.WHOLE_MAP, True
            computed = 0

            @staticmethod
            def all_calls(got):
                return {"x"}

            @classmethod
            def compute(cls, calls, tx, got):
                cls.computed += 1
                return {("o", "x"): 1}

            @staticmethod
            def makers(kind, key, value):
                return ("x",)

            @staticmethod
            def export(tx, got, say=print):
                return len(tx.keys("o"))

        got = mock.Mock(keys={}, room_count=0)
        s = store_mod.Store(store_mod.store_path())
        with mock.patch.object(transform.ingest_mod, "ingest", return_value=got), codes({"tt": "c1"}):
            transform.run(T, s, "m", say=lambda *a: None)
            transform.run(T, s, "m", say=lambda *a: None)
            self.assertEqual(T.computed, 1, "the second run computed nothing")
            with s.tx() as tx:
                tx.put_bytes("k", "a", b"1", "ingest")
            transform.run(T, s, "m", say=lambda *a: None)
            self.assertEqual(T.computed, 2)
        s.close()


class Canon(unittest.TestCase):
    def test_a_key_json_would_turn_into_a_string_is_refused(self):
        with self.assertRaises(TypeError):
            store_mod.canon({"a": [{1: "x"}]})
        self.assertEqual(store_mod.load(store_mod.canon({"a": [{"1": "x"}]})), {"a": [{"1": "x"}]})


class EdgeIndex(unittest.TestCase):
    def test_edges_of_is_the_filter_in_table_order(self):
        from bake.cave_shell import rooms
        edges = [{"a": "r%d" % (n % 7), "b": "r%d" % ((n * 3) % 11) if n % 5 else None} for n in range(200)]
        for rows in ({"r1": 1}, {"r2": 1, "r9": 1}, {"zz": 1}, {}):
            self.assertEqual(rooms._edges_of({"edges": edges}, rows), [e for e in edges if e.get("a") in rows or e.get("b") in rows])
        edges.append({"a": "r1", "b": "r1"})
        self.assertEqual(rooms._edges_of({"edges": edges}, {"r1": 1}), [e for e in edges if e.get("a") == "r1" or e.get("b") == "r1"])
