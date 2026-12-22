from __future__ import annotations

import sys
import unittest
from pathlib import Path
from types import SimpleNamespace

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

import roofs_through_floors as census  # noqa: E402

from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402


def drawn(rows: dict[str, list], capped: bool = False, people: str = "mannish", deadly: bool = False) -> census.Drawn:
    made = census.Drawn.__new__(census.Drawn)
    made.frames, made.frame_of, made.plots = {}, {}, {}
    for room, row in rows.items():
        made.put("space:made-up", room, row)
    roof = {"smial": False, "house": {}, "culture_around": people}
    made.world = SimpleNamespace(clusters={"own": {"rooms": ["own"], "capped": [capped], "roof": roof}}, words=lambda room: (room, ""), rooms={"other": {"deathtrap": deadly}})
    return made


def at(x: float, y: float, floor: float, wide: float = 1.0) -> list:
    return [x, y, wide, 1.0, floor, 1.0]


class RoofsThroughFloors(unittest.TestCase):
    def over(self, row: list, **said) -> list[str]:
        return [found["over"] for found in census.census(drawn({"own": at(0, 0, 0.0), "other": row}, **said))]

    def test_a_room_a_storey_over_an_open_house_is_named(self):
        for people in ("mannish", "elven", "orcish"):
            self.assertEqual(self.over(at(0, 0, LEVEL_HEIGHT), people=people), ["other"])
        self.assertEqual(self.over(at(0.5, 0, LEVEL_HEIGHT)), ["other"])

    def test_a_covered_house_a_room_beside_it_and_a_room_over_its_ridge_are_not(self):
        self.assertEqual(self.over(at(0, 0, LEVEL_HEIGHT), capped=True), [])
        self.assertEqual(self.over(at(1, 0, LEVEL_HEIGHT)), [])
        self.assertEqual(self.over(at(0, 0, 3 * LEVEL_HEIGHT)), [])

    def test_a_deathtrap_over_a_house_is_never_drawn_and_not_named(self):
        self.assertEqual(self.over(at(0, 0, LEVEL_HEIGHT), deadly=True), [])

    def test_a_plan_is_measured_only_where_the_other_room_lies(self):
        slope = {"part": "roof_plane", "origin": [0.0, 5.0, 0.0], "points": [[-9.0, 3.0, -8.0], [9.0, -3.0, -8.0], [9.0, -3.0, 8.0], [-9.0, 3.0, 8.0]], "faces": [[0, 1, 2, 3]]}
        self.assertAlmostEqual(census.reach_of([slope], at(0, 0, 0.0), at(0, 0, 0.0))[1], 5.0 + 3.0 * (8.0 - census.NEAR) / 9.0, places=3)
        self.assertLess(census.reach_of([slope], at(0, 0, 0.0), at(1, 0, 0.0))[1], 3.0)
        self.assertIsNone(census.reach_of([slope], at(0, 0, 0.0), at(2, 0, 0.0)))


if __name__ == "__main__":
    unittest.main()
