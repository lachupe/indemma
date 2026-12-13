"""Godot's Math::round and Math::snapped on doubles (bake/shared/vec32.py roundf, roundi, snappedf; godot_math binds the same):
round is std::round, half away from zero and exact, never floor(x + 0.5); snapped floors x / step + 0.5 and keeps x at step 0.

    python3 -m unittest tests.test_godot_round
"""
import math
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.layout_py import godot_math as gm  # noqa: E402
from bake.shared import vec32  # noqa: E402


class Round(unittest.TestCase):
    def test_halves_go_away_from_zero(self):
        self.assertEqual([vec32.roundf(x) for x in (0.5, 1.5, 2.5, -0.5, -1.5, -2.5)], [1.0, 2.0, 3.0, -1.0, -2.0, -3.0])
        self.assertEqual([vec32.roundi(x) for x in (2.5, -2.5, 2.4999, -2.4999)], [3, -3, 2, -2])

    def test_the_largest_double_below_a_half_rounds_down(self):
        below = math.nextafter(0.5, 0.0)
        self.assertEqual(vec32.roundf(below), 0.0)
        self.assertEqual(vec32.roundf(-below), -0.0)
        self.assertEqual(math.copysign(1.0, vec32.roundf(-below)), -1.0)

    def test_whole_numbers_past_the_mantissa_stay(self):
        odd = 2.0 ** 52 + 1.0
        self.assertEqual(vec32.roundf(odd), odd)
        self.assertEqual(vec32.roundf(-odd), -odd)

    def test_nan_and_infinity_stay(self):
        self.assertTrue(math.isnan(vec32.roundf(math.nan)))
        self.assertEqual(vec32.roundf(-math.inf), -math.inf)

    def test_snapped_floors_toward_the_step_and_keeps_a_zero_step(self):
        self.assertEqual(vec32.snappedf(0.125, 0.25), 0.25)
        self.assertEqual(vec32.snappedf(-0.125, 0.25), 0.0)
        self.assertEqual(vec32.snappedf(1.234, 0.0), 1.234)

    def test_the_layout_port_has_no_other_rounding(self):
        self.assertIs(gm.roundf, vec32.roundf)
        self.assertIs(gm.roundi, vec32.roundi)
        self.assertIs(gm.snappedf, vec32.snappedf)


if __name__ == "__main__":
    unittest.main()
