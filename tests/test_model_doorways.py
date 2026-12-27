import json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from tools import model_doors  # noqa: E402


def quad(x0, x1, y0, y1, z):
    a, b, c, d = (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)
    return [(a, b, c), (a, c, d)]


def house(hole=None, recess=1.0):
    if not hole:
        return np.array(quad(-2, 2, 0, 3, 1) + quad(-2, 2, 0, 3, -1), float)
    x0, x1, y0, y1 = hole
    wall = quad(-2, x0, 0, 3, 1) + quad(x1, 2, 0, 3, 1) + quad(x0, x1, y1, 3, 1)
    if y0 > 0:
        wall += quad(x0, x1, 0, y0, 1)
    return np.array(wall + quad(x0, x1, y0, y1, 1 - recess) + quad(-2, 2, 0, 3, -1), float)


class Doorway(unittest.TestCase):
    def test_a_hole_from_the_ground_is_measured_where_it_stands(self):
        found = model_doors.open_doorway(house((0.0, 1.0, 0.0, 2.0)), "front")
        self.assertIsNotNone(found)
        for key, want in (("width", 1.0), ("height", 2.0), ("sill", 0.0), ("at", 0.5), ("inset", 0.0), ("depth", 1.0)):
            self.assertAlmostEqual(found[key], want, delta=0.08, msg=key)
        self.assertEqual(found["shape"], "square")

    def test_a_door_modelled_shut_is_a_shallow_doorway(self):
        found = model_doors.open_doorway(house((-0.5, 0.5, 0.0, 2.0), 0.1), "front")
        self.assertIsNotNone(found)
        self.assertAlmostEqual(found["depth"], 0.1, delta=0.02)

    def test_a_plain_wall_and_a_window_show_no_doorway(self):
        self.assertIsNone(model_doors.open_doorway(house(), "front"))
        self.assertIsNone(model_doors.open_doorway(house((-0.5, 0.5, 1.2, 2.4)), "front"))

    def test_the_stored_table_holds_a_leafless_models_doorway_and_none_where_a_leaf_hangs(self):
        with open(os.path.join(ROOT, "data", "model_doors.json"), encoding="utf-8") as handle:
            kept = json.load(handle)["models"]
        temple = [v for k, v in kept.items() if k.endswith("/Temple_Ancient_Stone")]
        self.assertTrue(temple and temple[0].get("open", {}).get("front"))
        self.assertEqual([k for k, v in kept.items() if set(v.get("open", {})) & set(v["faces"])], [])


if __name__ == "__main__":
    unittest.main()
