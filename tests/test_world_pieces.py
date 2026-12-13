"""Step 7's world.json and surface.json as store pieces (FEAT.586): the world bake's tail stage puts them (world_io.put_files(), kinds
world_meta.<stage> and surface_doc.<stage>, writers steps of the recipe so begin() keeps them), and release steps 7p, 7v, 7c and 7s read
them through WorldFolder(given=...) or world_io.file_of() in place of the files in step 7's folder. Step 7 no longer writes world.json;
surface.json stays in its folder as the game's end result, read by no step of the tail.

    python3 -m unittest tests.test_world_pieces
"""
import json
import os
import sys
import tempfile
import unittest
import zlib
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import bake_store_driver, recipe  # noqa: E402
from bake.shared import sea_cells, store as store_mod, world_io  # noqa: E402
from bake.side_pieces import frame_land, side_bodies, side_city  # noqa: E402
from bake.ways import gate_pieces  # noqa: E402

META = {"box": {"west": 0, "north": 1}, "classes": {"width": 4, "height": 2, "texels_per_room": 2},
        "doors": {"list": [{"icon": "town", "cells": [[3, 4]]}, {"icon": "house", "cells": [[5, 6]]}]}}


SURFACE = {"lips": [{"id": "lip.a"}], "sockets": {"list": [
    {"id": "gem.a", "laid": True, "drawn": True, "replaces": ["sides"], "cells": [[1, 1]], "rooms": {"10": "on", "11": "beside"}}]}}


def meta_bytes():
    return json.dumps(META, indent="\t").encode()


def surface_bytes():
    return json.dumps(SURFACE).encode()


def given():
    return {world_io.META: meta_bytes(), world_io.SURFACE: surface_bytes()}


class Piece(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.tmp.name, "pieces.sqlite")
        self.store = store_mod.Store(self.path)

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def test_the_writers_are_steps_of_the_recipe(self):
        self.assertEqual(world_io.piece_kind(world_io.META, "world"), "world_meta.world")
        self.assertEqual(world_io.piece_kind(world_io.SURFACE, "world"), "surface_doc.world")
        for name in world_io.PIECES:
            self.assertTrue(bake_store_driver.recipe_writer(world_io.piece_by(name)), name)

    def test_put_and_read_back_byte_for_byte(self):
        moved = world_io.put_files(self.store, given(), "world")
        self.assertEqual(moved["changed"], 2)
        self.assertEqual(world_io.given_of(self.store.reader(), "world", (world_io.META, world_io.SURFACE)), given())
        self.assertEqual(world_io.put_files(self.store, given(), "world")["same"], 2)

    def test_a_stage_without_the_piece_is_refused(self):
        world_io.put_files(self.store, {world_io.META: meta_bytes()}, "world")
        with self.assertRaises(LookupError):
            world_io.file_of(self.store.reader(), world_io.SURFACE, "world")
        with self.assertRaises(LookupError):
            world_io.given_of(self.store.reader(), "world", (world_io.META, world_io.SURFACE))

    def test_step_7v_reads_the_sockets_from_the_piece(self):
        world_io.put_files(self.store, given(), "world")
        seen = []
        with mock.patch("bake.shared.store.store_path", return_value=self.path), \
                mock.patch.object(gate_pieces, "step", lambda store, sockets, say=print: seen.append(sockets)):
            gate_pieces.main(["--stage", "world"])
        self.assertEqual(seen, [SURFACE["sockets"]["list"]])

    def test_step_7v_without_the_piece_is_refused(self):
        with mock.patch("bake.shared.store.store_path", return_value=self.path):
            with self.assertRaises(LookupError):
                gate_pieces.main(["--stage", "world"])


class Recipe(unittest.TestCase):
    def test_step_7_puts_them_and_the_tail_reads_them_not_its_files(self):
        meta = ("store", world_io.piece_kind(world_io.META, "world"))
        surface = ("store", world_io.piece_kind(world_io.SURFACE, "world"))
        self.assertIn(meta, recipe.RELEASE_STEPS["7"].writes)
        self.assertIn(surface, recipe.RELEASE_STEPS["7"].writes)
        self.assertNotIn("world.json", recipe.RELEASE_STEPS["7"].writes)
        self.assertNotIn("world.var", recipe.RELEASE_STEPS["7"].writes)
        for tag in ("7p", "7c", "7s"):
            self.assertIn(meta, recipe.RELEASE_STEPS[tag].reads, tag)
            self.assertNotIn(("7", "world.json"), recipe.RELEASE_STEPS[tag].reads, tag)
        for tag in ("7p", "7v", "7s"):
            self.assertIn(surface, recipe.RELEASE_STEPS[tag].reads, tag)
        for tag in ("7p", "7v", "7c", "7s", "7k"):
            self.assertNotIn(("7", "surface.json"), recipe.RELEASE_STEPS[tag].reads, tag)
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
        world = world_io.WorldFolder(self.into, out=self.out, given={world_io.META: meta_bytes()})
        self.assertTrue(world.exists("world.json"))
        self.assertEqual(world.read_bytes("world.json"), meta_bytes())
        self.assertEqual(world.size("world.json"), len(meta_bytes()))
        self.assertEqual(world.meta, META)
        self.assertEqual(os.fspath(world), self.into)

    def test_a_world_json_written_into_out_wins(self):
        world = world_io.WorldFolder(self.into, out=self.out, given={world_io.META: meta_bytes()})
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
        world = world_io.WorldFolder(self.into, given={world_io.META: meta_bytes()})
        sea, box, per = frame_land.sea_mask(world)
        self.assertEqual(sea.tolist(), (mask >= 128).tolist())
        self.assertEqual((box, per), (META["box"], 2))
        self.assertIsNone(frame_land.sea_mask(self.into))
        self.assertEqual(side_city.town_cells(world.meta), {(3, 4)})

    def test_the_surface_readers_take_the_given_surface(self):
        world = world_io.WorldFolder(self.into, out=self.out, given=given())
        self.assertEqual(world_io.surface_of(world), SURFACE)
        self.assertEqual(side_bodies.lips_of(world), SURFACE["lips"])
        found = {}
        side_city.footprints(found, world)
        self.assertEqual(found["gem_sides"], [({(1, 1)}, {"10"})])
        self.assertEqual(found["town_cells"], {(3, 4)})

    def test_a_folder_without_surface_has_none(self):
        world = world_io.WorldFolder(self.into)
        self.assertIsNone(world_io.surface_of(world))
        self.assertEqual(side_bodies.lips_of(world), [])


if __name__ == "__main__":
    unittest.main()
