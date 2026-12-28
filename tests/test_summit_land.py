import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.land.land_stage import under_summits as coarse_under  # noqa: E402
from bake.mountain.field import MID, rect_slice, under_summits  # noqa: E402
from bake.shared import summit_land  # noqa: E402

RES = 4
FLOOR = 30.0
ROOM = (slice(40, 44), slice(40, 44))


def made(high=32.0):
    h = np.full((84, 84), high)
    h[ROOM] = FLOOR
    guard = np.full(h.shape, np.nan)
    guard[ROOM] = FLOOR - summit_land.DROP
    return h, guard


class Names(unittest.TestCase):
    def test_a_room_on_the_peak(self):
        for name in ("Forested Mountain Peak", "A Rocky Summit", "Peak over the Plains", "Wide Peak above an Oak Forest"):
            self.assertTrue(summit_land.names_summit(name, "MOUNTAINS"), name)

    def test_a_room_that_only_mentions_one(self):
        for name in ("Below the Peak", "Below the Summit", "Trail beside a Peak", "Before the Great Peak", "Hill in the Shadow of a Peak",
                     "Southern Slope of a Peak", "Cleft between Peaks", "Jagged Peaks", "Peak in the Passage", "A Trail"):
            self.assertFalse(summit_land.names_summit(name, "MOUNTAINS"), name)

    def test_indoors_and_water(self):
        self.assertFalse(summit_land.names_summit("Mountain Peak", "CAVERN", enclosed={"CAVERN"}))
        self.assertFalse(summit_land.names_summit("Peak of a Peninsula", "SHALLOW", water={"SHALLOW"}))


class Land(unittest.TestCase):
    def test_the_ground_near_the_summit_stands_below_its_floor(self):
        h, guard = made()
        out = summit_land.lowered(h, guard, [(ROOM, FLOOR)], RES)
        self.assertEqual(out[42, 44], FLOOR - summit_land.DROP)
        self.assertEqual(out[42, 43 + int(summit_land.NEAR) * RES], FLOOR - summit_land.DROP)
        np.testing.assert_array_equal(out[ROOM], h[ROOM])
        self.assertTrue((out <= h).all())

    def test_it_blends_back_with_no_new_cliff(self):
        h, guard = made()
        out = summit_land.lowered(h, guard, [(ROOM, FLOOR)], RES)
        self.assertEqual(out[0, 0], 32.0)
        free = out.copy()
        free[ROOM] = FLOOR - summit_land.DROP
        for axis in (0, 1):
            self.assertLessEqual(float(np.abs(np.diff(free, axis=axis)).max()), summit_land.SLOPE / RES + 1e-9)

    def test_a_higher_room_and_water_keep_their_height(self):
        h, guard = made(60.0)
        higher, wet = (slice(40, 44), slice(48, 52)), (slice(30, 33), slice(40, 44))
        h[higher] = 50.0
        guard[higher] = 50.0 - summit_land.DROP
        h[wet] = guard[wet] = 36.0
        out = summit_land.lowered(h, guard, [(ROOM, FLOOR)], RES)
        np.testing.assert_array_equal(out[higher], h[higher])
        np.testing.assert_array_equal(out[wet], h[wet])
        self.assertGreaterEqual(out[42, 47], 47.0 - summit_land.SLOPE / RES)
        self.assertGreaterEqual(out[33, 42], 36.0 - summit_land.SLOPE / RES)

    def test_a_far_higher_mountain_is_let_down_by_no_more_than_the_most(self):
        h, guard = made(FLOOR + 80.0)
        out = summit_land.lowered(h, guard, [(ROOM, FLOOR)], RES)
        self.assertAlmostEqual(float((h - out).max()), summit_land.PASS_MOST)
        self.assertEqual(out[0, 0], h[0, 0])
        free = np.isnan(guard)
        step = np.abs(np.diff(np.where(free, out, h[0, 0] - summit_land.PASS_MOST), axis=1)).max()
        self.assertLessEqual(float(step), summit_land.SLOPE / RES)

    def test_low_ground_is_left(self):
        h, guard = made(10.0)
        h[ROOM] = FLOOR
        np.testing.assert_array_equal(summit_land.lowered(h, guard, [(ROOM, FLOOR)], RES), h)


class Coarse(unittest.TestCase):
    def test_the_hand_summits_texels_stay(self):
        box = {"west": 0, "north": 0, "east": 11, "south": -11}
        rows = cols = 24
        surface = [32.0] * (rows * cols)
        rooms = {"1": {"x": 5, "y": -5, "z": 0, "name": "A Peak", "terrain": "MOUNTAINS"}}
        own = [10 * cols + 10, 10 * cols + 11, 11 * cols + 10, 11 * cols + 11]
        for index in own:
            surface[index] = FLOOR
        kept = 10 * cols + 20
        out, count = coarse_under(surface, rows, cols, box, 2, rooms, set(), {}, np.zeros((rows, cols)), [kept])
        self.assertEqual(out[kept], 32.0)
        self.assertEqual(out[10 * cols + 12], FLOOR - summit_land.DROP)
        self.assertEqual([out[i] for i in own], [FLOOR] * 4)
        self.assertGreater(count, 0)


class Relief(unittest.TestCase):
    def test_crags_off_the_room_are_cut(self):
        box = {"west": 0, "north": 0}
        rows = cols = 12 * MID
        relief = np.full((rows, cols), 5.0, np.float32)
        land = np.full((rows, cols), 26.0, np.float32)
        rect = (5.0, -6.0, 1.0, 1.0)
        at = rect_slice(box, 0, 0, rows, cols, rect)
        out = under_summits(box, relief, land, None, [(rect, "MOUNTAINS", FLOOR)], [(rect, FLOOR)])
        np.testing.assert_array_equal(out[at], relief[at])
        self.assertAlmostEqual(float(out[at[0].start, at[1].stop]), FLOOR - summit_land.DROP - 26.0, places=5)
        self.assertTrue((out <= relief).all())

    def test_land_and_relief_together_take_no_more_than_the_most(self):
        box = {"west": 0, "north": 0, "east": 23, "south": -23}
        side = 24 * MID
        room = {"x": 11, "y": -11, "z": 0, "name": "A Peak", "terrain": "MOUNTAINS"}
        surface = np.full((side, side), 50.0)
        at = (slice(11 * MID, 12 * MID),) * 2
        surface[at] = 20.0
        low, _ = coarse_under(surface.ravel().tolist(), side, side, box, MID, {"1": room}, set(), {}, np.zeros((side, side)))
        low = np.asarray(low).reshape(side, side)
        relief = np.full((side, side), 30.0, np.float32)
        rect = (11.0, -11.0, 1.0, 1.0)
        cut = under_summits(box, relief, low, None, [(rect, "MOUNTAINS", 20.0)], [(rect, 20.0)])
        total = float(((surface - low) + (relief - cut)).max())
        self.assertGreater(total, summit_land.PASS_MOST)
        self.assertLessEqual(total, summit_land.CUT_MOST + 1e-4)


if __name__ == "__main__":
    unittest.main()
