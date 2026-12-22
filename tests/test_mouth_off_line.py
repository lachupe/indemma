"""A cave mouth never stands a face on its side's cell line a cell's side long (bake/planes/mouth_grid.py off_line(); the user's rule, nothing
natural on a cell line, bake/straight_faces.py; the release verify of m1118f: 12 lips of framed band mouths at seat 0). Made-up lands."""
import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from bake.planes import mouth_land as ml  # noqa: E402
from bake import straight_faces as sf  # noqa: E402
from test_mouth_land import BOX, PLATE, SHAPE, grid  # noqa: E402

OPENING = ml.POCKET_HALF + ml.POCKET_RIM
BEYOND = {"c": [5.0, 6.0], "f": 16.5, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}


def window():
    win = ml.window_of(PLATE, "n", BOX)
    j0, j1, i0, i1 = win
    ex, ny = grid()
    out, along, _run = ml.frame(PLATE, "n", ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
    return win, out, along


def failing(land):
    """The faces between rooms on a cell line a cell's side long (the release verify's), over the made-up rooms."""
    box = dict(BOX, east=12, south=-2)         # the made-up grid's cells (100 points, 8 a cell)
    return sf.summary(sf.faces(land, box, {"100": PLATE, "101": BEYOND}, np.ones((13, 13), bool)))["failing"]


class OffLine(unittest.TestCase):
    def test_a_face_on_the_line_is_broken_beyond_the_opening(self):
        win, out, along = window()
        j0, j1, i0, i1 = win
        before = np.full(out.shape, 15.0)
        lip = np.where(out > 0.0, 19.3, 15.0)               # the mouth's lip standing on the side's line its whole length
        free = np.ones(out.shape, bool)
        held = (out > 0.0) & (out < 2.5) & (along > 9.0)     # another's land: never moved
        free &= ~held
        land = np.full(SHAPE, 15.0)
        land[j0:j1, i0:i1] = lip
        self.assertTrue(failing(land), "the case: a face on the line a cell's side long")
        new = ml.off_line(lip, before, out, along, (0.0, 0.0), free, OPENING)
        land[j0:j1, i0:i1] = new
        self.assertEqual(failing(land), [])
        self.assertTrue(np.array_equal(new[np.abs(along) < OPENING], lip[np.abs(along) < OPENING]), "the opening and its rims kept")
        self.assertTrue(np.array_equal(new[held], lip[held]), "another's land kept")
        self.assertTrue(np.all(new <= lip + 1e-9) and np.all(new >= before - 1e-9), "only a slope between the two")

    def test_a_face_is_judged_on_the_land_as_the_world_stores_it(self):
        win, out, along = window()
        j0, j1, i0, i1 = win
        lip = np.where(out > 2.0, 16.4995, np.where(out > 0.0, 19.0, 15.0))
        land = np.full(SHAPE, 15.0)
        land[j0:j1, i0:i1] = lip
        self.assertEqual(failing(land.astype(np.float64)), [], "the case: no face before the land is stored")
        self.assertTrue(failing(ml.stored(land)), "the case: a face once it is stored")
        land[j0:j1, i0:i1] = ml.off_line(lip, np.full(out.shape, 15.0), out, along, (0.0, 0.0), np.ones(out.shape, bool), OPENING)
        self.assertEqual(failing(ml.stored(land)), [])

    def test_the_lands_own_face_is_left_alone(self):
        win, out, along = window()
        lip = np.where(out > 0.0, 19.3, 15.0)
        new = ml.off_line(lip, lip, out, along, (0.0, 0.0), np.ones(out.shape, bool), OPENING)
        self.assertTrue(np.array_equal(new, lip), "a face the mouth did not make is not its to move")

    def test_a_band_mouth_with_a_wide_frame_draws_no_whole_side_on_the_line(self):
        win, out, along = window()
        j0, j1, i0, i1 = win
        ex, ny = grid()
        land = np.where(ny > 5.5, 16.5, 15.0).astype(np.float32)

        def laid():
            new, _bits, row, _fp = ml.lay_once({"key": "k", "room": "100", "side": "n", "value": "outcrop"}, PLATE, land[j0:j1, i0:i1],
                                               win, BOX, np.zeros(out.shape, bool), [], None, band=True, framed=7.6)
            whole = land.astype(np.float64).copy()
            whole[j0:j1, i0:i1] = new
            return whole, row
        whole, row = laid()
        self.assertIn("seat", row)
        self.assertEqual(failing(whole), [])
        with mock.patch.object(ml, "off_line", lambda land_, *a: land_):
            bare, _row = laid()
        self.assertTrue(failing(bare), "without it the lip's face runs the side's whole cell on its line")


if __name__ == "__main__":
    unittest.main()
