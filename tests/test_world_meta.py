"""Step 7's world.json as a store piece (FEAT.586 slice 4A): the world bake's tail stage puts it (world_io.put_meta(), kind
world_meta.<stage>, writer land.world_meta, a step of the recipe so begin() keeps it), and release steps 7p, 7c and 7s read it through
WorldFolder(meta=...) in place of a world.json in step 7's folder, which step 7 no longer writes.

    python3 -m unittest tests.test_world_meta
"""
import json
import os
import sys
import tempfile
import unittest
import zlib

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import bake_store_driver, recipe  # noqa: E402
from bake.shared import sea_cells, store as store_mod, world_io  # noqa: E402
from bake.side_pieces import frame_land, side_city  # noqa: E402

META = {"box": {"west": 0, "north": 1}, "classes": {"width": 4, "height": 2, "texels_per_room": 2},
        "doors": {"list": [{"icon": "town", "cells": [[3, 4]]}, {"icon": "house", "cells": [[5, 6]]}]}}


def meta_bytes():
    return json.dumps(META, indent="\t").encode()


class Piece(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "pieces.sqlite"))

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def test_the_writer_is_a_step_of_the_recipe(self):
        self.assertEqual(world_io.meta_kind("world"), "world_meta.world")
        self.assertTrue(bake_store_driver.recipe_writer(world_io.META_BY))

    def test_put_and_read_back_byte_for_byte(self):
        moved = world_io.put_meta(self.store, meta_bytes(), "world")
        self.assertEqual(moved["changed"], 1)
        self.assertEqual(world_io.meta_of(self.store.reader(), "world"), meta_bytes())
        self.assertEqual(world_io.put_meta(self.store, meta_bytes(), "world")["same"], 1)

    def test_a_stage_without_the_piece_is_refused(self):
        with self.assertRaises(LookupError):
            world_io.meta_of(self.store.reader(), "world")


class Recipe(unittest.TestCase):
    def test_step_7_puts_it_and_the_tail_reads_it_not_its_file(self):
        piece = ("store", world_io.meta_kind("world"))
        self.assertIn(piece, recipe.RELEASE_STEPS["7"].writes)
        self.assertNotIn("world.json", recipe.RELEASE_STEPS["7"].writes)
        self.assertNotIn("world.var", recipe.RELEASE_STEPS["7"].writes)
        for tag in ("7p", "7c", "7s"):
            self.assertIn(piece, recipe.RELEASE_STEPS[tag].reads, tag)
            self.assertNotIn(("7", "world.json"), recipe.RELEASE_STEPS[tag].reads, tag)
        self.assertNotIn(("7", "side_kinds.json"), recipe.RELEASE_STEPS["7s"].reads)
        self.assertEqual(recipe.world_file("world.json"), ("7c", "world.json"))


class Folder(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.into = os.path.join(self.tmp.name, "in")
        self.out = os.path.join(self.tmp.name, "out")
        os.makedirs(self.into)
        os.makedirs(self.out)

    def tearDown(self):
        self.tmp.cleanup()

    def test_the_given_meta_is_world_json(self):
        world = world_io.WorldFolder(self.into, out=self.out, meta=meta_bytes())
        self.assertTrue(world.exists("world.json"))
        self.assertEqual(world.read_bytes("world.json"), meta_bytes())
        self.assertEqual(world.size("world.json"), len(meta_bytes()))
        self.assertEqual(world.meta, META)
        self.assertEqual(os.fspath(world), self.into)

    def test_a_world_json_written_into_out_wins(self):
        world = world_io.WorldFolder(self.into, out=self.out, meta=meta_bytes())
        world.dump("world.json", {"box": {"west": 9}})
        self.assertEqual(world.load("world.json"), {"box": {"west": 9}})

    def test_without_meta_or_file_nothing_is_made_up(self):
        world = world_io.WorldFolder(self.into)
        self.assertFalse(world.exists("world.json"))
        with self.assertRaises(FileNotFoundError):
            world.read_bytes("world.json")

    def test_the_side_readers_take_it(self):
        mask = np.array([[255, 0, 0, 0], [0, 0, 0, 255]], np.uint8)
        with open(os.path.join(self.into, sea_cells.MASK_FILE), "wb") as handle:
            handle.write(zlib.compress(mask.tobytes(), 9))
        world = world_io.WorldFolder(self.into, meta=meta_bytes())
        sea, box, per = frame_land.sea_mask(world)
        self.assertEqual(sea.tolist(), (mask >= 128).tolist())
        self.assertEqual((box, per), (META["box"], 2))
        self.assertIsNone(frame_land.sea_mask(self.into))
        self.assertEqual(side_city.town_cells(world.meta), {(3, 4)})


if __name__ == "__main__":
    unittest.main()
