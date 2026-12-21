"""Measure the fitted house envelope independently of kit-wall and room-centre flags."""
import unittest

from tools.house_census import model_support


class ModelSupport(unittest.TestCase):
    def test_face_centres_follow_the_fitted_turn(self):
        for side, expected in (("north", 1), ("south", -1), ("west", -1), ("east", 1)):
            with self.subTest(side=side):
                house = {"front": {"dir": side, "to": "yard"}}
                def ground(x, y):
                    return 7 + 16 * (x + y)

                row = model_support(house, [-.125, -.125, .25, .25], (4, 3, 2), 7, ground)
                self.assertEqual(row["front_centre"], expected)
                self.assertEqual(row["span"], [4, 2] if side in ("north", "south") else [2, 4])
                self.assertEqual((row["low"], row["high"]), (-3, 3))
                self.assertEqual(row["to"], "yard")

    def test_no_assumed_door_when_the_front_is_missing(self):
        self.assertIn("unknown", model_support({}, [0, 0, 1, 1], (3, 2, 2), 1, None))
