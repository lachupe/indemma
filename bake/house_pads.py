"""FIX.668: a house model's pad is the land levelled under it, in the land's own surface (the user, 2026-11-26).

The user: "the special object solution of flat socket does not quite work. The models are very often smaller then the socket, so this green
usually square thing replaces terrain underneeth the room. The idea was that the terrain is changed, there is a flat surface, but the
surface is actually the same as it otherwise would be in this area - may be grass, may be city terrain, may be something else." And: "this
green platform sometimes lands on a hill and the hill is then sometimes SMALLER then the green platform. so it hangs in the air, tears the
terrain and in general misbehaves" (west of 692).

The rule, one place for it:
  - a room of the world's land a hand stands a building model over (its `house_model`, MapLayout.house_floor(), handed by
    bake/steps/bake_facts.gd as settle `house_floors`) changes the land's HEIGHT only: its plate becomes a flat pad at the room's floor
    (a "socket" plate, held flat by the planes as a gem's bed: planes_faces.classify(), tools/room_planes.py), and the surface eases the
    land round its rim as round any plate. Nothing of the house's own is drawn under the model (MapRoof: no turf apron, no floor plate);
  - a house is the edge table's house record (edges.json.gz `houses`, fact house.front: its rooms, model and front, the window's own; FIX.934
    slice 3 deleted the pads' own grouping and front ranking);
  - the pad follows the model's DRAWN footprint (footprint(): MapRoof.build_turf_model()'s fit, the rooms' union grown by WALL_OUT and the
    model scaled alike every way to cover it, no taller than HOUSE_TALLEST, its front to the record's front) and MARGIN round it,
    corners rounded (socket_bed.socket_sd()), never the room's square: a small model on a big cell levels a model-sized pad, and on a small
    hill the levelled land is no wider than the model and its margin, the hill's slopes eased down from it (no plate can hang off it: the
    land is the only ground there);
  - in a miniature standing on the land (FIX.703, FIX.689: MapLayout.house_floor() is the one rule for every house model) the miniature's
    terrace is the levelled land already (surface_plates.miniature_terraces()): lay() keeps it and only the surface changes;
  - its SURFACE is the land's round it (land_terrain(): the terrain most of its compass ways lead to, a town's street (CITY) or the land
    (FIELD, FOREST ...), never the INDOORS floor's paving), laid by the paint as any room of that terrain.
"""
from __future__ import annotations

import math

from bake import side_small, socket_bed

from bake.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home)
MARGIN = 1.0            # units: the level land round the model's drawn footprint, each side, before the slope eases away
LAND = ("FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS")
SIDES = ("north", "east", "south", "west")


def land_terrain(room_id, rooms):
    """The terrain a house room's floor is laid as (the land round it): the most of its compass ways' rooms' terrains among a town's street
    (CITY) and the land (LAND), the land on a tie; a road counts as neither (it is drawn as its way); FIELD where none says."""
    counts = {}
    for direction, targets, _flags in rooms[room_id]["exits"]:
        if direction not in SIDES:
            continue
        for t in targets:
            terrain = (rooms.get(t) or {}).get("terrain")
            if terrain in LAND or terrain == "CITY":
                counts[terrain] = counts.get(terrain, 0) + 1
    land = max(LAND, key=lambda t: counts.get(t, 0))
    if counts.get("CITY", 0) > counts.get(land, 0):
        return "CITY"
    return land if counts.get(land, 0) else "FIELD"


def footprint(rects, size, sides=()):
    """The model's drawn footprint over rooms `rects` [(west, south, east, north) cells]: (centre x, centre y) in cells and (half east, half
    north) in units, as MapRoof.build_turf_model() stands it (the rooms' union grown by WALL_OUT; scaled alike every way to cover it, no
    taller than HOUSE_TALLEST; its front, +Z of the file, to the way out: `sides`, the house record's front). Where no front is known (a
    house no way leads out of on a side), the box holds both turns."""
    w = min(r[0] for r in rects) * CELL - side_small.WALL_OUT
    s = min(r[1] for r in rects) * CELL - side_small.WALL_OUT
    e = max(r[2] for r in rects) * CELL + side_small.WALL_OUT
    n = max(r[3] for r in rects) * CELL + side_small.WALL_OUT
    sx, sy, sz = size
    tallest = side_small.HOUSE_TALLEST / sy if sy > 0 else math.inf
    hx = hy = 0.0
    for side in (sides or ("north", "east")):
        facing_ns = side in ("north", "south")
        across, deep = ((e - w), (n - s)) if facing_ns else ((n - s), (e - w))
        scale = min(max(across / sx, deep / sz), tallest)
        ex, ey = (sx * scale, sz * scale) if facing_ns else (sz * scale, sx * scale)
        hx, hy = max(hx, ex / 2.0), max(hy, ey / 2.0)
    return ((w + e) / 2.0 / CELL, (s + n) / 2.0 / CELL), (hx, hy)


def rect_cells(room):
    """A surface room's rectangle (west, south, east, north) in cells (its `rect` is (west, south, width, height))."""
    w, s, ww, hh = room["rect"]
    return (w, s, w + ww, s + hh)


def lay(rooms, plate_by_id, houses, floors, size_of=side_small.model_size):
    """Lays each house's pad into its rooms' plates (in place) and returns a row per house for surface.json `house_pads`: {rooms, model,
    centre, half, levels, laid, why}. `rooms` the surface's rooms, `plate_by_id` their plates, `floors` the rooms on the land a hand
    stands a building model over (settle `house_floors`, MapLayout.house_floor(): a room's `house_model`), `houses` the edge table's house records
    (edges.json.gz `houses`, EdgeTable.house_records(): fact house.front, the one grouping of a house's rooms, its model and the way out its
    front faces). A house is padded over its rooms among `floors`; a model the game never stands has no record and no pad. A
    house whose model cannot be measured, or whose rooms have no plate, keeps its plates (`laid` false, `why`)."""
    out = []
    for house in houses or ():
        members = [str(i) for i in house["rooms"] if str(i) in floors and str(i) in rooms]
        if not members:
            continue
        path = house["model"]
        row = {"rooms": members, "model": path, "laid": False}
        out.append(row)
        size = size_of(path)
        if not size or size[0] <= 0 or size[2] <= 0:
            row["why"] = "the model's size is unknown"
            continue
        if any(plate_by_id.get(i, {}).get("kind") == "built" for i in members):
            # a miniature's house (FIX.703, FIX.689): its terrace (miniature_terraces()) is the land levelled flat under the whole
            # miniature already, in the land's own surface (surface_io: the house's terrain is land_terrain()); a pad would cut it
            row["why"] = "a miniature's terrace: flat already"
            continue
        plated = [i for i in members if i in plate_by_id and plate_by_id[i].get("kind") not in ("bridge", "socket")]
        if not plated:
            row["why"] = "none of its rooms has a plate of its own"
            continue
        front = (house.get("front") or {}).get("dir")
        (cx, cy), (hx, hy) = footprint([rect_cells(rooms[i]) for i in members], size, (front,) if front else ())
        half = (round(hx + MARGIN, 3), round(hy + MARGIN, 3))
        for i in plated:
            p = plate_by_id[i]
            p.update(kind="socket", tilt=(0.0, 0.0), half=half, turn=0.0, socket="house:" + members[0],
                     off=((cx - rooms[i]["cx"]) * CELL, (cy - rooms[i]["cy"]) * CELL))
            p.pop("notches", None)
            p["reach"] = max(p["reach"], socket_bed.socket_reach(p))
        row.update(centre=[round(cx, 3), round(cy, 3)], half=list(half), levels={i: round(float(plate_by_id[i]["f"]), 3) for i in plated},
                   laid=True)
    return out
