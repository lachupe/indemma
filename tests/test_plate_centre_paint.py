"""The points round a plate's centre are the plate's own in the paint as in the land (bake/surface/surface_plates.py centre_points()): however thin
a plate is, paint.bin's R reads whole there, at the point the release verify reads (bake/tools/verify.py, "the plates' centres painted as their
floors"). A strip a quarter cell deep is two points deep, each a unit from its edge, where the rim's softness, its clip and the cell line's
hold leave less than the whole; the rule holds it for any such strip, wherever its centre falls between the points."""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared.grid import FINE  # noqa: E402
from bake.paint.surface_paint import PLATE_NOISE, plate_share  # noqa: E402
from bake.surface.surface_plates import centre_points  # noqa: E402

BOX = {"west": 0, "east": 40, "south": 0, "north": 40}


class _Other:
    """Every cell across the room's lines holds another terrain: each side is held off its cell line."""

    def at(self, x, y, skip=None):
        return {"id": "other", "terrain": "ROCK"}


class _Context:
    box = BOX
    index = _Other()


def strip(west, south, w_cells, h_cells):
    """A room's rect and its plate as plate_rule() makes them for a part this small (the cap and the clip from its short side)."""
    w, h = w_cells * 16.0, h_cells * 16.0
    cx, cy = west + w_cells / 2.0, south + h_cells / 2.0
    ci, cj = (cx - BOX["west"] + 0.5) * FINE - 0.5, (BOX["north"] + 0.5 - cy) * FINE - 0.5
    cap = 0.45 * min(w, h)
    lim = (w / 2.0 - 0.9, w / 2.0 - 0.9, h / 2.0 - 0.9, h / 2.0 - 0.9)
    plate = {"id": "1", "kind": "rock", "cls": "mountains", "ci": ci, "cj": cj, "w": w, "h": h, "cap": cap, "radii": [cap] * 8,
             "phase": (0.0, 0.0), "least": cap, "rects": [], "clip": lim}
    room = {"id": "1", "rect": (west, south, w_cells, h_cells), "cx": cx, "cy": cy, "terrain": "MOUNTAINS", "cls": "mountains"}
    return plate, room


class PlateCentrePaint(unittest.TestCase):
    def test_a_thin_strip_reads_its_floor_at_its_centre(self):
        for h_cells in (0.25, 0.1875, 0.125):
            for shift in np.arange(0.0, 1.0, 1.0 / 32.0):             # the strip's centre anywhere between two rows and columns of points
                p, r = strip(10.0 + shift / FINE, 10.0 + shift / FINE, 1.0, h_cells)
                X, Y = np.meshgrid(np.arange(0, BOX["east"] * FINE), np.arange(0, BOX["north"] * FINE))
                X, Y = X[int(p["cj"]) - 6:int(p["cj"]) + 7, int(p["ci"]) - 6:int(p["ci"]) + 7], Y[int(p["cj"]) - 6:int(p["cj"]) + 7, int(p["ci"]) - 6:int(p["ci"]) + 7]
                worst = np.full(X.shape, PLATE_NOISE)                    # the rim's wander at its most inward everywhere
                _sd, share = plate_share(_Context(), p, r, X, Y, 0, 0, worst)
                centre = centre_points(X, Y, p["ci"], p["cj"])
                self.assertTrue(centre.any())
                self.assertTrue(np.all(share[centre] == 1.0), (h_cells, shift))
                # the point the verify reads (the nearest to the centre) is one of them
                pi, pj = int(round(p["ci"])), int(round(p["cj"]))
                self.assertTrue(np.any(centre & (X == pi) & (Y == pj)), (h_cells, shift))

    def test_the_rim_stays_soft_off_the_centre(self):
        p, r = strip(10.0, 10.0, 1.0, 1.0)
        X, Y = np.meshgrid(np.arange(0, BOX["east"] * FINE), np.arange(0, BOX["north"] * FINE))
        _sd, share = plate_share(_Context(), p, r, X, Y, 0, 0, np.zeros(X.shape))
        self.assertEqual(float(share[int(round(p["cj"])), 0]), 0.0)            # far out of the room: none of its floor
        self.assertTrue(np.all(share[~centre_points(X, Y, p["ci"], p["cj"])] <= 1.0))


if __name__ == "__main__":
    unittest.main()
