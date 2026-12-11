"""The piece store's rules (bake/shared/store.py, option A, ADR 0256): read-on-write, removals as changes, one transaction a step.

    python3 -m unittest tests.test_piece_store
"""
import os
import sys
import tempfile
import unittest
from contextlib import closing, redirect_stdout
from io import StringIO
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import manifest, store as store_mod  # noqa: E402
from bake import bake_store_driver  # noqa: E402
from bake.inputs import ingest  # noqa: E402


class Store(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "pieces.sqlite"))

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def test_an_equal_put_moves_no_seq(self):
        with self.store.tx() as tx:
            self.assertTrue(tx.put("room", "mume:1", {"b": 1, "a": {2, 1}}, "ingest"))
            first = tx.seq
        with self.store.tx() as tx:
            self.assertFalse(tx.put("room", "mume:1", {"a": {1, 2}, "b": 1}, "ingest"), "the same value in another order is the same bytes")
            self.assertEqual(tx.changed(["room"], first), [])
            self.assertEqual(tx.get("room", "mume:1"), {"a": {1, 2}, "b": 1})
            journal = tx.db.execute("SELECT COUNT(*) FROM journal").fetchone()[0]
        self.assertEqual(journal, 1)

    def test_one_owner_a_kind_even_before_the_first_piece(self):
        with self.assertRaises(store_mod.WrongOwner) as caught:
            with self.store.tx() as tx:
                tx.put("room", "a", 1, "people")
        self.assertEqual((caught.exception.owner, caught.exception.by), ("ingest", "people"))
        with self.store.tx() as tx:
            self.assertIsNone(tx.get("room", "a"))
            tx.put("room", "a", 1, "ingest")
            with self.assertRaises(store_mod.WrongOwner):
                tx.remove("room", "a", "people")

    def test_a_step_cannot_write_or_remove_an_undeclared_kind(self):
        with self.store.tx() as tx:
            for write, args in ((tx.put, ("value",)), (tx.put_bytes, (b"value",)), (tx.remove, ())):
                with self.subTest(write=write.__name__), self.assertRaises(store_mod.WrongOwner) as caught:
                    write("undeclared", "a", *args, "people")
                self.assertIsNone(caught.exception.owner)
            self.assertNotIn("undeclared", tx.kinds())

    def test_only_bake_begin_drops_orphans(self):
        with mock.patch.dict(manifest._PIECE_OWNERS, {"old_output": "people", "people": "previous_writer"}):
            with self.store.tx() as tx:
                tx.put("old_output", "a", 1, "people")
                tx.put("old_output", "b", 2, "people")
                tx.set_made("people", "a", [("old_output", "a"), ("people", "a")])
                tx.put("people", "a", 3, "previous_writer")
            with self.store.tx() as tx:
                tx.remove("old_output", "b", "people")
                seq = tx.seq
        path = self.store.path
        history = self.store.db.execute("SELECT COUNT(*) FROM journal").fetchone()[0]
        for create in (False, True):
            with self.subTest(create=create), closing(store_mod.Store(path, create=create)) as opened:
                reader = opened.reader()
                self.assertEqual(reader.get("old_output", "a"), 1)
                self.assertIn(("old_output", "a"), reader.made("people", "a"))
                self.assertEqual(opened.db.total_changes, 0)

        with mock.patch.object(bake_store_driver, "store_path", return_value=path), \
                mock.patch.object(ingest, "ingest") as ingest_map, redirect_stdout(StringIO()):
            ingest_map.side_effect = ValueError("invalid map")
            with self.assertRaisesRegex(ValueError, "invalid map"):
                bake_store_driver.begin("map", self.tmp.name, "out")
            self.assertEqual(self.store.reader().get("old_output", "a"), 1)
            ingest_map.side_effect = None
            for _ in range(2):
                self.assertEqual(bake_store_driver.begin("map", self.tmp.name, "out"), 0)
        tx = self.store.reader()
        self.assertNotIn("old_output", tx.kinds())
        self.assertEqual(tx.all("people"), {"a": 3})
        self.assertEqual(tx.made("people", "a"), [("people", "a")])
        self.assertEqual(tx.seqs(["people"]), {"people": seq - 1})
        self.assertEqual(self.store.db.execute("SELECT COUNT(*) FROM journal").fetchone()[0], history)
        with self.store.tx() as tx:
            self.assertEqual(tx.seq, seq + 3)
            self.assertTrue(tx.put("people", "a", 4, "people"))

    def test_bake_begin_drops_retired_namespaces(self):
        retired = {
            "planes.retired.plane": "planes.retired",
            "planes.retired.join.banks": "planes.retired.join.banks",
            "planes.retired.join_sheet.sheet": "planes.retired.join_sheet",
            "planes.retired.join_window.code": "planes.retired.join_window",
            "paint.retired.tile": "paint.retired",
            "cover_field.retired.code": "cover_field.retired",
            "land.retired.trial-a.area": "land.retired.trial-a",
            "solve_regions.retired.trial-b.window": "solve_regions.retired.trial-b",
            "release_retired.run": "release_retired",
        }
        with mock.patch.dict(manifest._PIECE_OWNERS, retired), self.store.tx() as tx:
            for kind, step in retired.items():
                tx.put(kind, "key", "old", step)
            tx.put("paint.world.tile", "key", "current", "paint.world")

        with self.store.tx() as tx:
            for kind, step in retired.items():
                with self.subTest(kind=kind), self.assertRaises(store_mod.WrongOwner):
                    tx.put(kind, "new", "stale", step)

        with mock.patch.object(bake_store_driver, "store_path", return_value=self.store.path), \
                mock.patch.object(ingest, "ingest"), redirect_stdout(StringIO()):
            bake_store_driver.begin("map", self.tmp.name, "out")
        self.assertEqual(self.store.reader().live_kinds(), ["paint.world.tile"])
        self.assertTrue(set(self.store.reader().kinds()).isdisjoint(retired))

    def test_a_second_write_in_one_transaction(self):
        with self.assertRaises(store_mod.SecondWrite) as caught:
            with self.store.tx() as tx:
                tx.put("room", "a", 1, "ingest")
                tx.put("room", "a", 2, "ingest")
        self.assertEqual((caught.exception.first_by, caught.exception.second_by), ("ingest", "ingest"))
        with self.store.tx() as tx:
            self.assertIsNone(tx.get("room", "a"), "rolled back")
            tx.put("room", "a", 1, "ingest")
            tx.put("room", "a", 1, "ingest")
            self.assertEqual(tx.twice, 1, "the same bytes twice: counted, not a fault")
        with self.assertRaises(store_mod.SecondWrite):
            with self.store.tx() as tx:
                tx.put("room", "b", 1, "ingest")
                tx.remove("room", "b", "ingest")

    def test_put_bytes_is_read_on_write(self):
        with self.store.tx() as tx:
            self.assertTrue(tx.put_bytes("room", "@0", b"\x00\x01", "ingest"))
        with self.store.tx() as tx:
            self.assertFalse(tx.put_bytes("room", "@0", b"\x00\x01", "ingest"))
            self.assertEqual(tx.get_bytes("room", "@0"), b"\x00\x01")
            self.assertEqual(tx.all_bytes("room"), {"@0": b"\x00\x01"})

    def test_a_change_and_a_removal_show_in_changed(self):
        with self.store.tx() as tx:
            tx.put("room", "a", 1, "ingest")
            tx.put("room", "b", 1, "ingest")
            seen = tx.seq
        with self.store.tx() as tx:
            tx.put("room", "a", 2, "ingest")
            self.assertTrue(tx.remove("room", "b", "ingest"))
            self.assertFalse(tx.remove("room", "b", "ingest"), "a removed piece is removed once")
            self.assertEqual(tx.changed(["room"], seen), [("room", "a"), ("room", "b")])
            self.assertEqual(tx.keys("room"), ["a"])
            self.assertIsNone(tx.get("room", "b"))
            old, new = tx.db.execute("SELECT old_hash, new_hash FROM journal WHERE key='b' ORDER BY seq DESC").fetchone()
        self.assertIsNotNone(old)
        self.assertIsNone(new)

    def test_a_rolled_back_step_leaves_cursor_and_pieces_as_before(self):
        with self.store.tx() as tx:
            tx.put("room", "a", 1, "ingest")
            tx.set_step("s", "code1")
            tx.set_made("s", "a", [("out", "x")])
        with self.assertRaises(RuntimeError):
            with self.store.tx() as tx:
                tx.put("room", "a", 2, "ingest")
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
