# guards: bake/side_plan/side_stand.py, bake/side_pieces/side_kits.py
"""B5 step 4: whose a wall shared by two rooms is, on synthetic segments, by its one owner side_kits.tiers() (bake/side_plan/side_stand.py keeps the two
constants): a drop of FACE_STEP or more is the higher room's; a smaller step a wall of each room's own. What a wall stands on is the support
surface (bake/side_pieces/support.py, FIX.792)."""
import unittest

from bake.side_pieces import side_kits as sk
from bake.side_plan import side_stand as ss


class Tiers(unittest.TestCase):
    def test_a_drop_is_the_higher_rooms_a_step_each_rooms_own(self):
        both = [True, True]
        self.assertEqual(len(sk.tiers([2.0, 2.2, 2.0], 4.0, both)), 1, "floors that agree: one wall")
        drop = sk.tiers([2.0, 2.0 + ss.FACE_STEP, 2.0], 4.0, both)
        self.assertEqual(len(drop), 1)
        self.assertTrue(drop[0][2], "FACE_STEP apart: the higher room's, lifted onto its floor")
        self.assertAlmostEqual(drop[0][0], 2.0 + ss.FACE_STEP - sk.TIER_SINK)
        step = sk.tiers([2.0, 4.0, 2.0], 1.0, both)
        self.assertEqual([t[2] for t in step], [False, True], "under FACE_STEP, too far to stretch: a wall of each room's own")

    def test_no_second_copy_of_the_rule(self):
        for name in ("courses", "floors_of", "courses_of"):
            self.assertFalse(hasattr(ss, name), "side_kits.tiers() owns whose a wall is (one writer)")

    def test_the_face_step_is_the_one_constant(self):
        from bake import shape_checks
        self.assertIs(ss.FACE_STEP, shape_checks.FACE_STEP)
        from tools import side_closers_census
        self.assertIs(ss.FACE_STEP, side_closers_census.FACE_STEP)


if __name__ == "__main__":
    unittest.main()
