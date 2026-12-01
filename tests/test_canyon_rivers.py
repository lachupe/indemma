"""A river in a canyon (FEAT.227): the canyon floor dry beside the water is a bank, raised to the water's edge, not held at the riverbed's
height under the water; a canyon member's river is as wide as its floor.

    python3 -m unittest tests.test_canyon_rivers
"""
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import numpy as np  # noqa: E402
_seed, os.environ["PYTHONHASHSEED"] = os.environ.get("PYTHONHASHSEED"), "0"
from bake import abrupt_face as af  # noqa: E402
from bake import canyon_planes as cp  # noqa: E402
from bake import planes_faces as pf  # noqa: E402
from bake import water_verdict  # noqa: E402
import planes_join  # noqa: E402
if _seed is None:
    del os.environ["PYTHONHASHSEED"]
else:
    os.environ["PYTHONHASHSEED"] = _seed


def _guard():
    """A 40 x 40 grid: water in columns 0-9, held canyon floor from 10 to 19 (bed), wall at 20-23, all held at height 0."""
    shape = (40, 40)
    cols = np.arange(10, 24)
    rows, columns = np.meshgrid(np.arange(40), cols, indexing="ij")
    flat = np.ravel_multi_index((rows.ravel(), columns.ravel()), shape)
    parts = np.where(columns.ravel() < 20, af.BED, af.WALL)
    final = np.zeros(shape, np.int32)
    final[:, :10] = 1
    return af.Guard(shape, flat, np.zeros(len(flat)), parts), final


class BedBesideWater(unittest.TestCase):
    def test_dry_bed_within_reach_is_released_and_stays_raised(self):
        faces, final = _guard()
        reach = int(water_verdict.BANK_REACH / water_verdict.POINT_UNITS)
        faces.release(planes_join.canyon_beds_to_raise(faces, final))
        self.assertFalse(faces.mask[20, 10], "the bed point beside the water is let go")
        self.assertFalse(faces.mask[20, 10 + reach - 1], "the last point within the reach is let go")
        self.assertTrue(faces.mask[20, 10 + reach + 1], "a bed point past the reach stays held")
        fine = np.zeros((40, 40), np.float32)
        fine[20, 10] = 0.3                       # the bank pass raised it to the water's edge
        faces.hold(fine, "banks")
        self.assertAlmostEqual(float(fine[20, 10]), 0.3, 2)

    def test_walls_and_lips_stay_held_and_water_is_untouched(self):
        faces, final = _guard()
        faces.release(planes_join.canyon_beds_to_raise(faces, final))
        self.assertTrue(faces.mask[:, 20:24].all())
        self.assertFalse(faces.mask[:, :10].any())

    def test_no_water_releases_nothing(self):
        faces, final = _guard()
        before = faces.mask.copy()
        faces.release(planes_join.canyon_beds_to_raise(faces, np.zeros_like(final)))
        self.assertTrue((faces.mask == before).all())


class ChannelWidth(unittest.TestCase):
    def test_as_wide_as_the_bed(self):
        self.assertEqual(cp.channel(["a"], {"a": 6.0}, pf.CANYON, pf.CHANNEL["WATER"])[0], 6.0)
        self.assertEqual(cp.channel(["a"], {"a": 3.5}, pf.CANYON, pf.CHANNEL["WATER"])[0], 3.5)

    def test_narrowest_member_bed_limits(self):
        self.assertEqual(cp.channel(["a", "b"], {"a": 6.0, "b": 2.0}, pf.CANYON, pf.CHANNEL["WATER"])[0], 2.0)

    def test_unknown_bed_keeps_the_canyon_default(self):
        self.assertEqual(cp.channel(["a"], {}, pf.CANYON, pf.CHANNEL["WATER"]), pf.CANYON, pf.CHANNEL["WATER"])

    def test_no_canyon_member_is_the_usual_river(self):
        self.assertEqual(cp.channel([], {"a": 6.0}, pf.CANYON, pf.CHANNEL["WATER"]), pf.CHANNEL["WATER"])

    def test_depth_and_bank_stay_the_canyons(self):
        ch = cp.channel(["a"], {"a": 5.0}, pf.CANYON, pf.CHANNEL["WATER"])
        self.assertEqual(ch[1:], pf.CANYON[1:])


def _carve(walls):
    """Two rooms of water of a canyon side by side (points 8 apart along row 12, level 5 on land at 10), the river as wide as the bed
    (half 8 units: two points either side), and `walls` (bool) held over the window: carve_and_fill()'s (land, wet)."""
    import types
    H, W = 24, 44
    rooms = {"1": {"rect": (0.0, 0.0, 1.0, 1.0), "exits": [("east", ["2"], "")], "terrain": "WATER", "name": "A Narrow Canyon"},
             "2": {"rect": (1.0, 0.0, 1.0, 1.0), "exits": [("west", ["1"], "")], "terrain": "WATER", "name": "A Narrow Canyon"}}
    plates = {"1": {"ci": 14, "cj": 12, "radii": [2.0]}, "2": {"ci": 30, "cj": 12, "radii": [2.0]}}
    C = types.SimpleNamespace(plate_index={"1": 0, "2": 1}, rivers=[], falls=[], canyon_members=frozenset(("1", "2")),
                              canyon_halves={"1": 8.0, "2": 8.0})
    owner = np.full((H, W), -1, np.int64)
    h = np.full((H, W), 10.0)
    out, wet, _lev, _info = pf.carve_and_fill(h, (0, H, 0, W), rooms, ["1", "2"], plates, {"1": (5.0,), "2": (5.0,)},
                                              {"1": "water", "2": "water"}, owner, np.zeros((H, W), bool), C, {}, None, None, None, None,
                                              {"west": 0.0, "north": 6.0}, walls=walls)
    return out, wet


class CanyonWallsUncut(unittest.TestCase):
    """A canyon's held wall and rim lip are never cut down to the riverbed or wetted by the river's carve (FEAT.227): the river runs on
    the bed between them. Cut, a lip stood 0.3 under the water, dry once the closed side took the water back, and the join held it there."""
    def test_held_walls_keep_their_land_and_stay_dry(self):
        walls = np.zeros((24, 44), bool)
        walls[13:15, 10:34] = True              # a wall's lip reaching into the channel's tube (as the river's line wanders off the axis)
        out, wet = _carve(walls)
        self.assertTrue((out[walls] == 10.0).all(), "no held wall point is lowered")
        self.assertFalse(wet[walls].any(), "no held wall point is water")
        self.assertTrue(wet[12, 16:28].all(), "the river still runs on the bed beside the wall")
        self.assertTrue((out[12, 16:28] < 5.0).all(), "its bed under the water")

    def test_without_walls_the_same_points_are_cut(self):
        walls = np.zeros((24, 44), bool)
        walls[13:15, 10:34] = True
        out, wet = _carve(None)
        self.assertTrue((out[walls] < 5.0).any(), "the setup reaches the wall's points: the rule, not the geometry, keeps them")

    def test_wall_points_are_the_held_walls_and_lips(self):
        part = np.array([[af.FREE, af.BED, af.WALL, af.LIP]])
        held = np.array([[True, True, True, False]])
        self.assertEqual(af.wall_points(part, held).tolist(), [[False, False, True, False]])


if __name__ == "__main__":
    unittest.main()
