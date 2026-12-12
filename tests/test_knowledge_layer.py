"""The knowledge layer (bake/land/knowledge.py load_layer()) applies every area asked of it or stops the bake: by default every area
that is not a draft, so a match or facts file made from another map, or an area the matcher refused, never leaves a bake without the
hand's areas (pkg28, 2026-12-11: the seed rooms changed the map, the match stayed, and the bake ran on with no area at all).

    python3 -m unittest tests.test_knowledge_layer
"""
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]

from bake.land.knowledge import load_layer  # noqa: E402
from bake.shared import map_seed  # noqa: E402
from bake.shared.common import sha1_of  # noqa: E402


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
        self.paths = {name: str(self.root / f"{name}.json") for name in ("areas", "match", "facts", "hand", "relief")}
        self.write("areas", {"areas": [{"name": "hills", "kind": "surface"}, {"name": "sketch", "kind": "surface", "draft": True}]})
        self.write("facts", {"map": {"sha1": sha1_of(str(self.map))}, "facts": []})

    def write(self, name, data):
        Path(self.paths[name]).write_text(json.dumps(data))

    def layer(self, wanted):
        return load_layer(self.rooms, str(self.map), wanted, self.paths, {})

    def test_a_match_of_another_map_stops_the_default_bake(self):
        self.write("match", {"map": {"sha1": "0" * 40}, "areas": {"hills": {"ok": True, "mask": [], "border": []}}})
        with self.assertRaisesRegex(SystemExit, "made from another map"):
            self.layer(None)

    def test_facts_of_another_map_stop_the_default_bake(self):
        self.write("match", {"map": {"sha1": sha1_of(str(self.map))}, "areas": {"hills": {"ok": True, "mask": [], "border": []}}})
        self.write("facts", {"map": {"sha1": "0" * 40}, "facts": []})
        with self.assertRaisesRegex(SystemExit, "made from another map than the match"):
            self.layer(None)

    def test_an_area_the_matcher_refused_stops_the_default_bake(self):
        self.write("match", {"map": {"sha1": sha1_of(str(self.map))}, "areas": {"hills": {"ok": False, "message": "too few seeds"}}})
        with self.assertRaisesRegex(SystemExit, "hills: too few seeds"):
            self.layer(None)

    def test_a_missing_match_stops_the_default_bake(self):
        with self.assertRaisesRegex(SystemExit, "cannot be read"):
            self.layer(None)

    def test_none_bakes_without_the_layer(self):
        self.write("match", {"map": {"sha1": "0" * 40}, "areas": {}})
        layer = self.layer([])
        self.assertEqual((layer["areas"], layer["report"]["applied"]), ([], []))

    def test_the_default_applies_every_area_but_the_drafts(self):
        self.write("match", {"map": {"sha1": sha1_of(str(self.map))}, "areas": {"hills": {"ok": True, "mask": [], "border": []}}})
        layer = self.layer(None)
        self.assertEqual(layer["report"]["applied"], ["hills"])
        self.assertIn("sketch", layer["report"]["not_applied"])


if __name__ == "__main__":
    unittest.main()
