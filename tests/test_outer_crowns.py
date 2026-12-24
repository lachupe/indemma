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

    @staticmethod
    def entrance_rows(side: str, width: float = 2.95, height: float = 3.5) -> dict:
        window = {"at": [0.0, 0.0], "width": width, "height": height}
        row = {"drawer": "model:test", "states": ["open", "closed"], "leaf": {"kind": "plank", "size": [width, height]}, "faces": {
            "a": {"room": "street", "dir": "north", "exit": True, "window": dict(window)},
            "b": {"room": "in", "dir": side, "exit": True, "window": dict(window)}}}
        return {"way": row}

    def test_plain_house_stands_on_its_footprint_with_the_recorded_door(self):
        away = {"north": (0, -1), "south": (0, 1), "east": (1, 0), "west": (-1, 0)}
        for kind in ("barn", "hut", "cottage", "farmhouse", "cabin"):
            for side, (nx, nz) in away.items():
                across, deep = 7.0, 11.0
                doc = outer.plain_portal_plan(kind, "plank", "kept", (across, deep), "test", ["in"], self.entrance_rows(side))
                half = (across / 2, deep / 2) if nx == 0 else (deep / 2, across / 2)
                self.assertEqual(doc["door_side"], side)
                self.assertAlmostEqual(abs(doc["door_foot"][0]) if nx else abs(doc["door_foot"][2]), half[0] if nx else half[1], delta=0.7)
                self.assertGreater(doc["door_foot"][0] * nx + doc["door_foot"][2] * nz, 0.0)
                leaf, = [p for p in doc["placements"] if p["part"] == "door_leaf"]
                self.assertEqual(leaf["size"][:2], [2.95, 3.5])
                walls = [p for p in doc["placements"] if p["part"] in ("wall", "wall_half", "plain_end")]
                for at, held in zip((0, 2), half, strict=True):
                    self.assertAlmostEqual(max(abs(p["origin"][at]) for p in walls), held, delta=0.7)

    def test_plain_house_refuses_a_door_it_cannot_fit(self):
        with self.assertRaisesRegex(ValueError, "incompatible"):
            rows = self.entrance_rows("south")
            rows["way"]["faces"]["a"]["window"]["width"] = 1.0
            outer.plain_portal_plan("hut", "plank", "kept", (8.0, 11.0), "test", ["in"], rows)
        with self.assertRaises(ValueError):
            outer.plain_portal_plan("hut", "plank", "kept", (8.0, 6.0), "test", ["in"], self.entrance_rows("south"))

    def test_kind_follows_size_and_the_words(self):
        self.assertEqual(outer.plain_kind("house", 80.0, ["a small house"]), "cottage")
        self.assertEqual(outer.plain_kind("house", 200.0, ["a big house"]), "farmhouse")
        self.assertEqual(outer.plain_kind("hut", 60.0, ["a hut"]), "hut")
        self.assertEqual(outer.plain_kind("hut", 110.0, ["a hut"]), "cabin")
        self.assertEqual(outer.plain_kind("farm", 90.0, ["inside the barn"]), "barn")
        self.assertEqual(outer.plain_kind("farm", 90.0, ["a farm"]), "farmhouse")

    def test_the_stored_plain_houses_keep_one_door_of_the_way(self):
        with open(OUTER_PATH, encoding="utf-8") as handle:
            spaces = json.load(handle)["spaces"]
        for space in outer.PLAIN_SPACES:
            held = spaces[space]
            leaf, = [p for p in held["placements"] if p["part"] == "door_leaf"]
            self.assertEqual(leaf["size"][:2], [2.95, 3.5])
            self.assertEqual(held["leaf_kind"], "plank")
            self.assertIn(held["door_side"], ("north", "south", "east", "west"))


if __name__ == "__main__":
    unittest.main()
