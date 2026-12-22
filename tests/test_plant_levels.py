"""tools/plant_levels.py: every level of a plant draws its own picture through the full model's material, and the installed levels hold
no picture of their own.

    python3 -m unittest tests.test_plant_levels
"""
import importlib.util
import io
import json
import os
import pathlib
import struct
import unittest

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
spec = importlib.util.spec_from_file_location("plant_levels", os.path.join(ROOT, "tools", "plant_levels.py"))
plant_levels = importlib.util.module_from_spec(spec)
spec.loader.exec_module(plant_levels)

QUAD = [[0, 0, 0], [1, 0, 0], [1, 1, 0], [0, 1, 0]]
CORNERS = [[0, 1], [1, 1], [1, 0], [0, 0]]
FRONT = [0, 1, 2, 0, 2, 3]
BACK = [4, 6, 5, 4, 7, 6]


def leaves(size):
    grid = np.indices((size, size)).sum(0) * 8 // size % 2
    return Image.fromarray(np.dstack([grid * 60, 120 + grid * 100, grid * 30, np.full_like(grid, 255)]).astype(np.uint8), "RGBA")


def card(size):
    pixels = np.zeros((size, size, 4), np.uint8)
    pixels[size // 4:, size // 4:3 * size // 4] = (200, 40, 160, 255)
    return Image.fromarray(pixels, "RGBA")


def flat(size, blue=255):
    return Image.new("RGBA", (size, size), (128, 128, blue, 255))


def png(picture):
    out = io.BytesIO()
    picture.save(out, format="PNG")
    return out.getvalue()


def glb(name, colour, normal, both_sides=False, double_sided=True, uvs=CORNERS, welded=False, **material):
    points = np.array(QUAD * (2 if both_sides else 1), np.float32)
    corners = np.array(list(uvs) * (2 if both_sides else 1), np.float32)
    index = np.array(FRONT + [at - 4 if welded else at for at in BACK] if both_sides else FRONT, np.uint16)
    mixed = np.hstack([points, corners]).tobytes()
    parts = [mixed, index.tobytes(), png(colour), png(normal)]
    views, binary = [], b""
    for part in parts:
        binary += b"\0" * (-len(binary) % 4)
        views.append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(part)})
        binary += part
    views[0]["byteStride"] = 20
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}],
           "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "TEXCOORD_0": 1}, "indices": 2, "material": 0}]}],
           "materials": [dict({"name": name, "alphaMode": "MASK", "doubleSided": double_sided, "normalTexture": {"index": 1},
                               "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}}}, **material)],
           "textures": [{"source": 0}, {"source": 1}],
           "images": [{"name": "c", "bufferView": 2, "mimeType": "image/png"}, {"name": "n", "bufferView": 3, "mimeType": "image/png"}],
           "accessors": [{"bufferView": 0, "componentType": 5126, "type": "VEC3", "count": len(points), "min": [0, 0, 0], "max": [1, 1, 0]},
                         {"bufferView": 0, "byteOffset": 12, "componentType": 5126, "type": "VEC2", "count": len(points)},
                         {"bufferView": 1, "componentType": 5123, "type": "SCALAR", "count": len(index)}],
           "bufferViews": views, "buffers": [{"byteLength": len(binary)}]}
    text = json.dumps(doc).encode()
    text += b" " * (-len(text) % 4)
    binary += b"\0" * (-len(binary) % 4)
    return (struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(binary)) + struct.pack("<II", len(text), 0x4E4F534A) + text
            + struct.pack("<II", len(binary), 0x004E4942) + binary)


def drawn(model, sheet, across, down):
    uvs = model.read(1)[:4].astype(np.float64)
    top = uvs[3] + (uvs[2] - uvs[3]) * across
    low = uvs[0] + (uvs[1] - uvs[0]) * across
    at = (top + (low - top) * down) * sheet.size
    return np.array(sheet.getpixel((int(at[0]), int(at[1]))), int)


SPOTS = [(x, y) for x in (0.03, 0.3, 0.5, 0.7, 0.97) for y in (0.03, 0.3, 0.6, 0.97)]


OUTLINE_CELLS = 12
OUTLINE_KEPT = 0.8


def corners(model, primitive, attribute):
    return model.read(primitive["attributes"][attribute])[model.read(primitive["indices"]).reshape(-1, 3).astype(int)].astype(np.float64)


def extent(model):
    points = [model.read(primitive["attributes"]["POSITION"]) * node.get("scale", [1, 1, 1]) + node.get("translation", [0, 0, 0])
              for node in model.doc["nodes"] if "mesh" in node for primitive in model.doc["meshes"][node["mesh"]]["primitives"]]
    return float(np.ptp(np.concatenate(points), axis=0).max())


def drawn_points(model, full, step):
    found = []
    names = [material["name"] for material in full.doc["materials"]]
    for node in model.doc["nodes"]:
        for primitive in model.doc["meshes"][node["mesh"]]["primitives"] if "mesh" in node else []:
            faces = corners(model, primitive, "POSITION") * node.get("scale", [1, 1, 1]) + node.get("translation", [0, 0, 0])
            uvs = corners(model, primitive, "TEXCOORD_0")
            whole = names.index(model.doc["materials"][primitive["material"]]["name"])
            material = full.doc["materials"][whole]
            alpha = np.asarray(full.picture(full.sheet(whole, "color")))[..., 3] / 255.0
            cutoff = material.get("alphaCutoff", 0.5) if material.get("alphaMode") == "MASK" else 0.0
            parts = np.ceil(np.linalg.norm(faces - np.roll(faces, 1, 1), axis=2).max(1) / step).astype(int).clip(1)
            for count in np.unique(parts):
                along, up = np.nonzero(np.add.outer(np.arange(count), np.arange(count)) < count)
                shares = np.stack([along + 1 / 3, up + 1 / 3], 1) / count
                shares = np.column_stack([1.0 - shares.sum(1), shares])
                spots, at = (np.einsum("sk,tkc->tsc", shares, of[parts == count]).reshape(-1, of.shape[2]) for of in (faces, uvs))
                across, down = ((at % 1.0) * alpha.shape[::-1]).astype(int).T
                found.append(spots[alpha[down % alpha.shape[0], across % alpha.shape[1]] >= cutoff])
    return np.concatenate(found)


def outline_kept(full, level):
    step = extent(full) / OUTLINE_CELLS
    whole, coarse = (np.floor(drawn_points(model, full, step / 4) / step).astype(int) for model in (full, level))
    kept = []
    for axes in ([0, 1], [2, 1], [0, 2]):
        wanted, got = (set(map(tuple, np.unique(cells[:, axes], axis=0))) for cells in (whole, coarse))
        kept.append(len(wanted & got) / len(wanted))
    return min(kept)


class PlantLevels(unittest.TestCase):
    def packed(self, *files):
        return [plant_levels.Model(data) for data in plant_levels.pack(list(files))]

    def assert_draws(self, model, sheet, picture):
        for x, y in SPOTS:
            want = np.array(picture.getpixel((int(x * picture.width), int(y * picture.height))), int)
            self.assertLessEqual(np.abs(drawn(model, sheet, x, y) - want).max(), 2, "at %s, %s" % (x, y))

    def test_a_far_card_draws_its_own_picture_from_the_full_models_sheet(self):
        full, near, far = self.packed(glb("heath", leaves(256), flat(128)), glb("heath_lod1", leaves(128), flat(64)),
                                      glb("heath_far", card(128), flat(64, 90)))
        sheet = full.picture(full.sheet(0, "color"))
        self.assert_draws(full, sheet, leaves(256))
        self.assert_draws(near, sheet, leaves(256))
        self.assert_draws(far, sheet, card(128))
        normals = full.picture(full.sheet(0, "normal"))
        self.assert_draws(full, normals, flat(128))
        self.assert_draws(far, normals, flat(64, 90))

    def test_normal_sheets_of_other_shares_line_up_with_the_colour(self):
        full, far = self.packed(glb("heath", leaves(256), flat(64)), glb("heath_far", card(128), flat(64, 90)))
        normals = full.picture(full.sheet(0, "normal"))
        self.assertEqual(normals.width * 2, full.picture(full.sheet(0, "color")).width)
        self.assert_draws(full, normals, flat(64))
        self.assert_draws(far, normals, flat(64, 90))

    def test_levels_of_one_picture_keep_the_sheet_as_it_is(self):
        source = glb("hazel_0", leaves(256), flat(128))
        full, near = self.packed(source, glb("hazel_1", leaves(128), flat(64)))
        self.assertEqual(full.image_bytes(0), plant_levels.Model(source).image_bytes(0))
        np.testing.assert_array_equal(full.read(1), plant_levels.Model(source).read(1))
        self.assert_draws(near, full.picture(0), leaves(256))

    def test_a_level_holds_no_picture_and_bears_the_full_models_names(self):
        full, near, far = self.packed(glb("heath_0", leaves(64), flat(32)), glb("heath_1", leaves(32), flat(16)), glb("heath_far", card(64), flat(32)))
        for level in (near, far):
            self.assertEqual([m["name"] for m in level.doc["materials"]], ["heath_0"])
            self.assertFalse({"images", "textures", "samplers"} & set(level.doc))
            self.assertNotIn("Texture", json.dumps(level.doc["materials"]))
            self.assertEqual(len(level.doc["bufferViews"]), 2)

    def test_the_sides_of_a_card_move_apart_each_to_its_own_side(self):
        _full, far = self.packed(glb("heath", leaves(64), flat(32)), glb("heath_far", card(64), flat(32), both_sides=True, double_sided=False))
        depth = far.read(0)[:, 2]
        self.assertTrue((depth[:4] > 0.0).all() and (depth[4:] < 0.0).all(), depth)
        self.assertEqual(far.doc["accessors"][0]["max"][2], float(depth.max()))

    def test_a_card_made_for_two_sides_stays_where_it_is(self):
        _full, far = self.packed(glb("heath", leaves(64), flat(32)), glb("heath_far", card(64), flat(32)))
        self.assertEqual(set(far.read(0)[:, 2]), {0.0})

    def test_it_refuses_what_one_material_cannot_draw(self):
        full = glb("heath", leaves(64), flat(32))
        repeated = [[0, 3], [3, 3], [3, 0], [0, 0]]
        for why, level in (("another name", glb("moss_far", card(64), flat(32))),
                           ("another tint", glb("heath_far", card(64), flat(32), pbrMetallicRoughness={"baseColorTexture": {"index": 0}, "baseColorFactor": [1, 0, 0, 1]})),
                           ("another cutoff", glb("heath_far", card(64), flat(32), alphaCutoff=0.2)),
                           ("two sides on one set of points", glb("heath_far", card(64), flat(32), both_sides=True, double_sided=False, welded=True)),
                           ("a repeated sheet", glb("heath_far", card(64), flat(32), uvs=repeated))):
            with self.subTest(why), self.assertRaises(plant_levels.Refused):
                plant_levels.pack([full, level])

    def test_a_level_that_draws_the_clear_part_of_its_sheet_loses_the_outline(self):
        solid = [[0, 0.4], [0.1, 0.4], [0.1, 0.3], [0, 0.3]]
        clear = [[0.75, 0.99], [1, 0.99], [1, 0.75], [0.75, 0.75]]
        sheet = Image.new("RGBA", (64, 64), (60, 120, 40, 255))
        sheet.paste((60, 120, 40, 0), (32, 32, 64, 64))
        full, near, shards = self.packed(glb("heath", sheet, flat(32), uvs=solid, alphaMode="MASK"),
                                         glb("heath_1", sheet, flat(32), uvs=solid, alphaMode="MASK"),
                                         glb("heath_2", sheet, flat(32), uvs=clear, alphaMode="MASK"))
        self.assertEqual(outline_kept(full, near), 1.0)
        self.assertLess(outline_kept(full, shards), OUTLINE_KEPT)


class InstalledLevels(unittest.TestCase):
    def test_installed_levels_bring_no_picture_or_material_and_keep_the_outline(self):
        with open(os.path.join(ROOT, "data", "props", "imported_pieces.json"), encoding="utf-8") as file:
            pieces = json.load(file)["pieces"]
        seen = 0
        for piece, row in pieces.items():
            paths = [os.path.join(ROOT, path.removeprefix("res://")) for path in [row.get("path", "")] + row.get("lod", [])]
            if not row.get("lod") or not all(os.path.isfile(path) for path in paths):
                continue
            seen += 1
            full, *levels = [plant_levels.Model(pathlib.Path(path).read_bytes()) for path in paths]
            names = {material["name"] for material in full.doc["materials"]}
            for path, level in zip(row["lod"], levels, strict=True):
                self.assertFalse(level.doc.get("images"), "%s: %s holds a picture; install it with tools/plant_levels.py" % (piece, path))
                self.assertLessEqual({m["name"] for m in level.doc["materials"]}, names, "%s: %s" % (piece, path))
                self.assertGreaterEqual(outline_kept(full, level), OUTLINE_KEPT, "%s: %s draws too little of the full model's outline" % (piece, path))
        if not seen:
            self.skipTest("no piece with authored levels is installed here")


if __name__ == "__main__":
    unittest.main()
