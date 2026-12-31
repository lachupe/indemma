#!/usr/bin/env python3
"""Leans the top of a rock model back into the land behind it, and gives its bare rock a surface of its own (MAPEDIT.1814).

A generated gate stood tallest at its back, so over the land it is set into it read "/-|": a slope up from the door and
an upright back in the air. The user: "It could be |-\\": an upright face over the door, a flat stretch, then a fall into
the mountain. Vertices only move: no cut, no remesh, no decimation, the same triangles with the same UVs.

  --top Z:Y,Z:Y,...   the height the top shall have along the depth (z, the front is +z), straight between the points.
                      The model's own top is read as a smooth sheet over x and z and laid on this line; what stands out of
                      that sheet (blocks, ledges) stays, so the carving is kept. Heights are stretched over a foot.
  --hold X0:X1:Z0:Y   nothing lower than Y moves in height where x is in X0..X1 and z over Z0 (a door, its wall, its
                      steps); beside and behind it the foot eases down to the model's floor over --ease units.
  --sides IN:BY       each side is drawn in by BY units, from nothing at |x| = IN to all of it at the side.
  --front X:FROM:TO,...  the front drawn back: at X the depth from FROM to the model's own front ends at TO instead, straight
                      between the points (a corner that would stand out over a drop).
  --split NAME        the faces outside every --keep box become a second surface whose material is called NAME (a piece's
                      `land_rock` list names it); --keep X0:X1,Y0:Y1,Z0:Z1 (repeatable) by the middle of a face.

Nodes other than --node (the first mesh node unless said) are copied byte for byte: hung leaves and their hinges stay.

  tools/meshy_kit/lean_top.py --input gate.glb --output gate_leaned.glb --top=-7.5:4.5,-2:9.5,7.5:9.5 --hold=-2.5:4.5:-1:7.5
"""
import argparse
import copy
import json
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.dirname(HERE)]
import write_guard  # noqa: E402  never over the input without --in-place
from drop_floaters import COMPONENT, COUNT, read_accessor, read_glb  # noqa: E402

GRID = 0.5
STEP = 0.001


def numbers(text, sep=":"):
    return [float(part) for part in text.split(sep)]


def ease(value):
    value = np.clip(value, 0.0, 1.0)
    return value * value * (3.0 - 2.0 * value)


def top_sheet(corners, least):
    """[(x, z, y)] the highest point of the model over each grid point that has rock above `least`."""
    low, high = corners.min((0, 1)), corners.max((0, 1))
    found = []
    a, b, c = corners[:, 0], corners[:, 1], corners[:, 2]
    area = (b[:, 0] - a[:, 0]) * (c[:, 2] - a[:, 2]) - (b[:, 2] - a[:, 2]) * (c[:, 0] - a[:, 0])
    flat = np.abs(area) > 1e-9
    a, b, c, area = a[flat], b[flat], c[flat], area[flat]
    for x in np.arange(low[0] + GRID / 2, high[0], GRID):
        for z in np.arange(low[2] + GRID / 2, high[2], GRID):
            u = ((x - a[:, 0]) * (c[:, 2] - a[:, 2]) - (z - a[:, 2]) * (c[:, 0] - a[:, 0])) / area
            v = ((b[:, 0] - a[:, 0]) * (z - a[:, 2]) - (b[:, 2] - a[:, 2]) * (x - a[:, 0])) / area
            over = (u >= 0) & (v >= 0) & (u + v <= 1)
            if over.any():
                y = (a[over, 1] + u[over] * (b[over, 1] - a[over, 1]) + v[over] * (c[over, 1] - a[over, 1])).max()
                if y > least:
                    found.append((x, z, y))
    return np.array(found)


class Lean:
    def __init__(self, corners, args):
        self.low, self.high = corners.min((0, 1)), corners.max((0, 1))
        self.line = np.array([numbers(point) for point in args.top.split(",")]) if args.top else None
        if self.line is not None and (np.diff(self.line[:, 0]) <= 0).any():
            sys.exit("lean_top.py: --top runs from the back to the front, z growing")
        self.hold = numbers(args.hold) if args.hold else None
        self.reach = args.ease
        self.blur, self.relief = args.blur, args.relief
        self.sides = numbers(args.sides) if args.sides else None
        self.front = np.array([numbers(point) for point in args.front.split(",")]) if args.front else None
        self.sheet = top_sheet(corners, self.low[1] + args.least * (self.high[1] - self.low[1])) if args.top else None

    def foot(self, x, z):
        floor = np.full(len(x), self.low[1])
        if self.hold is None:
            return floor
        x0, x1, z0, y = self.hold
        inside = ease(1 - (x0 - x) / self.reach) * ease(1 - (x - x1) / self.reach) * ease(1 - (z0 - z) / self.reach)
        return floor + (y - floor) * inside

    def __call__(self, points):
        out = points.astype(np.float64).copy()
        x, y, z = out[:, 0].copy(), out[:, 1].copy(), out[:, 2].copy()
        if self.line is not None:
            own, wanted = np.empty(len(x)), np.empty(len(x))
            lines = np.interp(self.sheet[:, 1], self.line[:, 0], self.line[:, 1])
            for start in range(0, len(x), 2000):
                part = slice(start, start + 2000)
                far = (x[part, None] - self.sheet[None, :, 0]) ** 2 + (z[part, None] - self.sheet[None, :, 1]) ** 2
                near = np.exp((far.min(1)[:, None] - far) / (2 * self.blur * self.blur))
                near /= near.sum(1)[:, None]
                own[part], wanted[part] = near @ self.sheet[:, 2], near @ lines
            foot = self.foot(x, z)
            over = y > foot
            raised = foot + (y - foot) * (wanted - foot) / (own - foot)
            out[over, 1] = np.where(raised > wanted, wanted + (raised - wanted) * self.relief, raised)[over]
        if self.front is not None:
            start, end = (np.interp(x, self.front[:, 0], self.front[:, column]) for column in (1, 2))
            past = z > start
            out[past, 2] = (start + (z - start) * (end - start) / (self.high[2] - start))[past]
        if self.sides is not None:
            start, by = self.sides
            for sign, edge in ((1.0, self.high[0]), (-1.0, -self.low[0])):
                past = x * sign > start
                share = (x[past] * sign - start) / (edge - start)
                out[past, 0] -= sign * by * share * share * (3.0 - 2.0 * share) if by * 1.5 < edge - start else sign * by * share
        return out

    def normals(self, points, normals):
        """The normals turned as the surface is: by the inverse transpose of the move's own slope at each vertex."""
        columns = [(self(points + step) - self(points - step)) / (2 * STEP) for step in np.eye(3) * STEP]
        turned = np.einsum("nij,nj->ni", np.linalg.inv(np.stack(columns, -1)).transpose(0, 2, 1), normals.astype(np.float64))
        return turned / np.maximum(np.linalg.norm(turned, axis=1), 1e-12)[:, None]


def write(path, document, binary, reshaped, surfaces):
    """The file again with the one surface of mesh number `reshaped` replaced: [(material, {attribute: values}, indices)]; all other data as it was."""
    document = copy.deepcopy(document)
    used = [{i for p in mesh["primitives"] for i in (*p["attributes"].values(), p["indices"])} for mesh in document["meshes"]]
    dropped = used[reshaped].difference(*used[:reshaped], *used[reshaped + 1:])
    chunks, views, accessors, renumber = bytearray(), [], [], {}

    def add(data, view):
        while len(chunks) % 4:
            chunks.append(0)
        views.append(dict(view, buffer=0, byteOffset=len(chunks), byteLength=len(data)))
        chunks.extend(data)
        return len(views) - 1

    kept = {a["bufferView"] for i, a in enumerate(document["accessors"]) if i not in dropped}
    kept |= {i["bufferView"] for i in document.get("images", []) if "bufferView" in i}
    moved = {}
    for index in sorted(kept):
        view = document["bufferViews"][index]
        start = view.get("byteOffset", 0)
        moved[index] = add(binary[start:start + view["byteLength"]], view)

    def accessor(values, kind, component, target, bounds=False):
        entry = {"bufferView": add(values.astype(np.dtype("<" + COMPONENT[component])).tobytes(), {"target": target}),
                 "componentType": component, "count": len(values), "type": kind}
        if bounds:
            single = values.astype(np.float32)
            entry.update(min=[float(v) for v in single.min(0)], max=[float(v) for v in single.max(0)])
        accessors.append(entry)
        return len(accessors) - 1

    made = []
    for material, attributes, indices in surfaces:
        named = {name: accessor(values, {n: k for k, n in COUNT.items()}[values.shape[1]], 5126, 34962, name == "POSITION")
                 for name, values in attributes.items()}
        made.append({"attributes": named, "indices": accessor(indices.reshape(-1, 1), "SCALAR", 5123 if indices.max() < 65535 else 5125, 34963),
                     "material": material})
    for index, entry in enumerate(document["accessors"]):
        if index not in dropped:
            renumber[index] = len(accessors)
            accessors.append(dict(entry, bufferView=moved[entry["bufferView"]]))
    for number, mesh in enumerate(document["meshes"]):
        mesh["primitives"] = made if number == reshaped else [
            dict(p, attributes={k: renumber[v] for k, v in p["attributes"].items()}, indices=renumber[p["indices"]]) for p in mesh["primitives"]]
    for image in document.get("images", []):
        if "bufferView" in image:
            image["bufferView"] = moved[image["bufferView"]]
    while len(chunks) % 4:
        chunks.append(0)
    document.update(accessors=accessors, bufferViews=views, buffers=[{"byteLength": len(chunks)}])
    text = json.dumps(document, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "xb") as handle:
        handle.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(chunks)))
        handle.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        handle.write(struct.pack("<II", len(chunks), 0x004E4942) + bytes(chunks))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True, help="a new file: an existing one is refused")
    parser.add_argument("--node", help="the mesh node to reshape (default: the first)")
    parser.add_argument("--top")
    parser.add_argument("--least", type=float, default=0.5, help="the share of the height under which nothing is top (0.5)")
    parser.add_argument("--hold")
    parser.add_argument("--ease", type=float, default=2.0)
    parser.add_argument("--sides")
    parser.add_argument("--front")
    parser.add_argument("--blur", type=float, default=1.4, help="how far the smooth sheet looks round itself: less makes the top flatter (1.4)")
    parser.add_argument("--relief", type=float, default=1.0, help="the share kept of what stands over the line: less takes peaks off (1)")
    parser.add_argument("--split")
    parser.add_argument("--keep", action="append", default=[])
    args = write_guard.parse(parser, argv)
    document, binary = read_glb(args.input)
    node = next(n for n in document["nodes"] if "mesh" in n and args.node in (None, n.get("name")))
    primitives = document["meshes"][node["mesh"]]["primitives"]
    if len(primitives) != 1 or any(key in node for key in ("matrix", "rotation", "scale", "translation")):
        sys.exit("lean_top.py: %s is not one surface at its own place" % node.get("name"))
    primitive = primitives[0]
    attributes = {name: read_accessor(document, binary, index) for name, index in primitive["attributes"].items()}
    if "TANGENT" in attributes:
        sys.exit("lean_top.py: the model carries tangents, which this does not turn")
    points = attributes["POSITION"].astype(np.float64)
    triangles = read_accessor(document, binary, primitive["indices"]).reshape(-1, 3).astype(np.int64)
    lean = Lean(points[triangles], args)
    attributes["NORMAL"] = lean.normals(points, attributes["NORMAL"]).astype(np.float32)
    after = lean(points)
    still = np.abs(after - points).max(1) < 1e-9
    attributes["POSITION"] = np.where(still[:, None], points, after).astype(np.float32)
    before = np.cross(points[triangles[:, 1]] - points[triangles[:, 0]], points[triangles[:, 2]] - points[triangles[:, 0]])
    own = np.ones(len(triangles), bool)
    if args.split:
        middle = points[triangles].mean(1)
        own[:] = False
        for box in args.keep:
            spans = np.array([numbers(span) for span in box.split(",")])
            own |= ((middle >= spans[:, 0]) & (middle <= spans[:, 1])).all(1)
        rock = copy.deepcopy(document["materials"][primitive["material"]])
        rock["name"] = args.split
        document["materials"].append(rock)
    surfaces = []
    for material, faces in ((primitive.get("material"), triangles[own]), (len(document["materials"]) - 1, triangles[~own])):
        if len(faces):
            used, again = np.unique(faces, return_inverse=True)
            surfaces.append((material, {name: values[used] for name, values in attributes.items()}, again.reshape(-1)))
    write(args.output, document, binary, node["mesh"], surfaces)
    size = after.max(0) - after.min(0)
    print("LEAN %d triangles as before (%d upside down), %d on their own surface, %.4f wide, %.4f tall, %.4f deep, x %.4f..%.4f, %d of %d points moved" % (
        len(triangles), int((np.einsum("ij,ij->i", before, np.cross(after[triangles[:, 1]] - after[triangles[:, 0]], after[triangles[:, 2]] - after[triangles[:, 0]])) < 0).sum()),
        int((~own).sum()), size[0], size[1], size[2], after[:, 0].min(), after[:, 0].max(), int((~still).sum()), len(points)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
