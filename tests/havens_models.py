import json
import struct
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]

NEAR_ZERO_CHANNELS = {
    "forlond_details/hanging-sails-rack.glb": {"NORMAL": 6e-15},
    "forlond_details/ship-repair-hull.glb": {"NORMAL": 6e-15},
    "forlond_details/white-ship-helm.glb": {"NORMAL": 6e-15},
    "forlond_details/white-ship-prow.glb": {"NORMAL": 6e-15},
    "forlond_details/ship-ribcage-hull.glb": {"NORMAL": 6e-15, "POSITION": 3e-18},
    "harlond_h2/seagull-sailor-table.glb": {"POSITION": 3e-18},
    "havens_landmarks/ship-ribcage.glb": {"NORMAL": 6e-15},
}


def normalize_glb_near_zero(raw: bytes, rel_path: str) -> bytes:
    channels = NEAR_ZERO_CHANNELS.get(rel_path)
    if channels is None:
        return raw
    if len(raw) < 28 or raw[:4] != b"glTF" or struct.unpack_from("<I", raw, 4)[0] != 2:
        raise ValueError(f"{rel_path}: invalid GLB header")
    if raw[16:20] != b"JSON":
        raise ValueError(f"{rel_path}: missing JSON chunk")
    json_len = struct.unpack_from("<I", raw, 12)[0]
    bin_header = 20 + json_len
    if bin_header + 8 > len(raw) or raw[bin_header + 4 : bin_header + 8] != b"BIN\x00":
        raise ValueError(f"{rel_path}: missing BIN chunk")
    bin_start = bin_header + 8
    doc = json.loads(raw[20:bin_header])
    out = bytearray(raw)
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            for channel, limit in channels.items():
                accessor_index = primitive["attributes"].get(channel)
                if accessor_index is None:
                    continue
                accessor = doc["accessors"][accessor_index]
                if accessor["componentType"] != 5126 or accessor["type"] != "VEC3":
                    raise ValueError(f"{rel_path}: {channel} is not float32 VEC3")
                view = doc["bufferViews"][accessor["bufferView"]]
                stride = view.get("byteStride", 12)
                base = bin_start + view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
                for index in range(accessor["count"]):
                    for axis in range(3):
                        offset = base + index * stride + axis * 4
                        value = float(struct.unpack_from("<f", out, offset)[0])
                        if abs(value) <= limit:
                            struct.pack_into("<f", out, offset, 0.0)
    return bytes(out)


def assert_glb_matches(case, shipped: bytes, rebuilt: bytes, rel_path: str) -> None:
    case.assertEqual(
        normalize_glb_near_zero(rebuilt, rel_path),
        normalize_glb_near_zero(shipped, rel_path),
        rel_path,
    )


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
