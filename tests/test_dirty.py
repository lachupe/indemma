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
