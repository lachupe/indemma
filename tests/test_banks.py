"""bake/water/banks.py (water track S5): the bank rule makes water_verdict.bank_faults() hold on made-up land: the land within the reach rises to
the sheet, never lowers, leaves the water, the held points and a ledge alone. No map numbers."""
import os
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.water import water_verdict as V
from bake.water import banks  # noqa: E402


def river(land_height):
    land = np.full((40, 60), land_height, np.float16)
    labels = np.zeros((40, 60), np.int32)
    labels[:, 28:32] = 1
    sheet = np.where(labels > 0, np.float32(5.0), np.float32(np.nan))
    return land, labels, sheet


class Banks(unittest.TestCase):
    def test_a_pit_beside_a_river_rises_to_the_sheet_and_the_rule_then_holds(self):
        land, labels, sheet = river(4.0)
        levels = np.array([np.nan, 5.0], np.float32)
        self.assertTrue(V.bank_faults(land, labels, levels, sheet=sheet))
        report = banks.settle(land, labels, sheet, np.zeros(land.shape, bool))
        self.assertGreater(report["raised"], 0)
        self.assertEqual(V.bank_faults(land, labels, levels, sheet=sheet), [])
        self.assertTrue((land[labels > 0] == 4.0).all())          # the water's own bed is no bank
        self.assertEqual(float(land[20, 0]), 4.0)                  # beyond the reach and the cone nothing moves

    def test_the_raise_never_lowers_and_a_held_point_stays(self):
        land, labels, sheet = river(4.0)
        land[:, 20:24] = 9.0
        held = np.zeros(land.shape, bool)
        held[10, 26] = True
        before = land.copy()
        banks.settle(land, labels, sheet, held)
        self.assertTrue((land >= before).all())
        self.assertEqual(float(land[10, 26]), 4.0)

    def test_land_far_under_the_water_is_a_ledge_left_alone(self):
        land, labels, sheet = river(5.0 - V.DROP_MOST - 2.0)
        before = land.copy()
        report = banks.settle(land, labels, sheet, np.zeros(land.shape, bool))
        self.assertEqual(report["raised"], 0)
        self.assertGreater(report["ledge"], 0)
        self.assertTrue((land == before).all())

    def test_repeated_passes_never_build_a_wall_a_step_at_a_time(self):
        land, labels, sheet = river(5.0 - V.DROP_MOST - 2.0)
        before = land.copy()
        banks.settle(land, labels, sheet, np.zeros(land.shape, bool), passes=5)
        self.assertTrue((land == before).all())

    def test_the_raise_falls_to_the_land_beyond_at_the_bank_slope(self):
        land, labels, sheet = river(4.0)
        banks.settle(land, labels, sheet, np.zeros(land.shape, bool))
        row = land[20].astype(float)
        steps = np.abs(np.diff(row[:28]))
        self.assertLessEqual(steps.max(), V.BEND_SLOPE * V.POINT_UNITS + 0.01)

    def test_a_plates_rim_beside_water_keeps_its_bank_and_its_middle_stays(self):
        """BAKE.5 P3 (q of 2026-11-03: 110719's true rim, wider than the old radii, held land under a river's sheet): the stand is held off the
        water's reach only; the plate's middle and a flat core stay."""
        from bake.land import pits
        land, labels, sheet = river(4.0)
        levels = np.array([np.nan, 5.0], np.float32)
        box = {"west": 0, "north": 0}
        rim = [9.0] * 32                                             # a plate with a wide rim, its middle 6 points off the river
        plate = {"c": [(22 + 0.5) / 8.0 - 0.5, 0.5 - (20 + 0.5) / 8.0], "rim": rim}
        stands = pits.held_mask(land.shape, box, {"p": plate}, (), None, 8)
        middle = pits.held_mask(land.shape, box, {"p": {"c": plate["c"], "rim": [2.0]}}, (), None, 8)
        self.assertTrue(stands[20, 25], "the rim holds land within the river's reach: the case")
        held = banks.stand_hold(land.shape, box, {"p": plate}, (), labels > 0, 8)
        banks.settle(land, labels, sheet, held)
        self.assertEqual(V.bank_faults(land, labels, levels, sheet=sheet, exempt=middle), [])
        self.assertTrue((land[middle & ~banks.near_water(labels > 0)] == 4.0).all(), "the middle is as it was")
        self.assertEqual(float(land[20, 22]), 4.0)
        self.assertEqual(float(land[20, 12]), 4.0, "the stand off the reach is as it was")

    def test_a_flat_core_beside_water_yields_its_outer_ring_and_keeps_its_inside(self):
        """q2 of 2026-11-03 (707's cabin, 112 R1 points): a core within the water's reach is held on its inner points only; off the reach, whole."""
        land, labels, sheet = river(4.0)
        levels = np.array([np.nan, 5.0], np.float32)
        near = [24, 31, 18, 23]                       # [i0, i1, j0, j1]: reaches the river's bank at columns 28..31
        far = [2, 9, 18, 23]
        held = banks.stand_hold(land.shape, {"west": 0, "north": 0}, {}, [near, far], labels > 0, 8)
        self.assertTrue(held[18:23, 2:9].all(), "a core off the reach is held whole")
        self.assertTrue(held[19:22, 25:30].all() and not held[18, 26], "near the water only the inner points are held")
        banks.settle(land, labels, sheet, held)
        self.assertTrue((land[19:22, 25:30] == 4.0).all(), "the room's floor does not move")
        self.assertGreater(float(land[18, 27]), 4.0)

    def test_a_raise_that_runs_past_the_columns_beside_the_water_is_the_whole_widths(self):
        away = np.abs(np.arange(400) - 200)
        land = np.tile((5.2 - V.BEND_SLOPE * V.POINT_UNITS * away).astype(np.float16), (20, 1))
        labels = np.zeros(land.shape, np.int32)
        labels[:, 200] = 1
        labels[:, 330] = 2
        sheet = np.where(labels == 1, np.float32(5.0), np.where(labels == 2, np.float32(land[0, 330] + 0.5), np.float32(np.nan)))
        before = land.copy()
        self.settled_as_the_whole_width(land, labels, sheet)
        self.assertTrue((land[:, 200 + 2 * banks.SPREAD] > before[:, 200 + 2 * banks.SPREAD]).all())

    def test_a_raise_that_leaves_its_run_on_one_side_only_is_the_whole_widths(self):
        for side in (1, -1):
            fall = (np.arange(400) - 200) * side
            other = 200 - side * 130
            land = np.tile(np.where(fall >= 0, 5.2 - V.BEND_SLOPE * V.POINT_UNITS * fall, 5.0).astype(np.float16), (20, 1))
            land[:, other + 1] = 4.0
            labels = np.zeros(land.shape, np.int32)
            labels[:, 200], labels[:, other] = 1, 2
            with self.subTest(side=side):
                self.settled_as_the_whole_width(land, labels, np.where(labels > 0, np.float32(5.0), np.float32(np.nan)))

    def test_two_rivers_of_one_band_are_reported_in_the_order_of_the_points(self):
        labels = np.zeros((40, 200), np.int32)
        labels[:, 40], labels[:, 150] = 1, 2
        land = np.full(labels.shape, 4.0, np.float16)
        land[:, 100:] = 3.0
        self.settled_as_the_whole_width(land, labels, np.where(labels > 0, np.float32(5.0), np.float32(np.nan)))

    def settled_as_the_whole_width(self, land, labels, sheet):
        held = np.zeros(land.shape, bool)
        whole = land.copy()
        report = banks.settle(land, labels, sheet, held)
        with mock.patch.object(banks, "SPREAD", land.shape[1]):
            asked = banks.settle(whole, labels, sheet, held)
        self.assertGreater(report["raised"], 0)
        np.testing.assert_array_equal(land, whole)
        self.assertEqual(report, asked)
        self.assertEqual(list(report["cells"]), list(asked["cells"]))


if __name__ == "__main__":
    unittest.main()
