"""bake/tools/influence.py on fixture arrays: the rings, the reach at a tolerance, wet/dry points (FEAT.163 step 3).

    python3 -m unittest tests.test_bake_influence        (or tests/run_all.sh python_unittests)
"""
import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from bake.tools import influence  # noqa: E402


class RingTable(unittest.TestCase):
    def setUp(self):
        # 2 points a cell, origin (west 0, north 40): a 80 x 80 point raster covers cells x 0..40, y 0..40 (north 40 down)
        self.a = np.zeros((80, 80), np.float32)
        self.center = (10.0, 30.0)

    def point(self, b, x, y, value):
        b[int((40 - y) * 2), int(x * 2)] = value

    def test_no_difference(self):
        table = influence.ring_table(influence.delta_of(self.a, self.a), 2, (0, 40), self.center, (0.01, 0.001))
        self.assertEqual(table["changed"], 0)
        self.assertEqual(table["reach"], {0.01: None, 0.001: None})

    def test_rings_and_reach(self):
        b = self.a.copy()
        self.point(b, 10.25, 30.25, 0.5)      # inside the first cell
        self.point(b, 13.25, 30.25, 0.05)     # 3 cells away: ring 2-4
        self.point(b, 10.25, 7.25, 0.004)     # 23 cells: ring 16-32, under 1 cm, over 1 mm
        table = influence.ring_table(influence.delta_of(self.a, b), 2, (0, 40), self.center, (0.01, 0.001))
        rings = {r["ring"]: r for r in table["rings"]}
        self.assertEqual(rings["0-1"]["max"], 0.5)
        self.assertAlmostEqual(rings["2-4"]["max"], 0.05, places=6)
        self.assertEqual(rings["16-32"]["changed"], 1)
        self.assertEqual(table["changed"], 3)
        self.assertAlmostEqual(table["reach"][0.01], 3.0, delta=0.5)
        self.assertAlmostEqual(table["reach"][0.001], 23.0, delta=0.5)

    def test_wet_and_dry(self):
        a = self.a.copy()
        a[:] = np.nan
        b = a.copy()
        b[0, 0] = 3.0
        delta = influence.delta_of(a, b)
        self.assertTrue(np.isinf(delta[0, 0]))
        self.assertEqual(int((delta > 0).sum()), 1)

    def test_bytes_take_the_largest_channel(self):
        a = np.zeros((4, 4, 2), np.uint8)
        b = a.copy()
        b[1, 1] = (3, 200)
        self.assertEqual(int(influence.delta_of(a, b)[1, 1]), 200)


if __name__ == "__main__":
    unittest.main()
