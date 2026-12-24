from __future__ import annotations

import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import city_stone, part_mesh, south_gate

ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / "assets" / "house_parts" / "tharbad"
MOST = {"south-gatehouse": 7500, "south-gate-leaf-left": 1500, "south-gate-leaf-right": 1500}


class SouthGate(unittest.TestCase):
    def test_every_part_is_the_file_its_script_makes(self):
        for name, make in south_gate.PARTS.items():
            made, order = make(name).arrays()
            held = np.concatenate([each["vertices"] for each in part_mesh.read(FOLDER / f"{name}.glb")])
            self.assertEqual(held.shape, made[:, :3].shape, name)
            self.assertTrue(np.allclose(held, made[:, :3], atol=1e-4), name)
            self.assertLessEqual(len(order), MOST[name], name)
            self.assertGreater(len(order), 200, f"{name} has triangles enough for the engine to cut levels of detail")

    def test_the_passage_is_wider_than_the_road_and_the_towers_are_higher_than_the_ring(self):
        low, high = part_mesh.bounds(part_mesh.read(FOLDER / "south-gatehouse.glb"))
        self.assertGreaterEqual(2 * south_gate.HALF, 3.9)
        self.assertGreaterEqual(south_gate.CROWN, 5.5)
        self.assertGreaterEqual(south_gate.OUTERX - south_gate.INNER, 5.0)
        self.assertGreater(float(high[1]), city_stone.WALL_HIGH + 4.0)
        self.assertLessEqual(float(low[1]), -0.3)

    def test_the_gatehouse_is_deep_and_stands_proud_of_the_wall(self):
        self.assertGreaterEqual(south_gate.FAR - south_gate.NEAR, 6.5)
        self.assertLessEqual(south_gate.NEAR, -city_stone.WALL_HALF - 0.9)
        self.assertGreaterEqual(south_gate.FAR, city_stone.WALL_HALF + 4.0)
        self.assertGreaterEqual(south_gate.OUTERX, south_gate.HALF + 5.0)

    def test_the_leaves_swing_inside_the_jambs_below_the_vault(self):
        for name, hand in (("south-gate-leaf-left", -1), ("south-gate-leaf-right", 1)):
            low, high = part_mesh.bounds(part_mesh.read(FOLDER / f"{name}.glb"))
            self.assertLessEqual(float(high[1]), south_gate.SPRING)
            self.assertLessEqual(abs(float(low[0] if hand < 0 else high[0])), south_gate.HALF)
            self.assertLess(float(high[2] - low[2]), 0.4)
            self.assertGreater(float(abs(high[0] - low[0])), south_gate.HALF - 0.1)

    def test_the_gatehouse_fills_the_arch_above_the_leaves(self):
        mesh = part_mesh.read(FOLDER / "south-gatehouse.glb")[0]
        points = mesh["vertices"]
        head = points[(abs(points[:, 2] - south_gate.LEAF_AT) < 0.2) & (points[:, 1] > south_gate.SPRING) & (abs(points[:, 0]) < south_gate.HALF)]
        self.assertGreater(len(head), 100)
        self.assertGreater(float(head[:, 1].max()), south_gate.CROWN - 0.3)


    def test_the_ring_leaves_the_gap_the_passage_has(self):
        import json

        from bake.side_pieces import city_ring

        with open(ROOT / "data" / "house_kit" / "bree_crowns.json", encoding="utf-8") as handle:
            rows = json.load(handle)["gate_models"]
        self.assertLessEqual(set(city_ring.HAND_GATEHOUSE), set(rows))
        for key, gap in city_ring.HAND_GATEHOUSE.items():
            self.assertEqual(gap, rows[key]["leaves"]["ring_gap"])
            self.assertGreaterEqual(gap, 2 * south_gate.HALF)
            self.assertLessEqual(gap, 2 * south_gate.HALF + 0.4)
            model = city_ring.course_gate_model({}, {"key": key}, None)
            self.assertTrue(model["clear"] and "path" not in model and model["width"] == gap)


if __name__ == "__main__":
    unittest.main()
