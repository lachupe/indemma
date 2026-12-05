#!/usr/bin/env python3
"""The opening each doorway piece cuts in a side, measured on its model (FIX.922, MAPEDIT.1358): data/doorway_openings.json.

    python3 tools/doorway_openings.py            # measure every doorway piece and write the table
    python3 tools/doorway_openings.py --check    # exit 1 where the table is not what the models measure

The one fact a way's leaf and frame are sized from (WayOpening.of(), read by KitFace.doorway() into the edge's `doorway.opening`): {width,
height, shape, depth} of the clear way through a doorway piece, by its file under assets/ (no extension). Measured, never named: the piece's
triangles are laid flat on its face (x across, y up) and the cells no triangle covers are open, as CaveKit.opening() casts rays through it;
the doorway is the open run round the middle in each row from the foot up, for as long as the run stays inside the piece (a run that
reaches its edge went round the piece, not through it). `width` the narrowest run over the lower half (the jambs a leaf stands between),
`height` the top of the last such row (the crown, or the lintel's foot), `shape` "arch" where the run near the top has closed in to less
than ARCH_SHARE of the width (a leaf there must be arched or tucked into the crown), else "square". A piece open to its top (no lintel: a
ruin's broken gate) is "open", its height the piece's. `depth` the piece's through the wall (a leaf hangs half of it in from a face).
A piece shut by its own doors (a kit that carries its own, WallKitRule.hangs_leaf() false) is measured on its open twin (gate-open).

The door leaf models are measured here too (FIX.922, the user: "the door form has to pass"), into the table's `leaves`: {width, height,
depth, shape} of each leaf model's own outline as modelled (its bounds and its form: "arch" where the covered run near its top has closed in
to less than ARCH_SHARE of its width, as an opening's, else "square"; one leaf of a pair is measured alone: a pair of arched halves is an
arch). WayOpening.leaf_form() and tools/door_fit.py read them: an arched leaf hangs only in an arched opening and a square one never in an
arch, and a model leaf is not stretched past door_fit.ASPECT_TOLERANCE of its own aspect.
"""
import argparse
import glob
import json
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join("data", "doorway_openings.json")
STEP = 0.05                      # CaveKit.OPENING_STEP
ARCH_SHARE = 0.8                 # the run at ARCH_AT of the height narrower than this share of the width: an arch
ARCH_AT = 0.9
# The doorway pieces: the packs' (KitFace.WAY_FILES in CaveRule.FAMILIES' packs) and every wall kit's (WallKitRule.KITS' gate files).
# The leaf models (WallKitRule's own_leaf / named_leaves / TIMBER_GATE_LEAF / IRON_GATE_LEAF, and CaveKit.door_leaf(): the "door" node of the
# worked-stone pack's gate-door): file under assets/ (no extension) -> the node measured ("" the whole model).
LEAF_PATTERNS = ("wallkits/*/*leaf*.glb",)
LEAF_NODES = {"dungeonkit/gate-door": "door"}
PATTERNS = ("dungeonkit/gate.glb", "dungeonkit/gate-rock.glb", "cavekit/gate.glb", "cavekit/gate-rock.glb", "wallkits/*/gate*.glb",
            "props/meshy-desolation-models/Ruin_Doorway_*.glb")      # a ruined kit's doorway from the desolation pack (WallKitRule.DESOLATION)


def triangles(path, only=""):
    """Every triangle of the .glb at `path`, in the model's own frame, [n, 3, 3]; of the node named `only` (and its children) where given,
    in that node's own frame."""
    with open(path, "rb") as handle:
        data = handle.read()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    at = 20 + size
    blob = data[at + 8: at + 8 + struct.unpack_from("<I", data, at)[0]]

    def accessor(i, comps):
        acc = doc["accessors"][i]
        view = doc["bufferViews"][acc["bufferView"]]
        kind = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[acc["componentType"]]
        start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        width = np.dtype(kind).itemsize * comps
        stride = view.get("byteStride") or width
        raw = np.frombuffer(blob[start:start + stride * (acc["count"] - 1) + width], dtype=np.uint8)
        rows = np.lib.stride_tricks.as_strided(raw, (acc["count"], width), (stride, 1)).copy()
        return rows.view(kind).reshape(acc["count"], comps)

    def local(node):
        if "matrix" in node:
            return np.array(node["matrix"], dtype=float).reshape(4, 4).T
        x, y, z, w = node.get("rotation", [0.0, 0.0, 0.0, 1.0])
        out = np.eye(4)
        out[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                                [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                                [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(node.get("scale", [1.0, 1.0, 1.0]))
        out[:3, 3] = node.get("translation", [0.0, 0.0, 0.0])
        return out

    out = []
    stack = [(i, np.eye(4)) for i in doc["scenes"][doc.get("scene", 0)]["nodes"]]
    if only:
        stack = [(i, np.eye(4)) for i, node in enumerate(doc["nodes"]) if node.get("name") == only]
    while stack:
        i, parent = stack.pop()
        node = doc["nodes"][i]
        world = parent @ local(node)
        for prim in doc["meshes"][node["mesh"]]["primitives"] if "mesh" in node else ():
            points = accessor(prim["attributes"]["POSITION"], 3).astype(float)
            points = (np.c_[points, np.ones(len(points))] @ world.T)[:, :3]
            index = accessor(prim["indices"], 1).ravel() if "indices" in prim else np.arange(len(points))
            out.append(points[index.reshape(-1, 3)])
        stack.extend((c, world) for c in node.get("children", []))
    return np.concatenate(out)


def covered(tris, xs, ys):
    """[rows, columns] True where a triangle covers the cell's middle, seen through the piece's depth."""
    grid_x, grid_y = np.meshgrid(xs, ys)
    cover = np.zeros(grid_x.shape, bool)
    for a, b, c in tris[:, :, :2]:
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-12:
            continue
        box = (grid_x >= min(a[0], b[0], c[0])) & (grid_x <= max(a[0], b[0], c[0])) & (grid_y >= min(a[1], b[1], c[1])) & (grid_y <= max(a[1], b[1], c[1]))
        if not box.any():
            continue
        px, py = grid_x[box], grid_y[box]
        l1 = ((b[1] - c[1]) * (px - c[0]) + (c[0] - b[0]) * (py - c[1])) / d
        l2 = ((c[1] - a[1]) * (px - c[0]) + (a[0] - c[0]) * (py - c[1])) / d
        cover[box] |= (l1 >= -1e-9) & (l2 >= -1e-9) & (1 - l1 - l2 >= -1e-9)
    return cover


def measure(path):
    """{width, height, shape} of the doorway through the model at `path`; None where it has none."""
    tris = triangles(path)
    lo, hi = tris.reshape(-1, 3).min(0), tris.reshape(-1, 3).max(0)
    xs = np.arange(lo[0] + STEP / 2, hi[0], STEP)
    ys = np.arange(lo[1] + STEP / 2, hi[1], STEP)
    cover = covered(tris, xs, ys)
    middle = int(np.argmin(np.abs(xs - (lo[0] + hi[0]) / 2.0)))
    row = 0
    while row < len(ys) // 4 and cover[row, middle]:
        row += 1
    runs, top, open_top = [], None, False
    while row < len(ys) and not cover[row, middle]:
        left = right = middle
        while left > 0 and not cover[row, left - 1]:
            left -= 1
        while right < len(xs) - 1 and not cover[row, right + 1]:
            right += 1
        if left == 0 or right == len(xs) - 1:
            if runs:
                break           # the run went round the piece: above the doorway, or no lintel over it
            row += 1
            continue
        runs.append((float(ys[row]), float(xs[right] - xs[left] + STEP)))
        top = float(ys[row] + STEP / 2)
        row += 1
    if not runs:
        return None
    open_top = row >= len(ys) or (row < len(ys) and not cover[row, middle])
    low = [w for y, w in runs if y <= runs[0][0] + (top - runs[0][0]) * 0.5] or [runs[0][1]]
    width = float(np.median(low)) if len(low) > 4 else min(low)
    near_top = [w for y, w in runs if y >= runs[0][0] + (top - runs[0][0]) * ARCH_AT]
    shape = "open" if open_top else "arch" if near_top and min(near_top) < ARCH_SHARE * width else "square"
    return {"width": round(width, 2), "height": round(top if not open_top else float(hi[1]), 2), "shape": shape, "depth": round(float(hi[2] - lo[2]), 2)}


def leaf(path, only=""):
    """{width, height, depth, shape} of the leaf model at `path` (the node `only` where given): its bounds and its outline's form."""
    tris = triangles(path, only)
    lo, hi = tris.reshape(-1, 3).min(0), tris.reshape(-1, 3).max(0)
    xs = np.arange(lo[0] + STEP / 2, hi[0], STEP)
    ys = np.arange(lo[1] + STEP / 2, hi[1], STEP)
    runs = covered(tris, xs, ys).sum(1) * STEP
    width = float(np.median(runs[: max(len(runs) // 2, 1)]))
    near_top = runs[ys >= lo[1] + (hi[1] - lo[1]) * ARCH_AT]
    shape = "arch" if len(near_top) and float(near_top.min()) < ARCH_SHARE * width else "square"
    return {"width": round(float(hi[0] - lo[0]), 2), "height": round(float(hi[1] - lo[1]), 2), "depth": round(float(hi[2] - lo[2]), 2),
            "shape": shape}


def leaves(root=HERE):
    """The leaf models' table: file -> leaf()."""
    out = {}
    names = {os.path.relpath(p, os.path.join(root, "assets"))[:-4] for pattern in LEAF_PATTERNS
             for p in glob.glob(os.path.join(root, "assets", pattern))}
    names |= {n for n in LEAF_NODES if os.path.exists(os.path.join(root, "assets", n + ".glb"))}
    for name in sorted(names):
        out[name] = leaf(os.path.join(root, "assets", name + ".glb"), LEAF_NODES.get(name, ""))
    return out


def table(root=HERE):
    out = {}
    for pattern in PATTERNS:
        for path in sorted(glob.glob(os.path.join(root, "assets", pattern))):
            name = os.path.relpath(path, os.path.join(root, "assets"))[:-4]
            if "leaf" in os.path.basename(name):
                continue
            got = measure(path)
            twin = path.replace("/gate.glb", "/gate-open.glb")
            if not got and twin != path and os.path.exists(twin):
                got = measure(twin)        # shut by its own doors: the open twin's opening
            if got:
                out[name] = got
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args(argv)
    made = table()
    forms = leaves()
    path = os.path.join(HERE, OUT)
    doc = {"by": "tools/doorway_openings.py: measured on each doorway piece's model and each leaf model (FIX.922)", "openings": made,
           "leaves": forms}
    if args.check:
        with open(path) as handle:
            kept_doc = json.load(handle)
        wrong = []
        for part, got in (("openings", made), ("leaves", forms)):
            kept = kept_doc.get(part, {})
            for k in sorted(set(kept) | set(got)):
                if kept.get(k) != got.get(k):
                    wrong.append(k)
                    print("%s %s: table %s, model %s" % (part, k, kept.get(k), got.get(k)))
        return 1 if wrong else 0
    with open(path, "w") as handle:
        json.dump(doc, handle, indent=1, sort_keys=True)
        handle.write("\n")
    for k, v in sorted(made.items()) + sorted(forms.items()):
        print(k, v)
    return 0


if __name__ == "__main__":
    sys.exit(main())
