from __future__ import annotations

import json
import unittest
from pathlib import Path
from unittest import mock

import numpy as np

from bake.edges import doorway_openings as openings
from bake.edges import kit_face
from bake.room_rules import wall_kits
from bake.side_pieces import side_kits
from tests.test_edges_kits import OPEN_PAIR, PAIR, face, side, world
from tools import doorway_openings
from tools.house_lab import dwarven_breach, part_mesh

ROOT = Path(__file__).resolve().parents[1]
FILE = ROOT / "assets/house_parts/dwarven/gate-breach.glb"
GATE = ROOT / "assets/house_parts/dwarven/gate.glb"
KIT = "dwarven_breach"
WALK, HEAD = 0.75, 3.05


class DwarvenBreach(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.mesh = part_mesh.read(FILE)
        cls.triangles = doorway_openings.triangles(FILE)

    def test_the_file_is_what_the_script_makes(self):
        self.assertEqual(FILE.read_bytes(), dwarven_breach.model())

    def test_closed_outward_and_as_light_as_its_siblings(self):
        self.assertEqual([each["surface"] for each in self.mesh], [dwarven_breach.FINISH])
        self.assertLessEqual(part_mesh.triangles(self.mesh), 600)
        self.assertEqual(part_mesh.open_edges(self.mesh), 0)
        self.assertEqual(part_mesh.turned_away(self.mesh), 0)
        a, b, c = self.triangles.transpose(1, 0, 2)
        self.assertGreater(np.linalg.norm(np.cross(b - a, c - a), axis=1).min(), 1e-6)

    def test_it_takes_the_place_of_the_gate(self):
        np.testing.assert_allclose(part_mesh.bounds(self.mesh), part_mesh.bounds(part_mesh.read(GATE)), atol=1e-5)
        self.assertEqual(side_kits.doorway_fit("house_parts/dwarven/gate-breach", 1.0, 0.64), side_kits.doorway_fit("house_parts/dwarven/gate", 1.0, 0.64))

    def test_the_walking_line_is_clear_from_the_floor_to_head_height(self):
        xs, ys = np.arange(-WALK + 0.005, WALK, 0.01), np.arange(0.005, HEAD, 0.01)
        self.assertFalse(doorway_openings.covered(self.triangles, xs, ys).any())

    def test_the_stone_is_whole_round_the_hole(self):
        xs, ys = np.arange(-2.195, 2.2, 0.01), np.arange(0.005, 4.4, 0.01)
        cover = doorway_openings.covered(self.triangles, xs, ys)
        self.assertTrue(cover[:, np.abs(xs) > 1.45].all())
        self.assertTrue(cover[ys > 4.0].all())

    def test_the_head_is_not_even(self):
        ys = np.arange(3.0, 4.2, 0.01)
        left, right = (ys[np.argmax(doorway_openings.covered(self.triangles, np.array([x]), ys)[:, 0])] for x in (-0.7, 0.7))
        self.assertGreater(abs(left - right), 0.25)

    def test_blocks_face_the_built_room_and_rock_the_cave(self):
        points, slots = (self.mesh[0][key][self.mesh[0]["triangles"]] for key in ("vertices", "slots"))
        flat = np.cross(points[:, 1] - points[:, 0], points[:, 2] - points[:, 0])
        area = np.linalg.norm(flat, axis=1)
        middle, facing = points.mean(axis=1)[:, 2], flat[:, 2] / area
        built, cave = (facing < -0.95) & (middle < -0.55), (facing > 0.3) & (middle > 0.2)
        self.assertGreater(area[built].sum() / 2, 6.0)
        self.assertTrue((slots[built, 0, 0] == dwarven_breach.DRESSED).all())
        self.assertGreater(area[cave & (slots[:, 0, 0] == dwarven_breach.ROCK)].sum() / area[cave].sum(), 0.95)

    def test_only_a_hand_line_lays_it(self):
        file = kit_face.model_file(wall_kits.path_of(KIT, "gate"))
        self.assertEqual(file, "house_parts/dwarven/gate-breach")
        self.assertEqual([kit for kit in wall_kits.kits() if "gate-breach" in json.dumps(wall_kits.row(kit))], [KIT])
        faces = {"1": face(kit="dwarven_hall"), "2": face(kit="dwarven_hall")}
        for hand, laid in (({"1": {"doorway_kits": {"east": KIT}}}, file), ({}, "house_parts/dwarven/gate")):
            record = side("open")
            with mock.patch.object(kit_face, "stated", lambda held, rid, at, narrowed=False, walled_arch=False, faces=faces: dict(faces[rid])):
                kit_face.annotate(world(OPEN_PAIR, PAIR, hand=hand), record)
            self.assertEqual(record["doorway"]["file"], laid)
        self.assertGreaterEqual(openings.of(file)["width"], 2 * WALK)
        self.assertGreaterEqual(openings.of(file)["height"], HEAD)


if __name__ == "__main__":
    unittest.main()
