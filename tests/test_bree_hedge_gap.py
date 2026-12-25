"""MAPEDIT.1532: the road, bridge and approach of Bree's east side stand on one line (x 248.75), so the great hedge must leave them clear: it is cut where the
bake's own crossings() finds a way across its line, and no stretch that stays may come within the road's half width, a metre and the hedge's own half width of
the track between the bridge's two ends and the East Gate. Real hand rows; only the shared stretch of each way is stated here.

    python3 -m unittest tests.test_bree_hedge_gap
"""
import json
import unittest
from itertools import pairwise
from unittest import mock

import numpy as np

from bake.inputs import town_hedge
from bake.side_pieces import city_ring, hedge_ring

CELL = town_hedge.CELL
LAYOUT = "data/overlays/layout_hand.json"
ROAD_HALF = 2.0
CLEAR = 1.0
STRETCH = {
    ("117067", "south"): ((249.0, -112.0), (249.5, -112.0)),
    ("117068", "south"): ((249.0, -113.0), (249.5, -113.0)),
    ("120214", "west"): ((248.0, -114.0), (248.0, -113.0)),
}
TRACK = np.array([(249.25, -111.0), (249.25, -113.5), (248.0, -113.5)])


def distance_to_track(points):
    best = np.full(len(points), np.inf)
    for a, b in pairwise(TRACK):
        ab = b - a
        t = np.clip(((points - a) @ ab) / (ab @ ab), 0.0, 1.0)
        best = np.minimum(best, np.hypot(*(points - (a + t[:, None] * ab)).T))
    return best * CELL


class BreeHedgeGap(unittest.TestCase):
    def setUp(self):
        with open(LAYOUT) as fh:
            hedge = json.load(fh)["spaces"]["space:bree"]["earthworks"]["hedge"]
        self.hedge = hedge
        self.line = town_hedge.curves(hedge)[0]
        self.edges = [{"kind": next(iter(city_ring.WAY_KINDS)), "a": a, "dir_a": side, "key": f"{a}:{side}"} for (a, side) in STRETCH]

    def stretch(self, world, edge):
        return STRETCH[(edge["a"], edge["dir_a"])]

    def standing(self):
        with mock.patch.object(city_ring, "stretch_lattice", self.stretch):
            gaps = [(at - self.hedge["gap"] / 2.0, at + self.hedge["gap"] / 2.0) for at in hedge_ring.crossings({}, self.edges, self.line)]
        far = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(self.line, axis=0).T))]) * CELL
        kept = np.zeros(len(self.line), bool)
        for start, end in city_ring.free_spans(float(far[-1]), gaps):
            kept |= (far >= start) & (far <= end)
        return self.line[kept]

    def test_no_stretch_of_hedge_stands_near_the_track(self):
        standing = self.standing()
        self.assertGreater(len(standing), 100)
        near = distance_to_track(standing)
        self.assertGreaterEqual(float(near.min()), ROAD_HALF + CLEAR + float(self.hedge["width"]) / 2.0, f"nearest hedge {near.min():.2f} m from the track")


if __name__ == "__main__":
    unittest.main()
