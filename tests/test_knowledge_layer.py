"""The knowledge layer (bake/land/knowledge.py load_layer()) applies every area asked of it or stops the bake: by default every area
that is not a draft, so terrain facts or area masks naming rooms the map has not, or an area step 1m found faulty,
never leaves a bake without the hand's areas (pkg28, 2026-12-11: the seed rooms changed the map, the match stayed, and the bake ran on
with no area at all).

    python3 -m unittest tests.test_knowledge_layer
"""
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]

from bake.land.knowledge import load_layer  # noqa: E402
from bake.shared import map_seed  # noqa: E402
from bake.shared.store import Store  # noqa: E402


class AreasAskedAreApplied(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        rooms = [map_seed.Room(map_seed.room_key(room_id, str(100 + room_id)),
                               [("id", str(room_id)), ("name", f"Room {room_id}"), ("coord", f"{room_id} 0 0")])
                 for room_id in range(4)]
        self.map = self.root / "map"
        map_seed.write(self.map, map_seed.Seed([], rooms, []))
        self.rooms = {str(room_id): {} for room_id in range(4)}
        self.paths = {name: str(self.root / f"{name}.json") for name in ("areas", "hand", "relief")}
        self.write("areas", {"areas": [{"name": "hills", "kind": "surface"}, {"name": "sketch", "kind": "surface", "draft": True}]})
        self.store_file = str(self.root / "pieces.sqlite")
        patch = mock.patch.dict(os.environ, {"MUME_BAKE_STORE": self.store_file})
        patch.start()
        self.addCleanup(patch.stop)
        self.facts([])
        self.masks = {"hills": {"ok": True, "mask": [map_seed.room_key(0, "100")], "border": []}}

    def facts(self, rows):
        from bake.shared import step_pieces
        store = Store(self.store_file)
        try:
            with store.tx() as tx:
                step_pieces.put_sections(tx, step_pieces.TERRAIN_FACT, {row["id"]: row for row in rows}, "terrain_facts")
                tx.set_step("terrain_facts", "schema 1")
        finally:
            store.close()

    def fact(self, a, b):
        return {"id": "rd:cue:%s>%s" % (a, b), "kind": "rise", "a": a, "b": b, "value": 1.0, "sigma": 1.5,
                "source": "room_desc", "evidence": "x", "area": "hills"}

    def write(self, name, data):
        Path(self.paths[name]).write_text(json.dumps(data))

    def layer(self, wanted):
        return load_layer(self.rooms, str(self.map), wanted, self.paths, {}, self.masks)

    def test_masks_of_another_map_stop_the_default_bake(self):
        self.masks["hills"]["mask"] = ["mume:999999"]
        with self.assertRaisesRegex(SystemExit, "name rooms this map has not"):
            self.layer(None)

    def test_facts_naming_rooms_the_map_has_not_stop_the_default_bake(self):
        self.facts([self.fact(map_seed.room_key(0, "100"), "mume:999999")])
        with self.assertRaisesRegex(SystemExit, "names rooms this map has not"):
            self.layer(None)

    def test_facts_of_this_maps_rooms_are_read_whatever_file_they_were_made_from(self):
        self.facts([self.fact(map_seed.room_key(0, "100"), map_seed.room_key(1, "101"))])
        hills = [area for area in self.layer(None)["areas"] if area["name"] == "hills"][0]
        self.assertEqual([(f["a"], f["b"]) for f in hills["facts"]], [("0", "1")])

    def test_a_store_step_1t_has_not_run_in_stops_the_default_bake(self):
        os.remove(self.store_file)
        Store(self.store_file).close()
        with self.assertRaisesRegex(SystemExit, "step 1t"):
            self.layer(None)

    def test_an_area_step_1m_found_faulty_stops_the_default_bake(self):
        self.masks["hills"] = {"ok": False, "message": "the mask is empty", "mask": [], "border": []}
        with self.assertRaisesRegex(SystemExit, "hills: the mask is empty"):
            self.layer(None)

    def test_a_missing_mask_stops_the_default_bake(self):
        self.masks = {}
        with self.assertRaisesRegex(SystemExit, "hills: no area mask"):
            self.layer(None)

    def test_none_bakes_without_the_layer(self):
        self.masks = {"hills": {"ok": True, "mask": ["mume:999999"], "border": []}}
        layer = self.layer([])
        self.assertEqual((layer["areas"], layer["report"]["applied"]), ([], []))

    def test_the_default_applies_every_area_but_the_drafts(self):
        layer = self.layer(None)
        self.assertEqual(layer["report"]["applied"], ["hills"])
        self.assertIn("sketch", layer["report"]["not_applied"])


if __name__ == "__main__":
    unittest.main()
