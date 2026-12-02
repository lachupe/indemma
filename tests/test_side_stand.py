# guards: bake/side_stand.py
"""B5 step 4: whose a wall shared by two rooms is (bake/side_stand.py), on synthetic sides: a drop of FACE_STEP or more is the higher room's; a
smaller step is a course of each room's own. Ownership only: what a wall stands on is the support surface (bake/support.py, FIX.792)."""
import unittest

from bake import side_stand as ss


class Courses(unittest.TestCase):
    def test_a_drop_is_the_higher_rooms_a_step_each_rooms_own(self):
        self.assertEqual(ss.courses([2.0, 2.2]), [2.0])
        self.assertEqual(ss.courses([2.0, 5.0]), [5.0], "FACE_STEP apart: the higher owns it")
        self.assertEqual(ss.courses([9.0, 2.0]), [9.0])
        self.assertEqual(ss.courses([2.0, 4.9]), [2.0, 4.9], "under FACE_STEP: two courses")
        self.assertEqual(ss.courses([2.0, None]), [])
        self.assertEqual(ss.courses([]), [])

    def test_the_face_step_is_the_one_constant(self):
        from bake import shape_checks
        self.assertIs(ss.FACE_STEP, shape_checks.FACE_STEP)
        from tools import side_closers_census
        self.assertIs(ss.FACE_STEP, side_closers_census.FACE_STEP)


if __name__ == "__main__":
    unittest.main()
