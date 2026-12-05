"""The piece store's rules (bake/store.py, option A, ADR 0256): read-on-write, removals as changes, one transaction a step.

    python3 -m unittest tests.test_piece_store
"""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import store as store_mod  # noqa: E402


class Store(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "pieces.sqlite"))

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def test_an_equal_put_moves_no_seq(self):
        with self.store.tx() as tx:
            self.assertTrue(tx.put("room", "mume:1", {"b": 1, "a": {2, 1}}, "t"))
            first = tx.seq
        with self.store.tx() as tx:
            self.assertFalse(tx.put("room", "mume:1", {"a": {1, 2}, "b": 1}, "t"), "the same value in another order is the same bytes")
            self.assertEqual(tx.changed(["room"], first), [])
            self.assertEqual(tx.get("room", "mume:1"), {"a": {1, 2}, "b": 1})
            journal = tx.db.execute("SELECT COUNT(*) FROM journal").fetchone()[0]
        self.assertEqual(journal, 1)

    def test_a_change_and_a_removal_show_in_changed(self):
        with self.store.tx() as tx:
            tx.put("room", "a", 1, "t")
            tx.put("room", "b", 1, "t")
            seen = tx.seq
        with self.store.tx() as tx:
            tx.put("room", "a", 2, "t")
            self.assertTrue(tx.remove("room", "b", "t"))
            self.assertFalse(tx.remove("room", "b", "t"), "a removed piece is removed once")
            self.assertEqual(tx.changed(["room"], seen), [("room", "a"), ("room", "b")])
            self.assertEqual(tx.keys("room"), ["a"])
            self.assertIsNone(tx.get("room", "b"))
            old, new = tx.db.execute("SELECT old_hash, new_hash FROM journal WHERE key='b' ORDER BY seq DESC").fetchone()
        self.assertIsNotNone(old)
        self.assertIsNone(new)

    def test_a_rolled_back_step_leaves_cursor_and_pieces_as_before(self):
        with self.store.tx() as tx:
            tx.put("room", "a", 1, "t")
            tx.set_step("s", "code1")
            tx.set_made("s", "a", [("out", "x")])
        with self.assertRaises(RuntimeError):
            with self.store.tx() as tx:
                tx.put("room", "a", 2, "t")
                tx.set_step("s", "code2")
                tx.set_made("s", "a", [("out", "y")])
                raise RuntimeError("the step failed")
        with self.store.tx() as tx:
            self.assertEqual(tx.get("room", "a"), 1)
            self.assertEqual(tx.step("s")["code"], "code1")
            self.assertEqual(tx.made("s", "a"), [("out", "x")])

    def test_the_outputs_index(self):
        with self.store.tx() as tx:
            tx.set_made("facts", "a", [("fact", "rr:a>b")])
            tx.set_made("facts", "b", [("fact", "rr:a>b"), ("fact", "rr:b>c")])
            self.assertEqual(tx.makers("facts", "fact", "rr:a>b"), ["a", "b"])
            tx.set_made("facts", "b", [("fact", "rr:b>c")])
            self.assertEqual(tx.makers("facts", "fact", "rr:a>b"), ["a"])
            tx.unmake("facts", "fact", "rr:b>c")
            self.assertEqual(tx.made("facts", "b"), [])

    def test_a_new_store_has_seen_nothing(self):
        with self.store.tx() as tx:
            self.assertEqual(tx.step("people"), {"code": None, "seen": -1})

    def test_where_the_store_lives(self):
        saved = os.environ.pop(store_mod.ENV, None)
        try:
            path = store_mod.store_path(os.path.join("somewhere", "mume3d-x"))
            self.assertEqual(path.split(os.sep)[-3:], ["bake-store", "mume3d-x", "pieces.sqlite"])
            os.environ[store_mod.ENV] = os.path.join(self.tmp.name, "own.sqlite")
            self.assertEqual(store_mod.store_path(), os.path.join(self.tmp.name, "own.sqlite"))
        finally:
            os.environ.pop(store_mod.ENV, None)
            if saved is not None:
                os.environ[store_mod.ENV] = saved


if __name__ == "__main__":
    unittest.main()
