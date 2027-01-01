"""B7 (bake/edges/doorways.py): the land between two rooms an exit on the level joins is held at the walk's grade. Rules on made-up rooms:
a doorway spans the cores' shared rows (at least ACROSS_LEAST across), runs from one floor to the other, reads each floor only where its
own stand area holds it, and no climb, gap past GAP_MOST, water or diagonal pair gets one."""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.edges import doorways as dw  # noqa: E402


def room(rect, exits=()):
    return {"rect": rect, "exits": list(exits)}


class DoorwayBox(unittest.TestCase):
    def test_east_west_cores_share_rows(self):
        x0, x1, y0, y1, axis, lo, hi = dw.doorway_box((0, 4, 0, 4), (10, 14, 1, 5))
        self.assertEqual((x0, x1, y0, y1, axis), (4, 10, 1, 4, "x"))
        self.assertEqual(lo, (0, 4, 0, 4))

    def test_one_shared_row_widens_to_a_body(self):
        x0, x1, y0, y1, _a, _l, _h = dw.doorway_box((0, 3, 0, 2), (6, 9, 1, 4))
        self.assertGreaterEqual(y1 - y0, dw.ACROSS_LEAST)

    def test_touching_diagonal_and_overlapping_have_none(self):
        self.assertIsNone(dw.doorway_box((0, 3, 0, 3), (3, 6, 0, 3)))
        self.assertIsNone(dw.doorway_box((0, 3, 0, 3), (5, 8, 5, 8)))
        self.assertIsNone(dw.doorway_box((0, 5, 0, 5), (2, 7, 2, 7)))


class JoinedPairs(unittest.TestCase):
    def setUp(self):
        self.core = {"1": (0, 4, 0, 4), "2": (12, 16, 0, 4), "3": (40, 44, 0, 4), "4": (0, 4, 10, 14)}
        self.klass = {"1": "natural", "2": "natural", "3": "natural", "4": "water"}

    def test_a_gap_of_one_cell_is_a_doorway_a_long_way_is_not(self):
        rooms = {"1": room((0, 0, 1, 1), [("east", ["2"], []), ("west", ["3"], [])]), "2": room((2, 0, 1, 1)), "3": room((5, 0, 1, 1)),
                 "4": room((0, 1, 1, 1))}
        self.assertEqual(dw.joined_pairs({}, rooms, list(rooms), self.klass, self.core), [("1", "2")])

    def test_climbs_water_and_unwalked_pairs_get_none(self):
        rooms = {k: room((0, 0, 1, 1)) for k in "1234"}
        pairs = {("1", "2"): {"walked": True, "climb": True}, ("1", "4"): {"walked": True}, ("2", "3"): {"walked": False}}
        self.assertEqual(dw.joined_pairs(pairs, rooms, list(rooms), self.klass, self.core), [])

    def test_a_random_or_special_way_is_no_walk(self):
        rooms = {"1": room((0, 0, 1, 1), [("east", ["2"], ["RANDOM"])]), "2": room((2, 0, 1, 1)), "3": room((5, 0, 1, 1)),
                 "4": room((0, 1, 1, 1))}
        self.assertEqual(dw.joined_pairs({}, rooms, list(rooms), self.klass, self.core), [])
        self.assertEqual(dw.map_pairs(self.core, {"1": [("east", ["2"], ["SPECIAL"])]}, {k: r["rect"] for k, r in rooms.items()}), [])
        pairs = {("1", "2"): {"walked": True, "random": dw.no_walk([("east", ["RANDOM"], "1")])}}
        self.assertEqual(dw.joined_pairs(pairs, rooms, list(rooms), self.klass, self.core), [])
        self.assertFalse(dw.no_walk([("east", ["RANDOM"], "1"), ("west", [], "2")]))      # a plain way back is a walk


class Joints(unittest.TestCase):
    def test_only_floors_that_touch_along_an_edge_have_a_joint(self):
        cores = {"1": (4, 6, 2, 5), "2": (4, 6, 5, 7), "3": (10, 12, 5, 7), "4": (6, 8, 7, 9)}
        rects = {"1": (0, 1, 1, 1), "2": (0, 0, 1, 1), "3": (1, 0, 1, 1), "4": (1, -1, 1, 1)}
        exits = {"1": [("south", ["2"], [])], "2": [("east", ["3"], []), ("south", ["4"], [])]}
        mask = dw.joint_mask((12, 16), cores, exits, rects)
        ends = np.argwhere(mask).tolist()
        self.assertTrue(ends, "the ends of the edge the two floors share")
        self.assertLessEqual({x for _y, x in ends}, {3, 6}, "beside that edge, never over a gap (2 | 3) or at a corner (2 | 4)")
        self.assertFalse(dw.joint_mask((12, 16), cores, {"1": [("south", ["2"], ["CLIMB"])]}, rects).any())


class Holds(unittest.TestCase):
    def test_the_walk_runs_from_floor_to_floor_and_skips_other_stands(self):
        H, W = 6, 16
        owner = np.full((H, W), -1)
        owner[0:4, 0:4] = 0
        owner[0:4, 12:16] = 1
        owner[2, 8] = 7                              # another room's stand inside the doorway stays its own
        pvalue = np.full((H, W), np.nan)
        pvalue[owner == 0] = 10.0
        pvalue[owner == 1] = 4.0
        pairs = {("1", "2"): {"walked": True, "climb": False}}
        rooms = {"1": room((0, 0, 1, 1)), "2": room((1, 0, 1, 1))}
        core = {"1": (0, 4, 0, 4), "2": (12, 16, 0, 4)}
        mask, value, rows = dw.holds(pairs, rooms, ["1", "2"], {"1": "natural", "2": "natural"}, core, owner, pvalue, (0, 0),
                                     {"1": 0, "2": 1})
        self.assertEqual(len(rows), 1)
        self.assertTrue(mask[0:4, 4:12].sum() == 4 * 8 - 1 and not mask[2, 8])
        row = value[1, 4:12]
        self.assertTrue(np.all(np.diff(row) < 0) and 4.0 < row.min() and row.max() < 10.0)
        self.assertTrue(np.all(np.isfinite(value)))

    def test_cores_offset_both_ways_hold_their_straight_walk(self):
        owner = np.full((12, 12), -1)
        owner[0:3, 0:3] = 0
        owner[6:9, 6:9] = 1
        pvalue = np.full((12, 12), np.nan)
        pvalue[owner == 0] = 8.0
        pvalue[owner == 1] = 2.0
        mask, value, rows = dw.holds({("1", "2"): {"walked": True}}, {"1": room((0, 0, 1, 1)), "2": room((1, 1, 1, 1))}, ["1", "2"],
                                     {"1": "natural", "2": "natural"}, {"1": (0, 3, 0, 3), "2": (6, 9, 6, 9)}, owner, pvalue, (0, 0),
                                     {"1": 0, "2": 1})
        self.assertEqual(rows[0]["axis"], "line")
        self.assertTrue(mask[4, 4] and 2.0 < value[4, 4] < 8.0 and not mask[0, 11])

    def test_no_floor_to_read_no_doorway(self):
        owner = np.full((4, 16), -1)
        pvalue = np.full((4, 16), np.nan)
        mask, _v, rows = dw.holds({("1", "2"): {"walked": True}}, {"1": room((0, 0, 1, 1)), "2": room((1, 0, 1, 1))}, ["1", "2"],
                                  {"1": "natural", "2": "natural"}, {"1": (0, 4, 0, 4), "2": (12, 16, 0, 4)}, owner, pvalue, (0, 0),
                                  {"1": 0, "2": 1})
        self.assertFalse(mask.any() or rows)


if __name__ == "__main__":
    unittest.main()
