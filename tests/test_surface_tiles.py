"""The surface solve's tiles (tools/surface_bake.py build_constraints(), bake/surface/surface_window.py tile_weight()): every point of
an object (a plate, a corridor) lies where the solved tiles' weights make 1, so solve_all() never fills a share of it from the old grid
(FIX.316 SS-4: a tile's ramp reaches OVERLAP points into its core, but a neighbour was solved only within 24 points of an object).

    python3 -m unittest tests.test_surface_tiles
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.surface import surface_bake as sb  # noqa: E402
from bake.surface.surface_window import tile_weight, window_of  # noqa: E402


def room(i, x, y, f):
    return {"id": i, "x": x, "y": y, "terrain": "FIELD", "f": f, "exits": [], "sides": "FFFF", "name": "A Field"}


class ObjectsAreWhollySolved(unittest.TestCase):
    def test_the_weights_make_one_over_every_object(self):
        # a row of rooms whose last plates end 24..40 points short of the next tile's core, and nothing in that tile
        for last in range(24, 30):
            box = {"west": 0, "east": 47, "south": 0, "north": 7}
            C = sb.build_constraints(sb.synthetic(box, [room(str(x), x, 3, 10.0 + 0.3 * x) for x in range(18, last + 1)], land=10.0), 1, lambda m: None)
            wsum = np.zeros((C.rows, C.columns))
            for ty, tx in C.active:
                y0, y1, x0, x1 = window_of(C, ty, tx)
                wsum[y0:y1, x0:x1] += tile_weight(C, (y0, y1, x0, x1), ty, tx)
            for p in C.plates:
                r = p["reach"] / sb.UNIT
                i0, i1, j = max(int(np.ceil(p["ci"] - r)), 0), min(int(np.floor(p["ci"] + r)), C.columns - 1), int(round(p["cj"]))
                self.assertAlmostEqual(float(wsum[j, i0:i1 + 1].min()), 1.0, places=6, msg="last room x %d: a plate at %.1f" % (last, p["ci"]))
            for rec in C.corridors:
                a, b, c, d = rec["bbox"]
                part = wsum[max(int(np.ceil(b)), 0):int(d) + 1, max(int(np.ceil(a)), 0):int(c) + 1]
                self.assertAlmostEqual(float(part.min()), 1.0, places=6, msg="last room x %d: a corridor %s" % (last, rec["bbox"]))


if __name__ == "__main__":
    unittest.main()
