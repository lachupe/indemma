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
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake import bake_store_driver, recipe  # noqa: E402
from bake.inputs import bake_facts_step  # noqa: E402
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
                                  ("facts", step_pieces.FACT, "f1"),
                                  (bake_facts_step.NAME, step_pieces.SETTLE, "natural"),
                                  (bake_facts_step.NAME, step_pieces.CENSUS, "rooms")):
            self.assertTrue(bake_store_driver.recipe_writer(writer), writer)
            with self.store.tx() as tx:
                tx.put(kind, key, {"v": 1}, writer)
        with self.store.tx() as tx:
            tx.drop_orphan_kinds(bake_store_driver.recipe_writer)
        self.assertEqual(step_pieces.relief("misty-block", self.path), {"v": 1})
        self.assertEqual(step_pieces.terrain_facts(self.path)["facts"], [{"v": 1}])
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
        self.assertEqual(recipe.RELEASE_STEPS["1t"].writes, (("store", "terrain_fact"), ("store", "terrain_fact_area")))
        self.assertEqual(recipe.RELEASE_STEPS["2"].writes, (("store", "fact"), ("store", "facts.code")))
        self.assertEqual(recipe.RELEASE_STEPS["4"].writes, (("store", "settle_input"), ("store", "census_storyoff")))
        for reader in ("5", "7"):
            for kind in (step_pieces.TERRAIN_FACT, step_pieces.TERRAIN_FACT_AREA, step_pieces.RELIEF, step_pieces.FACT, step_pieces.SETTLE, step_pieces.CENSUS):
                self.assertIn(("store", kind), recipe.RELEASE_STEPS[reader].reads, (reader, kind))

    def test_bake_facts_step_writes_settle_and_census_pieces_and_fails_without_inputs(self):
        from unittest import mock

        settle_stub = {"natural": {"1": "HILLS"}, "deck_fronts": {}}
        census_stub = {"map": "m", "rooms": {"1": {"rect": [0, 0, 1, 1]}}}

        with self.assertRaises(LookupError):
            bake_facts_step.run("map", self.path, say=lambda _: None)

        with self.store.tx() as tx:
            tx.put("layout_room", "meta", {"paths_drawn": True, "has_elevation": False}, "layout_rooms")
            tx.put("layout_room", "mume:1", {"frame": "", "cell": [0, 0, 0], "centre": [0.0, 0.0], "size": [1.0, 1.0]}, "layout_rooms")
            for k in ("storeys", "dropped", "squeezed", "occupied"):
                tx.put("layout_storey", k, {} if k in ("storeys", "dropped") else [], "layout_rooms")
            for k, v in (("bridges", []), ("decks", {}), ("under", []), ("afloat", []), ("over_by_hand", []),
                         ("frames", {}), ("spaces", {}), ("house_floors", []), ("land", {}),
                         ("way_down_reach", 1.7), ("way_hole_margin", 0.5)):
                tx.put("layout_land", k, v, "layout_rooms")
            tx.put("room_fact", "mume:1", {"deathtrap": False, "waded": False, "natural_terrain": "HILLS"}, "rooms")

        fake_cat = mock.Mock(ids={"mume:1": "1"}, rooms={"1": {"name": "Hill", "fields": {}, "exits": {}, "coord": (0, 0, 0)}})
        with mock.patch.object(bake_facts_step.Catalogue, "read", return_value=fake_cat), \
                mock.patch.object(bake_facts_step, "build", return_value=(settle_stub, census_stub)):
            self.assertEqual(bake_facts_step.run("map", self.path, say=lambda _: None), (2, 2))
            self.assertEqual(bake_facts_step.run("map", self.path, say=lambda _: None), (0, 0))
        self.assertEqual(step_pieces.document(step_pieces.SETTLE, self.path), settle_stub)
        self.assertEqual(step_pieces.document(step_pieces.CENSUS, self.path), census_stub)

    def test_load_relief_reads_from_store_and_exits_cleanly_without_store(self):
        from unittest import mock
        from bake.land import knowledge
        doc = {"area": "hills", "with": [], "inputs": {"map": {"file": "m", "sha1": "abc"}},
               "rooms": {"mume:1": {"height": 5.0}}, "ring": [], "climbs": [], "cues": []}
        with self.store.tx() as tx:
            step_pieces.put_sections(tx, step_pieces.RELIEF, {"hills": doc}, "relief")
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path}):
            got = knowledge.load_relief("hills", "abc", {"mume:1": "1"})
            self.assertEqual(got["heights"], {"1": 5.0})
            self.assertEqual(got["file"], "store:relief")
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path + ".missing"}):
            with self.assertRaises(SystemExit):
                knowledge.load_relief("hills", "abc", {"mume:1": "1"})

    def test_story_cache_base_parts_moves_when_store_pieces_move(self):
        import argparse
        from unittest import mock
        from bake.shared import story_cache
        args = argparse.Namespace(story_passes=2, no_census=False)
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path}):
            with self.store.tx() as tx:
                step_pieces.put_sections(tx, step_pieces.SETTLE, {"natural": {"1": "HILLS"}}, bake_facts_step.NAME)
            first = story_cache.base_parts(args, {})
            with self.store.tx() as tx:
                step_pieces.put_sections(tx, step_pieces.SETTLE, {"natural": {"1": "FIELD"}}, bake_facts_step.NAME)
            second = story_cache.base_parts(args, {})
            self.assertNotEqual(first, second)

    def test_readings_and_world_bake_refuse_missing_or_unrun_store_pieces(self):
        import argparse
        from unittest import mock
        from bake.land import readings
        import world_bake
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path}):
            with self.assertRaisesRegex(SystemExit, "step 2"):
                readings.read_reading_facts("map")
            with self.assertRaisesRegex(SystemExit, "step 4"):
                world_bake.settle_of(argparse.Namespace(no_settle=False))
            with self.assertRaisesRegex(SystemExit, "step 4"):
                world_bake.census_of(argparse.Namespace(no_census=False))
            self.assertIsNone(world_bake.settle_of(argparse.Namespace(no_settle=True)))
            self.assertIsNone(world_bake.census_of(argparse.Namespace(no_census=True)))
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.path + ".missing"}):
            with self.assertRaisesRegex(SystemExit, "step 2"):
                readings.read_reading_facts("map")


if __name__ == "__main__":
    unittest.main()
