"""The shipped far pictures show the baked mountain country: every cell the country holds whole is whole in the picture, and land far from any
of it takes none. tests/redhorn_pass_smoke.gd holds the country itself against the rooms' terrain.

    python3 -m unittest tests.test_far_levels_country
"""
# tier: fast
# reads: world
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.far import far_levels_file as flf  # noqa: E402
from bake.shared import game_file  # noqa: E402
from bake.shared.grid import CELL_UNITS  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")
INPUTS = os.path.join(WORLD, "land_inputs.bin")
FAR = os.path.join(WORLD, flf.PART_NAME % 0)
COUNTRY_PASS = 1
WHOLE = 255
SHOWN_WHOLE = 212
SHOWN_NONE = 7


@unittest.skipUnless(os.path.exists(INPUTS) and os.path.exists(FAR), "no shipped far pictures")
class FarCountry(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        value = game_file.read_file(INPUTS)
        west, north, wide, deep = (int(a) for a in tuple(value["box"]))
        cls.country = np.frombuffer(bytes(value["country"]), np.uint8).reshape(deep, wide)
        levels, blobs = flf.read(WORLD)
        spec = levels[0]
        span, texel = spec["texel"] * spec["tile"], spec["texel"]
        east = int(CELL_UNITS) * (west + np.arange(wide))
        south = int(CELL_UNITS) * (np.arange(deep) - north)
        cls.picture = np.full(cls.country.shape, -1, np.int16)
        for row_tile in np.unique(south // span):
            for column_tile in np.unique(east // span):
                blob = blobs.get((0, int(column_tile), int(row_tile)))
                if blob is None:
                    continue
                alpha = flf.mips_in(spec, flf.passes_of(spec, blob)[COUNTRY_PASS])[0][..., 3]
                rows, columns = np.flatnonzero(south // span == row_tile), np.flatnonzero(east // span == column_tile)
                down, across = ((south[rows] - row_tile * span) // texel).astype(np.int64), ((east[columns] - column_tile * span) // texel).astype(np.int64)
                cls.picture[np.ix_(rows, columns)] = alpha[np.ix_(down + spec["apron"], across + spec["apron"])]

    def test_a_cell_of_whole_mountain_country_is_whole_in_the_far_picture(self):
        whole = self.country == WHOLE
        self.assertGreater(int(whole.sum()), 0)
        thin = np.argwhere(whole & (self.picture < SHOWN_WHOLE))
        self.assertEqual(len(thin), 0, "%d of %d cells of whole country are under %d in the far picture, first (row, column): %s" % (
            len(thin), whole.sum(), SHOWN_WHOLE, thin[:8].tolist()))

    def test_land_far_from_mountain_country_takes_none_in_the_far_picture(self):
        around = np.pad(self.country, 1)
        deep, wide = self.country.shape
        clear = np.logical_and.reduce([around[y:y + deep, x:x + wide] == 0 for y in range(3) for x in range(3)]) & (self.picture >= 0)
        self.assertGreater(int(clear.sum()), 0)
        stained = np.argwhere(clear & (self.picture > SHOWN_NONE))
        self.assertEqual(len(stained), 0, "%d of %d cells clear of the country are over %d in the far picture, first (row, column): %s" % (
            len(stained), clear.sum(), SHOWN_NONE, stained[:8].tolist()))


if __name__ == "__main__":
    unittest.main()
