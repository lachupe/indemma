"""bake/dirty.py: the dirty set of a step (cursor, code key, skip, one transaction, the guard).

    python3 -m unittest tests.test_dirty
"""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import store as store_mod  # noqa: E402
from bake.dirty import ALL, Dirty  # noqa: E402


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
        return Dirty("s", kinds, self.store, code)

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
        with self.store.tx() as tx:     # another step commits during our compute
            tx.put_bytes("edge", "z", b"9", "ingest")
        d.done()
        self.assertEqual(self.dirty().keys("edge"), ["z"])

    def test_nothing_before_done_and_guard(self):
        d = self.dirty()
        d.put("out", "x", b"1")
        with self.store.tx() as tx:
            self.assertIsNone(tx.get_bytes("out", "x"))
        d.done()
        other = Dirty("t", ["edge"], self.store, "c")
        with self.assertRaises(store_mod.WrongOwner):
            other.put("out", "y", b"1")
        with self.assertRaises(store_mod.WrongOwner):
            self.dirty().put("edge", "a", b"1")      # an input is read only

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


if __name__ == "__main__":
    unittest.main()


class StepSkip(unittest.TestCase):
    """The driver's step skip (bake/bake_store_driver.py STEP_SKIP) and the transformers' (bake/transform.py SKIPPABLE)."""
    TITLE = "the cave shell's rooms (for the way records)"

    def setUp(self):
        from unittest import mock
        from bake import bake_store_driver as driver
        self.driver = driver
        self.tmp = tempfile.TemporaryDirectory()
        self.work, self.out = os.path.join(self.tmp.name, "work"), os.path.join(self.tmp.name, "out")
        os.makedirs(self.work)
        os.makedirs(self.out)
        env = mock.patch.dict(os.environ, {store_mod.ENV: os.path.join(self.tmp.name, "p.sqlite")})
        spec = mock.patch.dict(driver.STEP_SKIP, {"shell_rooms": {"kinds": ("k",), "code": ("bake.dirty",), "data": ()}})
        env.start(), spec.start()
        self.addCleanup(env.stop), self.addCleanup(spec.stop)
        self.file = os.path.join(self.work, "shell_rooms.json")

    def tearDown(self):
        self.tmp.cleanup()

    def edit(self, key, data):
        s = store_mod.Store(store_mod.store_path())
        with s.tx() as tx:
            tx.put_bytes("k", key, data, "ingest")
        s.close()

    def run_step(self, text):
        code = self.driver.before(self.TITLE, self.work, self.out)
        if code == self.driver.SKIP_EXIT:
            return code
        with open(self.file, "w") as f:
            f.write(text)
        self.driver.after(self.TITLE, self.work, self.out)
        return 0

    def test_skip_restore_and_wake(self):
        self.edit("a", b"1")
        self.assertEqual(self.run_step('["a"]'), 0)
        os.remove(self.file)
        self.assertEqual(self.run_step("never written"), self.driver.SKIP_EXIT, "nothing changed: skipped")
        with open(self.file) as f:
            self.assertEqual(f.read(), '["a"]', "the file is back from the pieces")
        self.edit("a", b"1")                                   # an equal put moves nothing
        self.assertEqual(self.run_step("never written"), self.driver.SKIP_EXIT)
        self.edit("a", b"2")
        self.assertEqual(self.run_step('["b"]'), 0, "an input piece changed: the step runs")
        self.assertEqual(self.run_step("never"), self.driver.SKIP_EXIT)
        with open(self.file) as f:
            self.assertEqual(f.read(), '["b"]')

    def test_a_changed_data_file_runs_it(self):
        from unittest import mock
        self.edit("a", b"1")
        self.run_step("x")
        with mock.patch.object(self.driver, "step_key", return_value="other"):
            self.assertEqual(self.driver.before(self.TITLE, self.work, self.out), 0)

    def test_a_transformer_skips_when_no_input_changed(self):
        from unittest import mock
        from bake import transform

        class T:
            NAME, INPUTS, OUTPUT, REACH, SKIPPABLE = "tt", ("k",), "o", transform.WHOLE_MAP, True
            computed = 0

            @staticmethod
            def code():
                return "c1"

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
            def export(tx, got, out, say=print):
                return len(tx.keys("o"))

        got = mock.Mock(keys={})
        s = store_mod.Store(store_mod.store_path())
        with mock.patch.object(transform.ingest_mod, "ingest", return_value=got):
            transform.run(T, s, "m", "o", say=lambda *a: None)
            transform.run(T, s, "m", "o", say=lambda *a: None)
            self.assertEqual(T.computed, 1, "the second run computed nothing")
            with s.tx() as tx:
                tx.put_bytes("k", "a", b"1", "ingest")
            transform.run(T, s, "m", "o", say=lambda *a: None)
            self.assertEqual(T.computed, 2)
        s.close()


class EdgeIndex(unittest.TestCase):
    def test_edges_of_is_the_filter_in_table_order(self):
        from bake.cave_shell import rooms
        edges = [{"a": "r%d" % (n % 7), "b": "r%d" % ((n * 3) % 11) if n % 5 else None} for n in range(200)]
        for rows in ({"r1": 1}, {"r2": 1, "r9": 1}, {"zz": 1}, {}):
            self.assertEqual(rooms._edges_of({"edges": edges}, rows), [e for e in edges if e.get("a") in rows or e.get("b") in rows])
        edges.append({"a": "r1", "b": "r1"})           # the same list grown: indexed again
        self.assertEqual(rooms._edges_of({"edges": edges}, {"r1": 1}), [e for e in edges if e.get("a") == "r1" or e.get("b") == "r1"])
