from __future__ import annotations

import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import city_stone, city_towers, part_mesh

FOLDER = Path(__file__).resolve().parents[1] / "assets" / "house_parts" / "tharbad"
PARTS = {**city_stone.PARTS, **city_towers.PARTS}
SIZES = {"city-wall-a": (4.0, 6.0, 1.4), "city-wall-b": (4.0, 6.0, 1.4), "low-wall": (4.0, 1.2, 0.6), "low-wall-short": (1.5, 1.2, 0.6)}
INNER_FACE = ((-2.0, -0.35, -1.6), (2.0, 4.1, 0.0))
MOST = {"gate-tower": 10000, "gate-tower-front": 2100, "gate-tower-back": 2100, "gate-tower-right": 900, "gate-tower-left": 900, "gate-tower-floor": 8,
        "corner-tower": 2600, "city-wall-a": 700, "city-wall-b": 700, "inner-face-a": 320, "inner-face-b": 320, "low-wall": 600, "low-wall-short": 300}


class CityStone(unittest.TestCase):
    def test_every_part_is_the_file_its_script_makes(self):
        self.assertLessEqual(set(PARTS), {p.stem for p in FOLDER.glob("*.glb")})
        for name, make in PARTS.items():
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

    def test_an_inner_face_stands_behind_its_front(self):
        for name in ("inner-face-a", "inner-face-b"):
            bounds = part_mesh.bounds(part_mesh.read(FOLDER / f"{name}.glb"))
            self.assertTrue(np.allclose(bounds, INNER_FACE, atol=0.02), f"{name}: {bounds}")

    def test_the_back_of_a_wall_is_one_straight_face(self):
        for name in ("city-wall-a", "city-wall-b"):
            mesh = part_mesh.read(FOLDER / f"{name}.glb")[0]
            corners = mesh["vertices"][mesh["triangles"]]
            across = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
            across /= np.linalg.norm(across, axis=1)[:, None] + 1e-12
            middle = corners.mean(axis=1)
            back = (across[:, 2] < -0.999) & (middle[:, 2] < -0.5) & (middle[:, 1] > 0.1) & (middle[:, 1] < city_stone.BAND)
            self.assertGreater(int(back.sum()), 30, name)
            depth = corners[back][:, :, 2]
            self.assertLess(float(depth.max() - depth.min()), 0.05, name)
            turned = mesh["normals"][mesh["triangles"][back].ravel()]
            self.assertLess(float(turned[:, 2].max()), -0.99, name)

    def test_the_walk_over_a_and_b_is_level_from_end_to_end(self):
        reach = {}
        for name in ("city-wall-a", "city-wall-b"):
            mesh = part_mesh.read(FOLDER / f"{name}.glb")[0]
            corners = mesh["vertices"][mesh["triangles"]]
            across = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
            across /= np.linalg.norm(across, axis=1)[:, None] + 1e-12
            level = (across[:, 1] > 0.999) & np.all(abs(corners[:, :, 1] - city_stone.WALK) < 1e-3, axis=1)
            self.assertGreater(int(level.sum()), 0, name)
            reach[name] = (corners[level][:, :, 0].min(), corners[level][:, :, 0].max(), corners[level][:, :, 2].min(), corners[level][:, :, 2].max())
            self.assertAlmostEqual(reach[name][0], -city_stone.WALL_LONG / 2, places=3, msg=name)
            self.assertAlmostEqual(reach[name][1], city_stone.WALL_LONG / 2, places=3, msg=name)
        self.assertTrue(np.allclose(reach["city-wall-a"], reach["city-wall-b"], atol=1e-4))

    def test_the_towers_keep_the_size_of_the_models_they_replace(self):
        for name, size in {"gate-tower": (30.83, 17.5, 23.94), "corner-tower": (9.912, 9.0, 6.826)}.items():
            low, high = part_mesh.bounds(part_mesh.read(FOLDER / f"{name}.glb"))
            self.assertTrue(np.allclose(high - low, size, atol=0.03), name)

    def test_the_gates_passage_is_clear(self):
        for name in ("gate-tower", *city_towers.OPEN_PARTS):
            mesh = part_mesh.read(FOLDER / f"{name}.glb")[0]
            middle = mesh["vertices"][mesh["triangles"]].mean(axis=1)
            inside = (abs(middle[:, 0]) < 3.1) & (middle[:, 1] > 0.35) & (middle[:, 1] < 7.0) & (abs(middle[:, 2]) < 11.0)
            self.assertEqual(int(inside.sum()), 0, name)

    def test_the_open_gate_is_a_small_structure_with_nothing_over_its_cut(self):
        meshes = [part_mesh.read(FOLDER / f"{name}.glb") for name in city_towers.OPEN_PARTS]
        self.assertLessEqual(sum(part_mesh.triangles(mesh) for mesh in meshes), 6000)
        for mesh in meshes:
            self.assertLessEqual(part_mesh.bounds(mesh)[1][1], city_towers.CUT + city_towers.COPING + 1e-3)

    def test_faces_look_out_and_wear_the_scans(self):
        for name in PARTS:
            mesh = part_mesh.read(FOLDER / f"{name}.glb")
            self.assertEqual({each["surface"] for each in mesh}, {city_stone.FINISH}, name)
            self.assertEqual(part_mesh.turned_away(mesh), 0, name)
            self.assertLessEqual(part_mesh.triangles(mesh), MOST[name], name)


if __name__ == "__main__":
    unittest.main()
