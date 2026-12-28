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
    made.frames, made.frame_of, made.plots, made.homes, made.rects = {}, {}, {}, {}, {"realised": {}}
    for room, row in rows.items():
        made.put("space:made-up", room, row)
    roof = {"smial": False, "house": {}, "culture_around": people}
    made.world = SimpleNamespace(clusters={"1": {"rooms": ["1"], "capped": [capped], "roof": roof}}, words=lambda room: (room, ""), rooms={"2": {"undrawn": deadly}})
    return made


def at(x: float, y: float, floor: float, wide: float = 1.0) -> list:
    return [x, y, wide, 1.0, floor, 1.0]


class RoofsThroughFloors(unittest.TestCase):
    def over(self, row: list, **said) -> list[str]:
        return [found["over"] for found in census.census(drawn({"1": at(0, 0, 0.0), "2": row}, **said))]

    def test_a_room_a_storey_over_an_open_house_is_named(self):
        for people in ("mannish", "elven", "orcish"):
            self.assertEqual(self.over(at(0, 0, LEVEL_HEIGHT), people=people), ["2"])
        self.assertEqual(self.over(at(0.5, 0, LEVEL_HEIGHT)), ["2"])

    def test_a_covered_house_a_room_beside_it_and_a_room_over_its_ridge_are_not(self):
        self.assertEqual(self.over(at(0, 0, LEVEL_HEIGHT), capped=True), [])
        self.assertEqual(self.over(at(1, 0, LEVEL_HEIGHT)), [])
        self.assertEqual(self.over(at(0, 0, 3 * LEVEL_HEIGHT)), [])

    def beside(self, row: list, people: str = "elven", aloft: bool = True, ridge_x: bool = True) -> list[dict]:
        small = [0.0, 0.0, 0.5, 0.5, 0.0, 0.5]
        made = drawn({"1": small, "2": row}, people=people)
        made.world.clusters["1"]["ridge_x"] = ridge_x
        return census.census(made, aloft=aloft)

    def test_a_gable_overhang_and_spire_reach_a_room_that_stands_over_open_ground_beside_the_house(self):
        found = self.beside(at(0.5, 0, LEVEL_HEIGHT), aloft=False)
        self.assertEqual([row["over"] for row in found], ["2"])
        self.assertIn("spire", found[0]["drawn"])
        self.assertGreater(found[0]["metres"][1], census.NEAR)

    def test_the_eave_rule_keeps_the_roof_out_of_a_room_over_the_open_side(self):
        self.assertEqual(self.beside(at(0.5, 0, LEVEL_HEIGHT), aloft=True), [])
        self.assertEqual(self.beside(at(0.5, 0.5, LEVEL_HEIGHT), aloft=True), [])
        self.assertEqual(self.beside(at(0.0, 0.5, LEVEL_HEIGHT), aloft=True, ridge_x=False), [])

    def test_a_corner_alone_shuts_one_side_and_a_raised_room_on_the_same_storey_counts(self):
        small = [0.0, 0.0, 0.5, 0.5, 0.0, 0.5]
        made = drawn({"1": small, "2": at(-0.3, 0.5, LEVEL_HEIGHT, 0.3)}, people="elven")
        sides = census.open_sides(made, "1", {"1"}, set(), True, census.lid_shape())
        self.assertEqual(sides, [False, True, True, True])
        far = drawn({"1": small, "2": at(-0.6, 0.6, LEVEL_HEIGHT, 0.3)}, people="elven")
        self.assertEqual(census.open_sides(far, "1", {"1"}, set(), True, census.lid_shape()), [True, True, True, True])
        bridge = drawn({"1": small, "2": at(0.5, 0, LEVEL_HEIGHT)}, people="elven")
        self.assertEqual(census.open_sides(bridge, "1", {"1"}, set(), True, census.lid_shape()), [True, True, False, True])

    def test_a_room_beside_the_house_on_its_own_floor_or_far_above_is_not_named(self):
        self.assertEqual(self.beside(at(0.5, 0, 0.0), aloft=False), [])
        self.assertEqual(self.beside(at(0.5, 0, 4 * LEVEL_HEIGHT), aloft=False), [])
        self.assertEqual(self.beside(at(3.0, 0, LEVEL_HEIGHT), aloft=False), [])

    def test_an_undrawn_deathtrap_over_a_house_is_never_drawn_and_not_named(self):
        self.assertEqual(self.over(at(0, 0, LEVEL_HEIGHT), deadly=True), [])

    def test_a_plan_is_measured_only_where_the_other_room_lies(self):
        slope = {"part": "roof_plane", "origin": [0.0, 5.0, 0.0], "points": [[-9.0, 3.0, -8.0], [9.0, -3.0, -8.0], [9.0, -3.0, 8.0], [-9.0, 3.0, 8.0]], "faces": [[0, 1, 2, 3]]}
        self.assertAlmostEqual(census.reach_of([slope], at(0, 0, 0.0), at(0, 0, 0.0))[1], 5.0 + 3.0 * (8.0 - census.NEAR) / 9.0, places=3)
        self.assertLess(census.reach_of([slope], at(0, 0, 0.0), at(1, 0, 0.0))[1], 3.0)
        self.assertIsNone(census.reach_of([slope], at(0, 0, 0.0), at(2, 0, 0.0)))


if __name__ == "__main__":
    unittest.main()
