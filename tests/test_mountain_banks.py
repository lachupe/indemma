"""The mountains' rivers lie lowest (FIX.263) and their falls are no flat planes (FIX.264): bake/mountain/field.py.

    python3 -m unittest tests.test_mountain_banks
"""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.mountain import field as mountain  # noqa: E402

BOX = {"west": 0, "east": 19, "south": 0, "north": 19}


class Banks(unittest.TestCase):
    def test_the_land_rises_from_a_river_s_banks(self):
        rows = cols = 20 * mountain.MID
        # a river room of one cell at level 100 in the middle of the box
        least, owner = mountain.bank_floor(BOX, 0, 0, rows, cols, [((10, 10, 1, 1), 100.0, "8187")], 16.0 / mountain.MID)
        r = (BOX["north"] + 0.5 - 10.5) * mountain.MID - 0.5
        c = (10.5 - (BOX["west"] - 0.5)) * mountain.MID - 0.5
        r, c = int(round(r)), int(round(c))
        self.assertEqual(least[r, c], -np.inf, "the river's own rect: its bed is the planes stage's")
        beside = least[r, c + 3]
        self.assertGreater(beside, 100.0, "the bank stands over the water")
        self.assertGreater(least[r, c + 8], beside, "and rises further out")
        self.assertEqual(owner[r, c + 3], 0)
        self.assertEqual(least[r, c + 3 * mountain.MID + 6], -np.inf, "beyond BANK_REACH nothing")


if __name__ == "__main__":
    unittest.main()
