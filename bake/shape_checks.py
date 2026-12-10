"""The land's shape checks (rules batch, worker A; docs/tasks/archive/height-field/rules-land.md). Counts on the baked data:

  walked_cliffs   sides with a cliff (letter C in heights.json) that a plain compass exit crosses (cliffs on walked sides)
  fins            sides shared by two stamped rooms where a grid point of the two rows beside the shared line stands more than
                  FIN over the higher floor or under the lower one (an edge "fin" rising above both floors, review 12a)
  overshoot       adjacent walked pairs whose band, sampled along the line between the two rooms' centres, overshoots both
                  floors by more than FIN
  dips            rooms below BOTH of two walked neighbours (plain compass, touching) by more than DIP (review 18)
  steps           walked pairs whose floors differ by more than STEP_BIG (a plain compass exit, review 3)
  steps_cut       up/down pairs of rooms that touch whose side the bake cut (steps.json, FEAT.74): climbs up a face, left out of
                  the grid walks (grid_over_grade, grid_walked_cliffs, grid_corridor_fins)
  line_faces      steep columns (a step of more than FACE_STEP between two grid points of a row) that run straight along a
                  cell line for more than LINE_RUN points (a face on a cell line)

With the solved surface (the world has surface.json) the two measures that counted points of the old flat blocks are rewritten for plates:

  fins            rooms with a point of their old block, off the plates, that stands more than FIN over the highest or under the lowest
                  floor of the room and the rooms round it (the gorges' and deathtraps' beds, which the words make, are allowed for)
  overshoot       walked corridors whose centre line, sampled in the grid, leaves [lowest end, highest end] by more than FIN
  plates          plates whose floor does not read exactly (0.05) at their centre
  affinity        the share of steep edges (over 45 degrees, in the room areas) that lie within one point of a cell line, against the share
                  a uniform layout gives (3 of 8): the ratio is what the brick look was (today about 2.5, the aim about 1)
  --blades       the blade census (blade_census()): blades along rows, columns and diagonals up to CENSUS_WIDTH, and water fins, the whole
                 map and round 8698, 8087, 8077 (look9, 2026-10-18)
  placement_contract   (--compare=OTHER_WORLD) every plate floor exact in both worlds, every corridor's centre line within 0.1 between the two
  python3 tools/shape_checks.py CENSUS.json [--world=data/world] [--list=N] [--json=FILE] [--compare=OTHER_WORLD]

Pure numpy; the grid is read as the bake wrote it. Exit code 0 always (it is a report); tests/shape_checks_smoke.py asserts bounds.
"""
import json
import math
import os
import zlib

import numpy as np

from bake.shared.world_io import as_folder, inflate, read_raster, read_runs, runs_labels, runs_mask
from bake.shared import grid, land_codecs
from bake.shared.common import is_deck

FIN = 0.5
CORRIDOR_REACH = 4      # points: the land beside a room's own walked corridor is measured against the corridor this far off its centre line
DIP = 2.0
STEP_BIG = 6.9
from bake.side_stand import FACE_STEP      # the one constant (a floor this much higher across a line stands as a face)
LINE_RUN = 12

DIRS = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}
LETTER_OF = {"north": 0, "east": 1, "south": 2, "west": 3}


def load_fine(world):
    return as_folder(world).fine


def fine_points(rect, box, columns, rows, fine=8):
    west, south, width, height = rect
    i0 = max(0, math.ceil((west - box["west"] + 0.5) * fine - 0.5))
    i1 = min(columns, math.ceil((west + width - box["west"] + 0.5) * fine - 0.5))
    j0 = max(0, math.floor((box["north"] + 0.5 - (south + height)) * fine - 0.5) + 1)
    j1 = min(rows, math.floor((box["north"] + 0.5 - south) * fine - 0.5) + 1)
    return i0, max(i0, i1), j0, max(j0, j1)


def block_of(entry):
    """(i0, i1, j0, j1) of the points the bake stamped for a room: its core plus its insets (heights.json)."""
    c, n = entry["core"], entry["inset"]
    return c[0] - n[3], c[1] + n[1], c[2] - n[0], c[3] + n[2]


def centre(entry, box):
    i0, i1, j0, j1 = block_of(entry)
    return box["west"] - 0.5 + (i0 + i1) / 16.0, box["north"] + 0.5 - (j0 + j1) / 16.0


def sample(fine, box, east, north):
    rows, columns = fine.shape
    fx = (east - box["west"] + 0.5) * 8 - 0.5
    fy = (box["north"] + 0.5 - north) * 8 - 0.5
    i0, j0 = int(math.floor(fx)), int(math.floor(fy))
    tx, ty = fx - i0, fy - j0
    i0, j0 = min(max(i0, 0), columns - 2), min(max(j0, 0), rows - 2)
    b = fine[j0:j0 + 2, i0:i0 + 2].astype(np.float64)
    return float((b[0, 0] * (1 - tx) + b[0, 1] * tx) * (1 - ty) + (b[1, 0] * (1 - tx) + b[1, 1] * tx) * ty)


def load_cuts(world):
    """cuts.bin (world.json surface.cuts) as a (rows, columns) uint8 array, None where the bake wrote none."""
    world = as_folder(world)
    spec = world.load("world.json").get("surface", {}).get("cuts")
    if not spec or not world.exists(spec["file"]):
        return None
    return read_raster(world, spec)


def sample_drawn(fine, cuts, box, east, north):
    """The land as drawn at one point (GroundHeight.at(): the checkerboard triangles, a cut's own side); sample() is bilinear across a cut."""
    return float(sample_drawn_many(fine, cuts, box, np.array([east], np.float64), np.array([north], np.float64))[0])


def sample_drawn_many(fine, cuts, box, east, north):
    """sample_drawn() at arrays of points (the one owner of the drawn land)."""
    shape, east, north = np.shape(east), np.ravel(east).astype(np.float64), np.ravel(north).astype(np.float64)
    rows, columns = fine.shape
    fx = (east - box["west"] + 0.5) * 8 - 0.5
    fy = (box["north"] + 0.5 - north) * 8 - 0.5
    cx, cy = np.floor(fx).astype(np.int64), np.floor(fy).astype(np.int64)
    tx, ty = fx - cx, fy - cy
    x0, x1, y0, y1 = (np.clip(v, 0, n - 1) for v, n in ((cx, columns), (cx + 1, columns), (cy, rows), (cy + 1, rows)))
    h00, h10, h01, h11 = (fine[y, x].astype(np.float64) for y, x in ((y0, x0), (y0, x1), (y1, x0), (y1, x1)))
    even = ((cx + cy) & 1) == 0
    tri = np.where(even, np.where(tx >= ty, h00 + tx * (h10 - h00) + ty * (h11 - h10), h00 + ty * (h01 - h00) + tx * (h11 - h01)),
                   np.where(tx + ty <= 1.0, h00 + tx * (h10 - h00) + ty * (h01 - h00), h11 + (1 - tx) * (h01 - h11) + (1 - ty) * (h10 - h11)))
    if cuts is not None:
        tri = land_codecs.split_heights(tri, (h00, h10, h01, h11), *(cuts[y, x].astype(np.int64) for y, x in ((y0, x0), (y0, x1), (y1, x0))), tx, ty)
    return np.asarray(tri, np.float64).reshape(shape)


def water_surface(world, fine):
    """The surface a walker is on: the land, and over the bake's water (water.json, water.bin) the water's level where it stands over the
    bed (a room of water is swum at its reach's level). The land itself where the bake wrote no water."""
    world = as_folder(world)
    if os.environ.get("SHAPE_LAND_ONLY") or not world.exists("water.json") or not world.exists("water.bin"):
        return fine
    doc = world.load("water.json")
    levels = np.zeros(len(doc["reaches"]) + 1, np.float32)
    for r in doc["reaches"]:
        levels[r["id"]] = r["level"]
    runs = read_runs(world)
    out = fine.astype(np.float32).copy()
    wet, reach = runs_mask(runs, out.shape), runs_labels(runs, out.shape)
    out[wet] = np.maximum(out[wet], levels[reach[wet]])
    return out


def massifs_of(world, shape=None):
    """The hand's massifs the bake drew (massifs.json, tools/massifs.py, FEAT.71): (their rooms, the cells of their windows, a mask of
    the fine grid's points in their windows or None). Their plateaus and cut faces are meant: the measures count them apart."""
    world = as_folder(world)
    if not world.exists("massifs.json"):
        return set(), set(), None
    doc = world.load("massifs.json")
    box = world.load("world.json")["box"]
    rooms, cells = set(doc.get("rooms", {})), set()
    mask = np.zeros(shape, bool) if shape is not None else None
    for m in doc.get("massifs", []):
        j0, j1, i0, i1 = m["window_points"]
        if mask is not None:
            mask[max(j0, 0):j1, max(i0, 0):i1] = True
        x0 = int(math.floor(grid.east_cells(box, i0) + 0.5))
        x1 = int(math.floor(box["west"] - 0.5 + (i1 - 0.5) / 8.0 + 0.5))
        y1 = int(math.floor(grid.north_cells(box, j0) + 0.5))
        y0 = int(math.floor(box["north"] + 0.5 - (j1 - 0.5) / 8.0 + 0.5))
        cells |= {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}
    return rooms, cells, mask


def surface_of(world):
    world = as_folder(world)
    if not world.exists("surface.json"):
        return None
    doc = world.load("surface.json")
    # corridors.bin is a check-only bake output, not in the store: without it the corridor checks count 0
    doc["corridor_rows"] = json.loads(zlib.decompress(world.read_bytes("corridors.bin"))) if world.exists("corridors.bin") else []
    return doc


def affinity(fine, blocks):
    """The share of steep edges (> 45 degrees) within one point of a cell line, in the area of the old blocks; uniform would be 3/8."""
    rows, columns = fine.shape
    cover = np.zeros((rows, columns), bool)
    for i0, i1, j0, j1 in blocks:
        cover[j0:j1, i0:i1] = True
    f32 = fine.astype(np.float32)
    dx = np.abs(np.diff(f32, axis=1)) / 2.0 > 1.0
    dy = np.abs(np.diff(f32, axis=0)) / 2.0 > 1.0
    dx &= cover[:, :-1] & cover[:, 1:]
    dy &= cover[:-1, :] & cover[1:, :]
    ix = (np.arange(columns - 1) % 8)
    iy = (np.arange(rows - 1) % 8)
    near_x = np.isin(ix, (6, 7, 0))
    near_y = np.isin(iy, (6, 7, 0))
    total = int(dx.sum() + dy.sum())
    near = int(dx[:, near_x].sum() + dy[near_y, :].sum())
    share = near / max(total, 1)
    return {"steep_edges": total, "near_cell_line": near, "share": round(share, 3), "uniform": 0.375, "ratio": round(share / 0.375, 2)}


def surface_measures(world, fine, box, heights, doc, listing, overlaps=()):
    """Plates, overshoot and the steep walks of a world with the solved surface (the replacements of the measures on the old blocks)."""
    out = {}
    off = []
    losers = {pair[1] for pair in overlaps}               # of two rooms sharing points the smaller wins (the larger may lose its stand spot)
    for i, p in doc["plates"].items():
        if p.get("kind") == "bridge" or i in losers or "water" in p or is_deck(p) or p.get("afloat"):  # water: its bed; a dock, a vessel: over it
            continue
        v = sample(fine, box, p["c"][0], p["c"][1])
        if abs(v - p["f"]) > 0.05:
            off.append((round(abs(v - p["f"]), 3), i))
    out["plates"] = {"count": len(off), "of": len(doc["plates"]), "rows": sorted(off, reverse=True)[:listing]}
    # overshoot along corridors
    over = []
    for a, b, width, gw, ha, hb, bend, steep, flat in doc["corridor_rows"]:
        lo, hi = min(ha, hb) - 1.1, max(ha, hb) + 1.1         # the plates' tilt (0.15 over 7 units) is allowed for
        worst = 0.0
        for k in range(0, len(flat), 3):
            v = nearest(fine, box, flat[k], flat[k + 1])
            worst = max(worst, v - hi, lo - v)
        if worst > FIN:
            over.append((worst, a, b))
    over.sort(reverse=True)
    out["overshoot"] = {"count": len(over), "of": len(doc["corridor_rows"]), "rows": [[round(d, 2), a, b] for d, a, b in over[:listing]]}
    out["steep_walks"] = {"count": len(doc["steep_walks"]), "rows": [[r["d"], r["a"], r["b"], r["grade"], r["limit"]] for r in doc["steep_walks"][:listing]]}
    return out


def placement_contract(world, other):
    """Both worlds (e.g. quick and release) honour the constraints: every plate floor exact in both, every corridor's centre line within 0.1 between them."""
    docs, fines, boxes = [], [], []
    for w in (world, other):
        docs.append(surface_of(w))
        fines.append(load_fine(w))
        boxes.append(json.load(open(os.path.join(w, "world.json")))["box"])
    faults = {"plates": 0, "corridors": 0, "worst_corridor": 0.0, "rows": []}
    losers = {pair[1] for pair in json.load(open(os.path.join(world, "heights.json"))).get("overlaps", [])}
    plates = 0
    for i, p in docs[0]["plates"].items():
        if p.get("kind") == "bridge" or i in losers or "water" in p or is_deck(p) or p.get("afloat"):  # water: its bed; a dock, a vessel: over it
            continue
        plates += 1
        vs = [sample(fines[k], boxes[k], p["c"][0], p["c"][1]) for k in (0, 1)]
        if max(abs(v - p["f"]) for v in vs) > 0.05:
            faults["plates"] += 1
            faults["rows"].append(["plate", i, p["f"], [round(v, 3) for v in vs]])
    other_rows = {(r[0], r[1]): r for r in docs[1]["corridor_rows"]}
    compared = 0
    for r in docs[0]["corridor_rows"]:
        r2 = other_rows.get((r[0], r[1]))
        if r2 is None or r2[8] != r[8]:
            continue
        compared += 1
        worst = 0.0
        flat = r[8]
        for k in range(0, len(flat), 3):
            a_, b_ = nearest(fines[0], boxes[0], flat[k], flat[k + 1]), nearest(fines[1], boxes[1], flat[k], flat[k + 1])
            worst = max(worst, abs(a_ - b_) - 2.0 ** (math.floor(math.log2(max(abs(a_), 1e-3))) - 10))      # a float16 step is allowed on top
        faults["worst_corridor"] = max(faults["worst_corridor"], worst)
        if worst > 0.1:
            faults["corridors"] += 1
            if len(faults["rows"]) < 20:
                faults["rows"].append(["corridor", r[0], r[1], round(worst, 3)])
    faults.update(plates_checked=plates, corridors_compared=compared, count=faults["plates"] + faults["corridors"])
    faults["worst_corridor"] = round(faults["worst_corridor"], 3)
    return faults


def nearest(fine, box, east, north):
    """The grid point nearest to a place (a corridor's centre line is made of whole points: the contract is read there)."""
    rows, columns = fine.shape
    i = min(max(int(round((east - box["west"] + 0.5) * 8 - 0.5)), 0), columns - 1)
    j = min(max(int(round((box["north"] + 0.5 - north) * 8 - 0.5)), 0), rows - 1)
    return float(fine[j, i])


CLASS_OF = {"CITY": "city", "ROAD": "city", "INDOORS": "city", "FIELD": "field", "BRUSH": "field", "FOREST": "forest", "HILLS": "hills",
            "MOUNTAINS": "mountains", "WATER": "water", "SHALLOW": "water", "RAPIDS": "water", "UNDERWATER": "water", "CAVERN": "rock", "TUNNEL": "rock"}
G_WALK = {"city": 0.3, "field": 0.4, "forest": 0.5, "hills": 0.7, "mountains": 1.0, "water": 0.4, "rock": 1.0}
G_CLIMB = 2.5
CLIFF_SLOPE = 1.5           # a step of 3 between two grid points (2 units apart): FACE_STEP / 2


def steps_of(world):
    """The up/down pairs of rooms that touch whose side the bake cut (steps.json, tools/massifs.py, FEAT.74): {(a, b)} sorted by id.
    A way up or down such a face is a climb (the client's ladder or ledge in the lower room), not a walk: counted apart."""
    path = os.path.join(world, "steps.json")
    if not os.path.exists(path):
        return set()
    return {tuple(sorted((p["hi"], p["lo"]), key=int)) for p in json.load(open(path)).get("pairs", []) if p.get("edges")}


def grid_walk_measures(census, heights, fine, box, doc, listing, cut_steps=frozenset()):
    """What the GRID does along every walked pair (the same pairs in every world): the line between the two rooms' centres in a world without the
    solved surface, the designed corridor's centre line in one with it. For each pair, sampled at every half point:
      over_grade   the steepest 8 units of the line is steeper than the pair's max grade (class's g_walk, 2.5 for a climb)
      cliff        two neighbouring grid points of the line stand more than 3 apart (a step over 45 degrees and more: a cliff across the walk)
      fins         a point of the line stands more than 0.5 over the floors of both its rooms
    Pairs the surface lists as steep walks (stairs) are counted apart."""
    stamped = {i: e for i, e in heights.items() if "core" in e}
    steep = {(r["a"], r["b"]) for r in (doc or {}).get("steep_walks", [])}
    rows = {}
    if doc:
        for a, b, width, gw, ha, hb, bend, st, flat in doc["corridor_rows"]:
            rows[(a, b)] = flat
    pairs = {}
    for i, room in census.items():
        if room["frame"] or room["cell"][2] != 0 or i not in stamped:
            continue
        for way in room["ways"]:
            j = way[1]
            if way[2] != "touch" or j not in stamped or census[j]["frame"]:
                continue
            key = tuple(sorted((i, j), key=int))
            if way[0] in DIRS:
                pairs.setdefault(key, "CLIMB" in way[3])
                pairs[key] = pairs[key] or "CLIMB" in way[3]
            elif way[0] in ("up", "down"):
                ca, cb = centre(stamped[i], box), centre(stamped[j], box)
                if math.hypot(ca[0] - cb[0], ca[1] - cb[1]) * 16.0 < 20.0 and key not in cut_steps:
                    pairs.setdefault(key, True)
    over, cliffs, fins, stairs = [], [], [], 0
    for (a, b), climb in sorted(pairs.items(), key=lambda kv: (int(kv[0][0]), int(kv[0][1]))):
        if (a, b) in rows:
            flat = rows[(a, b)]
            pts = [(flat[k], flat[k + 1]) for k in range(0, len(flat), 3)]
        else:
            ca, cb = centre(stamped[a], box), centre(stamped[b], box)
            pts = [ca, cb]
        dense = []
        for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
            n = max(int(math.hypot(x1 - x0, y1 - y0) * 16 * 4), 1)
            dense.extend((x0 + (x1 - x0) * t / n, y0 + (y1 - y0) * t / n) for t in range(n))
        dense.append(pts[-1])
        vals = np.array([nearest(fine, box, x, y) for x, y in dense], np.float64)
        ok_cls = lambda r: CLASS_OF.get(r["terrain"], "field")
        gw = G_CLIMB if climb else max(G_WALK[ok_cls(census[a])], G_WALK[ok_cls(census[b])])
        # path length in units, sample spacing
        step_u = np.array([math.hypot(dense[k + 1][0] - dense[k][0], dense[k + 1][1] - dense[k][1]) * 16.0 for k in range(len(dense) - 1)])
        arc = np.concatenate([[0.0], np.cumsum(step_u)])
        worst = 0.0
        k1 = 0
        for k0 in range(len(dense)):
            while k1 < len(dense) - 1 and arc[k1] - arc[k0] < 8.0:
                k1 += 1
            if arc[k1] - arc[k0] >= 7.0:
                worst = max(worst, abs(vals[k1] - vals[k0]) / (arc[k1] - arc[k0]))
        bad_grade = worst > gw + 1e-9
        if bad_grade:
            if (a, b) in steep:
                stairs += 1
            else:
                over.append((round(worst, 2), a, b))
        # cliff: neighbouring grid points of the line
        seen = None
        cliff = 0.0
        for k, (x, y) in enumerate(dense):
            i_ = int(round((x - box["west"] + 0.5) * 8 - 0.5))
            j_ = int(round((box["north"] + 0.5 - y) * 8 - 0.5))
            if seen is not None and (i_, j_) != seen[0]:
                d_pts = math.hypot(i_ - seen[0][0], j_ - seen[0][1])
                cliff = max(cliff, abs(vals[k] - seen[1]) / (2.0 * d_pts))
            seen = ((i_, j_), vals[k])
        if cliff > CLIFF_SLOPE:
            cliffs.append((round(cliff, 2), a, b))
        top = max(float(stamped[a]["floor"]), float(stamped[b]["floor"]))
        rise = float(vals.max()) - top
        if rise > 0.5:
            fins.append((round(rise, 2), a, b))
    over.sort(reverse=True)
    cliffs.sort(reverse=True)
    fins.sort(reverse=True)
    return {"grid_over_grade": {"count": len(over), "of": len(pairs), "kept_as_stairs": stairs, "rows": over[:listing]},
            "grid_walked_cliffs": {"count": len(cliffs), "of": len(pairs), "rows": cliffs[:listing]},
            "grid_corridor_fins": {"count": len(fins), "of": len(pairs), "rows": fins[:listing]}}


def run(census_path, world="data/world", listing=15, compare=None):
    census = json.load(open(census_path))["rooms"]
    heights = json.load(open(os.path.join(world, "heights.json")))["rooms"]
    box = json.load(open(os.path.join(world, "world.json")))["box"]
    land = load_fine(world)
    # the walks, the fins and the steps are read on the surface walked (the water's level over its bed); the faces, the affinity and
    # the cones on the land
    fine = water_surface(world, land)
    rows, columns = fine.shape
    out = {}
    stamped = {i: e for i, e in heights.items() if "sides" in e}
    # --- walked sides with a cliff
    walked_cliff, walked_total = [], 0
    for i, room in census.items():
        e = stamped.get(i)
        if e is None:
            continue
        for way in room["ways"]:
            if way[0] in LETTER_OF and way[2] == "touch" and way[1] in stamped:
                walked_total += 1
                if e["sides"][LETTER_OF[way[0]]] == "C":
                    walked_cliff.append((i, way[0], way[1]))
    out["walked_cliffs"] = {"count": len(walked_cliff), "of": walked_total, "rows": walked_cliff[:listing]}
    # --- floors of walked pairs
    def floor(i):
        e = heights.get(i)
        return float(e["floor"]) if e is not None else None
    pairs = set()
    neighbours = {}
    for i, room in census.items():
        if room["frame"] or room["cell"][2] != 0 or i not in stamped:
            continue
        for way in room["ways"]:
            if way[0] in DIRS and way[2] == "touch" and way[1] in stamped and not census[way[1]]["frame"]:
                pairs.add(tuple(sorted((i, way[1]), key=int)))
                neighbours.setdefault(i, set()).add(way[1])
                neighbours.setdefault(way[1], set()).add(i)
    big = sorted(((abs(floor(a) - floor(b)), a, b) for a, b in pairs if abs(floor(a) - floor(b)) > STEP_BIG), reverse=True)
    out["steps"] = {"count": len(big), "pairs": len(pairs), "rows": [[round(d, 1), a, b] for d, a, b in big[:listing]]}
    dips = []
    for i, ns in neighbours.items():
        f = floor(i)
        lows = [floor(n) - f for n in ns if len(ns) >= 2]
        if len(ns) >= 2 and all(floor(n) - f > DIP for n in ns):
            dips.append((min(floor(n) for n in ns) - f, i))
    dips.sort(reverse=True)
    out["dips"] = {"count": len(dips), "rows": [[round(d, 1), i, census[i]["name"][:24]] for d, i in dips[:listing]]}
    doc = surface_of(world)
    # --- overshoot along walked pairs
    over = []
    for a, b in pairs:
        ca, cb = centre(stamped[a], box), centre(stamped[b], box)
        lo, hi = min(floor(a), floor(b)), max(floor(a), floor(b))
        worst = 0.0
        for k in range(1, 24):
            t = k / 24.0
            v = sample(fine, box, ca[0] + (cb[0] - ca[0]) * t, ca[1] + (cb[1] - ca[1]) * t)
            worst = max(worst, v - hi, lo - v)
        if worst > FIN:
            over.append((worst, a, b))
    over.sort(reverse=True)
    out["overshoot"] = {"count": len(over), "of": len(pairs), "rows": [[round(d, 2), a, b] for d, a, b in over[:listing]]}
    if doc is not None:
        out["overshoot_old_blocks"] = out.pop("overshoot")
        out.update(surface_measures(world, fine, box, heights, doc, listing, json.load(open(os.path.join(world, 'heights.json'))).get('overlaps', [])))
    # --- fins: the two rows beside every shared line of two stamped rooms
    index = np.full((rows, columns), -1, np.int32)
    ids = []
    blocks = {}
    order = []
    for i, e in stamped.items():
        k = len(ids)
        ids.append(i)
        blocks[k] = block_of(e)
    sizes = sorted(range(len(ids)), key=lambda k: -((blocks[k][1] - blocks[k][0]) * (blocks[k][3] - blocks[k][2])))
    for k in sizes:
        i0, i1, j0, j1 = blocks[k]
        index[j0:j1, i0:i1] = k
    fl = np.array([floor(i) for i in ids], np.float32)
    # A fin: a point whose five-by-five neighbourhood is wholly rooms' points, and which stands more than FIN over the highest
    # floor or under the lowest floor among them (a band point is always between its two rooms' floors).
    fins = {}
    total_points = 0
    # With the solved surface the reference of a point beside a walked corridor is also the corridor's own profile there (the land beside a steep
    # walk climbs with it: between the two floors, never above both; review 12a, the measure fix of height/surface2): the corridors' centre lines,
    # rasterised to the nearest grid point at half-point steps. A point within 2 points of a centre line is measured against max(the floors, the
    # profile at the nearest centre point); the ones this takes out are counted (`excluded_by_corridor`).
    cor_val = None
    cor_at = {}      # (j, i) -> [(value, corridor index)]: every corridor's centre points (height/surface3: two corridors meet at 12034)
    cor_ends = []    # corridor index -> its two rooms
    if doc is not None:
        cor_val = np.full((rows, columns), np.nan, np.float32)
        for row in doc["corridor_rows"]:
            c = len(cor_ends)
            cor_ends.append((row[0], row[1]))
            flat = row[8]
            pts = [(flat[k], flat[k + 1], flat[k + 2]) for k in range(0, len(flat), 3)]
            for (xa, ya, va), (xb, yb, vb) in zip(pts, pts[1:] + pts[-1:]):
                ia, ja = (xa - box["west"] + 0.5) * 8 - 0.5, (box["north"] + 0.5 - ya) * 8 - 0.5
                ib, jb = (xb - box["west"] + 0.5) * 8 - 0.5, (box["north"] + 0.5 - yb) * 8 - 0.5
                n = max(int(math.ceil(2 * math.hypot(ib - ia, jb - ja))), 1)
                for t in [k / n for k in range(n + 1)]:
                    i, j = int(round(ia + (ib - ia) * t)), int(round(ja + (jb - ja) * t))
                    if 0 <= j < rows and 0 <= i < columns:
                        cor_val[j, i] = va + (vb - va) * t
                        cor_at.setdefault((j, i), []).append((va + (vb - va) * t, c))
    excluded = 0
    # ... and a point within 2 points of a cut (cuts.bin) is the cliff's top or foot, not a fin: the cut wanders inside the low room's cell by
    # design (no face on the cell line), so its top band lies in that room's old block (counted: `excluded_by_cut`)
    near_cut = None
    if doc is not None and os.path.exists(os.path.join(world, "cuts.bin")):
        cutbits = np.frombuffer(inflate(os.path.join(world, "cuts.bin")), np.uint8).reshape(rows, columns)
        near_cut = cutbits > 0
        near_cut[:, 1:] |= (cutbits[:, :-1] & 1) > 0              # the point east of an east cut
        near_cut[1:, :] |= (cutbits[:-1, :] & 2) > 0              # the point south of a south cut
        for _ in range(2):
            grown = near_cut.copy()
            grown[1:] |= near_cut[:-1]; grown[:-1] |= near_cut[1:]; grown[:, 1:] |= near_cut[:, :-1]; grown[:, :-1] |= near_cut[:, 1:]
            near_cut = grown
    excluded_cut = 0
    # with plates a tilted plate stands up to 1.1 off its floor (0.15 over 7 units): that much more is allowed; a deathtrap has no plate
    fin = FIN + (1.1 if doc is not None else 0.0)
    step = 512
    for j in range(2, rows - 2, step):
        j1 = min(rows - 2, j + step)
        window = index[j - 2:j1 + 2]
        hi = np.full(window.shape, -np.inf, np.float32)
        lo = np.full(window.shape, np.inf, np.float32)
        ok = np.ones(window.shape, bool)
        value = np.where(window >= 0, fl[np.maximum(window, 0)], np.nan)
        for dj in range(-2, 3):
            for di in range(-2, 3):
                sh = np.roll(np.roll(value, dj, 0), di, 1)
                ok &= ~np.isnan(sh)
                hi = np.maximum(hi, np.nan_to_num(sh, nan=-np.inf))
                lo = np.minimum(lo, np.nan_to_num(sh, nan=np.inf))
        got = fine[j - 2:j1 + 2].astype(np.float32)
        # a fin rises: with the solved surface only the rise over the highest floor counts (a point under the lowest floor is a slope to the land or a cliff foot)
        bad = ok & ((got > hi + fin) | ((got < lo - fin) & (doc is None)))
        bad[:2] = False
        bad[-2:] = False
        ys, xs = np.nonzero(bad)
        total_points += len(ys)
        for y, x in zip(ys, xs):
            k = int(window[y, x])
            gap = max(float(got[y, x] - hi[y, x]), float(lo[y, x] - got[y, x]))
            if near_cut is not None and near_cut[j - 2 + y, x]:
                excluded_cut += 1
                continue
            if cor_val is not None:
                # the reference beside a corridor: the highest profile of the corridors' centre points within 2 points (any corridor: two
                # meet at 12034), or within CORRIDOR_REACH points for a corridor of this point's own room (the land beside the room's own
                # steep walk climbs with it, between the floors: 8747, 3-4 points off its S-bend) (height/surface3)
                gy = j - 2 + y
                best = {}
                for dj in range(-CORRIDOR_REACH, CORRIDOR_REACH + 1):
                    for di in range(-CORRIDOR_REACH, CORRIDOR_REACH + 1):
                        for v, c in cor_at.get((gy + dj, x + di), ()):
                            d2 = dj * dj + di * di
                            if d2 <= 4 or (d2 <= CORRIDOR_REACH ** 2 and ids[k] in cor_ends[c]):
                                best[c] = max(best.get(c, -math.inf), v)
                refs = list(best.values())
                if refs:
                    ref = max(float(hi[y, x]), max(refs))
                    if got[y, x] <= ref + fin:
                        excluded += 1
                        continue
                    gap = float(got[y, x] - hi[y, x])
            if gap > fins.get(ids[k], 0.0):
                fins[ids[k]] = gap
    rows_f = sorted(((g, i) for i, g in fins.items()), reverse=True)
    if doc is not None:
        skip = set(doc.get("deathtraps", [])) | {g["bridge"] for g in doc["features"].get("gorges", [])}
        rows_f = [(g, i) for g, i in rows_f if i not in skip]
    out["fins"] = {"count": len(rows_f), "points": total_points - excluded - excluded_cut, "excluded_by_corridor": excluded, "excluded_by_cut": excluded_cut, "rows": [[round(g, 2), i, census.get(i, {}).get("name", "")[:24]] for g, i in rows_f[:listing]]}
    # --- faces on a cell line: steep steps between two grid points of a row that run straight for LINE_RUN points
    f32 = land.astype(np.float32)
    steep_x = np.abs(np.diff(f32, axis=1)) > FACE_STEP           # a step between column i and i+1
    steep_y = np.abs(np.diff(f32, axis=0)) > FACE_STEP
    def longest(mask, axis):
        # runs of True along `axis` on one fixed line (a column of the mask for steep_x), longest per line, counted when >= LINE_RUN
        count = 0
        m = mask if axis == 0 else mask.T
        # m[:, c] is one line; find runs
        for c in [c for c in np.flatnonzero(m.sum(0) >= LINE_RUN) if (c + 1) % 4 == 0]:
            col = m[:, c].astype(np.int8)
            padded = np.concatenate(([0], col, [0]))
            d = np.diff(padded)
            starts, ends = np.flatnonzero(d == 1), np.flatnonzero(d == -1)
            count += int(((ends - starts) >= LINE_RUN).sum())
        return count
    straight = longest(steep_x, 0) + longest(steep_y, 1)
    out["line_faces"] = {"count": straight, "steep_points": int(steep_x.sum() + steep_y.sum())}
    cut_steps = steps_of(world)
    out.update(grid_walk_measures(census, heights, fine, box, doc, listing, cut_steps))
    out["steps_cut"] = {"count": len(cut_steps), "note": "up/down pairs cut by the bake (steps.json): climbs, left out of the grid walks"}
    out["affinity"] = affinity(land, [block_of(e) for e in stamped.values()])
    # the same runs, only where rooms stand (the old blocks' area): the wild land's own steps on the texel lines are the heightmap's, not the rooms'
    cover = np.zeros((rows, columns), bool)
    for e in stamped.values():
        i0, i1, j0, j1 = block_of(e)
        cover[j0:j1, i0:i1] = True
    in_x = steep_x & cover[:, :-1] & cover[:, 1:]
    in_y = steep_y & cover[:-1, :] & cover[1:, :]
    out["line_faces_in_rooms"] = {"count": longest(in_x, 0) + longest(in_y, 1), "steep_points": int(in_x.sum() + in_y.sum())}
    # --- cones: a point far above its whole ring (root C), the hand's summits apart
    from bake.inputs import hand_layers
    summits = hand_layers.read("land").get("summits", [])
    # in the cells rooms stand in (their plates are the held heights a cone stands on); the knolls of the land between them (Arda's,
    # its swell and crest) are not counted
    near_rooms = set()
    for i, e in stamped.items():
        cell = census.get(i, {}).get("cell")
        if cell:
            near_rooms.add((cell[0], cell[1]))
    # the hand's massifs (FEAT.71): their faces are meant -- their blades, cones and pillars are counted apart, not with the others
    m_rooms, m_cells, _ = massifs_of(world)
    out["massifs"] = {"rooms": len(m_rooms), "cells": len(m_cells)}
    # the up/down steps' cut faces (FEAT.74): the tips of their wandering line stand as narrow tongues of the top, counted apart
    s_rooms = {r for pair in steps_of(world) for r in pair}
    s_cells = {(census[r]["cell"][0], census[r]["cell"][1]) for r in s_rooms if r in census and census[r].get("cell")} - m_cells
    cones = cone_points(land, box, summits, cells=near_rooms - m_cells - s_cells)
    out["cones"] = {"count": len(cones), "ring": CONE_RING, "drop": CONE_DROP, "rows": cones[:listing]}
    # --- blades: a strip a few points wide standing far over the land on both sides (between two cuts, or a cut and a let-down; review
    # 2026-10-18 point 23, the fins of the 8698 / 8087 gorge); pillars: a room's plate falling off in faces all round (point 25, 8260)
    blades = blade_points(land, box, cells=near_rooms - m_cells - s_cells)
    out["blades"] = {"count": len(blades), "drop": BLADE_DROP, "width": BLADE_WIDTH, "rows": blades[:listing]}
    if s_cells:
        out["steps_cut"]["cells"] = len(s_cells)
        out["steps_cut"]["blades_meant"] = len(blade_points(land, box, cells=near_rooms & s_cells))
        out["steps_cut"]["cones_meant"] = len(cone_points(land, box, summits, cells=near_rooms & s_cells))
    if m_cells:
        out["massifs"]["blades_meant"] = len(blade_points(land, box, cells=near_rooms & m_cells))
        out["massifs"]["cones_meant"] = len(cone_points(land, box, summits, cells=near_rooms & m_cells))
    if doc is not None:
        pillars = pillar_plates(land, box, {k: v for k, v in doc.get("plates", {}).items() if k not in m_rooms})
        if m_rooms:
            out["massifs"]["pillars_meant"] = len(pillar_plates(land, box, {k: v for k, v in doc.get("plates", {}).items() if k in m_rooms}))
        out["pillars"] = {"count": len(pillars), "drop": PILLAR_DROP, "share": PILLAR_SHARE, "rows": pillars[:listing]}
    # the side facts on the final land (whole map): how many the stage's tiles met that the land after every pass lost
    sff = side_facts_final(world, land)
    if sff is not None:
        out["side_facts_final"] = sff
    if doc is not None and compare:
        out["placement_contract"] = placement_contract(world, compare)
    return out


SIDE_MET = 0.7                  # planes_faces.SIDE_MET: a fact is met where the land past the face stands this share of its height over (under)


def side_facts_final(world, fine=None, probes=None):
    """The side facts (tools/side_facts.py) measured on the FINAL land: the stage measured each one on its tile's own land
    (planes_faces.py, SIDE_MET) before the later tiles, the joins, the massifs and the contract pass; side_probes.json keeps each
    fact's probe points (a few units past the face) and the floor's strip just inside the side, and here they are read again on
    height_fine.bin. `lost`: met on the tile, not on the final land; `gained` the other way."""
    if probes is None:
        world = as_folder(world)
        if not world.exists("side_probes.json"):
            return None
        probes = world.load("side_probes.json")["facts"]
    if fine is None:
        fine = load_fine(world)
    out = {"measured": 0, "met_on_tile": 0, "met_final": 0, "lost": 0, "gained": 0, "word_sides": 0, "word_sides_held": 0,
           "word_sides_cut": 0, "word_sides_cut_held": 0, "rows": [], "facts": []}
    for f in probes:
        pts = np.array(f["probe"], np.int64).reshape(-1, 2)
        if not len(pts):
            continue
        inn = np.array(f.get("inner") or [], np.int64).reshape(-1, 2)
        land = float(np.median(fine[pts[:, 0], pts[:, 1]]))
        if not len(inn) and f.get("floor_at_side") is None:
            continue
        floor = float(np.median(fine[inn[:, 0], inn[:, 1]])) if len(inn) else f["floor_at_side"]
        got = land - floor
        h = float(f["height"])
        ok = got >= SIDE_MET * h if f["way"] == "up" else got <= -SIDE_MET * h
        out["facts"].append((f["room"], f["side"], f["way"], h, round(got, 2)))
        if f["met"] is None:          # a side the stage left to the floors' order (tools/word_cliffs.py's probe): held or not, apart
            out["word_sides"] += 1
            out["word_sides_held"] += int(ok)
            out["word_sides_cut"] += int(bool(f.get("cut")))
            out["word_sides_cut_held"] += int(bool(f.get("cut")) and ok)
            continue
        out["measured"] += 1
        out["met_on_tile"] += int(f["met"])
        out["met_final"] += int(ok)
        if f["met"] and not ok:
            out["lost"] += 1
            out["rows"].append({"room": f["room"], "side": f["side"], "way": f["way"], "height": h, "source": f.get("source"),
                                "got_on_tile": f["got"], "got_final": round(got, 2), "floor_final": round(floor, 2),
                                "floor_on_tile": f["floor_at_side"]})
        elif ok and not f["met"]:
            out["gained"] += 1
    out["rows"].sort(key=lambda r: -r["height"])
    return out


BLADE_DROP = 4.0                # units: a point this much over the land on both sides ...
BLADE_WIDTH = 2                 # ... within this many points either way (a strip of at most 3 points) is a blade
PILLAR_DROP = 3.0               # units: the land 2 units off a plate's rim this much under its floor is a face ...
PILLAR_SHARE = 0.75             # ... on this share of its bearings: the room stands as a pillar


def blade_points(fine, box, cells=None, drop=BLADE_DROP, width=BLADE_WIDTH):
    """Points of thin strips: along a row or a column the land within `width` points falls more than `drop` on both sides.
    [(excess, east, north)] by cell (the most of each cell)."""
    rows, columns = fine.shape
    f = fine.astype(np.float32)
    m = width
    c = f[m:rows - m, m:columns - m]
    best = np.zeros(c.shape, np.float32)
    # (rows and columns: across a diagonal the corner points of a cut's staircase read as a strip)
    for dy, dx in ((0, 1), (1, 0)):
        left = np.full(c.shape, np.inf, np.float32)
        right = np.full(c.shape, np.inf, np.float32)
        for k in range(1, width + 1):
            left = np.minimum(left, f[m - k * dy:rows - m - k * dy, m - k * dx:columns - m - k * dx])
            right = np.minimum(right, f[m + k * dy:rows - m + k * dy, m + k * dx:columns - m + k * dx])
        best = np.maximum(best, np.minimum(c - left, c - right))
    js, is_ = np.nonzero(best > drop)
    found = {}
    for j, i in zip((js + m).tolist(), (is_ + m).tolist()):
        east = grid.east_cells(box, i)
        north = grid.north_cells(box, j)
        key = (int(math.floor(east + 0.5)), int(math.floor(north + 0.5)))
        if cells is not None and key not in cells:
            continue
        found[key] = max(found.get(key, 0.0), float(best[j - m, i - m]))
    return sorted(((round(v, 2), k[0], k[1]) for k, v in found.items()), reverse=True)


CENSUS_WIDTH = 3                # points either way a blade's strip spans at most in the census (a strip of up to 7 points, 14 units)
WATER_FIN_DROP = 1.5            # units: a dry strip this much over the water on both sides of it is a water fin
# (dy, dx, share of the width): along a diagonal half the points, the same reach in units (2.8 units a point)
BLADE_WAYS = ((0, 1, 1.0), (1, 0, 1.0), (1, 1, 0.5), (1, -1, 0.5))


def blade_census(surf, wet, drop=BLADE_DROP, width=CENSUS_WIDTH, water_drop=WATER_FIN_DROP, chunk=256):
    """The blades and fins of the whole grid (review 2026-10-18 point 23; look9 d): `surf` the walked surface (water_surface(): the water's
    level over its points), `wet` the water points. A point is a blade where, along a row, a column or either diagonal, the surface within
    k points (k = 1..width) falls more than `drop` on both sides; a WATER FIN where it is dry, water lies on both sides within k points, and
    it stands more than `water_drop` over that water on both (land standing up as a thin wall in or between the water). Returns (blade
    mask, water fin mask, excess) over the grid."""
    rows, columns = surf.shape
    m = width
    blades = np.zeros((rows, columns), bool)
    fins = np.zeros((rows, columns), bool)
    excess = np.zeros((rows, columns), np.float32)
    f = surf.astype(np.float32)
    for j0 in range(m, rows - m, chunk):
        j1 = min(j0 + chunk, rows - m)
        c = f[j0:j1, m:columns - m]
        dry = ~wet[j0:j1, m:columns - m]
        for dy, dx, share in BLADE_WAYS:
            left = np.full(c.shape, np.inf, np.float32)
            right = np.full(c.shape, np.inf, np.float32)
            wl = np.zeros(c.shape, bool)
            wr = np.zeros(c.shape, bool)
            for k in range(1, max(1, int(round(width * share))) + 1):
                a = (slice(j0 - k * dy, j1 - k * dy), slice(m - k * dx, columns - m - k * dx))
                b = (slice(j0 + k * dy, j1 + k * dy), slice(m + k * dx, columns - m + k * dx))
                left = np.minimum(left, f[a])
                right = np.minimum(right, f[b])
                wl |= wet[a]
                wr |= wet[b]
                e = np.minimum(c - left, c - right)
                excess[j0:j1, m:columns - m] = np.maximum(excess[j0:j1, m:columns - m], e)
                blades[j0:j1, m:columns - m] |= e > drop
                fins[j0:j1, m:columns - m] |= dry & wl & wr & (e > water_drop)
    return blades, fins, excess


def census_report(world="data/world", places=()):
    """--blades: the blade census of the whole map and round named places ([(name, east, north)], three cells round each)."""
    with open(os.path.join(world, "world.json")) as handle:
        box = json.load(handle)["box"]
    fine = load_fine(world)
    surf = water_surface(world, fine)
    wet = surf > fine.astype(np.float32) + 1e-4
    runs = read_runs(world)
    if runs is not None:
        wet = runs_mask(runs, fine.shape)
    blades, fins, _ = blade_census(surf, wet)
    def cells_of(mask):
        js, is_ = np.nonzero(mask)
        east = np.floor(grid.east_cells(box, is_) + 0.5).astype(int)
        north = np.floor(grid.north_cells(box, js) + 0.5).astype(int)
        return set(zip(east.tolist(), north.tolist()))
    out = {"blades": {"points": int(blades.sum()), "cells": len(cells_of(blades))},
           "water_fins": {"points": int(fins.sum()), "cells": len(cells_of(fins))}}
    for name, east, north in places:
        j0 = int(((box["north"] + 0.5) - (north + 3.5)) * 8)
        j1 = int(((box["north"] + 0.5) - (north - 3.5)) * 8)
        i0 = int((east - 3.5 - (box["west"] - 0.5)) * 8)
        i1 = int((east + 3.5 - (box["west"] - 0.5)) * 8)
        out[name] = {"blade_points": int(blades[j0:j1, i0:i1].sum()), "water_fin_points": int(fins[j0:j1, i0:i1].sum())}
    return out


def pillar_plates(fine, box, plates, drop=PILLAR_DROP, share=PILLAR_SHARE):
    """Plates (surface.json) whose land 2 units off the rim lies more than `drop` under the floor on `share` of 16 bearings or more.
    [(share, room id)]."""
    rows, columns = fine.shape
    out = []
    angles = np.arange(16) * (2 * math.pi / 16)
    for rid, p in plates.items():
        if p.get("kind", "blob") != "blob" or "water" in p:
            continue
        cx, cy = p["c"]
        radii = p["rim"]
        k = (angles / (2 * math.pi / len(radii))).astype(int) % len(radii)
        rim = np.array([radii[q] for q in k], np.float64) + 2.0
        east = cx + np.cos(angles) * rim / 16.0
        north = cy + np.sin(angles) * rim / 16.0
        i = np.clip(np.round((east - (box["west"] - 0.5)) * 8.0 - 0.5).astype(int), 0, columns - 1)
        j = np.clip(np.round(((box["north"] + 0.5) - north) * 8.0 - 0.5).astype(int), 0, rows - 1)
        falls = (p["f"] - fine[j, i].astype(np.float64)) > drop
        if falls.mean() >= share:
            out.append((round(float(falls.mean()), 2), rid))
    return sorted(out, reverse=True)


CONE_RING = 4                   # points: the ring a point is compared with (8 units off)
CONE_DROP = 4.0                 # units: a point higher than every point of its ring by more is a cone (review 2026-10-18 point 6)


def cone_points(fine, box, summits=(), ring=CONE_RING, drop=CONE_DROP, chunk=512, cells=None):
    """Points standing more than `drop` over every point of the ring `ring` points round them (a cone's tip: a held height the land
    falls away from on every side), outside the hand's summits (land_hand.json: their tops are asked for). [(excess, east, north)] by cell."""
    offs = [(dy, dx) for dy in range(-ring, ring + 1) for dx in range(-ring, ring + 1) if abs(math.hypot(dx, dy) - ring) < 0.5]
    rows, columns = fine.shape
    found = {}
    for j0 in range(ring, rows - ring, chunk):
        j1 = min(j0 + chunk, rows - ring)
        c = fine[j0:j1, ring:columns - ring].astype(np.float32)
        top = np.full(c.shape, -np.inf, np.float32)
        for dy, dx in offs:
            top = np.maximum(top, fine[j0 + dy:j1 + dy, ring + dx:columns - ring + dx].astype(np.float32))
        js, is_ = np.nonzero(c - top > drop)
        for j, i in zip((js + j0).tolist(), (is_ + ring).tolist()):
            east = grid.east_cells(box, i)
            north = grid.north_cells(box, j)
            if any(math.hypot(east - s["at"][0], north - s["at"][1]) <= max(float(s.get("radius", 1.0)), 0.5) + 0.25 for s in summits):
                continue
            key = (int(math.floor(east + 0.5)), int(math.floor(north + 0.5)))
            if cells is not None and key not in cells:
                continue
            found[key] = max(found.get(key, 0.0), float(fine[j, i]) - float(np.max([fine[j + dy, i + dx] for dy, dx in offs])))
    return sorted(((round(v, 2), k[0], k[1]) for k, v in found.items()), reverse=True)
