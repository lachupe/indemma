"""B7 step 4 (bake/inputs/core_claims.py narrowed(), ADR 0168): a crest's or canyon's member keeps as its core the box of points it still holds
after the narrowing; at least 2 x 2, else the core stays whole; a core the narrowing did not touch stays as it was."""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import core_claims as cc  # noqa: E402


class Narrowed(unittest.TestCase):
    def setUp(self):
        self.origin = (10, 20)                              # rows from 10, columns from 20
        self.box = (21, 27, 11, 17)                         # columns 21-26, rows 11-16: a 6 x 6 core
        self.owner = np.full((8, 8), -1, np.int32)
        self.owner[1:7, 1:7] = 3                            # plate 3 holds its whole core

    def test_an_untouched_core_stays(self):
        self.assertEqual(cc.narrowed(self.box, self.owner, self.origin, 3), self.box)

    def test_a_walled_side_given_up_shrinks_the_core_to_what_is_kept(self):
        self.owner[1:7, 5:7] = -1                           # the east two columns given up to the face
        self.owner[1, 1] = -1                               # and the north-west corner
        got = cc.narrowed(self.box, self.owner, self.origin, 3)
        c0, c1, c2, c3 = got
        kept = self.owner[c2 - 10:c3 - 10, c0 - 20:c1 - 20]
        self.assertTrue((kept == 3).all())                  # every point of the new core is the room's
        self.assertTrue(self.box[0] <= c0 < c1 <= self.box[1] and self.box[2] <= c2 < c3 <= self.box[3])
        self.assertEqual(c1, 25)                            # the given-up columns left the core
        self.assertGreaterEqual((c1 - c0) * (c3 - c2), 9)   # the rest stays a crowd's floor

    def test_never_under_two_by_two(self):
        self.owner[1:7, 2:7] = -1                           # a knife strip one column wide is all it keeps
        self.assertIsNone(cc.narrowed(self.box, self.owner, self.origin, 3))

    def test_a_core_past_the_window_keeps_its_outer_side(self):
        box = (17, 27, 11, 17)                              # reaches three columns west of the window
        self.owner[1:7, 0] = 3
        self.owner[1:7, 6:8] = -1
        got = cc.narrowed(box, self.owner, self.origin, 3)
        self.assertEqual(got[0], 17)
        self.assertEqual(got[1], 26)

    def test_kept_box_is_all_true(self):
        rng = np.random.default_rng(0)
        for _ in range(50):
            sub = rng.random((6, 7)) > 0.2
            a0, a1, b0, b1 = cc.kept_box(sub)
            if a1 > a0 and b1 > b0:
                self.assertTrue(sub[a0:a1, b0:b1].all())


if __name__ == "__main__":
    unittest.main()
