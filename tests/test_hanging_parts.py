import json
import os
import struct
import sys
import tempfile
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import hanging_parts  # noqa: E402


def box_glb(path, half=1.0, height=2.0):
    corners = np.array([[x, y, z] for x in (-half, half) for y in (0.0, height) for z in (-half, half)], dtype="<f4")
    blob = corners.tobytes()
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}],
           "meshes": [{"primitives": [{"attributes": {"POSITION": 0}}]}],
           "accessors": [{"bufferView": 0, "componentType": 5126, "count": 8, "type": "VEC3"}],
           "bufferViews": [{"buffer": 0, "byteLength": len(blob)}], "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(doc).encode()
    text += b" " * (-len(text) % 4)
    total = 12 + 8 + len(text) + 8 + len(blob)
    with open(path, "wb") as handle:
        handle.write(struct.pack("<4sII", b"glTF", 2, total))
        handle.write(struct.pack("<I4s", len(text), b"JSON") + text)
        handle.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def row(level, scale=1.0):
    return {"id": "gem.test", "centre": [3, -2], "level": level, "sink": 0.0, "scale": scale, "turn": 0.0, "parts": [{"piece": "box", "at": [0.0, 0.0], "turn": 0, "scale": 1.0}]}


class HangingParts(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        box_glb(os.path.join(self.dir.name, "box.glb"))
        self.pieces = {"box": {"path": "res://assets/box.glb", "height": 2.0}}

    def tearDown(self):
        self.dir.cleanup()

    def measure(self, level, height):
        ground = lambda x, z: np.full_like(np.asarray(x, dtype=float), height)
        found = hanging_parts.measure_row(row(level), self.pieces, self.dir.name, ground)
        return found[0]

    def test_a_part_on_the_ground_neither_hangs_nor_sinks(self):
        one = self.measure(5.0, 5.0)
        self.assertAlmostEqual(one["air"], 0.0, places=3)
        self.assertAlmostEqual(one["buried"], 0.0, places=3)

    def test_a_part_over_lower_land_hangs_by_the_drop(self):
        one = self.measure(5.0, 3.5)
        self.assertAlmostEqual(one["air"], 1.5, places=3)
        self.assertTrue(hanging_parts.verdict([one], 0.1, 0.5)[0]["hangs"])

    def test_a_part_in_higher_land_is_buried_by_the_rise(self):
        one = self.measure(5.0, 7.0)
        self.assertAlmostEqual(one["buried"], 2.0, places=3)
        self.assertTrue(hanging_parts.verdict([one], 0.1, 0.5)[0]["deep"])

    def test_the_scale_of_the_gem_moves_the_foot_with_its_bed(self):
        ground = lambda x, z: np.full_like(np.asarray(x, dtype=float), 4.0)
        found = hanging_parts.measure_row(row(4.0, 2.0), self.pieces, self.dir.name, ground)
        self.assertAlmostEqual(found[0]["air"], 0.0, places=3)


if __name__ == "__main__":
    unittest.main()
