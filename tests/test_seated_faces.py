"""A side with a cave mouth seated past its side line (bake/side_plan/closed_sides.py seat_shifts(), face_seated(); the letters' apply() and the
room record's land faces): read from the side line and from the seat's line, the larger kept, so the cliff a cave is set into stays the
side's cliff (5533 W, the mouth seated at the cliff's foot, 2.3 past the line). Every other side is face() as it is. Made-up lands."""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from bake.side_plan import closed_sides as cs  # noqa: E402
from test_closed_sides import BOX, room  # noqa: E402


def cliff(column, rows=(0, 31)):
    """4 x 4 cells of fine points; from fine column `column` east the land 8 higher (room 1's east side line lies between 15 and 16:
    column 16 is 1 unit past it, 18 is 5), in the fine rows `rows`."""
    fine = np.zeros((32, 32), np.float32)
    fine[rows[0]:rows[1] + 1, column:] = 8.0
    return fine


class SeatedFaces(unittest.TestCase):
    def setUp(self):
        self.blocks = cs.blocks_of({"1": room(1, 2), "2": room(2, 2)}, BOX)

    def points(self, land, shifts):
        return cs.face_seated(land, None, BOX, self.blocks, shifts)

    def test_a_cliff_at_the_seat_line_is_drawn(self):
        land = cliff(18)                    # the face from 3 to 5 units past the line: the mouth seated at its foot, 4 past
        line = cs.face(land, None, BOX, self.blocks, {("1", "e")})[("1", "e")][0]
        self.assertLess(line, cs.CLIFF_POINTS, "the side line's read misses the cliff the cave is set into")
        got = self.points(land, cs.seat_shifts({"1:east": [4.0, 0.0]}))
        self.assertGreaterEqual(got[("1", "e")][0], cs.CLIFF_POINTS)

    def test_both_lines_count_point_by_point(self):
        land = np.maximum(cliff(16, (0, 11)), cliff(18, (12, 31)))     # on the line at one end, at the seat at the other
        got = self.points(land, cs.seat_shifts({"1:east": [4.0, 0.0]}))[("1", "e")][0]
        line = cs.face(land, None, BOX, self.blocks, {("1", "e")})[("1", "e")][0]
        self.assertGreater(got, line)
        self.assertGreaterEqual(got, cs.CLIFF_POINTS)

    def test_read_from_the_room_across_the_same(self):
        # the edge read from the room across (owner_of()): its side's seat line lies inside its own cell
        land = cliff(18)
        shifts = cs.seat_shifts({"1:east": [4.0, 0.0]}, {("1", "e"): ("2", "w")})
        self.assertEqual(shifts, {("2", "w"): -4.0})
        self.assertGreaterEqual(self.points(land, shifts)[("2", "w")][0], cs.CLIFF_POINTS)

    def test_only_a_mouth_seated_past_the_line(self):
        self.assertEqual(cs.seat_shifts({"1:east": [0.0, 0.0], "1:west": [-2.0, 0.0], "1:up": [3.0, 0.0]}), {})
        self.assertEqual(self.points(cliff(18), {}), {})


if __name__ == "__main__":
    unittest.main()
