"""The rule of the verify's check `water_spikes` (step 10): the shipped water sheet (water_sheet.bin) has no step inside one water (FIX at 8197 River,
the flume, 2026-10-21: "the water spikes are still there"), on a made-up sheet."""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

import numpy as np  # noqa: E402

from bake.verification import world_rules  # noqa: E402
from bake.water import water_spikes  # noqa: E402
from bake.water.water_verdict import SheetModel  # noqa: E402

REACHES = [{"id": 1, "level": 10.0}, {"id": 2, "level": 10.0}, {"id": 3, "level": 4.0}]
OVER = water_spikes.SPIKE_LEAST + 0.5


class ShippedSheet(unittest.TestCase):
    def spikes(self, sheet, reach, steps=()):
        rows = [[y, 0, len(line)] for y, line in enumerate(reach)]
        runs = [[y, x, 1, reach[y][x]] for y, _x, wide in rows for x in range(wide) if reach[y][x]]
        heights = np.array([sheet[y][x] for y, x, _wide, _reach in runs], np.float16)
        return world_rules.sheet_spikes(np.array(runs, np.int32), heights, SheetModel({"reaches": REACHES, "steps": list(steps)}), 8)

    def test_a_level_sheet_has_none(self):
        self.assertEqual(self.spikes([[10, 10, 10], [10, 10, 10]], [[1, 1, 1], [1, 1, 1]]), [])

    def test_a_point_over_the_water_beside_it_each_way(self):
        for y, x in ((0, 1), (1, 1), (1, 2), (0, 0)):
            sheet = [[10.0] * 3 for _ in range(2)]
            sheet[y][x] += OVER
            self.assertEqual(self.spikes(sheet, [[1] * 3] * 2), [(x, y, OVER)])

    def test_a_dry_point_and_a_fall_part_the_water(self):
        fall = {"upper": 1, "lower": 3, "drop": 6.0, "fall": True, "upper_level": 10.0, "lower_level": 4.0}
        self.assertEqual(self.spikes([[10, 0, 10 + OVER]], [[1, 0, 1]]), [])
        self.assertEqual(self.spikes([[10, 10 + OVER]], [[1, -1]]), [], "the shore ring is no water")
        self.assertEqual(self.spikes([[10, 4]], [[1, 3]]), [], "two waters that never run together")
        self.assertEqual(self.spikes([[10, 4]], [[1, 3]], [fall]), [])


if __name__ == "__main__":
    unittest.main()
