"""B7 (bake/planes/floor_cuts.py): no cut of the land stays between two points of one room's floor; a cut on a floor's rim, between two rooms'
floors, under an upper storey or in a fall room is left as it is."""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.planes import floor_cuts as fc  # noqa: E402
from bake.shared.land_codecs import CUT_EAST, CUT_SOUTH, EAST_Q_SHIFT, SOUTH_Q_SHIFT  # noqa: E402


class Clear(unittest.TestCase):
    def test_a_cut_inside_one_floor_goes_with_its_crossing(self):
        cuts = np.zeros((8, 8), np.uint8)
        cuts[2, 2] = CUT_EAST | (5 << EAST_Q_SHIFT) | CUT_SOUTH | (3 << SOUTH_Q_SHIFT)
        got = fc.clear(cuts, {"1": {"core": [1, 5, 1, 5]}})
        self.assertEqual(got, {"edges": 2, "rooms": 1})
        self.assertEqual(int(cuts[2, 2]), 0)

    def test_a_cut_on_the_rim_or_between_two_floors_stays(self):
        cuts = np.zeros((8, 8), np.uint8)
        cuts[2, 4] = CUT_EAST          # from the floor's last column out to free land
        cuts[2, 5] = CUT_EAST          # from free land (between the floors) on
        rooms = {"1": {"core": [1, 5, 1, 5]}, "2": {"core": [6, 8, 1, 5]}}
        cuts[1, 7] = CUT_SOUTH          # inside room 2: goes
        got = fc.clear(cuts, rooms)
        self.assertEqual(got["edges"], 1)
        self.assertEqual((int(cuts[2, 4]), int(cuts[2, 5]), int(cuts[1, 7])), (CUT_EAST, CUT_EAST, 0))

    def test_two_floors_side_by_side_keep_the_cut_between_them(self):
        cuts = np.zeros((4, 8), np.uint8)
        cuts[1, 3] = CUT_EAST           # the last column of room 1 to the first of room 2: a face between two rooms
        got = fc.clear(cuts, {"1": {"core": [0, 4, 0, 4]}, "2": {"core": [4, 8, 0, 4]}})
        self.assertEqual(got["edges"], 0)

    def test_storeys_and_skipped_rooms_keep_their_cuts(self):
        cuts = np.zeros((6, 6), np.uint8)
        cuts[1, 1] = CUT_EAST
        cuts[4, 1] = CUT_EAST
        got = fc.clear(cuts, {"up": {"core": [0, 4, 0, 3], "storey": 1}, "fall": {"core": [0, 4, 3, 6]}}, skip={"fall"})
        self.assertEqual(got["edges"], 0)


if __name__ == "__main__":
    unittest.main()
