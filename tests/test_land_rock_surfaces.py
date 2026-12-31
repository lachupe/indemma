"""A model that names its rock materials wears the land's rock on those only; the Wolf's Gate stands upright over its door and falls back into
its mountain; tools/meshy_kit/lean_top.py moves vertices and nothing else (fact prop.land_rock, MAPEDIT.1814)."""
# reads: none
import json
import os
import struct
import tempfile
import unittest

import numpy as np

from tools import doorway_openings, model_doors
from tools.meshy_kit import lean_top

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return json.load(handle)


def model_file(piece):
    return os.path.join(ROOT, piece["path"].replace("res://", ""))


def rows_of(value):
    if isinstance(value, dict):
        yield value
    for inner in value.values() if isinstance(value, dict) else value if isinstance(value, list) else ():
        yield from rows_of(inner)


def block(path):
    """A closed block 4 wide, 4 high and 4 deep with its top cut into squares, tallest at its back, one material, one hung leaf beside it."""
    ticks = np.linspace(-2.0, 2.0, 9)
    top = np.array([[x, 4.0 - 0.25 * (z + 2.0), z] for z in ticks for x in ticks])
    foot = top * [1, 0, 1]
    points = np.concatenate([top, foot]).astype(np.float32)
    corner = lambda row, column, under: row * 9 + column + (81 if under else 0)
    faces = []
    for row in range(8):
        for column in range(8):
            a, b, c, d = (corner(row, column, 0), corner(row + 1, column, 0), corner(row + 1, column + 1, 0), corner(row, column + 1, 0))
            faces += [[a, b, c], [a, c, d], [a + 81, c + 81, b + 81], [a + 81, d + 81, c + 81]]
    rim = [corner(0, k, 0) for k in range(8, 0, -1)] + [corner(k, 0, 0) for k in range(8)] + [corner(8, k, 0) for k in range(8)] \
        + [corner(k, 8, 0) for k in range(8, 0, -1)]
    for a, b in zip(rim, rim[1:] + rim[:1], strict=True):
        faces += [[a, a + 81, b + 81], [a, b + 81, b]]
    index = np.array(faces, dtype=np.uint16)
    normals = np.tile(np.array([0, 1, 0], np.float32), (len(points), 1))
    uvs = points[:, [0, 2]].astype(np.float32)
    chunks, views, accessors = b"", [], []
    for data, component, kind in ((points, 5126, "VEC3"), (normals, 5126, "VEC3"), (uvs, 5126, "VEC2"), (index.reshape(-1), 5123, "SCALAR")):
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(chunks), "byteLength": len(raw)})
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": len(data), "type": kind})
        chunks += raw + b"\0" * (-len(raw) % 4)
    accessors[0].update(min=points.min(0).tolist(), max=points.max(0).tolist())
    surface = {"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3, "material": 0}
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0, 1]}],
                       "nodes": [{"mesh": 0, "name": "rock"}, {"mesh": 1, "name": "leaf_x", "translation": [1.0, 2.0, 3.0]}],
                       "meshes": [{"primitives": [surface]}, {"primitives": [dict(surface, attributes=dict(surface["attributes"]))]}],
                       "materials": [{"name": "stone"}], "buffers": [{"byteLength": len(chunks)}], "bufferViews": views, "accessors": accessors}).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as handle:
        handle.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(chunks)))
        handle.write(struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(chunks), 0x004E4942) + chunks)


class NamedRock(unittest.TestCase):
    def test_a_list_names_materials_of_the_model_and_leaves_it_others(self):
        for name, piece in read("data", "props", "imported_pieces.json")["pieces"].items():
            named = piece.get("land_rock")
            if named is None or named is True:
                continue
            with self.subTest(name):
                self.assertIsInstance(named, list)
                self.assertTrue(named)
                if not os.path.isfile(model_file(piece)):
                    self.skipTest("the model is not in this checkout")
                document = doorway_openings.reader(model_file(piece))[0]
                worn = {document["materials"][s["material"]]["name"] for mesh in document["meshes"] for s in mesh["primitives"]}
                self.assertLessEqual(set(named), worn)
                self.assertTrue(worn - set(named), "a model that is rock all over says land_rock: true")


class WolfsGate(unittest.TestCase):
    def setUp(self):
        self.gem = next(r for r in rows_of(read("data", "overlays", "gems_hand.json")) if r.get("id") == "gem.goblin-town")
        self.piece = read("data", "props", "imported_pieces.json")["pieces"][self.gem["piece"]]
        if not os.path.isfile(model_file(self.piece)):
            self.skipTest("the model is not in this checkout")

    def test_it_stands_upright_over_its_door_and_falls_back(self):
        points = model_doors.nodes_tris(model_file(self.piece))[1].reshape(-1, 3)
        door = self.piece["gem"]["doors"][0]
        depth = np.ptp(points[:, 2])
        share = (points[:, 2] - points[:, 2].min()) / depth
        back, middle, front = (points[(share >= lo) & (share <= hi), 1].max() for lo, hi in ((0.0, 0.1), (0.45, 0.6), (0.75, 1.0)))
        self.assertGreater(front, door["sill"] + door["height"])
        self.assertLess(back, 0.75 * middle, "the back stands up like a wall")
        self.assertGreater(front, 0.85 * middle, "the rock over the door is lower than the top behind it")

    def test_its_rock_is_the_lands_and_its_leaves_hang_on_their_hinges(self):
        self.assertTrue(self.piece.get("land_rock"))
        placed = {n.get("name"): n.get("translation") for n in doorway_openings.reader(model_file(self.piece))[0]["nodes"]}
        for opening in self.piece["gem"]["leaves"]["openings"].values():
            for leaf in opening["nodes"]:
                np.testing.assert_allclose(placed[leaf["node"]], leaf["hinge"], atol=1e-3)


class LeanTop(unittest.TestCase):
    def test_the_top_falls_back_and_nothing_else_changes(self):
        with tempfile.TemporaryDirectory() as folder:
            source, out = os.path.join(folder, "a.glb"), os.path.join(folder, "b.glb")
            block(source)
            call = ["--input", source, "--output", out, "--top=-2:2,0:4,2:4", "--blur", "0.3", "--split", "bare", "--keep=-1:1,0:9,1:3"]
            lean_top.main(call)
            before, after = doorway_openings.reader(source), doorway_openings.reader(out)
            old, new = before[0]["meshes"][0]["primitives"], after[0]["meshes"][0]["primitives"]
            corners = lambda model, surfaces, name, width: np.concatenate(
                [model[1](s["attributes"][name], width)[model[1](s["indices"], 1).ravel()] for s in surfaces])
            points = corners(after, new, "POSITION", 3)
            self.assertEqual(len(points), len(corners(before, old, "POSITION", 3)))
            line = lambda z: points[np.abs(points[:, 2] - z) < 0.3, 1].max()
            self.assertLess(line(-2.0), line(0.0) - 1.0)
            self.assertAlmostEqual(float(points[:, 1].min()), 0.0, places=5)
            uvs = lambda model, surfaces: sorted(map(tuple, corners(model, surfaces, "TEXCOORD_0", 2).tolist()))
            self.assertEqual(uvs(after, new), uvs(before, old))
            self.assertEqual([after[0]["materials"][s["material"]]["name"] for s in new], ["stone", "bare"])
            self.assertEqual(after[0]["nodes"], before[0]["nodes"])
            leaf = lambda model: corners(model, model[0]["meshes"][1]["primitives"], "POSITION", 3)
            np.testing.assert_array_equal(leaf(after), leaf(before))
            with self.assertRaises((FileExistsError, SystemExit)):
                lean_top.main(call)


if __name__ == "__main__":
    unittest.main()
