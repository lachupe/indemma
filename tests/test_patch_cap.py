import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.planes import patch_cap as pc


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
        fine[23, 23] = 37.0
        fine[21, 19] = 30.8
        fine[20, 9] = 36.0
        fine[20, 40] = 45.0
        before = fine.copy()
        self.assertEqual(pc.cap(fine, self.ROOMS, self.FOUND), {"a": 1})
        self.assertAlmostEqual(fine[23, 23], 31.0)
        fine[23, 23] = before[23, 23]
        np.testing.assert_array_equal(fine, before)

    def test_the_apron_is_flat_and_the_rest_of_the_reach_is_a_ramp(self):
        fine = np.full((48, 48), 28.0)
        fine[21, 25] = fine[21, 27] = fine[21, 29] = 37.0
        pc.cap(fine, self.ROOMS, self.FOUND)
        self.assertAlmostEqual(fine[21, 25], 31.0)
        self.assertTrue(31.0 < fine[21, 27] < 37.0)
        self.assertEqual(fine[21, 29], 37.0)

    def test_land_stays_up_beside_a_higher_room(self):
        rooms = dict(self.ROOMS, **{"9": room([15, 17, 20, 22], 36.0, land=False)})
        fine = np.full((48, 48), 28.0)
        fine[25, 23] = 37.0
        fine[21, 18] = 36.0
        pc.cap(fine, rooms, self.FOUND)
        self.assertAlmostEqual(fine[21, 18], 34.0)

    def test_a_place_without_a_mound_is_left(self):
        fine = np.full((48, 48), 33.0)
        before = fine.copy()
        self.assertEqual(pc.cap(fine, self.ROOMS, self.FOUND), {})
        np.testing.assert_array_equal(fine, before)


class World:
    def __init__(self, fine):
        self.fine = fine
        self.files = {"heights.json": {"rooms": Patches.ROOMS}, "world.json": {}}
        self.put = None

    def load(self, name):
        return self.files[name]

    def put_fine(self, fine, meta):
        self.put = fine

    def dump(self, name, value, **style):
        self.files[name] = value


class Apply(unittest.TestCase):
    FOUND = {"bake": {"spaces": {"a": SPACE}}}

    def test_the_eased_land_is_written_back(self):
        fine = np.full((48, 48), 28.0, np.float32)
        fine[23, 24] = 37.0
        world = World(fine)
        self.assertEqual(pc.apply(world, say=lambda line: None, found=self.FOUND), {"a": 1})
        self.assertAlmostEqual(float(world.put[23, 24]), 31.0)

    def test_nothing_is_written_without_a_mound(self):
        world = World(np.full((48, 48), 28.0, np.float32))
        self.assertEqual(pc.apply(world, say=lambda line: None, found=self.FOUND), {})
        self.assertIsNone(world.put)


if __name__ == "__main__":
    unittest.main()
