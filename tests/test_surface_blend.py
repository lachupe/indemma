"""The tiles' blend and the land blocks (ADR 0261): rules any correct surface keeps, on made-up boxes.

- the tiles' weights (bake/surface_window.py tile_weight(), the one owner) sum to 1 at every point a full tiling covers, and each is 0
  outside its tile's window;
- no blend line is straight: along a core's line the place where a tile's weight crosses one half wanders;
- the land leaves the tiles on the 1/1024 grid as land blocks: their bytes give back the land, a change under half a step of the grid
  changes no block, a change of one step changes the one block that holds it.

    python3 -m unittest tests.test_surface_blend
"""
import os
import sys
import types
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake import ctx  # noqa: E402
from bake import surface_bake as sb  # noqa: E402
from bake.solver import GRID, on_grid  # noqa: E402
from bake.surface_window import tile_weight, window_of  # noqa: E402


def box_context(rows, columns):
    return types.SimpleNamespace(rows=rows, columns=columns)


class Weights(unittest.TestCase):
    def test_the_weights_sum_to_one_everywhere(self):
        for rows, columns in ((5 * ctx.CORE + 17, 6 * ctx.CORE + 3), (4 * ctx.CORE, 4 * ctx.CORE)):
            C = box_context(rows, columns)
            wsum = np.zeros((rows, columns))
            for ty in range(-(-rows // ctx.CORE)):
                for tx in range(-(-columns // ctx.CORE)):
                    y0, y1, x0, x1 = window_of(C, ty, tx)
                    w = tile_weight(C, (y0, y1, x0, x1), ty, tx)
                    self.assertGreaterEqual(float(w.min()), 0.0)
                    self.assertLessEqual(float(w.max()), 1.0)
                    wsum[y0:y1, x0:x1] += w
            self.assertLess(float(np.abs(wsum - 1.0).max()), 1e-9, "the tiles' weights make 1 at every point of a %d x %d box" % (rows, columns))

    def test_a_weight_is_zero_at_its_windows_rim(self):
        # the window's outer row and column hold the quick solve's pinned rim: the smooth ramp gives it (next to) nothing
        C = box_context(6 * ctx.CORE, 6 * ctx.CORE)
        y0, y1, x0, x1 = window_of(C, 2, 3)
        w = tile_weight(C, (y0, y1, x0, x1), 2, 3)
        rim = np.concatenate([w[0, :], w[-1, :], w[:, 0], w[:, -1]])
        self.assertLess(float(rim.max()), 1e-3)

    def test_no_blend_line_is_straight(self):
        # where the tile's weight crosses one half across its western overlap: a column that wanders from row to row, by a few points
        C = box_context(6 * ctx.CORE, 6 * ctx.CORE)
        y0, y1, x0, x1 = window_of(C, 2, 2)
        w = tile_weight(C, (y0, y1, x0, x1), 2, 2)
        core = slice(2 * ctx.CORE - y0, 3 * ctx.CORE - y0)
        rows = w[core, :ctx.OVERLAP * 2]
        crossing = (rows < 0.5).sum(axis=1)
        self.assertGreaterEqual(int(crossing.max() - crossing.min()), 4, "the half-weight line wanders by %d points" % (crossing.max() - crossing.min()))


class LandBlocks(unittest.TestCase):
    def setUp(self):
        rng = np.random.default_rng(7)
        n = sb.LAND_BLOCK_CELLS * sb.FINE
        self.n = n
        self.h = on_grid((rng.random((2 * n + 13, 3 * n + 5)) * 200.0 - 20.0).astype(np.float32))

    def test_blocks_give_back_the_land(self):
        blocks = sb.land_blocks(self.h)
        self.assertEqual(len(blocks), 3 * 4)
        back = sb.land_from_blocks(blocks, *self.h.shape)
        self.assertTrue(np.array_equal(back, self.h))

    def test_a_change_under_the_grid_changes_no_block(self):
        before = sb.land_blocks(self.h)
        moved = on_grid(self.h + np.float32(0.2 / GRID))
        self.assertEqual(sb.land_blocks(moved), before)

    def test_one_step_changes_one_block(self):
        before = sb.land_blocks(self.h)
        h = self.h.copy()
        h[self.n + 5, 2 * self.n + 9] += np.float32(1.0 / GRID)
        after = sb.land_blocks(on_grid(h))
        self.assertEqual(sorted(k for k in after if after[k] != before[k]), [sb.land_block_key(1, 2)])


def spikes(H, tol=1.0):
    """(needles, pits): the points more than `tol` units over all 8 neighbours / under all of them."""
    H = H.astype(np.float64)
    c = H[1:-1, 1:-1]
    nbs = np.stack([H[1 + dj:H.shape[0] - 1 + dj, 1 + di:H.shape[1] - 1 + di] for dj in (-1, 0, 1) for di in (-1, 0, 1) if dj or di])
    return int((c - nbs.max(axis=0) > tol).sum()), int((nbs.min(axis=0) - c > tol).sum())


class NoNeedles(unittest.TestCase):
    """A point of the land standing more than a unit over all 8 of its neighbours (a needle), or under all of them (a pit), is never right
    (the coordinator, 2026-12-05, on the user's "The needles got to be fixed"): the crags make none on a smooth slope."""

    def test_the_crags_raise_no_needle(self):
        from bake import surface_blades as sbl
        J, I = np.mgrid[0:300, 0:300].astype(np.float64)
        x, z = I * sbl.UNIT, J * sbl.UNIT
        for slope in (0.3, 0.8, 1.5):
            land = 100.0 + slope * sbl.UNIT * J + 3.0 * np.sin(I / 9.0)
            self.assertEqual(spikes(land), (0, 0))
            one = np.ones(land.shape)
            for stony, high in ((one, 0.0 * one), (0.0 * one, one), (one, one)):
                self.assertEqual(spikes(land + sbl.crag_relief(land, stony, high, one, x, z)), (0, 0), "slope %.1f" % slope)


if __name__ == "__main__":
    unittest.main()
