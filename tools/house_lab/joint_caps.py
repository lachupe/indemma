from __future__ import annotations

import argparse
import json
import os
import struct
from pathlib import Path

import numpy as np

from tools.meshy_kit.drop_floaters import read_accessor, read_glb

NEAR = 0.02
UP, DOWN = 1.0, -1.0


def joints_of(name, positions):
    low, high = float(positions[:, 1].min()), float(positions[:, 1].max())
    faces = {"foot": ((high, UP),), "shaft": ((low, DOWN), (high, UP)), "head": ((low, DOWN),)}
    return faces[name.removesuffix("-worn").rsplit("-", 1)[-1]]


def open_rim(positions, triangles, level):
    _, welded = np.unique(np.round(positions, 4), axis=0, return_inverse=True)
    welded = welded.reshape(-1)
    edges = {}
    for face in triangles:
        if len({int(welded[i]) for i in face}) < 3:
            continue
        for a, b in ((face[0], face[1]), (face[1], face[2]), (face[2], face[0])):
            edges.setdefault((int(welded[a]), int(welded[b])), []).append((int(a), int(b)))
    rim = []
    for (first, second), ours in edges.items():
        for a, b in ours[len(edges.get((second, first), ())):]:
            if abs(positions[a, 1] - level) < NEAR and abs(positions[b, 1] - level) < NEAR:
                rim.append((a, b))
    return rim, welded


def rim_loops(rim, welded):
    parent = {}

    def find(vertex):
        while parent.setdefault(vertex, vertex) != vertex:
            parent[vertex] = parent[parent[vertex]]
            vertex = parent[vertex]
        return vertex

    for a, b in rim:
        parent[find(int(welded[a]))] = find(int(welded[b]))
    loops = {}
    for a, b in rim:
        loops.setdefault(find(int(welded[a])), []).append((a, b))
    return list(loops.values())


def close_part(part, way):
    positions = np.array([row[:3] for row in part.rows], float)
    level = float(positions[:, 1].max() if way == UP else positions[:, 1].min())
    rim, welded = open_rim(positions, np.array(part.faces), level)

    def laid(row, at):
        part.rows.append((*at, 0.0, way, 0.0, *row[6:]))
        return len(part.rows) - 1

    for loop in rim_loops(rim, welded):
        heart = positions[[a for a, _ in loop]].mean(0)
        for a, b in loop:
            first, second = part.rows[a], part.rows[b]
            part.faces.append((laid(first, heart), laid(second, second[:3]), laid(first, first[:3])))
    return part


def close_glb(path):
    path = Path(path)
    document, binary = read_glb(path)
    (primitive,) = [p for mesh in document["meshes"] for p in mesh["primitives"]]
    attributes = primitive["attributes"]
    values = {name: read_accessor(document, binary, index) for name, index in attributes.items()}
    positions = values["POSITION"].astype(float)
    triangles = read_accessor(document, binary, primitive["indices"]).reshape(-1, 3).astype(np.int64)
    added = {name: [] for name in values}
    faces = []
    count = len(positions)
    for level, way in joints_of(path.stem, positions):
        rim, welded = open_rim(positions, triangles, level)
        for loop in rim_loops(rim, welded):
            heart = positions[[a for a, _ in loop]].mean(0)
            for a, b in loop:
                for name, rows in values.items():
                    corners = [rows[a], rows[b], rows[a]]
                    if name == "POSITION":
                        corners[0] = heart
                    elif name == "NORMAL":
                        corners = [(0.0, way, 0.0)] * 3
                    elif name.startswith("TEXCOORD"):
                        corners[0] = (rows[a] + rows[b]) / 2
                    added[name] += corners
                faces.append((count, count + 1, count + 2))
                count += 3
    if not faces:
        return 0
    triangles = np.vstack((triangles, faces))
    replaced = {}
    for name, index in attributes.items():
        rows = np.vstack((values[name], np.array(added[name], values[name].dtype)))
        accessor = document["accessors"][index]
        accessor["count"] = len(rows)
        if "min" in accessor:
            accessor["min"], accessor["max"] = rows.min(0).tolist(), rows.max(0).tolist()
        replaced[accessor["bufferView"]] = rows.tobytes()
    accessor = document["accessors"][primitive["indices"]]
    wide = count > 65535
    accessor["componentType"], accessor["count"] = 5125 if wide else 5123, triangles.size
    replaced[accessor["bufferView"]] = triangles.astype(np.uint32 if wide else np.uint16).tobytes()
    out = bytearray()
    for index, view in enumerate(document["bufferViews"]):
        start = view.get("byteOffset", 0)
        chunk = replaced.get(index, binary[start:start + view["byteLength"]])
        out += bytes(-len(out) % 4)
        view["byteOffset"], view["byteLength"] = len(out), len(chunk)
        out += chunk
    out += bytes(-len(out) % 4)
    document["buffers"][0]["byteLength"] = len(out)
    text = json.dumps(document, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    written = path.with_name(path.name + ".new")
    written.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(out))
                        + struct.pack("<II", len(text), 0x4E4F534A) + text
                        + struct.pack("<II", len(out), 0x004E4942) + bytes(out))
    os.replace(written, path)
    return len(faces)


def main():
    parser = argparse.ArgumentParser(description="Closes the cut faces of pillar-foot, pillar-shaft and pillar-head models (docs/current/house-parts.md)")
    parser.add_argument("files", nargs="+")
    for path in parser.parse_args().files:
        print("joint_caps: %s %d triangles added" % (path, close_glb(path)))


if __name__ == "__main__":
    main()
