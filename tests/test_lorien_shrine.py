from __future__ import annotations

import json
import math
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from bake.inputs.hand_readers import read_land_extras  # noqa: E402
from bake.props import decide  # noqa: E402
from bake.room_rules import aloft_tree  # noqa: E402
from tools.house_lab import lorien_parts, lorien_shrine, part_mesh  # noqa: E402

FOLDER = ROOT / "assets/house_parts/lorien"
STAND_CLEAR = (ROOT / "src/runtime/rooms/stand_clear.gd").read_text(encoding="utf-8")
BODY, LOW, HIGH, UNDER = (float(re.search(r"const %s: float = ([0-9.]+)" % name, STAND_CLEAR).group(1)) for name in ("BODY", "LOW", "HIGH", "UNDER"))


def part_mesh_rows(name):
    rows, order = lorien_shrine.PARTS[name][0](name).arrays()
    return rows[:, :3], np.asarray(order).reshape(-1, 3)


def box_of(name, degrees=0.0):
    """The box the game keeps a body out of for one stood part: its own box, turned as the room turns it."""
    low, high = part_mesh.bounds(part_mesh.read(FOLDER / (name + ".glb")))
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    corners = [(x * c - z * s, x * s + z * c) for x in (low[0], high[0]) for z in (low[2], high[2])]
    xs, zs = zip(*corners, strict=True)
    return (min(xs), low[1], min(zs)), (max(xs), high[1], max(zs))


def is_free(boxes, x, z):
    for low, high in boxes:
        if low[1] > HIGH or high[1] < LOW or low[1] < -UNDER:
            continue
        if low[0] - BODY < x < high[0] + BODY and low[2] - BODY < z < high[2] + BODY:
            return False
    return True


class LorienShrineTest(unittest.TestCase):
    def test_every_part_a_room_stands_is_modelled_and_shipped(self):
        aloft = json.loads((ROOT / "data/props/aloft_tree.json").read_text(encoding="utf-8"))
        named = set(aloft["tree_rings"].values())
        for row in aloft["ground_stands"].values():
            named |= set(row["stands"]) | set(row.get("turned", {}))
        for stands in aloft["kept_stands"].values():
            named |= set(stands)
        for name in sorted(named):
            self.assertIn(name, {**lorien_parts.PARTS, **lorien_shrine.PARTS})
            self.assertTrue((FOLDER / (name + ".glb")).is_file(), name)

    def test_a_body_walks_into_the_shrine_from_the_east_and_stands_inside(self):
        row = json.loads((ROOT / "data/props/aloft_tree.json").read_text(encoding="utf-8"))["ground_stands"]["mume:925688"]
        boxes = [box_of(name) for name in row["stands"]]
        boxes += [box_of(name, degrees) for name, angles in row["turned"].items() for degrees in angles]
        for step in range(3, 19):
            self.assertTrue(is_free(boxes, step * 0.5, 0.0), "the east way at %s" % (step * 0.5))
        for eighth in range(8):
            for radius in (0.0, 2.0, 4.0):
                turn = math.radians(eighth * 45.0)
                self.assertTrue(is_free(boxes, radius * math.cos(turn), radius * math.sin(turn)), "inside at %s, %s out" % (eighth * 45, radius))
        for degrees in row["turned"]["shrine-column"]:
            turn = math.radians(degrees)
            self.assertFalse(is_free(boxes, lorien_shrine.CIRCLE * math.cos(turn), lorien_shrine.CIRCLE * math.sin(turn)), "the column at %s" % degrees)
        for degrees in row["turned"]["shrine-rail"]:
            turn = math.radians(degrees)
            self.assertFalse(is_free(boxes, 6.1 * math.cos(turn), 6.1 * math.sin(turn)), "the rail at %s" % degrees)

    def test_standing_parts_that_are_a_rooms_wall_leave_the_bake_no_piece_on_its_sides(self):
        for row in aloft_tree.settings()["ground_stands"].values():
            if "fence_run" in row["replaces"]:
                self.assertIn(row["room"], aloft_tree.self_walled())
        self.assertIn("21915", aloft_tree.self_walled())
        self.assertLessEqual(aloft_tree.laid_rooms(), aloft_tree.self_walled())

    def test_no_baked_prop_doubles_what_the_shrine_draws_or_the_trees_beside_it(self):
        row = aloft_tree.settings()["ground_stands"]["mume:925688"]
        self.assertLessEqual({"column", "fence_run", "archway"}, set(row["replaces"]))
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        entries = {"data/overlays/readings.json#rooms#%s" % key: entry for key, entry in readings.items()}
        self.assertIn("column", decide.hand_rooms(entries)["mume:16650841"]["suppress"])

    def test_a_paved_circle_lies_on_a_floor_held_level(self):
        level = read_land_extras()["level_floor"]
        for row in aloft_tree.settings()["ground_stands"].values():
            if "clearing" in row:
                self.assertIn(row["room"], level)

    def test_the_clearing_is_the_paved_ring_and_its_window_the_open_span(self):
        clearing = aloft_tree.settings()["ground_stands"]["mume:925688"]["clearing"]
        self.assertEqual((lorien_shrine.PAVED_FROM, lorien_shrine.CIRCLE), (clearing["soft"], clearing["ring"]))
        self.assertEqual(lorien_shrine.WEST_WINDOW, clearing["window"]["turn"])
        self.assertLess(clearing["window"]["half"], lorien_shrine.CIRCLE * math.sin(math.radians(180.0 / lorien_shrine.COLUMNS)))

    def test_every_pane_is_glass_framed_and_hung_from_a_branch_of_the_shrine(self):
        rows, _ = lorien_shrine.panes("shrine-panes").arrays()
        branches, order = part_mesh_rows("shrine")
        a, b, c = (branches[order[:, i]] for i in range(3))
        near = np.concatenate([a + (b - a) * u + (c - a) * v for u in np.linspace(0, 1, 9) for v in np.linspace(0, 1, 9) if u + v <= 1.001])
        for first in lorien_shrine.column_angles():
            turn = lorien_shrine.span_middle(first)
            if abs(turn - lorien_shrine.WEST_WINDOW) < 1.0:
                continue
            for side in (-1.0, 1.0):
                middle = lorien_shrine.on_pane(turn, side * lorien_shrine.PANE_ALONG, 4.4)
                mine = rows[np.linalg.norm(rows[:, [0, 2]] - middle[[0, 2]], axis=1) < 0.55]
                self.assertTrue((mine[:, 9] < 0.99).any() and (mine[:, 9] > 0.99).any(), "glass and its holding at %s" % turn)
                top = mine[mine[:, 1].argmax(), :3]
                self.assertLess(np.linalg.norm(near - top, axis=1).min(), 0.1, "hung at %s" % turn)

    def test_stained_glass_covers_each_pane_once(self):
        for half, height in ((0.34, 0.72), (0.42, 0.48)):
            with self.subTest(half=half, height=height):
                outline = [(-half, 0.12), (0, 0), (half, 0.12), (half, height - 0.12), (0, height), (-half, height - 0.12)]
                made = lorien_parts.Fine("shrine-panes")
                lorien_shrine.painted(made, 30, outline, 0)
                rows, order = made.arrays()
                glass = order[(rows[order, 9] < 0.99).all(axis=1)]
                self.assertEqual(set(rows[glass, 9].astype(float).round(2).flat), {lorien_shrine.MATTE_ALPHA, lorien_shrine.PAINTED_ALPHA})
                a, b, c = rows[glass, :3].transpose(1, 0, 2)
                edges = {(tuple(start), tuple(end)) for start, end in zip(np.concatenate((a, b, c)), np.concatenate((b, c, a)), strict=True)}
                self.assertEqual(len(edges), 3 * len(glass))
                self.assertEqual(sum((end, start) not in edges for start, end in edges), len(outline))
                areas = np.cross(b - a, c - a) @ lorien_shrine.around(30, 1) / 2
                self.assertTrue((areas > 0).all())
                self.assertAlmostEqual(float(areas.sum()), 2 * half * (height - 0.12), places=5)

    def test_the_panes_are_drawn_as_glass_of_the_material_table(self):
        table = json.loads((ROOT / "data/house_kit/materials.json").read_text(encoding="utf-8"))
        blob = (FOLDER / "shrine-panes.glb").read_bytes()
        doc = json.loads(blob[20:20 + int.from_bytes(blob[12:16], "little")])
        self.assertIn(table["glass_pieces"][doc["materials"][0]["name"]], table["materials"])

    def test_the_shipped_parts_are_what_the_script_models(self):
        with tempfile.TemporaryDirectory() as out, mock.patch.object(sys, "argv", ["lorien_shrine", "--out", out]), mock.patch("builtins.print"):
            lorien_shrine.main()
            for name in lorien_shrine.PARTS:
                made = (Path(out) / (name + ".glb")).read_bytes()
                self.assertEqual(made, (FOLDER / (name + ".glb")).read_bytes(), name)


if __name__ == "__main__":
    unittest.main()
