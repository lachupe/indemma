"""The land's ground censuses (B7 of the cave/wall/ground blocks; A9 of the ground triage, 2026-11-22: bumps, peaks, spikes), each a
rule any correct map keeps, read on a world folder (height_fine.bin, heights.json, edges.json.gz, surface.json, cuts.bin; the hand's
heights_hand.json for set_in). The command is bake/tools/ground_spikes.py; bake/tools/verify.py counts its rows (verify_ground()).

  sides   spikes(): land on the walk of an exit on the level (edges.json), core to core of the drawn layout, standing more than RISE
          over both floors: a peak on a way is a blocked way (every row is `joined`). A closed side may rise (a face); a walk may not.
          `portal`: a portal's door stands on the side. (Before 2026-11-29 it paired the map's cells: rooms of a drawn layout got the
          wrong partner and land beyond it, 8171 S.)
  cells   cell_peaks(): land within half a cell of a mapped cell over every floor near (3 x 3 cells) by RISE and over the whole ring
          round it by PROM (a peak) or over its own foot by NEEDLE (a needle). `core` > 0: the peak is in a stand area (the rule
          break; core 0 rows next to mountain rooms are often the relief's crags, map state, and are reported only).
  stand   stand_intrusions(): a room on the land whose stand area (its core) holds land more than RISE over its floor.
  seams   floor_seams(): where a room's stand area (its core) meets the land wrong: `cut` a cut of the land (cuts.bin: a cliff's
          edge) between two points of one floor (a crack or a face through where people stand), `under` dry core points more than UNDER
          below the plate's plane (a dip where people stand; under water it is a stream's or a pond's bed: not counted).
  set_in  set_in_unmet(): a hand `set_in` side whose land half a cell beyond does not rise the statement's height (median of the band).

"""
from __future__ import annotations

import collections
import gzip
import json
import os

import numpy as np

from bake.shared import vocab
from bake.edges.doorways import LINE_MOST, doorway_box, walk_points
from bake.shared.needles import NEEDLE          # a needle: this much over all land two points round it (the one owner, bake/shared/needles.py)

ZONE = 4              # a cell peak is looked for within this many points of the cell (a tilted plane's corner runs over its side)
PROM = 1.0          # a cell peak stands this much over every point of the ring round its cell (land held up from beyond is no peak)
FAR = LINE_MOST       # an exit whose cores lie further apart (points between their boxes) is a long way: no straight walk (bake/edges/doorways.py)
UNIT_PT = 2.0       # world units between two fine points (bake/shared/grid.py UNIT)
UNDER = 1.2         # a core point this much under its floor is a hollow (a step: bake.json heights.step_max is about this)
RISE = 3.0          # land this much over both floors is a spike (a storey is about 2.4: no step between rooms climbs over both)
ON_LAND = 0.3       # a room is on the land when its core's median lies within this of its floor (an upper storey's is not)
CELL = 8            # fine points a cell (world.json height_fine points_per_cell)
OPP = vocab.opposite(4, as_letters=True)        # {"n": "s", ...}: directions.json's (bake/shared/vocab.py)
LONG = vocab.letters(4)                         # {"north": "n", ...}


def rooms_on_land(fine, rooms):
    """room id -> (ci, cj) its cell on the fine grid, for the rooms whose core lies on the land at their floor."""
    out = {}
    for k, v in rooms.items():
        core, ins = v.get("core"), v.get("inset")
        if not core or not ins:
            continue
        block = fine[core[2]:core[3], core[0]:core[1]]
        if block.size == 0 or abs(float(np.median(block)) - v["floor"]) > ON_LAND:
            continue
        a, b, c, d = core[0] - ins[3], core[1] + ins[1], core[2] - ins[0], core[3] + ins[2]
        out[k] = ((a + b) // (2 * CELL), (c + d) // (2 * CELL))
    return out


def walk_of(ca, cb):
    """[(x, y)] the walk between two cores as the bake holds it: the doorway (bake/edges/doorways.py doorway_box(), the rows or columns both
    cores share) where there is one, else the straight line from core to core (walk_points(): cores offset on both axes). One rule for
    the stage and the census."""
    box = doorway_box(ca, cb)
    if box is None:
        return walk_points(ca, cb)
    x0, x1, y0, y1 = box[:4]
    return [(x, y) for y in range(y0, y1) for x in range(x0, x1)]


def core_gap(ca, cb):
    """Points between two cores' boxes (x0, x1, y0, y1; ends exclusive), the larger of the two axes; 0 when they touch."""
    return max(ca[0] - cb[1], cb[0] - ca[1], ca[2] - cb[3], cb[2] - ca[3], 0)


def on_land(fine, v):
    """A room stands on the land: its core's median within ON_LAND of its floor, not an upper storey."""
    c = v.get("core")
    if not c or v.get("storey") or c[1] <= c[0] or c[3] <= c[2]:
        return False
    block = fine[c[2]:c[3], c[0]:c[1]]
    return block.size > 0 and abs(float(np.median(block)) - v["floor"]) <= ON_LAND


def level_exits(edges):
    """[(a, side letter, b)] each exit on the level between two rooms (edges.json `passage` level), one row a pair. A one-way RANDOM
    or SPECIAL exit (`one_way_kind` random-or-special) has no fixed partner and is no walk on the land (bake/edges/doorways.py NO_WALK)."""
    out, seen = [], set()
    for e in edges:
        a, b = str(e.get("a")), str(e.get("b"))
        if e.get("passage") != "level" or not e.get("b") or (b, a) in seen or (a, b) in seen or e.get("one_way_kind") == "random-or-special":
            continue
        seen.add((a, b))
        out.append((a, LONG.get(e.get("dir_a"), ""), b))
    return out


def spikes(fine, rooms, exits=(), portals=frozenset(), rise=RISE):
    """[{room, side, toward, floor, over, points, joined, portal}] each exit on the level between two rooms on the land (level_exits())
    whose walk (walk_points(): the line from core to core of the drawn layout) holds land more than `rise` over both floors: a peak
    on a way is a blocked way. Worst first. `portals` the (room, side) a portal's door stands on."""
    out = []
    h_, w_ = fine.shape
    for a, side, b in exits:
        va, vb = rooms.get(a), rooms.get(b)
        if not va or not vb or not on_land(fine, va) or not on_land(fine, vb):
            continue
        if core_gap(va["core"], vb["core"]) > FAR:
            continue                    # a long way (3191 N to 3188, 27 cells): the bake walks it by its corridor, not a line
        pts = [(x, y) for x, y in walk_of(va["core"], vb["core"]) if 0 <= x < w_ and 0 <= y < h_]
        if not pts:
            continue
        block = fine[[y for _, y in pts], [x for x, _ in pts]].astype(np.float32)
        ref = max(va["floor"], vb["floor"])
        over = block > ref + rise
        if not over.any():
            continue
        k, o = (a, b) if va["floor"] >= vb["floor"] else (b, a)
        out.append({"room": k, "side": side if k == a else OPP.get(side, side), "toward": [o], "floor": round(rooms[k]["floor"], 2),
                    "over": round(float(block[over].max()) - ref, 2), "points": int(over.sum()), "joined": True,
                    "portal": (a, side) in portals or (b, OPP.get(side, "")) in portals})
    out.sort(key=lambda r: -r["over"])
    return out


def room_cells(rooms):
    """(ci, cj) cell -> [room ids] of every room of the land's frame with a core (storey 0: no `storey` row; the cell from its core and
    inset, as rooms_on_land())."""
    out = collections.defaultdict(list)
    for k, v in rooms.items():
        core, ins = v.get("core"), v.get("inset")
        if not core or not ins or v.get("storey"):
            continue
        a, b, c, d = core[0] - ins[3], core[1] + ins[1], core[2] - ins[0], core[3] + ins[2]
        out[((a + b) // (2 * CELL), (c + d) // (2 * CELL))].append(k)
    return out


def needle_ring(win):
    """Each point's highest land two points away (the square ring at Chebyshev distance 2; -inf off the window)."""
    h, w = win.shape
    pad = np.full((h + 4, w + 4), -np.inf, dtype=np.float32)
    pad[2:-2, 2:-2] = win
    out = np.full_like(win, -np.inf)
    for dj in range(-2, 3):
        for di in range(-2, 3):
            if max(abs(dj), abs(di)) == 2:
                out = np.maximum(out, pad[2 + dj:2 + dj + h, 2 + di:2 + di + w])
    return out


def cell_peaks(fine, rooms, rise=RISE, prom=PROM):
    """[{room, rooms, cell, floor, over, prom, points, core, at}] each mapped cell whose land, within half a cell of it (ZONE), holds a
    peak: points standing more than `rise` over every floor of the mapped cells round it (the 3 x 3 cells) AND either more than `prom` over
    all the land of a ring a cell wide beyond that zone (a peak) or more than NEEDLE over all land two points round it (a needle). Nothing asks for that: an up face or a canyon wall climbs to land beyond (the
    ring holds it up), a summit room is the top of its cell, a hill beside a room rises on into the hill. Land over both every floor near
    and everything round is a peak the planes left at a room (a tilted plane's high corner, a band squeezed between held targets).
    `core` counts the peak's points in a stand area (a room's core). One row a peak (its highest point `at`, fine [i, j]), worst first."""
    H, W = fine.shape
    cells = room_cells(rooms)
    z, r_ = ZONE, ZONE + CELL
    best = {}
    for (ci, cj), here in cells.items():
        i0, j0 = ci * CELL, cj * CELL
        if i0 < r_ or j0 < r_ or i0 + CELL + r_ > W or j0 + CELL + r_ > H:
            continue
        near = [k for di in (-1, 0, 1) for dj in (-1, 0, 1) for k in cells.get((ci + di, cj + dj), ())]
        ref = max(rooms[k]["floor"] for k in near)
        win = fine[j0 - r_:j0 + CELL + r_, i0 - r_:i0 + CELL + r_].astype(np.float32)
        a, b = r_ - z, r_ + CELL + z
        inner = win[a:b, a:b]
        if float(inner.max()) <= ref + rise:
            continue
        ring = win.copy()
        ring[a:b, a:b] = -np.inf
        top = float(ring.max())
        mask = (inner > ref + rise) & ((inner > top + prom) | (inner > needle_ring(win)[a:b, a:b] + NEEDLE))
        if not mask.any():
            continue
        core = np.zeros_like(mask)
        for k in near:
            c = rooms[k]["core"]
            core[max(c[2] - j0 + z, 0):max(c[3] - j0 + z, 0), max(c[0] - i0 + z, 0):max(c[1] - i0 + z, 0)] = True
        jj, ii = np.unravel_index(int(np.argmax(np.where(mask, inner, -np.inf))), mask.shape)
        at = (int(i0 - z + ii), int(j0 - z + jj))
        h = float(inner[jj, ii])
        k = max(here, key=lambda r: rooms[r]["floor"])
        row = {"room": k, "rooms": sorted(here), "cell": [ci, cj], "floor": round(ref, 2), "over": round(h - ref, 2), "prom": round(h - top, 2),
               "points": int(mask.sum()), "core": int((mask & core).sum()), "at": list(at)}
        if at not in best or row["points"] > best[at]["points"]:
            best[at] = row
    return sorted(best.values(), key=lambda r: -r["over"])


def stand_intrusions(fine, rooms, rise=RISE, plates=None, box=None, water=None):
    """[{room, floor, over, points, size, sides, canyon}] each room on the land (its core's median within ON_LAND of its floor) whose
    stand area (the core, the flat a body stands on) holds points more than `rise` over its floor: a face, a canyon's wall or a tilted
    plane run into where people stand. A room of water (`water`: {room: river?}, read_water()) stands on its round shape only
    (bake/water/water_shape.py water_core_mask(), the one owner), not on its core's box: land beyond that shape is the bank. Worst first."""
    from bake.water.water_shape import water_core_mask
    out = []
    for k, v in rooms.items():
        c = v.get("core")
        if not c or v.get("storey"):
            continue
        if c[1] <= c[0] or c[3] <= c[2]:
            continue
        o = fine[c[2]:c[3], c[0]:c[1]].astype(np.float32) - core_plane(v, (plates or {}).get(k), box)
        if o.size == 0 or abs(float(np.median(o))) > ON_LAND:
            continue
        if water and k in water:
            stand = water_core_mask(c[0], c[1], c[2], c[3], bool(water[k]))
            o = np.where(stand, o, -np.inf).astype(np.float32)
        if float(o.max()) <= rise:
            continue
        out.append({"room": k, "floor": round(v["floor"], 2), "over": round(float(o.max()), 2), "points": int((o > rise).sum()),
                    "size": int(o.size), "sides": v.get("sides", ""), "canyon": v.get("canyon_walls", "")})
    out.sort(key=lambda r: -r["over"])
    return out


def core_plane(v, plate, box):
    """The room's floor over its core (rows x cols): its plate's plane (surface.json plates: `f` at its centre `c`, `tilt` per unit east
    and north) where it has one, else heights.json's flat floor. A tilted plate's corner stands off its middle's floor by its tilt."""
    c = v["core"]
    if not plate or "tilt" not in plate or box is None:
        return np.full((c[3] - c[2], c[1] - c[0]), v["floor"], np.float32)
    fx = (plate["c"][0] - box["west"] + 0.5) * CELL - 0.5
    fy = (box["north"] + 0.5 - plate["c"][1]) * CELL - 0.5
    Y, X = np.mgrid[c[2]:c[3], c[0]:c[1]]
    return (plate["f"] + plate["tilt"][0] * (X - fx) * UNIT_PT - plate["tilt"][1] * (Y - fy) * UNIT_PT).astype(np.float32)


def floor_seams(fine, rooms, cuts=None, under=UNDER, plates=None, box=None, wet=None):
    """[{room, floor, cut, under, worst, size}] each room on the land (on_land()) whose core holds a cut of the land between two of its
    points (`cuts`: cuts.bin, bit 1 east, bit 2 south; None: not counted) or points more than `under` below its floor. Worst first."""
    out = []
    for k, v in rooms.items():
        if not on_land(fine, v):
            continue
        c = v["core"]
        plate = (plates or {}).get(k)
        o = fine[c[2]:c[3], c[0]:c[1]].astype(np.float32) - core_plane(v, plate, box)
        low = o < -under
        if wet is not None:
            low &= ~wet[c[2]:c[3], c[0]:c[1]]       # (water inside a floor is a stream's or a pond's bed under its sheet, no hollow)
        n_under = int(low.sum())
        n_cut = 0
        if cuts is not None:
            b = cuts[c[2]:c[3], c[0]:c[1]]
            n_cut = int((b[:, :-1] & 1).astype(bool).sum() + (b[:-1, :] & 2).astype(bool).sum())     # edges inside the core only
        if n_under or n_cut:
            out.append({"room": k, "floor": round(v["floor"], 2), "cut": n_cut, "under": n_under, "worst": round(float(o.min()), 2),
                        "size": int(o.size)})
    out.sort(key=lambda r: (-(r["cut"] + r["under"]), r["worst"]))
    return out


def walked_sides(exits):
    """{(room, side letter)} both ends of each exit on the level (level_exits())."""
    return {(a, side) for a, side, _b in exits} | {(b, OPP.get(side, side)) for _a, side, b in exits}


def set_in_unmet(fine, rooms, statements, slack=0.5, walked=frozenset()):
    """[{id, room, side, want, got}] each named side of a hand `set_in` statement (heights_hand.json) whose land does not rise round the
    room as asked: the land half a cell beyond the side (the middle half of that line, its median; the points nearer are the face's own
    foot, which climbs from the floor) stands less than `by_at_least` (less `slack`) over the room's floor. A rule the hand stated, read
    on the land made, whichever stage was meant to make it. A side `walked` names (walked_sides(): an exit on the level) is no set-in
    side: the walk decides the land there (exits decide passage; the story's set_in rows skip a plain walk too, bake/land/set_in.py)."""
    out = []
    h, q = CELL // 2, CELL // 4
    cells = {k: c for c, ks in room_cells(rooms).items() for k in ks}
    for st in statements:
        if st.get("kind") != "set_in" or st.get("off"):
            continue
        for r in st.get("rooms") or ():
            if r not in cells:
                continue
            ci, cj = cells[r]
            for side in st.get("sides") or ():
                s_ = LONG.get(side, side)
                if (r, s_) in walked:
                    continue
                i0, j0 = ci * CELL, cj * CELL
                line = {"n": fine[j0 - h, i0 + q:i0 + CELL - q], "s": fine[j0 + CELL + h - 1, i0 + q:i0 + CELL - q],
                        "w": fine[j0 + q:j0 + CELL - q, i0 - h], "e": fine[j0 + q:j0 + CELL - q, i0 + CELL + h - 1]}[s_]
                line = line.astype(np.float32) - rooms[r]["floor"]
                got = float(np.median(line))
                if got < float(st["by_at_least"]) - slack:
                    out.append({"id": st.get("id"), "room": r, "side": s_, "want": st["by_at_least"], "got": round(got, 2),
                                "lowest": round(float(line.min()), 2)})
    return out


def read_world(folder):
    """(fine, heights.json's rooms, level exits (level_exits()), portal sides) of a world folder."""
    from bake.shared.fineio import read_fine
    with open(os.path.join(folder, "world.json")) as handle:
        world = json.load(handle)
    spec = world["height_fine"]
    fine = read_fine(os.path.join(folder, spec["file"]), spec["codec"], None).reshape(spec["height"], spec["width"])
    with open(os.path.join(folder, "heights.json")) as handle:
        rooms = json.load(handle)["rooms"]
    exits = []
    path = os.path.join(folder, "edges.json.gz")
    if os.path.exists(path):
        with gzip.open(path) as handle:
            exits = level_exits(json.load(handle).get("edges") or [])
    portals = {(str(d["room"]), LONG.get(d.get("side"), "")) for d in (world.get("doors") or {}).get("list") or []}
    return fine, rooms, exits, portals


def read_plates(folder):
    """(surface.json's plates, world.json's box) of a world folder; ({}, None) when it has no surface."""
    with open(os.path.join(folder, "world.json")) as handle:
        world = json.load(handle)
    doc = (world.get("surface") or {}).get("document")
    if not doc or not os.path.exists(os.path.join(folder, doc)):
        return {}, None
    with open(os.path.join(folder, doc)) as handle:
        return json.load(handle).get("plates") or {}, world["box"]


def read_water(folder):
    """{room: river?} of water.json's rooms (a river reach's room is True), {} without the file."""
    path = os.path.join(folder, "water.json")
    if not os.path.exists(path):
        return {}
    with open(path) as handle:
        doc = json.load(handle)
    return {str(rid): doc["reaches"][reach - 1].get("kind") == "river" for rid, reach in (doc.get("rooms") or {}).items()}


def read_wet(folder, fine):
    """Bool of the fine grid: the points under the water's sheet (bake/planes/walked_surface.py water_surface()), or None without water files."""
    from bake.planes.walked_surface import water_surface
    from bake.shared.world_io import as_folder
    try:
        f = fine.astype(np.float32)
        return water_surface(as_folder(folder), f) > f + 0.05
    except (FileNotFoundError, KeyError):
        return None


def read_cuts(folder):
    """cuts.bin of a world folder (rows x cols uint8, the fine grid's shape: bake/shared/world_io.py read_raster()), or None when it has none."""
    from bake.shared.world_io import read_raster
    with open(os.path.join(folder, "world.json")) as handle:
        spec = (json.load(handle).get("surface") or {}).get("cuts")
    if not spec or not os.path.exists(os.path.join(folder, spec["file"])):
        return None
    return read_raster(folder, spec)


def summary(rows):
    """The census's counts: sides, points, those on a way (joined), by how far over."""
    way = [r for r in rows if r["joined"]]
    bands = collections.Counter(">16" if r["over"] > 16 else ">8" if r["over"] > 8 else ">4" if r["over"] > 4 else "<=4" for r in rows)
    return {"sides": len(rows), "points": sum(r["points"] for r in rows), "joined": len(way), "joined_points": sum(r["points"] for r in way),
            "portal": sum(1 for r in rows if r["portal"]), "bands": dict(sorted(bands.items()))}
