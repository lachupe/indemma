"""The land stages' small inputs as store pieces (FEAT.517): relief (1r), reading facts (2), settle_input and census_storyoff (4).
Each kind has one registered recipe writer that survives begin()'s orphan drop, puts are read-on-write with stale removals, and
steps 1r, 2, 4 write no intermediate handoff files while steps 5 and 7 declare the four store kinds.

    python3 -m unittest tests.test_small_inputs_pieces
"""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import bake_store_driver, recipe  # noqa: E402
from bake.inputs import bake_facts_step
from bake.shared import step_pieces  # noqa: E402
from bake.shared.store import Store  # noqa: E402


class SmallInputsPieces(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.path = os.path.join(scratch.name, "pieces.sqlite")
        self.store = Store(self.path)
        self.addCleanup(self.store.close)

    def test_every_writer_is_a_recipe_writer_and_survives_begin(self):
        for writer, kind, key in (("relief", step_pieces.RELIEF, "misty-block"),
                                  ("facts", step_pieces.FACT, "f1"),
                                  (bake_facts_step.NAME, step_pieces.SETTLE, "natural"),
                                  (bake_facts_step.NAME, step_pieces.CENSUS, "rooms")):
            self.assertTrue(bake_store_driver.recipe_writer(writer), writer)
            with self.store.tx() as tx:
                tx.put(kind, key, {"v": 1}, writer)
        with self.store.tx() as tx:
            tx.drop_orphan_kinds(bake_store_driver.recipe_writer)
        self.assertEqual(step_pieces.relief("misty-block", self.path), {"v": 1})
        self.assertEqual(step_pieces.reading_facts(self.path), [{"v": 1}])
        self.assertEqual(step_pieces.document(step_pieces.SETTLE, self.path), {"natural": {"v": 1}})
        self.assertEqual(step_pieces.document(step_pieces.CENSUS, self.path), {"rooms": {"v": 1}})

    def test_put_sections_is_read_on_write_and_removes_stale_keys(self):
        with self.store.tx() as tx:
            self.assertEqual(step_pieces.put_sections(tx, step_pieces.SETTLE, {"a": 1, "b": 2}, bake_facts_step.NAME), 2)
        with self.store.tx() as tx:
            self.assertEqual(step_pieces.put_sections(tx, step_pieces.SETTLE, {"a": 1, "b": 2}, bake_facts_step.NAME), 0)
        with self.store.tx() as tx:
            self.assertEqual(step_pieces.put_sections(tx, step_pieces.SETTLE, {"a": 1}, bake_facts_step.NAME), 1)
        self.assertEqual(step_pieces.document(step_pieces.SETTLE, self.path), {"a": 1})

    def test_kinds_digest_moves_only_when_bytes_move(self):
        with self.store.tx() as tx:
            step_pieces.put_sections(tx, step_pieces.SETTLE, {"a": 1}, bake_facts_step.NAME)
        first = step_pieces.kinds_digest((step_pieces.SETTLE,), self.path)
        with self.store.tx() as tx:
            step_pieces.put_sections(tx, step_pieces.SETTLE, {"a": 1}, bake_facts_step.NAME)
        self.assertEqual(step_pieces.kinds_digest((step_pieces.SETTLE,), self.path), first)
        with self.store.tx() as tx:
            step_pieces.put_sections(tx, step_pieces.SETTLE, {"a": 2}, bake_facts_step.NAME)
        self.assertNotEqual(step_pieces.kinds_digest((step_pieces.SETTLE,), self.path), first)

    def test_recipe_declares_pieces_only_and_no_handoff_files(self):
        self.assertEqual(recipe.RELEASE_STEPS["1r"].writes, (("store", "relief"),))
        self.assertEqual(recipe.RELEASE_STEPS["2"].writes, (("store", "fact"), ("store", "facts.code")))
        self.assertEqual(recipe.RELEASE_STEPS["4"].writes, (("store", "settle_input"), ("store", "census_storyoff")))
        for reader in ("5", "7"):
            for kind in (step_pieces.RELIEF, step_pieces.FACT, step_pieces.SETTLE, step_pieces.CENSUS):
                self.assertIn(("store", kind), recipe.RELEASE_STEPS[reader].reads, (reader, kind))


if __name__ == "__main__":
    unittest.main()
