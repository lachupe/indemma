#!/usr/bin/env python3
from __future__ import annotations

import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.tiles import pack  # noqa: E402


def geometry():
    rng = np.random.default_rng(7)
    points = rng.uniform([0, -3, 0], [128, 9, 128], (40, 3))
    normals = rng.normal(size=(40, 3))
    triangles = rng.integers(0, 40, (30, 3))
    return [
        {"room": pack.NO_ROOM, "material": 1, "points": points, "normals": normals, "triangles": triangles,
         "tones": rng.uniform(0.2, 1.5, (40, 3)), "layers": rng.integers(0, 256, (40, 8))},
        {"room": 3, "material": 0, "points": points[:12] + [0, 0.5, 0], "normals": normals[:12], "triangles": triangles[:4] % 12,
         "layers": rng.integers(0, 256, (12, 2)), "uvs": rng.uniform(-2, 3, (12, 2)), "uvs2": rng.uniform(-9, 30, (12, 2))},
        {"room": 3, "material": 1, "points": points[12:20], "normals": normals[12:20], "triangles": triangles[4:6] % 8, "layers": np.zeros((8, 0), np.int64), "uvs2": rng.uniform(-1, 1, (8, 2))},
    ], {3: {"shader": "terrain_land", "edge": 1.25}}


def instances():
    rng = np.random.default_rng(8)
    yaw = rng.uniform(0, 2 * np.pi, 6)
    rotation = np.stack([np.zeros(6), np.sin(yaw / 2), np.zeros(6), np.cos(yaw / 2)], axis=1)
    tilt = rng.normal(size=4)
    rotation[5] = tilt / np.linalg.norm(tilt)
    return {"room": np.array([0, 0, 1, 1, 2, 3]), "model": np.array([4, 4, 0, 2, 1, 7]), "position": rng.uniform([0, -1, 0], [128, 30, 128], (6, 3)),
            "rotation": rotation, "scale": np.array([[1, 1, 1], [0.5, 0.5, 0.5], [2, 2, 2], [1, 1.5, 1], [0.8, 0.8, 0.8], [1, 1, 1]]),
            "colour": rng.uniform(0, 1, (6, 3)), "flags": np.array([0, pack.BEHAVES, 0, pack.SHADOW, pack.PICK, 0])}


def placements():
    rng = np.random.default_rng(9)
    out = []
    for room, kind, own, extra in ((0, 2, 3, 5), (1, 0, 4, 0)):
        n = own + extra
        out.append({"room": room, "kind": kind, "own": own, "extra": extra, "position": rng.uniform([0, 0, 0], [128, 12, 128], (n, 3)),
                    "yaw": rng.uniform(0, 2 * np.pi, n), "scale": rng.uniform(0.5, 2.0, n), "rise": rng.uniform(0.4, 9.0, n), "colour": rng.uniform(0, 1, (n, 3)),
                    "class": rng.integers(0, 4, n), "rank": np.concatenate([np.zeros(own), np.arange(extra)]), "start": rng.uniform(0.05, 0.85, n)})
    return out


def tile():
    batches, records = geometry()
    return pack.pack_tile({pack.GEOMETRY: pack.pack_geometry(batches, records), pack.INSTANCES: pack.pack_instances(instances()),
                           pack.PLACEMENTS: pack.pack_placements(placements())})


def plain(value):
    if isinstance(value, np.ndarray):
        return value.tolist()
    if isinstance(value, dict):
        return {str(k): plain(v) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return [plain(v) for v in value]
    if isinstance(value, np.generic):
        return value.item()
    return value


def write(folder):
    raw = tile()
    packed = pack.compress(raw)
    header = {"tile": pack.TILE, "materials": ["sample|a", "sample|b"], "frames": {"space:sample": {"storeys": {"0": {"0,0": [0, len(packed), len(raw)]}}}}}
    pack.write_store(os.path.join(folder, "sample.bin"), header, [packed])
    decoded = pack.read_tile(raw)
    records, batches = decoded[pack.GEOMETRY]
    expected = {"records": records, "batches": batches, "instances": decoded[pack.INSTANCES], "placements": decoded[pack.PLACEMENTS]}
    with open(os.path.join(folder, "sample.json"), "w", encoding="utf-8") as handle:
        json.dump(plain(expected), handle)


def write_rows(folder, rows_path):
    with open(rows_path, encoding="utf-8") as handle:
        given = json.load(handle)
    sections = {}
    if given.get("groups"):
        groups = [{name: np.asarray(value, float) if isinstance(value, list) else value for name, value in group.items()} for group in given["groups"]]
        sections[pack.PLACEMENTS] = pack.pack_placements(groups)
    if given.get("instances"):
        sections[pack.INSTANCES] = pack.pack_instances({name: np.asarray(value, float) for name, value in given["instances"].items()})
    raw = pack.pack_tile(sections)
    packed = pack.compress(raw)
    header = {"tile": pack.TILE, "materials": [], "kinds": given.get("kinds", []), "models": given.get("models", []),
              "frames": {"space:rows": {"storeys": {"0": {"0,0": [0, len(packed), len(raw)]}}}}}
    pack.write_store(os.path.join(folder, "rows.bin"), header, [packed])


if __name__ == "__main__":
    if len(sys.argv) > 2:
        write_rows(sys.argv[1], sys.argv[2])
    else:
        write(sys.argv[1])
