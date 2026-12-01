#!/usr/bin/env python3
"""Finds and drops the stray parts of a model: connected parts hanging in the air apart from the rest of it.

Meshy leaves one now and then. The castle's tower (assets/props/meshy-entrances/Entrance_Castle_Tower.glb, every
tower entrance of the map) had two: a sliver of 66 triangles, 0.06 x 0.23 x 0.02, with its foot 0.32 over the top of
the tower (1.45 of a model whose box was 2.0 tall for it), and a round drum of 1,270 triangles 0.32 over the walls
under it, nothing holding it. Drawn over every tower as a stick in the sky and a turret in the air (the user,
2026-10-08, from End of the Worn Trail: "there are hanging objects on the right side, above the castle", TODO
MAPEDIT.18); and the model was fitted by its box, so the tower itself stood at 0.73 of the height meant for it.

A part is connected triangles, the vertices welded by position (Meshy parts them along texture seams). A part is
stray when it holds under --max-share of the model's triangles (0.25), no vertex of it comes within --gap of the
model's height (0.05) of a vertex of any other part, and its foot is that far over the model's floor. A listing is
to be looked at before anything is written. Without --write the parts are only listed (exit 1 where one is stray);
with it (and --in-place: the file itself is written, tools/write_guard.py) the file is written again without them, its vertices and its box with them, everything else as it was (the
materials, the texture, the names). Only a model of one indexed mesh primitive in one buffer, as the kits' pieces are.

  tools/meshy_kit/drop_floaters.py assets/props/meshy-entrances/*.glb
  tools/meshy_kit/drop_floaters.py --write --in-place assets/props/meshy-entrances/Entrance_Castle_Tower.glb
"""
import argparse, json, os, struct, sys
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402  never over the input without --in-place

COMPONENT = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
COUNT = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read_glb(path):
    data = open(path, "rb").read()
    magic, version, length = struct.unpack("<III", data[:12])
    if magic != 0x46546C67:
        raise ValueError("%s is not a GLB" % path)
    offset, document, binary = 12, None, b""
    while offset < length:
        size, kind = struct.unpack("<II", data[offset:offset + 8])
        chunk = data[offset + 8:offset + 8 + size]
        offset += 8 + size
        if kind == 0x4E4F534A:
            document = json.loads(chunk)
        elif kind == 0x004E4942:
            binary = chunk
    return document, binary


def read_accessor(document, binary, index):
    accessor = document["accessors"][index]
    view = document["bufferViews"][accessor["bufferView"]]
    kind = np.dtype("<" + COMPONENT[accessor["componentType"]])
    width = COUNT[accessor["type"]]
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    stride = view.get("byteStride", 0)
    if stride and stride != kind.itemsize * width:
        raise ValueError("interleaved buffers are not read")
    return np.frombuffer(binary, dtype=kind, count=accessor["count"] * width, offset=start).reshape(accessor["count"], width)


def parts_of(positions, triangles):
    """The connected parts, largest first: (triangle rows, low corner, high corner)."""
    _, welded = np.unique(np.round(positions, 5), axis=0, return_inverse=True)
    welded = welded.reshape(-1)
    parent = np.arange(welded.max() + 1)

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for a, b, c in welded[triangles]:
        for other in (b, c):
            ra, ro = find(a), find(other)
            if ra != ro:
                parent[ro] = ra
    roots = np.array([find(a) for a in welded[triangles[:, 0]]])
    parts = []
    for root in np.unique(roots):
        rows = np.nonzero(roots == root)[0]
        points = positions[np.unique(triangles[rows])]
        parts.append((rows, points.min(0), points.max(0)))
    parts.sort(key=lambda part: -len(part[0]))
    return parts


def clearances(positions, triangles, parts, reach):
    """For each part, whether a vertex of another part lies within `reach` of one of its own (True: it touches)."""
    owner = np.full(len(positions), -1, dtype=np.int64)
    for index, part in enumerate(parts):
        owner[np.unique(triangles[part[0]])] = index
    cells = np.floor(positions / reach).astype(np.int64)
    held = {}
    for vertex, cell in enumerate(map(tuple, cells)):
        if owner[vertex] >= 0:
            held.setdefault(cell, []).append(vertex)
    touches = [False] * len(parts)
    steps = [(i, j, k) for i in (-1, 0, 1) for j in (-1, 0, 1) for k in (-1, 0, 1)]
    for index, part in enumerate(parts):
        if index == 0:
            touches[index] = True
            continue
        for vertex in np.unique(triangles[part[0]]):
            cell = cells[vertex]
            for step in steps:
                for other in held.get((cell[0] + step[0], cell[1] + step[1], cell[2] + step[2]), ()):
                    if owner[other] != index and np.linalg.norm(positions[other] - positions[vertex]) <= reach:
                        touches[index] = True
                        break
                if touches[index]:
                    break
            if touches[index]:
                break
    return touches


def stray_parts(positions, triangles, parts, height, max_share, gap, floor):
    touches = None
    stray = []
    for index, part in enumerate(parts):
        # Not what lies on the model's floor (a slab, a stone by a keep's wall): that hangs nowhere.
        if index == 0 or len(part[0]) >= max_share * len(triangles) or part[1][1] - floor <= gap * height:
            continue
        if touches is None:
            touches = clearances(positions, triangles, parts, gap * height)
        if not touches[index]:
            stray.append(index)
    return stray


def write_glb(path, document, binary, primitive, keep_rows, triangles):
    """The file again with only `keep_rows` of the primitive's triangles and the vertices they use."""
    used = np.unique(triangles[keep_rows])
    renumber = np.full(int(triangles.max()) + 1, -1, dtype=np.int64)
    renumber[used] = np.arange(len(used))
    indices = renumber[triangles[keep_rows]].reshape(-1)
    replaced = {}
    for name, index in primitive["attributes"].items():
        values = read_accessor(document, binary, index)[used]
        replaced[index] = values
        accessor = document["accessors"][index]
        accessor["count"] = len(used)
        if name == "POSITION":
            accessor["min"] = [float(v) for v in values.min(0)]
            accessor["max"] = [float(v) for v in values.max(0)]
    accessor = document["accessors"][primitive["indices"]]
    kind = np.dtype("<" + COMPONENT[accessor["componentType"]])
    replaced[primitive["indices"]] = indices.astype(kind).reshape(-1, 1)
    accessor["count"] = len(indices)
    by_view = {document["accessors"][index]["bufferView"]: values for index, values in replaced.items()}
    out = bytearray()
    for index, view in enumerate(document["bufferViews"]):
        start = view.get("byteOffset", 0)
        chunk = by_view[index].tobytes() if index in by_view else binary[start:start + view["byteLength"]]
        while len(out) % 4:
            out.append(0)
        view["byteOffset"] = len(out)
        view["byteLength"] = len(chunk)
        out.extend(chunk)
    while len(out) % 4:
        out.append(0)
    document["buffers"][0]["byteLength"] = len(out)
    text = json.dumps(document, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as handle:
        handle.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(out)))
        handle.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        handle.write(struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("files", nargs="+")
    parser.add_argument("--max-share", type=float, default=0.25)
    parser.add_argument("--gap", type=float, default=0.05)
    parser.add_argument("--write", action="store_true", help="write each file again without its strays: with --in-place only")
    args = write_guard.parse(parser)
    if args.write and not args.in_place:
        sys.exit("drop_floaters.py: --write rewrites the files themselves: give --in-place too, on copies only, never on "
                 "a kept or paid source (tools/write_guard.py)")
    found = 0
    for path in args.files:
        document, binary = read_glb(path)
        primitives = [p for mesh in document.get("meshes", []) for p in mesh["primitives"]]
        if len(primitives) != 1 or "indices" not in primitives[0] or len(document.get("buffers", [])) != 1:
            print("%s: not one indexed primitive in one buffer; left alone" % path)
            continue
        primitive = primitives[0]
        positions = read_accessor(document, binary, primitive["attributes"]["POSITION"]).astype(np.float64)
        triangles = read_accessor(document, binary, primitive["indices"]).reshape(-1, 3).astype(np.int64)
        parts = parts_of(positions, triangles)
        height = float(positions[:, 1].max() - positions[:, 1].min())
        stray = stray_parts(positions, triangles, parts, height, args.max_share, args.gap, float(positions[:, 1].min()))
        print("%s: %d triangles in %d parts, %.4f tall, %d stray" % (path, len(triangles), len(parts), height, len(stray)))
        for index in stray:
            rows, low, high = parts[index]
            print("  stray: %d triangles, box %s to %s" % (len(rows), np.round(low, 3).tolist(), np.round(high, 3).tolist()))
        found += len(stray)
        if stray and args.write:
            keep = np.sort(np.concatenate([parts[index][0] for index in range(len(parts)) if index not in stray]))
            write_glb(path, document, binary, primitive, keep, triangles)
            kept = positions[np.unique(triangles[keep])]
            size = kept.max(0) - kept.min(0)
            print("  written without them: %d triangles, %.4f wide, %.4f tall, %.4f deep" % (len(keep), size[0], size[1], size[2]))
    return 1 if found and not args.write else 0


if __name__ == "__main__":
    sys.exit(main())
