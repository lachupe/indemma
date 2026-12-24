"""MAPEDIT.1152 (bake/planes/patch_cap.py): a mound in the corner of a patch miniature's cell is eased down to the patch's level; the rooms'
floors, the low land and every other place stay."""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.planes import patch_cap as pc  # noqa: E402


def room(core, floor, land=True):
    return {"core": core, "floor": floor, "land": land}


SPACE = {"family": "patch", "display": "miniature", "footprint": [[0, 0, 0]], "rooms": ["1", "2"]}


class Patches(unittest.TestCase):
    ROOMS = {"1": room([20, 22, 20, 22], 30.0), "2": room([22, 24, 20, 22], 30.0)}

    def test_one_level_patch_of_land_rooms_in_one_cell(self):
        self.assertEqual([p[0] for p in pc.patches({"a": SPACE}, self.ROOMS)], ["a"])

    def test_every_other_space_is_left(self):
        others = {"b": dict(SPACE, family="ruin"), "c": dict(SPACE, display="portal"), "d": dict(SPACE, footprint=[[0, 0, 0], [1, 0, 0]]),
                  "e": dict(SPACE, rooms=["1", "3"])}
        rooms = dict(self.ROOMS, **{"3": room([30, 32, 20, 22], 30.0, land=False)})
        self.assertEqual(pc.patches(others, rooms), [])
        self.assertEqual(pc.patches({"a": SPACE}, dict(self.ROOMS, **{"2": room([22, 24, 20, 22], 32.0)})), [])


class Cap(unittest.TestCase):
    ROOMS = {"1": room([20, 22, 20, 22], 30.0), "9": room([8, 10, 20, 22], 36.0, land=False)}
    FOUND = [("a", [[20, 22, 20, 22]], 30.0)]

    def test_a_mound_is_eased_and_nothing_else_moves(self):
        fine = np.full((48, 48), 28.0)
        fine[20:22, 20:22] = 30.0
        fine[23, 23] = 37.0          # the dome beside the floor
        fine[21, 19] = 30.8          # within SLACK
        fine[20, 9] = 36.0           # another room's core
        fine[20, 40] = 45.0          # beyond REACH
        before = fine.copy()
        self.assertEqual(pc.cap(fine, self.ROOMS, self.FOUND), {"a": 1})
        self.assertTrue(31.0 <= fine[23, 23] < 33.0)
        fine[23, 23] = before[23, 23]
        np.testing.assert_array_equal(fine, before)

    def test_land_stays_up_beside_a_higher_room(self):
        rooms = dict(self.ROOMS, **{"9": room([15, 17, 20, 22], 36.0, land=False)})
        fine = np.full((48, 48), 28.0)
        fine[25, 23] = 37.0          # the mound
        fine[21, 18] = 36.0          # two points east of room 9 and two west of the patch
        pc.cap(fine, rooms, self.FOUND)
        self.assertAlmostEqual(fine[21, 18], 35.0)

    def test_a_place_without_a_mound_is_left(self):
        fine = np.full((48, 48), 33.0)
        before = fine.copy()
        self.assertEqual(pc.cap(fine, self.ROOMS, self.FOUND), {})
        np.testing.assert_array_equal(fine, before)


if __name__ == "__main__":
    unittest.main()
