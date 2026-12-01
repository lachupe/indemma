"""The vertical ways census's rules (tools/vertical_ways_census.py, block B10) on made-up plates, rooms and shell tops: rules of the classifier,
not the map's numbers.

    python3 -m pytest tests/test_vertical_ways_census.py
"""
import math
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import vertical_ways_census as V  # noqa: E402
import cave_shell_census as C  # noqa: E402


def plate(radius, centre=(0.0, 0.0)):
    return {"r": [radius] * V.BEARINGS, "c": centre}


class PlateRules(unittest.TestCase):
    def test_opening_needs_reach_and_margin(self):
        need = V.HOLE_REACH + V.HOLE_MARGIN
        self.assertTrue(V.opening_on(plate(need + 0.05), (0.0, 0.0)))
        self.assertFalse(V.opening_on(plate(need - 0.05), (0.0, 0.0)))

    def test_off_centre_spot_leaves_a_small_plate(self):
        self.assertFalse(V.opening_on(plate(4.0), (2.0, 0.0)))

    def test_hole_on_plate_moves_in_then_gives_up_at_the_middle(self):
        spot, how = V.hole_on_plate(plate(5.5), (3.5, 1.0))
        self.assertEqual(how, "moved")
        self.assertTrue(V.opening_on(plate(5.5), spot))
        spot, how = V.hole_on_plate(plate(2.0), (1.0, 1.0))
        self.assertEqual((spot, how), ((0.0, 0.0), "nowhere"))
        self.assertEqual(V.hole_on_plate(plate(6.0), (0.5, 0.5))[1], "kept")


class Placement(unittest.TestCase):
    def test_default_way_down_stands_in_the_north_west(self):
        a = V.place_in_slot("hole", "down", "nw", [V.WALL_OPEN] * 4, [False] * 4)
        self.assertLess(a["at"][0], 0.0)
        self.assertGreater(a["at"][1], 0.0)

    def test_toward_side(self):
        self.assertEqual(V.toward_side((0, 0), (0, 0)), -1)
        self.assertEqual(V.toward_side((0, 0), (2, 1)), 2)
        self.assertEqual(V.toward_side((0, 0), (0, -2)), 3)
        self.assertEqual(V.toward_side((0, 0), (5, 0)), -1)

    def test_piece_box_turns_square(self):
        a = {"at": (0.0, 0.0), "size": (2.0, 6.0), "facing": 180.0, "way": "stairs"}
        b = V.piece_box("down", a)
        self.assertAlmostEqual(b[2] - b[0], 2.0)
        self.assertAlmostEqual(b[3] - b[1], 6.0)
        a["facing"] = 90.0
        b = V.piece_box("down", a)
        self.assertAlmostEqual(b[2] - b[0], 6.0)


class ShellTops(unittest.TestCase):
    def view(self, top):
        v = np.array([(-5, top, -5), (5, top, -5), (5, top, 5), (-5, top, 5)], float)
        t = np.array([[0, 2, 1], [0, 3, 2]])
        return {C.FLOOR: (v, t)}

    def test_ground_top_found_over_the_point(self):
        C._boxes.clear()
        self.assertAlmostEqual(V.tops_over(self.view(0.9), 0.0, 0.0, 0.0), 0.9)
        self.assertIsNone(V.tops_over(self.view(0.9), 9.0, 0.0, 0.0))


if __name__ == "__main__":
    unittest.main()
