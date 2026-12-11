"""Checks bake/tools/water_spikes.py, the counts of spikes in the client's water sheet and of banks it stands over (FIX at 8197 River, the
flume, 2026-10-21: "the water spikes are still there"), on the shipped bake (data/world):

  - the sheet (the bake's own, bake/water/water_verdict.py) has no spike in the flume round 8197's stand and none to speak of over the map;
  - with the fine grid there: the census of banks overflowed and beds over runs and reports only rows over its thresholds.

    python3 -m unittest tests.test_water_spikes
"""
# reads: world
import os
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.water import water_spikes as ws  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")
## The flume of 8194-8198 and 8210 (fine points).
FLUME = (6394, 1871, 6453, 1880)


def inside(found):
    return [s for s in found if FLUME[0] <= s[0] <= FLUME[2] and FLUME[1] <= s[1] <= FLUME[3]]


@unittest.skipUnless(os.path.exists(os.path.join(WORLD, "water.bin")) and os.path.exists(os.path.join(WORLD, "surface.json")),
                     "no shipped water bake")
class ShippedBake(unittest.TestCase):
    def test_flume(self):
        after, _ = ws.spikes(WORLD, FLUME)
        self.assertEqual(inside(after), [], "spikes in the flume: %s" % inside(after)[:5])

    def test_map(self):
        after, _ = ws.spikes(WORLD)
        self.assertLessEqual(len(after), 5, "spikes over the map: %s" % [s[:3] for s in after[:10]])

    def test_banks(self):
        # A flat fine grid as a fixture (the shipped height_fine.bin comes from the store and is not always there), round the
        # flume: a census, not a threshold (the water rules of bake/water/water_verdict.py hold the banks): every row is what it says it is
        land = np.zeros((FLUME[3] + ws.MARGIN + 1, FLUME[2] + ws.MARGIN + 1), np.float32)
        _, after = ws.spikes(WORLD, FLUME, land=land)
        self.assertTrue(all(row[2] >= ws.BED_OVER for row in after["_beds_over"]))
        self.assertTrue(all(row[2] >= ws.OVER_LEAST for row in after["_overflow"]))

if __name__ == "__main__":
    unittest.main()
