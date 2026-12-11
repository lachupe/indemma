"""A cave mouth's body is only as big as its opening needs (bake/planes/mouth_land.py body_lift()'s `snug`, lay(); the user, 2026-11-17, 2718 W:
"still quite massive", 118877 E: "still too massive"): the frame's half width and POCKET_RIM either side, its pocket's depth and FACE_DEPTH
behind; relief already standing is never cut or lowered by it; where it finds no seat, the body as before."""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from bake.planes import mouth_land as ml  # noqa: E402
from bake.planes.mouth_faults import mouth_faults  # noqa: E402
from test_mouth_land import BOX, PLATE, grid, seats_of  # noqa: E402


def window(land_at, value="hump"):
    """(mouth, window, its land, its stands, out, along) for PLATE's north side over `land_at(ex, ny)`."""
    m = {"key": "1:n|2:x", "room": "100", "side": "n", "value": value}
    win = ml.window_of(PLATE, "n", BOX)
    j0, j1, i0, i1 = win
    ex, ny = grid()
    h = land_at(ex, ny).astype(np.float32)[j0:j1, i0:i1]
    stands = [(np.hypot(ex[j0:j1, i0:i1] - 5.0, ny[j0:j1, i0:i1] - 5.0) < 0.3, 15.0)]
    return m, win, h, stands, (ny[j0:j1, i0:i1] - 5.5) * ml.CELL, (ex[j0:j1, i0:i1] - 5.0) * ml.CELL


class SnugBody(unittest.TestCase):
    def test_the_body_is_as_wide_as_the_frame_and_its_rim(self):
        # flat land: the body pocket() raises is no wider than the frame's half width, POCKET_RIM and the skirt, narrower than before
        ex, ny = np.meshgrid(np.arange(-3.0, 3.0, 0.125), np.arange(-3.0, 3.0, 0.125))
        u, v = -ny * ml.CELL, ex * ml.CELL
        for earth, skirt in ((False, ml.BODY_SKIRT), (True, ml.BODY_SKIRT_EARTH)):
            got = {}
            for name, snug in (("snug", (3.0, 4.6)), ("wide", None)):
                new, _wall, area = ml.pocket(np.zeros(ex.shape), ex, ny, (0.0, 0.0), (0.0, -1.0), 0.0, 2.0, earth=earth, half=3.0, snug=snug)
                got[name] = float(np.abs(v[(new > 0.05) & area]).max())
            self.assertLessEqual(got["snug"], (3.0 + ml.POCKET_RIM) * (1.0 + skirt) * (1.0 + ml.BODY_WARP) + 0.5, (earth, got))
            self.assertLess(got["snug"], got["wide"], (earth, got))

    def test_on_flat_land_with_a_slope_behind_it_keeps_e21(self):
        # the knoll laid before a slope rising 12 units past the side: seated, inside rim_most() (row `rim_margin`), the pocket holds
        m, win, h, stands, out, _along = window(lambda ex, ny: np.where(ny > 5.5 + 12.0 / ml.CELL, 15.0 + (ny - 5.5) * 8.0, 15.0))
        new, _bits, row, _fp = ml.lay(m, PLATE, h, win, BOX, np.zeros(h.shape, bool), stands)
        self.assertIn("seat", row, row)
        self.assertNotIn("body", row)
        self.assertGreaterEqual(row["rim_margin"], 0.0)
        land = np.full((100, 100), 15.0, np.float32)
        j0, j1, i0, i1 = win
        land[j0:j1, i0:i1] = new
        self.assertEqual(mouth_faults([m], {"100": PLATE}, land, BOX, seats_of(row)), (1, []))

    def test_a_mouth_into_a_hillside_moves_nothing_but_its_cut(self):
        # a hillside 5.5 over the floor past the side (a knoll's own face, rim_most("hump")): nothing is lowered but the terrace and the
        # pocket, and the snug body raises nothing the body before it did not
        m, win, h, stands, out, along = window(lambda ex, ny: np.where(ny > 5.5, 20.5, 15.0))
        new, _bits, row, fp = ml.lay(m, PLATE, h, win, BOX, np.zeros(h.shape, bool), stands)
        self.assertIn("seat", row, row)
        self.assertNotIn("body", row)
        self.assertFalse(((new < h - 0.05) & ~fp).any(), "nothing lowered outside the mouth's own cut")
        wide = ml.lay_once(m, PLATE, h, win, BOX, np.zeros(h.shape, bool), stands, framed=row["framed"])[0]
        self.assertFalse((new > np.maximum(wide, h) + 0.05).any(), "no more raised than before")

    def test_where_the_snug_body_finds_no_seat_the_body_is_as_before(self):
        m, win, h, stands, _out, _along = window(lambda ex, ny: np.full(ex.shape, 15.0) + 0.0 * ny)
        real = ml.lay_once

        def refused_snug(*args, **kw):
            if kw.get("snug"):
                return None, None, {"key": m["key"], "unlaid": ml.UNLAID["tear"]}, None
            return real(*args, **kw)
        ml.lay_once = refused_snug
        try:
            _new, _bits, row, _fp = ml.lay(m, PLATE, h, win, BOX, np.zeros(h.shape, bool), stands)
        finally:
            ml.lay_once = real
        self.assertIn("seat", row, row)
        self.assertEqual(row.get("body"), "wide")


if __name__ == "__main__":
    unittest.main()
