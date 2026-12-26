"""FIX.1373 (MAPEDIT.983, 116968 Narrow Mountain Road): no way is painted on a wall beside it, and a way that climbs along its own line
keeps its paint (bake/paint/surface_paint.py wall_share()). Rules on made-up land."""
import os
import sys
import types
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.paint import surface_paint as sp  # noqa: E402
from bake.shared.surface_recipe import UNIT  # noqa: E402

SIZE = 48
ROW = 24
ROAD_EDGE = 64          # G: a quarter is the half width


def painted(height_of, row=ROW):
    """paint.bin's and paint_ways.bin's points across the middle column of one road running east along row `row` over made-up land,
    {units off row ROW: (G, B of the ways)}. `height_of(east, off)`: the land at `east` units along the road and `off` units beside row ROW."""
    J, I = np.mgrid[0:SIZE, 0:SIZE]
    land = height_of(I * UNIT, (J - ROW) * UNIT).astype(np.float32)
    line = np.stack([np.arange(4.0, SIZE - 4.0, 1.0 / UNIT), np.full(int((SIZE - 8) * UNIT), float(row))], 1)
    n = len(line)
    path = {"line": line, "half": np.full(n, sp.PATH_HALF["road"]), "kind": np.full(n, 0.65), "water": False, "cuts": []}
    C = types.SimpleNamespace(plates=[], rooms={}, rivers=[], paint_paths=[path], paint_area=(0, SIZE, 0, SIZE),
                              paint_class_fine=np.zeros((SIZE, SIZE), np.float32), paint_land=land)
    with mock.patch.object(sp.ctx, "fork_context", return_value=C):
        _win, paint, ways = sp.paint_tile(((0, SIZE, 0, SIZE), [], [0]))
    return {int((j - ROW) * UNIT): (int(paint[j, SIZE // 2, 1]), int(ways[j, SIZE // 2, 2])) for j in range(ROW - 3, ROW + 4)}


class PaintWalls(unittest.TestCase):
    def test_a_road_in_a_bed_narrower_than_itself_has_no_paint_on_the_walls(self):
        across = painted(lambda east, off: np.maximum(np.abs(off) - 1.0, 0.0) * 2.0)
        self.assertLess(across[0][0], ROAD_EDGE)
        self.assertGreater(across[0][1], 0)
        for off, (distance, half) in across.items():
            if off != 0:
                self.assertEqual((distance, half), (255, 0), off)

    def test_a_flat_way_at_the_foot_of_one_wall_keeps_its_middle(self):
        for row, middle in ((ROW, (0,)), (ROW + 0.5, (0, 2))):
            across = painted(lambda east, off, row=row: np.maximum(off - (row - ROW) * UNIT, 0.0) * 2.0, row)
            for off in middle:
                distance, half = across[off]
                self.assertLess(distance, ROAD_EDGE, (row, off))
                self.assertGreater(half, 0, (row, off))
            self.assertEqual(across[4], (255, 0), row)
            self.assertGreater(across[-2][1], 0, row)

    def test_a_road_that_climbs_along_its_own_line_keeps_its_paint(self):
        level = painted(lambda east, off: np.zeros(east.shape))
        climbing = painted(lambda east, off: east * 2.0)
        self.assertEqual(climbing, level)
        self.assertLess(level[2][0], 2 * ROAD_EDGE)
        self.assertGreater(level[2][1], 0)


if __name__ == "__main__":
    unittest.main()
