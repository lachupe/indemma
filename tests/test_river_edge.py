"""A river's edge in classes.bin follows the water's own shape, not the texel grid (land_codecs.river_paint()): the reader's cut sits where it
always did, and the shader's blend across a diagonal edge strays no more from the true line than the binary paint did."""
import math
import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from bake.shared import land_codecs as L  # noqa: E402

CELLS, F, TEXELS = 40, 8, 2          # 8 points a cell, two texels a cell (four points a texel)
BLUE_CUT = 153                       # the shader's half-way of smoothstep(READ_RIVER, READ_RIVER_FULL) on a blue of 0..255, in bytes


def stray(theta, offset, graded):
    """Points within the window that the blend's half-way calls wet or dry against the true half-plane, more than 0.15 cell from its line."""
    ys, xs = np.mgrid[0:CELLS * F, 0:CELLS * F]
    px, py = (xs + 0.5) / F, (ys + 0.5) / F
    d = (px - 20) * math.cos(theta) + (py - 20) * math.sin(theta) - offset
    inside = d < 0
    n = CELLS * TEXELS
    share = inside.reshape(n, F // TEXELS, n, F // TEXELS).mean(axis=(1, 3))
    v = L.river_paint(share).astype(float) if graded else np.where(share >= 0.25, 200.0, 0.0)
    tx, ty = px * TEXELS - 0.5, py * TEXELS - 0.5
    i, j = np.clip(np.floor(tx).astype(int), 0, n - 2), np.clip(np.floor(ty).astype(int), 0, n - 2)
    fx, fy = np.clip(tx - i, 0, 1), np.clip(ty - j, 0, 1)
    val = v[j, i] * (1 - fx) * (1 - fy) + v[j, i + 1] * fx * (1 - fy) + v[j + 1, i] * (1 - fx) * fy + v[j + 1, i + 1] * fx * fy
    middle = (np.abs(px - 20) < 12) & (np.abs(py - 20) < 12)
    return int((((val >= BLUE_CUT) != inside) & (np.abs(d) > 0.15) & middle).sum())


class RiverPaint(unittest.TestCase):
    def test_the_readers_cut_stays_where_it_was_and_the_paint_rises_with_the_share(self):
        shares = np.linspace(0, 1, 101)
        blue = L.river_paint(shares).astype(int)
        self.assertTrue((np.diff(blue) >= 0).all())
        self.assertTrue(((blue >= L.READ_RIVER * 255 - 1) == (shares >= 0.25)).all())
        self.assertEqual(int(L.river_paint(1.0)), L.WATER_RIVER)
        self.assertEqual(int(L.river_paint(0.0)), 0)

    def test_a_slanted_edge_strays_no_more_than_the_binary_paint(self):
        for theta in (0.3, 0.7, 1.2):
            for offset in (0.0, 0.13, 0.31):
                self.assertLessEqual(stray(theta, offset, True), stray(theta, offset, False))
                self.assertLessEqual(stray(theta, offset, True), 2, (theta, offset))


if __name__ == "__main__":
    unittest.main()
