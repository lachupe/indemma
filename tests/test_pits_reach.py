"""pits.judged(): a plate whose words state a drop justifies a hollow within its reach. fill() keeps 1.0 cell (baked bytes unchanged);
--verify reads 1.0625, so a stand middle moved 1/16 cell off its cell (room 173 and plate 643, 2026-10-30) is still credited.

    python3 -m unittest tests.test_pits_reach
"""
from __future__ import annotations

import math
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from bake.land import pits


class PitsReachTest(unittest.TestCase):
    def setUp(self):
        # the hollow at (47, -50.75); room 173 stands 0.75 away without a statement; 643 states a drop on its west, 1.017 cells away
        self.found = [(47.0, -50.75, 4.7)]
        self.plates = {"173": {"c": [47.0, -50.0]}, "643": {"c": [48.0, -50.9375]}}
        self.facts = [{"room": "643", "side": "w", "way": "down", "height": 4.6}]
        self.assertAlmostEqual(math.hypot(1.0, 0.1875), 1.017, places=3)

    def test_fill_reach_unchanged(self):
        row = pits.judged(self.found, [], self.plates, self.facts)[0]
        self.assertFalse(row["justified"])
        self.assertEqual(row["rooms"], ["173"])
        self.assertEqual(pits.NEAR_REACH, 1.0)

    def test_verify_reach_credits_the_stating_plate(self):
        row = pits.judged(self.found, [], self.plates, self.facts, pits.VERIFY_REACH)[0]
        self.assertTrue(row["justified"])
        self.assertIn("643", row["why"])

    def test_verify_reach_still_refuses_a_far_plate(self):
        self.plates["643"]["c"] = [48.2, -50.9375]
        row = pits.judged(self.found, [], self.plates, self.facts, pits.VERIFY_REACH)[0]
        self.assertFalse(row["justified"])

    def test_a_gorge_bed_under_its_deck_is_said(self):
        """FEAT.227: a memberless gorge body's bed lies under its deck, a plate the pits leave out; the hollow there is the gorge."""
        row = pits.judged(self.found, [], {"173": self.plates["173"]}, (), pits.VERIFY_REACH, gorges=[("9", 47.0, -51.0)])[0]
        self.assertTrue(row["justified"])
        self.assertIn("9", row["why"])
        far = pits.judged(self.found, [], {"173": self.plates["173"]}, (), pits.VERIFY_REACH, gorges=[("9", 50.0, -51.0)])[0]
        self.assertFalse(far["justified"])


if __name__ == "__main__":
    unittest.main()


class BasinTest(unittest.TestCase):
    """FIX.550: the words justify a hollow's basin, not one lattice point of it (High Ledge 8604 north: 448.50 said at 0.90 cells from the room,
    449.00 unsaid at 1.25, one basin; any land change nearby flipped which point was the deepest)."""

    BOX = {"west": 440, "north": -35}

    def land(self, ridge=False):
        import numpy as np
        fine = np.full((120, 160), 10.0)
        for j in range(120):
            for i in range(160):
                x, y = self.BOX["west"] - 0.5 + (i + 0.5) / 8.0, self.BOX["north"] + 0.5 - (j + 0.5) / 8.0
                d = math.hypot(x - 448.75, y + 41.25)
                if d < 0.7:
                    fine[j, i] = 10.0 - 5.0 * (1.0 - d / 0.7)
                if ridge and abs(x - 448.75) < 0.1 and d < 0.7:
                    fine[j, i] = 20.0
        return fine

    def rows(self):
        return [{"kind": "hollow", "x": 448.5, "y": -41.25, "depth": 4.8, "rooms": ["8604"], "justified": True,
                 "why": "8604's words state a wall or a drop on its north side"},
                {"kind": "hollow", "x": 449.0, "y": -41.25, "depth": 4.8, "rooms": [], "justified": False, "why": "unsaid"}]

    def test_one_basin_across_the_reach_is_said_whole(self):
        rows = pits.basins(self.rows(), self.land(), self.BOX)
        self.assertTrue(rows[1]["justified"])
        self.assertIn("8604", rows[1]["why"])

    def test_two_basins_apart_stay_apart(self):
        rows = pits.basins(self.rows(), self.land(ridge=True), self.BOX)
        self.assertFalse(rows[1]["justified"])

    def test_a_far_hollow_is_no_part_of_the_basin(self):
        rows = self.rows()
        rows[1]["x"] = 448.5 + pits.PIT_REACH + 0.25
        self.assertFalse(pits.basins(rows, self.land(), self.BOX)[1]["justified"])


class PitsVectorizedParityTest(unittest.TestCase):
    def test_hollows_and_ringed_match_plain_reference(self):
        import numpy as np
        box = {"west": 0, "east": 7, "south": 0, "north": 7}
        fine = np.full((64, 64), 20.0, np.float16)
        fine[28:36, 28:36] = np.float16(5.0)
        fine[12:16, 12:16] = np.float16(10.0)
        cells = {(3, 3), (4, 3), (1, 5)}
        steps = int(round(1.0 / pits.LATTICE))
        pts_ref = sorted({(x + dx / steps, y + dy / steps) for x, y in cells
                          for dx in range(-steps, steps + 1) for dy in range(-steps, steps + 1)})
        got_h = pits.hollows(fine, box, cells)
        self.assertTrue(got_h)
        for x, y, depth in got_h:
            self.assertIn((x, y), pts_ref)
            self.assertGreater(depth, pits.PIT_DEPTH)
        plates = {
            "1": {"c": [3.5, 3.5], "f": 5.0, "tilt": [0.05, -0.02], "rim": [3.0] * 8},
            "2": {"c": [4.5, 3.5], "f": 18.0, "tilt": [0.0, 0.0], "rim": [3.0] * pits.BEARINGS},
            "3": {"c": [1.5, 5.5], "f": 10.0, "tilt": [0.0, 0.0], "rim": [2.5] * 12},
        }
        keys = list(plates)
        centres = np.array([plates[k]["c"] for k in keys], np.float64)
        bearings = np.arange(pits.BEARINGS) * 2.0 * math.pi / pits.BEARINGS
        ref_ringed = []
        for n, key in enumerate(keys):
            plate = plates[key]
            d = np.hypot(centres[:, 0] - centres[n, 0], centres[:, 1] - centres[n, 1])
            neighbours = [(((centres[m, 0] - centres[n, 0]) * 16.0, (centres[m, 1] - centres[n, 1]) * 16.0), float(plates[keys[m]]["f"]))
                          for m in np.nonzero((d > 1e-6) & (d <= pits.NEIGHBOUR_REACH))[0]]
            rim = np.asarray(plate["rim"], np.float64)
            radius = np.interp(bearings, np.arange(len(rim) + 1) * (2.0 * math.pi / len(rim)), np.append(rim, rim[0]))
            rise = np.full(pits.BEARINGS, -1e9)
            for extra in pits.RING_OUT:
                east, north = (radius + extra) * np.cos(bearings), (radius + extra) * np.sin(bearings)
                v = pits.sample(fine, box, plate["c"][0] + east / 16.0, plate["c"][1] + north / 16.0, 8)
                rise = np.maximum(rise, v - pits.asked(plate, east, north, neighbours))
            risen = rise > pits.PIT_DEPTH
            if risen.mean() > pits.RING_SHARE:
                ref_ringed.append((key, float(risen.mean()), risen.tolist(), float(rise.max())))
        got_ringed = [(k, s, r.tolist(), w) for k, s, r, w in pits.ringed(fine, box, plates)]
        self.assertEqual(len(got_ringed), len(ref_ringed))
        for g, r in zip(got_ringed, ref_ringed, strict=True):
            self.assertEqual(g[0], r[0])
            self.assertAlmostEqual(g[1], r[1], places=12)
            self.assertEqual(g[2], r[2])
            self.assertAlmostEqual(g[3], r[3], places=10)
