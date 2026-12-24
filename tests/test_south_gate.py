from __future__ import annotations

import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import city_stone, part_mesh, south_gate

FOLDER = Path(__file__).resolve().parents[1] / "assets" / "house_parts" / "tharbad"
MOST = {"south-gatehouse": 7000, "south-gate-leaf-left": 1500, "south-gate-leaf-right": 1500}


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
        self.assertGreaterEqual(2 * south_gate.HALF, 4.2)
        self.assertGreaterEqual(south_gate.CROWN, 5.5)
        self.assertGreaterEqual(south_gate.OUTERX - south_gate.INNER, 5.0)
        self.assertGreater(float(high[1]), city_stone.WALL_HIGH + 4.0)
        self.assertLessEqual(float(low[1]), -0.3)

    def test_the_towers_cover_the_ring_gap_and_stand_clear_of_the_wall_ends(self):
        self.assertGreaterEqual(south_gate.OUTERX, 7.0 / 2 + city_stone.WALL_HALF)
        self.assertLess(south_gate.INNER, 7.0 / 2)
        self.assertLessEqual(south_gate.NEAR, -city_stone.WALL_HALF - 0.9)
        self.assertGreaterEqual(south_gate.FAR, city_stone.WALL_HALF + 4.0)

    def test_the_leaves_close_the_passage_without_reaching_the_jambs(self):
        left = part_mesh.bounds(part_mesh.read(FOLDER / "south-gate-leaf-left.glb"))
        right = part_mesh.bounds(part_mesh.read(FOLDER / "south-gate-leaf-right.glb"))
        self.assertGreater(float(left[0][0]), -south_gate.HALF)
        self.assertLess(float(right[1][0]), south_gate.HALF)
        self.assertLess(float(left[1][0]), 0.05)
        self.assertGreater(float(right[0][0]), -0.05)
        self.assertGreaterEqual(float(left[1][1]), south_gate.CROWN - 0.2)
        self.assertLessEqual(float(right[1][2] - right[0][2]), 0.4)


if __name__ == "__main__":
    unittest.main()
