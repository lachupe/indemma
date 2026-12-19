from __future__ import annotations

import gzip
import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPEC_PATH = os.path.join(ROOT, "tools", "place_by_hand", "bree_hill_1129.json")
ROOMS_PATH = os.path.join(ROOT, "data", "world", "rooms.json.gz")
HAND_REACH = 9.2
EASE_RISE = 2.4


def load_elevations() -> dict[str, float]:
    with open(SPEC_PATH, encoding="utf-8") as handle:
        spec = json.load(handle)
    return {
        entry["room"].replace("map:", ""): float(entry["fields"]["elevation"])
        for entry in spec["rooms"]
    }


class BreeHillSlopeRulesTest(unittest.TestCase):
    def test_within_hand_reach(self) -> None:
        elev = load_elevations()
        for rid, height in elev.items():
            self.assertLessEqual(abs(height), HAND_REACH, f"room {rid} exceeds HAND_REACH")

    def test_walkable_edges_stay_under_ease_rise(self) -> None:
        elev = load_elevations()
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
        elev = load_elevations()
        self.assertEqual(elev["117094"], 0.0)
        self.assertEqual(elev["120219"], 0.0)
        self.assertGreater(elev["117078"], elev["117094"])
        self.assertGreater(elev["117079"], elev["117078"])
        hill_road = ["117090", "117663", "117664", "117665", "117672"]
        for low, high in zip(hill_road, hill_road[1:]):
            self.assertGreater(elev[high], elev[low], f"Hill Road should climb {low}->{high}")
        self.assertGreaterEqual(elev["117678"], 3.5)
        self.assertGreaterEqual(elev["117710"], 3.5)


if __name__ == "__main__":
    unittest.main()
