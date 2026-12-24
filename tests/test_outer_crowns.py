from __future__ import annotations

import json
import os
import unittest
from dataclasses import replace

from tools.house_lab import homes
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

    def test_a_home_stands_at_the_way_with_a_door_of_its_own_size(self):
        for kind in homes.TABLE["types"]:
            for side in ("north", "south", "east", "west"):
                doc = outer.home_plan(kind, "test", "", ("back",), False, "test", ["in"], self.entrance_rows(side))
                leaf, = [p for p in doc["placements"] if p["part"] == "door_leaf"]
                self.assertEqual(leaf["size"][:2], homes.TABLE["doors"][homes.TABLE["types"][kind]["door"]])
                self.assertEqual(doc["door_side"], side)
                self.assertEqual(doc["way_opening"], [2.95, 3.5])
                self.assertEqual(doc["leaf_kind"], "plank")

    def test_a_home_refuses_a_way_whose_faces_disagree(self):
        rows = self.entrance_rows("south")
        rows["way"]["faces"]["a"]["window"]["width"] = 1.0
        with self.assertRaisesRegex(ValueError, "incompatible"):
            outer.home_plan("hut", "test", "", (), False, "test", ["in"], rows)

    def test_the_name_decides_the_home_before_the_kind(self):
        self.assertEqual(outer.home_kind(["inside the barn"], "farm"), "barn")
        self.assertEqual(outer.home_kind(["a hut"], "hut"), "hut")
        self.assertEqual(outer.home_kind(["a farm"], "farm"), "farmhouse")
        self.assertEqual(outer.home_kind(["a hole"], "hobbit hole"), "")

    def test_windows_ask_the_shared_rule_for_open_air(self):
        look = homes.look_of("cottage", "test")
        record = {"front_fit": {"at": (10.0, 20.0), "size": (0.625, 0.625)}, "land": -3.0}
        flat = lambda east, north: (False, -3.0)
        for side, (east, south) in outer.OUTWARD.items():
            row = outer.home_row(record, side, look)
            self.assertAlmostEqual((row[2] if east else row[3]) * 16, look.depth)
            self.assertEqual(outer.open_sides("home", row, side, {}, flat), ("back", "left", "right"))
            behind = outer.row_of((10.0 - east * 0.55, 20.0 + south * 0.55), (0.8, 0.8), -3.0)
            self.assertEqual(outer.open_sides("home", row, side, {"near": behind}, flat), ("left", "right"))
            bank = lambda x, y, e=east, s=south: (False, 2.0 if (x - 10.0) * s + (y - 20.0) * e > look.length / 32 else -3.0)
            self.assertEqual(outer.open_sides("home", row, side, {}, bank), ("back", "left"))

    def test_the_stored_homes_are_what_the_rule_makes(self):
        with open(OUTER_PATH, encoding="utf-8") as handle:
            spaces = json.load(handle)["spaces"]
        for space in outer.HOMES:
            held = spaces[space]
            look = held["look"]
            made = homes.laid(homes.Look(**{key: tuple(value) if isinstance(value, list) else value for key, value in look.items() if key != "seed"}), look["seed"], held["door_side"])
            self.assertEqual(json.loads(json.dumps(made["placements"])), held["placements"])
            self.assertEqual(held["way_opening"], [2.95, 3.5])


if __name__ == "__main__":
    unittest.main()
