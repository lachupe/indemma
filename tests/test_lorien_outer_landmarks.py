from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

import numpy as np

from bake.layout_py import overlay_check  # noqa: E402
from tests.test_lorien_guard_walls import _room_keys  # noqa: E402
from tools.house_lab import lorien_parts, part_mesh  # noqa: E402


class LorienOuterLandmarksTest(unittest.TestCase):
    def test_111169_tarp_shelter_data_binding_grounded_and_clears_rope_ladder(self):
        keys = _room_keys({"111169"})
        aloft = json.loads((ROOT / "data/props/aloft_tree.json").read_text(encoding="utf-8"))
        self.assertIn("the Lorien Surroundings", aloft["kept_areas"])
        stand_row = aloft["kept_stands"].get(keys["111169"])
        self.assertEqual(stand_row, {"piece": "flet-tarp-shelter", "walkable": True})
        stand = stand_row["piece"]
        flets = json.loads((ROOT / "data/house_kit/mallorn_frames.json").read_text(encoding="utf-8"))["flets"]
        self.assertNotIn("111169", flets)

        path = ROOT / "assets/house_parts/lorien" / f"{stand}.glb"
        self.assertIn(stand, lorien_parts.PARTS)
        self.assertTrue(path.is_file(), path)
        parts = part_mesh.read(path)
        low, high = part_mesh.bounds(parts)
        verts = np.concatenate([p["vertices"] for p in parts])
        self.assertLessEqual(float(np.max(np.abs(verts[:, 0]) + np.abs(verts[:, 2]))), 12.8)
        self.assertAlmostEqual(low[1], 0.0, places=2)
        self.assertGreater(low[0], -0.2)
        self.assertLess(high[0], 6.5)
        self.assertGreater(low[2], -6.5)
        self.assertLess(high[2], 5.5)
        self.assertGreater(high[1], 3.0)
        trunk_dist = float(np.min(np.hypot(verts[:, 0] + 2.2, verts[:, 2] + 2.2)))
        self.assertGreater(trunk_dist, 1.8)

        overlaps_ladder = not (high[0] < -7.95 or low[0] > -6.45 or high[2] < -7.9 or low[2] > -6.1)
        self.assertFalse(overlaps_ladder, (low, high))

    def test_21932_thatched_workshop_interior_props_clear_south_door(self):
        keys = _room_keys({"21932"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        entry = readings[keys["21932"]]
        hand = entry.get("hand", [])
        pieces = {p for h in hand for p in h.get("pieces", [])}
        self.assertTrue({"m3_dwarven_forge", "single_workbench_rustic", "rustic_logs_crossed", "east_temple_dark_curtain"} <= pieces, pieces)
        for item in hand:
            self.assertEqual(overlay_check.exact_hand_error(item), "", item)
            x, y = item["at"]
            self.assertLessEqual(abs(x), 2.6, item)
            self.assertLessEqual(abs(y), 2.6, item)
            blocks_south_door = abs(x) < 1.2 and y < -2.2
            self.assertFalse(blocks_south_door, item)


if __name__ == "__main__":
    unittest.main()
