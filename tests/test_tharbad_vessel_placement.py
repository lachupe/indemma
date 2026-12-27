from __future__ import annotations

import json
import unittest

import numpy as np

from bake.layout_py.overlay_check import patch_error
from bake.props import registry
from tools.house_lab import part_mesh, tharbad_vessel

ROOT = tharbad_vessel.ROOT


class TharbadVesselPlacementTest(unittest.TestCase):
    def test_candidate_uses_the_water_slot_and_retains_clearance(self):
        rules = json.loads((ROOT / "data/props/rules.json").read_text())["kinds"]
        vessel = rules["merchant_vessel"]
        self.assertEqual(vessel["place"], "water")
        self.assertEqual(vessel["max"], 1)
        piece = vessel["pieces"][0]
        points = part_mesh.read(tharbad_vessel.MODEL)[0]["vertices"].astype(float)
        points *= piece["height"] / np.ptp(points[:, 1])
        points[:, 1] += piece["dy"]
        self.assertLess(float(points[:, 1].min()), -0.3)
        self.assertAlmostEqual(piece["dy"], -tharbad_vessel.WATERLINE, places=3)
        self.assertGreater(vessel["footprint"], float(np.abs(points[:, 0]).max()))
        self.assertGreater(vessel["length"] / 2, float(np.abs(points[:, 2]).max()))
        half_cell = 8.0
        way_half = 1.0
        half_length = vessel["length"] / 2
        near = way_half + half_length + 0.2
        far = max(near, half_cell - half_length - 0.2)
        for centre in (-far, -near, near, far):
            for heading in (-1, 1):
                x = centre + heading * points[:, 2]
                z = half_cell + 3.1 + heading * points[:, 0]
                self.assertGreater(float(np.abs(x).min()), way_half + 0.1)
                self.assertLess(float(np.abs(x).max()), half_cell)
                self.assertGreater(float(z.min()), half_cell + 1.5)
                self.assertLess(float(z.max()), 3 * half_cell)

    def test_candidate_is_a_provenance_backed_hand_addition(self):
        reading = json.loads((ROOT / "data/overlays/readings.json").read_text())["rooms"]["mume:525943"]
        self.assertEqual(patch_error(reading), "")
        self.assertEqual(registry.problems(registry.load(), registry.client_kinds()), [])
        entry = next(item for item in reading["add"] if item["prop"] == "merchant_vessel")
        self.assertIn("merchant ships", entry["evidence"])
        self.assertNotIn("at", entry)
        self.assertNotIn("anchor", entry)


if __name__ == "__main__":
    unittest.main()
