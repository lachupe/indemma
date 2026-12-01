#!/usr/bin/env python3
# ticket: MAPEDIT.1247
"""Closed sides drawn open (B5 gaps, 2026-11-28; the user on 6169 A Storage Cellar: "wall to the north with an opening and no door"): every
side with no exit (an edge of kind `closed`) whose own pieces in side_pieces.bin leave a door-wide stretch of its line with NOTHING on it (a
gap, GAP units or more at the room's scale), or put a window panel in the wall of a room under its miniature's entrance (a cellar).
Read-only, no bake: the edge table, side_pieces.bin and found.json.

Classes (one row per side, the first that fits):
  gap_unseen_way  the gap is where a way of another room crosses the line, and a room of that way is not drawn with the side's room
                  (bake/side_miniature.drawn_with(): another storey of one miniature, a house's door over its cellar's wall): the wall was
                  cut for a door the player never sees from this room. The fault of B5 step 1's cellars; the side pass's rule
                  (bake/side_small.way_unseen()) keeps it at 0.
  gap_way         the gap is where a way of a room drawn with it crosses the line (two rooms on one rectangle: the layout's, FIX.532 twin)
  gap             a gap with no way across it (the land, water, a footing the pieces could not take)
  window_below    a window panel (WINDOW_MESHES) on a side of a room below its miniature's entrance storey: a cellar's wall with windows
                  (another cause: the kit's panel choice, not the side's ways; counted, not fixed here)

    python3 tools/closed_opened_census.py [--world=DIR] [--map=MAP] [--rooms=ID,...] [--examples=N] [--json]
"""
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake import side_miniature as smi  # noqa: E402
from tools import place_walls_census as pw  # noqa: E402

GAP = pw.GAP                    # units at full size: a stretch this wide with nothing on it reads as a way through
ANY_H = 0.05                    # a piece this tall or more stands on the line (a tuft does); a kit's module always does
NEAR = 1.0                      # units: a way's middle this near the gap (along the line) crosses it
CLASSES = ("gap_unseen_way", "gap_way", "gap", "window_below")
WAYS = ("open", "opening", "drawn")     # the edge kinds that are exits across a side's line
WINDOW_MESHES = ("kit:wallkits/elven_house/wall", "kit:wallkits/elven_house_ruined/wall-window-empty")   # side_kits.WINDOW_PANELS


def faces(e):
    """[(room, dir)] of an edge's faces."""
    out = [(e["a"], e.get("dir_a"))]
    if e.get("b"):
        out.append((e["b"], e.get("dir_b") or pw.OPPOSITE.get(e.get("dir_a"))))
    return [(r, d) for r, d in out if d in pw.SIDES]


def widest_run(line, stretches, pieces, scale=1.0):
    """(width, lo, hi): the widest part of `stretches` along `line` where no piece of `pieces` [(x, y, d, h, kit)] within OFF_LINE stands
    (ANY_H tall at the room's scale, a kit's piece always)."""
    on = []
    for px, py, d, h, kit in pieces:
        u, _, v = pw.along(line, px, py)
        if v <= pw.OFF_LINE and (kit or h / scale >= ANY_H):
            on.append((u - d / 2.0, u + d / 2.0))
    best = (0.0, 0.0, 0.0)
    for lo, hi in stretches:
        n = max(1, int(round((hi - lo) / pw.STEP)))
        step, start = (hi - lo) / n, None
        for i in range(n + 1):
            u = lo + (i + 0.5) * step
            free = i < n and not any(s0 <= u <= s1 for s0, s1 in on)
            if free and start is None:
                start = u - step / 2.0
            elif not free and start is not None:
                end = u - step / 2.0
                best = max(best, (end - start, start, end))
                start = None
    return best


def candidates(rect_of, cells, rid):
    """The rects a room's side may be laid on: its row (frame, table, realised), else its map cell."""
    out = [r for r in (rect_of(rid),) if r]
    if rid in cells:
        out.append([cells[rid][0] - 0.5, cells[rid][1] - 0.5, 1.0, 1.0])
    return out


def census(table, found, head, rec, cells=None, storeys=None):
    """The rows: {room, dir, key, class, gap, why} for every closed side drawn open (CLASSES)."""
    cells = cells or {}
    rect_of, scale_of = pw.rects_of(table, found, cells), pw.scales_of(table, found)
    storeys = smi.storeys_of(table, found) if storeys is None else storeys
    own = collections.defaultdict(list)
    windows = set()
    for p in pw.located_pieces(head, rec):
        if pw.is_opening(p) or not (p.closes or p.kit):
            continue
        own[p.key].append((p.x, p.y, p.d, p.h, p.kit))
        if p.mesh.split(":m")[0] in WINDOW_MESHES and not p.mesh.endswith(":box"):
            windows.add(p.key)
    ways = collections.defaultdict(list)          # (cell x, cell y) -> [(x, y, way rooms)]: each way's middle on each face's line
    for e in table["edges"]:
        if e.get("kind") not in WAYS:
            continue
        rooms = {r for r in (e.get("a"), e.get("b")) if r}
        for rid, side in faces(e):
            for rect in candidates(rect_of, cells, rid):
                (x0, y0), (x1, y1) = pw.side_line(rect, side)
                mx, my = (x0 + x1) / 2.0, (y0 + y1) / 2.0
                ways[(int(mx // pw.CELL), int(my // pw.CELL))].append((mx, my, rooms))
    rows = []
    for e in table["edges"]:
        if e.get("kind") != "closed" or e["key"] not in own:
            continue
        pieces = own[e["key"]]
        for rid, side in faces(e):
            scale = scale_of(rid) or 1.0
            line = next((pw.side_line(r, side) for r in candidates(rect_of, cells, rid)
                         if any(pw.along(pw.side_line(r, side), x, y)[2] <= pw.OFF_LINE for x, y, *_ in pieces)), None)
            if line is None:
                continue
            other = e.get("b") if e.get("a") == rid else e.get("a")
            across = rect_of(other) if other else None
            stretches = pw.own_stretch(line, across, side, []) if across else [(0.0, pw.along(line, *line[1])[0])]
            width, lo, hi = widest_run(line, stretches, pieces, scale)
            row = {"room": rid, "dir": side, "key": e["key"], "gap": round(width, 2)}
            if width >= GAP * scale:
                (x0, y0), (x1, y1) = line
                cx, cy = (x0 + x1) / 2.0, (y0 + y1) / 2.0
                crossing = [rooms for cell in ((int(cx // pw.CELL) + i, int(cy // pw.CELL) + j) for i in (-1, 0, 1) for j in (-1, 0, 1))
                            for mx, my, rooms in ways.get(cell, ()) if rid not in rooms
                            for u, _, v in [pw.along(line, mx, my)] if v <= pw.OFF_LINE and lo - NEAR <= u <= hi + NEAR]
                unseen = [rooms for rooms in crossing if any(not smi.drawn_with(storeys, t, rid) for t in rooms)]      # side_small.way_unseen()
                cls = "gap_unseen_way" if crossing and len(unseen) == len(crossing) else "gap_way" if crossing else "gap"
                rows.append(dict(row, **{"class": cls, "why": ",".join(sorted({r for rooms in crossing for r in rooms}))}))
            elif e["key"] in windows and (storeys.get(rid) or ("", 0))[1] < 0:
                rows.append(dict(row, **{"class": "window_below", "why": "storey %d" % storeys[rid][1]}))
    return rows


def counts(rows):
    return {c: sum(1 for r in rows if r["class"] == c) for c in CLASSES}


def run(world, map_path, found_path):
    from bake import mapxml
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    with open(found_path, encoding="utf-8") as handle:
        found = json.load(handle)
    cells = {m.id: (m.x, m.y) for m in mapxml.rooms_of(map_path)} if map_path else {}
    head, rec = pw.read_pieces(os.path.join(world, "side_pieces.bin"))
    return census(table, found, head, rec, cells)


def main(argv=None):
    from bake import mapxml, paths as store_paths
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--world", default="")
    ap.add_argument("--map", default="")
    ap.add_argument("--found", default=os.path.join(store_paths.ROOT, "data", "overlays", "found.json"))
    ap.add_argument("--rooms", default="")
    ap.add_argument("--examples", type=int, default=12)
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    world = pw.world_dir(args.world)
    rows = run(world, args.map or mapxml.default_map(), args.found)
    if args.rooms:
        want = set(args.rooms.split(","))
        rows = [r for r in rows if r["room"] in want]
    if args.json:
        print(json.dumps({"counts": counts(rows), "rows": rows}, indent=1, sort_keys=True))
        return 0
    print("closed sides drawn open (%s): %s" % (world, ", ".join("%s %d" % kv for kv in counts(rows).items())))
    for c in CLASSES:
        sel = sorted((r for r in rows if r["class"] == c), key=lambda r: -r["gap"])
        if sel:
            print("\n%s: %d sides of %d rooms" % (c, len(sel), len({r["room"] for r in sel})))
            for r in sel[:args.examples]:
                print("   %(room)s %(dir)s  gap %(gap)s  %(why)s  %(key)s" % r)
    return 0


if __name__ == "__main__":
    sys.exit(main())
