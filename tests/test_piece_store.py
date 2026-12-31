"""The piece store's rules (bake/shared/store.py, option A, ADR 0256): read-on-write, removals as changes, one transaction a step.

    python3 -m unittest tests.test_piece_store
"""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import store as store_mod  # noqa: E402


class Store(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "pieces.sqlite"))

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def test_nested_set_members_stay_hashable(self):
        value = {"edges": {((2, 3), (4, 5)), ((1, 2), (3, 4))}}
        with self.store.tx() as tx:
            tx.put("k", "1", value, "source")
        self.assertEqual(self.store.reader().get("k", "1"), value)

    def test_infinity_and_nan_are_refused(self):
        for number in (float("inf"), float("-inf"), float("nan")):
            with self.assertRaises(ValueError), self.store.tx() as tx:
                tx.put("k", "1", {"at": [number]}, "source")
        self.assertIsNone(self.store.reader().get("k", "1"))

    def test_field_history_survives_rollback_and_untracked_writes_wake_every_reader(self):
        with self.store.tx() as tx:
            tx.put("r", "key", {"position": 2}, "map", fields=True)
            first = tx.seq
        with self.assertRaises(InterruptedError), self.store.tx() as tx:
            tx.put("r", "key", {"sky": "open"}, "map", fields=True)
            raise InterruptedError()
        with self.store.tx() as tx:
            tx.put("r", "key", {"position": 3}, "map", fields=True)
            self.assertFalse(tx.affects("r", "key", first, ("sky",)))
            self.assertTrue(tx.affects("r", "key", first, ("position",)))
        with self.store.tx() as tx:
            tx.put("r", "key", {"sky": "roofed"}, "map")
            self.assertTrue(tx.affects("r", "key", first, ("sky",)))
        with self.store.tx() as tx:
            tx.put("r", "key", {"sky": "roofed", "position": 4}, "map", fields=True)
            self.assertTrue(tx.affects("r", "key", first, ("sky",)))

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

    def test_one_owner_a_kind(self):
        """FEAT.517: two steps cannot mutate the same pieces one after another; the second raises and its transaction rolls back."""
        with self.store.tx() as tx:
            tx.put("land", "r1", 1, "stage1")
        with self.assertRaises(store_mod.WrongOwner) as caught:
            with self.store.tx() as tx:
                tx.put("land", "r2", 2, "stage2")
        self.assertEqual((caught.exception.owner, caught.exception.by), ("stage1", "stage2"))
        with self.store.tx() as tx:
            self.assertIsNone(tx.get("land", "r2"), "rolled back")
            with self.assertRaises(store_mod.WrongOwner):
                tx.remove("land", "r1", "stage2")

    def test_a_second_write_in_one_transaction(self):
        with self.assertRaises(store_mod.SecondWrite) as caught:
            with self.store.tx() as tx:
                tx.put("k", "a", 1, "t")
                tx.put("k", "a", 2, "t")
        self.assertEqual((caught.exception.first_by, caught.exception.second_by), ("t", "t"))
        with self.store.tx() as tx:
            self.assertIsNone(tx.get("k", "a"), "rolled back")
            tx.put("k", "a", 1, "t")
            tx.put("k", "a", 1, "t")
            self.assertEqual(tx.twice, 1, "the same bytes twice: counted, not a fault")
        with self.assertRaises(store_mod.SecondWrite):
            with self.store.tx() as tx:
                tx.put("k", "b", 1, "t")
                tx.remove("k", "b", "t")

    def test_put_bytes_is_read_on_write(self):
        with self.store.tx() as tx:
            self.assertTrue(tx.put_bytes("bin", "@0", b"\x00\x01", "t"))
        with self.store.tx() as tx:
            self.assertFalse(tx.put_bytes("bin", "@0", b"\x00\x01", "t"))
            self.assertEqual(tx.get_bytes("bin", "@0"), b"\x00\x01")
            self.assertEqual(tx.all_bytes("bin"), {"@0": b"\x00\x01"})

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

    def test_string_keys_rejects_non_string_keys_including_inside_lists(self):
        with self.assertRaises(TypeError):
            store_mod.canon({1: "a"})
        with self.assertRaises(TypeError):
            store_mod.canon([{"ok": [1, {2: "bad"}]}])

    def test_warm_hashes_tracks_same_put_bytes_and_remove(self):
        with self.store.tx() as tx:
            tx.put("room", "a", {"v": 1}, "t")
            tx.put("room", "c", {"v": 3}, "t")
            seq1 = tx.seq
        with self.store.tx() as tx:
            tx.warm_hashes([("room", "a"), ("room", "b"), ("room", "c")])
            self.assertFalse(tx.put_bytes("room", "a", store_mod.canon({"v": 1}), "t"))
            self.assertEqual(tx.puts["same"], 1)
            self.assertTrue(tx.put_bytes("room", "b", store_mod.canon({"v": 2}), "t"))
            self.assertFalse(tx.put_bytes("room", "b", store_mod.canon({"v": 2}), "t"))
            self.assertTrue(tx.remove("room", "c", "t"))
            self.assertIsNone(tx._hash("room", "c"))
        with self.store.tx() as tx:
            tx.warm_hashes([("room", "c")])
            self.assertTrue(tx.put_bytes("room", "c", store_mod.canon({"v": 3}), "t"))
            self.assertEqual(tx.get("room", "b"), {"v": 2})
            self.assertGreater(tx.seq, seq1)

    def test_transform_run_encoded_fields_and_deletions_over_300_calls(self):
        from unittest import mock

        from bake.inputs import input_view, transform
        from bake.shared import manifest

        active = {"keys": ["k%03d" % i for i in range(300)], "val": 1}

        def compute(calls, _tx, _got):
            return {("out", k): store_mod.Encoded(store_mod.canon({"x": active["val"], "k": k}))
                    for k in calls if k in active["keys"]}

        step = transform.Step("many", (), transform.PER_CALL, lambda _got: set(active["keys"]),
                              compute, lambda _kind, key, _val: (key,), lambda _tx, _got, say=print: None,
                              field_outputs=("out",))
        with mock.patch.object(manifest, "static_code", return_value={}), \
                mock.patch.object(manifest, "step_data", return_value=()), \
                mock.patch.object(input_view.Ingested, "keys", {}):
            first = transform.run(step, self.store, None, ingest=False, say=lambda _: None)
            self.assertEqual(first["changed"], 300)
            seen = self.store.reader().seq_now()
            self.assertEqual(self.store.reader().get_bytes("out", "k000"), store_mod.canon({"x": 1, "k": "k000"}))

            active["val"] = 2
            active["keys"] = ["k%03d" % i for i in range(250)]
            step2 = transform.Step("many", (), transform.PER_CALL, lambda _got: set(active["keys"]),
                                   compute, lambda _kind, key, _val: (key,), lambda _tx, _got, say=print: None,
                                   wakes=lambda _ch, _tx, _got: {"k%03d" % i for i in range(300)}, field_outputs=("out",))
            second = transform.run(step2, self.store, None, ingest=False, say=lambda _: None)
        self.assertEqual(second["changed"], 300)
        self.assertEqual(len(self.store.reader().keys("out")), 250)
        self.assertIsNone(self.store.reader().get("out", "k299"))
        self.assertEqual(self.store.reader().changed_fields("out", "k000", seen), {"x"})


if __name__ == "__main__":
    unittest.main()
