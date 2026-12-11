"""The bare ordinary cave mouth (bake/planes/mouth_sunk.py; B3, the seat fits the place): its sill is the room's own floor, the land round it only
as high as its opening needs, never by water or over land lower than the floor beside it, nor for a grand way; a dip is refused as before."""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from bake.planes import mouth_land as ml  # noqa: E402
from bake.planes import mouth_sunk as ms  # noqa: E402
from bake.planes.mouth_faults import mouth_faults  # noqa: E402
from test_mouth_land import BOX, PLATE, seats_of  # noqa: E402
from test_snug_body import window  # noqa: E402

SLOPE = 12.0        # units past the side where the made-up slope behind begins


def slope(ex, ny):
    return np.where(ny > 5.5 + SLOPE / ml.CELL, 15.0 + (ny - 5.5 - SLOPE / ml.CELL) * 4.0, 15.0)


def laid(land_at, look=None, parts=None, value="hump"):
    m, win, h, stands, out, along = window(land_at, value)
    m = dict(m, look=look or {})
    new, _bits, row, _fp = ml.lay(m, PLATE, h, win, BOX, np.zeros(h.shape, bool), stands, None, False, parts)
    return m, win, h, new, row, out, along


class Bare(unittest.TestCase):
    def test_an_ordinary_mouth_stands_on_the_floor_and_walks(self):
        m, win, h, new, row, out, along = laid(slope)
        self.assertTrue(row.get("bare"), row)
        self.assertNotIn("sink", row)
        over = new - 15.0
        self.assertGreaterEqual(float(over.min()), -1e-6, "nothing is dug under the room's floor")
        land = np.full((100, 100), 15.0, np.float32)
        j0, j1, i0, i1 = win
        land[j0:j1, i0:i1] = new
        frames = {"100:north": {"bare": [ms.WIDTH, ms.CLEAR], "open": True}}
        self.assertEqual(mouth_faults([m], {"100": PLATE}, land, BOX, seats_of(row), frames=frames), (1, []), "the verify's numbers")
        up, down = ml.mouth_rim(new, (np.abs(new - h) > 0.05))
        self.assertLessEqual(up, ml.rim_most("hump")[0])
        self.assertLessEqual(down, ml.rim_most("hump")[1])

    def test_the_opening_is_never_taller_than_its_face(self):
        from bake.planes import mouth_frames as mf
        self.assertEqual(mf.open_height({"value": "hump", "face_top": 9.0}), ms.CLEAR)
        low = mf.open_height({"value": "hump", "face_top": 1.9})
        self.assertAlmostEqual(low, 1.9 - ms.COVER, places=2)
        self.assertGreaterEqual(mf.open_height({"value": "hump", "face_top": 0.2}), ms.LEAST)
        found, _none = mf.frames_of([{"room": "100", "side": "n", "value": "hump", "seat": [2.0, 0.0], "bare": True, "face_top": 1.9}], {})
        frame = found["100:north"]
        self.assertTrue(frame["open"] and "sink" not in frame)
        self.assertLessEqual(frame["bare"][1], 1.9)

    def test_water_within_reach_keeps_todays_mouth(self):
        m, win, h, stands, out, along = window(slope)
        wet = (out >= 9.0) & (out <= 11.0) & (np.abs(along) < 3.0)
        _m, _w, _h, _new, row, _o, _a = laid(slope, parts={"water": wet, "walk": np.zeros(wet.shape, bool)})
        self.assertNotIn("bare", row)
        self.assertEqual(row.get("unbare"), ms.WET, row)

    def test_land_beside_lower_than_the_floor_keeps_todays_mouth(self):
        def low(ex, ny):
            x = (ex - 5.0) * ml.CELL
            return np.where((np.abs(x) > 3.5) & (ny > 5.5) & (ny < 5.5 + 9.0 / ml.CELL), 13.5, slope(ex, ny))
        _m, _w, _h, _new, row, _o, _a = laid(low)
        self.assertNotIn("bare", row, row)
        self.assertIn("unbare", row)

    def test_a_dip_it_did_not_cut_is_refused_as_before(self):
        out, along = np.meshgrid(np.arange(-6.0, 16.0, 2.0), np.arange(-10.0, 12.0, 2.0), indexing="ij")
        seat = [4.0, 0.0]
        over = np.where(np.abs(along) >= ms.HALF, ms.TOP + 0.3, 0.0)
        over = np.where((np.abs(along) < ms.HALF) & (out >= seat[0] + ml.POCKET_DEPTH), ms.TOP + 0.3, over)
        self.assertIsNone(ms.fault(out, along, over, seat))
        dipped = np.where((out == 0.0) & (np.abs(along) < ms.HALF), -1.0, over)
        self.assertTrue(ms.fault(out, along, dipped, seat).startswith(ml.DIPS))
        lower = np.where((out == 4.0) & (np.abs(along) < ms.HALF), -1.5, over)      # its floor row (sill_of()) under the room's floor
        self.assertIn("off the room's", ms.fault(out, along, lower, seat))

    def test_a_grand_way_keeps_todays_size(self):
        self.assertTrue(ms.grand({"words": "A great dark opening yawns in the hill"}))
        self.assertTrue(ms.grand({"words": "the dwarves' mine", "culture": "dwarven"}))
        self.assertFalse(ms.grand({"words": "a hidden opening in the hills"}))
        _m, _w, _h, _new, row, _o, _a = laid(slope, look={"words": "a huge cave mouth"})
        self.assertNotIn("bare", row)
        self.assertNotIn("unbare", row)
        self.assertIn("seat", row)

    def test_one_mound_round_the_opening_falls_off_gently(self):
        # the user, 2026-11-10: a cave mouth is a hill facing the exit, never a stone ring: on flat land the land over and behind the opening
        # stands TOP over the floor and falls off to the land round it no steeper than MOUND_SLOPE (no wedge beside the frame, no box)
        m, win, h, new, row, out, along = laid(lambda ex, ny: np.full(ex.shape, 15.0))
        if not row.get("bare"):
            self.skipTest("flat land: %s" % row)
        over = new - 15.0
        walls = ms.walls_of(out, along, row["seat"])
        self.assertGreaterEqual(float(over[walls].min()), ms.TOP - ml.TOLERANCE, "the land over and beside the opening")
        self.assertGreaterEqual(float(over.min()), -1e-6)
        lo, end = ms.sill_of(row["seat"])
        face = (np.abs(along - row["seat"][1]) <= ms.HALF + ms.STEP) & (out <= end + ms.STEP)     # the opening's own face and trough
        for axis in (0, 1):
            far = ~(face[1:] | face[:-1]) if axis == 0 else ~(face[:, 1:] | face[:, :-1])
            d = np.abs(np.diff(new, axis=axis)) / ms.STEP
            self.assertLessEqual(float(d[far].max()), ml.MOUND_SLOPE + 0.25, "no wall steeper than the mound's slope (axis %d)" % axis)
        self.assertGreater(float(over.max()), ms.TOP)

    def test_the_mound_is_one_dome_that_never_hides_the_opening_from_the_front(self):
        # the user's rule, 2026-11-29 (110394 E, 118877): one body highest over and behind the opening, no ridge lines, no peak beside the
        # door; before the face line the land beside the trough stays under the opening's top and keeps falling toward the room
        step = 0.5
        us, vs = np.arange(-16.0, 16.0 + 1e-9, step), np.arange(-16.0, 16.0 + 1e-9, step)
        u, v = np.meshgrid(us, vs, indexing="ij")
        for crag in (0.0, ms.CRAG):
            for land in (np.zeros(u.shape), np.where(v > 3.0, -0.4 * (v - 3.0), 0.0), np.where(u < 0.0, 0.3 * -u, 0.0)):
                new, _wall, _area = ml.pocket(land, -v / ml.CELL, -u / ml.CELL, (0.0, 0.0), (0.0, -1.0), 0.0, 6.0, top=ms.TOP, key="k",
                                              crag=crag, half=ms.HALF, mound=True)
                av = np.abs(v)
                walls = (av >= ms.HALF) & (av < ms.HALF + ml.POCKET_RIM) & (u > -2.65) & (u < ml.MOUND_FRONT)
                behind = (av < ms.HALF) & (u <= -ml.POCKET_DEPTH) & (u >= -ml.BODY_DEPTH - ml.FACE_DEPTH)
                self.assertGreaterEqual(float(new[walls].min()), ms.TOP - ml.TOLERANCE, "the walls beside the opening")
                self.assertGreaterEqual(float(new[behind].min()), ms.TOP - ml.TOLERANCE, "the land over the opening")
                front = (av >= ms.HALF) & (u > ml.MOUND_FRONT)
                self.assertLessEqual(float(new[front].max()), ms.CLEAR + 1e-6, "before the face the land beside the trough stays under CLEAR")
                if land.any():
                    continue
                # on flat land no slope but the trough's and the face's own cut (one grid step of the land: the face line's drop to CLEAR)
                free = ~(((av <= ms.HALF + 1.0) & (u > -ml.POCKET_DEPTH - 1.0)) | (np.abs(u - ml.MOUND_FRONT) <= 1.0))
                for axis in (0, 1):
                    d = np.abs(np.diff(new, axis=axis)) / step
                    ok = free[1:] & free[:-1] if axis == 0 else free[:, 1:] & free[:, :-1]
                    self.assertLessEqual(float(d[ok].max()), ml.MOUND_SLOPE + 0.25, "no slope steeper than MOUND_SLOPE (axis %d, crag %.2f)" % (axis, crag))
        # flat land, no noise: no peak but the dome's own (a strict local maximum off the centre line is a ridge or a cone beside the door)
        new, _wall, _area = ml.pocket(np.zeros(u.shape), -v / ml.CELL, -u / ml.CELL, (0.0, 0.0), (0.0, -1.0), 0.0, 6.0, top=ms.TOP, key="k",
                                      crag=0.0, half=ms.HALF, mound=True)
        c = new[1:-1, 1:-1]
        peak = np.ones(c.shape, bool)
        for du in (-1, 0, 1):
            for dv in (-1, 0, 1):
                if du or dv:
                    peak &= c > new[1 + du:new.shape[0] - 1 + du, 1 + dv:new.shape[1] - 1 + dv] + 1e-9
        off = np.abs(v[1:-1, 1:-1]) > 1.0
        self.assertFalse(bool((peak & off).any()), "no peak beside the opening")
        row = new[:, np.argmin(np.abs(vs - 6.0))]
        self.assertTrue(bool((np.diff(row[us >= ml.MOUND_FRONT]) <= 1e-9).all()), "beside the trough the land falls toward the room")

    def test_only_ordinary_mouths_are_bare(self):
        self.assertTrue(ms.ordinary({"value": "hump", "look": {}}))
        self.assertFalse(ms.ordinary({"value": "hump"}), "a mouth with no reading looked up is laid as before")
        for m, band in (({"value": "rock_face"}, False), ({"value": "hump"}, True), ({"value": "hump", "crawl": True}, False),
                        ({"value": "outcrop", "hand": {"inside": True}}, False), ({"value": "bank"}, False)):
            self.assertFalse(ms.ordinary(dict(m, look={}), band), m)


if __name__ == "__main__":
    unittest.main()
