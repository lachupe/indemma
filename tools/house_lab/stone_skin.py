from __future__ import annotations

import collections
import json
import struct
from itertools import pairwise
from pathlib import Path

import numpy as np

DONOR = Path(__file__).resolve().parents[2] / "assets" / "house_parts" / "rivendell" / "band.glb"
WIDE, HIGH, SIDE = 4.0, 4.15, 1024
STONE, SHADE = (108, 4, 600, 622), (716, 4, 128, 64)
WELD, ON_EDGE = 1e-4, 3e-4
LIT, DARK = 0.93, 0.855


def welded(rows, order):
    ids, spots, triangles, corners = {}, [], [], []
    for face in order:
        made = []
        for row in rows[face].astype(float):
            key = tuple(np.round(row[:3] / WELD).astype(int))
            if key not in ids:
                ids[key] = len(spots)
                spots.append(row[:3])
            made.append(ids[key])
        triangles.append(made)
        corners.append([np.array((*row[3:6], *row[6:9])) for row in rows[face].astype(float)])
    return np.array(spots), triangles, corners


def unpaired(triangles):
    count = collections.Counter(edge for a, b, c in triangles for edge in ((a, b), (b, c), (c, a)))
    return {edge: n - count.get(edge[::-1], 0) for edge, n in count.items() if n > count.get(edge[::-1], 0)}


def stitched(spots, triangles, corners):
    while True:
        lone = unpaired(triangles)
        ends = np.array(sorted({i for edge in lone for i in edge}))
        where = collections.defaultdict(list)
        for k, face in enumerate(triangles):
            for j in range(3):
                where[face[j], face[(j + 1) % 3]].append(k)
        touched = set()
        for a, b in lone:
            along = spots[b] - spots[a]
            away = spots[ends] - spots[a]
            share = away @ along / (along @ along)
            off = np.linalg.norm(away - np.outer(share, along), axis=1)
            on = [(s, int(i)) for s, i, d in zip(share, ends, off, strict=True) if d < ON_EDGE and 1e-6 < s < 1 - 1e-6 and i not in (a, b)]
            k = next((k for k in where[a, b] if k not in touched), None)
            if k is None:
                continue
            third_spot = spots[next(i for i in triangles[k] if i not in (a, b))]
            facing = sum(corner[:3] for corner in corners[k])
            on = [(s, i) for s, i in on if all(np.cross(spots[q] - spots[p], third_spot - spots[p]) @ facing >= 0.0 for p, q in ((a, i), (i, b)))]
            if not on:
                continue
            part, point = min(on)
            face, held = triangles[k], corners[k]
            j = next(j for j in range(3) if face[j] == a and face[(j + 1) % 3] == b)
            first, second, third = (held[(j + n) % 3] for n in range(3))
            between, last = first + (second - first) * part, face[(j + 2) % 3]
            triangles[k], corners[k] = [a, point, last], [first, between, third]
            triangles.append([point, b, last])
            corners.append([between, second, third])
            touched.add(k)
        if not touched:
            return lone


def loops(lone):
    onward = collections.defaultdict(list)
    for (a, b), n in lone.items():
        onward[b] += [a] * n
    found = []
    while onward:
        path = [next(iter(onward))]
        while path[-1] in onward:
            here = path[-1]
            after = onward[here].pop()
            if not onward[here]:
                del onward[here]
            if after in path:
                at = path.index(after)
                found.append(path[at:])
                path = path[:at + 1]
                if len(path) == 1 and after not in onward:
                    break
            else:
                path.append(after)
    return found


def ears(points):
    ring = list(range(len(points)))
    normal = sum(np.cross(points[i], points[i - len(points) + 1]) for i in ring)
    flat = int(np.abs(normal).argmax())
    across = [(flat + 1) % 3, (flat + 2) % 3]
    drawn = points[:, across] * (1.0, 1.0 if normal[flat] > 0 else -1.0)

    def turn(a, b, c):
        u, v = drawn[b] - drawn[a], drawn[c] - drawn[a]
        return u[0] * v[1] - u[1] * v[0]

    def clear(a, b, c):
        return turn(a, b, c) > 1e-9 and not any(min(turn(a, b, p), turn(b, c, p), turn(c, a, p)) > -1e-9 for p in ring if p not in (a, b, c))

    made = []
    while len(ring) > 3:
        round_ = [(ring[i - 1], ring[i], ring[(i + 1) % len(ring)]) for i in range(len(ring))]
        a, b, c = min(round_, key=lambda t: (not clear(*t), float(np.linalg.norm(points[t[2]] - points[t[0]]))))
        made.append((a, b, c))
        ring.remove(b)
    return [*made, tuple(ring)]


def closed(rows, order):
    spots, triangles, corners = welded(rows, order)
    lone = stitched(spots, triangles, corners)
    tones = collections.defaultdict(list)
    for face, held in zip(triangles, corners, strict=True):
        for spot, corner in zip(face, held, strict=True):
            tones[spot].append(corner[3:])
    for ring in loops(lone):
        tone = np.mean([np.mean(tones[spot], axis=0) for spot in ring], axis=0)
        for three in ears(spots[ring]):
            face = [ring[i] for i in three]
            a, b, c = spots[face]
            out = np.cross(b - a, c - a)
            out = out / max(np.linalg.norm(out), 1e-12)
            triangles.append(face)
            corners.append([np.array((*out, *tone))] * 3)
    return spots, triangles, corners


def fitted(shares):
    return shares - min(0.0, shares.min()) - max(0.0, shares.max() - 1.0)


def pictured(points, tone):
    if tone < DARK:
        low, high = points.min(0), points.max(0)
        along = int((high - low).argmax())
        x, y, wide, high = SHADE
        across = np.clip((points[:, along] + WIDE / 2) / (WIDE + HIGH), 0.0, 1.0)
        return np.column_stack((x + across * wide, np.full(3, y + (1.0 - min(1.0, tone / LIT)) * high))) / SIDE
    a, b, c = points
    flat = int(np.abs(np.cross(b - a, c - a)).argmax())
    across, up = ((2, 1), (0, 2), (0, 1))[flat]
    lift = 0.0 if up == 1 else WIDE / 2
    x, y, wide, high = STONE
    u = fitted(points[:, across] / WIDE + 0.5)
    v = fitted((points[:, up] + lift) / HIGH)
    return np.column_stack((x + u * wide, y + (1.0 - v) * high)) / SIDE


def pictures():
    data = DONOR.read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    held = data[28 + size:]
    views = {image["name"]: doc["bufferViews"][image["bufferView"]] for image in doc["images"]}
    return [(name, held[views[name]["byteOffset"]:][:views[name]["byteLength"]]) for name in ("relief", "stone")]


def glb(name, rows, order):
    spots, triangles, corners = closed(rows, order)
    found, faces = {}, []
    for face, held in zip(triangles, corners, strict=True):
        points = spots[face]
        coords = pictured(points, float(np.mean([corner[3:] for corner in held])))
        ids = [found.setdefault(tuple(np.round((*point, *corner[:3], *at), 5)), len(found)) for point, corner, at in zip(points, held, coords, strict=True)]
        faces.append(ids)
    return written(name, np.array(list(found), "<f4"), np.array(faces, "<u4"), pictures())


def written(name, made, order, images_held):
    """One mesh in the stone material: a row per corner of position, normal and picture point."""
    blocks = [("POSITION", made[:, 0:3], 5126, "VEC3", {"min": made[:, 0:3].min(0).tolist(), "max": made[:, 0:3].max(0).tolist()}),
              ("NORMAL", made[:, 3:6], 5126, "VEC3", {}),
              ("TEXCOORD_0", made[:, 6:8], 5126, "VEC2", {}),
              ("", order.reshape(-1), 5125, "SCALAR", {})]
    data, views, accessors = b"", [], []
    for said, values, kind, shape, more in blocks:
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": values.nbytes, "target": 34962 if said else 34963})
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "count": len(values), "type": shape, **more})
        data += values.tobytes()
    images = []
    for said, picture in images_held:
        data += b"\0" * (-len(data) % 4)
        images.append({"bufferView": len(views), "mimeType": "image/jpeg", "name": said})
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(picture)})
        data += picture
    data += b"\0" * (-len(data) % 4)
    look = {"name": "stone", "doubleSided": True, "normalTexture": {"index": 0},
            "pbrMetallicRoughness": {"baseColorTexture": {"index": 1}, "metallicFactor": 0.0, "roughnessFactor": 0.8}}
    doc = {"asset": {"version": "2.0", "generator": "Indemma tools/house_lab"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
           "meshes": [{"name": name, "primitives": [{"attributes": {said: i for i, (said, *_) in enumerate(blocks) if said}, "indices": len(blocks) - 1, "material": 0}]}],
           "materials": [look], "textures": [{"sampler": 0, "source": i} for i, _ in pairwise(range(len(images) + 1))], "samplers": [{"magFilter": 9729, "minFilter": 9987}],
           "images": images, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(data)}]}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    chunks = struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(data), 0x004E4942) + data
    return struct.pack("<III", 0x46546C67, 2, 12 + len(chunks)) + chunks, len(order), made[:, :3].min(0), made[:, :3].max(0)
