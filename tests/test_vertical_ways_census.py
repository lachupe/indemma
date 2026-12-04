"""The vertical ways census's measures (tools/vertical_ways_census.py, block B10) and the way records' geometry it reads (bake/way_records.py) on
made-up plates, ways and shell tops: rules of the classifier, not the map's numbers.

    python3 -m pytest tests/test_vertical_ways_census.py
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import vertical_ways_census as V  # noqa: E402
from bake import way_records as W  # noqa: E402
import cave_shell_census as C  # noqa: E402


class Geometry(unittest.TestCase):
    def test_the_shape_follows_the_spot(self):
        a = {"at": (1.0, 2.0), "footprint_off": [-1.0, -3.0, 1.0, 3.0], "arrow_off": [0.0, 3.0]}
        cell = W.RoomFrame((0.0, 0.0))
        self.assertEqual(W.piece_box("down", a, cell), (0.0, -1.0, 2.0, 5.0))
        self.assertEqual(W.arrow_spot(a, cell), (1.0, 5.0))
        self.assertIsNone(W.hole_box(a, cell))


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
