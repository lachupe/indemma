import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1] / "assets" / "house_parts"


class RockParts(unittest.TestCase):
    def piece(self, key, low, high):
        mesh = part_mesh.read(ROOT / (key + ".glb"))
        np.testing.assert_allclose(part_mesh.bounds(mesh), (low, high), atol=0.002)
        self.assertEqual(0, part_mesh.open_edges(mesh), key)
        self.assertEqual(0, part_mesh.turned_away(mesh), key)
        self.assertEqual(["stone"], [surface["surface"] for surface in mesh])
        points = mesh[0]["vertices"][mesh[0]["triangles"]]
        a, b, c = points.transpose(1, 0, 2)
        self.assertGreater(np.sum(np.cross(a, b) * c), 0, key)
        return points

    def test_floor_fittings_stand_on_ground_and_within_their_patch(self):
        for folder in ("rock", "hewn"):
            self.piece(folder + "/rubble", (-2, 0, -2), (2, 0.1, 2))
            self.piece(folder + "/shelf", (-2, 0, -2), (2, 3, 2))
        self.piece("rock/pillar", (-1.32, 0, -1.4), (1.32, 4.35, 1.4))
        self.piece("hewn/pillar", (-0.895, 0, -0.895), (0.895, 4.23, 0.895))

    def test_overhang_keeps_the_cave_mouth_open(self):
        self.piece("rock/overhang", (-2, 3.25, -1.027), (2, 4.05, 1.027))

    def test_portal_flight_rises_towards_the_lip(self):
        points = self.piece("hewn/stairs", (-2, 0, -6), (2, 8.6, 2))
        a, b, c = points.transpose(1, 0, 2)
        flat = points[(np.ptp(points[:, :, 1], axis=1) < 0.001) & (np.cross(b - a, c - a)[:, 1] > 0)]
        heights = np.unique(flat[:, 0, 1])
        centres = [flat[flat[:, 0, 1] == y, :, 2].mean() for y in heights]
        self.assertTrue(np.all(np.diff(centres) > 0))
        self.assertLessEqual(np.diff(np.r_[0, heights]).max() * 0.5, 0.2)
        self.assertAlmostEqual(float(heights[-1]), 8.6, places=4)
