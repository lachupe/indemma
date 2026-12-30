import math
import unittest
from itertools import pairwise

import numpy as np

from bake.ways import ground_anchor, ground_plan, hill_lane, way_encode, way_receipts, way_records
from tests import test_ground_ways as made

UP = {"points": [[0.1, -1.0], [0.1, -0.2], [0.1, 0.2], [-0.2, 1.0], [0.2, 2.0], [0.0, 3.0], [0.0, 3.2], [0.0, 4.2]], "width": 3.2, "stairs": [0, 6]}


def hill(_x, y):
    return float(np.interp(y, (-1.5, 0.0, 3.6, 4.0), (0.0, 2.5, 11.5, 12.1)))


def hillside(low="9", high="1", height=hill):
    laid = made.laid_out({low: {"cell": (0, 0, 0)}, high: {"cell": (0, 1, 0)}})
    rects = {low: (-0.5, -3.0, 1.0, 3.0), high: (-0.5, 0.0, 1.0, 5.0)}
    sides = {low: 1, high: 3}
    laid.rect_of = rects.__getitem__
    laid.dims_of = lambda rid: rects[rid][2:]
    laid.side_on_slope = lambda rid, _far: sides[rid]
    laid.on_slope = lambda _rid: True
    laid.floor_at = lambda _rid, x, y: height(x, y)
    laid.stand_height = lambda rid: height(0.0, rects[rid][1] + rects[rid][3] / 2)
    return laid


def planned(up=UP, low="9", high="1", height=hill, ask=None):
    laid = hillside(low, high, height)
    exits = {low: {"up": [high]}, high: {"down": [low]}}
    rooms = {low: {"path_course": {"up": up}}} if up else {}
    ways = made.ways_of(laid, exits, made.Overlay(rooms))
    first, second = ask or (low, high)
    return laid, ground_plan.plan(ways, first, second)


def foot_up(way, low):
    points = list(way["profile"])
    return points if str(way["lo"]) == low else points[::-1]


class HillLane(unittest.TestCase):
    def test_without_a_row_the_hillside_keeps_its_arrow_at_the_seam(self):
        _, way = planned(None)
        self.assertEqual((way["piece"], way["chosen_by"], len({p[0] for p in way["profile"]})), ("arrow", "hillside", 1))
        self.assertLess(max(abs(p[2]) for p in way["profile"]), 2.0)

    def test_the_row_lays_one_lane_from_foot_to_head_whichever_number_is_lower(self):
        for low, high in (("9", "1"), ("1", "9")):
            for ask in ((low, high), (high, low)):
                with self.subTest(low=low, ask=ask):
                    _, way = planned(low=low, high=high, ask=ask)
                    self.assertEqual((way["piece"], way["chosen_by"], way["builder"]), ("lane", "hand", low))
                    line = foot_up(way, low)
                    np.testing.assert_allclose(line[0], (1.6, hill(0, -1.0), 16.0), atol=1e-4)
                    np.testing.assert_allclose(line[-1], (0.0, hill(0, 4.2), -67.2), atol=1e-4)
                    self.assertTrue(all(b[1] >= a[1] - 1e-5 for a, b in pairwise(line)))
                    self.assertAlmostEqual(way["rise"], way["b"][1] - way["a"][1], places=4)

    def test_gravel_lies_on_the_hill_under_both_edges_and_joins_its_stairs(self):
        for height in (hill, lambda x, y: hill(x, y) + (0.0 if y < 0.5 or y > 2.9 else 0.2 * x)):
            _, way = planned(height=height)
            self.assertEqual((len(way["stairs"]), len(way["gravel"])), (2, 1))
            left, right = way["gravel"][0]
            self.assertEqual(len(left), len(right))
            for a, b in zip(left, right, strict=True):
                self.assertAlmostEqual(math.hypot(a[0] - b[0], a[2] - b[2]), 3.2, places=3)
                for p in (a, b):
                    self.assertAlmostEqual(p[1], height(p[0] / 16, -p[2] / 16), places=3)
            for i, stair_end in ((0, way["stairs"][0][-1]), (-1, way["stairs"][1][0])):
                np.testing.assert_allclose((np.array(left[i]) + right[i]) / 2, stair_end, atol=1e-3)

    def test_each_tread_ends_level_with_the_hill_and_no_step_is_taller_than_the_rest(self):
        _, way = planned()
        for stair in way["stairs"]:
            rises = [b[1] - a[1] for a, b in pairwise(stair)]
            self.assertLessEqual(max(rises), hill_lane.TREAD_RISE + 1e-4)
            self.assertAlmostEqual(max(rises), min(rises), places=3)
            for p in stair:
                self.assertAlmostEqual(p[1], hill(p[0] / 16, -p[2] / 16), places=2)

    def test_the_figure_walks_the_same_line_from_both_ends(self):
        laid, way = planned()
        there = {}
        for rid in ("9", "1"):
            middle, dims = ground_anchor.middle_of(laid, rid), laid.dims_of(rid)
            route = ground_anchor.ground_route(laid, rid, way)
            there[rid] = [(p[0] * dims[0] + middle[0] * 16, p[1] + laid.stand_height(rid), p[2] * dims[1] - middle[1] * 16) for p in route]
        np.testing.assert_allclose(there["9"], there["1"][::-1], atol=1e-3)

    def test_the_lower_room_draws_and_the_upper_one_shows_the_way_back(self):
        laid, way = planned()
        low, high = (ground_anchor.anchor_for(laid, rid, way) for rid in ("9", "1"))
        self.assertEqual((low["drawn_here"], low["facing_way"], low["to"]), (True, "ground", "1"))
        self.assertEqual((high["drawn_here"], high["facing_way"], high["to"]), (False, "arrow", "9"))

    def test_each_room_keeps_the_lanes_floor_clear_in_its_own_measure(self):
        laid, way = planned()
        for rid in ("9", "1"):
            middle, dims = ground_anchor.middle_of(laid, rid), laid.dims_of(rid)
            kept = ground_anchor.anchor_for(laid, rid, way)["lane_kept"]
            west, south, wide, deep = (value * 16 for value in laid.rect_of(rid))
            edges = [p for side in way["gravel"][0] for p in side] + [p for stair in way["stairs"] for p in stair]
            for x, _y, z in edges:
                if west <= x <= west + wide and south <= -z <= south + deep:
                    at = (x - middle[0] * 16) / dims[0], (z + middle[1] * 16) / dims[1]
                    self.assertTrue(any(k[0] <= at[0] <= k[0] + k[2] and k[1] <= at[1] <= k[1] + k[3] for k in kept), (rid, x, z))
            self.assertLess(max(k[3] * dims[1] for k in kept), 20.0)
            self.assertLess(max(k[2] * dims[0] for k in kept), 7.0)

    def test_the_record_keeps_the_lane(self):
        laid, way = planned()
        row = way_encode.encode("up", ground_anchor.anchor_for(laid, "9", way))
        kept = way_encode.decode(row, "up")["ground_way"]
        for ours, theirs in zip((*way["stairs"], *way["gravel"][0]), (*kept["stairs"], *kept["gravel"][0]), strict=True):
            np.testing.assert_allclose(ours, theirs, atol=1e-5)
        self.assertIsNone(way_records.flight_run(row))
        self.assertEqual(len(way_encode.decode(row, "up")["lane_kept"]), len(ground_anchor.anchor_for(laid, "9", way)["lane_kept"]))

    def test_a_lane_the_hill_cannot_carry_stops_the_bake_with_its_reason(self):
        for change, said in (({"points": [[0.1, -1.0], [0.9, 1.0]], "stairs": []}, "neither"),
                             ({"points": UP["points"][::-1]}, "climb"),
                             ({"points": [[0.0, -1.0], [0.0, 1.0], [0.0, 0.5], [0.0, 2.0]], "stairs": []}, "turns back"),
                             ({"points": [[0.0, -1.0], [0.0, 4.2], [0.0, 4.6]], "stairs": [1]}, "climb"),
                             ({"points": [[0.45, -1.0], [0.45, 1.0]], "stairs": []}, "neither")):
            with self.subTest(change=change), self.assertRaisesRegex(ValueError, said):
                planned(dict(UP, **change))
        with self.assertRaisesRegex(ValueError, "level across"):
            planned(height=lambda x, y: hill(x, y) + x)

    def test_the_receipt_reads_the_drawn_lane(self):
        laid, way = planned()
        ends = {"up": way_encode.encode("up", ground_anchor.anchor_for(laid, "9", way))}
        room = {"id": "9", "exits": {}}
        self.assertEqual(way_receipts.path_course(UP, "up", room, ends, {})[0], "taken")
        for index, point in ((0, [0.1, -2.0]), (3, [-0.45, 1.0]), (-1, [0.0, 4.4])):
            away = dict(UP, points=[list(p) for p in UP["points"]])
            away["points"][index] = point
            self.assertEqual(way_receipts.path_course(away, "up", room, ends, {})[0], "moved", point)
        _, arrow = planned(None)
        ends = {"up": way_encode.encode("up", ground_anchor.anchor_for(laid, "9", arrow))}
        self.assertEqual(way_receipts.path_course(UP, "up", room, ends, {})[0], "moved")
        self.assertEqual(way_receipts.path_course(UP, "up", room, {}, {})[0], "moved")


if __name__ == "__main__":
    unittest.main()
