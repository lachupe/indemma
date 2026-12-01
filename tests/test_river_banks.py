"""FEAT.91 package 12 (ADVICE-GEOMETRY.md 2.4, WP-G8): the river's bends shape its banks in the planes stage's channel
(planes_faces.carve_and_fill()): a cut bank on the outside of a bend, a gravel bar on the inside (bend_turns(), bend_sides()), and
each land room side's bank written for the client (bank_records(): surface.json borders `banks`).

    python3 -m unittest tests.test_river_banks
"""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
# planes_faces refuses to load without a pinned hash seed (a bake's order of sets); nothing tested here iterates a set of strings
_seed, os.environ["PYTHONHASHSEED"] = os.environ.get("PYTHONHASHSEED"), "0"
from bake import planes_faces as pf  # noqa: E402
if _seed is None:
    del os.environ["PYTHONHASHSEED"]
else:
    os.environ["PYTHONHASHSEED"] = _seed

# a river bending left on the points' (i, j) axes: east along j 20, then turning to run towards larger j ("south" on the grid)
BEND = [((0.0, 20.0), (20.0, 20.0)), ((20.0, 20.0), (34.0, 34.0)), ((34.0, 34.0), (34.0, 60.0))]


def segs_of(pairs):
    return [(a, b, 1.0, 1.0, 0.0, 0.0, (4.0, 1.6, 0.6), ("x", n)) for n, (a, b) in enumerate(pairs)]


class Bends(unittest.TestCase):
    def test_turns(self):
        turns = pf.bend_turns(segs_of(BEND))
        self.assertTrue(all(t > pf.BEND_LEAST for t in turns), "every piece of the bend turns the same way: %s" % turns)
        straight = pf.bend_turns(segs_of([((0.0, 20.0), (20.0, 20.0)), ((20.0, 20.0), (40.0, 20.0))]))
        self.assertTrue(all(abs(t) < 1e-9 for t in straight), "a straight river turns nowhere")

    def test_outer_and_inner(self):
        segs = segs_of(BEND)
        H, W = 70, 70
        seg_at = np.full((H, W), -1, np.int64)
        best_d = np.full((H, W), np.inf)
        half = np.full((H, W), 4.0)
        # the middle piece's two sides, 8 units off it (past the half width, within the bar's reach)
        jj, ii = np.mgrid[0:H, 0:W]
        a, b = np.array(BEND[1][0]), np.array(BEND[1][1])
        ab = b - a
        s = np.clip(((ii - a[0]) * ab[0] + (jj - a[1]) * ab[1]) / float((ab ** 2).sum()), 0, 1)
        d = np.hypot(ii - (a[0] + s * ab[0]), jj - (a[1] + s * ab[1])) * pf.UNIT
        near = (d > 4.0) & (d < 10.0) & (s > 0.1) & (s < 0.9)
        seg_at[near] = 1
        best_d[near] = d[near]
        outer, inner = pf.bend_sides(segs, seg_at, best_d, half, 0, 0)
        # the bend turns towards larger j at smaller i: its inside lies on the (smaller i, larger j) side of the middle piece
        inside_pt = (int(a[1] + 0.5 * ab[1] + 3), int(a[0] + 0.5 * ab[0] - 3))
        outside_pt = (int(a[1] + 0.5 * ab[1] - 3), int(a[0] + 0.5 * ab[0] + 3))
        self.assertTrue(inner[inside_pt] and not outer[inside_pt], "the inside of the bend: a bar")
        self.assertTrue(outer[outside_pt] and not inner[outside_pt], "the outside of the bend: a cut bank")
        self.assertGreater(pf.CUT_BANK_RISE, 1.0, "a cut bank is steep (package 8 tags it a cut bank face beside running water)")
        self.assertLess(pf.BAR_RISE, 0.3, "a bar is gentle")


class Records(unittest.TestCase):
    def test_bank_records(self):
        box = {"west": 0, "north": 9}
        H, W = 10 * 8, 10 * 8
        cut = np.zeros((H, W), bool)
        bars = np.zeros((H, W), bool)
        # room 1 at cell (4, 5): its east side at x 4.5, points about column (4.5 + 0.5) * 8 = 40; rows of y 4.5..5.5
        cut[33:39, 39:42] = True
        # room 2 at cell (2, 5): its south side at y 4.5, row (9 + 0.5 - 4.5) * 8 = 40, columns of x 1.5..2.5
        bars[39:42, int((1.5 + 0.5) * 8) + 1:int((2.5 + 0.5) * 8) - 1] = True
        game = {"reg_ids": ["1", "2", "3"], "klass": {"1": "natural", "2": "natural", "3": "water"},
                "rooms": {"1": {"rect": (3.5, 4.5, 1.0, 1.0)}, "2": {"rect": (1.5, 4.5, 1.0, 1.0)}, "3": {"rect": (4.5, 4.5, 1.0, 1.0)}}}
        records = pf.bank_records(game, cut, bars, (0, 0), box)
        self.assertEqual(records.get("1"), {"e": "cut"})
        self.assertEqual(records.get("2"), {"s": "bar"})
        self.assertNotIn("3", records, "a room of water has no bank record of its own")


if __name__ == "__main__":
    unittest.main()
