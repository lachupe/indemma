from __future__ import annotations

import json
import struct
import unittest
from pathlib import Path
from typing import ClassVar

import numpy as np

from tools.house_lab import part_mesh

FOLDER = Path(__file__).resolve().parents[1] / "assets" / "house_parts" / "rivendell"
GREEN = FOLDER.with_name("rivendell_green")
GREEN_CAP = 500
CAPS = {"bay-plain": 400, "bay-window": 900, "pier": 600, "arch": 1400, "balustrade-run": 600, "balustrade-post": 600, "panel": 400, "panel-window": 400,
        "bay-half": 400, "panel-half": 400, "band": 600, "band-corner": 200, "eave-strut": 300}
BOXES = {
    "bay-plain": ((-2.0, 0.0, -0.6), (2.0, 4.15, 0.0)), "bay-window": ((-2.0, 0.0, -0.6), (2.0, 4.15, 0.0)),
    "panel": ((-2.0, 0.0, -0.15), (2.0, 4.15, 0.0)), "panel-window": ((-2.0, 0.0, -0.15), (2.0, 4.15, 0.0)),
    "pier": ((-0.3, 0.0, -0.3), (0.3, 4.15, 0.3)), "arch": ((-2.0, 1.83, -0.3), (2.0, 4.15, 0.3)),
    "balustrade-run": ((-1.0, 0.0, -0.15), (1.0, 1.0, 0.15)), "balustrade-post": ((-0.2, 0.0, -0.2), (0.2, 1.15, 0.2)),
    "bay-half": ((-1.0, 0.0, -0.6), (1.0, 4.15, 0.0)), "panel-half": ((-1.0, 0.0, -0.15), (1.0, 4.15, 0.0)),
    "band": ((-2.0, 0.0, -0.08), (2.0, 0.3, 0.0)), "band-corner": ((-0.08, 0.0, -0.08), (0.0, 0.3, 0.0)), "eave-strut": ((-0.07, -1.47, -0.88), (0.07, 0.28, 0.02)),
}
FAMILIES = (("bay-plain", "bay-window", "bay-half"), ("panel", "panel-window", "panel-half"), ("band",))
OPENINGS = {"bay-window": (-0.41, -0.26), "panel-window": None}
HALF, SILL, SPRING = 0.9, 1.1, 2.2


def header(path: Path) -> dict:
    data = path.read_bytes()
    return json.loads(data[20:20 + struct.unpack_from("<I", data, 12)[0]])


def profile(mesh: list[dict], x: float) -> set[tuple[float, float]]:
    points = np.concatenate([each["vertices"] for each in mesh])
    return {(round(float(y), 3), round(float(z), 3)) for _, y, z in points[np.abs(points[:, 0] - x) < 1e-4]}


def covered(corners: np.ndarray, x: float, y: float) -> bool:
    a, b, c = (corners[:, i, :2] for i in range(3))
    side = lambda p, q, u, v: (q[:, 0] - p[:, 0]) * (v - p[:, 1]) - (q[:, 1] - p[:, 1]) * (u - p[:, 0])
    turns = np.stack([side(a, b, x, y), side(b, c, x, y), side(c, a, x, y)])
    flat = np.abs(side(a, b, c[:, 0], c[:, 1])) > 1e-7
    return bool((flat & ((turns >= -1e-9).all(axis=0) | (turns <= 1e-9).all(axis=0))).any())


class RivendellParts(unittest.TestCase):
    meshes: ClassVar[dict[str, list[dict]]] = {}

    @classmethod
    def setUpClass(cls):
        cls.meshes = {path.stem: part_mesh.read(path) for path in sorted(FOLDER.glob("*.glb"))}

    def test_every_part_has_its_size_and_place(self):
        self.assertTrue(self.meshes)
        for name, mesh in self.meshes.items():
            self.assertIn(name, BOXES)
            for found, wanted in zip(part_mesh.bounds(mesh), BOXES[name], strict=True):
                self.assertTrue(np.allclose(found, wanted, atol=0.005), (name, found, wanted))

    def test_every_part_is_closed_outward_and_within_its_cap(self):
        for name, mesh in self.meshes.items():
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), name)
            self.assertLessEqual(part_mesh.triangles(mesh), CAPS[name], name)

    def test_every_part_is_one_mesh_in_one_material_with_one_picture(self):
        for name, mesh in self.meshes.items():
            doc = header(FOLDER / (name + ".glb"))
            self.assertEqual((len(doc["meshes"]), len(mesh), len(doc["materials"]), len(doc["images"])), (1, 1, 1, 1), name)
            coords = mesh[0]["coords"]
            self.assertTrue(((coords >= 0.0) & (coords <= 1.0)).all(), name)

    def test_bays_of_one_kind_join_at_both_ends(self):
        for family in FAMILIES:
            ends = [profile(self.meshes[name], side * BOXES[name][1][0]) for name in family if name in self.meshes for side in (-1, 1)]
            self.assertTrue(all(end == ends[0] for end in ends), family)

    def test_a_window_is_open_through_wall_and_lining(self):
        for name, sash in OPENINGS.items():
            if name not in self.meshes:
                continue
            corners = np.concatenate([each["vertices"][each["triangles"]] for each in self.meshes[name]])
            if sash:
                corners = corners[~((corners[:, :, 2] > sash[0]) & (corners[:, :, 2] < sash[1])).all(axis=1)]
            for x in np.linspace(-1.1, 1.1, 23):
                for y in np.linspace(1.0, 3.3, 24):
                    reach = abs(x) if y < SPRING else float(np.hypot(x, y - SPRING))
                    if y > SILL + 0.03 and reach < HALF - 0.03:
                        self.assertFalse(covered(corners, x, y), (name, x, y))
                    elif y < SILL - 0.03 or reach > HALF + 0.03:
                        self.assertTrue(covered(corners, x, y), (name, x, y))


class RivendellGreen(unittest.TestCase):
    def test_every_plant_is_a_light_two_sided_cut_out_with_one_picture(self):
        for path in sorted(GREEN.glob("*.glb")):
            doc = header(path)
            self.assertEqual((len(doc["meshes"]), len(doc["materials"]), len(doc["images"])), (1, 1, 1), path.name)
            self.assertEqual((doc["materials"][0].get("alphaMode"), doc["materials"][0].get("doubleSided")), ("MASK", True), path.name)
            self.assertLessEqual(part_mesh.triangles(part_mesh.read(path)), GREEN_CAP, path.name)


if __name__ == "__main__":
    unittest.main()
