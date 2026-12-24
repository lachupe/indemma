"""Makes a stone wall model's plinth and coping one unbroken band each, where the model holds them as loose stones
with open joints between them (they read as comb teeth on the wall). The stones are dropped; each band keeps their
height and depth and is textured from the wall's own face.

    python3 tools/meshy/solid_bands.py --input wall.glb --output wall.glb --in-place
"""

import os as _guard_os, sys as _guard_sys
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import os
import struct

STONE_TALL = 0.35
BODY_TALL = 1.0
JOINT = 0.03
FORMATS = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}
SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}


def read(path):
    with open(path, "rb") as f:
        data = f.read()
    length = struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20:20 + length]), data[28 + length:]


def values(doc, blob, index):
    accessor = doc["accessors"][index]
    view = doc["bufferViews"][accessor["bufferView"]]
    form = "<%d%s" % (SIZES[accessor["type"]], FORMATS[accessor["componentType"]])
    stride = view.get("byteStride", struct.calcsize(form))
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    return [struct.unpack_from(form, blob, start + stride * k) for k in range(accessor["count"])]


def shells(points, order):
    ids = {}
    weld = [ids.setdefault(tuple(round(c, 3) for c in p), len(ids)) for p in points]
    parent = list(range(len(ids)))

    def root(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for t in range(0, len(order), 3):
        a, b, c = (weld[i] for i in order[t:t + 3])
        parent[root(a)] = root(b)
        parent[root(c)] = root(b)
    found = {}
    for t in range(0, len(order), 3):
        found.setdefault(root(weld[order[t]]), []).append(order[t:t + 3])
    return list(found.values())


def bounds(points, triangles):
    used = [points[i] for t in triangles for i in t]
    return [min(p[d] for p in used) for d in range(3)], [max(p[d] for p in used) for d in range(3)]


def clipped(polygon, axis, limit, sign):
    kept = []
    for k, a in enumerate(polygon):
        b = polygon[(k + 1) % len(polygon)]
        da = (a[0][axis] - limit) * sign
        db = (b[0][axis] - limit) * sign
        if da >= 0.0:
            kept.append(a)
        if (da >= 0.0) != (db >= 0.0):
            share = da / (da - db)
            kept.append(tuple(tuple(x + (y - x) * share for x, y in zip(a[n], b[n])) for n in range(2)))
    return kept


def window(face, x0, x1, y0, y1):
    for corners in face:
        polygon = corners
        for axis, limit, sign in ((0, x0, 1.0), (0, x1, -1.0), (1, y0, 1.0), (1, y1, -1.0)):
            polygon = clipped(polygon, axis, limit, sign)
            if len(polygon) < 3:
                break
        for k in range(1, len(polygon) - 1):
            yield polygon[0], polygon[k], polygon[k + 1]


def facing(triangle, normal):
    a, b, c = triangle
    u = [b[0][d] - a[0][d] for d in range(3)]
    v = [c[0][d] - a[0][d] for d in range(3)]
    cross = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
    return triangle if sum(x * y for x, y in zip(cross, normal)) >= 0.0 else (a, c, b)


def band(face, body_low, body_high, low, high):
    """The six sides of the box low..high, each a window of the face laid onto that side."""
    width, tall, deep = (high[d] - low[d] for d in range(3))
    foot = body_low[1] if low[1] <= body_low[1] else (body_low[1] + body_high[1] - tall) * 0.5
    middle = (body_low[1] + body_high[1] - deep) * 0.5
    sides = []
    for z, out in ((low[2], -1.0), (high[2], 1.0)):
        sides.append(((0.0, 0.0, out), (low[0], high[0], foot, foot + tall),
                      lambda p, z=z: (p[0], p[1] - foot + low[1], z)))
    for y, out in ((low[1], -1.0), (high[1], 1.0)):
        sides.append(((0.0, out, 0.0), (low[0], high[0], middle, middle + deep),
                      lambda p, y=y: (p[0], y, p[1] - middle + low[2])))
    for x, out in ((low[0], -1.0), (high[0], 1.0)):
        sides.append(((out, 0.0, 0.0), (low[0], low[0] + deep, foot, foot + tall),
                      lambda p, x=x: (x, p[1] - foot + low[1], p[0] - low[0] + low[2])))
    for normal, frame, place in sides:
        for triangle in window(face, *frame):
            yield normal, facing(tuple((place(p), uv) for p, uv in triangle), normal)


def sorted_out(doc, blob, primitive):
    """A primitive's arrays, the triangles that stay, its loose stones' boxes and its largest wall body."""
    names = ("POSITION", "NORMAL", "TEXCOORD_0")
    points, normals, uvs = (values(doc, blob, primitive["attributes"][n]) for n in names)
    order = [v[0] for v in values(doc, blob, primitive["indices"])]
    low, high = bounds(points, [order])
    kept, stones, bodies = [], [], []
    for triangles in shells(points, order):
        a, b = bounds(points, triangles)
        if b[1] - a[1] <= STONE_TALL:
            stones.append((a, b))
            continue
        kept += triangles
        if b[0] - a[0] >= (high[0] - low[0]) * 0.99 and b[1] - a[1] >= BODY_TALL:
            bodies.append((a, b, triangles))
    return {"primitive": primitive, "arrays": (points, normals, uvs), "order": order, "low": low, "high": high,
            "kept": kept, "stones": stones, "body": max(bodies, key=lambda found: found[0][1]) if bodies else None}


def joined(stones):
    runs = []
    for a, b in sorted(stones, key=lambda found: found[0][1]):
        if runs and a[1] <= runs[-1][1][1] + JOINT:
            runs[-1] = ([min(x, y) for x, y in zip(runs[-1][0], a)], [max(x, y) for x, y in zip(runs[-1][1], b)])
        else:
            runs.append((a, b))
    return runs


def rebuilt(part, runs):
    """The primitive's new positions, normals, uvs and indices: what stays, and the bands it carries."""
    points, normals, uvs = part["arrays"]
    new_points, new_normals, new_uvs, new_order, seen = [], [], [], [], {}

    def add(point, normal, uv):
        key = (point, normal, uv)
        if key not in seen:
            seen[key] = len(new_points)
            new_points.append(point)
            new_normals.append(normal)
            new_uvs.append(uv)
        new_order.append(seen[key])

    for t in part["kept"]:
        for i in t:
            add(points[i], normals[i], uvs[i])
    if runs:
        body_low, body_high, body = part["body"]
        face = [[(points[i], uvs[i]) for i in t] for t in body if sum(normals[i][2] for i in t) < -2.1]
        for a, b in runs:
            low, high = (part["low"][0], a[1], a[2]), (part["high"][0], b[1], b[2])
            for normal, triangle in band(face, body_low, body_high, low, high):
                for point, uv in triangle:
                    add(point, normal, uv)
    return [new_points, new_normals, new_uvs, [(i,) for i in new_order]]


def solid(path, out):
    doc, blob = read(path)
    parts = [sorted_out(doc, blob, p) for m in doc["meshes"] for p in m["primitives"]]
    stones = [s for part in parts for s in part["stones"]]
    walls = [part for part in parts if part["body"]]
    if not stones or not walls:
        raise SystemExit("%s: no loose stones on a wall body" % path)
    carried = [[] for _ in walls]
    runs = joined(stones)
    for run in runs:
        middle = (run[0][1] + run[1][1]) * 0.5
        nearest = min(range(len(walls)), key=lambda n: max(walls[n]["low"][1] - middle, middle - walls[n]["high"][1]))
        carried[nearest].append(run)
    packed, before, after = {}, 0, 0
    for part in parts:
        arrays = rebuilt(part, carried[walls.index(part)] if part in walls else [])
        primitive = part["primitive"]
        indices = [primitive["attributes"][n] for n in ("POSITION", "NORMAL", "TEXCOORD_0")] + [primitive["indices"]]
        packed.update(zip(indices, arrays))
        before += len(part["order"]) // 3
        after += len(arrays[3]) // 3
    write(out, doc, blob, packed)
    print("%s: %d stones became %d bands at y %s; %d triangles (were %d)" % (
        path, len(stones), len(runs), ", ".join("%.2f..%.2f" % (a[1], b[1]) for a, b in runs), after, before))


def write(path, doc, blob, accessors):
    packed = {}
    for index, rows in accessors.items():
        accessor = doc["accessors"][index]
        form = "<%d%s" % (SIZES[accessor["type"]], FORMATS[accessor["componentType"]])
        packed[accessor["bufferView"]] = b"".join(struct.pack(form, *row) for row in rows)
        accessor["count"] = len(rows)
        if "min" in accessor:
            accessor["min"] = [min(r[d] for r in rows) for d in range(len(rows[0]))]
            accessor["max"] = [max(r[d] for r in rows) for d in range(len(rows[0]))]
    body = bytearray()
    for n, view in enumerate(doc["bufferViews"]):
        start = view.get("byteOffset", 0)
        chunk = packed.get(n, blob[start:start + view["byteLength"]])
        body += b"\0" * (-len(body) % 4)
        view["byteOffset"] = len(body)
        view["byteLength"] = len(chunk)
        body += chunk
    body += b"\0" * (-len(body) % 4)
    doc["buffers"][0]["byteLength"] = len(body)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path + ".part", "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(body)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(body), 0x004E4942) + bytes(body))
    os.replace(path + ".part", path)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    args = write_guard.parse(parser)
    solid(args.input, args.output)


if __name__ == "__main__":
    main()
