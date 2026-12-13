"""tools/shape_checks.py sample_drawn(): the land as GroundHeight.at() reads it -- the grid's checkerboard triangles, and where a cut
(cuts.bin) crosses the quad the point's own side of it -- against sample(), the bilinear patch tools/height_invariants.py's floors
check read across a cut (a room whose middle quad a cut crossed stood half a step off it: 8666 On a Mountain, 0.5).

    python3 -m unittest tests/test_sample_drawn.py
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import land_samples  # noqa: E402

BOX = {"west": 0, "north": 0}


def point(i, j):
    """(east, north) in cells of fine point (i, j): west - 0.5 + (i + 0.5) / 8, north + 0.5 - (j + 0.5) / 8."""
    return BOX["west"] - 0.5 + (i + 0.5) / 8.0, BOX["north"] + 0.5 - (j + 0.5) / 8.0


def inside(i, j, fx, fy):
    """(east, north) at fraction (fx east, fy south) of the quad whose north-west point is (i, j)."""
    return BOX["west"] - 0.5 + (i + fx + 0.5) / 8.0, BOX["north"] + 0.5 - (j + fy + 0.5) / 8.0


class SampleDrawn(unittest.TestCase):
    def setUp(self):
        # A slope east, 1 a point, with a non-planar quad at (4, 4): its south-east corner lifted.
        self.fine = np.tile(np.arange(8, dtype=np.float32), (8, 1))
        self.fine[5, 5] += 2.0

    def test_points_and_planes(self):
        for i, j in ((0, 0), (3, 2), (6, 6)):
            self.assertAlmostEqual(land_samples.sample_drawn(self.fine, None, BOX, *point(i, j)), float(self.fine[j, i]), places=5)
        # on a plane, the triangles are the bilinear patch
        e, n = inside(1, 1, 0.3, 0.6)
        self.assertAlmostEqual(land_samples.sample_drawn(self.fine, None, BOX, e, n), land_samples.sample(self.fine, BOX, e, n), places=5)

    def test_triangles_not_bilinear(self):
        # quad (4, 4) is even: cut north-west to south-east, so its middle is the mean of h00 and h11, not of all four
        e, n = inside(4, 4, 0.5, 0.5)
        self.assertAlmostEqual(land_samples.sample_drawn(self.fine, None, BOX, e, n), (4.0 + 7.0) / 2.0, places=5)
        self.assertAlmostEqual(land_samples.sample(self.fine, BOX, e, n), (4.0 + 5.0 + 4.0 + 7.0) / 4.0, places=5)

    def test_a_cut_across_the_quad_reads_its_side(self):
        cuts = np.zeros((8, 8), np.uint8)
        # a cut north to south through quad (2, 3): its top edge (point (2, 3), bit 1) and bottom edge (point (2, 4), bit 1)
        # crossed at (3 + 0.5) / 8 of the way east
        cuts[3, 2] = 1 | (3 << 2)
        cuts[4, 2] = 1 | (3 << 2)
        west = land_samples.sample_drawn(self.fine, cuts, BOX, *inside(2, 3, 0.2, 0.5))
        east = land_samples.sample_drawn(self.fine, cuts, BOX, *inside(2, 3, 0.8, 0.5))
        self.assertAlmostEqual(west, 2.0, places=5)
        self.assertAlmostEqual(east, 3.0, places=5)
        # the bilinear patch reads across the cut
        self.assertAlmostEqual(land_samples.sample(self.fine, BOX, *inside(2, 3, 0.2, 0.5)), 2.2, places=5)

    def test_one_point_reads_as_the_batch(self):
        cuts = np.zeros((8, 8), np.uint8)
        cuts[3, 2] = 1 | (3 << 2)
        cuts[4, 2] = 1 | (3 << 2)
        cuts[5, 6] = 2 | (5 << 5)
        rng = np.random.default_rng(7)
        east, north = rng.uniform(-1.2, 1.2, 400), rng.uniform(-1.2, 1.2, 400)
        fine = (self.fine * np.float32(1.37)).astype(np.float16)
        for given in (None, cuts):
            many = land_samples.sample_drawn_many(fine, given, BOX, east, north)
            for k in range(len(east)):
                self.assertEqual(land_samples.sample_drawn(fine, given, BOX, float(east[k]), float(north[k])), float(many[k]))


if __name__ == "__main__":
    unittest.main()
