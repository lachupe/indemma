from __future__ import annotations

import collections
import json
import struct
from pathlib import Path

import numpy as np

KINDS = {5121: "<u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
WELD = 1e-4
BOLD, CORE = 0.5, 0.9


def read(path: Path) -> list[dict]:
    data = Path(path).read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    held = data[28 + size:]

    def values(index):
        accessor = doc["accessors"][index]
        view = doc["bufferViews"][accessor["bufferView"]]
        kind = np.dtype(KINDS[accessor["componentType"]])
        width = WIDTH[accessor["type"]]
        start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        stride = view.get("byteStride", kind.itemsize * width)
        rows = np.ndarray((accessor["count"], width), kind, held, start, (stride, kind.itemsize)).copy()
        return rows / np.iinfo(kind).max if accessor.get("normalized") else rows

    if len(doc["nodes"]) != 1 or any(key in doc["nodes"][0] for key in ("translation", "rotation", "scale", "matrix")):
        raise ValueError(f"{path}: a part is one untransformed node")
    surfaces = []
    for primitive in doc["meshes"][0]["primitives"]:
        held_by = primitive["attributes"]
        surfaces.append({
            "surface": doc["materials"][primitive["material"]]["name"],
            "vertices": values(held_by["POSITION"]), "normals": values(held_by["NORMAL"]), "coords": values(held_by["TEXCOORD_0"]),
            "slots": values(held_by["TEXCOORD_1"]) if "TEXCOORD_1" in held_by else None,
            "tones": values(held_by["COLOR_0"]) if "COLOR_0" in held_by else None, "triangles": values(primitive["indices"]).reshape(-1, 3).astype(int),
        })
    return surfaces


def pictures(path: Path) -> list[tuple[str, bytes]]:
    """The name and the file of each picture held inside a model."""
    data = Path(path).read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    doc, held = json.loads(data[20:20 + size]), data[28 + size:]
    out = []
    for image in doc.get("images", []):
        if "bufferView" in image:
            view = doc["bufferViews"][image["bufferView"]]
            start = view.get("byteOffset", 0)
            out.append((image.get("name", ""), held[start:start + view["byteLength"]]))
    return out


def bounds(surfaces: list[dict]) -> tuple[np.ndarray, np.ndarray]:
    points = np.concatenate([each["vertices"] for each in surfaces])
    return points.min(axis=0), points.max(axis=0)


def triangles(surfaces: list[dict]) -> int:
    return sum(len(each["triangles"]) for each in surfaces)


def within(surfaces: list[dict], low: float, high: float) -> list[dict]:
    """The triangles of one level: those whose least alpha lies over `low` and up to `high`."""
    levels = [each["tones"][each["triangles"]][:, :, 3].min(axis=1) for each in surfaces]
    return [{**each, "triangles": each["triangles"][(level > low) & (level <= high)]} for each, level in zip(surfaces, levels, strict=True)]


def edges_left(surfaces: list[dict]) -> list[tuple[np.ndarray, np.ndarray]]:
    """The two ends of every edge that no neighbour closes."""
    count: collections.Counter = collections.Counter()
    for each in surfaces:
        spots = [tuple(spot) for spot in np.round(each["vertices"] / WELD).astype(int)]
        for a, b, c in each["triangles"]:
            for start, end in ((a, b), (b, c), (c, a)):
                count[spots[start], spots[end]] += 1
    return [(np.array(start) * WELD, np.array(end) * WELD) for (start, end), n in count.items() for _ in range(abs(n - count.get((end, start), 0)))]


def open_edges(surfaces: list[dict]) -> int:
    return len(edges_left(surfaces))


def slits(surfaces: list[dict], step: float, margin: float = 0.03) -> list[float]:
    """Where along x one sees through the part from the front, at heights spread over it, away from its outline."""
    corners = np.concatenate([each["vertices"][each["triangles"]] for each in surfaces]).astype(float)[:, :, :2]
    (left, low), (right, high) = corners.min(axis=(0, 1)) + margin, corners.max(axis=(0, 1)) - margin
    columns = np.arange(left, right, step)
    seen = np.zeros(len(columns), bool)
    for height in np.linspace(low, high, 41):
        covered = np.zeros(len(columns), bool)
        for triangle in corners[(corners[:, :, 1].min(axis=1) < height) & (corners[:, :, 1].max(axis=1) > height)]:
            crossed = [a[0] + (b[0] - a[0]) * (height - a[1]) / (b[1] - a[1])
                       for a, b in zip(triangle, np.roll(triangle, -1, axis=0), strict=True) if (a[1] - height) * (b[1] - height) < 0]
            if crossed:
                covered |= (columns >= min(crossed)) & (columns <= max(crossed))
        seen |= ~covered
    return [round(float(x), 4) for x in columns[seen]]


def turned_away(surfaces: list[dict]) -> int:
    wrong = 0
    for each in surfaces:
        corners = each["vertices"][each["triangles"]]
        flat = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
        wrong += int((np.einsum("ij,ij->i", flat, each["normals"][each["triangles"]].sum(axis=1)) < 0).sum())
    return wrong


def bold(surfaces: list[dict], over: float = BOLD) -> int:
    return sum(int((each["tones"][each["triangles"]][:, :, 3].min(axis=1) > over).sum()) for each in surfaces)
