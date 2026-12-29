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
than ARCH_SHARE of the width (a leaf there must be arched or tucked into the crown), else "square"; "stepped" where a piece named in
data/props/wall_kits.json `stepped_heads` closes in by corbels, behind which a square leaf stands (FIX.2213). A piece open to its top (no lintel: a
ruin's broken gate) is "open", its height the piece's. `depth` is the throat's through the wall: the run of depth over which rays cast
across the opening's lower half find the jambs no wider apart than `width` (THROAT_SLACK), taken both ways from the side line the piece is laid on to the nearer end of it; a leaf
hangs half of it in from a face, so it stands between its jambs and never in a carved splay or reveal in front of them (FIX.794, Kizdin).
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
import math
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [HERE]
from bake.room_rules import wall_kits  # noqa: E402
from bake.side_pieces import city_ring  # noqa: E402

OUT = os.path.join("data", "doorway_openings.json")
SKINS = os.path.join("data", "leaf_skins.json")
STEP = 0.05                      # CaveKit.OPENING_STEP
ARCH_SHARE = 0.8                 # the run at ARCH_AT of the height narrower than this share of the width: an arch
ARCH_AT = 0.9
THROAT_SLACK = 2 * STEP
THROAT_ROWS = 5
THROAT_FOOT = 0.3
FLOOR_SLOPE = 0.7
FLOOR_MOST = 1.0
FLOOR_SPAN = 0.4
FLOOR_CELLS = (17, 49)
FLOOR_SHARE = 0.5
# The leaf models (WallKitRule's own_leaf / named_leaves / TIMBER_GATE_LEAF / IRON_GATE_LEAF, and CaveKit.door_leaf(): the "door" node of the
# worked-stone pack's gate-door): file under assets/ (no extension) -> the node measured ("" the whole model).
LEAF_PATTERNS = ("wallkits/*/*leaf*.glb", "house_parts/*/*leaf*.glb")
LEAF_NODES = {"dungeonkit/gate-door": "door"}
KIT_PATTERNS = ("wallkits/*/gate*.glb", "house_parts/*/gate*.glb", "props/meshy-desolation-models/Ruin_Doorway_*.glb")


def patterns():
    kits = {wall_kits.path_of(kit, piece)[len("res://assets/"):] for kit in wall_kits.kits() for piece in wall_kits.way_files() if wall_kits.has_piece(kit, piece)}
    packs = tuple("%s/%s.glb" % (pack, file) for pack in wall_kits.packs().values() for file in wall_kits.way_files().values())
    return packs + KIT_PATTERNS + tuple(sorted(kits))


def reader(path):
    """The glTF document of the .glb at `path`, its accessor reader and its node-transform reader."""
    with open(path, "rb") as handle:
        data = handle.read()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    at = 20 + size
    blob = data[at + 8: at + 8 + struct.unpack_from("<I", data, at)[0]] if len(data) > at + 8 else b""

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

    return doc, accessor, local


def triangles(path, only=""):
    """Every triangle of the .glb at `path`, in the model's own frame, [n, 3, 3]; of the node named `only` (and its children) where given,
    in that node's own frame."""
    doc, accessor, local = reader(path)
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
                break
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
    height = top if not open_top else float(hi[1])
    return {"width": round(width, 2), "height": round(height, 2), "shape": shape, "depth": throat(tris, lo, hi, width, height)}


def floor(path):
    tris = triangles(path)
    lo, hi = tris.reshape(-1, 3).min(0), tris.reshape(-1, 3).max(0)
    found = measure(path) or measure(path.replace("/gate.glb", "/gate-open.glb"))
    if not found:
        return None
    normals = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    up = tris[normals[:, 1] > FLOOR_SLOPE * np.maximum(np.linalg.norm(normals, axis=1), 1e-9)] - np.array([0.0, lo[1], 0.0])
    plan = up[up[:, :, 1].min(1) < FLOOR_MOST][:, :, [0, 2, 1]]
    xs = (lo[0] + hi[0]) / 2.0 + np.linspace(-FLOOR_SPAN, FLOOR_SPAN, FLOOR_CELLS[0]) * found["width"]
    zs = np.linspace(lo[2], hi[2], FLOOR_CELLS[1] + 2)[1:-1]
    grid_x, grid_z = np.meshgrid(xs, zs)
    top = np.full(grid_x.shape, -np.inf)
    for a, b, c in plan:
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-12:
            continue
        u = ((b[1] - c[1]) * (grid_x - c[0]) + (c[0] - b[0]) * (grid_z - c[1])) / d
        v = ((c[1] - a[1]) * (grid_x - c[0]) + (a[0] - c[0]) * (grid_z - c[1])) / d
        height = u * a[2] + v * b[2] + (1.0 - u - v) * c[2]
        inside = (u >= -1e-9) & (v >= -1e-9) & (u + v <= 1 + 1e-9) & (height < FLOOR_MOST)
        top[inside] = np.maximum(top[inside], height[inside])
    laid = top[np.isfinite(top)]
    if len(laid) < FLOOR_SHARE * top.size:
        return None
    return [round(math.floor(float(laid.min()) * 100.0) / 100.0, 2), round(math.ceil(float(laid.max()) * 100.0) / 100.0, 2)]


def floors(root=HERE):
    names = {os.path.relpath(path, os.path.join(root, "assets"))[:-4] for pattern in patterns()
             for path in glob.glob(os.path.join(root, "assets", pattern)) if "leaf" not in os.path.basename(path)}
    names |= {city_ring.GATEHOUSE, *city_ring.kit_ring_files(), *city_ring.assembly_files()} | {str(row["path"])[len("res://assets/"):-4] for row in wall_kits.ring_gates()["models"].values()}
    found = {name: floor(os.path.join(root, "assets", name + ".glb")) for name in sorted(names)
             if os.path.exists(os.path.join(root, "assets", name + ".glb"))}
    return {name: heights for name, heights in found.items() if heights}


def across(tris, x, y, z):
    """The clear width between the nearest faces hit by a ray along x through (x, y, z) both ways; inf where one way hits nothing."""
    a = tris[:, 0]
    e1, e2 = tris[:, 1] - a, tris[:, 2] - a
    p = np.stack([np.zeros(len(e2)), -e2[:, 2], e2[:, 1]], axis=1)
    det = (e1 * p).sum(1)
    hit = np.abs(det) > 1e-12
    inv = np.where(hit, 1.0 / np.where(hit, det, 1.0), 0.0)
    s = np.array([x, y, z]) - a
    u = (s * p).sum(1) * inv
    q = np.cross(s, e1)
    v = q[:, 0] * inv
    t = (e2 * q).sum(1) * inv
    t = t[hit & (u >= -1e-9) & (v >= -1e-9) & (u + v <= 1 + 1e-9)]
    right = t[t > 0].min() if (t > 0).any() else np.inf
    left = -t[t < 0].max() if (t < 0).any() else np.inf
    return float(left + right)


def throat(tris, lo, hi, width, height):
    """The depth through the piece, symmetric about the side line it is laid on (z 0), within the slices where the opening is no wider than
    `width` (THROAT_SLACK) on both faces: a leaf may hang from either. The piece's whole depth where its throat does not cross the side line."""
    middle_x = (lo[0] + hi[0]) / 2.0
    ys = np.linspace(lo[1] + THROAT_FOOT, lo[1] + height * 0.5, THROAT_ROWS)
    zs = np.arange(lo[2] + STEP / 2, hi[2], STEP)
    narrow = [z for z in zs if np.median([across(tris, middle_x, y, z) for y in ys]) <= width + THROAT_SLACK]
    if not narrow or not min(narrow) < 0.0 < max(narrow):
        return round(float(hi[2] - lo[2]), 2)
    return round(float(2.0 * (min(max(narrow), -min(narrow)) + STEP / 2)), 2)


def leaf_form(runs, ys, lo, hi, width):
    near_top = runs[ys >= lo + (hi - lo) * ARCH_AT]
    return "arch" if len(near_top) and float(np.median(near_top)) < ARCH_SHARE * width else "square"


def leaf_outline(tris):
    lo, hi = tris.reshape(-1, 3).min(0), tris.reshape(-1, 3).max(0)
    xs = np.arange(lo[0] + STEP / 2, hi[0], STEP)
    ys = np.arange(lo[1] + STEP / 2, hi[1], STEP)
    runs = covered(tris, xs, ys).sum(1) * STEP
    width = float(np.median(runs[: max(len(runs) // 2, 1)]))
    return {"width": round(float(hi[0] - lo[0]), 2), "height": round(float(hi[1] - lo[1]), 2), "depth": round(float(hi[2] - lo[2]), 2),
            "shape": leaf_form(runs, ys, lo[1], hi[1], width)}


def surround(tris):
    ids = np.unique(np.round(tris.reshape(-1, 3), 4), axis=0, return_inverse=True)[1].reshape(-1, 3)
    parent = list(range(int(ids.max()) + 1))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for a, b, c in ids.tolist():
        parent[find(a)] = find(b)
        parent[find(b)] = find(c)
    part = np.array([find(a) for a in ids[:, 0].tolist()])
    lo, hi = tris.reshape(-1, 3).min(0), tris.reshape(-1, 3).max(0)
    xs = np.linspace(lo[0] + 0.25 * (hi - lo)[0], hi[0] - 0.25 * (hi - lo)[0], 9)
    ys = np.linspace(lo[1] + 0.1 * (hi - lo)[1], lo[1] + 0.7 * (hi - lo)[1], 9)
    out = np.zeros(len(tris), bool)
    for one in np.unique(part):
        mine = part == one
        own = tris[mine].reshape(-1, 3)
        if mine.all() or ((own.max(0) - own.min(0)) < 0.95 * (hi - lo)).any():
            continue
        if covered(tris[mine], xs, ys).mean() < 0.5 < covered(tris[~mine], xs, ys).mean():
            out |= mine
    return out


def unframed(path):
    doc, accessor, local = reader(path)
    nodes = [n for n in doc["nodes"] if "mesh" in n]
    if len(nodes) != 1 or len(doc["meshes"][nodes[0]["mesh"]]["primitives"]) != 1:
        return None
    [prim] = doc["meshes"][nodes[0]["mesh"]]["primitives"]
    world = local(nodes[0])
    points = accessor(prim["attributes"]["POSITION"], 3).astype(float)
    points = (np.c_[points, np.ones(len(points))] @ world.T)[:, :3]
    faces = accessor(prim["indices"], 1).ravel().reshape(-1, 3).astype(int)
    drop = surround(points[faces])
    if not drop.any():
        return None
    normals = accessor(prim["attributes"]["NORMAL"], 3).astype(float) @ np.linalg.inv(world[:3, :3])
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    uv = accessor(prim["attributes"]["TEXCOORD_0"], 2).astype(float)
    used, faces = np.unique(faces[~drop], return_inverse=True)

    def rounded(values, places):
        return [round(float(v), places) for v in values.ravel()]

    return {"points": rounded(points[used], 4), "normals": rounded(normals[used], 3), "uv": rounded(uv[used], 5),
            "faces": [int(v) for v in faces.ravel()]}


def skins(root=HERE):
    made = {name: unframed(os.path.join(root, "assets", name + ".glb")) for name in leaves(root) if name not in LEAF_NODES}
    return {name: record for name, record in made.items() if record}


def leaf(path, only=""):
    return leaf_outline(triangles(path, only))


def assembly_leaves():
    from bake.inputs import gate_assembly
    doc, pieces = gate_assembly._loaded(gate_assembly.FILE, None)
    return {gate_assembly._file(name, row["leaves"]["piece"], pieces) for name, row in gate_assembly._rows(doc).items()}


def plain_leaf_files():
    return {wall_kits.kit_file(str(entry["file"])) for entry in wall_kits.plain_leaves() if entry.get("file")}


def leaves(root=HERE):
    """The leaf models' table: file -> leaf()."""
    out = {}
    names = {os.path.relpath(p, os.path.join(root, "assets"))[:-4] for pattern in LEAF_PATTERNS
             for p in glob.glob(os.path.join(root, "assets", pattern))}
    names |= {n for n in LEAF_NODES if os.path.exists(os.path.join(root, "assets", n + ".glb"))}
    names |= {n for n in assembly_leaves() if os.path.exists(os.path.join(root, "assets", n + ".glb"))}
    names |= {n for n in plain_leaf_files() if os.path.exists(os.path.join(root, "assets", n + ".glb"))}
    for name in sorted(names):
        out[name] = leaf(os.path.join(root, "assets", name + ".glb"), LEAF_NODES.get(name, ""))
    return out


def table(root=HERE):
    out = {}
    stepped = set(wall_kits.part("stepped_heads")["files"])
    for pattern in patterns():
        for path in sorted(glob.glob(os.path.join(root, "assets", pattern))):
            name = os.path.relpath(path, os.path.join(root, "assets"))[:-4]
            if "leaf" in os.path.basename(name):
                continue
            got = measure(path)
            twin = path.replace("/gate.glb", "/gate-open.glb")
            if not got and twin != path and os.path.exists(twin):
                got = measure(twin)
            if got and got["shape"] == "arch" and name in stepped:
                got["shape"] = "stepped"
            if got:
                out[name] = got
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args(argv)
    made = table()
    forms = leaves()
    trodden = floors()
    bare = skins()
    skin_path = os.path.join(HERE, SKINS)
    path = os.path.join(HERE, OUT)
    doc = {"by": "tools/doorway_openings.py: measured on each doorway piece's model and each leaf model (FIX.922)", "openings": made,
           "leaves": forms, "floors": trodden}
    if args.check:
        with open(path) as handle:
            kept_doc = json.load(handle)
        wrong = []
        for part, got in (("openings", made), ("leaves", forms), ("floors", trodden)):
            kept = kept_doc.get(part, {})
            for k in sorted(set(kept) | set(got)):
                if kept.get(k) != got.get(k):
                    wrong.append(k)
                    print("%s %s: table %s, model %s" % (part, k, kept.get(k), got.get(k)))
        with open(skin_path) as handle:
            kept = json.load(handle)["models"]
        for k in sorted(set(kept) | set(bare)):
            if kept.get(k) != bare.get(k):
                wrong.append(k)
                print("leaf %s: its record in %s is not what the mesh gives" % (k, SKINS))
        return 1 if wrong else 0
    with open(path, "w") as handle:
        json.dump(doc, handle, indent=1, sort_keys=True)
        handle.write("\n")
    with open(skin_path, "w") as handle:
        json.dump({"by": "tools/doorway_openings.py: a leaf model without the surround built round it (FIX.2036)", "models": bare}, handle,
                  separators=(",", ":"), sort_keys=True)
        handle.write("\n")
    for k, v in sorted(made.items()) + sorted(forms.items()) + sorted(trodden.items()):
        print(k, v)
    return 0


if __name__ == "__main__":
    sys.exit(main())
