import json
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import living_bay, part_mesh

ROOT = Path(__file__).resolve().parents[1]
PARTS = ROOT / "assets/house_parts"
BAYS = {"living-wall": "bay-plain", "living-half": "bay-half", "living-corner": "corner"}


def load(name):
    return part_mesh.read(PARTS / "elven" / (name + ".glb"))


class LivingBayTest(unittest.TestCase):
    def test_rebuilds_shipped_meshes(self):
        self.assertEqual(set(living_bay.PARTS), set(BAYS))
        for name in BAYS:
            with self.subTest(name=name):
                self.assertEqual(living_bay.model(name), (PARTS / "elven" / (name + ".glb")).read_bytes())

    def test_shares_elven_sockets_and_cost_limit(self):
        for name, reference in BAYS.items():
            with self.subTest(name=name):
                original = part_mesh.read(PARTS / "rivendell" / (reference + ".glb"))
                mesh = load(name)
                np.testing.assert_allclose(part_mesh.bounds(mesh), part_mesh.bounds(original), atol=1e-5)
                self.assertLessEqual(part_mesh.triangles(mesh), 8000)
                self.assertEqual(part_mesh.open_edges(mesh), 0)
                self.assertEqual(part_mesh.turned_away(mesh), 0)
                for surface in mesh:
                    a, b, c = surface["vertices"][surface["triangles"]].transpose(1, 0, 2)
                    self.assertTrue((np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-7).all())

    def test_mixed_width_runs_have_identical_end_profiles(self):
        profiles = []
        for name in ("living-half", "living-wall"):
            points = load(name)[0]["vertices"]
            for x in (points[:, 0].min(), points[:, 0].max()):
                profile = np.unique(points[points[:, 0] == x, 1:], axis=0)
                profiles.append(profile)
        for profile in profiles[1:]:
            np.testing.assert_allclose(profile, profiles[0], atol=1e-5)

    def test_grain_and_foliage_reach_each_exposed_side(self):
        table = json.loads((ROOT / "data/house_kit/materials.json").read_text())
        for name in BAYS:
            with self.subTest(name=name):
                mesh = load(name)
                surface, = mesh
                finish = table["pieces"][surface["surface"]]["base"]["material"]
                self.assertIn("wood", table["materials"][finish]["layer"])
                points, colours = surface["vertices"], surface["tones"]
                centre = np.mean(part_mesh.bounds(mesh), axis=0)
                for axis in ((0, 2) if name == "living-corner" else (2,)):
                    for sign in (-1, 1):
                        side = (points[:, axis] - centre[axis]) * sign > 0
                        front = side & (surface["normals"][:, axis] * sign > 0.6)
                        self.assertTrue((front & (points[:, 1] > centre[1]) & (colours[:, 1] > colours[:, 0])).any())
                        bark = points[front & (points[:, 1] < centre[1]) & (colours[:, 0] > colours[:, 1])]
                        self.assertGreater(np.ptp(bark[:, axis]), 0.05)
