import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from tools import model_doors  # noqa: E402


def quad(x0, x1, y0, y1, z):
    return [[[x0, y0, z], [x1, y0, z], [x1, y1, z]], [[x0, y0, z], [x1, y1, z], [x0, y1, z]]]


def side(z0, z1, y0, y1, x):
    return [[[x, y0, z0], [x, y0, z1], [x, y1, z1]], [[x, y0, z0], [x, y1, z1], [x, y1, z0]]]


FRONT = quad(-2.0, -0.5, 0.0, 4.0, 1.0) + quad(0.5, 2.0, 0.0, 4.0, 1.0) + quad(-0.5, 0.5, 0.0, 4.0, 0.7)
BACK = quad(-2.0, 2.0, 0.0, 4.0, -1.0)
RIGHT = side(-1.0, 1.0, 0.0, 4.0, 2.0)
LEFT = side(-1.0, 1.0, 0.0, 4.0, -2.0)
EAVE = side(-1.0, 1.0, 3.9, 4.0, 2.5)


class Stands(unittest.TestCase):
    def test_the_table_says_how_far_each_face_stands_at_door_height(self):
        got = model_doors.stands(np.array(FRONT + BACK + RIGHT + LEFT, dtype=float))
        for face, at in (("front", 0.7), ("back", -1.0), ("right", 2.0), ("left", -2.0)):
            self.assertAlmostEqual(got[face], at, places=1, msg=face)

    def test_an_open_side_does_not_stand_where_the_opposite_wall_is_seen_through_it(self):
        got = model_doors.stands(np.array(FRONT + BACK + RIGHT + EAVE, dtype=float))
        self.assertNotIn("left", got)
        self.assertAlmostEqual(got["right"], 2.0, places=1)
        self.assertAlmostEqual(got["front"], 0.7, places=1)


if __name__ == "__main__":
    unittest.main()
