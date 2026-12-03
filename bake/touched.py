#!/usr/bin/env python3
"""The area a hand height edit touches, and the surface and planes tiles that must be solved again (FEAT.163 step 3).

    python3 bake/touched.py OLD_DIR NEW_DIR [--margin=32] [--json]

From two heights.json (the kept bake and the new room-heights solve): the rooms whose floor moved by 1 mm or more (and the rooms
`extra` names, e.g. those of a changed statement), every water reach holding one of them (whole: a level carries along the reach), each
as a rectangle in fine points grown by `margin` cells (the study, influence.py: floors move within 6 cells at 1 mm, the land within 25,
so 32 gives margin). Rectangles are (i0, i1, j0, j1), columns and rows of the fine grid, inclusive, y down.

`surface_tiles()` names the surface tiles (ty, tx) whose window meets a rectangle; `planes_tiles()` the planes tiles (cell rects as
planes_faces_stage.tiles_of() makes them) that do. Pure functions of the two files: no bake state.

FEAT.223 J5, one more kind of touched area:
  `moved_planes()` / `plane_rects()`: the rooms whose room plane (room_planes.solve's {id: (h, gx, gy)}) differs from the kept one by 1e-4 or
  more are touched too, so a planes tile under a moved plane is solved again, never replayed (bake/planes_keep.py adds them to touched.json).
"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.grid import FINE  # noqa: E402  (fine points a cell)
MARGIN_CELLS = 32
PLANE_TOLERANCE = 1e-4                  # a room plane (h, gx, gy) that moved by this much or more
TOLERANCE = 0.001                       # a floor change under 1 mm is the solve's 1e-4 noise everywhere


def _read(folder, name):
    with open(os.path.join(folder, name)) as handle:
        return json.load(handle)


def changed_rooms(old, new, tolerance=TOLERANCE):
    """Rooms (ids) whose floor differs by at least `tolerance` between two heights.json documents, a room only one has included."""
    a, b = old["rooms"], new["rooms"]
    out = set()
    for room in set(a) | set(b):
        if room not in a or room not in b or abs(a[room]["floor"] - b[room]["floor"]) >= tolerance:
            out.add(room)
    return out


def room_rects(doc, rooms):
    """{room: (i0, i1, j0, j1)} the fine-point cores of the rooms `doc` (heights.json) has a core for."""
    out = {}
    for room in rooms:
        core = doc["rooms"].get(room, {}).get("core")
        if core:
            out[room] = tuple(core)
    return out


def reach_rects(water, rooms):
    """The fine-point bboxes (i0, i1, j0, j1) of every water reach (water.json) that holds one of `rooms`, whole; a reach with no area (an empty
    bbox: its rooms all moved into a space) adds none."""
    out = []
    for reach in water.get("reaches", []):
        bbox = reach.get("bbox") or ()
        if len(bbox) == 4 and rooms & set(reach.get("rooms", [])):
            x0, y0, x1, y1 = bbox
            out.append((x0, x1, y0, y1))
    return out


def grow(rect, cells):
    i0, i1, j0, j1 = rect
    d = cells * FINE
    return (i0 - d, i1 + d, j0 - d, j1 + d)


def touched_rects(old, new, water=None, extra=(), margin=MARGIN_CELLS, tolerance=TOLERANCE):
    """(rooms, rects): the changed rooms and the rectangles of the touched area (rooms and whole water reaches, each grown by `margin`)."""
    rooms = changed_rooms(old, new, tolerance) | set(extra)
    cores = room_rects(new, rooms)
    cores.update({r: c for r, c in room_rects(old, rooms).items() if r not in cores})
    rects = list(cores.values())
    if water:
        rects += reach_rects(water, rooms)
    return rooms, [grow(r, margin) for r in rects]


def points_of(cells, box):
    """A rectangle of map cells [x0, y0, x1, y1] (bake/reach.py's, x east, y up, inclusive) as fine points (i0, i1, j0, j1): cells_of()'s inverse."""
    x0, y0, x1, y1 = (int(v) for v in cells)
    return ((x0 - box["west"]) * FINE, (x1 - box["west"] + 1) * FINE - 1, (box["north"] - y1) * FINE, (box["north"] - y0 + 1) * FINE - 1)


def reach_extra(reach_file, box, margin=MARGIN_CELLS):
    """(rooms, rects) a layout edit reaches (bake-speed 4a: bake/reach.py's bounded answer, written by release.sh): its rooms join the changed
    rooms of touched_rects() (their cores and whole water reaches), its cell rectangles are grown by `margin` like a room's core."""
    if not reach_file:
        return set(), []
    with open(reach_file) as handle:
        doc = json.load(handle)
    return {str(r) for r in doc.get("rooms") or ()}, [grow(points_of(r, box), margin) for r in doc.get("rects") or ()]


def _meets(a, b):
    return a[0] <= b[1] and b[0] <= a[1] and a[2] <= b[3] and b[2] <= a[3]


def surface_tiles(rects, rows, columns, tile_cells=None, overlap_cells=None):
    """{(ty, tx)}: the surface tiles whose window (core plus overlap, clipped to the grid) meets a rectangle.
    rows, columns: the fine grid's size. Window as surface_window.window_of()."""
    if tile_cells is None or overlap_cells is None:
        from bake.surface_recipe import OVERLAP_CELLS, TILE_CELLS
        tile_cells, overlap_cells = TILE_CELLS, OVERLAP_CELLS
    core, over = tile_cells * FINE, overlap_cells * FINE
    out = set()
    for ty in range(-(-rows // core)):
        for tx in range(-(-columns // core)):
            y0, y1 = max(ty * core - over, 0), min((ty + 1) * core + over, rows)
            x0, x1 = max(tx * core - over, 0), min((tx + 1) * core + over, columns)
            if any(_meets((x0, x1 - 1, y0, y1 - 1), r) for r in rects):
                out.add((ty, tx))
    return out


def cells_of(rect, box):
    """A fine-point rectangle as map cells (x0, x1, y0, y1), x east, y up, inclusive."""
    i0, i1, j0, j1 = rect
    return (box["west"] + i0 // FINE, box["west"] + i1 // FINE, box["north"] - j1 // FINE, box["north"] - j0 // FINE)


def planes_tiles(rects, tiles, box):
    """The indexes into `tiles` ([(x0, x1, y0, y1) cells inclusive, ...], planes_faces_stage.tiles_of()'s cells) that meet a rectangle."""
    cells = [cells_of(r, box) for r in rects]
    out = []
    for k, (x0, x1, y0, y1) in enumerate(tiles):
        if any(x0 <= c[1] and c[0] <= x1 and y0 <= c[3] and c[2] <= y1 for c in cells):
            out.append(k)
    return out


def moved_planes(old, new, tolerance=PLANE_TOLERANCE):
    """Rooms (ids) whose plane {id: (h, gx, gy)} differs by at least `tolerance` in h, gx or gy between the kept solve and this one;
    a room only one has counts as moved."""
    out = set()
    for room in set(old) | set(new):
        a, b = old.get(room), new.get(room)
        if a is None or b is None or any(abs(float(x) - float(y)) >= tolerance for x, y in zip(a, b)):
            out.add(room)
    return out


def plane_rects(rooms, cores, margin=MARGIN_CELLS):
    """(rects, missing): the cores ({room: (i0, i1, j0, j1)}) of the `rooms`, grown by `margin`, and the rooms no core is known for
    (the caller then replays nothing: it cannot tell which tiles they touch)."""
    have = [r for r in sorted(rooms) if cores.get(r)]
    return [grow(tuple(cores[r]), margin) for r in have], sorted(r for r in rooms if not cores.get(r))


def plan(old_dir, new_dir, margin=MARGIN_CELLS):
    """The touched area between two bake folders (the new one needs heights.json; world.json and water.json come from the old):
    {rooms, rects, surface_tiles, grid: (rows, columns), box}."""
    old, new = _read(old_dir, "heights.json"), _read(new_dir, "heights.json")
    water = _read(old_dir, "water.json") if os.path.exists(os.path.join(old_dir, "water.json")) else None
    box = _read(old_dir, "world.json")["box"]
    rows, columns = (box["north"] - box["south"] + 1) * FINE, (box["east"] - box["west"] + 1) * FINE
    rooms, rects = touched_rects(old, new, water, margin=margin)
    return {"rooms": sorted(rooms), "rects": rects, "surface_tiles": sorted(surface_tiles(rects, rows, columns)), "grid": [rows, columns], "box": box}


def main(argv=None):
    argv = sys.argv[1:] if argv is None else list(argv)
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("old")
    ap.add_argument("new")
    ap.add_argument("--margin", type=int, default=MARGIN_CELLS)
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    p = plan(args.old, args.new, args.margin)
    if args.json:
        print(json.dumps(p))
    else:
        print("%d rooms moved by 1 mm or more, %d rectangles, %d surface tiles of the grid" % (len(p["rooms"]), len(p["rects"]), len(p["surface_tiles"])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
