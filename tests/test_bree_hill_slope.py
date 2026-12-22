from __future__ import annotations

import gzip
import json
import os
import unittest
from types import SimpleNamespace

from bake.layout_py import space_elevation

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPEC_PATH = os.path.join(ROOT, "tools", "place_by_hand", "bree_hill_1129.json")
GRADE_PATH = os.path.join(ROOT, "tools", "place_by_hand", "bree_hill_grade.json")
ROOMS_PATH = os.path.join(ROOT, "data", "world", "rooms.json.gz")
TOWN = "space:bree"
HAND_REACH = 9.2
EASE_RISE = 2.4


def laid_out(rooms: dict, spaces: dict):
    ways = {name: record["front"] for name, record in spaces.items() if "front" in record}
    return SimpleNamespace(frames=SimpleNamespace(frame_of=rooms, spaces=spaces, groups={}), rects=SimpleNamespace(realised={}),
                           doors=SimpleNamespace(front_ways=ways))


def load_elevations() -> dict[str, float]:
    with open(SPEC_PATH, encoding="utf-8") as handle:
        spec = json.load(handle)
    return {
        entry["room"].replace("map:", ""): float(entry["fields"]["elevation"])
        for entry in spec["rooms"] if entry["frame"] == TOWN
    }


def hill_floors() -> dict[str, float]:
    floors = load_elevations()
    with open(GRADE_PATH, encoding="utf-8") as handle:
        for row in json.load(handle)["rooms"]:
            floors[row["room"].removeprefix("map:")] += row["fields"]["instance_grade"]
    return floors


class BreeHillSlopeRulesTest(unittest.TestCase):
    def test_within_hand_reach(self) -> None:
        elev = load_elevations()
        for rid, height in elev.items():
            self.assertLessEqual(abs(height), HAND_REACH, f"room {rid} exceeds HAND_REACH")

    def test_instance_grade_is_applied_once_before_the_local_offset(self) -> None:
        entries = {"street": {"instance_grade": 2.7, "elevation": 8.4},
                   "home": {"instance_grade": 2.7, "elevation": 8.7},
                   "park": {"instance_grade": 2.7},
                   "disabled": {"instance_grade": 2.7, "elevation": None},
                   "world": {"instance_grade": 2.7, "elevation": 8.4}}
        frames = {room: "space:hill" for room in entries if room != "world"}
        layout = laid_out(frames, {"space:hill": {"display": "portal", "parent": ""}})
        solver = SimpleNamespace(overlay=SimpleNamespace(data={"rooms": entries}), catalogue=SimpleNamespace(rooms=entries),
                                 layout=layout, counts={})
        heights, records = {}, {}
        for _ in range(2):
            space_elevation.Solver.apply_hand(solver, heights, records)
            self.assertAlmostEqual(heights["street"], 11.1)
            self.assertAlmostEqual(heights["home"] - heights["street"], 0.3)
            self.assertAlmostEqual(heights["park"], 2.7)
            self.assertNotIn("world", heights)
            self.assertNotIn("disabled", heights)

    def test_a_building_of_its_own_frame_keeps_its_storeys_on_a_graded_street(self) -> None:
        front = {"room": "street", "dir": "north"}
        spaces = {"space:hill": {"display": "portal", "parent": ""},
                  "space:house": {"display": "portal", "parent": "space:hill", "front": front},
                  "space:drawn": {"display": "miniature", "parent": "space:hill", "front": front}}
        entries = {"street": {"instance_grade": 2.0, "elevation": 4.0},
                   "hall": {"instance_grade": 2.0, "elevation": 0.3},
                   "shop": {"instance_grade": 2.0, "elevation": 4.3}}
        layout = laid_out({"street": "space:hill", "hall": "space:house", "attic": "space:house", "shop": "space:drawn"}, spaces)
        solver = SimpleNamespace(overlay=SimpleNamespace(data={"rooms": entries}), catalogue=SimpleNamespace(rooms=entries), layout=layout, counts={})
        heights = {}
        space_elevation.Solver.apply_hand(solver, heights, {})
        self.assertAlmostEqual(heights["street"], 6.0)
        self.assertAlmostEqual(heights["hall"] - heights.get("attic", 0.0), 0.3)
        self.assertAlmostEqual(heights["shop"] - heights["street"], 0.3)

    def test_hillside_homes_follow_their_approach(self) -> None:
        floors = hill_floors()
        base = load_elevations()
        for lane, home in (("117672", "117696"), ("117673", "117697")):
            self.assertGreater(floors[lane], HAND_REACH)
            self.assertAlmostEqual(floors[home] - floors[lane], base[home] - base[lane])

    def test_walkable_edges_stay_under_ease_rise(self) -> None:
        elev = hill_floors()
        with gzip.open(ROOMS_PATH, "rt", encoding="utf-8") as handle:
            rooms = json.load(handle)["rooms"]
        for rid, height in elev.items():
            exits = (rooms.get(rid) or {}).get("exits") or {}
            for direction in ("north", "south", "east", "west"):
                target = str((exits.get(direction) or {}).get("target", ""))
                if target in elev:
                    self.assertLessEqual(
                        abs(height - elev[target]),
                        EASE_RISE,
                        f"walkable edge {rid}->{target} exceeds EASE_RISE",
                    )

    def test_wide_hill_rises_from_city_center_and_holds_shoulders(self) -> None:
        elev = hill_floors()
        self.assertEqual(elev["117094"], 0.0)
        self.assertEqual(elev["120219"], 0.0)
        self.assertGreater(elev["117078"], elev["117094"])
        self.assertGreater(elev["117079"], elev["117078"])
        hill_road = ["117090", "117663", "117664", "117665", "117672", "117673"]
        for low, high in zip(hill_road, hill_road[1:]):
            self.assertGreater(elev[high], elev[low], f"Hill Road should climb {low}->{high}")
        self.assertGreaterEqual(elev["117678"], 3.5)
        self.assertGreaterEqual(elev["117710"], 3.5)


if __name__ == "__main__":
    unittest.main()
