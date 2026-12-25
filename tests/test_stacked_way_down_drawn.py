"""FIX.859: a way down between two stacked cave rooms is drawn as one opening and no wider. The shell cuts the upper room's floor at the way's
opening (record `opening_off`, bake/cave_shell/ways.py cut_shafts()) and no further: its bare cells lie inside the opening grown by the edge's
wobble, so a floor gap wider than the way names no ledge over the cavern; the lining and the dark lid stand under that cut, which the game's
frame land must not cover (tests/land_holes_smoke.gd, LandHoles.room_well()). Made-up rooms, not the map's numbers.

    python3 -m pytest tests/test_stacked_way_down_drawn.py
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.cave_shell import mesh, ways  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402

STAIRS = [1.8, 3.4]
OPENING = [-2.0, -1.2, 1.7, 1.2]
STEP = 0.1


def stacked(storey=1, at=(2.4, 4.2)):
    """Shell rooms "1" (storey `storey`) over "2" (the storey under it), one cell each on the same rectangle, "1"'s way down seated at `at`."""
    upper = R.Room("1", "Natural Staircase", "CAVERN", 9.5, 9.5, 1.0, 1.0, storey, 0.0, "", "natural", True)
    lower = R.Room("2", "Underground Camp Site", "CAVERN", 9.5, 9.5, 1.0, 1.0, storey - 1, 0.0, "", "natural", True)
    p = R.Place("test", {"1": upper, "2": lower})
    p.vertical.append(("1", "down", "2", "stairs"))
    end = {"at": list(at), "facing": 270.0, "size": STAIRS, "way": "stairs", "placed_by": "shell", "shell_rule": True, "ground": False,
           "arrow": False, "footprint_off": [-1.7, -0.9, 1.7, 0.9], "opening_off": OPENING, "arrow_off": [1.95, 0.0]}
    R.spot_ways(p, {"schema": 1, "ends": {"1": {"down": end}}}, set())
    return p


def covered(parts, x, z):
    """Whether any ground part (ways.CUT_PARTS but the bed) has a face over plan point (x east, z south)."""
    for name in ways.CUT_PARTS:
        if name not in parts or name == "bed":
            continue
        v, _n, tri = parts[name]
        a, b, c = (v[tri][:, i, [0, 2]] for i in range(3))
        d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1])
        d = np.where(np.abs(d) < 1e-9, 1e-9, d)
        u = ((b[:, 1] - c[:, 1]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 1])) / d
        w = ((c[:, 1] - a[:, 1]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 1])) / d
        if ((u >= 0) & (w >= 0) & (u + w <= 1)).any():
            return True
    return False


def bare_box(p, storey):
    """The plan box (x0, y0, x1, y1) of the cells near the way's opening the floor covers whole and no ground face covers once the shell has cut
    it, the opening's box, and whether any cell is bare."""
    ways.seat({storey: StoreyField(p, storey)}, p)
    parts = mesh.build(StoreyField(p, storey))
    (_k, box), = ways.shaft_boxes(p, storey)
    cut = ways.cut_shafts(parts, [box])
    x0, y0, x1, y1 = box
    xs = np.arange(x0 - 2.0, x1 + 2.0, STEP)
    ys = np.arange(y0 - 2.0, y1 + 2.0, STEP)
    bare = [(x, y) for x in xs for y in ys if covered(parts, x, -y) and not covered(cut, x, -y)]
    return (min(b[0] for b in bare), min(b[1] for b in bare), max(b[0] for b in bare), max(b[1] for b in bare)), box, bool(bare)


class StackedWayDown(unittest.TestCase):
    def test_the_floor_gap_is_the_opening_and_no_wider(self):
        for storey in (1, 3):
            p = stacked(storey)
            gap, box, any_bare = bare_box(p, storey)
            self.assertTrue(any_bare, "the way down has an opening in the upper floor")
            slack = ways.OPENING_WOBBLE + STEP
            self.assertGreaterEqual(gap[0], box[0] - slack)
            self.assertGreaterEqual(gap[1], box[1] - slack)
            self.assertLessEqual(gap[2], box[2] + slack)
            self.assertLessEqual(gap[3], box[3] + slack)

    def test_the_gap_holds_the_flights_whole_footprint(self):
        p = stacked()
        gap, _box, _any = bare_box(p, 1)
        foot = ways.piece_box("down", p.way_spots[("1", "down")], p.rooms["1"])
        self.assertLessEqual(gap[0], foot[0] + 0.3)
        self.assertLessEqual(gap[1], foot[1] + 0.3)
        self.assertGreaterEqual(gap[2], foot[2] - 0.3)
        self.assertGreaterEqual(gap[3], foot[3] - 0.3)

    def test_the_opening_is_the_records_not_the_lower_rooms(self):
        p = stacked()
        (_k, box), = [(k, ways.hole_box(a, p.rooms["1"])) for (k, d), a in p.way_spots.items() if d == "down"]
        cx, cy = p.rooms["1"].centre
        self.assertAlmostEqual(box[0], cx + 2.4 + OPENING[0], places=2)
        self.assertAlmostEqual(box[2], cx + 2.4 + OPENING[2], places=2)
        self.assertAlmostEqual(box[1], cy + 4.2 + OPENING[1], places=2)
        self.assertAlmostEqual(box[3], cy + 4.2 + OPENING[3], places=2)


if __name__ == "__main__":
    unittest.main()
