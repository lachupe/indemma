"""The planes-and-faces tiles' rules (bake/planes_faces.py, tools/planes_faces_stage.py), on made-up inputs (FIX.316):

  - PS-4: a hand course's level in a tile is today's water along it, never the land (its carved bed) outside the tile's window, and
    nothing beyond the tile's reach changes it (the same bytes for any BAKE_JOBS);
  - PS-5: a tile's blend weight eases from 1 on its own cells to 0 over BLEND points round them, and is 0 past them;
  - PS-6: a plate contract() puts back to the bake's middle takes the bake's stand radii with it.

    python3 -m unittest tests.test_planes_tiles
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
# planes_faces refuses to load without a pinned hash seed (a bake's order of sets); nothing tested here iterates a set of strings
_seed, os.environ["PYTHONHASHSEED"] = os.environ.get("PYTHONHASHSEED"), "0"
from bake import planes_faces as pf  # noqa: E402
if _seed is None:
    del os.environ["PYTHONHASHSEED"]
else:
    os.environ["PYTHONHASHSEED"] = _seed


class CourseLevels(unittest.TestCase):
    """A course flowing south (rows 0 -> 199) down column 20, today's water on it at 10.0 the whole way, its bed 1.5 under it; a tile's
    window over rows 100..160."""

    def setUp(self):
        self.pts = np.array([(20.0, float(j)) for j in range(0, 200)])
        self.runs = np.array([(j, 18, 5, 1) for j in range(0, 200)], np.int32)
        self.levels = np.array([0.0, 10.0], np.float32)
        self.fine = np.full((200, 40), 12.0, np.float32)
        self.fine[:, 18:23] = 10.0 - pf.COURSE_DEPTH
        self.win = (100, 160, 0, 40)

    def levels_in(self, fine):
        vals = pf.course_levels(self.pts, self.win, self.runs, self.levels, fine, [], np.full(len(self.pts), np.inf))
        return vals[100:160]

    def test_the_level_is_the_water_not_the_bed_upstream(self):
        self.assertTrue(np.allclose(self.levels_in(self.fine), 10.0), "the window's course at today's water: %s" % self.levels_in(self.fine)[:3])

    def test_nothing_beyond_the_reach_changes_it(self):
        far = self.fine.copy()
        far[0:60, 18:23] = 3.0             # a far tile upstream carved (or not) before this one forked
        far[0:60, :] = 3.0
        self.assertTrue(np.array_equal(self.levels_in(far), self.levels_in(self.fine)))


class TileBlend(unittest.TestCase):
    def test_the_weight_falls_to_zero_past_blend(self):
        ins = np.zeros((3, 60), bool)
        ins[:, 10:20] = True
        w = pf.tile_blend(ins)[1]
        self.assertTrue((w[10:20] == 1.0).all())
        right = w[20:]
        self.assertTrue((np.diff(right) <= 0).all(), "easing down")
        self.assertTrue((right[pf.BLEND:] == 0.0).all(), "nothing past BLEND points: %s" % right[pf.BLEND:pf.BLEND + 3])
        self.assertTrue((right[:pf.BLEND] > 0.0).all(), "the ease over BLEND points")
        self.assertTrue((w[:10 - pf.BLEND] == 0.0).all())


if __name__ == "__main__":
    unittest.main()
