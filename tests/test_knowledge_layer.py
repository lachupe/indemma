"""The knowledge layer (bake/land/knowledge.py load_layer()) applies every area asked of it or stops the bake: by default every area
that is not a draft, so a facts file made from another map, area masks naming rooms the map has not, or an area step 1m found faulty,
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
from bake.shared.common import sha1_of  # noqa: E402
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
        self.stamp(sha1_of(str(self.map)))
        self.masks = {"hills": {"ok": True, "mask": [map_seed.room_key(0, "100")], "border": []}}

    def stamp(self, sha1):
        store = Store(self.store_file)
        try:
            with store.tx() as tx:
                tx.set_step("terrain_facts", sha1)
        finally:
            store.close()

    def write(self, name, data):
        Path(self.paths[name]).write_text(json.dumps(data))

    def layer(self, wanted):
        return load_layer(self.rooms, str(self.map), wanted, self.paths, {}, self.masks)

    def test_masks_of_another_map_stop_the_default_bake(self):
        self.masks["hills"]["mask"] = ["mume:999999"]
        with self.assertRaisesRegex(SystemExit, "name rooms this map has not"):
            self.layer(None)

    def test_facts_of_another_map_stop_the_default_bake(self):
        self.stamp("0" * 40)
        with self.assertRaisesRegex(SystemExit, "made from another map"):
            self.layer(None)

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
