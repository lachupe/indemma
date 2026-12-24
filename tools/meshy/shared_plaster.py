#!/usr/bin/env python3
"""Gives a plain wall panel the plaster of the windowed panel of its kit, so that bays of the two stand side by side as one wall.

    python3 tools/meshy/shared_plaster.py --input PLAIN.glb --donor WINDOWED.glb --output OUT.glb [--low LOW.glb]
        [--band 0.84,3.78] [--window 0.65] [--ends 1.96]

Both panels stand as the kits' pieces do: x along the wall round 0, y up, one mesh, one material, one embedded base-colour picture.
The plain panel's plaster is its large faces (FACE_AREA and more) that look along z. Meshy gives such a face few texels and no
grain. The tool squeezes the panel's own picture into the upper OLD_ROWS rows, lays under it one picture of the donor's plaster for
the front and one for the back, and points the large faces' UVs there; every other face keeps its picture, and positions, normals,
indices and material stay byte for byte.

The donor's plaster is read by place: the same height, x mirrored, so the plain panel's end shows what the donor's end beside it shows
and the joint falls on one tone. --band is the height of clean plaster on the donor, --window half the width of its window with the
frame (filled from the plaster beside it), --ends how far the clean plaster reaches from the middle.

OUT and LOW (the 256 px variant of data/meshy_texture_variants.json) are written beside themselves and renamed into place, with their
extracted pictures, so a hard link to another checkout's copy is never written through. The input is the kept original
(keep/meshy/<job>/), never the output (tools/write_guard.py). Afterwards: `tools/store.sh push --only=wallkits,texture_variants`,
then `tools/store.sh provenance --record`.
"""
import argparse
import io
import json
import os
import pathlib
import struct
import sys
import tempfile

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import texture_variants  # noqa: E402
import write_guard  # noqa: E402

SIZE = 1024
LOW_SIZE = 256
OLD_ROWS = 714
PANEL_TOP = 718
MARGIN = 4
FACE_AREA = 1.0
FACING = 0.9
FEATHER = 0.15
OUTLIER = 10.0
QUALITY = 92


class Panel:
    def __init__(self, path):
        data = pathlib.Path(path).read_bytes()
        length = struct.unpack_from("<I", data, 12)[0]
        self.doc = json.loads(data[20:20 + length])
        self.binary = bytearray(data[28 + length:])
        primitives = [p for mesh in self.doc["meshes"] for p in mesh["primitives"]]
        if len(primitives) != 1 or len(self.doc["images"]) != 1:
            sys.exit(f"shared_plaster.py: {path} is not one mesh with one picture")
        self.uv_accessor = primitives[0]["attributes"]["TEXCOORD_0"]
        self.points = self.values(primitives[0]["attributes"]["POSITION"]).astype(float)
        self.uvs = self.values(self.uv_accessor).astype(float)
        self.faces = self.values(primitives[0]["indices"]).reshape(-1, 3).astype(int)
        view = self.doc["bufferViews"][self.doc["images"][0]["bufferView"]]
        start = view.get("byteOffset", 0)
        self.picture = Image.open(io.BytesIO(self.binary[start:start + view["byteLength"]])).convert("RGB")
        corners = self.points[self.faces]
        cross = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
        double = np.linalg.norm(cross, axis=1)
        self.areas = double / 2
        self.facing = cross[:, 2] / np.maximum(double, 1e-12)

    def place(self, accessor):
        entry = self.doc["accessors"][accessor]
        view = self.doc["bufferViews"][entry["bufferView"]]
        return entry, view.get("byteOffset", 0) + entry.get("byteOffset", 0), view.get("byteStride")

    def values(self, accessor):
        entry, start, stride = self.place(accessor)
        kind = {5123: "<u2", 5125: "<u4", 5126: "<f4"}[entry["componentType"]]
        width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[entry["type"]]
        if stride not in (None, np.dtype(kind).itemsize * width):
            sys.exit("shared_plaster.py: interleaved vertices are not read")
        return np.frombuffer(self.binary, kind, entry["count"] * width, start).reshape(entry["count"], width)

    def set_uvs(self, uvs):
        _entry, start, _stride = self.place(self.uv_accessor)
        data = uvs.astype("<f4").tobytes()
        self.binary[start:start + len(data)] = data

    def write(self, path):
        text = json.dumps(self.doc, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(self.binary)) +
                         struct.pack("<II", len(text), 0x4E4F534A) + text +
                         struct.pack("<II", len(self.binary), 0x004E4942) + self.binary)


def plaster_faces(panel, side):
    return np.flatnonzero((panel.facing * side > FACING) & (panel.areas >= FACE_AREA))


def seen(panel, side, xs, ys):
    """The panel's colours at the points xs by ys, looked at along z from `side`; NaN where nothing stands."""
    texels = np.asarray(panel.picture).astype(float)
    height, width = texels.shape[:2]
    depth = np.full((len(ys), len(xs)), -np.inf)
    colours = np.full((len(ys), len(xs), 3), np.nan)
    for face in np.flatnonzero(panel.facing * side > 0):
        a, b, c = panel.points[panel.faces[face]]
        span = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        columns = np.flatnonzero((xs >= min(a[0], b[0], c[0])) & (xs <= max(a[0], b[0], c[0])))
        rows = np.flatnonzero((ys >= min(a[1], b[1], c[1])) & (ys <= max(a[1], b[1], c[1])))
        if abs(span) < 1e-12 or not len(columns) or not len(rows):
            continue
        x, y = np.meshgrid(xs[columns], ys[rows])
        first = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / span
        second = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / span
        weights = np.stack([first, second, 1 - first - second], axis=-1)
        z = weights @ np.array([a[2], b[2], c[2]]) * side
        block = np.ix_(rows, columns)
        nearer = (weights >= -1e-6).all(axis=-1) & (z > depth[block])
        uv = weights @ panel.uvs[panel.faces[face]]
        u = np.clip((uv[..., 0] % 1 * width).astype(int), 0, width - 1)
        v = np.clip((uv[..., 1] % 1 * height).astype(int), 0, height - 1)
        depth[block] = np.where(nearer, z, depth[block])
        colours[block] = np.where(nearer[..., None], texels[v, u], colours[block])
    return colours


def folded(values, low, high):
    """`values` brought between low and high by folding them back at the ends."""
    width = high - low
    return low + width - np.abs((values - low) % (2 * width) - width)


def clean(colours):
    """The picture without the hairlines of the donor's own UV joints and without holes."""
    filled = np.where(np.isnan(colours), np.nanmedian(colours, axis=(0, 1)), colours)
    smooth = np.asarray(Image.fromarray(filled.round().astype(np.uint8)).filter(ImageFilter.MedianFilter(9))).astype(float)
    odd = (np.abs(filled - smooth).max(axis=-1) > OUTLIER) | np.isnan(colours).any(axis=-1)
    return np.where(odd[..., None], smooth, filled)


def plaster(donor, side, xs, ys, band, window, ends):
    """The donor's plaster at the points xs by ys of the plain panel: x mirrored, the window filled from beside it."""
    rows = folded(ys, *band)
    across = folded(-xs, -ends, ends)
    straight = clean(seen(donor, side, across, rows))
    beside = clean(seen(donor, side, folded(across - (ends + window) / 2, -ends, -window), rows))
    weight = np.clip((window + FEATHER - np.abs(across)) / FEATHER, 0, 1)[None, :, None]
    return straight * (1 - weight) + beside * weight


def repaint(plain, donor, band, window, ends):
    """The plain panel's new picture; its large faces' UVs are moved onto it."""
    old = plain.picture.resize((SIZE, OLD_ROWS), Image.Resampling.LANCZOS)
    sheet = np.zeros((SIZE, SIZE, 3))
    sheet[:OLD_ROWS] = np.asarray(old)
    sheet[OLD_ROWS:PANEL_TOP] = sheet[OLD_ROWS - 1]
    uvs = plain.uvs.copy()
    uvs[:, 1] *= OLD_ROWS / SIZE
    wide, high = SIZE // 2, SIZE - PANEL_TOP
    for number, side in enumerate((1, -1)):
        chosen = plaster_faces(plain, side)
        mine = np.unique(plain.faces[chosen])
        if not len(mine) or np.isin(mine, np.delete(plain.faces, chosen, axis=0)).any():
            sys.exit("shared_plaster.py: the large faces are missing or share vertices with others")
        points = plain.points[mine]
        low, top = points[:, :2].min(axis=0), points[:, :2].max(axis=0)
        scale_x = (wide - 2 * MARGIN) / (top[0] - low[0])
        scale_y = (high - 2 * MARGIN) / (top[1] - low[1])
        xs = low[0] + (np.arange(wide) + 0.5 - MARGIN) / scale_x
        ys = top[1] - (np.arange(high) + 0.5 - MARGIN) / scale_y
        left = number * wide
        sheet[PANEL_TOP:, left:left + wide] = plaster(donor, side, xs, ys, band, window, ends)
        uvs[mine, 0] = (left + MARGIN + (points[:, 0] - low[0]) * scale_x) / SIZE
        uvs[mine, 1] = (PANEL_TOP + MARGIN + (top[1] - points[:, 1]) * scale_y) / SIZE
    plain.set_uvs(uvs)
    return Image.fromarray(np.clip(sheet.round(), 0, 255).astype(np.uint8))


def install(source, output, pixels):
    """The model with `pixels` as its picture, and the extracted picture, renamed into place."""
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as folder:
        made = pathlib.Path(folder) / output.name
        texture_variants.write_model(source, made, [pixels])
        for file in sorted(pathlib.Path(folder).iterdir()):
            os.replace(file, output.parent / file.name)


def pair(text):
    low, high = (float(part) for part in text.split(","))
    return low, high


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--input", required=True, type=pathlib.Path)
    parser.add_argument("--donor", required=True, type=pathlib.Path)
    parser.add_argument("--output", required=True, type=pathlib.Path)
    parser.add_argument("--low", type=pathlib.Path)
    parser.add_argument("--band", type=pair, default=(0.84, 3.78))
    parser.add_argument("--window", type=float, default=0.65)
    parser.add_argument("--ends", type=float, default=1.96)
    args = write_guard.parse(parser, sys.argv[1:] if argv is None else argv)
    plain = Panel(args.input)
    sheet = repaint(plain, Panel(args.donor), args.band, args.window, args.ends)
    data = io.BytesIO()
    sheet.save(data, format="JPEG", quality=QUALITY)
    with tempfile.TemporaryDirectory() as folder:
        moved = pathlib.Path(folder) / args.input.name
        plain.write(moved)
        install(moved, args.output, (data.getvalue(), "image/jpeg"))
        if args.low:
            install(moved, args.low, texture_variants.resize(data.getvalue(), LOW_SIZE))
    print("PLASTER", args.output, args.output.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
