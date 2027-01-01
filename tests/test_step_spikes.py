"""The needles and pits each step of the join adds beside rooms, told by the step's name (bake/shared/needles.py Added, FEAT.643), on a small
made-up land.

    PYTHONPATH=tests python3 -m unittest test_step_spikes
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared.grid import FINE  # noqa: E402
from bake.shared.land_codecs import CUT_EAST, CUT_SOUTH  # noqa: E402
from bake.shared.needles import Added  # noqa: E402

CELLS = 10
MIDDLE = 4 * FINE + FINE // 2


class StepSpikes(unittest.TestCase):
    def setUp(self):
        self.land = np.zeros((CELLS * FINE, CELLS * FINE), np.float32)
        self.cuts = np.zeros(self.land.shape, np.uint8)
        self.core = [MIDDLE - 1, MIDDLE + 2, MIDDLE - 1, MIDDLE + 2]

    def added(self):
        return Added(self.land, [self.core], self.cuts)

    def test_each_step_answers_for_its_own(self):
        added = self.added()
        self.land[MIDDLE, MIDDLE] = 2.0
        added.step("needle", self.land)
        added.step("nothing", self.land)
        self.land[MIDDLE, MIDDLE + 4] = -2.0
        self.land[MIDDLE, MIDDLE] = 3.0
        added.step("pit", self.land)
        self.assertEqual(added.steps, {"needle": [1, 0], "nothing": [0, 0], "pit": [0, 1]})
        self.assertEqual(added.line(), "needle 1 needles 0 pits, pit 0 needles 1 pits")

    def test_a_point_left_alone_by_the_land_round_it_counts(self):
        self.land[:] = 5.0
        added = self.added()
        self.land[MIDDLE - 1:MIDDLE + 2, MIDDLE - 1:MIDDLE + 2] = 0.0
        self.land[MIDDLE, MIDDLE] = 5.0
        self.assertEqual(added.step("dug round", self.land), [1, 0])

    def test_a_step_told_twice_adds_up_and_a_cured_spike_takes_none_away(self):
        added = self.added()
        self.land[MIDDLE, MIDDLE] = 2.0
        added.step("step", self.land)
        self.land[MIDDLE, MIDDLE] = 0.0
        added.step("step", self.land)
        self.land[MIDDLE, MIDDLE] = 2.0
        added.step("step", self.land)
        self.assertEqual(added.steps, {"step": [2, 0]})

    def test_wild_land_and_the_rim_are_not_counted(self):
        added = self.added()
        for j, i in ((MIDDLE, MIDDLE + 2 * FINE), (MIDDLE - 2 * FINE, MIDDLE), (0, 0), (CELLS * FINE - 1, 3)):
            self.land[j, i] = 9.0
        self.assertEqual(added.step("wild", self.land), [0, 0])
        self.land[MIDDLE + FINE, MIDDLE - FINE] = 9.0
        self.assertEqual(added.step("the cell beside", self.land), [1, 0])

    def test_a_room_at_the_corner_of_the_land_has_its_cells(self):
        self.core = [2, 5, CELLS * FINE - 5, CELLS * FINE - 2]
        added = self.added()
        self.land[CELLS * FINE - 2, 1] = 9.0
        self.assertEqual(added.step("corner", self.land), [1, 0])

    def test_only_the_points_a_cut_joins_are_asked(self):
        self.cuts[MIDDLE:MIDDLE + 2, MIDDLE - 1] = CUT_EAST
        self.cuts[MIDDLE:MIDDLE + 2, MIDDLE + 1] = CUT_EAST
        self.cuts[MIDDLE - 1, MIDDLE:MIDDLE + 2] = CUT_SOUTH
        self.cuts[MIDDLE + 1, MIDDLE:MIDDLE + 2] = CUT_SOUTH
        added = self.added()
        self.land[MIDDLE:MIDDLE + 2, MIDDLE:MIDDLE + 2] = 8.0
        self.assertEqual(added.step("a plateau behind its cuts", self.land), [0, 0])
        self.land[MIDDLE, MIDDLE] = 10.0
        self.assertEqual(added.step("a needle on it", self.land), [1, 0])
        self.land[MIDDLE + 1, MIDDLE - 1] = 6.0
        self.assertEqual(added.step("land at the foot, far under the top", self.land), [1, 0])

    def test_land_without_cuts(self):
        added = Added(self.land, [self.core])
        self.land[MIDDLE, MIDDLE] = -2.0
        self.assertEqual(added.step("pit", self.land), [0, 1])


if __name__ == "__main__":
    unittest.main()
