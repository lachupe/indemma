import json
import math
import os
import re
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.layout_py import overlay_check  # noqa: E402
from bake.shared import keyed_table  # noqa: E402

KEY_66 = "mume:5313378"
NEIGHBOURS = {
    "71": "mume:5774663",
    "62": "mume:2889573",
    "67": "mume:5562478",
    "119449": "mume:11341479",
}
def _read_body_radius():
    path = os.path.join(ROOT, "src", "runtime", "rooms", "stand_clear.gd")
    with open(path, encoding="utf-8") as handle:
        match = re.search(r"^const BODY:\s*float\s*=\s*([0-9.]+)", handle.read(), re.MULTILINE)
    assert match is not None
    return float(match.group(1))


BODY_RADIUS = _read_body_radius()
EFFECTIVE_INSET = 6.0


def seg_dist(point, a, b):
    ab = b - a
    t = max(0.0, min(1.0, float(np.dot(point - a, ab) / max(np.dot(ab, ab), 1e-12))))
    return float(np.linalg.norm(point - (a + t * ab)))


class ZaramDurinulBasin(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(os.path.join(ROOT, "data", "overlays", "readings.json"), encoding="utf-8") as handle:
            cls.readings = json.load(handle)["rooms"]
        cls.entry = cls.readings[KEY_66]
        cls.basin = cls.entry["floor_basin"]
        cls.layout = keyed_table.load("data/overlays/layout_hand.json")["rooms"]
        cls.dims = tuple(float(v) for v in cls.layout[KEY_66]["size"]["cells"])

    def test_readings_entry_valid_and_invariants_preserved(self):
        self.assertEqual(overlay_check.patch_error(self.entry), "")
        self.assertEqual(self.entry["ceiling_hall"], "h60")
        self.assertEqual(self.entry["ceiling_rise"], 20.0)
        self.assertEqual(self.entry["masonry"], "natural")
        self.assertNotIn("hand", self.entry)
        self.assertEqual(self.dims, (2.0, 2.0))
        for _rid, key in NEIGHBOURS.items():
            self.assertNotIn("floor_basin", self.readings.get(key, {}))

    def test_single_conversion_and_outer_cut_alignment(self):
        at_east, at_north = self.basin["at"]
        self.assertEqual((at_east, at_north), (4.625, -4.625))
        local_cx, local_cz = float(at_east), -float(at_north)
        world_cx, world_cz = local_cx * self.dims[0], local_cz * self.dims[1]
        self.assertEqual((world_cx, world_cz), (9.25, 9.25))
        rx, rz = float(self.basin["radius"][0]), float(self.basin["radius"][1])
        self.assertEqual((rx, rz), (4.0, 4.0))
        rim = float(self.basin["rim"])
        outer_x, outer_z = rx + rim, rz + rim
        self.assertEqual((outer_x, outer_z), (4.5, 4.5))
        local_ox, local_oz = outer_x / self.dims[0], outer_z / self.dims[1]
        x0, z0 = local_cx - local_ox, local_cz - local_oz
        x1, z1 = local_cx + local_ox, local_cz + local_oz
        self.assertEqual((x0, z0, x1, z1), (2.375, 2.375, 6.875, 6.875))
        self.assertGreaterEqual(x0, -8.0)
        self.assertGreaterEqual(z0, -8.0)
        self.assertLessEqual(x1, 8.0)
        self.assertLessEqual(z1, 8.0)
        self.assertLessEqual(self.basin["water"], -0.05)
        self.assertLessEqual(self.basin["depth"], self.basin["water"] - 0.10)
        self.assertLess(self.basin["shelf"], min(rx, rz))

    def test_rejects_invalid_floor_basin_records(self):
        base = dict(self.basin)
        bad_cases = [
            {k: v for k, v in base.items() if k != "evidence"},
            {**base, "extra": 1},
            {**base, "at": [8.1, 0.0]},
            {**base, "at": [0.0]},
            {**base, "radius": [0.0, 4.0]},
            {**base, "radius": [4.0, -1.0]},
            {**base, "rim": 0.0},
            {**base, "shelf": 4.0},
            {**base, "shelf": -0.1},
            {**base, "water": 0.0},
            {**base, "water": -0.04},
            {**base, "depth": -0.35},
            {**base, "evidence": "   "},
            {**base, "at": [True, 0.0]},
            {**base, "at": [0.0, False]},
            {**base, "radius": [True, 4.0]},
            {**base, "radius": [4.0, False]},
            {**base, "rim": True},
            {**base, "shelf": False},
            {**base, "water": False},
            {**base, "depth": True},
            {**base, "at": [float("nan"), 0.0]},
            {**base, "at": [float("inf"), 0.0]},
            {**base, "at": [0.0, float("-inf")]},
            {**base, "radius": [float("nan"), 4.0]},
            {**base, "rim": float("inf")},
            {**base, "shelf": float("nan")},
            {**base, "water": float("-inf")},
            {**base, "depth": float("nan")},
        ]
        for bad in bad_cases:
            self.assertFalse(overlay_check.valid_floor_basin(bad), str(bad))
        self.assertFalse(overlay_check.valid_floor_basin([]))
        self.assertTrue(overlay_check.valid_floor_basin(base))

    def test_35_actual_and_40_hypothetical_routes_keep_body_clearance(self):
        center = np.array([9.25, 9.25])
        water_r = 4.0
        outer_r = 4.5
        inset = EFFECTIVE_INSET
        goals = {
            "N": np.array([0.0, -inset]),
            "S": np.array([0.0, inset]),
            "E": np.array([inset, 0.0]),
            "W": np.array([-inset, 0.0]),
            "C": np.array([0.0, 0.0]),
        }
        arrive = {
            "N": np.array([0.0, -32.0 + inset]),
            "S": np.array([0.0, 32.0 - inset]),
            "E": np.array([32.0 - inset, 0.0]),
            "W": np.array([-32.0 + inset, 0.0]),
        }
        actual_nbrs = {
            "N": [np.array([0.0, -32.0]), np.array([0.0, -32.0 + inset]), np.array([inset, -32.0])],
            "S": [np.array([0.0, 32.0]), np.array([0.0, 32.0 - inset]), np.array([inset, 32.0]), np.array([-inset, 32.0])],
            "E": [np.array([32.0, 0.0]), np.array([32.0 - inset, 0.0]), np.array([32.0, -inset]), np.array([32.0, inset])],
            "W": [np.array([-32.0, 0.0]), np.array([-32.0 + inset, 0.0]), np.array([-32.0, inset]), np.array([-32.0 - inset, 0.0])],
        }
        hypothetical_nbrs = {
            "N": [
                np.array([0.0, -32.0]),
                np.array([0.0, -32.0 + inset]),
                np.array([inset, -32.0]),
                np.array([-inset, -32.0]),
                np.array([0.0, -32.0 - inset]),
            ],
            "S": [
                np.array([0.0, 32.0]),
                np.array([0.0, 32.0 - inset]),
                np.array([inset, 32.0]),
                np.array([-inset, 32.0]),
                np.array([0.0, 32.0 + inset]),
            ],
            "E": [
                np.array([32.0, 0.0]),
                np.array([32.0 - inset, 0.0]),
                np.array([32.0, -inset]),
                np.array([32.0, inset]),
                np.array([32.0 + inset, 0.0]),
            ],
            "W": [
                np.array([-32.0, 0.0]),
                np.array([-32.0 + inset, 0.0]),
                np.array([-32.0, inset]),
                np.array([-32.0 - inset, 0.0]),
                np.array([-32.0, -inset]),
            ],
        }
        actual_segs = [(s, goals[d]) for d, starts in actual_nbrs.items() for s in starts]
        actual_segs += [(g, t) for g in goals.values() for t in arrive.values()]
        hypo_segs = [(s, goals[d]) for d, starts in hypothetical_nbrs.items() for s in starts]
        hypo_segs += [(g, t) for g in goals.values() for t in arrive.values()]
        self.assertEqual(len(actual_segs), 35)
        self.assertEqual(len(hypo_segs), 40)
        self.assertEqual(BODY_RADIUS, 0.30)
        for segs in (actual_segs, hypo_segs):
            nearest = min(seg_dist(center, a, b) for a, b in segs)
            self.assertAlmostEqual(nearest, 5.247, delta=0.002)
            self.assertGreater(nearest - outer_r, 0.74)
            self.assertGreater(nearest - outer_r - BODY_RADIUS, 0.44)
            self.assertGreater(nearest - water_r - BODY_RADIUS, 0.94)
        self.assertAlmostEqual(16.0 - (center[0] + outer_r), 2.25, places=6)
        self.assertAlmostEqual(16.0 - (center[1] + outer_r), 2.25, places=6)
        self.assertAlmostEqual(math.pi * water_r * water_r, 50.265482, delta=1e-4)


if __name__ == "__main__":
    unittest.main()
