from __future__ import annotations

import sys
import unittest
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tools.house_lab import bree, plan  # noqa: E402
from tools.house_lab import hull as H  # noqa: E402
from tools.house_lab import parts as P  # noqa: E402
from tools.house_lab.past_walls import NEAR, Higher, enters, higher_rooms, kept_parts  # noqa: E402

WALL = float(P.STOREY)
HOUSE = [0.0, 0.0, 1.0, 1.0, 0, 0.0]


class HigherRooms(unittest.TestCase):
    def test_a_room_beside_whose_floor_lies_over_the_walls_is_one_and_a_step_up_the_hill_is_none(self):
        rows = {"1": HOUSE, "2": [1.0, 1.0, 1.0, 1.0, 1, 0.0], "3": [1.0, 0.0, 1.0, 1.0, 0, 3.0], "4": [0.0, 1.0, 1.0, 1.0, 0, 8.0]}
        self.assertEqual(higher_rooms(rows, "1", ["1"], WALL), (Higher(8.0, 24.0, -24.0, -8.0, 4.6), Higher(-8.0, 8.0, -24.0, -8.0, 8.0)))

    def test_a_storey_over_a_room_of_the_house_is_the_covers_question(self):
        rows = {"1": HOUSE, "2": [1.0, 0.0, 1.0, 1.0, 0, 0.0], "3": [1.0, 0.0, 1.0, 1.0, 0, 4.6]}
        self.assertEqual(higher_rooms(rows, "1", ["1", "2"], WALL), ())
        self.assertEqual(len(higher_rooms(rows, "1", ["1"], WALL)), 1)

    def test_tiles_enter_a_room_between_its_floor_and_its_walls_top(self):
        room = Higher(8.0, 24.0, -8.0, 8.0, 5.0)
        for low, high, met in ((3.0, 4.9, False), (3.0, 5.2, True), (6.0, 7.0, True), (5.0 + WALL, 12.0, False), (4.0, 14.0, True)):
            self.assertEqual(enters(room, low, high, WALL), met, (low, high))


class TilesKept(unittest.TestCase):
    square = H.rect(-8.5, 8.5, -8.5, 8.5)

    def parts(self, room: Higher, low: float, high: float) -> list[list]:
        return kept_parts(self.square, (room,), lambda x, z: (low, high), WALL)

    def test_only_the_stretch_in_the_room_goes_and_the_rest_is_whole(self):
        for room, gone in ((Higher(8.0, 24.0, -24.0, -8.0, 5.0), 0.25), (Higher(8.0, 24.0, -8.0, 8.0, 5.0), 8.0), (Higher(-8.0, 8.0, -24.0, -8.0, 5.0), 8.0)):
            parts = self.parts(room, 5.5, 6.0)
            self.assertAlmostEqual(sum(abs(H.area(part)) for part in parts), 17.0 ** 2 - gone, places=5)
            for part in parts:
                met = H.intersect(part, H.rect(room.west, room.east, room.north, room.south))
                self.assertLess(abs(H.area(met)) if len(met) > 2 else 0.0, NEAR)

    def test_tiles_high_over_a_room_or_under_its_floor_stay_as_they_are(self):
        for low, high in ((9.5, 11.0), (3.0, 4.5)):
            self.assertEqual(self.parts(Higher(8.0, 24.0, -24.0, -8.0, 5.0), low, high), [self.square])


class HousesOfMen(unittest.TestCase):
    def roof(self, covering: str, higher: tuple[Higher, ...]) -> list[dict]:
        base = bree._westhill_house("made-up", "A made-up house", 1, "plaster", "cream", "kopfband", "shuttered")
        fixture = replace(base, roof="x", roof_ends="gable", look=plan.Look(pitch=52.0, covering=covering), higher=higher)
        doc = plan.build(fixture, 0)
        self.assertEqual(doc["diagnostics"], [])
        return [p for p in doc["placements"] if p["part"] in ("roof_plane", "thatch_eave")]

    def test_no_tile_and_no_straw_lies_in_a_higher_room_at_the_corner_and_a_far_room_changes_nothing(self):
        for covering in ("thatch", "shingle"):
            free = self.roof(covering, ())
            self.assertEqual(self.roof(covering, (Higher(40.0, 56.0, 0.0, 16.0, 4.6),)), free)
            size = max(p["origin"][0] + p["size"][0] / 2 for p in free if p["part"] == "roof_plane")
            east = size - float(P.ROOF_STAND_IN.verge)
            made = self.roof(covering, (Higher(east, east + 16.0, -16.0, 0.0, float(P.LEVEL) - 1.0),))
            self.assertNotEqual(made, free)
            for piece in made:
                for x, _, z in ([a + b for a, b in zip(point, piece["origin"], strict=True)] for point in piece["points"]):
                    self.assertFalse(x > east + NEAR and z < -NEAR, (covering, piece["key"]))


if __name__ == "__main__":
    unittest.main()
