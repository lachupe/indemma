"""bake/planes/mouth_setin.py and bake/planes/mouth_choice.py grade(): a cave mouth's frame model stands set into the land round its pocket (its back
and both sides in the land), and the graded seat choice prefers a seat where it does (2026-11-18: 12977 W, 98938 S, the frame's side
over the room's water; 112998 S, its back over a dip), on made-up land.

    python3 -m unittest tests/test_mouth_setin.py
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes import mouth_choice  # noqa: E402
from bake.planes import mouth_land as ml  # noqa: E402
from bake.planes import mouth_relief  # noqa: E402
from bake.planes import mouth_setin  # noqa: E402
from bake.shared.grid import east_cells, north_cells  # noqa: E402

BOX = {"west": 0, "north": 10}
PLATE = {"c": [5.0, 5.0], "f": 15.0, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}
SHAPE = (100, 100)
FRAME = (-4.9, 4.7, 4.4, 3.4)       # a frame's box (left, right, top, depth): the rock arch as laid at 12977 W


def points():
    """(out, along) of a grid of points every 2 units, as a side's window reads them (units past the side, along it)."""
    along, out = np.meshgrid(np.arange(-15.0, 15.1, 2.0), np.arange(-3.0, 15.1, 2.0))
    return out, along


def face(out, along, high=4.6, at=2.0):
    """Flat land at the floor before a face `high` units over it from `at` units past the side, along the whole side."""
    return np.where(out >= at, high, 0.0)


class Measure(unittest.TestCase):
    def test_a_frame_in_a_whole_face_stands_set_in(self):
        out, along = points()
        got = mouth_setin.measure(out, along, face(out, along), [2.0, 0.0], FRAME)
        self.assertEqual(mouth_setin.open_of(got, FRAME[2]), [], got)

    def test_open_land_beside_a_side_is_a_side_open(self):
        """The land beside the frame's left side plane at the floor (the room's water there, 12977 W): "sides open"."""
        out, along = points()
        over = np.where(along < -4.0, 0.0, face(out, along))
        got = mouth_setin.measure(out, along, over, [2.0, 0.0], FRAME)
        self.assertEqual(mouth_setin.open_of(got, FRAME[2]), [mouth_setin.SIDES_OPEN], got)
        moved = mouth_setin.measure(out, along, over, [2.0, 2.0], FRAME)
        self.assertEqual(mouth_setin.open_of(moved, FRAME[2]), [], "slid along, both sides stand in the face: %s" % moved)

    def test_a_dip_behind_the_back_is_back_not_in_rock(self):
        """The land at the back's plane more than PROUD under the frame's top (112998 S: the face falls behind the pocket)."""
        out, along = points()
        over = np.where((out > 3.0) & (np.abs(along) < 4.0), 2.5, face(out, along))
        got = mouth_setin.measure(out, along, over, [2.0, 0.0], FRAME)
        self.assertIn(mouth_setin.BACK_IN, mouth_setin.open_of(got, FRAME[2]), got)


class Grade(unittest.TestCase):
    def test_the_ranks(self):
        out, along = points()
        whole = face(out, along)
        side = np.where(along < -4.0, 0.0, whole)
        box = {"box": FRAME}
        near = mouth_choice.grade(0.01, out, along, whole, [2.0, 0.0], box)
        self.assertEqual(near, (0, 0.01), "near E21's limit: its margin")
        self.assertEqual(mouth_choice.grade(0.5, out, along, whole, [2.0, 0.0], box), mouth_choice.SET_IN)
        self.assertEqual(mouth_choice.grade(0.5, out, along, side, [2.0, 0.0], None), mouth_choice.SET_IN, "no frame to read: as before")
        loose = mouth_choice.grade(0.5, out, along, side, [2.0, 0.0], box)
        self.assertLess(loose, mouth_choice.SET_IN)
        self.assertGreater(loose, mouth_choice.grade(0.04, out, along, whole, [2.0, 0.0], box), "well inside beats near the limit")

    def test_the_frame_chosen_first_carries_its_box(self):
        got = mouth_relief.first_frame({"room": "100", "value": "rock_face"})
        if got is None or not got.get("model"):
            self.skipTest("no rock frame model in data/props/mouth_frames.json")
        left, right, top, depth = got["box"]
        self.assertLess(left, 0.0)
        self.assertGreater(right, 0.0)
        self.assertAlmostEqual(top, got["top"], places=2)
        self.assertGreater(depth, 0.0)


class Choice(unittest.TestCase):
    def lay(self, keep_line):
        """A rock face mouth on PLATE's north side over flat land, a line of points beside the middle kept at the floor (`keep_line`: units
        along the side): (row, the window's out, along, its new land minus the floor)."""
        win = ml.window_of(PLATE, "n", BOX)
        j0, j1, i0, i1 = win
        jj, ii = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
        out, along, _run = ml.frame(PLATE, "n", east_cells(BOX, ii[j0:j1, i0:i1]), north_cells(BOX, jj[j0:j1, i0:i1]))
        h = np.full(out.shape, 15.0, np.float32)
        keep = (np.abs(along - keep_line) < 1.0) & (out > -2.0) & (out < 12.0)
        stands = [(np.hypot(out, along) < 0.3, 15.0, True)]
        new, _bits, row, _fp = ml.lay({"key": "100:north|7:south", "room": "100", "side": "n", "value": "rock_face"}, PLATE, h, win, BOX,
                                      keep, stands, np.zeros(h.shape, bool), parts={"walk": keep})
        return row, out, along, None if new is None else new - 15.0

    def test_the_seat_whose_frame_stands_set_in_is_laid(self):
        """Land kept at the floor just beside the middle seat's frame (another's ground, or water, outside the pocket's walls): the pocket
        slides along to a seat whose frame stands in the face on both sides, where one keeps the rules."""
        fitted = mouth_relief.first_frame({"room": "100", "value": "rock_face"})
        if fitted is None or not fitted.get("box"):
            self.skipTest("no rock frame model in data/props/mouth_frames.json")
        left = fitted["box"][0]
        row, out, along, over = self.lay(left - 0.5)
        self.assertIn("seat", row, row)
        seat = row["seat"]
        got = mouth_setin.measure(out, along, over, seat, fitted["box"])
        self.assertEqual(mouth_setin.open_of(got, fitted["box"][2]), [], (seat, got))
        self.assertNotEqual(seat[1], 0.0, "slid along from the middle, whose frame's side stood over the kept line")


if __name__ == "__main__":
    unittest.main()
