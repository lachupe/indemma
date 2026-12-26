"""tools/plant_levels.py: every level of a plant draws its own picture through the full model's material, and the installed levels hold
no picture of their own. The full model's pictures beside it are the ones in it. A level's solid parts look the same with back faces left out, as the game draws them.

    python3 -m unittest tests.test_plant_levels
"""
import contextlib
import importlib.util
import io
import json
import os
import pathlib
import struct
import tempfile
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


def twigs(size, column):
    pixels = np.zeros((size, size, 4), np.uint8)
    pixels[:, column] = (200, 40, 160, 255)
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
            whole = names.index(model.doc["materials"][primitive["material"]]["name"])
            material = full.doc["materials"][whole]
            sheet = full.sheet(whole, "color")
            alpha = np.ones((1, 1)) if sheet is None else np.asarray(full.picture(sheet))[..., 3] / 255.0
            uvs = np.zeros_like(faces[..., :2]) if sheet is None else corners(model, primitive, "TEXCOORD_0")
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

    def test_two_sparse_card_pictures_each_keep_their_own(self):
        full, near, far = self.packed(glb("heath", leaves(256), flat(128)), glb("heath_lod1", twigs(128, 10), flat(64)),
                                      glb("heath_far", twigs(128, 70), flat(64, 90)))
        sheet = full.picture(full.sheet(0, "color"))
        for model, column in ((near, 10), (far, 70)):
            np.testing.assert_array_equal(drawn(model, sheet, (column + 0.5) / 128, 0.5), (200, 40, 160, 255))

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

    def test_the_pictures_beside_the_model_are_the_ones_in_it(self):
        with tempfile.TemporaryDirectory() as folder:
            place = pathlib.Path(folder)
            (place / "full.glb").write_bytes(glb("heath", leaves(64), flat(32)))
            (place / "far.glb").write_bytes(glb("heath_far", card(64), flat(32)))
            (place / "Heath_heath_levels_color.png").write_bytes(png(leaves(64)))
            (place / "Heath_heath_levels_color.png.import").write_text("kept")
            with contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(plant_levels.main([str(place / "full.glb"), str(place / "far.glb"), "--to=%s" % (place / "Heath")]), 0)
            full = plant_levels.Model((place / "Heath.glb").read_bytes())
            images = full.doc["images"]
            self.assertEqual({p.name for p in place.glob("Heath_*.png")}, {"Heath_%s.png" % image["name"] for image in images})
            for number, image in enumerate(images):
                self.assertEqual((place / ("Heath_%s.png" % image["name"])).read_bytes(), full.image_bytes(number))
            self.assertEqual((place / "Heath_heath_levels_color.png.import").read_text(), "kept")

    def test_a_picture_is_named_as_godot_reads_it_or_refused(self):
        def named(*pictures):
            model = plant_levels.Model(glb("heath", leaves(64), flat(32)))
            for image, given in zip(model.doc["images"], pictures, strict=True):
                image.clear()
                image.update(given, bufferView=2)
            return model
        jpeg, picture = {"mimeType": "image/jpeg"}, {"name": "n", "mimeType": "image/png"}
        self.assertEqual(set(named({"name": "c", **jpeg}, picture).picture_files()), {"c.jpg", "n.png"})
        for name in ("", "Material.001", "sheets/c", "sheets\\c", "c:1", "n"):
            with self.assertRaises(plant_levels.Refused, msg=name):
                named({"name": name, **jpeg}, picture).picture_files()
        for other in (jpeg, {"name": "c"}, {"name": "c", "mimeType": "image/webp"}):
            with self.assertRaises(plant_levels.Refused):
                named(other, picture).picture_files()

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


def turned(points, degrees):
    a = np.radians(degrees)
    return points @ np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]])


SHEET = np.array([[-1, 0, 0.2], [1, 0, 0.2], [1, 1.5, -0.2], [-1, 1.5, -0.2]], float)
BODY = np.array([[-1, 0, 0], [1, 0, 0.4], [1, 1.5, 0], [-1, 1.5, 0.4]], float)


def solid(corners, faces, turns=(0, 70, 200), **material):
    points = np.concatenate([turned(corners, turn) + [0, 2 * n, 0] for n, turn in enumerate(turns)]).astype(np.float32)
    index = np.concatenate([np.array(faces, np.uint16).ravel() + len(corners) * n for n in range(len(turns))]).astype(np.uint16)
    uvs = np.zeros((len(points), 2), np.float32)
    binary = points.tobytes() + uvs.tobytes() + index.tobytes()
    binary += b"\0" * (-len(binary) % 4)
    doc = {"asset": {"version": "2.0"}, "nodes": [{"mesh": 0}],
           "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "TEXCOORD_0": 1}, "indices": 2, "material": 0}]}],
           "materials": [dict({"name": "oak", "doubleSided": True}, **material)],
           "accessors": [{"bufferView": 0, "componentType": 5126, "type": "VEC3", "count": len(points),
                          "min": points.min(0).tolist(), "max": points.max(0).tolist()},
                         {"bufferView": 1, "componentType": 5126, "type": "VEC2", "count": len(points)},
                         {"bufferView": 2, "componentType": 5123, "type": "SCALAR", "count": len(index)}],
           "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": points.nbytes},
                           {"buffer": 0, "byteOffset": points.nbytes, "byteLength": uvs.nbytes},
                           {"buffer": 0, "byteOffset": points.nbytes + uvs.nbytes, "byteLength": index.nbytes}],
           "buffers": [{"byteLength": len(binary)}]}
    text = json.dumps(doc).encode()
    text += b" " * (-len(text) % 4)
    return (struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(binary)) + struct.pack("<II", len(text), 0x4E4F534A) + text
            + struct.pack("<II", len(binary), 0x004E4942) + binary)


ONE_SIDE = [[0, 1, 2], [0, 2, 3]]
TWO_SIDES = ONE_SIDE + [[0, 2, 1], [0, 3, 2]]
CLOSED = [[0, 1, 3], [1, 2, 3], [0, 2, 1], [0, 3, 2]]


class BackFaces(unittest.TestCase):
    def shares(self, data):
        triangles = plant_levels.solid_triangles(plant_levels.Model(data))
        return {(lift, turn): np.divide(*(cells.sum() for cells in plant_levels.drawn_cells(triangles, lift, turn)))
                for lift in (4, 40) for turn in range(0, 360, 45)}

    def test_a_sheet_with_a_back_and_a_closed_body_draw_the_same_area_without_back_faces(self):
        for name, corners, faces in (("a back", SHEET, TWO_SIDES), ("closed", BODY, CLOSED)):
            for view, share in self.shares(solid(corners, faces)).items():
                with self.subTest(name, view=view):
                    self.assertGreaterEqual(share, 0.99)

    def test_a_one_sided_sheet_loses_area_from_eye_level_and_from_above(self):
        shares = self.shares(solid(SHEET, ONE_SIDE))
        for lift in (4, 40):
            self.assertLess(min(share for view, share in shares.items() if view[0] == lift), 0.8)

    def test_no_level_of_a_solid_material_is_packed_one_sided(self):
        full = solid(BODY, CLOSED)
        with self.assertRaisesRegex(plant_levels.Refused, "back faces"):
            plant_levels.pack([full, solid(SHEET, ONE_SIDE)])
        self.assertEqual(len(plant_levels.pack([full, solid(SHEET, TWO_SIDES), solid(BODY, CLOSED)])), 3)

    def test_a_cut_out_material_is_drawn_from_both_sides_and_passes(self):
        masked = {"alphaMode": "MASK"}
        self.assertEqual(len(plant_levels.pack([solid(BODY, CLOSED, **masked), solid(SHEET, ONE_SIDE, **masked)])), 2)


def opened(path):
    """The model of the file and the pictures it names beside itself (a house part's shared stone), which are no part of it."""
    data = pathlib.Path(path).read_bytes()
    length = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + length])
    named = [image["uri"] for image in doc.get("images", []) if "uri" in image]
    if named and len(named) == len(doc["images"]):
        del doc["images"]
        text = json.dumps(doc).encode()
        text += b" " * (-len(text) % 4)
        data = data[:12] + struct.pack("<I", len(text)) + data[16:20] + text + data[20 + length:]
    model = plant_levels.Model(data)
    model.pictures.update({at: pathlib.Path(path).with_name(name).read_bytes() for at, name in enumerate(named)})
    return model, set(named)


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
            (full, beside), *shared = [opened(path) for path in paths]
            levels = [level for level, _ in shared]
            for path, (_, named) in zip(row["lod"], shared, strict=True):
                self.assertLessEqual(named, beside, "%s: %s names a picture the full model does not" % (piece, path))
            names = {material["name"] for material in full.doc["materials"]}
            for path, level in zip(row["lod"], levels, strict=True):
                self.assertFalse(level.doc.get("images"), "%s: %s holds a picture; install it with tools/plant_levels.py" % (piece, path))
                self.assertLessEqual({m["name"] for m in level.doc["materials"]}, names, "%s: %s" % (piece, path))
                self.assertGreaterEqual(outline_kept(full, level), OUTLINE_KEPT, "%s: %s draws too little of the full model's outline" % (piece, path))
                self.assertGreaterEqual(plant_levels.least_facing(level), plant_levels.LEAST_FACING,
                                        "%s: %s has sheets without a back, and the game draws no back faces" % (piece, path))
        if not seen:
            self.skipTest("no piece with authored levels is installed here")


if __name__ == "__main__":
    unittest.main()
