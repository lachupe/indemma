from __future__ import annotations

import unittest
from pathlib import Path

import numpy as np

from bake.edges import doorway_openings
from bake.room_rules import wall_kits
from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1]
CAP = 2600
ROCK = "cavekit/gate"


def gates(kit: str) -> list[str]:
    row = wall_kits.row(kit)
    return sorted({wall_kits.kit_file(own) for own in [row["files"]["gate"], *row.get("variants", {}).get("gate", [])]})


def own_gates() -> list[str]:
    return sorted({file for kit in wall_kits.kits() if wall_kits.has_piece(kit, "gate") for file in gates(kit) if file.startswith("house_parts/")})


class DwarvenDoorways(unittest.TestCase):
    def test_a_hall_that_gets_carved_walls_keeps_the_width_of_its_rock_doorways(self):
        rock = doorway_openings.of(ROCK)
        for kit in ("dwarven", "dwarven_ruined"):
            for file in gates(kit):
                opening = doorway_openings.of(file)
                self.assertGreaterEqual(opening["width"], rock["width"], file)
                self.assertGreaterEqual(opening["height"], rock["height"], file)
                self.assertEqual(opening["shape"], rock["shape"], file)

    def test_a_doorway_stands_as_high_as_the_wall_beside_it(self):
        for kit in ("dwarven", "dwarven_ruined"):
            _, wall = part_mesh.bounds(part_mesh.read(ROOT / "assets" / (wall_kits.kit_file(wall_kits.row(kit)["files"]["wall"]) + ".glb")))
            for file in gates(kit):
                low, high = part_mesh.bounds(part_mesh.read(ROOT / "assets" / (file + ".glb")))
                self.assertAlmostEqual(float(high[1]), float(wall[1]), delta=0.02, msg=file)
                self.assertAlmostEqual(float(low[1]), 0.0, delta=0.005, msg=file)
                self.assertTrue(np.allclose(low[[0, 2]], -high[[0, 2]], atol=0.01), file)

    def test_modelled_doorways_are_closed_outward_and_within_their_cap(self):
        self.assertTrue(own_gates())
        for file in own_gates():
            mesh = part_mesh.read(ROOT / "assets" / (file + ".glb"))
            self.assertEqual(part_mesh.open_edges(mesh), 0, file)
            self.assertEqual(part_mesh.turned_away(mesh), 0, file)
            self.assertLessEqual(part_mesh.triangles(mesh), CAP, file)
            for each in mesh:
                self.assertTrue(np.allclose(np.linalg.norm(each["normals"], axis=1), 1.0, atol=1e-3), file)


if __name__ == "__main__":
    unittest.main()
