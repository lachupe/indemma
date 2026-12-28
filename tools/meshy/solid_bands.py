import os as _guard_os, sys as _guard_sys
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import io
import json
import math
import os
import statistics
import struct

from PIL import Image, ImageStat

STONE_TALL = 0.35
COURSE = 0.04
BLOCK_SHORTEST = 0.2
GROOVE_HALF = 0.02
GROOVE_DEEP = 0.015
PATCHES = 6
PATCH_SHADE = 8.0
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


def outward(triangle, normal):
    a, b, c = triangle
    u = [b[0][d] - a[0][d] for d in range(3)]
    v = [c[0][d] - a[0][d] for d in range(3)]
    cross = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
    length = sum(c * c for c in cross) ** 0.5
    if sum(x * y for x, y in zip(cross, normal, strict=False)) < 0.0:
        a, b, c = a, c, b
        length = -length
    return tuple(x / length for x in cross), (a, b, c)


def dressed(picture, stones):
    wide, high = picture.size
    found = []
    for stone in stones:
        for corners in stone["faces"]:
            a, b, c = ((u * wide, v * high) for u, v in corners)
            sides = [math.dist(b, c), math.dist(c, a), math.dist(a, b)]
            around = sum(sides)
            area = abs((b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])) * 0.5
            half = 1.4 * area / around if around else 0.0
            if half < 4.0:
                continue
            x, y = (sum(s * p[d] for s, p in zip(sides, (a, b, c), strict=False)) / around for d in range(2))
            stat = ImageStat.Stat(picture.crop((round(x - half), round(y - half), round(x + half), round(y + half))))
            found.append((half, stat.stddev[0], stat.mean[0],
                          ((x - half) / wide, (y - half) / high, (x + half) / wide, (y + half) / high)))
    plain = statistics.median(f[1] for f in found)
    shade = statistics.median(f[2] for f in found)
    kept = [f for f in found if f[1] <= plain and abs(f[2] - shade) <= PATCH_SHADE]
    return [f[3] for f in sorted(kept, reverse=True)[:PATCHES]]


def courses(stones):
    found = []
    for stone in sorted(stones, key=lambda s: s["low"][1]):
        if found and stone["low"][1] - found[-1][0]["low"][1] <= COURSE:
            found[-1].append(stone)
        else:
            found.append([stone])
    spans = []
    for course in found:
        low = [min(s["low"][d] for s in course) for d in range(3)]
        high = [max(s["high"][d] for s in course) for d in range(3)]
        spans.append({"low": low, "high": high, "stones": course})
    for under, over in zip(spans, spans[1:], strict=False):
        if 0.0 < over["low"][1] - under["high"][1] <= COURSE:
            under["high"][1] = over["low"][1]
    return spans


def joints(course, start, end):
    middle = (course["low"][2] + course["high"][2]) * 0.5
    front = sorted((s for s in course["stones"] if s["low"][2] + s["high"][2] < middle * 2.0),
                   key=lambda s: s["low"][0])
    cuts = [start]
    for a, b in zip(front, front[1:], strict=False):
        x = (a["high"][0] + b["low"][0]) * 0.5
        if x - cuts[-1] >= BLOCK_SHORTEST and end - x >= BLOCK_SHORTEST:
            cuts.append(x)
    return cuts + [end]


def band(course, start, end, patches, first):
    low, high = course["low"], course["high"]

    def ring(x, inset):
        return [(x, low[1], low[2] + inset), (x, high[1] - inset, low[2] + inset),
                (x, high[1] - inset, high[2] - inset), (x, low[1], high[2] - inset)]

    def quad(corners, spread, normal, patch):
        u0, v0, u1, v1 = patch
        placed = [(p, (u0 + (u1 - u0) * s, v0 + (v1 - v0) * t)) for p, (s, t) in zip(corners, spread, strict=False)]
        for triangle in ((placed[0], placed[1], placed[2]), (placed[0], placed[2], placed[3])):
            yield outward(triangle, normal)

    outs = ((0.0, 0.0, -1.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), (0.0, -1.0, 0.0))
    cuts = joints(course, start, end)
    for n, (left, right) in enumerate(zip(cuts, cuts[1:], strict=False)):
        patch = patches[(first + n) % len(patches)]
        sections = [ring(left, GROOVE_DEEP), ring(left + GROOVE_HALF, 0.0),
                    ring(right - GROOVE_HALF, 0.0), ring(right, GROOVE_DEEP)]
        for a, b in zip(sections, sections[1:], strict=False):
            s, t = ((p[0][0] - left) / (right - left) for p in (a, b))
            for side, out in enumerate(outs):
                other = (side + 1) % 4
                yield from quad((a[side], b[side], b[other], a[other]), ((s, 0), (t, 0), (t, 1), (s, 1)), out, patch)
    for x, out, patch in ((start, -1.0, patches[first % len(patches)]), (end, 1.0, patches[-1])):
        yield from quad(ring(x, GROOVE_DEEP), ((0, 0), (0, 1), (1, 1), (1, 0)), (out, 0.0, 0.0), patch)


def sorted_out(doc, blob, primitive):
    names = ("POSITION", "NORMAL", "TEXCOORD_0")
    points, normals, uvs = (values(doc, blob, primitive["attributes"][n]) for n in names)
    order = [v[0] for v in values(doc, blob, primitive["indices"])]
    low, high = bounds(points, [order])
    kept, stones = [], []
    for triangles in shells(points, order):
        a, b = bounds(points, triangles)
        if b[1] - a[1] <= STONE_TALL:
            stones.append({"low": a, "high": b, "faces": [[uvs[i] for i in t] for t in triangles]})
            continue
        kept += triangles
    return {"primitive": primitive, "arrays": (points, normals, uvs), "order": order, "low": low, "high": high,
            "kept": kept, "stones": stones}


def rebuilt(part, spans, patches, left, right):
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
    for n, course in enumerate(spans):
        for normal, triangle in band(course, left, right, patches, n * 2):
            for point, uv in triangle:
                add(point, normal, uv)
    return [new_points, new_normals, new_uvs, [(i,) for i in new_order]]


def plain_faces(doc, blob, primitive, stones):
    material = doc["materials"][primitive["material"]]["pbrMetallicRoughness"]
    image = doc["images"][doc["textures"][material["baseColorTexture"]["index"]]["source"]]
    picture = doc["bufferViews"][image["bufferView"]]
    start = picture.get("byteOffset", 0)
    with Image.open(io.BytesIO(blob[start:start + picture["byteLength"]])) as opened:
        return dressed(opened.convert("L"), stones)


def solid(path, out):
    doc, blob = read(path)
    parts = [sorted_out(doc, blob, p) for m in doc["meshes"] for p in m["primitives"]]
    stones = [dict(s, part=n) for n, part in enumerate(parts) for s in part["stones"]]
    if not stones:
        raise SystemExit("%s: no loose stones" % path)
    spans = courses(stones)
    left, right = min(p["low"][0] for p in parts), max(p["high"][0] for p in parts)
    packed, after = {}, 0
    for n, part in enumerate(parts):
        mine = [s for s in spans if statistics.mode(stone["part"] for stone in s["stones"]) == n]
        if not part["stones"]:
            after += len(part["order"]) // 3
            continue
        primitive = part["primitive"]
        arrays = rebuilt(part, mine, plain_faces(doc, blob, primitive, part["stones"]), left, right)
        indices = [primitive["attributes"][n] for n in ("POSITION", "NORMAL", "TEXCOORD_0")] + [primitive["indices"]]
        packed.update(zip(indices, arrays, strict=False))
        after += len(arrays[3]) // 3
    write(out, doc, blob, packed)
    print("%s: %d stones became %d courses at y %s; %d triangles (were %d)" % (
        path, len(stones), len(spans), ", ".join("%.2f..%.2f" % (s["low"][1], s["high"][1]) for s in spans),
        after, sum(len(p["order"]) // 3 for p in parts)))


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
