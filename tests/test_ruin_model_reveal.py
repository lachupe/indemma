import json
import os
import struct
import unittest

import numpy as np

from tools import house_models

FORMATS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}
THICKEST_WALL = 0.6


def path_of(name):
    return os.path.join(house_models.OUT, name + ".glb")


def present(name):
    if not os.path.exists(path_of(name)):
        return False
    with open(path_of(name), "rb") as handle:
        return handle.read(4) == b"glTF"


def meshes(path):
    with open(path, "rb") as handle:
        data = handle.read()
    length = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + length])
    blob = data[28 + length:]

    def read(index):
        accessor = doc["accessors"][index]
        view = doc["bufferViews"][accessor["bufferView"]]
        kind = np.dtype(FORMATS[accessor["componentType"]])
        width = WIDTHS[accessor["type"]]
        stride = view.get("byteStride") or width * kind.itemsize
        start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        rows = [np.frombuffer(blob, kind, width, start + stride * row) for row in range(accessor["count"])]
        return np.array(rows)

    out = {}
    for node in doc["nodes"]:
        if "mesh" not in node:
            continue
        shift = np.array(node.get("translation", [0, 0, 0]))
        places, uvs = [], []
        for part in doc["meshes"][node["mesh"]]["primitives"]:
            corners = read(part["indices"]).reshape(-1, 3)
            places.append((read(part["attributes"]["POSITION"]) + shift)[corners])
            uvs.append(read(part["attributes"]["TEXCOORD_0"])[corners])
        out[node["name"]] = (np.concatenate(places), np.concatenate(uvs))
    return out


def hits_from_the_front(triangles, x, y):
    a, b, c = triangles[:, 0], triangles[:, 1], triangles[:, 2]
    ab, ac = b - a, c - a
    area = ab[:, 0] * ac[:, 1] - ab[:, 1] * ac[:, 0]
    solid = np.abs(area) > 1e-10
    a, ab, ac, area = a[solid], ab[solid], ac[solid], area[solid]
    px, py = x - a[:, 0], y - a[:, 1]
    u = (px * ac[:, 1] - py * ac[:, 0]) / area
    v = (ab[:, 0] * py - ab[:, 1] * px) / area
    inside = (u >= 0) & (v >= 0) & (u + v <= 1)
    return sorted((a[:, 2] + u * ab[:, 2] + v * ac[:, 2])[inside], reverse=True)


def wall_beside(triangles, door):
    deepest = 0.0
    for side in (-1, 1):
        x = door["at"] + side * (door["width"] / 2 + 0.1)
        for y in (0.5, 1.0, 1.5):
            hits = hits_from_the_front(triangles, x, y)
            behind = [hits[0] - z for z in hits[1:] if 0.02 < hits[0] - z <= THICKEST_WALL]
            deepest = max([deepest] + behind[:1])
    return deepest


class RuinModelReveal(unittest.TestCase):
    def setUp(self):
        self.ruins = [name for name in house_models.MODELS if house_models.ruin(name)]
        self.assertTrue(self.ruins)
        if not all(present(name) for name in self.ruins):
            self.skipTest("skipped: model files missing")

    def test_no_face_of_a_ruin_lies_on_one_texel(self):
        for name in self.ruins:
            for node, (_places, uvs) in meshes(path_of(name)).items():
                flat = int((np.ptp(uvs, axis=1).max(axis=1) < 1e-6).sum())
                self.assertEqual(flat, 0, "%s %s: faces painted with a single texel" % (name, node))

    def test_the_frame_of_a_ruins_doorway_goes_no_deeper_than_its_wall(self):
        for name in self.ruins:
            door = house_models.MODELS[name]["door"]
            parts = meshes(path_of(name))
            leaf = np.concatenate([places for node, (places, _uvs) in parts.items() if node.startswith("leaf_")])
            shell = np.concatenate([places for node, (places, _uvs) in parts.items() if not node.startswith("leaf_")])
            front = leaf[..., 2].max() + house_models.LOOK[door["leaf"]]["recess"]
            normal = np.cross(shell[:, 1] - shell[:, 0], shell[:, 2] - shell[:, 0])
            sideways = np.abs(normal[:, 0]) > 0.9 * np.linalg.norm(normal, axis=1)
            frame = np.zeros(len(shell), dtype=bool)
            for side in (-1, 1):
                jamb = door["at"] + side * door["width"] / 2
                frame |= sideways & (np.abs(shell[..., 0] - jamb) < 0.002).all(axis=1) & (shell[..., 2].max(axis=1) >= front - 0.1)
            self.assertTrue(frame.any(), "%s: no frame found at the doorway" % name)
            limit = min(leaf[..., 2].min(), front - wall_beside(shell, door))
            self.assertGreaterEqual(shell[frame][..., 2].min(), limit - 0.02, "%s: the doorway's frame reaches behind the wall" % name)


if __name__ == "__main__":
    unittest.main()
