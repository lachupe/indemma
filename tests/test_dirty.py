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
        self.assertTrue(d.checkpoint())
        d.put("out", "y", b"y1")
        d.close()

    def test_a_stopped_run_keeps_its_checkpoint_and_the_next_extends_it(self):
        self.stopped()
        self.assertEqual(self.store.reader().get_bytes("out", "x"), b"x1")
        self.assertIsNone(self.store.reader().get_bytes("out", "y"))
        self.assertEqual(self.store.reader().step("s")["code"], None)
        d = self.dirty()
        self.assertTrue(d.resuming)
        self.assertIs(d.keys("edge"), ALL)
        self.assertEqual(d.resumed("out"), {"x"})
        d.put("out", "y", b"y1")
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
        d.checkpoint()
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

    def test_forget_drops_the_checkpoint(self):
        self.stopped()
        with self.store.tx() as tx:
            tx.forget(["s"])
        self.assertEqual(self.held_rows(), (0, 0))
        self.assertFalse(self.dirty().resuming)

    def test_checkpoints_count_in_done(self):
        d = self.dirty()
        d.put("out", "x", b"x1")
        d.checkpoint()
        d.put("out", "y", b"y1")
        self.assertEqual(d.done()["changed"], 2)


if __name__ == "__main__":
    unittest.main()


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
            def export(tx, got, out, say=print):
                return len(tx.keys("o"))

        got = mock.Mock(keys={})
        s = store_mod.Store(store_mod.store_path())
        with mock.patch.object(transform.ingest_mod, "ingest", return_value=got), codes({"tt": "c1"}):
            transform.run(T, s, "m", "o", say=lambda *a: None)
            transform.run(T, s, "m", "o", say=lambda *a: None)
            self.assertEqual(T.computed, 1, "the second run computed nothing")
            with s.tx() as tx:
                tx.put_bytes("k", "a", b"1", "ingest")
            transform.run(T, s, "m", "o", say=lambda *a: None)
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
