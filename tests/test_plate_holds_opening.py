"""FIX.731: a way down's flat core grows to hold the small kind's opening only over land already at its floor
(bake/planes/planes_region.py core_holding_opening()): never more than a step off, never past its block, never over a face side."""
from __future__ import annotations

import os
import unittest

import numpy as np

os.environ.setdefault("PYTHONHASHSEED", "0")      # bake/planes/planes_faces.py asks for it (tests/test_canyon_walls.py does the same)

from bake.planes import planes_faces as pf  # noqa: E402
from bake.planes import planes_region as R  # noqa: E402

REACH = 1.65        # a synthetic reach (the bake reads WayRules.small_plate_reach() from the settle input)
FLOOR = 10.0


def land(shape=(40, 40), value=FLOOR):
    return np.full(shape, value, np.float64)


def level_on(heights):
    def level(points):
        off = 0.0
        for i, j in points:
            if not (0 <= j < heights.shape[0] and 0 <= i < heights.shape[1]):
                return None
            off = max(off, abs(float(heights[j, i]) - FLOOR))
        return off
    return level


def holds(box):
    return min(pf.core_rim(*box)) >= REACH


SHORT = (19, 21, 18, 21)        # two points east-west, three north-south: rim 0.98 east, too small


class Growth(unittest.TestCase):
    def test_the_short_core_holds_nothing(self):
        self.assertFalse(holds(SHORT))

    def test_grows_over_level_land_until_it_holds(self):
        grown = R.core_holding_opening(SHORT, REACH, level_on(land()))
        self.assertTrue(holds(grown))
        self.assertTrue(grown[0] <= SHORT[0] and grown[1] >= SHORT[1] and grown[2] <= SHORT[2] and grown[3] >= SHORT[3])
        self.assertLessEqual(max(SHORT[0] - grown[0], grown[1] - SHORT[1], SHORT[2] - grown[2], grown[3] - SHORT[3]), R.OPENING_GROW_MAX)

    def test_never_over_land_more_than_a_step_off(self):
        heights = land()
        heights[:, :SHORT[0]] = FLOOR + pf.STEP_MAX + 0.5      # a bank up to the west
        heights[:, SHORT[1]:] = FLOOR - pf.STEP_MAX - 0.5      # a drop to the east
        self.assertEqual(R.core_holding_opening(SHORT, REACH, level_on(heights)), SHORT)
        heights[:, SHORT[1]:] = FLOOR - pf.STEP_MAX + 0.2      # within a step east: it grows there, and only there
        grown = R.core_holding_opening(SHORT, REACH, level_on(heights))
        self.assertTrue(holds(grown))
        self.assertEqual(grown[0], SHORT[0])

    def test_prefers_the_levelest_side(self):
        heights = land()
        heights[:, :SHORT[0]] = FLOOR + 1.0
        heights[:, SHORT[1]:] = FLOOR + 0.2
        grown = R.core_holding_opening(SHORT, REACH, level_on(heights))
        self.assertEqual(grown[0], SHORT[0])
        self.assertGreater(grown[1], SHORT[1])

    def test_stops_at_its_block(self):
        self.assertEqual(R.core_holding_opening(SHORT, REACH, level_on(land()), within=SHORT), SHORT)
        grown = R.core_holding_opening(SHORT, REACH, level_on(land()), within=(SHORT[0] - 1, SHORT[1], 0, 40))
        self.assertEqual(grown[1], SHORT[1])

    def test_never_over_a_face_side(self):
        # the 8548 ledge: both short sides carry a face: nothing grows
        self.assertEqual(R.core_holding_opening(SHORT, REACH, level_on(land()), faces=frozenset("we")), SHORT)
        grown = R.core_holding_opening(SHORT, REACH, level_on(land()), faces=frozenset("w"))
        self.assertEqual(grown[0], SHORT[0])
        self.assertTrue(holds(grown))

    def test_never_into_another_core(self):
        neighbour = (SHORT[1], SHORT[1] + 3, 0, 40)
        grown = R.core_holding_opening(SHORT, REACH, level_on(land()), others=[neighbour])
        self.assertEqual(grown[1], SHORT[1])

    def test_off_the_window_refuses(self):
        corner = (0, 2, 0, 3)
        self.assertEqual(R.core_holding_opening(corner, REACH, level_on(land()), faces=frozenset("e")), corner)

    def test_a_core_that_holds_is_unchanged(self):
        big = (15, 25, 15, 25)
        self.assertTrue(holds(big))
        self.assertEqual(R.core_holding_opening(big, REACH, level_on(land(value=FLOOR + 9.0))), big)

    def test_no_reach_no_growth(self):
        self.assertEqual(R.core_holding_opening(SHORT, 0.0, level_on(land())), SHORT)


if __name__ == "__main__":
    unittest.main()
