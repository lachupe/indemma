from __future__ import annotations

import unittest
from pathlib import Path

import numpy as np

from bake.edges import doorway_openings as measured
from bake.edges import step, way_opening
from bake.room_rules import wall_kits
from bake.shared import grid
from bake.side_pieces import side_frames, side_kits
from tests import test_side_kits as tk
from tools import doorway_openings
from tools.house_lab import dwarven_gate, part_mesh

FOLDER = Path(__file__).resolve().parents[1] / "assets" / "house_parts" / "dwarven"
PARTS_HELD = "house_parts/dwarven/"
CAPS = {"great-gate": 10000, "great-gate-leaf": 600}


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
        for name, box in (("great-gate", [[-3.5, 0, -0.5], [3.5, 11.2, 0.15]]), ("great-gate-leaf", [[-1.25, 0, -0.15], [1.25, 6.2, 0.15]])):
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
        half, head = dwarven_gate.CLEAR_HALF, dwarven_gate.CLEAR_HEAD
        xs, ys = np.arange(-half + 0.005, half, 0.01), np.arange(0.025, head, 0.01)
        covered = doorway_openings.covered(frame, xs, ys)
        for hand in (1, -1):
            shut = (leaf + np.array([half / 2, 0, 0])) * np.array([hand, 1, 1])
            covered = covered | doorway_openings.covered(shut, xs, ys)
        self.assertTrue(covered.all())
        inside = doorway_openings.covered(frame, np.arange(-2.245, 2.25, 0.01), np.arange(0.025, 6.2, 0.01))
        self.assertFalse(inside.any())
        jambs = doorway_openings.covered(frame, np.arange(-2.495, 2.5, 0.01), np.arange(0.025, 5.8, 0.01))
        self.assertFalse(jambs.any())

    def test_the_composed_wall_leaves_the_frames_clear_width_free_and_ends_at_it(self):
        opening = doorway_openings.measure(path("great-gate"))
        side_kits.use({"edges": [], "kit_table": step.kit_table()})
        self.addCleanup(side_kits.use, {"edges": []})
        rooms, edges = tk.house_map("dwarven_hall")
        at = next(i for i, e in enumerate(edges) if e["key"] == "h:north|")
        edges[at] = dict(edges[at], kind="opening", way_kind="door", discovery={"secret": False}, exit_a=True, exit_b=True,
                         doorway={"piece": "gate", "file": PARTS_HELD + "great-gate", "family": "worked", "opening": opening},
                         door={"family": "", "flags": [], "secret": False, "size": 1.0, "leaf": "kit"})
        _, result = tk.laid(rooms, edges, tk.ground_of(lambda x, y: 10.0 + 0.0 * x))
        walls = [p for p in result["pieces"]["h:north|"] if p.role in (side_kits.KIT, side_kits.LINING)]
        self.assertTrue(walls)
        middle, half = grid.CELL_UNITS / 2, opening["width"] / 2
        nearest = min(abs(p.u - middle) - p.ar for p in walls)
        self.assertGreaterEqual(nearest, half - 0.005)
        self.assertLess(nearest, half + 0.05)
        entrance = result["entrances"]["h:north|"]
        self.assertGreaterEqual(entrance[1], opening["width"])
        gate = next(s for s in side_frames.wall_spans(True, entrance) if s["kind"] == "gate")
        self.assertAlmostEqual(gate["to"] - gate["from"], entrance[1], places=5)

    def test_no_other_way_gets_a_wider_gap(self):
        self.assertEqual(side_kits.way_gap({}), side_kits.WAY_GAP)
        for width in (2.8, side_kits.WAY_GAP):
            self.assertEqual(side_kits.way_gap({"doorway": {"opening": {"width": width}}}), side_kits.WAY_GAP)
        portal = side_frames.wall_spans(True, [0.0, 7.2, "portal", ""])
        self.assertEqual([s["to"] - s["from"] for s in portal if s["kind"] == "gap"], [side_kits.WAY_GAP])

    def test_the_walkway_face_of_the_shut_pair_is_smooth_stone_with_its_border_clear_of_the_meeting_edge(self):
        made = dwarven_gate.part("great-gate-leaf")
        rows, order = made.arrays()
        corners = rows[order]
        front = corners[np.all(np.abs(corners[:, :, 2] - 0.15) < 1e-6, axis=1)]
        flat = np.cross(front[:, 1, :3] - front[:, 0, :3], front[:, 2, :3] - front[:, 0, :3])
        half, head = dwarven_gate.CLEAR_HALF / 2, dwarven_gate.CLEAR_HEAD
        stepped = sum((top - low) * (wide - dwarven_gate.CLEAR_HALF) for (low, _), (top, wide) in zip(
            [(0.0, 0.0), *dwarven_gate.steps()], dwarven_gate.steps(), strict=False))
        self.assertAlmostEqual(float(np.linalg.norm(flat, axis=1).sum() / 2), 2 * half * head + stepped, places=4)
        meeting = front[(front[:, :, 0].min(axis=1) < -half + 1e-6) & (front[:, :, 1].max(axis=1) <= head - dwarven_gate.BORDER + 1e-6)]
        self.assertGreater(len(meeting), 0)
        np.testing.assert_allclose(meeting[:, :, 10], dwarven_gate.STONE)
        np.testing.assert_allclose(meeting[:, :, 6:9], dwarven_gate.FIELD[0], atol=1e-6)

    def test_the_way_of_the_great_gate_takes_both_and_the_frame_is_not_squeezed(self):
        kit = wall_kits.row("dwarven_great_gate")
        self.assertEqual(kit["files"]["gate"], "../" + PARTS_HELD + "great-gate")
        leaf = wall_kits.leaf_of("dwarven_hall", "great doors of wrought iron")
        self.assertEqual(leaf, wall_kits.leaf_of("dwarven_great_gate"))
        np.testing.assert_allclose(leaf["size"], [2.5, 6.2, 0.3])
        self.assertTrue(leaf["pair"])
        half = side_kits.depth_of(wall_kits.kit_file(kit["files"]["wall_half"])) * side_kits.FACE_DEPTH
        scale, shift = side_kits.doorway_fit(PARTS_HELD + "great-gate", half, side_kits.LINING_DEPTH)
        self.assertEqual((scale, shift), (1.0, 0.0))


if __name__ == "__main__":
    unittest.main()
