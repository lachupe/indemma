"""Checks bake/facts/terrain_facts.py (the bake's knowledge layer, not the TerrainFacts class) on its made-up map and match:
no fact of the Pandora map (it seeds positions only), slope cues, peak and river words, the validation, MapElevation's records, determinism. Needs no map file; the real run is
`bake/facts/terrain_facts.py --area=noc --report`. Also: the tool never writes the hand file.

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
# reads: world
import contextlib
import io
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
from bake.facts import terrain_facts  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class TerrainFacts(unittest.TestCase):
    def test_selftest(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            failures = terrain_facts.selftest()
        self.assertEqual(failures, [], out.getvalue())
        self.assertIn("selftest: passed", out.getvalue())

    def test_kinds_and_sources_are_the_plans(self):
        self.assertEqual(terrain_facts.KINDS, ("rise", "peak", "valley", "river", "storey"))
        self.assertNotIn("hand", terrain_facts.SOURCES)
        self.assertNotIn("pandora", terrain_facts.SOURCES)

    def test_hand_file_is_never_a_tool_output(self):
        with open(os.path.join(ROOT, "data/world/terrain_facts_hand.json"), encoding="utf-8") as handle:
            hand = json.load(handle)
        self.assertEqual(hand["schema"], 1)
        self.assertEqual(sorted(k for k in hand if k != "about"), ["facts", "height", "height_evidence", "schema", "veto"])  # height_evidence: the L1 pins (MAPEDIT.53) record their evidence beside the heights
        source = open(os.path.join(ROOT, "bake/facts/terrain_facts.py"), encoding="utf-8").read()
        self.assertNotIn("open(a.hand, 'w'", source)
        self.assertNotIn('open(a.hand, "w"', source)

    def test_step_1t_starts_no_godot_and_reads_3l_elevation_pieces(self):
        import tempfile
        from bake import recipe
        from bake.layout_rooms import transform_layout_rooms as layout
        from bake.shared import manifest
        from bake.shared.store import Store
        code = recipe.RELEASE_STEPS["1t"]
        self.assertEqual(code.godot, ())
        self.assertEqual(code.files, ())
        self.assertIn(("store", "area_mask"), code.reads)
        self.assertIn(("store", "layout_elevation"), code.reads)
        self.assertEqual(code.writes, (("store", "terrain_fact"), ("store", "terrain_fact_area")))
        self.assertIn(("store", "layout_elevation"), recipe.RELEASE_STEPS["3l"].writes)
        self.assertNotIn("terrain_facts_elevation", manifest.GODOT_CODE)
        self.assertNotIn("terrain_facts.json", manifest.OUTPUTS)
        self.assertFalse(hasattr(terrain_facts, "subprocess"))
        with tempfile.TemporaryDirectory() as tmp:
            store_file = os.path.join(tmp, "pieces.sqlite")
            store = Store(store_file)
            store.close()
            with contextlib.redirect_stderr(io.StringIO()):
                self.assertIsNone(terrain_facts.run_elevation([1], store_file=store_file))
            store = Store(store_file)
            try:
                with store.tx() as tx:
                    tx.put("layout_room", "meta", {"schema": layout.SCHEMA - 1, "paths_drawn": True, "has_elevation": True}, "layout_rooms")
                    tx.put("layout_elevation", "1|2", {"lower": "1", "upper": "2"}, "layout_rooms")
            finally:
                store.close()
            with contextlib.redirect_stderr(io.StringIO()):
                self.assertIsNone(terrain_facts.run_elevation([1], store_file=store_file))
            store = Store(store_file)
            try:
                with store.tx() as tx:
                    tx.put("layout_room", "meta", {"schema": layout.SCHEMA, "paths_drawn": True, "has_elevation": True}, "layout_rooms")
                    rec1 = {"lower": "1", "upper": "2", "group_kind": "terrain", "word": "cliff", "step": 3.0, "found": "cliff", "where": "the names", "sentence": "", "step_by": ""}
                    rec2 = {"lower": "8", "upper": "9", "group_kind": "shaft", "word": "rock", "step": 4.6, "found": "rock", "where": "the names", "sentence": "", "step_by": ""}
                    tx.put("layout_elevation", "1|2", rec1, "layout_rooms")
                    tx.put("layout_elevation", "8|9", rec2, "layout_rooms")
                    tx.set_step("layout_rooms", "code")
            finally:
                store.close()
            got = terrain_facts.run_elevation([1], store_file=store_file)
            self.assertEqual(len(got), 1)
            self.assertEqual((got[0]["lower"], got[0]["upper"]), ("1", "2"))

    def test_overlapping_masks_keep_first_area_ownership_and_store_roundtrip(self):
        import tempfile
        from bake.shared import step_pieces
        mm, k, masks = terrain_facts.synthetic()
        masks["second"] = dict(masks["tiny"], name="second", mask=[k[1], k[2], k[3]])
        bake_path = os.path.join(ROOT, "data/world/bake.json")
        hand = {"schema": 1, "facts": [], "veto": [], "height": {}}
        records = [{"upper": "2", "lower": "1", "group_kind": "terrain", "word": "cliff", "step": 3.0, "found": "cliff", "where": "the names"}]
        data, report = terrain_facts.generate(mm, k, masks, [{"name": "tiny", "step": 2.0}, {"name": "second", "step": 2.0}],
                                              hand, bake_path, records, "a" * 40)
        self.assertEqual(report["problems"], [])
        by_id = {f["id"]: f for f in data["facts"]}
        self.assertEqual(by_id["me:%s>%s" % (k[1], k[2])]["area"], "tiny")
        self.assertEqual(data["areas"]["second"]["facts"], 0)
        with tempfile.TemporaryDirectory() as tmp:
            store_file = os.path.join(tmp, "pieces.sqlite")
            first_f, first_a = terrain_facts.write_store(data, "a" * 40, store_file)
            self.assertEqual((first_f, first_a), (len(data["facts"]), 2))
            self.assertEqual(terrain_facts.write_store(data, "a" * 40, store_file), (0, 0))
            loaded = step_pieces.terrain_facts(store_file, require_step=True)
            self.assertEqual(loaded["map"], {"sha1": "a" * 40})
            self.assertEqual(loaded["areas"], data["areas"])
            self.assertEqual(loaded["facts"], data["facts"])
            records_changed = [dict(records[0], step=4.6)]
            data2, _ = terrain_facts.generate(mm, k, masks, [{"name": "tiny", "step": 2.0}, {"name": "second", "step": 2.0}],
                                              hand, bake_path, records_changed, "a" * 40)
            changed_f, changed_a = terrain_facts.write_store(data2, "a" * 40, store_file)
            self.assertEqual(changed_f, 1)
            self.assertEqual(changed_a, 0)
            reloaded = {f["id"]: f for f in step_pieces.terrain_facts(store_file)["facts"]}
            self.assertEqual(reloaded["me:%s>%s" % (k[1], k[2])]["value"], 4.6)

    def test_changed_terrain_fact_moves_story_cache_and_knowledge_reads_store(self):
        import argparse
        import tempfile
        from unittest import mock
        from bake.land import knowledge
        from bake.shared import story_cache
        mm, k, masks = terrain_facts.synthetic()
        bake_path = os.path.join(ROOT, "data/world/bake.json")
        hand = {"schema": 1, "facts": [], "veto": [], "height": {}}
        records = [{"upper": "2", "lower": "1", "group_kind": "terrain", "word": "cliff", "step": 3.0, "found": "cliff", "where": "the names"}]
        data, _ = terrain_facts.generate(mm, k, masks, [{"name": "tiny", "step": 2.0}], hand, bake_path, records, "a" * 40)
        with tempfile.TemporaryDirectory() as tmp:
            store_file = os.path.join(tmp, "pieces.sqlite")
            terrain_facts.write_store(data, "a" * 40, store_file)
            args = argparse.Namespace(story_passes=2, no_census=False)
            with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": store_file}):
                before = story_cache.base_parts(args, {})
                data2, _ = terrain_facts.generate(mm, k, masks, [{"name": "tiny", "step": 2.0}], hand, bake_path,
                                                  [dict(records[0], step=4.6)], "a" * 40)
                terrain_facts.write_store(data2, "a" * 40, store_file)
                after = story_cache.base_parts(args, {})
                self.assertNotEqual(before, after)
            areas_file = os.path.join(tmp, "areas.json")
            with open(areas_file, "w", encoding="utf-8") as handle:
                json.dump({"areas": [{"name": "tiny", "kind": "surface", "draft": False}]}, handle)
            hand_file = os.path.join(tmp, "hand.json")
            with open(hand_file, "w", encoding="utf-8") as handle:
                json.dump(hand, handle)
            rooms = {str(i): {"id": str(i)} for i in mm}
            with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": store_file}), \
                    mock.patch.object(knowledge, "sha1_of", return_value="a" * 40), \
                    mock.patch("bake.inputs.pandora_survey.load_mmapper", return_value=mm):
                layer = knowledge.load_layer(rooms, "/fake/map", ["tiny"],
                                             {"areas": areas_file, "hand": hand_file},
                                             {}, masks=masks)
                me = [f for f in layer["areas"][0]["facts"] if f["id"].startswith("me:")]
                self.assertEqual(len(me), 1)
                self.assertEqual(me[0]["value"], 4.6)
            with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": store_file}), \
                    mock.patch.object(knowledge, "sha1_of", return_value="b" * 40), \
                    mock.patch("bake.inputs.pandora_survey.load_mmapper", return_value=mm):
                with self.assertRaises(SystemExit):
                    knowledge.load_layer(rooms, "/fake/map", ["tiny"],
                                         {"areas": areas_file, "hand": hand_file},
                                         {}, masks=masks)


if __name__ == "__main__":
    unittest.main()
