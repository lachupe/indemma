from __future__ import annotations

import unittest
from pathlib import Path

import numpy as np

from tools import doorway_openings
from tools.house_lab import dwarven_parts, part_mesh

FOLDER = Path(__file__).resolve().parents[1] / "assets" / "house_parts" / "dwarven"


def path(name):
    return FOLDER / (name + ".glb")


class DwarvenParts(unittest.TestCase):
    def test_closed_stone_with_flat_faces(self):
        for name in dwarven_parts.PARTS:
            with self.subTest(name=name):
                mesh = part_mesh.read(path(name))
                self.assertEqual([s["surface"] for s in mesh], ["dwarven_stone"])
                self.assertLessEqual(part_mesh.triangles(mesh), 600)
                self.assertEqual(part_mesh.open_edges(mesh), 0)
                self.assertEqual(part_mesh.turned_away(mesh), 0)
                np.testing.assert_allclose(np.linalg.norm(mesh[0]["normals"], axis=1), 1, atol=1e-5)
                a, b, c = doorway_openings.triangles(path(name)).transpose(1, 0, 2)
                self.assertGreater(np.linalg.norm(np.cross(b - a, c - a), axis=1).min(), 1e-6)
                self.assertGreater(np.sum(a * np.cross(b, c)), 0)

    def test_full_and_half_bays_close_the_span(self):
        for name in dwarven_parts.PARTS:
            if "wall" not in name:
                continue
            with self.subTest(name=name):
                half = 1 if name.endswith(("-half", "-half-course")) else 2
                height = 4.401 if name == "cave-wall-detail" else 4.05 if name.startswith("cave") else 4.15
                lo, hi = part_mesh.bounds(part_mesh.read(path(name)))
                np.testing.assert_allclose([lo[:2], hi[:2]], [[-half, 0], [half, height]])
                self.assertLessEqual(hi[2], 0)
                xs = np.linspace(-half + 0.001, half - 0.001, 50)
                ys = np.linspace(0.001, height - 0.001, 52)
                self.assertTrue(doorway_openings.covered(doorway_openings.triangles(path(name)), xs, ys).all())

    def test_pillar_tier_rings_meet_without_a_ledge(self):
        def joint(name, y):
            p = part_mesh.read(path("pillar-" + name))[0]["vertices"]
            return np.unique(p[np.isclose(p[:, 1], y)][:, [0, 2]], axis=0)

        np.testing.assert_allclose(joint("foot", 2.99), joint("shaft", 0))
        np.testing.assert_allclose(joint("shaft", 0.555), joint("head", 0))
        np.testing.assert_allclose(part_mesh.bounds(part_mesh.read(path("pillar"))), [[-0.9, 0, -0.9], [0.9, 4.23, 0.9]])

    def test_openings_and_symmetric_throats(self):
        for name, width, height, depth in (
            ("gate", 1.5, 3.05, 0.9), ("gate-ruined", 1.45, 3, 0.8), ("gate-hewn", 2.7, 3.4, 1.1),
            ("gate-cave", 2.7, 3.4, 1.1), ("gate-cave-rock", 2, 3.65, 1.85),
        ):
            with self.subTest(name=name):
                self.assertEqual(doorway_openings.measure(path(name)), dict(width=width, height=height, depth=depth, shape="arch"))

    def test_great_gate_leaves_close_up_to_the_stepped_jambs(self):
        leaf = path("great-gate-leaf")
        self.assertEqual(doorway_openings.leaf(leaf), dict(width=1.4, height=3.45, depth=0.3, shape="square"))
        xs, ys = np.arange(0.005, 1.4, 0.01), np.arange(0.005, 3.45, 0.01)
        frame = doorway_openings.covered(doorway_openings.triangles(path("gate-wide")), xs, ys)
        metal = doorway_openings.covered(doorway_openings.triangles(leaf), xs - 0.7, ys)
        self.assertTrue((frame | metal).all())
        self.assertLessEqual((frame & metal).sum(axis=1).max(), 6)
        made = dwarven_parts.R.Part("great-gate-leaf")
        dwarven_parts.great_leaf(made)
        vertices = np.asarray(made.rows)
        outside = vertices[(vertices[:, 2] > 0) & (vertices[:, 5] > 0.99)]
        self.assertGreater(len(outside), 0)
        np.testing.assert_allclose(outside[:, 10], dwarven_parts.STONE)
        np.testing.assert_allclose(vertices[vertices[:, 2] > 0, 2], 0.1)
        self.assertEqual(leaf.read_bytes(), dwarven_parts.model("great-gate-leaf"))

    def test_square_leaves_clear_the_corbelled_heads(self):
        for name in ("door-leaf", "door-leaf-iron"):
            self.assertEqual(doorway_openings.leaf(path(name)), dict(width=1.38, height=2.69, depth=0.25, shape="square"))
        for name in ("gate", "gate-ruined"):
            xs, ys = np.linspace(-0.69, 0.69, 40), np.linspace(0, 2.69, 100)
            self.assertFalse(doorway_openings.covered(doorway_openings.triangles(path(name)), xs, ys).any())
