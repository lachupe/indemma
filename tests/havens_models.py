import json
import struct
from pathlib import Path

import numpy as np


ROOT = Path(__file__).resolve().parents[1]


def glb(row):
    raw = (ROOT / row["path"].removeprefix("res://")).read_bytes()
    end = 20 + struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:end])
    return raw, doc, end + 8


def vertices(row):
    raw, doc, start = glb(row)
    points = []
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            accessor = doc["accessors"][primitive["attributes"]["POSITION"]]
            view = doc["bufferViews"][accessor["bufferView"]]
            offset = start + view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
            points.append(np.ndarray((accessor["count"], 3), "<f4", raw, offset, (view.get("byteStride", 12), 4)))
    return np.vstack(points)


def installed_bounds(bounds, catalogue):
    for key in bounds:
        if catalogue[key]["kit"] == "havens-details":
            points = vertices(catalogue[key])
            bounds[key] = (points.min(axis=0), points.max(axis=0))
    return bounds
