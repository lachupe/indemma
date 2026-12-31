import json
import os
import tempfile
import unittest

import numpy as np

from bake.planes import rim_level
from bake.side_pieces import side_rim
from bake.side_plan import side_hand


def held(across, takes_all=True, neighbour=None):
    base = np.full((8, 20), float(across))
    blocks = {"1": (8, 16, 0, 8)}
    if neighbour is not None:
        blocks["2"] = (0, 8, 0, 8)
    floors = {"1": 10.0, "2": neighbour}
    free = np.ones(base.shape, bool)
    return rim_level.held({"1": "w"}, blocks, lambda i, rows, columns: np.full(rows.shape, floors[i]), base, lambda i: free, free)


class RimLevel(unittest.TestCase):
    def test_a_rim_side_over_a_drop_keeps_the_room_level_to_its_line_and_the_land_beyond_low(self):
        mask, value = held(4.0)
        self.assertTrue(mask[:, 8:12].all())
        self.assertTrue((value[:, 8:12] == 10.0).all())
        self.assertFalse(mask[:, 7].any())
        self.assertTrue(mask[:, 5:7].all())
        self.assertTrue((value[:, 5:7] == 4.0).all())
        self.assertFalse(mask[:, 12:].any())

    def test_a_room_across_keeps_its_own_land(self):
        mask, _value = held(4.0, neighbour=0.0)
        self.assertTrue(mask[:, 8:12].all())
        self.assertFalse(mask[:, :8].any())

    def test_a_side_without_a_drop_is_left_to_the_land(self):
        self.assertFalse(held(9.5)[0].any())
        self.assertFalse(held(4.0, neighbour=10.0)[0].any())


class DrawnRim(unittest.TestCase):
    def faults(self, inside, exempt=False):
        fine = np.full((8, 20), 4.0)
        fine[:, 8:16] = 10.0
        fine[3, 10] = inside
        return rim_level.low_inside({"1": "w"}, {"1": (8, 16, 0, 8)}, {"1": 10.0}, fine, np.full(fine.shape, exempt))

    def test_a_point_inside_the_line_far_under_the_floor_is_a_fault(self):
        self.assertEqual(self.faults(5.0), [("1", "w", 1)])

    def test_a_level_side_and_an_exempt_point_are_none(self):
        self.assertEqual(self.faults(9.0), [])
        self.assertEqual(self.faults(5.0, True), [])


class RimSides(unittest.TestCase):
    def test_only_a_hand_line_that_stands_something_on_the_edge_or_falls_beyond_is_a_rim(self):
        lines = {"rocks": {"kind": "rock", "sides": ["1 east"]}, "down": {"kind": "cliff", "way": "down", "sides": ["2 west"]},
                 "up": {"kind": "cliff", "way": "up", "sides": ["3 west"]}, "gentle": {"kind": "slope", "sides": ["4 west"]}}
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "sides_hand.json"), "w", encoding="utf-8") as handle:
                json.dump({"lines": lines}, handle)
            self.assertEqual(side_hand.rim_sides(folder), {"1": "e", "2": "w"})

    def test_the_rim_kinds_are_the_hand_kinds_the_course_stands(self):
        self.assertEqual(set(side_hand.RIM_KINDS), set(side_hand.HAND_KINDS.values()) & set(side_rim.STANDING))


if __name__ == "__main__":
    unittest.main()
