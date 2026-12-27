from __future__ import annotations

import unittest

import numpy as np

from bake.planes import building_fronts
from bake.tools import seat_census


class BeforeFace(unittest.TestCase):
    def setUp(self):
        along, out = np.meshgrid(np.linspace(-8.0, 8.0, 65), np.linspace(-12.0, 6.0, 73))
        self.out, self.along = out, along
        self.land = np.zeros(out.shape)
        self.core = out <= -5.0

    def spot(self, over=None):
        return building_fronts.before_face(self.land, self.out, self.along, 0.0, 2.8, 2.2, 0.0, self.core, over)

    def test_level_land_beyond_the_line_keeps_the_box_on_the_line(self):
        self.assertIsNone(self.spot())
        self.assertIsNone(self.spot(lambda trial: None))

    def test_a_box_over_another_house_on_the_line_stands_inside_where_the_seat_census_knows_it(self):
        back = self.spot(lambda trial: "a house pad" if not trial.get("inside") or trial["back"] < 1.0 else None)
        self.assertEqual(back, building_fronts.BACKS[-1])
        self.assertTrue(seat_census.seat_rule_door({"inside": True, "back": back}))


if __name__ == "__main__":
    unittest.main()
