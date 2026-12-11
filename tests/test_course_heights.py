"""course.height (FIX.794 sweep S5): a built course stands as tall in the bake as beside its gate in the game. data/course_heights.json is the
one home; the bake's courses (bake/side_pieces/side_pieces.py SPEC, bake/side_pieces/side_bodies.py) read it through bake/land/course_heights.py, the game's gate and
town fences through CourseHeights (src/runtime/rooms/course_heights.gd). The user's MAPEDIT.901: "make the fence higher. like 1m at least.
and thicker".

    python3 -m unittest tests.test_course_heights
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.side_pieces import side_bodies
from bake.side_pieces import side_pieces
from bake.land import course_heights  # noqa: E402


class OneHeight(unittest.TestCase):
    def test_the_bake_courses_stand_at_the_file_height(self):
        for kind, row in (("fence", "fence"), ("fence", "field_fence"), ("palisade", "palisade")):
            self.assertEqual(side_pieces.SPEC[row][2], course_heights.height_of(kind), row)
        self.assertEqual(side_bodies.PALISADE_H, course_heights.height_of("palisade"))

    def test_a_fence_is_at_least_a_man_high(self):
        # the user, MAPEDIT.901: "like 1m at least"; a gate's fence beside a man-high gate
        self.assertGreaterEqual(course_heights.height_of("fence"), 1.0)
        self.assertGreaterEqual(course_heights.height_of("palisade"), course_heights.height_of("fence"))


if __name__ == "__main__":
    unittest.main()
