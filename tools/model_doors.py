#!/usr/bin/env python3
"""A model's own leaf per face, measured on its mesh (FIX.934, fact model.face_leaf): data/model_doors.json.

    python3 tools/model_doors.py                  # measure every building and entrance model and write the table
    python3 tools/model_doors.py --check          # exit 1 where the table is not what the models measure
    python3 tools/model_doors.py --check --world=DIR   # and exit 1 where a seat of DIR's edge table names a model the table lacks

The user, 2026-12-05, of the Cloak Room: "refactor, not per-case fixes"; the owner rule: "there might be a miniature or instance logo
behind. In this case the miniatore or instance should always take ownership though". A model owns a way's door (its row's drawer
"model:<space>", WayObject draws none) only where it carries the door itself: a leaf the door state moves, in a doorway the player walks
through. That is a fact of the model's mesh, measured here once, never assumed from the kind of model that stands there.

What is measured: every model a seat can name (MODEL_PATTERNS: the building, house, icon and entrance models; MapRoof stands them over a
house's rooms, PortalIcon at a way in) is listed. Its door leaves are its nodes named LEAF_PREFIX (tools/house_models.py and
tools/blender/door_leaves.py cut them; HouseDoor hangs them, PortalIcon.model_meshes() / GemLeaves.is_leaf() find them by that name). Each
leaf stands on the face of the model its middle is nearest to, in the model's own frame: "front" (+Z, the door wall every house model is
stood with, tools/house_models.py; MapRoof and PortalIcon turn +Z to the way out), "back" (-Z), "right" (+X), "left" (-X). Per face that
carries leaves: `leaves` (their node names), `opening` {width, height, sill, shape, depth}: the doorway the leaves stand in, their outline
together as modelled (a leaf is cut from its wall, so its outline is the hole; width across the face, height from its sill to its top,
`sill` over the model's foot, `shape` "arch" where a leaf's outline closes in near its top as tools/doorway_openings.py leaf() measures it,
else "square", `depth` the leaves' thickness), all in the model's file units (the drawn scale is the model's place's). A face with no leaf
is not listed: the model carries no door of its own there (a painted or open doorway stays WayObject's leaf). `size` the model's bounds.
`open` (FIX.2036, FIX.2055): per face that offers a way in ("front", and the recorded ones) and carries no leaf, the doorway its mesh shows
there (open_doorway()), where a way's leaf is seated; a face it does not list shows none.

`doorways` (fact house.model): every face of the model that offers a way through, the faces a house's exits may meet: the faces that carry
a leaf, the walls its piece rows' measured doors stand in (data/props/imported_pieces.json `gem.doors`, by bearing: tools/house_models.py
measured them on the front elevation), and "front" for a piece installed as a way in (`entrance`: PortalIcon and MapRoof turn its +Z to the
way) and for a model a rule stands as a building with its way in on +Z (door_models' Dunland buildings, house_waves.PIECE_TYPES). bake/room_rules/side_records/door_models.py chooses a house's model from them: a model stands only where it offers a doorway on every side its house
has an exit.

Readers: bake/room_rules/model_doors.py (the side stage's per-face answer, way_records.set_walls() the drawer), tools/door_fit.py, tests.
"""
import argparse
import glob
import gzip
import json
import os
import sys

import numpy as np
from numpy.lib.stride_tricks import sliding_window_view

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [HERE]

from bake.room_rules.model_doors import HOBBIT, SHELLS  # noqa: E402
from bake.room_rules.side_records import kit_house  # noqa: E402
from tools import doorway_openings  # noqa: E402  (the glb reader and the leaf outline measure: one measurer of a leaf's form)

OUT = os.path.join("data", "model_doors.json")
PIECES = os.path.join("data", "props", "imported_pieces.json")
BEARING = {"front": 90.0, "back": 270.0, "left": 0.0, "right": 180.0}
LEAF_PREFIX = "leaf_"           # HouseDoor's and GemLeaves.NODE_PREFIX's leaf nodes
MODEL_PATTERNS = ("props/meshy-*/*.glb", "town/meshy-*/*.glb", "nature/fantasytown/*.glb")
FACES = ("front", "back", "right", "left")
COLUMNS = 160
JAMB_SPANS = (0.15, 0.25, 0.4, 0.6)
JAMB_DEPTHS = (0.006, 0.012, 0.03)
STEP_JOIN = 0.012


def nodes_tris(path):
    """{leaf node name: its triangles [n, 3, 3] in the model's frame} and every triangle of the model, from the .glb at `path`."""
    doc, accessor, local = doorway_openings.reader(path)
    leaves, every = {}, []
    stack = [(i, np.eye(4), "") for i in doc["scenes"][doc.get("scene", 0)]["nodes"]]
    while stack:
        i, parent, under = stack.pop()
        node = doc["nodes"][i]
        world = parent @ local(node)
        name = str(node.get("name", ""))
        here = name if name.startswith(LEAF_PREFIX) else under
        for prim in doc["meshes"][node["mesh"]]["primitives"] if "mesh" in node else ():
            points = accessor(prim["attributes"]["POSITION"], 3).astype(float)
            points = (np.c_[points, np.ones(len(points))] @ world.T)[:, :3]
            index = accessor(prim["indices"], 1).ravel() if "indices" in prim else np.arange(len(points))
            tris = points[index.reshape(-1, 3)]
            every.append(tris)
            if here:
                leaves.setdefault(here, []).append(tris)
        stack.extend((c, world, here) for c in node.get("children", []))
    return {k: np.concatenate(v) for k, v in leaves.items()}, (np.concatenate(every) if every else np.zeros((0, 3, 3)))


def face_of(middle, lo, hi):
    """The model face (FACES) the point `middle` is nearest to, of the model's bounds `lo`..`hi`."""
    gaps = {"front": hi[2] - middle[2], "back": middle[2] - lo[2], "right": hi[0] - middle[0], "left": middle[0] - lo[0]}
    return min(FACES, key=lambda f: (gaps[f], FACES.index(f)))


def record_faces(root=HERE):
    """{model key: the faces its piece rows record a way in on}: the wall of each measured door (`gem.doors`, by bearing) and "front" for a
    piece installed as a way in (`entrance`) or stood as a building by a rule (door_models' Dunland buildings, house_waves.PIECE_TYPES)."""
    with open(os.path.join(root, PIECES), encoding="utf-8") as handle:
        pieces = json.load(handle).get("pieces", {})
    out = {}
    for row in pieces.values():
        faces = out.setdefault(key_of(row.get("path", "")), set())
        doors = (row.get("gem") or {}).get("doors")
        for door in doors if isinstance(doors, list) else ():
            if not isinstance(door, dict) or "bearing" not in door:
                continue
            faces.add(min(FACES, key=lambda f: abs((BEARING[f] - float(door["bearing"]) + 180.0) % 360.0 - 180.0)))
        if row.get("entrance"):
            faces.add("front")
    from bake.room_rules.side_records import door_models
    from tools import house_waves
    stood = [door_models.DUNLAND_HUT, door_models.DUNLAND_LODGE, door_models.DUNLAND_HALL]
    stood += [pieces[piece]["path"] for piece, _long in house_waves.PIECE_TYPES.values() if piece in pieces]
    for path in stood:
        out.setdefault(key_of(path), set()).add("front")
    return out


def depth_map(every, face):
    lo, hi = every.reshape(-1, 3).min(0), every.reshape(-1, 3).max(0)
    across = 0 if face in ("front", "back") else 2
    through = 2 - across
    sign = 1 if face in ("front", "right") else -1
    plane = hi[through] if sign > 0 else lo[through]
    points = np.stack([every[:, :, across], every[:, :, 1] - lo[1], sign * (plane - every[:, :, through])], axis=2)
    cell = float(max(hi - lo)) / COLUMNS
    xs = np.arange(lo[across] + cell / 2, hi[across], cell)
    ys = np.arange(cell / 2, hi[1] - lo[1], cell)
    out = np.full((len(ys), len(xs)), np.inf)
    for a, b, c in points:
        area = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(area) < 1e-12:
            continue
        i0, i1 = np.searchsorted(xs, min(a[0], b[0], c[0])), np.searchsorted(xs, max(a[0], b[0], c[0]), "right")
        j0, j1 = np.searchsorted(ys, min(a[1], b[1], c[1])), np.searchsorted(ys, max(a[1], b[1], c[1]), "right")
        if i0 >= i1 or j0 >= j1:
            continue
        px, py = xs[i0:i1][None, :], ys[j0:j1][:, None]
        u = ((b[1] - c[1]) * (px - c[0]) + (c[0] - b[0]) * (py - c[1])) / area
        v = ((c[1] - a[1]) * (px - c[0]) + (a[0] - c[0]) * (py - c[1])) / area
        w = 1 - u - v
        inside = (u >= -1e-9) & (v >= -1e-9) & (w >= -1e-9)
        here = out[j0:j1, i0:i1]
        here[inside] = np.minimum(here[inside], (u * a[2] + v * b[2] + w * c[2])[inside])
    return out, xs, cell


def cell_groups(mask, joined):
    rows, columns = mask.shape
    seen = ~mask
    for start in zip(*np.nonzero(mask)):
        if seen[start]:
            continue
        seen[start] = True
        stack, group = [start], []
        while stack:
            at = stack.pop()
            group.append(at)
            j, i = at
            for near in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
                if 0 <= near[0] < rows and 0 <= near[1] < columns and not seen[near] and joined(at, near):
                    seen[near] = True
                    stack.append(near)
        yield np.array(group)


def jamb_plane(depth, span):
    pad = ((0, 0), (span // 2, span // 2))
    low = sliding_window_view(np.pad(depth, pad, mode="edge"), span, axis=1).min(-1)
    return sliding_window_view(np.pad(low, pad, mode="edge"), span, axis=1).max(-1)


def doorway_of(group, depth, wall, top, depth_size):
    j, i = group[:, 0], group[:, 1]
    j0, j1, i0, i1 = j.min(), j.max(), i.min(), i.max()
    height, width = j1 - j0 + 1, i1 - i0 + 1
    rows, columns = depth.shape
    if not (0.075 * top <= height <= 0.75 * top and 0.04 * columns <= width <= 0.6 * columns and i0 > 0 and i1 < columns - 1):
        return None
    if not (0.9 <= height / width <= 4 and j0 <= 0.2 * top and j1 + 1 < rows and len(group) >= 0.6 * height * width):
        return None
    lintel = depth.max() * 0.006
    over = [depth[j[i == c].max() + 1, c] < depth[j[i == c].max(), c] - lintel for c in np.unique(i) if j[i == c].max() + 1 < rows]
    if np.mean(over) < 0.7:
        return None
    inset = float(np.median(wall[group[:, 0], group[:, 1]]))
    middle = (i0 + i1) // 2
    if inset > 0.6 * depth_size or (j0 > 0.03 * top and depth[:j0, middle].min() > inset - 0.02 * depth.max()):
        return None
    spans = [i[j == r].max() - i[j == r].min() + 1 for r in range(j0, j1 + 1) if (j == r).any()]
    low = float(np.median(spans[:max(1, len(spans) // 2)]))
    return {"box": (int(i0), int(j0), int(i1), int(j1)), "low": low, "inset": inset,
            "arch": spans[min(len(spans) - 1, int(0.9 * len(spans)))] < doorway_openings.ARCH_SHARE * low,
            "deep": float(np.median(depth[j, i] - wall[j, i])),
            "score": len(group) * (1 - abs(int(i0 + i1) - columns) / columns) * (1 - j0 / top)}


def box_share(a, b):
    both = max(0, min(a[2], b[2]) - max(a[0], b[0]) + 1) * max(0, min(a[3], b[3]) - max(a[1], b[1]) + 1)
    size = [(c[2] - c[0] + 1) * (c[3] - c[1] + 1) for c in (a, b)]
    return both / (size[0] + size[1] - both)


def open_doorway(every, face):
    found_map, xs, cell = depth_map(every, face)
    hit = np.isfinite(found_map)
    if not hit.any():
        return None
    size = max(found_map.shape) * cell
    depth = np.where(hit, found_map, size)
    top = np.nonzero(hit.any(1))[0].max() + 1
    spread = every.reshape(-1, 3).max(0) - every.reshape(-1, 3).min(0)
    depth_size = float(spread[2 if face in ("front", "back") else 0])
    readings = []
    smooth = cell_groups(np.ones_like(hit), lambda a, b: abs(depth[a] - depth[b]) <= STEP_JOIN * size)
    walls = []
    for group in smooth:
        if len(group) < 40:
            continue
        j, i = group[:, 0], group[:, 1]
        sides = [depth[r, c] for r in np.unique(j) for c in (i[j == r].min() - 1, i[j == r].max() + 1) if 0 <= c < depth.shape[1]
                 and depth[r, c] < depth[r, min(max(c, i[j == r].min()), i[j == r].max())] - 0.015 * size]
        if len(sides) >= 0.7 * 2 * len(np.unique(j)):
            wall = np.full(depth.shape, float(np.median(sides)))
            walls.append((group, wall))
    for group, wall in walls:
        readings.append(doorway_of(group, depth, wall, top, depth_size))
    for share in JAMB_SPANS:
        wall = jamb_plane(depth, int(share * depth.shape[1]) | 1)
        for part in JAMB_DEPTHS:
            behind = depth - wall > part * size
            readings += [doorway_of(group, depth, wall, top, depth_size) for group in cell_groups(behind, lambda a, b: True)]
    readings = [r for r in readings if r]
    if not readings:
        return None
    votes = [sum(box_share(r["box"], s["box"]) > 0.7 for s in readings) for r in readings]
    best = readings[max(range(len(readings)), key=lambda n: (votes[n], readings[n]["score"], n))]
    i0, j0, i1, j1 = best["box"]
    return {"width": round(best["low"] * cell, 2), "height": round(float((j1 - j0 + 1) * cell), 2), "sill": round(float(j0 * cell), 2),
            "shape": "arch" if best["arch"] else "square", "depth": round(best["deep"], 2),
            "at": round(float(xs[i0] + xs[i1]) / 2, 2), "inset": round(best["inset"], 2)}


def measure(path, recorded=()):
    """{size, faces: {face: {leaves, opening}}, doorways} of the model at `path` (see the module's words); faces {} where it carries no leaf;
    `recorded` the faces its piece rows record a way in on (record_faces())."""
    leaves, every = nodes_tris(path)
    if not len(every):
        return {"size": [0.0, 0.0, 0.0], "faces": {}, "doorways": sorted(recorded)}
    lo, hi = every.reshape(-1, 3).min(0), every.reshape(-1, 3).max(0)
    out = {"size": [round(float(v), 2) for v in hi - lo], "faces": {}}
    by_face = {}
    for name, tris in sorted(leaves.items()):
        pts = tris.reshape(-1, 3)
        by_face.setdefault(face_of((pts.min(0) + pts.max(0)) / 2.0, lo, hi), []).append(name)
    for face, names in sorted(by_face.items()):
        pts = np.concatenate([leaves[n].reshape(-1, 3) for n in names])
        a, b = pts.min(0), pts.max(0)
        across = 0 if face in ("front", "back") else 2
        through = 2 if across == 0 else 0
        shapes = [doorway_openings.leaf(path, n)["shape"] for n in names]
        out["faces"][face] = {"leaves": names, "opening": {
            "width": round(float(b[across] - a[across]), 2), "height": round(float(b[1] - a[1]), 2), "sill": round(float(a[1] - lo[1]), 2),
            "shape": "arch" if "arch" in shapes else "square", "depth": round(float(b[through] - a[through]), 2)}}
    out["doorways"] = sorted(set(out["faces"]) | set(recorded))
    bare = {face: open_doorway(every, face) for face in FACES if (face == "front" or face in recorded) and face not in out["faces"]}
    if any(bare.values()):
        out["open"] = {face: found for face, found in bare.items() if found}
    return out


def names(root=HERE):
    """Every model file a seat can name (MODEL_PATTERNS), as the table keys them: the path under assets/, no extension."""
    out = set()
    for pattern in MODEL_PATTERNS:
        for path in glob.glob(os.path.join(root, "assets", pattern)):
            out.add(os.path.relpath(path, os.path.join(root, "assets"))[:-4])
    return sorted(out)


def table(root=HERE):
    recorded = record_faces(root)
    models = {name: measure(os.path.join(root, "assets", name + ".glb"), recorded.get(name, ())) for name in names(root)}
    with open(os.path.join(root, "data", "house_kit", "standing.json")) as handle:
        models.update(json.load(handle))
    for folder in (kit_house.FOLDER, HOBBIT, SHELLS):
        for path in sorted(glob.glob(os.path.join(root, folder.removeprefix("res://"), "*.json"))):
            with open(path) as handle:
                plan = json.load(handle)
            models[folder + os.path.basename(path)] = {key: plan[key] for key in ("size", "faces", "doorways")}
    return models


def key_of(file):
    """The table's key of a model file named as the records name it ("res://assets/x/y.glb" or "x/y")."""
    name = str(file).replace("res://assets/", "")
    return name[:-4] if name.endswith(".glb") else name


def seat_models(world_dir):
    """Every model file the edge table of `world_dir` lets a seat name: its building models (`models`) and every way's portal model."""
    with gzip.open(os.path.join(world_dir, "edges.json.gz"), "rt") as handle:
        doc = json.load(handle)
    out = {key_of(f) for f in (doc.get("models") or {}).values() if f}
    out |= {key_of((e.get("portal") or {}).get("model")) for e in doc.get("edges") or () if (e.get("portal") or {}).get("model")}
    return sorted(out)


def vanishing(kept, made):
    return [k for k in sorted(kept) if k not in made and not k.startswith("res://")]


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--world", default="", help="with --check: a world folder whose seats' models must all be in the table")
    args = parser.parse_args(argv)
    made = table()
    path = os.path.join(HERE, OUT)
    with open(path) as handle:
        kept = json.load(handle).get("models", {})
    lost = vanishing(kept, made)
    if lost:
        print("model_doors: refused, %d rows would vanish because their model files are absent here (first: %s); run it where assets/ holds the models" % (len(lost), lost[0]))
        return 2
    if args.check:
        wrong = [k for k in sorted(set(kept) | set(made)) if kept.get(k) != made.get(k)]
        for k in wrong:
            print("model %s: table %s, mesh %s" % (k, kept.get(k), made.get(k)))
        missing = [m for m in seat_models(args.world) if m not in kept] if args.world else []
        for m in missing:
            print("model %s: a seat names it, the table lacks it" % m)
        return 1 if wrong or missing else 0
    doc = {"by": "tools/model_doors.py: each model's own door leaves per face, measured on its mesh (FIX.934, fact model.face_leaf)",
           "models": made}
    with open(path, "w") as handle:      # one model a line: a model's change is one line of the diff
        handle.write('{"by": %s,\n "models": {\n' % json.dumps(doc["by"]))
        handle.write(",\n".join("  %s: %s" % (json.dumps(k), json.dumps(made[k], sort_keys=True)) for k in sorted(made)))
        handle.write("\n }\n}\n")
    with_leaf = {k: v["faces"] for k, v in made.items() if v["faces"]}
    print("model_doors: %d models, %d with a leaf of their own" % (len(made), len(with_leaf)))
    for k, v in sorted(with_leaf.items()):
        print(" ", k, {f: (x["opening"]["width"], x["opening"]["height"], x["opening"]["shape"]) for f, x in v.items()})
    return 0


if __name__ == "__main__":
    sys.exit(main())
