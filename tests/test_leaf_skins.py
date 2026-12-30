import json
import os
import unittest

import numpy as np

from tools import doorway_openings

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARCHED = "wallkits/mannish/door-leaf"


def quad(x0, y0, x1, y1, z=0.0):
    a, b, c, d = (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)
    return [(a, b, c), (a, c, d)]


def box(x0, y0, x1, y1, z0, z1):
    return quad(x0, y0, x1, y1, z0) + quad(x0, y0, x1, y1, z1)


def ring():
    outer = [(-1.0, 0.0), (-1.0, 3.0), (1.0, 3.0), (1.0, 0.0)]
    inner = [(-0.8, 0.0), (-0.8, 2.8), (0.8, 2.8), (0.8, 0.0)]
    tris = []
    for z in (-0.1, 0.1):
        for i in range(3):
            a, b = (*outer[i], z), (*outer[i + 1], z)
            c, d = (*inner[i + 1], z), (*inner[i], z)
            tris += [(a, b, c), (a, c, d)]
    for i in range(3):
        a, b = (*outer[i], -0.1), (*outer[i + 1], -0.1)
        c, d = (*outer[i + 1], 0.1), (*outer[i], 0.1)
        tris += [(a, b, c), (a, c, d)]
    return tris


class Surround(unittest.TestCase):
    def test_a_ring_round_the_boards_is_a_surround(self):
        tris = np.array(ring() + box(-0.8, 0.0, 0.8, 2.8, -0.04, 0.04))
        self.assertEqual(int(doorway_openings.surround(tris).sum()), len(ring()))

    def test_boards_that_fill_their_own_bounds_are_the_leaf(self):
        tris = np.array(box(-1.0, 0.0, 1.0, 3.0, -0.1, 0.1) + box(-0.5, 1.0, 0.5, 1.2, -0.05, 0.05))
        self.assertFalse(doorway_openings.surround(tris).any())

    def test_a_ring_with_nothing_in_it_is_the_leaf(self):
        self.assertFalse(doorway_openings.surround(np.array(ring())).any())


class Shipped(unittest.TestCase):
    def test_a_leaf_with_a_surround_has_a_record_without_it(self):
        with open(os.path.join(HERE, doorway_openings.SKINS)) as handle:
            models = json.load(handle)["models"]
        self.assertIn(ARCHED, models)
        for name, record in models.items():
            points = np.array(record["points"]).reshape(-1, 3)
            tris = points[np.array(record["faces"]).reshape(-1, 3)]
            self.assertFalse(doorway_openings.surround(tris).any(), name)
            whole = doorway_openings.triangles(os.path.join(HERE, "assets", name + ".glb"))
            self.assertEqual(len(tris), int((~doorway_openings.surround(whole)).sum()), name)


if __name__ == "__main__":
    unittest.main()
