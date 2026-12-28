"""A town's great hedge from the lines its space states (bake/inputs/town_hedge.py) and where its models stand
(bake/side_pieces/hedge_ring.py), on made-up lines and ground."""
from __future__ import annotations

import copy
import math
import unittest
from itertools import pairwise
from unittest import mock

import numpy as np

from bake.inputs import town_hedge
from bake.side_pieces import city_ring, frame_land, hedge_ring, side_frames
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_stretches as stretches

CELL = town_hedge.CELL
HEDGE = {"height": 5.0, "width": 3.6, "bank": 0.6, "gap": 8.0, "pieces": ["a", "b"], "lines": [[[-2, -2], [3, -2], [3, 2], [-2, 2], [-2, -1]]]}
MODULE = 4.0


def straight(long):
    return np.array([(x / CELL, 0.0) for x in np.arange(0.0, long + 0.1, 0.5)])


class Slope:
    def at(self, X, Y):
        return np.asarray(X, float) * 0.2 + np.asarray(Y, float) * 0.1


class Stated(unittest.TestCase):
    def test_a_sound_hedge_is_taken_and_every_wrong_field_refused(self):
        self.assertEqual(town_hedge.fault(HEDGE), "")
        for key, value in (("height", 20.0), ("width", True), ("gap", 0.0), ("pieces", []), ("lines", [[[0, 0]]]), ("lines", [[[0, 0], [0, 0]]]), ("lines", [])):
            self.assertNotEqual(town_hedge.fault(dict(copy.deepcopy(HEDGE), **{key: value})), "", (key, value))
        self.assertNotEqual(town_hedge.fault({k: v for k, v in HEDGE.items() if k != "bank"}), "")
        self.assertNotEqual(town_hedge.fault(dict(HEDGE, colour="green")), "")

    def test_the_walk_passes_near_every_stated_point_and_begins_and_ends_on_its_own(self):
        line = HEDGE["lines"][0]
        walk = town_hedge.curve(line) - 0.5
        self.assertTrue(np.allclose(walk[0], line[0]) and np.allclose(walk[-1], line[-1]))
        for point in line:
            self.assertLessEqual(np.min(np.hypot(*(walk - point).T)) * CELL, town_hedge.WANDER)
        self.assertLess(np.max(np.hypot(*np.diff(walk, axis=0).T)) * CELL, 2 * town_hedge.STEP)


class Laid(unittest.TestCase):
    def test_no_model_reaches_into_a_gap_and_none_is_missing_elsewhere(self):
        gaps = [(30.0, 38.0)]
        runs = list(hedge_ring.spots(straight(80.0), gaps, MODULE))
        ends = [(float(middle[0]) * CELL - long / 2, float(middle[0]) * CELL + long / 2) for run in runs for middle, _, long, _ in run]
        self.assertAlmostEqual(ends[0][0], 0.0, places=6)
        self.assertAlmostEqual(ends[-1][1], 80.0, places=6)
        open_ = [(a[1], b[0]) for a, b in pairwise(ends) if b[0] - a[1] > 1e-6]
        self.assertEqual([tuple(round(v, 6) for v in gap) for gap in open_], gaps)

    def test_a_way_cuts_the_hedge_in_its_own_two_rooms_only(self):
        edge = {"kind": next(iter(city_ring.WAY_KINDS)), "a": "x", "dir_a": "north"}
        for off, cut in ((0.2, 1), (-0.2, 1), (0.8, 0), (-0.8, 0)):
            with mock.patch.object(city_ring, "stretch_lattice", lambda *_, off=off: ((1.0, off), (2.0, off))):
                got = hedge_ring.crossings({}, [edge], straight(80.0))
            self.assertEqual(len(got), cut, off)
            if cut:
                self.assertAlmostEqual(got[0], 1.5 * CELL, places=3)

    def test_square_corners_stand_no_two_models_in_one_slot(self):
        corner = [[0, 0], [0, 1.75], [0, 2], [0.25, 2], [1.75, 2], [2, 2], [2, 1.75], [2, 0.25], [2, 0], [1.75, 0], [0.5, 0]]
        width = 2.4
        laid = []
        for run in hedge_ring.spots(town_hedge.curve(corner), [], MODULE):
            for middle, way, long, bends in run:
                (dx, dy), length = hedge_ring.stretch(way, long, bends, width)
                self.assertGreaterEqual(length, long)
                laid.append(mock.Mock(role="kit_wall", x=float(middle[0]) * CELL + dx, y=float(middle[1]) * CELL + dy, yaw=way, ar=length / 2.0, z=0.0, h=4.0, mesh="hedge"))
        self.assertTrue(any(max(bends) > 1.0 for run in hedge_ring.spots(town_hedge.curve(corner), [], MODULE) for *_, bends in run))
        self.assertEqual(stretches.slot_doubles({}, {"ring:town/x#hedge.0": laid}), {})

    def test_the_trunks_reach_the_lowest_ground_under_them_and_the_roots_go_below(self):
        foot = hedge_ring.footing(Slope(), 10.0, 20.0, 0.5, 4.0, 3.6)
        for along in (-2.0, 0.0, 2.0):
            for across in (-0.7, 0.0, 0.7):
                x, y = 10.0 + along * math.cos(0.5) - across * math.sin(0.5), 20.0 + along * math.sin(0.5) + across * math.cos(0.5)
                self.assertLessEqual(foot, float(Slope().at(x, y)) + 1e-6)
        with mock.patch.object(sk, "box", return_value=((-2.0, -0.9, -1.0), (2.0, 5.0, 1.0))):
            size = hedge_ring.model_size("m", (4.0, 10.0, 3.0))
            self.assertAlmostEqual(size[1] - hedge_ring.roots("m", 10.0), 10.0)


class Land(unittest.TestCase):
    def rows(self):
        plot = lambda x, y, floor, sky: [x - 0.5, y - 0.5, 1.0, 1.0, 0, floor, 1.0, "----", sky, "FIELD", "", ""]
        return {"street": plot(0, 0, 0.0, "open"), "cellar": plot(1, 0, -4.6, "roofed"), "far": plot(3, 0, 0.0, "open")}

    def test_the_bank_lies_under_the_hedge_and_on_no_room(self):
        works = {"fosse": {"line": [[-2, -3], [4, -3]], "depth": 3.0}, "spans": []}
        rows = self.rows()
        hedge = dict(HEDGE, lines=[[[-1, -1.6], [4, -1.6]], [[0, -2], [0, 0]]])
        plain, land = frame_land.make(rows, works=works), frame_land.make(rows, works=dict(works, hedge=hedge))
        px, py = frame_land.point_axes(land.west, land.north, *(n // frame_land.PER for n in reversed(land.height.shape)))
        risen = land.height - plain.height
        for rect in map(frame_land.lattice_rect, rows.values()):
            self.assertTrue(np.allclose(risen[np.ix_((py >= rect[1]) & (py <= rect[3]), (px >= rect[0]) & (px <= rect[2]))], 0.0))
        self.assertAlmostEqual(float(risen.max()), hedge["bank"], delta=0.1)
        self.assertGreaterEqual(float(risen.min()), -1e-6)

    def test_a_cellar_beside_the_hedge_does_not_draw_it_down(self):
        rows = self.rows()
        land = frame_land.make(rows)
        rooms = {rid: {"rect": frame_land.lattice_rect(r), "floor": r[5]} for rid, r in rows.items()}
        ground = side_frames.flat_ground(rooms, 0, land, 0)
        beside = 1.0 * CELL, -0.6 * CELL
        self.assertLess(float(ground.at(*beside)), -4.0)
        self.assertGreater(float(ground.land.at(*beside)), -1.0)


if __name__ == "__main__":
    unittest.main()
