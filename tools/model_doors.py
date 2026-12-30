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

`doorway` (fact model.front_doorway): a model with a way in on its front, no leaf of its own there and not of COVERS: the doorway the front
elevation measures (measure_opening(), then DOORWAY_DEEPS[1] for a door set flush), where WaySeat hangs the way's own leaf. Absent: none is
measured and nothing hangs. Its `shape`, as of every `opening` measured here, is "arch" where the hollow closes in near its top, else
"square": WaySeat hangs a leaf of that shape. A doorway the measure misses is written by hand in HAND, `by` saying how it was read.

`shown` (fact model.shown_door): the faces of a SHOWN model on which a door is painted or modelled without being a leaf of its own, read by
eye on the front elevation: nothing is hung over it.

`doorways` (fact house.model): every face of the model that offers a way through, the faces a house's exits may meet: the faces that carry
a leaf, the walls its piece rows' measured doors stand in (data/props/imported_pieces.json `gem.doors`, by bearing: tools/house_models.py
measured them on the front elevation), and "front" for a piece installed as a way in (`entrance`: PortalIcon and MapRoof turn its +Z to the
way) and for a model a rule stands as a building with its way in on +Z (door_models' Dunland buildings, house_waves.PIECE_TYPES). bake/room_rules/side_records/door_models.py chooses a house's model from them: a model stands only where it offers a doorway on every side its house
has an exit.

`bare` (fact way.stands_unfound, FIX.2036): a model of COVERS, which shows its way in without a leaf of its own: `cover` what shuts it while
the way is not found ("leaf" in a building's doorway, "bark" on a tree, "rubble" in a broken wall), and `opening` {width, height, sill, x, z}
where the front elevation measures a doorway let into the wall (measure_opening()): x its middle across the face, sill over the model's foot,
z the depth the mouth's edge stands back to (the EDGE_BACK percentile of the front surface
around the hollow, leaving out
what is seen behind the model's middle), in the model's file units. A tree row is a natural thing: PortalIcon lights no lamp at it (WayCover).
A "bark" model with such an opening also has a row in data/model_skins.json (tools/model_skins.py): the trunk closed over its hollow, which
WayCover draws instead of boards. This tool writes and checks both tables.

`inside` (fact model.inside, FIX.2011): {places, solid} of the model stood at the game's scale: `places` the spots of a PLACE_CELL grid where
a body has PLACE_DISK free metres round it between the BODY heights over the model's own floor (smial_model.gd OWN_FLOORS), RIM inside the
footprint; `solid` those whose first surface above the body is seen from behind, so they lie inside the model's solid. A plan has no row of it.

Readers: bake/room_rules/model_doors.py (the side stage's per-face answer, way_records.set_walls() the drawer; has_inside(), read by
bake/layout_py/map_buildings.py keeps_inside()), tools/found_gd/rooms/map_buildings.gd keeps_inside(), tools/door_fit.py,
src/runtime/rooms/way_cover.gd, tests.
"""
import argparse
import glob
import gzip
import json
import os
import re
import sys

import numpy as np

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [HERE]

from bake.room_rules.model_doors import HOBBIT, SHELLS  # noqa: E402
from bake.room_rules.side_records import kit_house  # noqa: E402
from tools import doorway_openings  # noqa: E402  (the glb reader and the leaf outline measure: one measurer of a leaf's form)

OUT = os.path.join("data", "model_doors.json")
SKINS = os.path.join("data", "model_skins.json")
PIECES = os.path.join("data", "props", "imported_pieces.json")
BEARING = {"front": 90.0, "back": 270.0, "left": 0.0, "right": 180.0}
LEAF_PREFIX = "leaf_"           # HouseDoor's and GemLeaves.NODE_PREFIX's leaf nodes
MODEL_PATTERNS = ("props/meshy-*/*.glb", "town/meshy-*/*.glb", "nature/fantasytown/*.glb")
FACES = ("front", "back", "right", "left")
COVERS = {"props/meshy-mapedits-b/Tree_Trunk_Giant_Chamber": "bark", "props/meshy-singles-b/Single_Tree_Hollow_Old": "bark",
          "props/meshy-instances/Trunk_Bee_Hollow": "bark", "props/meshy-mapedit-models/Numenorean_Tower_Ruined_Shell": "rubble",
          "props/meshy-ks2/Tower_Small_Elven": "leaf", "props/meshy-ks2/Tower_Small_Numenorean": "leaf",
          "props/meshy-moria-gate/Durins_Tower": "leaf"}
ROWS_UP = 120
DOORWAY_DEEPS = (0.08, 0.04)
EDGE_BACK = 10
SHOWN = ("town/meshy-mannish/Overgrown_Watchtower", "props/meshy-ks2/Tower_Small_Mannish",
         "props/meshy-entrances/Cave_Door_Lantern_Gate", "props/meshy-mapedits-b/Stables_Wooden_Hamlet")
HAND = {"town/meshy-mannish/Stone_Watchtower": {
    "x": 0.0, "sill": 0.37, "width": 0.12, "height": 0.17, "z": 0.04, "shape": "square",
    "by": "read by eye off the front elevation, 2026-12-28: the square doorway over the stair, too low for measure_opening()"}}
FLOORS = os.path.join("src", "runtime", "rooms", "smial_model.gd")
FOLK_SIZES = os.path.join("data", "folk_sizes.json")
WIDEST = 64.0
PLACE_CELL, PLACE_DISK, RIM = 0.2, 0.6, 1.0
BODY = (0.4, 1.9)
SAMPLE = 0.07
CHUNK = 1_000_000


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
            if np.linalg.det(world[:3, :3]) < 0:
                tris = tris[:, ::-1]
            every.append(tris)
            if here:
                leaves.setdefault(here, []).append(tris)
        stack.extend((c, world, here) for c in node.get("children", []))
    return {k: np.concatenate(v) for k, v in leaves.items()}, (np.concatenate(every) if every else np.zeros((0, 3, 3)))


def own_floors(root=HERE):
    """{model key: how high its own floor lies over its foot, model units} (smial_model.gd OWN_FLOORS)."""
    with open(os.path.join(root, FLOORS), encoding="utf-8") as handle:
        block = re.search(r"const OWN_FLOORS\b[^{]*\{([^}]*)\}", handle.read()).group(1)
    return {key_of(path): float(height) for path, height in re.findall(r'"([^"]+)":\s*([0-9.]+)', block)}


def game_scale(size):
    """The metres of one model unit where a model of `size` stands as tall as a house (folk_sizes.json base), no wider than WIDEST."""
    with open(os.path.join(HERE, FOLK_SIZES), encoding="utf-8") as handle:
        base = json.load(handle)["base"]
    return min(WIDEST / max(size[0], size[2], 1e-9), (base["storey"] + base["rise"]) / max(size[1], 1e-9))


def surface(tris, step):
    """Points of the triangles `tris` no further apart than `step`, in batches."""
    longest = np.max(np.linalg.norm(tris - tris[:, [1, 2, 0]], axis=2), axis=1)
    fine = np.maximum(1, np.ceil(longest / step)).astype(int)
    for n in np.unique(fine):
        i, j = np.meshgrid(np.arange(n + 1), np.arange(n + 1))
        kept = i + j <= n
        u, v = (i[kept] / n)[None, :, None], (j[kept] / n)[None, :, None]
        same = tris[fine == n]
        batch = max(1, CHUNK // u.size)
        for at in range(0, len(same), batch):
            a, b, c = (same[at:at + batch, k][:, None, :] for k in range(3))
            yield (a + (b - a) * u + (c - a) * v).reshape(-1, 3)


def first_above(tris, lo, cell, shape, height):
    """Per grid cell (rows z, columns x) 1 where the lowest triangle of `tris` over its middle at `height` or above faces up, else 0."""
    e1, e2 = tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]
    under = e1[:, 0] * e2[:, 2] - e2[:, 0] * e1[:, 2]
    kept = (np.abs(under) > 1e-9) & (tris[:, :, 1].max(1) >= height)
    tris, e1, e2, under = tris[kept], e1[kept], e2[kept], under[kept]
    lifted = e1[:, 2] * e2[:, 0] - e1[:, 0] * e2[:, 2]
    spots = (tris[:, :, [0, 2]] - lo[[0, 2]]) / cell - 0.5
    first = np.clip(np.ceil(spots.min(1)).astype(int), 0, (shape[1], shape[0]))
    last = np.clip(np.floor(spots.max(1)).astype(int) + 1, 0, (shape[1], shape[0]))
    across, deep = np.maximum(last - first, 0).T
    count = across * deep
    lowest, up = np.full(shape[0] * shape[1], np.inf), np.zeros(shape[0] * shape[1], int)
    for batch in np.split(np.arange(len(tris)), np.searchsorted(np.cumsum(count), np.arange(CHUNK, count.sum(), CHUNK))):
        if not count[batch].sum():
            continue
        of = np.repeat(batch, count[batch])
        nth = np.arange(len(of)) - np.repeat(np.cumsum(count[batch]) - count[batch], count[batch])
        x, z = first[of, 0] + nth % across[of], first[of, 1] + nth // across[of]
        dx, dz = lo[0] + (x + 0.5) * cell - tris[of, 0, 0], lo[2] + (z + 0.5) * cell - tris[of, 0, 2]
        u = (dx * e2[of, 2] - e2[of, 0] * dz) / under[of]
        v = (e1[of, 0] * dz - dx * e1[of, 2]) / under[of]
        y = tris[of, 0, 1] + u * e1[of, 1] + v * e2[of, 1]
        hit = (u >= 0) & (v >= 0) & (u + v <= 1) & (y >= height)
        where, y, faces = (z * shape[1] + x)[hit], y[hit], (lifted[of] > 0)[hit]
        order = np.lexsort((y, where))
        where, y, faces = where[order], y[order], faces[order]
        head = np.r_[True, where[1:] != where[:-1]] if len(where) else np.zeros(0, bool)
        where, y, faces = where[head], y[head], faces[head]
        lower = y < lowest[where]
        lowest[where[lower]], up[where[lower]] = y[lower], faces[lower]
    return up.reshape(shape)


def inside_of(every, named):
    """{places, solid} of the model of triangles `every` named `named` (see the module's words)."""
    lo, hi = every.reshape(-1, 3).min(0), every.reshape(-1, 3).max(0)
    size = hi - lo
    scale = game_scale(size)
    floor = lo[1] + own_floors().get(key_of(named).split("assets/")[-1], 0.0)
    cell = PLACE_CELL / scale
    shape = (int(size[2] / cell) + 1, int(size[0] / cell) + 1)
    taken = np.zeros(shape, bool)
    for points in surface(every, SAMPLE / scale):
        height = (points[:, 1] - floor) * scale
        body = points[(height > BODY[0]) & (height < BODY[1])]
        taken[((body[:, 2] - lo[2]) / cell).astype(int), ((body[:, 0] - lo[0]) / cell).astype(int)] = True
    reach = round(PLACE_DISK / PLACE_CELL)
    free = ~taken
    for i in range(-reach, reach + 1):
        for j in range(-reach, reach + 1):
            if i * i + j * j <= reach * reach:
                free &= ~np.roll(np.roll(taken, i, 0), j, 1)
    z, x = (np.indices(shape) + 0.5) * PLACE_CELL
    free &= (x > RIM) & (x < size[0] * scale - RIM) & (z > RIM) & (z < size[2] * scale - RIM)
    solid = free & (first_above(every, lo, cell, shape, floor + BODY[1] / scale) > 0)
    return {"places": int(free.sum()), "solid": int(solid.sum())}


def face_of(middle, lo, hi):
    """The model face (FACES) the point `middle` is nearest to, of the model's bounds `lo`..`hi`."""
    gaps = {"front": hi[2] - middle[2], "back": middle[2] - lo[2], "right": hi[0] - middle[0], "left": middle[0] - lo[0]}
    return min(FACES, key=lambda f: (gaps[f], FACES.index(f)))


def elevation(tris, lo, hi, cell):
    """The front elevation: per cell (rows up, columns across) the frontmost z of the triangles `tris`, lo z where the cell is open."""
    across, up = int((hi[0] - lo[0]) / cell) + 1, int((hi[1] - lo[1]) / cell) + 1
    z = np.full((up, across), lo[2])
    for t in tris:
        x, y = (t[:, 0] - lo[0]) / cell, (t[:, 1] - lo[1]) / cell
        x0, x1 = int(np.ceil(x.min() - 0.5)), int(np.floor(x.max() - 0.5))
        y0, y1 = int(np.ceil(y.min() - 0.5)), int(np.floor(y.max() - 0.5))
        d = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
        x0, x1 = max(x0, 0), min(x1, across - 1)
        y0, y1 = max(y0, 0), min(y1, up - 1)
        if x1 < x0 or y1 < y0 or abs(d) < 1e-9:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        a = ((y[1] - y[2]) * (gx - x[2]) + (x[2] - x[1]) * (gy - y[2])) / d
        b = ((y[2] - y[0]) * (gx - x[2]) + (x[0] - x[2]) * (gy - y[2])) / d
        c = 1 - a - b
        inside = (a >= -1e-6) & (b >= -1e-6) & (c >= -1e-6)
        sub = z[y0:y1 + 1, x0:x1 + 1]
        sub[inside] = np.maximum(sub[inside], (a * t[0, 2] + b * t[1, 2] + c * t[2, 2])[inside])
    return z


def window(z, reach, pick, pad):
    for axis in (0, 1):
        width = [(0, 0), (0, 0)]
        width[axis] = (reach, reach)
        z = pick(np.lib.stride_tricks.sliding_window_view(np.pad(z, width, constant_values=pad), 2 * reach + 1, axis=axis), axis=-1)
    return z


def parts(mask):
    seen = np.zeros_like(mask)
    for start in zip(*np.nonzero(mask), strict=True):
        if seen[start]:
            continue
        stack, cells = [start], []
        seen[start] = True
        while stack:
            y, x = stack.pop()
            cells.append((y, x))
            for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= ny < mask.shape[0] and 0 <= nx < mask.shape[1] and mask[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    stack.append((ny, nx))
        yield np.array(cells)


def measure_opening(tris):
    found = hollow(tris)
    return found[0] if found else None


def hollow(tris, deep=DOORWAY_DEEPS[0]):
    points = tris.reshape(-1, 3)
    lo, hi = points.min(0), points.max(0)
    size = hi - lo
    cell = size[1] / ROWS_UP
    z = elevation(tris, lo, hi, cell)
    reach = max(2, int(0.2 * size[0] / cell))
    closed = window(window(z, reach, np.max, lo[2]), reach, np.min, hi[2])
    found = []
    for cells in parts((closed - z) > size[2] * deep):
        (y0, x0), (y1, x1) = cells.min(0), cells.max(0)
        wide, high = (x1 - x0 + 1) * cell, (y1 - y0 + 1) * cell
        middle = lo[0] + (x0 + x1 + 1) / 2.0 * cell
        if (abs(middle - (lo[0] + hi[0]) / 2.0) <= 0.2 * size[0] and 0.12 * size[0] <= wide <= 0.5 * size[0] and high >= 0.15 * size[1]
                and y0 * cell <= 0.2 * size[1] and len(cells) * cell * cell >= 0.45 * wide * high):
            found.append((len(cells), {"width": wide, "height": high, "sill": y0 * cell, "x": middle}, cells))
    if not found:
        return None
    _count, record, cells = max(found, key=lambda f: f[0])
    mask = np.zeros(z.shape, bool)
    mask[cells[:, 0], cells[:, 1]] = True
    (y0, _x0), (y1, _x1) = cells.min(0), cells.max(0)
    edge = (window(mask.astype(float), 1, np.max, 0.0) > 0) & ~mask & (z > lo[2] + size[2] / 2.0)
    edge[:y0] = False
    record["z"] = float(np.percentile(z[edge], EDGE_BACK))
    runs = mask[y0:y1 + 1].sum(1) * cell
    shape = doorway_openings.leaf_form(runs, lo[1] + (np.arange(y0, y1 + 1) + 0.5) * cell, lo[1] + y0 * cell, lo[1] + (y1 + 1) * cell,
                                       float(np.median(runs[: max(len(runs) // 2, 1)])))
    return dict({key: round(float(value), 2) for key, value in record.items()}, shape=shape), mask, cell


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
    out["inside"] = inside_of(every, path)
    name = key_of(path).split("assets/")[-1]
    cover = COVERS.get(name)
    if name in SHOWN:
        out["shown"] = ["front"]
    elif name in HAND:
        out["doorway"] = HAND[name]
    elif cover:
        opening = measure_opening(every)
        out["bare"] = dict({"cover": cover}, **({"opening": opening} if opening else {}))
    elif "front" in out["doorways"] and "front" not in out["faces"]:
        found = next(filter(None, (hollow(every, deep) for deep in DOORWAY_DEEPS)), None)
        if found:
            out["doorway"] = found[0]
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


def skins(root=HERE):
    """{model key: tools/model_skins.py skin()} of the COVERS "bark" models whose front shows a hollow."""
    from tools import model_skins
    made = {key: model_skins.skin(os.path.join(root, "assets", key + ".glb")) for key, cover in COVERS.items() if cover == "bark"}
    return {key: record for key, record in made.items() if record}


def write(path, by, models):
    with open(path, "w") as handle:      # one model a line: a model's change is one line of the diff
        handle.write('{"by": %s,\n "models": {\n' % json.dumps(by))
        handle.write(",\n".join("  %s: %s" % (json.dumps(k), json.dumps(models[k], sort_keys=True)) for k in sorted(models)))
        handle.write("\n }\n}\n")


def kept_models(path):
    if not os.path.exists(path):
        return {}
    with open(path) as handle:
        return json.load(handle).get("models", {})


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
    path, skin_path = os.path.join(HERE, OUT), os.path.join(HERE, SKINS)
    kept = kept_models(path)
    lost = vanishing(kept, made)
    if lost:
        print("model_doors: refused, %d rows would vanish because their model files are absent here (first: %s); run it where assets/ holds the models" % (len(lost), lost[0]))
        return 2
    skinned = skins()
    if args.check:
        wrong = [k for k in sorted(set(kept) | set(made)) if kept.get(k) != made.get(k)]
        for k in wrong:
            print("model %s: table %s, mesh %s" % (k, kept.get(k), made.get(k)))
        kept_skins = kept_models(skin_path)
        stale = [k for k in sorted(set(kept_skins) | set(skinned)) if kept_skins.get(k) != skinned.get(k)]
        for k in stale:
            print("model %s: its skin in %s is not what the mesh gives" % (k, SKINS))
        missing = [m for m in seat_models(args.world) if m not in kept] if args.world else []
        for m in missing:
            print("model %s: a seat names it, the table lacks it" % m)
        return 1 if wrong or stale or missing else 0
    write(path, "tools/model_doors.py: each model's own door leaves per face, measured on its mesh (FIX.934, fact model.face_leaf)", made)
    write(skin_path, "tools/model_doors.py from tools/model_skins.py: the trunk closed over a hollow (FIX.2036, fact way.stands_unfound)", skinned)
    with_leaf = {k: v["faces"] for k, v in made.items() if v["faces"]}
    print("model_doors: %d models, %d with a leaf of their own" % (len(made), len(with_leaf)))
    for k, v in sorted(with_leaf.items()):
        print(" ", k, {f: (x["opening"]["width"], x["opening"]["height"], x["opening"]["shape"]) for f, x in v.items()})
    return 0


if __name__ == "__main__":
    sys.exit(main())
