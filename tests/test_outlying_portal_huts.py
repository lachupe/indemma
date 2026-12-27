from __future__ import annotations

import json
import os
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
if str(ROOT / "tools") not in sys.path:
    sys.path.insert(0, str(ROOT / "tools"))

import house_drawers

from bake.ways import way_records
from tools.house_lab import homes

OUTER_HOMES_PATH = ROOT / "data" / "house_kit" / "outer" / "homes.json"
ADDED_OPEN = {
    "space:house-2410": {
        "rooms": ["2410", "2411"],
        "kind": "cabin",
        "wall": "board",
        "door_side": "south",
        "old": False,
        "wear": [],
        "way_key": "2408:north|2410:south",
    },
    "space:dilapidated-hut": {
        "rooms": ["105771", "105772", "105773", "105774", "105775", "105776", "105777"],
        "kind": "hut",
        "wall": "log",
        "door_side": "east",
        "old": True,
        "wear": ["patched_thatch", "worn"],
        "way_key": "105770:west|105771:east",
    },
}


class OutlyingPortalHutsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.doc = json.loads(OUTER_HOMES_PATH.read_text(encoding="utf-8"))
        cls.spaces = cls.doc["spaces"]
        cls.materials = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]

    def test_added_spaces_exist_and_have_no_outer_file_overlap(self) -> None:
        self.assertEqual(self.doc["schema"], "house-kit-outer-1")
        merged = house_drawers.outer_rows(str(ROOT / "data" / "house_kit"))
        for space in ADDED_OPEN:
            self.assertIn(space, self.spaces)
            self.assertIn(space, merged)

    def test_added_open_huts_match_kind_wall_wear_and_saved_plan(self) -> None:
        for space, expect in ADDED_OPEN.items():
            with self.subTest(space=space):
                held = self.spaces[space]
                self.assertEqual(held["rooms"], expect["rooms"])
                self.assertEqual(held["door_side"], expect["door_side"])
                self.assertEqual(held["old"], expect["old"])
                self.assertEqual(held["leaf_kind"], "none")
                self.assertNotIn("way", held)
                self.assertNotIn("way_opening", held)
                look = held["look"]
                self.assertEqual(look["seed"], space)
                self.assertEqual(look["kind"], expect["kind"])
                self.assertEqual(look["wall"], expect["wall"])
                self.assertEqual(look["wear"], expect["wear"])
                foot = held["door_foot"]
                self.assertEqual(len(foot), 3)
                self.assertAlmostEqual(foot[1], 0.0, places=4)
                placements = held["placements"]
                self.assertTrue(placements)
                self.assertFalse(any(row["part"] == "door_leaf" for row in placements))
                keys = set()
                for row in placements:
                    self.assertNotIn(row["key"], keys)
                    keys.add(row["key"])
                    self.assertIn(row["material"], self.materials)
                    self.assertEqual(len(row["origin"]), 3)
                    self.assertEqual(len(row["size"]), 3)
                    self.assertIn("yaw", row)
                    if row["shape"] == "hull":
                        self.assertTrue(row["points"])
                        self.assertTrue(row["faces"])
                rebuilt = homes.laid(homes.Look.from_saved(look), look["seed"], held["door_side"])
                expected_rows = [row for row in json.loads(json.dumps(rebuilt["placements"])) if row["part"] != "door_leaf"]
                self.assertEqual(placements, expected_rows)
                self.assertEqual(foot, rebuilt["door_foot"])

    def test_added_open_huts_match_world_ways(self) -> None:
        ways_path = way_records.path_in(ROOT / "data" / "world")
        if not os.path.exists(ways_path):
            self.skipTest("no baked ways")
        rows = way_records.read_sides(ways_path)
        for space, expect in ADDED_OPEN.items():
            with self.subTest(space=space):
                held = self.spaces[space]
                row = rows[expect["way_key"]]
                self.assertEqual(row.get("drawer"), "model:" + space)
                self.assertEqual(row["leaf"]["kind"], "none")
                self.assertNotIn("closed", row["states"])
                entries = [face for face in row["faces"].values() if face["room"] in expect["rooms"] and face.get("exit")]
                self.assertEqual(len(entries), 1)
                self.assertEqual(entries[0]["dir"], held["door_side"])


if __name__ == "__main__":
    unittest.main()
