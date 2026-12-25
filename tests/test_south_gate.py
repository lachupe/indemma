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


    def test_the_one_row_states_the_passage_and_the_gap(self):
        import json

        from bake.inputs import hand_gatehouse

        rows = hand_gatehouse.read()
        self.assertEqual(rows[south_gate.KEY]["passage_half"], south_gate.HALF)
        with open(ROOT / "data" / "house_kit" / "bree_crowns.json", encoding="utf-8") as handle:
            model = json.load(handle)["gate_models"][south_gate.KEY]
        self.assertEqual(model["leaves"]["half"], south_gate.HALF)
        self.assertNotIn("ring_gap", model["leaves"])
        self.assertGreaterEqual(hand_gatehouse.gap_of(south_gate.KEY, rows), 2 * south_gate.HALF)
        self.assertLess(south_gate.INNER + 0.5, south_gate.OUTERX)

    def covered(self, axis, value, point):
        mesh = part_mesh.read(FOLDER / "south-gatehouse.glb")[0]
        corners = mesh["vertices"][mesh["triangles"]]
        flat = [i for i in range(3) if i != axis]
        for tri in corners[np.all(abs(corners[:, :, axis] - value) < 1e-3, axis=1)]:
            a, b, c = (tri[k][flat] for k in range(3))
            area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(area) < 1e-9:
                continue
            u = ((point[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (point[1] - a[1])) / area
            v = ((b[0] - a[0]) * (point[1] - a[1]) - (point[0] - a[0]) * (b[1] - a[1])) / area
            if u >= -1e-6 and v >= -1e-6 and u + v <= 1 + 1e-6:
                return True
        return False

    def test_the_battered_foot_has_its_cheeks_closed(self):
        far, outer = south_gate.FAR + south_gate.FLARE, south_gate.OUTERX
        low, top = south_gate.SKIRT, south_gate.FOOTTOP
        for s in (-1, 1):
            third = (south_gate.FAR + far + south_gate.FAR) / 3
            self.assertTrue(self.covered(0, s * south_gate.INNER, ((low + low + top) / 3, third)), "passage end of the foot")
            self.assertTrue(self.covered(2, south_gate.NEAR, (s * (outer + (south_gate.FLARE / 3)), (low + low + top) / 3)), "outer end of the foot")

    def test_the_leaves_are_closed_bodies(self):
        for name in ("south-gate-leaf-left", "south-gate-leaf-right"):
            surfaces = part_mesh.read(FOLDER / f"{name}.glb")
            self.assertEqual((part_mesh.open_edges(surfaces), part_mesh.turned_away(surfaces)), (0, 0), name)


if __name__ == "__main__":
    unittest.main()
