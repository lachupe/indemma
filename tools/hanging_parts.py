#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import math
import os
import struct
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

CELL = 16.0
FRONT_YAW = math.pi
FOOT_SLAB = 0.15
MAX_POINTS = 600


def read_glb(path):
    with open(path, "rb") as handle:
        blob = handle.read()
    json_len = struct.unpack("<I", blob[12:16])[0]
    doc = json.loads(blob[20:20 + json_len])
    start = 20 + json_len
    bin_len = struct.unpack("<I", blob[start:start + 4])[0]
    return doc, blob[start + 8:start + 8 + bin_len]


def node_matrix(node):
    if "matrix" in node:
        return np.array(node["matrix"], dtype=np.float64).reshape(4, 4).T
    t = np.array(node.get("translation", [0, 0, 0]), dtype=np.float64)
    q = node.get("rotation", [0, 0, 0, 1])
    s = np.array(node.get("scale", [1, 1, 1]), dtype=np.float64)
    x, y, z, w = q
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m = np.eye(4)
    m[:3, :3] = r * s
    m[:3, 3] = t
    return m


def glb_vertices(path):
    doc, blob = read_glb(path)
    views, accessors = doc["bufferViews"], doc["accessors"]
    found = []

    def walk(index, parent):
        node = doc["nodes"][index]
        matrix = parent @ node_matrix(node)
        if "mesh" in node:
            for prim in doc["meshes"][node["mesh"]]["primitives"]:
                acc = accessors[prim["attributes"]["POSITION"]]
                view = views[acc["bufferView"]]
                at = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
                stride = view.get("byteStride", 12)
                if stride == 12:
                    raw = np.frombuffer(blob, dtype="<f4", count=acc["count"] * 3, offset=at).reshape(-1, 3)
                else:
                    raw = np.array([struct.unpack_from("<3f", blob, at + i * stride) for i in range(acc["count"])])
                homog = np.c_[raw.astype(np.float64), np.ones(len(raw))]
                found.append((homog @ matrix.T)[:, :3])
        for child in node.get("children", []):
            walk(child, matrix)

    for root in doc["scenes"][doc.get("scene", 0)]["nodes"]:
        walk(root, np.eye(4))
    return np.vstack(found)


def foot_of(vertices):
    low = float(vertices[:, 1].min())
    height = float(vertices[:, 1].max()) - low
    slab = vertices[vertices[:, 1] <= low + max(FOOT_SLAB, 0.02 * height)]
    if len(slab) > MAX_POINTS:
        slab = slab[np.linspace(0, len(slab) - 1, MAX_POINTS).astype(int)]
    return slab


def yaw(angle):
    c, s = math.cos(angle), math.sin(angle)
    return np.array([[c, 0.0, s], [0.0, 1.0, 0.0], [-s, 0.0, c]])


def world_points(row, part, foot, entry):
    scale = float(row.get("scale", 1.0))
    sink = float(row.get("sink", 0.0))
    cx, cy = row["centre"]
    gem_basis = yaw(FRONT_YAW + math.radians(float(row.get("turn", 0.0)))) * scale
    gem_at = np.array([cx * CELL, float(row["level"]) - sink * scale, -cy * CELL])
    drawn = float(entry.get("drawn", 0.0))
    height = float(entry.get("height", 1.0))
    piece_scale = drawn / height if drawn > 0.0 and height > 0.0 else 1.0
    local = foot * piece_scale
    local = local - np.array([0.0, float(entry.get("base", 0.0)) * piece_scale, 0.0])
    if part is not None:
        scale_p = float(part.get("scale", 1.0))
        own = float(entry.get("sink", 0.0))
        at = part["at"]
        place = np.array([-float(at[0]), sink - own * scale_p + float(part.get("rise", 0.0)), float(at[1])])
        local = (yaw(math.radians(float(part.get("turn", 0.0)))) * scale_p @ local.T).T + place
    return (gem_basis @ local.T).T + gem_at


class Ground:
    def __init__(self, folder):
        from bake.shared.world_io import WorldFolder
        world = WorldFolder(folder)
        spec = world.meta["height_fine"]
        box = world.meta["box"]
        self.grid = world.fine.astype(np.float32)
        self.west, self.north = box["west"], box["north"]
        self.per = spec["points_per_cell"]

    def at(self, x, z):
        east = np.asarray(x) / CELL
        north = -np.asarray(z) / CELL
        px = (east - (self.west - 0.5)) * self.per - 0.5
        py = ((self.north + 0.5) - north) * self.per - 0.5
        return bilinear(self.grid, px, py)


def bilinear(grid, px, py):
    cx, cy = np.floor(px), np.floor(py)
    fx, fy = px - cx, py - cy
    hi_x, hi_y = grid.shape[1] - 1, grid.shape[0] - 1
    x0 = np.clip(cx, 0, hi_x).astype(int)
    x1 = np.clip(cx + 1, 0, hi_x).astype(int)
    y0 = np.clip(cy, 0, hi_y).astype(int)
    y1 = np.clip(cy + 1, 0, hi_y).astype(int)
    top = grid[y0, x0] * (1 - fx) + grid[y0, x1] * fx
    bottom = grid[y1, x0] * (1 - fx) + grid[y1, x1] * fx
    return top * (1 - fy) + bottom * fy


def measure_part(row, part, piece, pieces, assets, ground, cache):
    entry = pieces.get(piece)
    if entry is None:
        return {"piece": piece, "error": "piece not in the catalogue"}
    path = os.path.join(assets, entry["path"].split("res://assets/", 1)[-1])
    if not os.path.exists(path):
        return {"piece": piece, "error": "model file missing"}
    if path not in cache:
        cache[path] = foot_of(glb_vertices(path))
    points = world_points(row, part, cache[path], entry)
    gap = points[:, 1] - ground(points[:, 0], points[:, 2])
    lowest = int(np.argmin(points[:, 1]))
    return {"piece": piece, "at": (part or {}).get("at", [0, 0]), "air": round(float(gap.max()), 3), "buried": round(float(-gap.min()), 3),
            "low_gap": round(float(gap[lowest]), 3), "points": int(len(points))}


def measure_row(row, pieces, assets, ground, cache=None):
    cache = {} if cache is None else cache
    found = []
    if row.get("piece"):
        found.append(measure_part(row, None, row["piece"], pieces, assets, ground, cache))
    for part in row.get("parts", []):
        found.append(measure_part(row, part, part["piece"], pieces, assets, ground, cache))
    return found


def verdict(found, air_limit, buried_limit):
    return [dict(one, hangs=one.get("air", 0.0) > air_limit, deep=one.get("buried", 0.0) > buried_limit) for one in found]


def main(argv=None):
    ap = argparse.ArgumentParser(description="The foot of each part of each laid gem against the baked ground under it")
    ap.add_argument("--id", action="append")
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--assets", default=os.path.join(ROOT, "assets"))
    ap.add_argument("--pieces", default=os.path.join(ROOT, "data", "props", "imported_pieces.json"))
    ap.add_argument("--air", type=float, default=0.1)
    ap.add_argument("--buried", type=float, default=0.5)
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    with open(os.path.join(args.world, "surface.json"), encoding="utf-8") as handle:
        rows = json.load(handle)["sockets"]["list"]
    with open(args.pieces, encoding="utf-8") as handle:
        pieces = json.load(handle)["pieces"]
    ground = Ground(args.world).at
    cache = {}
    out = {}
    for row in rows:
        if not row.get("laid") or (args.id and row["id"] not in args.id):
            continue
        out[row["id"]] = verdict(measure_row(row, pieces, args.assets, ground, cache), args.air, args.buried)
    if args.json:
        print(json.dumps(out, indent=1))
    else:
        for ident, found in out.items():
            print(ident)
            for one in found:
                if "error" in one:
                    print("   %-40s %s" % (one["piece"], one["error"]))
                    continue
                flag = ("HANGS " if one["hangs"] else "") + ("DEEP" if one["deep"] else "")
                print("   %-40s at %-16s air %6.2f  buried %6.2f  lowest %6.2f  %s" % (one["piece"], one["at"], one["air"], one["buried"], one["low_gap"], flag))
    return 1 if any(one.get("hangs") for found in out.values() for one in found) else 0


if __name__ == "__main__":
    sys.exit(main())
