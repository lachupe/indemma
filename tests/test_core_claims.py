"""B7 step 3 (bake/core_claims.py): a point of a room's core box is that room's against a neighbour's rastered plate; another room's
core box, a bridge's deck keep theirs; a word-rock's disc always yields."""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import core_claims as cc  # noqa: E402


class Takes(unittest.TestCase):
    def setUp(self):
        self.shape, self.origin = (4, 4), (10, 20)          # rows from 10, columns from 20
        self.box = (21, 23, 11, 13)                         # columns 21-22, rows 11-12

    def test_a_neighbours_raster_inside_the_core_goes_to_the_core(self):
        owner = np.full(self.shape, -1, np.int32)
        owner[1:3, 1] = 7                                   # plate 7's rim over the core's west column
        mine = cc.box_mask(self.shape, self.origin, self.box)
        counts = cc.claims(self.shape, self.origin, [self.box, (24, 30, 10, 14)])   # 7's own core lies off the window
        got = cc.takes(mine, mine, owner, 3, counts)
        self.assertTrue((got == mine).all())

    def test_another_core_over_the_point_keeps_it(self):
        owner = np.full(self.shape, -1, np.int32)
        owner[1:3, 1] = 7
        mine = cc.box_mask(self.shape, self.origin, self.box)
        counts = cc.claims(self.shape, self.origin, [self.box, (20, 22, 11, 13)])   # 7's core overlaps the west column
        got = cc.takes(mine, mine, owner, 3, counts)
        self.assertFalse(got[1:3, 1].any())
        self.assertTrue(got[1:3, 2].all())

    def test_a_deck_keeps_its_points_and_a_rock_disc_yields(self):
        owner = np.full(self.shape, -1, np.int32)
        owner[1, 1:3] = 5                                   # a bridge's deck
        owner[2, 1:3] = 9                                   # a word-rock's disc
        mine = cc.box_mask(self.shape, self.origin, self.box)
        counts = cc.claims(self.shape, self.origin, [self.box, (21, 23, 11, 13)])    # the rock's top core over the same box
        got = cc.takes(mine, mine, owner, 3, counts, keep=[5], give=[9])
        self.assertFalse(got[1, 1:3].any())
        self.assertTrue(got[2, 1:3].all())

    def test_a_built_cover_beyond_the_core_takes_raster_but_not_a_core(self):
        owner = np.full(self.shape, 7, np.int32)            # every point rastered to plate 7
        box = cc.box_mask(self.shape, self.origin, self.box)
        cover = cc.box_mask(self.shape, self.origin, (21, 24, 11, 13))   # the rect's land one column east of the core
        counts = cc.claims(self.shape, self.origin, [self.box, (23, 24, 12, 13)])   # another core at the cover's SE point
        got = cc.takes(cover, box, owner, 3, counts)
        self.assertTrue(got[1:3, 1:3].all() and got[1, 3])
        self.assertFalse(got[2, 3])


if __name__ == "__main__":
    unittest.main()
