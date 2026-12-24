from __future__ import annotations

import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import city_stone, part_mesh

FOLDER = Path(__file__).resolve().parents[1] / "assets" / "house_parts" / "tharbad"
SIZES = {"low-wall": (4.0, 1.2, 0.6), "low-wall-short": (1.5, 1.2, 0.6)}
MOST = {"low-wall": 600, "low-wall-short": 300}


class CityStone(unittest.TestCase):
    def test_every_part_is_the_file_its_script_makes(self):
        self.assertEqual({p.stem for p in FOLDER.glob("*.glb")}, set(city_stone.PARTS))
        for name, make in city_stone.PARTS.items():
            made, _ = make(name).arrays()
            held = np.concatenate([each["vertices"] for each in part_mesh.read(FOLDER / f"{name}.glb")])
            self.assertEqual(held.shape, made[:, :3].shape, name)
            self.assertTrue(np.allclose(held, made[:, :3], atol=1e-4), name)

    def test_a_length_has_its_stated_size_and_stands_on_the_middle_of_its_foot(self):
        for name, size in SIZES.items():
            low, high = part_mesh.bounds(part_mesh.read(FOLDER / f"{name}.glb"))
            self.assertTrue(np.allclose(high - low, size, atol=1e-4), name)
            self.assertTrue(np.allclose((low + high)[[0, 2]], 0.0, atol=1e-4), name)
            self.assertAlmostEqual(float(low[1]), 0.0, places=4, msg=name)

    def test_faces_look_out_and_wear_the_scans(self):
        for name in city_stone.PARTS:
            mesh = part_mesh.read(FOLDER / f"{name}.glb")
            self.assertEqual({each["surface"] for each in mesh}, {city_stone.FINISH}, name)
            self.assertEqual(part_mesh.turned_away(mesh), 0, name)
            self.assertLessEqual(part_mesh.triangles(mesh), MOST[name], name)


if __name__ == "__main__":
    unittest.main()
