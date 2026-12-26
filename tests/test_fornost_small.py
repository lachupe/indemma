from __future__ import annotations

import json
import struct
import unittest
from pathlib import Path

import numpy as np

from bake.sockets import socket_bed, socket_fit
from tools.house_lab import fornost_small as f

ROOT = Path(__file__).resolve().parents[1]


def geometry(path: Path) -> tuple[dict, np.ndarray, np.ndarray, np.ndarray]:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + size])
    blob = raw[28 + size:]
    views = doc["bufferViews"]
    pos, nor, _, idx = doc["accessors"]
    verts = np.frombuffer(blob, dtype="<f4", count=pos["count"] * 3, offset=views[0]["byteOffset"]).reshape(-1, 3)
    normals = np.frombuffer(blob, dtype="<f4", count=nor["count"] * 3, offset=views[1]["byteOffset"]).reshape(-1, 3)
    indices = np.frombuffer(blob, dtype="<u4", count=idx["count"], offset=views[3]["byteOffset"]).reshape(-1, 3)
    return doc, verts, normals, indices


class FornostSmallTests(unittest.TestCase):
    def test_assets_match_sources_and_fit_the_bed(self):
        self.assertEqual(0, f.main(["--check"]))
        parts = json.loads(f.PIECES.read_text())["pieces"]
        record = parts["fornost_small"]
        paths = [record["path"], *record["lod"]]
        previous = float("inf")
        for path, limit in zip(paths, f.LIMITS, strict=True):
            doc, verts, normals, indices = geometry(ROOT / path.removeprefix("res://"))
            self.assertEqual(len(doc["meshes"]), 1)
            self.assertEqual(len(doc["meshes"][0]["primitives"]), 1)
            self.assertLessEqual(len(indices), limit)
            self.assertLess(len(indices), previous)
            previous = len(indices)
            self.assertAlmostEqual(0.0, float(min(verts[:, 1])), places=5)
            self.assertLessEqual(max(abs(verts[:, 0])), record["gem"]["size"][0] / 2)
            self.assertLessEqual(max(abs(verts[:, 2])), record["gem"]["size"][1] / 2)
            self.assertTrue(np.all(np.isfinite(verts)))
            points = verts[indices]
            cross = np.cross(points[:, 1] - points[:, 0], points[:, 2] - points[:, 0])
            self.assertTrue(np.all(np.einsum("ij,ij->i", cross, normals[indices].sum(axis=1)) > 0.0))
        _, verts, _, _ = geometry(ROOT / record["path"].removeprefix("res://"))
        np.testing.assert_allclose(np.ptp(verts, axis=0), [record["width"], record["height"], record["depth"]], atol=0.001)

    def test_world_gate_is_the_existing_double_leaf_way(self):
        gems = f.load(ROOT / "data/overlays/gems_hand.json")["gems"]
        row = next(g for g in gems if g.get("space") == f.SPACE)
        resolved, refused = socket_bed.resolve([row], {"mume:1685212": "3373"}, socket_bed.gem_pieces())
        self.assertFalse(refused)
        self.assertEqual(socket_fit.door_bearings(resolved[0]), [270.0])
        self.assertEqual(resolved[0]["exits"][0]["direction"], "north")
        self.assertFalse(resolved[0]["leaves"])
        gate = f.load(f.KIT / "bree_crowns.json")["gate_models"]["3373:north|3855:south"]
        self.assertEqual(gate["lift_frame"], row["space"])
        halves = sorted(resolved[0]["parts"], key=lambda part: part["at"])
        self.assertEqual([half["piece"] for half in halves], [gate["outer_pair"], gate["outer_pair"]])
        self.assertAlmostEqual(0.0, sum(half["at"][0] for half in halves))
        for half in halves:
            self.assertAlmostEqual(f.SOUTH, -half["at"][1])
            self.assertAlmostEqual(f.LEAF_WIDTH / 2, abs(half["at"][0]), places=4)
            self.assertLess(abs(half["at"][0]) + f.LEAF_WIDTH / 2, f.GATE_WIDTH / 2)
            self.assertLess(f.LEAF_RECORD["height"] * half["scale"], 0.9)
        self.assertFalse(row.get("curtain"))
        self.assertEqual(row["piece"], "fornost_small")

    def test_ring_leaves_the_stated_cliff_unwalled(self):
        course, = f.ring_course.read(str(f.LAYOUT_FILE.parent))[f.SPACE]
        cliff, = f.ring_course.cliff_segments(course)
        entry = (217.0, -13.5)
        town = {"entry": entry, "courses": [course], "cuts": [("3855", entry, "stone")]}
        builder = f.MeshBuilder()
        f.add_ring(builder, town, 0)
        mid = tuple((a + b) / 2 for a, b in zip(cliff["a"], cliff["b"], strict=True))
        px, pz = f.point(town, mid)
        vertices = np.asarray(builder.verts)
        distance = np.hypot(vertices[:, 0] + px, vertices[:, 2] + pz)
        self.assertGreater(distance.min(), 0.6)
        gate = next(w for w in f.ring_course.wall_segments(course) if f.gate_spans(town, w))
        start, end, room = f.gate_spans(town, gate)[0]
        self.assertEqual("3855", room)
        self.assertAlmostEqual(f.GATE_WIDTH, end - start)


if __name__ == "__main__":
    unittest.main()
