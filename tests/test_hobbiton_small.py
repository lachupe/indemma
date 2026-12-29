from __future__ import annotations

import json
import unittest
from pathlib import Path

import numpy as np

from bake.sockets import socket_bed
from tools.house_lab import hobbiton_small as h
from tools.house_lab import small_ground

ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def piece() -> dict:
    return read("data/props/imported_pieces.json")["pieces"]["hobbiton_small"]


def geometry(path: str) -> tuple[dict, np.ndarray, np.ndarray, np.ndarray]:
    doc, verts, normals, _, indices = small_ground.read_glb((ROOT / path.removeprefix("res://")).read_bytes())
    return doc, verts, normals, indices


class HobbitonSmallTests(unittest.TestCase):
    def test_installed_models_are_current_and_within_their_budgets(self):
        self.assertEqual(0, h.main(["--check"]))
        record = piece()
        previous = float("inf")
        for path, limit in zip((record["path"], *record["lod"]), h.LIMITS, strict=True):
            doc, verts, normals, indices = geometry(path)
            self.assertEqual(1, len(doc["meshes"]))
            self.assertEqual(small_ground.MATERIAL, doc["materials"][-1]["name"])
            self.assertEqual(2, len(doc["materials"]))
            self.assertLessEqual(len(indices), limit)
            self.assertLess(len(indices), previous)
            previous = len(indices)
            self.assertTrue(np.all(np.isfinite(verts)))
            self.assertGreater(float(verts[:, 1].min()), -0.35)
            points = verts[indices]
            cross = np.cross(points[:, 1] - points[:, 0], points[:, 2] - points[:, 0])
            self.assertTrue(np.all(np.einsum("ij,ij->i", cross, normals[indices].sum(axis=1)) > 0.0))

    def test_piece_record_is_the_size_of_the_model(self):
        record = piece()
        _, verts, _, _ = geometry(record["path"])
        np.testing.assert_allclose(np.ptp(verts, axis=0), [record["whole"][axis] for axis in ("width", "height", "depth")], atol=0.001)

    def test_the_map_takes_the_miniature_on_its_bed(self):
        rows = [row for row in read("data/overlays/gems_hand.json")["gems"] if row.get("piece") == "hobbiton_small"]
        self.assertEqual(1, len(rows))
        resolved, refused = socket_bed.resolve(rows, {key: "0" for key in rows[0]["rooms"]}, socket_bed.gem_pieces())
        self.assertFalse(refused)
        self.assertEqual(1, len(resolved))

    def test_roads_lie_on_the_ground_of_every_level_and_do_not_sink_into_it(self):
        for level in range(3):
            builder = h.MeshBuilder()
            for line, wide in h.LANES.values():
                h.strip(builder, line, wide, h.ROAD, level)
            corners = np.asarray(builder.verts)[np.asarray(builder.indices).reshape(-1, 3)] * (-1.0, 1.0, -1.0)
            steps = [(i / 4, j / 4, 1 - (i + j) / 4) for i, j in ((1, 1), (2, 1), (1, 2))]
            over = [float(p[1]) - h.laid(float(p[0]), float(p[2]), level) for triangle in corners for p in (np.dot(step, triangle) for step in steps)]
            self.assertGreater(float(np.percentile(over, 1)), -0.02, f"level {level}")

    def test_laid_height_is_the_height_of_the_ground_that_is_drawn(self):
        for level in range(3):
            builder = h.MeshBuilder()
            lines = np.linspace(-h.HALF, h.HALF, h.GRID[level] + 1)
            small_ground.lay(builder, lines, lines, h.height, lambda x, z: 1.0, h.height, lambda x, z: h.GRASS)
            corners = np.asarray(builder.verts)[np.asarray(builder.indices).reshape(-1, 3)] * (-1.0, 1.0, -1.0)
            for point in corners.mean(axis=1):
                self.assertAlmostEqual(float(point[1]), h.laid(float(point[0]), float(point[2]), level), places=6)


if __name__ == "__main__":
    unittest.main()
