from __future__ import annotations

import json
import os
import unittest
from dataclasses import replace

from tools.house_lab import outer_crowns as outer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUTER_PATH = os.path.join(ROOT, "data", "house_kit", "outer_crowns.json")


class OuterCrownsTest(unittest.TestCase):
    def test_door_follows_moved_opening_and_hinge(self) -> None:
        fixture = outer._khuzur_fixture()
        for hinge, axis in (("low", 1), ("high", -1)):
            opening = replace(fixture.openings[0], at=outer.q(6), hinge=hinge)
            shifted = replace(fixture, openings=(opening, *fixture.openings[1:]))
            doc = outer._extract_outer(shifted, ["a", "b"])
            leaf, = [p for p in doc["placements"] if p["part"] == "door_leaf"]
            self.assertEqual(doc["door_foot"], [-10, 0, -8])
            self.assertEqual(leaf["axis"], axis)
            self.assertEqual(leaf["pivot"][0], leaf["origin"][0] + axis * leaf["size"][0] / 2)
            self.assertEqual(leaf["origin"][1] - leaf["size"][1] / 2, doc["door_foot"][1])
            self.assertFalse(any(p["part"] in ("backing", "blind_glass") and
                                 p["key"].startswith(leaf["key"].rsplit("/", 1)[0] + "/") for p in doc["placements"]))

    def test_recorded_aperture_drives_both_jambs_and_the_leaf(self):
        window = {"at": [1, 8], "width": 2.75, "height": 3.4}
        face = {"room": "a", "dir": "north", "exit": True, "window": window}
        outside = dict(window, at=[1, -8])
        row = {"drawer": "model:test", "states": ["open", "closed"], "faces": {
            "a": {"room": "street", "window": outside}, "b": face},
            "leaf": {"kind": "plank", "size": [2.75, 3.4]}}

        def build():
            return outer.portal_plan(outer._khuzur_fixture(), ["a", "b"], "test", {"way": row})

        doc = build()
        self.assertEqual(doc["door_foot"], [-7, 0, -8])
        leaf, = [p for p in doc["placements"] if p["part"] == "door_leaf"]
        self.assertEqual(leaf["size"][:2], [window["width"], window["height"]])
        jambs = [p for p in doc["placements"] if p["part"] == "door" and "/jamb-" in p["key"]]
        self.assertEqual(len(jambs), 2)
        for jamb in jambs:
            self.assertAlmostEqual(abs(jamb["origin"][0] - leaf["origin"][0]), (jamb["size"][0] + window["width"]) / 2)
        row["states"].remove("closed")
        with self.assertRaisesRegex(ValueError, "operable"):
            build()
        row["states"].append("closed")
        outside["width"] = 4.5
        with self.assertRaisesRegex(ValueError, "incompatible"):
            build()
        window["width"] = 4.5
        row["leaf"]["size"][0] = 4.5
        with self.assertRaises(ValueError):
            build()

    def test_khuzur_outer_crown_valid(self) -> None:
        with open(OUTER_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        self.assertEqual(doc.get("schema"), "house-kit-outer-1")
        spaces = doc.get("spaces") or {}
        self.assertIn("space:house-15120", spaces)
        khuzur = spaces["space:house-15120"]
        self.assertEqual(khuzur.get("rooms"), ["15120", "15121"])
        self.assertTrue(khuzur.get("old"))
        door_foot = khuzur.get("door_foot")
        self.assertIsInstance(door_foot, list)
        self.assertEqual(len(door_foot), 3)
        self.assertAlmostEqual(door_foot[1], 0.0, places=4)
        self.assertLess(door_foot[2], 0.0)
        placements = khuzur.get("placements") or []
        self.assertGreater(len(placements), 100)
        plinths = [p for p in placements if p.get("part") == "plinth"]
        glass = [p for p in placements if p.get("part") == "blind_glass"]
        doors = [p for p in placements if p.get("part") == "door_leaf"]
        self.assertGreaterEqual(len(plinths), 8)
        self.assertGreaterEqual(len(glass), 4)
        self.assertEqual(len(doors), 1)
        for p in plinths:
            self.assertLess(p["origin"][1] - p["size"][1] * 0.5, -4.0)
        for p in placements:
            self.assertIn("origin", p)
            self.assertIn("size", p)
            self.assertIn("shape", p)
            if p["shape"] == "hull":
                self.assertIn("points", p)
                self.assertIn("faces", p)

    def test_inner_yard_house_is_stone_with_one_open_doorway_and_stays_in_its_cell(self) -> None:
        with open(OUTER_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        house = doc["spaces"]["space:the-inner-yard"]
        self.assertNotIn("way", house)
        self.assertEqual(house["leaf_kind"], "none")
        self.assertEqual(house["door_side"], "north")
        placements = house["placements"]
        stone = [p for p in placements if p.get("material") == "stone"]
        self.assertGreater(len(stone), len(placements) // 2)
        self.assertTrue(any(p["part"] == "roof_plane" for p in placements))
        door, = [p for p in placements if p["part"] == "door_leaf"]
        self.assertEqual(door["size"][:2], [2.75, 3.4])
        for p in placements:
            if p["part"] in ("plinth", "roof_plane"):
                continue
            self.assertLessEqual(abs(p["origin"][0]), 8.5)
            self.assertLessEqual(abs(p["origin"][2]), 8.7)


if __name__ == "__main__":
    unittest.main()
