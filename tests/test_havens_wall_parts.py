from __future__ import annotations

import json
import struct
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / "assets" / "house_parts" / "havens"
DATA = json.loads((ROOT / "data" / "havens_wall_parts.json").read_text())
MODULE = ROOT / "assets" / "props" / "meshy-urgent" / "Town_Wall_Stone_Module.glb"
NEAR = 0.005
CAP = {"wall": 500, "end": 400, "tower": 1500, "gate-harlond": 700, "gate-forlond": 700, "leaf-harlond": 400, "leaf-forlond": 400}


def header(path: Path) -> dict:
    data = path.read_bytes()
    return json.loads(data[20:20 + struct.unpack_from("<I", data, 12)[0]])


def read(name: str) -> list[dict]:
    return part_mesh.read(FOLDER / f"{name}.glb")


def walk_of(mesh: list[dict], below: float, above: float = 4.0) -> float:
    """The height of the widest upward-facing floor between `above` and `below`: the walk, measured on the mesh."""
    area: dict[float, float] = {}
    for each in mesh:
        v, t = each["vertices"], each["triangles"]
        a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
        n = np.cross(b - a, c - a)
        size = np.linalg.norm(n, axis=1) / 2
        up = (n[:, 1] / np.maximum(np.linalg.norm(n, axis=1), 1e-12) > 0.99) & (a[:, 1] < below) & (a[:, 1] > above)
        for y, s in zip(np.round(a[up, 1], 2), size[up]):
            area[float(y)] = area.get(float(y), 0.0) + float(s)
    return max(area, key=area.get)


class HavensWallParts(unittest.TestCase):
    def test_every_part_is_one_closed_outward_cheap_mesh(self):
        for name, cap in CAP.items():
            mesh = read(name)
            self.assertEqual(part_mesh.open_edges(mesh), 0, name)
            self.assertEqual(part_mesh.turned_away(mesh), 0, name)
            self.assertLessEqual(part_mesh.triangles(mesh), cap, name)
            doc = header(FOLDER / f"{name}.glb")
            self.assertEqual((len(doc["meshes"]), len(doc["materials"]), len(doc["images"])), (1, 1, 1), name)
            coords = np.concatenate([each["coords"] for each in mesh])
            self.assertTrue(((coords >= 0) & (coords <= 1)).all(), name)

    def test_wall_is_made_size_and_its_walk_is_the_one_number(self):
        mesh = read("wall")
        lo, hi = part_mesh.bounds(mesh)
        made = DATA["wall"]["made"]
        np.testing.assert_allclose(hi - lo, made, atol=NEAR)
        np.testing.assert_allclose([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2], [0, 0, 0], atol=NEAR)
        self.assertAlmostEqual(walk_of(mesh, DATA["crest"] - 0.2), DATA["walk"], delta=NEAR)
        self.assertAlmostEqual(hi[1], DATA["crest"], delta=NEAR)

    def test_walk_matches_the_meshy_module_it_stands_in_for(self):
        if not MODULE.exists():
            self.skipTest("module not in this checkout")
        self.assertAlmostEqual(walk_of(part_mesh.read(MODULE), 5.6), DATA["walk"], delta=0.05)

    def test_runs_join_without_a_seam(self):
        mesh = read("wall")
        points = np.concatenate([each["vertices"] for each in mesh])
        left = {(round(float(y), 3), round(float(z), 3)) for _, y, z in points[np.abs(points[:, 0] + 2.0) < 1e-4]}
        right = {(round(float(y), 3), round(float(z), 3)) for _, y, z in points[np.abs(points[:, 0] - 2.0) < 1e-4]}
        self.assertTrue(left)
        self.assertEqual(left, right)
        gate = np.concatenate([each["vertices"] for each in read("gate-harlond")])
        gleft = {(round(float(y), 3), round(float(z), 3)) for _, y, z in gate[np.abs(gate[:, 0] + 2.0) < 1e-4]}
        self.assertEqual(gleft, left)

    def test_tower_and_end(self):
        lo, hi = part_mesh.bounds(read("tower"))
        np.testing.assert_allclose(hi - lo, DATA["tower"]["made"], atol=NEAR)
        self.assertAlmostEqual(hi[1], DATA["tower"]["tall"], delta=NEAR)
        lo, hi = part_mesh.bounds(read("end"))
        self.assertAlmostEqual(lo[0], -1.0, delta=NEAR)
        points = np.concatenate([each["vertices"] for each in read("end")])
        wall = np.concatenate([each["vertices"] for each in read("wall")])
        mine = {(round(float(y), 3), round(float(z), 3)) for _, y, z in points[np.abs(points[:, 0] + 1.0) < 1e-4]}
        theirs = {(round(float(y), 3), round(float(z), 3)) for _, y, z in wall[np.abs(wall[:, 0] - 2.0) < 1e-4]}
        self.assertEqual(mine, theirs)

    def test_gates_leaves_are_half_the_opening(self):
        for name, row in DATA["gates"].items():
            opening, (w, h, d) = row["opening"], row["leaf_size"]
            self.assertAlmostEqual(w * 2, opening["width"], delta=NEAR)
            self.assertAlmostEqual(h, opening["height"], delta=NEAR)
            lo, hi = part_mesh.bounds(read(row["leaf"]))
            np.testing.assert_allclose([lo[0], lo[1], hi[0], hi[1]], [0, 0, w, h], atol=NEAR)
            self.assertLessEqual(hi[2] - lo[2], d + 0.08)
            # the frame's opening is clear: no vertex of the frame strictly inside the leaf's pointed outline at the sill
            frame = np.concatenate([each["vertices"] for each in read(row["frame"])])
            low = frame[(frame[:, 1] < 0.5) & (np.abs(frame[:, 0]) < w - 0.01)]
            self.assertEqual(len(low), 0, name)
            # the apex of the frame's arch is the opening's height
            self.assertAlmostEqual(float(frame[(np.abs(frame[:, 0]) < 0.01) & (frame[:, 1] < 5.0)][:, 1].max()), opening["height"], delta=NEAR)


if __name__ == "__main__":
    unittest.main()
