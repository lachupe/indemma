#!/usr/bin/env python3
"""Install a plant and its authored distance levels as files that draw with one set of materials.

    python3 tools/plant_levels.py FULL.glb LEVEL1.glb [LEVEL2.glb ...] --to=assets/props/tevy-shrubs/Tevy_Bilberry_Bush

Writes <to>.glb, <to>_LOD1.glb, <to>_LOD2.glb ... and the full model's pictures as <to>_<picture name>.png or .jpg, the files
Godot draws: it writes them itself only at a model's first import (tools/texture_imports.py drops what makes it do so again).
A picture's .import file stays as it is. The game draws every level of a mesh with the full model's materials
(NatureMeshes.with_lod_blocks), so here

- a level's material takes the name of the full model's it stands for,
- a level whose sheet shows another picture (a far card's) gets a place beside the full model's sheet, and its UVs move there,
- a level file holds no pictures,
- two-sided cards made for a one-sided material move apart by SIDE_GAP of the model's size, so the side the viewer sees covers the other,
- a level's solid parts (every alphaMode but MASK) are closed or have a back: the game draws those with back faces left out, whatever
  the file's doubleSided says (Palette.shade()).

It refuses what one material cannot draw. The full model is written again too: pack a model that is installed already into a
scratch folder and copy its levels only. Then: import, tools/model_stand_ins.gd, tools/store.sh push --only=props.
"""
import argparse
import io
import json
import os
import re
import struct
import sys

import numpy as np
from PIL import Image

ALIKE = 0.15
SAMPLE = 32
GUTTER = 8
SIDE_GAP = 0.01
UV_SLACK = 1e-3
VIEW_LIFTS = (4, 40)
VIEW_TURNS = 8
VIEW_CELLS = 160
LEAST_FACING = 0.97
LEVEL_SUFFIX = re.compile(r"(_lod\d+|_far|_\d+)$")
TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
SHEETS = ("color", "normal")
PICTURE_SUFFIXES = {"image/png": ".png", "image/jpeg": ".jpg"}
PICTURE_NAME = re.compile(r"[^./\\:]+")
OTHER_SHEETS = ("occlusionTexture", "emissiveTexture")


class Refused(ValueError):
    pass


class Model:
    def __init__(self, data, folder=None):
        """The GLB `data`; the pictures it names beside itself are read in from `folder`."""
        if data[:4] != b"glTF":
            raise Refused("not a GLB file")
        length = struct.unpack_from("<I", data, 12)[0]
        self.doc = json.loads(data[20:20 + length])
        self.data = bytearray(data[28 + length:])
        self.pictures = {}
        for image in self.doc.get("images", []) if folder else ():
            if "bufferView" not in image:
                self.carry_image(image, os.path.join(folder, image.pop("uri")))
        if any("bufferView" not in image for image in self.doc.get("images", [])):
            raise Refused("a picture outside the file")
        if any("extensions" in view for view in self.doc["bufferViews"]):
            raise Refused("compressed geometry: decode it first (gltf-transform)")

    def carry_image(self, image, path):
        with open(path, "rb") as file:
            held = file.read()
        self.data += b"\0" * (-len(self.data) % 4)
        self.doc["bufferViews"].append({"buffer": 0, "byteOffset": len(self.data), "byteLength": len(held)})
        self.data += held
        image |= {"bufferView": len(self.doc["bufferViews"]) - 1, "mimeType": "image/png" if path.endswith(".png") else "image/jpeg"}

    def place(self, index):
        accessor = self.doc["accessors"][index]
        view = self.doc["bufferViews"][accessor["bufferView"]]
        size = np.dtype(TYPES[accessor["componentType"]]).itemsize * WIDTHS[accessor["type"]]
        start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        steps = np.arange(accessor["count"])[:, None] * view.get("byteStride", size)
        return accessor, start + steps + np.arange(size)[None]

    def read(self, index):
        accessor, at = self.place(index)
        raw = np.frombuffer(self.data, np.uint8)[at]
        return np.ascontiguousarray(raw).view(TYPES[accessor["componentType"]]).reshape(-1, WIDTHS[accessor["type"]]).copy()

    def write(self, index, values):
        accessor, at = self.place(index)
        if accessor["componentType"] != 5126:
            raise Refused("a %s accessor that is not float" % accessor["type"])
        values = np.asarray(values, np.float32)
        np.frombuffer(self.data, np.uint8)[at] = np.ascontiguousarray(values).view(np.uint8).reshape(len(values), -1)
        if "min" in accessor:
            accessor["min"] = [float(v) for v in values.min(0)]
            accessor["max"] = [float(v) for v in values.max(0)]

    def primitives(self, material=None):
        return [p for mesh in self.doc["meshes"] for p in mesh["primitives"] if material is None or p.get("material") == material]

    def sheet(self, material, kind):
        given = self.doc["materials"][material]
        slot = given.get("pbrMetallicRoughness", {}).get("baseColorTexture") if kind == "color" else given.get("normalTexture")
        return None if slot is None else self.doc["textures"][slot["index"]]["source"]

    def image_bytes(self, source):
        if source in self.pictures:
            return self.pictures[source]
        view = self.doc["bufferViews"][self.doc["images"][source]["bufferView"]]
        start = view.get("byteOffset", 0)
        return bytes(self.data[start:start + view["byteLength"]])

    def picture(self, source):
        return Image.open(io.BytesIO(self.image_bytes(source))).convert("RGBA")

    def set_picture(self, source, picture, name):
        out = io.BytesIO()
        picture.save(out, format="PNG")
        self.pictures[source] = out.getvalue()
        self.doc["images"][source].update({"name": name, "mimeType": "image/png"})

    def picture_files(self):
        images = self.doc.get("images", [])
        names = [image.get("name", "") for image in images]
        if len(set(names)) != len(names) or not all(PICTURE_NAME.fullmatch(name) for name in names):
            raise Refused("its pictures need a name each, without a dot (Godot drops what follows it), slash or colon: %s" % names)
        kinds = [image.get("mimeType") for image in images]
        if any(kind not in PICTURE_SUFFIXES for kind in kinds):
            raise Refused("its pictures must say that they are PNG or JPEG: %s" % kinds)
        return {name + PICTURE_SUFFIXES[kind]: self.image_bytes(index) for index, (name, kind) in enumerate(zip(names, kinds, strict=True))}

    def drop_pictures(self):
        for material in self.doc["materials"]:
            drop_slots(material)
        for key in ("textures", "images", "samplers"):
            self.doc.pop(key, None)

    def packed(self):
        views, binary, moved = [], bytearray(), {}

        def add(view, value):
            binary.extend(b"\0" * (-len(binary) % 4))
            views.append(dict(view, buffer=0, byteOffset=len(binary), byteLength=len(value)))
            binary.extend(value)
            return len(views) - 1

        for accessor in self.doc["accessors"]:
            old = accessor["bufferView"]
            if old not in moved:
                view = self.doc["bufferViews"][old]
                start = view.get("byteOffset", 0)
                moved[old] = add(view, bytes(self.data[start:start + view["byteLength"]]))
            accessor["bufferView"] = moved[old]
        for index, image in enumerate(self.doc.get("images", [])):
            image["bufferView"] = add({}, self.image_bytes(index))
        self.doc["bufferViews"] = views
        self.doc["buffers"] = [{"byteLength": len(binary)}]
        binary.extend(b"\0" * (-len(binary) % 4))
        text = json.dumps(self.doc, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        return (struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(binary)) + struct.pack("<II", len(text), 0x4E4F534A) + text
                + struct.pack("<II", len(binary), 0x004E4942) + bytes(binary))


def drop_slots(given):
    for key in list(given):
        if key.endswith("Texture"):
            del given[key]
        elif isinstance(given[key], dict):
            drop_slots(given[key])


def role(name):
    return LEVEL_SUFFIX.sub("", name)


def sample(picture):
    pixels = np.asarray(picture, np.float32) / 255.0
    pixels = np.concatenate([pixels[..., :3] * pixels[..., 3:], pixels[..., 3:]], 2)
    rows, columns = (min(SAMPLE, side) for side in pixels.shape[:2])
    down, across = pixels.shape[0] // rows, pixels.shape[1] // columns
    return pixels[:rows * down, :columns * across].reshape(rows, down, columns, across, 4).mean((1, 3))


def alike(first, second):
    small = tuple(min(a, b) for a, b in zip(first.size, second.size, strict=True))
    a, b = (sample(p if p.size == small else p.resize(small, Image.Resampling.BOX)) for p in (first, second))
    covered = np.maximum(a[..., 3], b[..., 3]).sum() * a.shape[2]
    return float(((a - b) ** 2).sum()) <= ALIKE ** 2 * float(covered)


def drawn_as(material):
    return {"tint": material.get("pbrMetallicRoughness", {}).get("baseColorFactor", [1, 1, 1, 1]),
            "alpha": material.get("alphaMode", "OPAQUE"), "cutoff": material.get("alphaCutoff", 0.5)}


def match_materials(full, level):
    names = [material["name"] for material in full.doc["materials"]]
    roles = [role(name) for name in names]
    if len(set(roles)) != len(roles):
        raise Refused("two materials of the full model stand for one: %s" % ", ".join(names))
    pairs = {}
    for index, material in enumerate(level.doc["materials"]):
        if not level.primitives(index):
            continue
        if role(material["name"]) not in roles:
            raise Refused("the level's material %s is none of the full model's (%s)" % (material["name"], ", ".join(names)))
        pairs[index] = roles.index(role(material["name"]))
        own, whole = drawn_as(material), drawn_as(full.doc["materials"][pairs[index]])
        if own != whole:
            raise Refused("the level's material %s is drawn otherwise than the full model's: %s, not %s" % (material["name"], own, whole))
    if len(set(pairs.values())) != len(pairs):
        raise Refused("two materials of a level stand for one of the full model's")
    return pairs


def uv_accessors(model, material):
    found = {p["attributes"]["TEXCOORD_0"] for p in model.primitives(material)}
    others = {p["attributes"].get("TEXCOORD_0") for p in model.primitives() if p.get("material") != material}
    if found & others:
        raise Refused("two materials share their UVs")
    return found


def move_uvs(model, material, corner, share):
    for index in uv_accessors(model, material):
        uvs = model.read(index)
        if uvs.min() < -UV_SLACK or uvs.max() > 1.0 + UV_SLACK:
            raise Refused("%s repeats its sheet, which then cannot share it" % model.doc["materials"][material]["name"])
        model.write(index, np.clip(uvs, 0.0, 1.0) * share + corner)


def side_by_side(pictures, gutter):
    width = sum(p.width + 2 * gutter for p in pictures)
    height = max(p.height for p in pictures) + 2 * gutter
    sheet = np.zeros((height, width, 4), np.uint8)
    left = 0
    for picture in pictures:
        tile = np.pad(np.asarray(picture), ((gutter, gutter), (gutter, gutter), (0, 0)), mode="edge")
        sheet[:tile.shape[0], left:left + tile.shape[1]] = tile
        left += tile.shape[1]
    return Image.fromarray(sheet, "RGBA")


def share_sheet(full, levels, material):
    whole = full.doc["materials"][material]
    tiles = [(full, material)]
    chosen = []
    for level, own in levels:
        colour = level.sheet(own, "color")
        if (colour is None) != (full.sheet(material, "color") is None):
            raise Refused("%s has a sheet in one of the full model and a level only" % whole["name"])
        fits = 0 if colour is None else next((n for n, (model, m) in enumerate(tiles)
                                              if alike(model.picture(model.sheet(m, "color")), level.picture(colour))), len(tiles))
        if fits == len(tiles):
            tiles.append((level, own))
        chosen.append(fits)
    if len(tiles) == 1:
        return
    sources = [full.sheet(material, kind) for kind in SHEETS]
    if any(key in whole for key in OTHER_SHEETS) or "metallicRoughnessTexture" in whole["pbrMetallicRoughness"]:
        raise Refused("%s has more sheets than colour and normal" % whole["name"])
    if any(full.sheet(other, kind) in sources for other in range(len(full.doc["materials"])) if other != material
           for kind in SHEETS if full.sheet(other, kind) is not None):
        raise Refused("%s shares its sheet with another material" % whole["name"])
    if any((model.sheet(m, "normal") is None) != (sources[1] is None) for model, m in tiles):
        raise Refused("%s has a normal sheet in one of the full model and a level only" % whole["name"])
    colours = [model.picture(model.sheet(m, "color")) for model, m in tiles]
    sheet = side_by_side(colours, GUTTER)
    full.set_picture(sources[0], sheet, "%s_levels_color" % role(whole["name"]))
    if sources[1] is not None:
        normals = [model.picture(model.sheet(m, "normal")) for model, m in tiles]
        ratio = max(normal.width / colour.width for normal, colour in zip(normals, colours, strict=True))
        if GUTTER * ratio != int(GUTTER * ratio):
            raise Refused("%s: normal sheets %s times the colour sheets' size" % (whole["name"], ratio))
        sized = [normal.resize((int(colour.width * ratio), int(colour.height * ratio)), Image.Resampling.LANCZOS)
                 if normal.width != colour.width * ratio else normal for normal, colour in zip(normals, colours, strict=True)]
        full.set_picture(sources[1], side_by_side(sized, int(GUTTER * ratio)), "%s_levels_normal" % role(whole["name"]))
    size = np.array(sheet.size, np.float64)
    lefts = np.cumsum([0] + [colour.width + 2 * GUTTER for colour in colours])
    spots = [(np.array([lefts[n] + GUTTER, GUTTER]) / size, np.array(colour.size) / size) for n, colour in enumerate(colours)]
    move_uvs(full, material, *spots[0])
    for (level, own), fits in zip(levels, chosen, strict=True):
        move_uvs(level, own, *spots[fits])


def part_sides(level, material):
    name, parts = level.doc["materials"][material]["name"], level.primitives(material)
    if len({primitive["attributes"]["POSITION"] for primitive in parts}) != len(parts):
        raise Refused("%s: two parts share their points" % name)
    for primitive in parts:
        index = primitive["attributes"]["POSITION"]
        points = level.read(index).astype(np.float64)
        corners = level.read(primitive["indices"]).reshape(-1, 3).astype(np.int64)
        faces = np.cross(points[corners[:, 1]] - points[corners[:, 0]], points[corners[:, 2]] - points[corners[:, 0]])
        out, most = np.zeros_like(points), np.zeros((len(points), 1))
        for corner in range(3):
            np.add.at(out, corners[:, corner], faces)
            np.add.at(most, corners[:, corner], np.linalg.norm(faces, axis=1, keepdims=True))
        long = np.linalg.norm(out, axis=1, keepdims=True)
        if (long < most * 0.5).any():
            raise Refused("%s: the two sides of a card share their points" % name)
        out = np.divide(out, long, out=np.zeros_like(out), where=long > 0)
        level.write(index, points + out * SIDE_GAP * (points.max(0) - points.min(0)).max())


def solid_triangles(model):
    found = [np.empty((0, 3, 3))]
    for primitive in model.primitives():
        if model.doc["materials"][primitive["material"]].get("alphaMode", "OPAQUE") != "MASK":
            points = model.read(primitive["attributes"]["POSITION"]).astype(np.float64)
            found.append(points[model.read(primitive["indices"]).reshape(-1, 3).astype(np.int64)])
    return np.concatenate(found)


def drawn_cells(triangles, lift, turn):
    a, e = np.radians(turn), np.radians(lift)
    right = np.array([np.cos(a), 0.0, -np.sin(a)])
    up = np.array([-np.sin(a) * np.sin(e), np.cos(e), -np.cos(a) * np.sin(e)])
    flat = np.stack([triangles @ right, triangles @ up], 2)
    low = flat.min((0, 1))
    flat = (flat - low) / max((flat.max((0, 1)) - low).max(), 1e-9) * VIEW_CELLS
    towards, both = np.zeros((2, VIEW_CELLS, VIEW_CELLS), bool)
    for corners in flat:
        first = np.maximum(np.ceil(corners.min(0) - 0.5).astype(int), 0)
        last = np.minimum(np.floor(corners.max(0) - 0.5).astype(int), VIEW_CELLS - 1)
        (ax, ay), (bx, by), (cx, cy) = corners.tolist()
        facing = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
        if (last < first).any() or abs(facing) < 1e-9:
            continue
        x = np.arange(first[0], last[0] + 1) + 0.5
        y = (np.arange(first[1], last[1] + 1) + 0.5)[:, None]
        one = ((bx - ax) * (y - ay) - (by - ay) * (x - ax)) / facing
        two = ((cx - bx) * (y - by) - (cy - by) * (x - bx)) / facing
        inside = (one >= 0) & (two >= 0) & (one + two <= 1)
        where = slice(first[1], last[1] + 1), slice(first[0], last[0] + 1)
        both[where] |= inside
        if facing > 0:
            towards[where] |= inside
    return towards, both


def least_facing(model):
    triangles = solid_triangles(model)
    if not len(triangles):
        return 1.0
    shares = []
    for lift in VIEW_LIFTS:
        for number in range(VIEW_TURNS):
            towards, both = drawn_cells(triangles, lift, number * 360.0 / VIEW_TURNS)
            shares.append(towards.sum() / max(both.sum(), 1))
    return float(min(shares))


def pack(files):
    models = [Model(data) for data in files]
    full, levels = models[0], models[1:]
    pairs = [match_materials(full, level) for level in levels]
    for material, whole in enumerate(full.doc["materials"]):
        users = [(level, own) for level, matched in zip(levels, pairs, strict=True) for own, theirs in matched.items() if theirs == material]
        share_sheet(full, users, material)
        for level, own in users:
            if whole.get("doubleSided", False) and not level.doc["materials"][own].get("doubleSided", False):
                part_sides(level, own)
    for level, matched in zip(levels, pairs, strict=True):
        for own, theirs in matched.items():
            level.doc["materials"][own]["name"] = full.doc["materials"][theirs]["name"]
        level.drop_pictures()
        share = least_facing(level)
        if share < LEAST_FACING:
            raise Refused("a level keeps %.0f %% of its outline when back faces are left out, as the game draws a solid material: "
                          "give its sheets a back" % (share * 100))
    return [model.packed() for model in models]


def replace_file(path, data):
    with open(path + ".new", "wb") as file:
        file.write(data)
    os.replace(path + ".new", path)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("files", nargs="+", metavar="GLB", help="the full model, then its levels from near to far")
    parser.add_argument("--to", required=True, help="the path of the installed files without .glb")
    given = parser.parse_args(argv)
    if len(given.files) < 2:
        parser.error("a full model and at least one level")
    sources = []
    for path in given.files:
        with open(path, "rb") as file:
            sources.append(file.read())
    try:
        made = pack(sources)
        pictures = Model(made[0]).picture_files()
    except Refused as why:
        print("plant_levels: %s: %s" % (given.to, why), file=sys.stderr)
        return 1
    for number, data in enumerate(made):
        path = given.to + ("_LOD%d.glb" % number if number else ".glb")
        replace_file(path, data)
        print("%s %d bytes (from %d)" % (path, len(data), len(sources[number])))
    for name, data in pictures.items():
        replace_file("%s_%s" % (given.to, name), data)
        print("%s_%s %d bytes" % (given.to, name, len(data)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
