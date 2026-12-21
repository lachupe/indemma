"""The land stages' small inputs as store pieces (FEAT.517): relief (1r), reading facts (2), and the settle input the land stages
make from the 3l and 3r pieces (bake/room_rules/settle_input.py). Each kind has one registered recipe writer that survives begin()'s orphan
drop, puts are read-on-write with stale removals, and steps 5 and 7 declare every store kind they read.

    python3 -m unittest tests.test_small_inputs_pieces
"""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake import bake_store_driver, recipe  # noqa: E402
from bake.room_rules import settle_input  # noqa: E402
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
                                  ("terrain_facts", step_pieces.TERRAIN_FACT, "rd:peak:mume:1"),
                                  ("terrain_facts", step_pieces.TERRAIN_FACT_AREA, "misty-block"),
                                  ("facts", step_pieces.FACT, "f1")):
            self.assertTrue(bake_store_driver.recipe_writer(writer), writer)
            with self.store.tx() as tx:
                tx.put(kind, key, {"v": 1}, writer)
        with self.store.tx() as tx:
            tx.drop_orphan_kinds(bake_store_driver.recipe_writer)
        self.assertEqual(step_pieces.relief("misty-block", self.path), {"v": 1})
        self.assertEqual(step_pieces.terrain_facts(self.path)["facts"], [{"v": 1}])
        self.assertEqual(step_pieces.reading_facts(self.path), [{"v": 1}])

    def test_the_retired_step_4_kinds_are_orphans_begin_drops(self):
        with self.store.tx() as tx:
            for kind in ("settle_input", "census_storyoff"):
                tx.put(kind, "natural", {"v": 1}, "bake_facts")
        self.assertFalse(bake_store_driver.recipe_writer("bake_facts"))
        with self.store.tx() as tx:
            self.assertEqual(tx.drop_orphan_kinds(bake_store_driver.recipe_writer), ["census_storyoff", "settle_input"])

    def test_put_sections_is_read_on_write_and_removes_stale_keys(self):
        with self.store.tx() as tx:
            self.assertEqual(step_pieces.put_sections(tx, step_pieces.RELIEF, {"a": 1, "b": 2}, "relief"), 2)
        with self.store.tx() as tx:
            self.assertEqual(step_pieces.put_sections(tx, step_pieces.RELIEF, {"a": 1, "b": 2}, "relief"), 0)
        with self.store.tx() as tx:
            self.assertEqual(step_pieces.put_sections(tx, step_pieces.RELIEF, {"a": 1}, "relief"), 1)
        self.assertEqual(step_pieces.document(step_pieces.RELIEF, self.path), {"a": 1})

    def test_kinds_digest_moves_only_when_bytes_move(self):
        with self.store.tx() as tx:
            step_pieces.put_sections(tx, step_pieces.RELIEF, {"a": 1}, "relief")
        first = step_pieces.kinds_digest((step_pieces.RELIEF,), self.path)
        with self.store.tx() as tx:
            step_pieces.put_sections(tx, step_pieces.RELIEF, {"a": 1}, "relief")
        self.assertEqual(step_pieces.kinds_digest((step_pieces.RELIEF,), self.path), first)
        with self.store.tx() as tx:
            step_pieces.put_sections(tx, step_pieces.RELIEF, {"a": 2}, "relief")
        self.assertNotEqual(step_pieces.kinds_digest((step_pieces.RELIEF,), self.path), first)

    def test_recipe_declares_pieces_only_and_no_handoff_files(self):
        self.assertEqual(recipe.RELEASE_STEPS["1r"].writes, (("store", "relief"),))
        self.assertEqual(recipe.RELEASE_STEPS["1t"].writes, (("store", "terrain_fact"), ("store", "terrain_fact_area")))
        self.assertEqual(recipe.RELEASE_STEPS["2"].writes, (("store", "fact"), ("store", "facts.code")))
        self.assertNotIn("4", recipe.RELEASE_STEPS)
        for reader in ("5", "7"):
            for kind in (step_pieces.TERRAIN_FACT, step_pieces.TERRAIN_FACT_AREA, step_pieces.RELIEF, step_pieces.FACT) + settle_input.KINDS:
                self.assertIn(("store", kind), recipe.RELEASE_STEPS[reader].reads, (reader, kind))

    def put_settle_inputs(self, natural="HILLS"):
        with self.store.tx() as tx:
            tx.put("layout_room", "meta", {"paths_drawn": True, "has_elevation": False}, "layout_rooms")
            tx.put("layout_room", "mume:1", {"frame": "", "cell": [0, 0, 0], "centre": [0.0, 0.0], "size": [1.0, 1.0]}, "layout_rooms")
            for k in settle_input.STOREY_SECTIONS:
                tx.put("layout_storey", k, {} if k in ("storeys", "dropped") else [], "layout_rooms")
            for k, v in (("bridges", []), ("decks", {}), ("under", []), ("afloat", []), ("over_by_hand", []),
                         ("frames", {}), ("spaces", {}), ("house_floors", []), ("built_floors", []), ("land", {}),
                         ("way_down_reach", 1.7), ("way_hole_margin", 0.5)):
                tx.put("layout_land", k, v, "layout_rooms")
            tx.put("room_fact", "mume:1", {"deathtrap": False, "waded": False, "natural_terrain": natural}, "rooms")

    def catalogue(self):
        from unittest import mock
        return mock.Mock(ids={"mume:1": "1"}, rooms={"1": {"name": "Hill", "fields": {}, "exits": {}, "coord": (0, 0, 0)}},
                         field=lambda rid, key, fallback="": fallback)

    def test_the_settle_input_is_made_from_the_layout_and_room_fact_pieces_and_refused_without_them(self):
        from unittest import mock
        from bake.room_rules.room_facts.catalogue import Catalogue
        with mock.patch.object(Catalogue, "read", return_value=self.catalogue()):
            with self.assertRaises(settle_input.NoSettleInput):
                settle_input.document("map", self.path)
            self.put_settle_inputs()
            doc = settle_input.document("map", self.path)
        self.assertEqual(doc["natural"], {"1": "HILLS"})
        self.assertEqual(doc["surface_ids"], ["1"])
        self.assertEqual(doc["cells"], {"1": [0, 0, 0]})
        self.assertEqual(doc["way_down_reach"], 1.7)

    def test_only_a_surface_cell_move_changes_the_land_input_but_all_moves_reach_layout(self):
        from unittest import mock
        from bake.room_rules.room_facts.catalogue import Catalogue
        self.put_settle_inputs()

        def place(frame, realised, x):
            room = {"frame": frame, "realised": realised, "cell": [x, 0, 0], "centre": [x, 0], "size": [1, 1]}
            with self.store.tx() as tx:
                tx.put("layout_room", "mume:1", room, "layout_rooms")
            self.assertEqual(settle_input.layout_rects("map", self.path)["1"]["cell"], [x, 0, 0])
            return step_pieces.digest(settle_input.document("map", self.path))

        with mock.patch.object(Catalogue, "read", return_value=self.catalogue()):
            self.assertNotEqual(place("", False, 0), place("", False, 1))
            for frame, realised in (("inside", False), ("", True)):
                with self.subTest(frame=frame, realised=realised):
                    self.assertEqual(place(frame, realised, 0), place(frame, realised, 1))

    def test_load_relief_reads_from_store_and_exits_cleanly_without_store(self):
        from unittest import mock
        from bake.land import knowledge
        doc = {"area": "hills", "with": [], "inputs": {"map": {"file": "m"}},
               "rooms": {"mume:1": {"height": 5.0, "at": [1, 2], "name": "a", "terrain": "HILLS"}}, "ring": [], "climbs": [], "cues": []}
        rooms = {"1": {"x": 1, "y": 2, "name": "a", "terrain": "HILLS"}}
        with self.store.tx() as tx:
            step_pieces.put_sections(tx, step_pieces.RELIEF, {"hills": doc}, "relief")
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path}):
            got = knowledge.load_relief("hills", {"mume:1": "1"}, rooms)
            self.assertEqual(got["heights"], {"1": 5.0})
            self.assertEqual(got["file"], "store:relief")
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path + ".missing"}):
            with self.assertRaises(SystemExit):
                knowledge.load_relief("hills", {"mume:1": "1"}, rooms)

    def test_story_cache_base_parts_moves_when_the_settle_input_moves(self):
        import argparse
        from unittest import mock
        from bake.room_rules.room_facts.catalogue import Catalogue
        from bake.shared import story_cache
        args = argparse.Namespace(story_passes=2, no_settle=False, map="map")
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path}), \
                mock.patch.object(Catalogue, "read", return_value=self.catalogue()):
            self.put_settle_inputs("HILLS")
            first = story_cache.base_parts(args, {}, settle=settle_input.document("map", self.path))
            self.put_settle_inputs("FIELD")
            second = story_cache.base_parts(args, {}, settle=settle_input.document("map", self.path))
            self.assertNotEqual(first, second)

    def test_readings_and_world_bake_refuse_missing_or_unrun_store_pieces(self):
        import argparse
        from unittest import mock
        from bake.land import readings
        from bake import world_bake
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path}):
            with self.assertRaisesRegex(SystemExit, "step 2"):
                readings.read_reading_facts("map")
            with self.assertRaisesRegex(SystemExit, "step 3l"):
                world_bake.settle_of(argparse.Namespace(no_settle=False, map="map"))
            self.assertIsNone(world_bake.settle_of(argparse.Namespace(no_settle=True)))
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path + ".missing"}):
            with self.assertRaisesRegex(SystemExit, "step 2"):
                readings.read_reading_facts("map")


if __name__ == "__main__":
    unittest.main()
