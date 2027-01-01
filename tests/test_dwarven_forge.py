from __future__ import annotations

import json
import unittest
from pathlib import Path

import numpy as np

from tests.test_forlond_details import _coplanar_overlaps, _mesh_triangles
from tools.house_lab import dwarven_forge, part_mesh, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]
PREFIX = "res://assets/house_parts/dwarven_forge/"
SOFT_LIMIT = 5000
CONTACT = 0.01


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def _slot(value: float) -> str:
    return "frame" if value < -0.5 else "outer" if 0.5 < value <= 1.5 else "base"


class DwarvenForgeTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.rows = {Path(row["path"]).stem: row for row in _load("data/props/imported_pieces.json")["pieces"].values() if str(row.get("path", "")).startswith(PREFIX)}
        cls.spec = _load("data/house_kit/materials.json")
        cls.stand_ins = _load("data/render/model_stand_ins.json")["models"]
        cls.files = {name: dwarven_forge.OUT_DIR / f"{name}.glb" for name in dwarven_forge.PARTS}
        cls.meshes = {name: part_mesh.read(path) for name, path in cls.files.items()}

    def test_every_part_is_in_the_catalogue(self) -> None:
        self.assertEqual(set(self.rows), set(dwarven_forge.PARTS))

    def test_every_face_finds_a_scanned_material(self) -> None:
        layers = {layer["id"] for layer in self.spec["layers"]}
        for name, surfaces in self.meshes.items():
            self.assertEqual([surface["surface"] for surface in surfaces], [dwarven_forge.PARTS[name][1]], name)
            finish = self.spec["pieces"][dwarven_forge.PARTS[name][1]]
            used = {_slot(float(value)) for value in surfaces[0]["slots"][:, 0]}
            self.assertLessEqual(used, set(finish), name)
            for slot in used:
                self.assertIn(self.spec["materials"][finish[slot]["material"]]["layer"], layers, (name, slot))

    def test_vertex_colour_is_a_varied_tint_over_the_scan(self) -> None:
        for name, surfaces in self.meshes.items():
            self.assertGreater(len(np.unique(surfaces[0]["tones"][:, :3], axis=0)), 20, name)

    def test_closed_solids_without_flicker_that_fill_their_catalogue_box(self) -> None:
        for name, surfaces in self.meshes.items():
            row = self.rows[name]
            self.assertEqual((part_mesh.open_edges(surfaces), part_mesh.turned_away(surfaces)), (0, 0), name)
            self.assertEqual(_coplanar_overlaps(_mesh_triangles(self.files[name])), {}, name)
            self.assertLessEqual(part_mesh.triangles(surfaces), SOFT_LIMIT, name)
            low, high = part_mesh.bounds(surfaces)
            for extent, said in zip(high - low, (row["width"], row["height"], row["depth"]), strict=True):
                self.assertAlmostEqual(float(extent), said, delta=0.001, msg=name)
            self.assertAlmostEqual(float(low[1]), 0.0, places=4, msg=name)
            self.assertEqual(self.stand_ins[row["path"]], rivendell_landmarks.model_stand_in_row(self.files[name], row["stand_in"]), name)

    def test_the_wheel_bears_on_the_bed_of_the_sluice(self) -> None:
        """Both stand on one floor: the lowest iron lies on the bed's flat top, neither over it nor sunk in it."""
        wheel, sluice = self.meshes["half-cogwheel"][0], self.meshes["sluice"][0]
        tooth = float(wheel["vertices"][wheel["slots"][:, 0] < -0.5][:, 1].min())
        faces = sluice["vertices"][sluice["triangles"]]
        normals = np.cross(faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0])
        flat = normals[:, 1] > 0.98 * np.linalg.norm(normals, axis=1)
        bed = faces[flat & (faces[:, :, 1].max(axis=1) < tooth + 0.05)][:, :, 1]
        self.assertGreater(len(bed), 0)
        self.assertLess(abs(tooth - float(bed.max())), CONTACT)

    def test_the_bellows_blow_into_the_collar_of_the_forge(self) -> None:
        bellows, forge = self.meshes["bellows"][0], self.meshes["collapsed-forge"][0]
        nozzle = bellows["vertices"][bellows["vertices"][:, 2] > part_mesh.bounds([bellows])[1][2] - CONTACT]
        collar = forge["vertices"][forge["vertices"][:, 0] > part_mesh.bounds([forge])[1][0] - CONTACT]
        self.assertAlmostEqual(float(np.ptp(nozzle[:, 1]) / 2 + nozzle[:, 1].min()), float(np.ptp(collar[:, 1]) / 2 + collar[:, 1].min()), delta=CONTACT)
        self.assertLess(float(np.ptp(nozzle[:, 1])), float(np.ptp(collar[:, 1])))

    def test_the_checked_in_files_are_what_the_generator_makes(self) -> None:
        for name, path in self.files.items():
            self.assertEqual(path.read_bytes(), dwarven_forge.build(name), name)


if __name__ == "__main__":
    unittest.main()
