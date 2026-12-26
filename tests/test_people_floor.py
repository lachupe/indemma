"""The floor people can stand on in one room (bake/people_floor.py, FEAT.768), on made-up ground."""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import people_floor
from bake.play_zones import FIGURE_ROOM, area2, edge_distance, inside, simple

SIZE = (16.0, 16.0)
NORTH, EAST, SOUTH, WEST = (0.0, -8.0), (8.0, 0.0), (0.0, 8.0), (-8.0, 0.0)
MARGIN = people_floor.LIMITS.margin


def flat(xs, zs):
    return np.zeros_like(xs)


class PeopleFloorTest(unittest.TestCase):
    def floor(self, height, ways=(), stand=(0.0, 0.0), level=0.0):
        found = people_floor.floor_of(height, SIZE, level, stand, list(ways))
        self.assertNotIn("none", found)
        zone = found["zone"]
        self.assertTrue(simple(zone))
        self.assertGreater(area2(zone), 0)
        self.assertTrue(inside(zone, stand))
        self.assertGreaterEqual(edge_distance(zone, stand), FIGURE_ROOM)
        return found

    def test_a_flat_room_is_all_floor_up_to_its_closed_sides(self):
        found = self.floor(flat, [NORTH])
        zone = found["zone"]
        self.assertGreater(area2(zone) / 2, (16 - 2 * MARGIN) * (16 - MARGIN) - 2)
        self.assertLessEqual(max(x for x, _ in zone), 8 - MARGIN + 0.3)
        self.assertEqual(min(z for _, z in zone), -8)
        self.assertEqual(found["unreached"], [])
        self.assertLessEqual(len(zone), 12)

    def test_a_ramp_is_floor_only_near_the_rooms_height(self):
        found = self.floor(lambda xs, zs: 0.4 * xs)
        reach = people_floor.LIMITS.off / 0.4
        self.assertAlmostEqual(max(x for x, _ in found["zone"]), reach, delta=0.6)
        self.assertAlmostEqual(min(x for x, _ in found["zone"]), -reach, delta=0.6)

    def test_nobody_stands_beyond_a_ledge(self):
        found = self.floor(lambda xs, zs: np.where(xs > 3, -6.0, 0.0))
        self.assertFalse(inside(found["zone"], (5.0, 0.0)))
        self.assertLessEqual(max(x for x, _ in found["zone"]), 3.3)

    def test_ground_cut_off_from_the_stand_point_is_left_out(self):
        found = self.floor(lambda xs, zs: np.where((xs > 2) & (xs < 4), -6.0, 0.0))
        self.assertFalse(inside(found["zone"], (6.0, 0.0)))
        self.assertTrue(inside(found["zone"], (-6.0, 0.0)))

    def test_an_exit_up_a_bank_gets_a_way_up(self):
        def bank(xs, zs):
            return np.clip((-zs - 3) * 0.6, 0.0, 3.0)

        found = self.floor(bank, [NORTH])
        self.assertEqual(found["climbing"], [0])
        self.assertEqual(found["unreached"], [])
        self.assertTrue(inside(found["zone"], (0.0, -7.5)))
        self.assertFalse(inside(found["zone"], (5.0, -7.5)))

    def test_an_exit_behind_a_wall_of_ground_is_named_unreached(self):
        found = self.floor(lambda xs, zs: np.where(zs < -4, 6.0, 0.0), [NORTH, SOUTH])
        self.assertEqual(found["unreached"], [0])
        self.assertFalse(inside(found["zone"], (0.0, -6.0)))

    def test_a_ridge_between_the_stand_point_and_an_exit_is_crossed_where_it_can_be(self):
        def ridge(xs, zs):
            return np.clip(3.0 - 0.6 * np.abs(xs - 3.0), 0.0, None)

        found = self.floor(ridge, [EAST])
        self.assertEqual((found["climbing"], found["unreached"]), ([0], []))
        self.assertTrue(inside(found["zone"], (3.0, 0.0)))
        self.assertTrue(inside(found["zone"], (7.5, 0.0)))
        self.assertFalse(inside(found["zone"], (3.0, 5.0)))

    def test_a_hole_in_the_middle_is_not_floor(self):
        def pit(xs, zs):
            return np.where(np.hypot(xs - 3, zs) < 1.5, -5.0, 0.0)

        found = self.floor(pit)
        self.assertFalse(inside(found["zone"], (3.0, 0.0)))
        for at in ((3.0, 3.0), (6.0, 0.0), (3.0, -3.0), (-3.0, 0.0)):
            self.assertTrue(inside(found["zone"], at), at)

    def test_a_stand_point_off_the_floor_gets_no_floor_and_says_why(self):
        self.assertEqual(people_floor.floor_of(flat, SIZE, 5.0, (0.0, 0.0), []), {"none": people_floor.OFF_STAND})
        self.assertEqual(people_floor.floor_of(lambda xs, zs: 2.0 * xs, SIZE, 0.0, (0.0, 0.0), []),
                         {"none": people_floor.STEEP_STAND})


if __name__ == "__main__":
    unittest.main()
