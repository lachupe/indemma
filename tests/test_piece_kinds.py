"""FIX.990: a piece kind has one writer, a step of the recipe; bake begin drops a kind whose writer is no recipe step.

    python3 -m unittest tests.test_piece_kinds
"""
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import bake_store_driver, recipe, step_folders  # noqa: E402
from bake.inputs import ingest  # noqa: E402
from bake.shared import manifest, paths  # noqa: E402
from bake.shared import store as store_mod  # noqa: E402


class Readers(unittest.TestCase):
    def test_index_follows_replacement_deletion_and_rollback_without_scanning(self):
        with tempfile.TemporaryDirectory() as folder:
            store = store_mod.Store(os.path.join(folder, "pieces.sqlite"))
            self.addCleanup(store.close)
            with store.tx() as tx:
                tx.put("reads", "one", ["old", "missing"], "a")
                tx.put("reads", "two", ["old"], "a")
                tx.refresh_index("reads", lambda value: value)
                self.assertEqual(tx.readers("reads", {"old"}), {"one", "two"})
            with self.assertRaises(InterruptedError), store.tx() as tx:
                tx.remove("reads", "one", "a")
                tx.refresh_index("reads", lambda value: value)
                raise InterruptedError
            with store.tx() as tx:
                self.assertEqual(tx.readers("reads", {"missing"}), {"one"})
                tx.put("reads", "one", ["new"], "a")
                tx.remove("reads", "two", "a")
                seen = []
                tx.refresh_index("reads", lambda value: seen.append(value) or value)
                self.assertEqual(seen, [["new"]])
                self.assertEqual(tx.readers("reads", {"new"}), {"one"})
                self.assertEqual(tx.readers("reads", {"missing", "old"}), set())
            with store.tx() as tx:
                tx.refresh_index("reads", mock.Mock(side_effect=AssertionError))
                self.assertEqual(tx.readers("reads", {"new"}), {"one"})


class RecipeWriters(unittest.TestCase):
    def test_every_step_name_is_a_recipe_writer(self):
        names = [ingest.BY, "verify", "verify.sheet", "planes.land.join.banks", "land.land.trial-a", "solve_regions.land.real"]
        names += list(manifest.STEP_CODE)
        for name in names:
            self.assertTrue(bake_store_driver.recipe_writer(name), name)

    def test_a_retired_step_is_no_recipe_writer(self):
        for name in ("retired_step", "release_99", "land_retired.land.real"):
            self.assertFalse(bake_store_driver.recipe_writer(name), name)


class Drop(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.tmp.name, "pieces.sqlite")
        self.work = os.path.join(self.tmp.name, "work")
        store = store_mod.Store(self.path)
        try:
            with store.tx() as tx:
                tx.put("edge", "e1", {"a": 1}, "edges")
                tx.put("planes.land.join.banks", "b1", 2, "planes.land.join.banks")
                tx.put("retired_kind", "k1", 3, "retired_step")
                tx.put("retired_kind", "k2", 4, "retired_step")
                tx.set_made("retired_step", "call", [("retired_kind", "k1")])
                tx.set_made("edges", "map", [("edge", "e1")])
        finally:
            store.close()

    def tearDown(self):
        self.tmp.cleanup()

    def begin(self):
        with mock.patch.dict(os.environ, {paths.STORE_ENV: self.path}), mock.patch("bake.inputs.ingest.ingest"):
            bake_store_driver.begin("map.mm2", self.work, self.tmp.name)

    def test_begin_drops_a_retired_kind_and_keeps_owned_ones(self):
        self.begin()
        store = store_mod.Store(self.path, create=False)
        try:
            kinds = {row[0] for row in store.db.execute("SELECT DISTINCT kind FROM piece")}
            made = {row[0] for row in store.db.execute("SELECT DISTINCT kind FROM made")}
            journal = store.db.execute("SELECT COUNT(*) FROM journal WHERE kind='retired_kind'").fetchone()[0]
        finally:
            store.close()
        self.assertEqual(kinds, {"edge", "planes.land.join.banks"})
        self.assertEqual(made, {"edge"})
        self.assertEqual(journal, 2)

    def test_opening_the_store_drops_nothing(self):
        for create in (True, False):
            store = store_mod.Store(self.path, create=create)
            store.close()
        store = store_mod.Store(self.path, create=False)
        try:
            self.assertIn("retired_kind", store.reader().writers())
        finally:
            store.close()

    def test_the_drop_needs_a_write_transaction(self):
        store = store_mod.Store(self.path, create=False)
        try:
            with self.assertRaises(RuntimeError):
                store.reader().drop_orphan_kinds(bake_store_driver.recipe_writer)
        finally:
            store.close()

    def test_a_failed_ingest_drops_nothing(self):
        with mock.patch.dict(os.environ, {paths.STORE_ENV: self.path}), \
                mock.patch("bake.inputs.ingest.ingest", side_effect=RuntimeError("ingest failed")):
            with self.assertRaises(RuntimeError):
                bake_store_driver.begin("map.mm2", self.work, self.tmp.name)
        store = store_mod.Store(self.path, create=False)
        try:
            self.assertIn("retired_kind", store.reader().writers())
        finally:
            store.close()


class TwoOwners(unittest.TestCase):
    def test_a_second_writer_of_a_kind_fails(self):
        with tempfile.TemporaryDirectory() as folder:
            store = store_mod.Store(os.path.join(folder, "pieces.sqlite"))
            try:
                with store.tx() as tx:
                    tx.put("edge", "e1", 1, "edges")
                with self.assertRaises(store_mod.WrongOwner):
                    with store.tx() as tx:
                        tx.put("edge", "e2", 2, "layout")
                with self.assertRaises(store_mod.WrongOwner):
                    with store.tx() as tx:
                        tx.remove("edge", "e1", "layout")
                self.assertEqual(store.reader().writers(), {"edge": "edges"})
            finally:
                store.close()


class RecordedKinds(unittest.TestCase):
    """Bake reshaping's requirement 2: a kind a release step declares it reads or writes (bake/recipe.py Code.reads, Code.writes) has
    one writer, a recipe step, or bake begin drops it and every later step runs again. Read on this checkout's own store, read-only;
    skipped where it has not baked."""

    def test_every_declared_kind_has_one_recipe_writer(self):
        path = paths.bake_store()
        if not os.path.isfile(path):
            self.skipTest("this checkout has no piece store")
        store = store_mod.Store(path, create=False)
        try:
            reader = store.reader()
            writers = reader.writers()
            begun = store.db.execute("SELECT value FROM meta WHERE name='bake_begin'").fetchone()
            since = int(begun[0]) if begun else 0
            many = dict(store.db.execute("SELECT kind, group_concat(DISTINCT by) FROM journal WHERE seq>=? GROUP BY kind "
                                         "HAVING COUNT(DISTINCT by)>1", (since,)).fetchall())
            declared = {kind for tag in recipe.RELEASE_STEPS for kind in step_folders.kind_reads(tag) + step_folders.kind_writes(tag)}
        finally:
            store.close()
        if not declared:
            self.skipTest("no release step declares a store kind")
        held = sorted(kind for kind in declared if kind in writers)
        self.assertEqual({kind: many[kind] for kind in held if kind in many}, {}, "kinds with more than one writer since bake begin")
        self.assertEqual([kind for kind in held if not bake_store_driver.recipe_writer(writers[kind])], [],
                         "declared kinds whose writer is no recipe step: bake begin would drop them")


if __name__ == "__main__":
    unittest.main()
