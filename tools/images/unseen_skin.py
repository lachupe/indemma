"""Paints the grey skin of the unseen figure from a rigged body: a solid grey whose folds come from how open each part
lies to the air and from the weave of the body's own picture.

    python3 tools/images/unseen_skin.py BODY.glb BODY_PICTURE OUT.png [--size 512]
"""
import argparse
import json
import struct
import sys

import numpy as np
from PIL import Image

VOXELS = 96
RAYS = 96
REACH = 0.32
COMPONENTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}
NUMBERS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}


def read_mesh(path):
    with open(path, "rb") as body:
        raw = body.read()
    length = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + length])
    blob = raw[20 + length + 8:]

    def accessor(index):
        at = doc["accessors"][index]
        view = doc["bufferViews"][at["bufferView"]]
        kind, width = np.dtype(NUMBERS[at["componentType"]]), COMPONENTS[at["type"]]
        start = view.get("byteOffset", 0) + at.get("byteOffset", 0)
        stride = view.get("byteStride", kind.itemsize * width)
        rows = np.lib.stride_tricks.as_strided(
            np.frombuffer(blob, np.uint8, stride * (at["count"] - 1) + kind.itemsize * width, start),
            (at["count"], kind.itemsize * width), (stride, 1))
        return np.ascontiguousarray(rows).view(kind).reshape(at["count"], width)

    part = doc["meshes"][0]["primitives"][0]
    names = part["attributes"]
    return (accessor(names["POSITION"]).astype(float), accessor(names["NORMAL"]).astype(float),
            accessor(names["TEXCOORD_0"]).astype(float), accessor(part["indices"]).reshape(-1, 3).astype(int))


def filled_voxels(points, faces, low, cell, shape):
    grid = np.zeros(shape, bool)
    corners = points[faces]
    for u in np.linspace(0.0, 1.0, 9):
        for v in np.linspace(0.0, 1.0 - u, 9):
            at = corners[:, 0] * (1.0 - u - v) + corners[:, 1] * u + corners[:, 2] * v
            grid[tuple(((at - low) / cell).astype(int).T)] = True
    return grid


HOLLOW = np.array([0.17, 0.175, 0.19])
CLOTH = np.array([0.56, 0.575, 0.595])


def openness(points, normals, faces):
    height = np.ptp(points[:, 1])
    cell = height / VOXELS
    low = points.min(axis=0) - 2.0 * cell
    shape = np.ceil((points.max(axis=0) - low) / cell).astype(int) + 3
    grid = filled_voxels(points, faces, low, cell, shape)
    turn = np.arange(RAYS) * np.pi * (3.0 - 5.0 ** 0.5)
    up = 1.0 - 2.0 * (np.arange(RAYS) + 0.5) / RAYS
    side = np.sqrt(1.0 - up * up)
    rays = np.stack([np.cos(turn) * side, up, np.sin(turn) * side], axis=1)
    seen, total = np.zeros(len(points)), np.zeros(len(points))
    start = points + normals * cell * 1.8
    for ray in rays:
        weight = np.clip(normals @ ray, 0.0, None)
        free = np.ones(len(points))
        for step in np.arange(1.0, REACH * VOXELS, 1.0):
            at = ((start + ray * step * cell - low) / cell).astype(int)
            inside = np.all((at >= 0) & (at < shape), axis=1)
            hit = np.zeros(len(points), bool)
            hit[inside] = grid[tuple(at[inside].T)]
            free = np.where(hit & (free == 1.0), step / (REACH * VOXELS) * 0.6, free)
        seen += weight * free
        total += weight
    return seen / np.maximum(total, 1e-6)


def smoothed(points, faces, values, rounds=2):
    keys, same = np.unique(np.round(points, 5), axis=0, return_inverse=True)
    same = same.reshape(-1)
    shared = np.bincount(same, values, len(keys)) / np.bincount(same, minlength=len(keys))
    edges = np.concatenate([same[faces[:, [0, 1]]], same[faces[:, [1, 2]]], same[faces[:, [2, 0]]]])
    both = np.concatenate([edges, edges[:, ::-1]])
    for _ in range(rounds):
        around = np.bincount(both[:, 0], shared[both[:, 1]], len(keys)) / np.maximum(np.bincount(both[:, 0], minlength=len(keys)), 1)
        shared = 0.5 * shared + 0.5 * around
    return shared[same]


def painted(uv, faces, values, size):
    picture = np.zeros((size, size, values.shape[1]))
    filled = np.zeros((size, size), bool)
    for face in faces:
        spot = uv[face] * size - 0.5
        x0, y0 = np.maximum(np.floor(spot.min(axis=0)).astype(int), 0)
        x1, y1 = np.minimum(np.ceil(spot.max(axis=0)).astype(int), size - 1)
        (ax, ay), (bx, by), (cx, cy) = spot
        area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(area) < 1e-9 or x1 < x0 or y1 < y0:
            continue
        px, py = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        b = ((px - ax) * (cy - ay) - (cx - ax) * (py - ay)) / area
        c = ((bx - ax) * (py - ay) - (px - ax) * (by - ay)) / area
        a = 1.0 - b - c
        inside = (a >= -0.02) & (b >= -0.02) & (c >= -0.02)
        rows, columns = py[inside], px[inside]
        weights = np.stack([a[inside], b[inside], c[inside]], axis=1)
        picture[rows, columns] = weights @ values[face]
        filled[rows, columns] = True
    while not filled.all():
        total, count = np.zeros_like(picture), np.zeros((size, size))
        for down, right in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            total += np.roll(picture * filled[..., None], (down, right), (0, 1))
            count += np.roll(filled, (down, right), (0, 1))
        grown = ~filled & (count > 0)
        picture[grown] = total[grown] / count[grown][:, None]
        filled |= grown
    return picture


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("body")
    ask.add_argument("picture")
    ask.add_argument("out")
    ask.add_argument("--size", type=int, default=512)
    asked = ask.parse_args()
    points, normals, uv, faces = read_mesh(asked.body)
    air = smoothed(points, faces, openness(points, normals, faces))
    low, high = np.percentile(air, [2, 95])
    air = np.clip((air - low) / (high - low), 0.0, 1.0)
    air = painted(uv, faces, air[:, None], asked.size)[..., 0]
    cloth = Image.open(asked.picture).convert("L").resize((asked.size, asked.size), Image.LANCZOS)
    weave = np.clip((np.asarray(cloth, float) / 255.0 - 0.12) / 0.22, 0.0, 1.0)
    weave = weave * weave * (3.0 - 2.0 * weave)
    grey = HOLLOW + (CLOTH - HOLLOW) * np.clip(air * (0.55 + 0.45 * weave), 0.0, 1.0)[..., None]
    Image.fromarray(np.round(grey * 255.0).astype(np.uint8), "RGB").save(asked.out, optimize=True)
    print(f"{asked.out}: {asked.size} px, {len(points)} points, {len(faces)} faces")


if __name__ == "__main__":
    sys.exit(main())
