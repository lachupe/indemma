# tier: fast
import os
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import low_banks  # noqa: E402

BOX = {"west": 0, "east": 9, "south": 0, "north": 9}
PLATES = {"r": {"c": [5, 5]}}


def sides(side, crest):
    water = {"reaches": [{"id": 1, "level": 5.0}], "rooms": {"r": 1}, "closed_sides": [["r", side]]}
    size = 10 * low_banks.FINE
    J, I = np.meshgrid(np.arange(size), np.arange(size), indexing="ij")
    rect = low_banks.plate_rect(PLATES["r"])
    past = low_banks.open_sides.side_distances(I, J, rect, side, BOX, low_banks.FINE)[0]
    fine = np.where((past >= 1.0) & (past <= 3.0), np.float32(crest), np.float32(3.0))
    return low_banks.low_sides(BOX, water, PLATES, fine, np.zeros(fine.shape, bool))


class LowSides(unittest.TestCase):
    def test_land_behind_a_bank_that_holds_is_not_counted(self):
        for side in ("north", "south", "east", "west"):
            self.assertEqual(sides(side, 5.5), [], side)

    def test_land_behind_a_bank_under_the_water_is_counted(self):
        for side in ("north", "south", "east", "west"):
            self.assertEqual([r["side"] for r in sides(side, 5.0)], [side], side)


if __name__ == "__main__":
    unittest.main()
