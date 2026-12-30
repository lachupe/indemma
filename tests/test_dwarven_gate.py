from __future__ import annotations

import unittest
from pathlib import Path

import numpy as np

from bake.edges import doorway_openings as measured
from bake.edges import way_opening
from bake.room_rules import wall_kits
from bake.side_pieces import side_kits
from tools import doorway_openings
from tools.house_lab import dwarven_gate, part_mesh

FOLDER = Path(__file__).resolve().parents[1] / "assets" / "house_parts" / "dwarven"
PARTS_HELD = "house_parts/dwarven/"
CAPS = {"great-gate": 10000, "great-gate-leaf": 1000}


def path(name):
    return FOLDER / (name + ".glb")


class DwarvenGreatGate(unittest.TestCase):
    def test_closed_flat_faced_stone_within_its_cap(self):
        for name in dwarven_gate.PARTS:
            with self.subTest(name=name):
                mesh = part_mesh.read(path(name))
                self.assertEqual([s["surface"] for s in mesh], ["dwarven_stone"])
                self.assertLessEqual(part_mesh.triangles(mesh), CAPS[name])
                self.assertEqual(part_mesh.open_edges(mesh), 0)
                self.assertEqual(part_mesh.turned_away(mesh), 0)
                np.testing.assert_allclose(np.linalg.norm(mesh[0]["normals"], axis=1), 1, atol=1e-5)
                a, b, c = doorway_openings.triangles(path(name)).transpose(1, 0, 2)
                self.assertGreater(np.linalg.norm(np.cross(b - a, c - a), axis=1).min(), 1e-6)
                self.assertGreater(np.sum(a * np.cross(b, c)), 0)

    def test_the_script_makes_the_same_files(self):
        for name in dwarven_gate.PARTS:
            with self.subTest(name=name):
                self.assertEqual(path(name).read_bytes(), dwarven_gate.model(name))

    def test_the_boxes(self):
        for name, box in (("great-gate", [[-3.5, 0, -0.5], [3.5, 11.2, 0.15]]), ("great-gate-leaf", [[-0.9, 0, -0.15], [0.9, 4.0, 0.15]])):
            with self.subTest(name=name):
                np.testing.assert_allclose(part_mesh.bounds(part_mesh.read(path(name))), box, atol=1e-6)

    def test_the_way_through_is_no_narrower_than_the_wide_gate_and_a_pair_fits_it(self):
        opening = doorway_openings.measure(path("great-gate"))
        old = doorway_openings.measure(path("gate-wide"))
        self.assertGreaterEqual(opening["width"], old["width"])
        self.assertGreaterEqual(opening["height"], old["height"])
        leaf = doorway_openings.leaf(path("great-gate-leaf"))
        self.assertEqual(measured.document()["openings"][PARTS_HELD + "great-gate"], opening)
        self.assertEqual(measured.leaves()[PARTS_HELD + "great-gate-leaf"], leaf)
        self.assertTrue(way_opening.model_fits(PARTS_HELD + "great-gate-leaf", True, True, opening))
        self.assertEqual((2 * leaf["width"], leaf["height"]), (opening["width"], opening["height"]))
        self.assertIsNone(doorway_openings.floor(str(path("great-gate"))))

    def test_the_shut_pair_and_the_frame_leave_no_hole_and_nothing_stands_in_the_swing(self):
        frame = doorway_openings.triangles(path("great-gate"))
        leaf = doorway_openings.triangles(path("great-gate-leaf"))
        xs, ys = np.arange(-2.195, 2.2, 0.01), np.arange(0.025, 4.6, 0.01)
        covered = doorway_openings.covered(frame, xs, ys)
        for hand in (1, -1):
            shut = (leaf + np.array([0.9, 0, 0])) * np.array([hand, 1, 1])
            covered = covered | doorway_openings.covered(shut, xs, ys)
        self.assertTrue(covered.all())
        inside = doorway_openings.covered(frame, np.arange(-1.495, 1.5, 0.01), np.arange(0.025, 4.0, 0.01))
        self.assertFalse(inside.any())
        jambs = doorway_openings.covered(frame, np.arange(-1.795, 1.8, 0.01), np.arange(0.025, 3.4, 0.01))
        self.assertFalse(jambs.any())

    def test_the_walkway_face_of_the_shut_pair_is_one_smooth_plane_of_stone(self):
        made = dwarven_gate.part("great-gate-leaf")
        rows, order = made.arrays()
        corners = rows[order]
        front = corners[np.all(np.abs(corners[:, :, 2] - 0.15) < 1e-6, axis=1)]
        self.assertTrue(np.all(front[:, :, 2] <= 0.15 + 1e-6))
        np.testing.assert_allclose(front[:, :, 10], dwarven_gate.STONE)
        self.assertEqual(len({tuple(np.round(tone, 4)) for tone in front[:, :, 6:9].reshape(-1, 3)}), 1)
        flat = np.cross(front[:, 1, :3] - front[:, 0, :3], front[:, 2, :3] - front[:, 0, :3])
        leaf = part_mesh.bounds(part_mesh.read(path("great-gate-leaf")))
        width, height = leaf[1][0] - leaf[0][0], leaf[1][1]
        stepped = sum((top - low) * (half - dwarven_gate.HALF) for (low, _), (top, half) in zip(
            [(0.0, 0.0), *dwarven_gate.STEPS], dwarven_gate.STEPS, strict=False))
        self.assertAlmostEqual(float(np.linalg.norm(flat, axis=1).sum() / 2), float(width * height + stepped), places=4)

    def test_the_way_of_the_great_gate_takes_both_and_the_frame_is_not_squeezed(self):
        kit = wall_kits.row("dwarven_great_gate")
        self.assertEqual(kit["files"]["gate"], "../" + PARTS_HELD + "great-gate")
        leaf = wall_kits.leaf_of("dwarven_hall", "great doors of wrought iron")
        self.assertEqual(leaf, wall_kits.leaf_of("dwarven_great_gate"))
        np.testing.assert_allclose(leaf["size"], [1.8, 4.0, 0.3])
        self.assertTrue(leaf["pair"])
        half = side_kits.depth_of(wall_kits.kit_file(kit["files"]["wall_half"])) * side_kits.FACE_DEPTH
        scale, shift = side_kits.doorway_fit(PARTS_HELD + "great-gate", half, side_kits.LINING_DEPTH)
        self.assertEqual((scale, shift), (1.0, 0.0))


if __name__ == "__main__":
    unittest.main()
