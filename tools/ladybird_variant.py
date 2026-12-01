#!/usr/bin/env python3
"""Paints the ladybird stand-in for spiders (FEAT.10) from the rigged Tripo beetle.

The user, 2026-10-17: spiders may be drawn as ladybirds, made by repainting the beetle we already have, "a muted red
shell with black spots, not cartoon bright". The beetle's mesh, rig and clips are kept byte for byte; only its one
embedded texture is replaced. Each texel is carried back through its triangle to the point of the body it colours, so
the shell and its spots are laid out on the body itself and not on the texture's patchwork:

  the shell     the top-facing part of the body behind the head: muted red, the beetle's own shading kept
  the spots     seven round black spots on the shell (a seven-spot ladybird), mirrored across the middle line
  the patches   two pale patches on the black pronotum behind the head, as a ladybird has
  the rest      head, legs and underside: near black, the beetle's own shading kept

    python3 tools/ladybird_variant.py [--preview=PATH]

writes assets/creatures/tripo/Ladybird_Tripo.glb (no "beetle" in the name, so the catalogue's crawlers never pick it)
and, with --preview, a top-down picture of the painted body for checking it without opening the game.
"""

import argparse
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets/creatures/tripo/Beetle_Tripo.glb"
TARGET = ROOT / "assets/creatures/tripo/Ladybird_Tripo.glb"

# Muted, earthy (the project's look): a madder red and a soot black, both taken down by the beetle's own shading.
SHELL = np.array([132, 50, 38], dtype=np.float32)
SPOT = np.array([30, 26, 24], dtype=np.float32)
REST = np.array([38, 34, 31], dtype=np.float32)
PATCH = np.array([150, 140, 118], dtype=np.float32)
# The body faces +z, up is +y (the head bones stand at z 0.047 to 0.062, the body spans z -0.073 to 0.073).
HEAD_Z = 0.020
SHELL_MIN_Y = 0.026
SHELL_MIN_NORMAL_Y = 0.35
SHELL_HALF_WIDTH = 0.050
# The two pale patches either side of the black pronotum, behind the head: (x, z, radius), mirrored.
PATCHES = [(0.025, 0.029, 0.0062)]
# The seven spots, (x, z, radius) in the body's own units: one on the middle line at the front, three a side.
SPOTS = [(0.0, 0.0155, 0.0075),
         (0.021, 0.004, 0.0085), (0.026, -0.016, 0.0095), (0.014, -0.044, 0.0085)]


def read_glb(path):
    data = path.read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + length])
    binary = data[20 + length + 8:]
    return doc, binary


def accessor(doc, binary, index):
    acc = doc["accessors"][index]
    view = doc["bufferViews"][acc["bufferView"]]
    width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[acc["type"]]
    kind = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5125: np.uint32}[acc["componentType"]]
    offset = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    return np.frombuffer(binary, dtype=kind, count=acc["count"] * width, offset=offset).reshape(acc["count"], width)


def colour_at(point, normal):
    """What the body is painted at `point` (x, y, z) with surface `normal`."""
    x, y, z = point
    shell = z < HEAD_Z and y > SHELL_MIN_Y and normal[1] > SHELL_MIN_NORMAL_Y and abs(x) < SHELL_HALF_WIDTH
    if not shell:
        for px, pz, radius in PATCHES:
            if HEAD_Z <= z and y > SHELL_MIN_Y and (abs(x) - px) ** 2 + (z - pz) ** 2 < radius * radius:
                return PATCH
        return REST
    for sx, sz, radius in SPOTS:
        if (abs(x) - sx) ** 2 + (z - sz) ** 2 < radius * radius:
            return SPOT
    return SHELL


def paint(doc, binary, texture):
    prim = doc["meshes"][0]["primitives"][0]
    positions = accessor(doc, binary, prim["attributes"]["POSITION"])
    normals = accessor(doc, binary, prim["attributes"]["NORMAL"])
    uvs = accessor(doc, binary, prim["attributes"]["TEXCOORD_0"])
    triangles = accessor(doc, binary, prim["indices"]).reshape(-1, 3)
    height, width = texture.shape[:2]
    # The beetle's shading, 0.55 to 1.25 around its mean, carried onto the new colours.
    luminance = texture[..., :3].astype(np.float32).mean(axis=2)
    shade = np.clip(luminance / max(float(luminance.mean()), 1.0), 0.55, 1.25)
    target = np.empty((height, width, 3), dtype=np.float32)
    target[:] = REST
    painted = np.zeros((height, width), dtype=bool)
    # Texels a hair outside a triangle are painted too (MARGIN, in texels), so seams do not show the old colour.
    margin = 1.5
    for tri in triangles:
        uv = uvs[tri] * np.array([width, height], dtype=np.float32)
        lo = np.floor(uv.min(axis=0) - margin).astype(int).clip(0, [width - 1, height - 1])
        hi = np.ceil(uv.max(axis=0) + margin).astype(int).clip(0, [width - 1, height - 1])
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        centres = np.stack([xs.ravel() + 0.5, ys.ravel() + 0.5], axis=1)
        a, b, c = uv
        matrix = np.array([[b[0] - a[0], c[0] - a[0]], [b[1] - a[1], c[1] - a[1]]])
        if abs(np.linalg.det(matrix)) < 1e-9:
            continue
        weights = np.linalg.solve(matrix, (centres - a).T).T
        bary = np.column_stack([1.0 - weights.sum(axis=1), weights])
        scale = margin / max(float(np.abs(matrix).max()), 1.0)
        inside = (bary > -scale).all(axis=1)
        for (px, py), w in zip(centres[inside].astype(int), bary[inside]):
            w = np.clip(w, 0.0, None)
            w = w / w.sum()
            exact = (w > 0).all()
            if painted[py, px] and not exact:
                continue
            point = w @ positions[tri]
            normal = w @ normals[tri]
            target[py, px] = colour_at(point, normal / max(float(np.linalg.norm(normal)), 1e-6))
            painted[py, px] = painted[py, px] or exact
    out = np.clip(target * shade[..., None], 0, 255).astype(np.uint8)
    return out


def write_glb(doc, binary, image_bytes, path):
    image_view = doc["images"][0]["bufferView"]
    pieces = []
    offset = 0
    for index, view in enumerate(doc["bufferViews"]):
        start = view.get("byteOffset", 0)
        chunk = image_bytes if index == image_view else binary[start:start + view["byteLength"]]
        pad = (-offset) % 4
        pieces.append(b"\0" * pad)
        offset += pad
        view["byteOffset"] = offset
        view["byteLength"] = len(chunk)
        pieces.append(chunk)
        offset += len(chunk)
    body = b"".join(pieces)
    body += b"\0" * ((-len(body)) % 4)
    doc["buffers"][0]["byteLength"] = len(body)
    doc["images"][0]["name"] = "Color_ladybird"
    doc["materials"][0]["name"] = "ladybird_shell"
    doc["asset"]["extras"] = {"indemma": "Beetle_Tripo.glb repainted as a ladybird by tools/ladybird_variant.py (FEAT.10)"}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * ((-len(text)) % 4)
    total = 12 + 8 + len(text) + 8 + len(body)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, total) + struct.pack("<II", len(text), 0x4E4F534A) + text
                     + struct.pack("<II", len(body), 0x004E4942) + body)


def preview(doc, binary, texture, path, size=360):
    """A top-down picture of the painted body, each pixel the texture's colour where the topmost surface is."""
    prim = doc["meshes"][0]["primitives"][0]
    positions = accessor(doc, binary, prim["attributes"]["POSITION"])
    uvs = accessor(doc, binary, prim["attributes"]["TEXCOORD_0"])
    triangles = accessor(doc, binary, prim["indices"]).reshape(-1, 3)
    span = 0.08
    height, width = texture.shape[:2]
    picture = np.full((size, size, 3), (200, 196, 186), dtype=np.uint8)
    depth = np.full((size, size), -1.0)
    for tri in triangles:
        screen = np.array([((p[0] / span + 1) * size / 2, (1 - p[2] / span) * size / 2) for p in positions[tri]])
        a, b, c = screen
        matrix = np.array([[b[0] - a[0], c[0] - a[0]], [b[1] - a[1], c[1] - a[1]]])
        if abs(np.linalg.det(matrix)) < 1e-9:
            continue
        lo = np.floor(screen.min(axis=0)).astype(int).clip(0, size - 1)
        hi = np.ceil(screen.max(axis=0)).astype(int).clip(0, size - 1)
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        centres = np.stack([xs.ravel() + 0.5, ys.ravel() + 0.5], axis=1)
        weights = np.linalg.solve(matrix, (centres - a).T).T
        bary = np.column_stack([1.0 - weights.sum(axis=1), weights])
        inside = (bary >= 0).all(axis=1)
        for (px, py), w in zip(centres[inside].astype(int), bary[inside]):
            y = float(w @ positions[tri][:, 1])
            if y <= depth[py, px]:
                continue
            depth[py, px] = y
            uv = w @ uvs[tri]
            picture[py, px] = texture[min(int(uv[1] * height), height - 1), min(int(uv[0] * width), width - 1)]
    Image.fromarray(picture).save(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--preview", help="also write a top-down picture of the painted body here")
    args = parser.parse_args()
    doc, binary = read_glb(SOURCE)
    view = doc["bufferViews"][doc["images"][0]["bufferView"]]
    start = view.get("byteOffset", 0)
    texture = np.asarray(Image.open(io.BytesIO(binary[start:start + view["byteLength"]])).convert("RGB"))
    painted = paint(doc, binary, texture)
    encoded = io.BytesIO()
    Image.fromarray(painted).save(encoded, format="JPEG", quality=92)
    if args.preview:
        preview(doc, binary, painted, args.preview)
    write_glb(doc, binary, encoded.getvalue(), TARGET)
    print("wrote", TARGET.relative_to(ROOT), TARGET.stat().st_size, "bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
