"""A sentence that gives a room's sides as one face is a face on each of its closed sides (FIX.568, bake/side_plan/side_facts.py whole_sides()):
22650 On Top of the Huge Rock, "The sides of the rock are sheer except the western edge where descent seems possible", stored by its
reading as one rise on side `down`, had no side fact at all, and its one open side was laid as rock. Rules over sentences.

    python3 -m unittest tests.test_whole_sides
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.side_plan import side_facts as sf  # noqa: E402


class WholeSides(unittest.TestCase):
    def test_the_sides_as_one_less_the_sides_excepted(self):
        self.assertEqual(sf.whole_sides("The sides of the rock are sheer except the western edge where descent seems possible."),
                         ["n", "e", "s"])
        self.assertEqual(sf.whole_sides("Surrounded by the sheer slopes of the Misty Mountains on all sides but west, you find yourself here."),
                         ["n", "e", "s"])
        self.assertEqual(sf.whole_sides("It is surrounded by sheer drops on every side, and gives a wide view of the land nearby."),
                         ["n", "e", "s", "w"])

    def test_a_face_named_after_the_exception_is_the_excepted_sides(self):
        # 105326: the one sheer side is the exception's, not every other side
        self.assertIsNone(sf.whole_sides("The rocky hill is smooth in its descent on all sides, except to the south, which gives way to a sheer cliff."))

    def test_a_sentence_that_names_its_side_is_that_sides(self):
        self.assertIsNone(sf.whole_sides("The sides of the cliffs to the west are almost vertical."))

    def test_no_face_word_no_face(self):
        self.assertIsNone(sf.whole_sides("A lush valley opens out all around, its sides green with grass."))


if __name__ == "__main__":
    unittest.main()
