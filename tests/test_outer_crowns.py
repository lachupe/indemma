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

    def _yard(self) -> dict:
        with open(OUTER_PATH, encoding="utf-8") as handle:
            return json.load(handle)["spaces"]["space:the-inner-yard"]

    def test_inner_yard_is_walled_on_three_sides_with_one_plain_opening_at_the_way_in(self) -> None:
        house = self._yard()
        self.assertNotIn("way", house)
        self.assertEqual(house["leaf_kind"], "none")
        self.assertEqual(house["door_side"], "north")
        walls = [p for p in house["placements"] if p["part"] == "yard_wall"]
        self.assertFalse(any(p["part"] in ("arch", "archway", "pillar") for p in house["placements"]))
        foot_x, _, foot_z = house["door_foot"]
        near = [p for p in walls if abs(p["origin"][2] - foot_z) < 0.5]
        full = [p for p in near if p["origin"][1] - p["size"][1] / 2 <= 0.0 and p["size"][1] >= 3.5]
        self.assertEqual(len(full), 2)
        reach = sorted((p["origin"][0] - p["size"][0] / 2, p["origin"][0] + p["size"][0] / 2) for p in full)
        gap = reach[1][0] - reach[0][1]
        self.assertAlmostEqual(gap, 2.75, places=3)
        self.assertLess(reach[0][1], foot_x)
        self.assertGreater(reach[1][0], foot_x)
        lintel, = [p for p in near if p not in full]
        self.assertAlmostEqual(lintel["origin"][1] - lintel["size"][1] / 2, 3.4, places=3)
        self.assertAlmostEqual(lintel["size"][0], gap, places=3)
        for p in walls:
            self.assertGreaterEqual(p["origin"][1] + p["size"][1] / 2, 3.5)
            self.assertLessEqual(p["origin"][1] + p["size"][1] / 2, 4.5)
        sides = {"west": [p for p in walls if p["origin"][0] > 7],
                 "far": [p for p in walls if p["origin"][2] > 7],
                 "near": near}
        self.assertTrue(all(sides.values()))
        self.assertFalse([p for p in walls if p["origin"][0] < -7.5 and p["size"][2] > 1])

    def test_inner_yard_walls_and_house_stay_inside_the_cell_and_the_house_stands_east(self) -> None:
        house = self._yard()
        for p in house["placements"]:
            half = [p["size"][0] / 2, p["size"][2] / 2]
            if p["yaw"] % 180 == 90:
                half.reverse()
            reach = {"yard_wall": outer.YARD_WALL_REACH, "roof_plane": 0.6, "ridge": 0.6}.get(p["part"], 0.25)
            self.assertLessEqual(abs(p["origin"][0]) + half[0], 8.0 + reach + 1e-6, p["key"])
            self.assertLessEqual(abs(p["origin"][2]) + half[1], 8.0 + reach + 1e-6, p["key"])
        body = [p for p in house["placements"] if p["part"] not in ("yard_wall", "plinth", "roof_plane", "ridge")]
        self.assertTrue(body)
        self.assertTrue(all(p["origin"][0] < 1.0 for p in body))
        self.assertLess(sum(1 for p in body if p["origin"][0] > 0), 4)
        self.assertTrue(any(p["part"] == "roof_plane" and p["material"] == "tile" for p in house["placements"]))
        door, = [p for p in house["placements"] if p["part"] == "door" and p["key"].startswith("east/")]
        self.assertGreater(door["yaw"] % 360, 0)

    def test_inner_yard_walls_straddle_the_cell_border_so_the_stones_a_bake_leaves_there_are_buried(self) -> None:
        walls = {p["key"]: p for p in self._yard()["placements"] if p["part"] == "yard_wall"}
        west, far, near_right = walls["yard/west"], walls["yard/far"], walls["yard/near-right"]
        self.assertLessEqual(west["origin"][0] - west["size"][0] / 2, 8.0 - 0.5 + 1e-6)
        self.assertGreaterEqual(west["origin"][0] + west["size"][0] / 2, 8.0 + 0.5 - 1e-6)
        self.assertGreaterEqual(far["origin"][2] + far["size"][2] / 2, 8.0 + 0.5 - 1e-6)
        self.assertGreaterEqual(near_right["origin"][0] + near_right["size"][0] / 2, 8.0 + 0.5 - 1e-6)
        self.assertGreaterEqual(west["origin"][2] - west["size"][2] / 2, -8.0 - 0.5 - 1e-6)
        self.assertLessEqual(west["origin"][2] - west["size"][2] / 2, -8.0 - 0.5 + 1e-6)

    def test_inner_yard_fountain_stands_in_the_yard_clear_of_the_house_and_the_opening(self) -> None:
        house = self._yard()
        fountain, = house["props"]
        x, z = fountain["at"]
        reach = fountain["across"] / 2
        self.assertGreater(x - reach, 0.0)
        self.assertLess(x + reach, 7.5)
        self.assertLess(abs(z) + reach, 7.5)
        self.assertTrue(fountain["model"].endswith(".glb"))


if __name__ == "__main__":
    unittest.main()
