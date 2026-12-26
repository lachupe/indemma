"""Step 7's edge table as a store piece (FEAT.586): the world bake's tail stage puts edges.json.gz's bytes (world_io.put_files(), kind
world_edges.<stage>, writer land.world_edges, a step of the recipe so begin() keeps it), and release steps 7s, 7k and 8o read the table
there in place of the file in step 7's folder. The file stays in step 7's writes: step 8 reads it and steps 9-11 ship it.

    python3 -m unittest tests.test_world_edges
"""
# tier: fast
import gzip
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import bake_store_driver, recipe  # noqa: E402
from bake.cave_shell import rooms as shell_rooms  # noqa: E402
from bake.shared import paths, store as store_mod, world_io  # noqa: E402

TABLE = {"world": {"1": [-0.5, -0.5, 1, 1, 0]}, "frames": {}, "edges": []}


def table_bytes():
    return gzip.compress(json.dumps(TABLE).encode())


class Piece(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.tmp.name, "pieces.sqlite")
        self.store = store_mod.Store(self.path)

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def test_the_writer_is_a_step_of_the_recipe(self):
        self.assertEqual(world_io.piece_kind(world_io.EDGES, "world"), "world_edges.world")
        self.assertTrue(bake_store_driver.recipe_writer(world_io.piece_by(world_io.EDGES)))

    def test_put_and_read_back_byte_for_byte(self):
        self.assertEqual(world_io.put_files(self.store, {world_io.EDGES: table_bytes()}, "world")["changed"], 1)
        self.assertEqual(world_io.file_of(self.store.reader(), world_io.EDGES, "world"), table_bytes())
        self.assertEqual(world_io.parse_edges(world_io.file_of(self.store.reader(), world_io.EDGES, "world")), TABLE)
        self.assertEqual(world_io.put_files(self.store, {world_io.EDGES: table_bytes()}, "world")["same"], 1)

    def test_a_stage_without_the_piece_is_refused(self):
        with self.assertRaises(LookupError):
            world_io.file_of(self.store.reader(), world_io.EDGES, "world")

    def test_the_cave_shell_reads_the_piece_and_wants_a_ways_store_with_it(self):
        world_io.put_files(self.store, {world_io.EDGES: table_bytes()}, "world")
        self.store.close()
        with mock.patch.dict(os.environ, {paths.STORE_ENV: self.path}):
            self.assertEqual(world_io.edge_table(world_io.EdgesPiece("world")), TABLE)
        with self.assertRaises(ValueError):
            shell_rooms.records_source(world_io.EdgesPiece("world"))
        self.store = store_mod.Store(self.path)


class Recipe(unittest.TestCase):
    def test_step_7_puts_it_and_the_tail_and_8o_read_it_not_its_file(self):
        piece = ("store", world_io.piece_kind(world_io.EDGES, "world"))
        self.assertIn(piece, recipe.RELEASE_STEPS["7"].writes)
        self.assertIn("edges.json.gz", recipe.RELEASE_STEPS["7"].writes)
        for tag in ("7s", "7k", "8o"):
            self.assertIn(piece, recipe.RELEASE_STEPS[tag].reads, tag)
        readers = {tag for tag, step in recipe.RELEASE_STEPS.items() if ("7", "edges.json.gz") in step.reads}
        self.assertEqual(readers, {"7y", "7sy", "7ky", "8", "8y", "9", "10", "11"})


if __name__ == "__main__":
    unittest.main()
