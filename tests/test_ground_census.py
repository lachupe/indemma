"""B7 (bake/tools/ground_census.py): the walks the census reads are the exits on the level with a fixed partner; a one-way RANDOM or SPECIAL
exit leads nowhere fixed and is no walk on the land (bake/edges/doorways.py NO_WALK)."""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.tools import ground_census as gc  # noqa: E402


class LevelExits(unittest.TestCase):
    def test_a_random_one_way_is_no_walk(self):
        edges = [{"a": "1", "b": "2", "passage": "level", "dir_a": "east"},
                 {"a": "3", "b": "4", "passage": "level", "dir_a": "north", "one_way": True, "one_way_kind": "random-or-special"},
                 {"a": "5", "b": "6", "passage": "level", "dir_a": "south", "one_way": True, "one_way_kind": "far-jump"},
                 {"a": "2", "b": "1", "passage": "level", "dir_a": "west"}]
        self.assertEqual(gc.level_exits(edges), [("1", "e", "2"), ("5", "s", "6")])


class WaterStand(unittest.TestCase):
    def _world(self):
        import numpy as np
        fine = np.zeros((64, 64), np.float32)
        rooms = {"1": {"core": [8, 24, 8, 24], "floor": 0.0}}
        return np, fine, rooms

    def test_land_outside_the_round_stand_is_bank(self):
        from bake.water.water_shape import water_core_mask
        np, fine, rooms = self._world()
        m = water_core_mask(8, 24, 8, 24, True)
        j, i = np.argwhere(~m)[0]
        fine[8 + j, 8 + i] = 5.0
        self.assertEqual(len(gc.stand_intrusions(fine, rooms)), 1)
        self.assertEqual(gc.stand_intrusions(fine, rooms, water={"1": True}), [])

    def test_land_inside_the_round_stand_is_a_spike(self):
        from bake.water.water_shape import water_core_mask
        np, fine, rooms = self._world()
        m = water_core_mask(8, 24, 8, 24, True)
        j, i = np.argwhere(m)[0]
        fine[8 + j, 8 + i] = 5.0
        self.assertEqual(len(gc.stand_intrusions(fine, rooms, water={"1": True})), 1)


if __name__ == "__main__":
    unittest.main()
