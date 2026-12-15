#!/usr/bin/env python3
"""FEAT.197 step 1: the open ends of the mapped rivers, each with the nearest ME-GIS line of the same river in the bake's warped frame.

    python3 tools/river_ends.py --world=BAKE_DIR --map=MAP.xml --arda=DIR [--rivers=Lhun,Anduin,...] [--json=OUT]

An end is a closed side (BAKE_DIR/water.json `closed_sides`) of a room of water on level 0 under the open sky, in a reach that is not the sea, whose
name holds a river word of data/world/bake.json `rivers` and which has a room of water along the opposite side and no room of any kind across the side (the river's last row; `wide` where water lies along its flank too). For each:
the cell it leaves by, the nearest ME-GIS line of that river (cell, km, and the cells away) in the warp the bake fits, and the far end 10 cells out
along it. Reads only; the warp is the Arda cache's (the bake's own)."""
from __future__ import annotations

import argparse
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [HERE, ROOT]

SIDE_VECTOR = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
SEA_WORDS = re.compile(r"\b(gulf|bay|sea|harbou?rs?|coast|shore|beach|firth|estuary|delta)\b", re.I)
## A course's far end lies this near (cells) the ME-GIS line: a cell centre is at most about this far from a line passing through its cell.
ON_LINE = 0.75
## A course crosses no land standing more than this over its river's level (units): higher is a ridge or a mountain flank, not low ground.
RISE_MOST = 12.0
## A course's step onto a cell straight across a closed side of a room of water costs this much more (cells): it takes that side's bank away (R6), so it goes there only when no other way out.
SHY_COST = 6.0
## A water room named for no river (a tributary, a stream): the river of the nearest ME-GIS line within this many km of its end.
NEAR_LINE_KM = 12.0
## ... and when that line stands farther than this (cells) from the end, the stream has no ME-GIS line of its own.
NO_LINE_CELLS = 4.0
GENERIC = r"\b(?:tributary|tributaries|stream|streams|brook|creek|rivulet|beck|branch|fork|river|rapids)\b"
## A side faces the way the river runs out when it lies within this cosine of the direction from the river's other rooms (within 4 cells) to the end room: a bend still counts.
FACES = 0.45
CELL_KM = (1.83, 1.4)       # one cell is about this far east, north (km)


def cell_at_km(grid, target, near, span=14.0, step=0.25):
    """The cell whose warped place is closest to `target` (km), searched about `near` (cells): the warp's inverse, to a quarter cell."""
    best, n = None, int(span / step)
    for j in range(-n, n + 1):
        for i in range(-n, n + 1):
            x, y = near[0] + i * step, near[1] + j * step
            u, v = grid(x, y)
            d = (u - target[0]) ** 2 + (v - target[1]) ** 2
            if best is None or d < best[0]:
                best = (d, x, y)
    return best[1], best[2]


def follow(parts, grid, start, out_vec, length=10.0, every=1.5):
    """The ME-GIS river past a river's end, as a course in cells: from the vertex of `parts` (lines in km) nearest `start` (cell), along the
    line the way that leaves by `out_vec` (the side's direction), `length` cells long, a point about every `every` cells."""
    u, v = grid(*start)
    best = min(((math.hypot(x - u, y - v), n, k) for n, part in enumerate(parts) for k, (x, y) in enumerate(part)), default=None)
    if best is None:
        return []
    _, n, k = best
    part = parts[n]
    ox, oy = out_vec[0] * CELL_KM[0], out_vec[1] * CELL_KM[1]
    runs = []
    for step in (1, -1):
        walk, total, i = [], 0.0, k
        while 0 <= i + step < len(part) and total < length:
            (x0, y0), (x1, y1) = part[i], part[i + step]
            total += math.hypot((x1 - x0) / CELL_KM[0], (y1 - y0) / CELL_KM[1])
            walk.append((x1, y1, total))
            i += step
        probe = next((w for w in walk if w[2] >= 3.0), walk[-1] if walk else None)
        score = 0.0 if probe is None else ((probe[0] - part[k][0]) * ox + (probe[1] - part[k][1]) * oy)
        runs.append((score, walk))
    walk = max(runs, key=lambda r: r[0])[1]
    course, last, mark = [list(start)], start, 0.0
    for x, y, total in walk:
        if total - mark >= every or (x, y, total) == walk[-1]:
            last = cell_at_km(grid, (x, y), last, span=3.0, step=0.125)
            course.append([round(last[0], 2), round(last[1], 2)])
            mark = total
    return course


def clear_of_rooms(course, occupied, own):
    """`course` (cells) cut where it enters the cell of a room of level 0 (`occupied`: their cells; `own`: the end room's): a course is water with no walkable room in it,
    never through a streambed, a tunnel or a hall. Returns (the course up to there, its length in cells)."""
    out, length = [course[0]], 0.0
    for a, b in zip(course, course[1:]):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 0.25))
        for k in range(1, n + 1):
            x, y = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
            cell = (int(math.floor(x + 0.5)), int(math.floor(y + 0.5)))
            if cell in occupied and cell != own and math.hypot(x - own[0], y - own[1]) > 1.2:
                return out + [[round(x - (b[0] - a[0]) / n, 2), round(y - (b[1] - a[1]) / n, 2)]] if k > 1 else out, round(length, 1)
            length += math.hypot(b[0] - a[0], b[1] - a[1]) / n
        out.append(list(b))
    return out, round(length, 1)


def route(line, occupied, start, side, length=10.0, shy=frozenset()):
    """A course of free cells (no room of level 0 in them) from the cell across `side` of the end room at `start`, as near the ME-GIS `line` (cells, from follow())
    as the free cells allow, about `length` cells long: Dijkstra on the cell centres (a step is its length plus twice the cell's distance off the line; a diagonal
    step only between two free cells), to the free cell nearest the line's point `length` cells out. [] when no cell across is free."""
    import heapq
    dx, dy = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}[side]
    first = (start[0] + dx, start[1] + dy)
    if first in occupied or len(line) < 2:
        return []
    samples = []
    for a, b in zip(line, line[1:]):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 0.25))
        samples += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]
    samples.append(tuple(line[-1]))
    off = lambda c: min(math.hypot(c[0] - x, c[1] - y) for x, y in samples)       # noqa: E731
    goal = samples[-1]
    need = min(length - 0.5, max(math.hypot(x - start[0], y - start[1]) for x, y in samples) - 1.0)      # (a line that bends back stands less than `length` out)
    key = lambda c: (0 if off(c) <= ON_LINE else 1, math.hypot(c[0] - goal[0], c[1] - goal[1]))     # noqa: E731  (on the line first, then nearest the line's far end)
    best, dist, back, queue, seen = None, {first: 0.0}, {}, [(0.0, first)], set()
    while queue:
        d, c = heapq.heappop(queue)
        if c in seen:
            continue
        seen.add(c)
        run = math.hypot(c[0] - start[0], c[1] - start[1])
        if run >= need and (best is None or key(c) < key(best)):
            best = c
        if run >= length + 1.5:
            continue
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                n = (c[0] + a, c[1] + b)
                if (a, b) == (0, 0) or n in occupied or (a and b and ((c[0] + a, c[1]) in occupied or (c[0], c[1] + b) in occupied)):
                    continue
                nd = d + math.hypot(a, b) * (1.0 + 2.0 * off(n)) + (SHY_COST if n in shy and math.hypot(n[0] - start[0], n[1] - start[1]) > 1.1 else 0.0)
                if nd < dist.get(n, 1e18):
                    dist[n], back[n] = nd, c
                    heapq.heappush(queue, (nd, n))
    if best is None:
        return []
    path = [best]
    while path[-1] in back:
        path.append(back[path[-1]])
    path = path[::-1]
    out = [path[0]]
    for i in range(1, len(path) - 1):               # drop the points on a straight run
        if (path[i][0] - path[i - 1][0], path[i][1] - path[i - 1][1]) != (path[i + 1][0] - path[i][0], path[i + 1][1] - path[i][1]):
            out.append(path[i])
    out.append(path[-1])
    return [[start[0] + 0.5 * dx, start[1] + 0.5 * dy]] + [[float(x), float(y)] for x, y in out]


def frame(map_path, arda):
    """(recipe, rooms, warp grid, ME-GIS folder): the bake's own frame (the map's rooms placed as the bake places them, the Arda cache's warp)."""
    from bake import world_bake as wb
    from bake.land import arda_cache
    with open(os.path.join(ROOT, "data/world/bake.json")) as handle:
        recipe = json.load(handle)
    rooms = wb.read_map(map_path)
    spaces, positions, rects = wb.client_spaces(map_path, None, rooms, wb.FOUND_PATH, False, {})
    wb.apply_positions(rooms, positions)
    wb.apply_rects(rooms, rects)
    cells = wb.mmapper_cells(rooms)
    fitted = wb.with_stand_cells(wb.with_summit_cells(recipe, wb.read_hand_summits(), wb.horns.read_hand_horns()), cells, spaces)
    gis = os.path.join(arda, recipe["sources"]["gis"]["path"])
    prepared, _ = arda_cache.prepared(cells, fitted, os.path.join(arda, recipe["sources"]["dem"]["path"]), gis, margin=24)
    return recipe, rooms, prepared["grid"], gis


def check_courses(map_path, arda, world):
    """The closing check: every river-end course (rivers_hand.json, author FEAT.197) has its far end (the end farther from the river's mapped rooms) within
    ON_LINE cells of the ME-GIS line of its river, in the bake's frame. Returns [(id, far end, cells off the line)] of the courses that fall short."""
    from bake.land import warp
    recipe, rooms, grid, gis = frame(map_path, arda)
    with open(os.path.join(world, "water.json")) as handle:
        doc = json.load(handle)
    from bake.inputs import hand_layers
    courses = [c for c in hand_layers.read("rivers").get("courses", []) if "FEAT.197" in c.get("author", "") and "draws no line of its own" not in c.get("reason", "")]
    wet = [(rooms[r]["x"], rooms[r]["y"]) for r in doc["rooms"] if r in rooms]
    out = []
    for c in courses:
        ends = [tuple(c["points"][0]), tuple(c["points"][-1])]
        far = max(ends, key=lambda e: min(math.hypot(e[0] - x, e[1] - y) for x, y in wet))
        word = next((w for w in recipe["rivers"] if not w.startswith("_") and re.search(r"\b" + w + r"\b", c["reason"], re.I)), None)
        lines = warp.named_lines(gis, "Rivers", recipe["rivers"][word]) if word else None
        if lines is None:                               # a river the recipe has no word for (the Entwash, the Limlight): the nearest ME-GIS line of any name
            lines = warp.Lines([part for row, shape in warp.layer(gis, "Rivers") for part in shape])
        if lines is None:
            out.append((c["id"], far, None))
            continue
        d, qx, qy = lines.nearest(*grid(*far), reach=6)
        if d is None:
            out.append((c["id"], far, None))
            continue
        lx, ly = cell_at_km(grid, (qx, qy), far, span=4.0)
        off = round(math.hypot(lx - far[0], ly - far[1]), 2)
        if off > ON_LINE:
            out.append((c["id"], far, off))
    return out


def rise_of(course, land, box, level):
    """How far the land along `course` (cells) stands over the water level `level` at its highest, sampled every half cell (land: the bake's fine grid): a course through a ridge is
    a gorge, not low ground (a trench of 7 units broke R2 at the Brandywine's 3058)."""
    from bake.shared.grid import FINE
    best = 0.0
    for a, b in zip(course, course[1:]):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 0.5))
        for k in range(n + 1):
            x, y = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
            i, j = int((x - box["west"] + 0.5) * FINE), int((box["north"] + 0.5 - y) * FINE)
            if 0 <= j < land.shape[0] and 0 <= i < land.shape[1]:
                best = max(best, float(land[j, i]) - level)
    return round(best, 1)


def listing(world, map_path, arda, only=None):
    from bake.land import warp
    from bake.shared.world_io import WorldFolder
    folder = WorldFolder(world)
    recipe, rooms, grid, gis = frame(map_path, arda)
    with open(os.path.join(world, "water.json")) as handle:
        doc = json.load(handle)
    words = {w: p for w, p in recipe["rivers"].items() if not w.startswith("_") and (not only or w in only)}
    lines = {w: warp.named_lines(gis, "Rivers", p) for w, p in words.items()}
    parts = {w: [[(x / 1000.0, y / 1000.0) for x, y in part] for row, shape in warp.layer(gis, "Rivers") for part in shape
                 if (row.get("NAME") or "").startswith(p)] for w, p in words.items()}
    named_words = dict(words)
    pattern = re.compile("(" + "|".join(words) + "|" + GENERIC + ")", re.I)         # a river word, or a stream's own (a room named "Tributary" has no river word)
    # every other ME-GIS river by its own name, for the streams the recipe names no word for (the lines a nameless water room may follow)
    by_name = {}
    for row, shape in warp.layer(gis, "Rivers"):
        nm = (row.get("NAME") or "").strip()
        if nm and not any(nm.startswith(p) for p in named_words.values()):
            by_name.setdefault(nm, []).extend(shape)
    for nm, shape in by_name.items():
        words[nm] = nm
        lines[nm] = warp.Lines(shape)
        parts[nm] = [[(x / 1000.0, y / 1000.0) for x, y in part] for part in shape]
    reaches = {str(r["id"]): r for r in doc["reaches"]}
    at = {}
    for rid, r in rooms.items():
        if r["z"] == 0:
            at.setdefault((r["x"], r["y"]), []).append(rid)
    wet = {rid for rid, k in doc["rooms"].items() if 0 < int(k) <= len(doc["reaches"])}
    # the cells a course keeps off: the cell straight across a closed side of a room of water (a course there takes the bank of that side away, R6)
    shy = {(rooms[str(i)]["x"] + SIDE_VECTOR[d][0], rooms[str(i)]["y"] + SIDE_VECTOR[d][1]) for i, d in doc["closed_sides"] if str(i) in rooms}
    # a river reach that is the sea's (level 0: the Lhun's last rooms) has no closed sides (closed_sides() leaves the sea its own rule): its sides
    # without an exit are the candidates there, a gulf's and a coast's rooms left out by name
    sea_sides = [(rid, d) for rid in wet if rooms.get(rid) and reaches.get(str(doc["rooms"][rid]), {}).get("sea")
                 and pattern.search(rooms[rid]["name"]) and not SEA_WORDS.search(rooms[rid]["name"])
                 for d in SIDE_VECTOR if not any(e[0] == d for e in rooms[rid]["exits"])]
    # a side whose only exit leads into the room itself (MUME's "the current carries you nowhere": a river's last room) is no way out, though closed_sides() counts it one
    self_exit = [(rid, d) for rid in wet if rooms.get(rid) and pattern.search(rooms[rid]["name"]) for d in SIDE_VECTOR
                 if any(e[0] == d for e in rooms[rid]["exits"]) and all(set(map(str, e[1])) <= {rid} for e in rooms[rid]["exits"] if e[0] == d)]
    out = []
    for rid, side in list(doc["closed_sides"]) + sea_sides + self_exit:
        rid = str(rid)
        room = rooms.get(rid)
        match = pattern.search(room["name"]) if room else None
        reach = reaches.get(str(doc["rooms"].get(rid)))
        if not match or room["z"] != 0 or reach is None or (reach.get("sea") and (rid, side) not in sea_sides):
            continue
        dx, dy = SIDE_VECTOR[side]
        if not any(o in wet for i in (-1, 0, 1) for j in (-1, 0, 1) for o in at.get((room["x"] + i, room["y"] + j), ()) if o != rid):
            continue                                    # no water beside it at all: a pool, not a river running out (a bend: the water comes in from the side)
        ahead = [o for o in at.get((room["x"] + dx, room["y"] + dy), ())]
        if ahead:
            continue                                    # a room across the side (water or land, the bank's rooms too): not open sky, water_ends.open_river_end() keeps the wall
        mates = [rooms[o] for (cx, cy), ids in at.items() if abs(cx - room["x"]) <= 4 and abs(cy - room["y"]) <= 4 for o in ids
                 if o != rid and o in wet and pattern.search(rooms[o]["name"])]
        if not mates:
            continue
        ax, ay = room["x"] - sum(m["x"] for m in mates) / len(mates), room["y"] - sum(m["y"] for m in mates) / len(mates)
        if math.hypot(ax, ay) < 0.5 or (ax * dx + ay * dy) / math.hypot(ax, ay) < FACES:
            continue                                    # the side does not face the way the river runs out: a bank
        perp = [o for k in (-1, 1) for o in at.get((room["x"] + k * abs(dy), room["y"] + k * abs(dx)), ()) if o in wet]
        start = (room["x"] + 0.5 * dx, room["y"] + 0.5 * dy)
        u, v = grid(*start)
        named = re.search("(" + "|".join(named_words) + ")", room["name"], re.I)
        word = next((w for w in named_words if w.lower() == named.group(1).lower()), None) if named else None
        if word is None:                                # no river word in the name: the river is the nearest ME-GIS line (of the named ones) within NEAR_LINE_KM
            near = sorted((l.nearest(u, v, reach=6)[0], w) for w, l in lines.items() if l and l.nearest(u, v, reach=6)[0] is not None)
            if not near or near[0][0] > NEAR_LINE_KM:
                continue
            word = near[0][1]
        d, qx, qy = lines[word].nearest(u, v, reach=6) if lines[word] else (None, None, None)
        row = {"room": rid, "name": room["name"], "side": side, "word": word, "reach": reach["id"], "end_cell": [room["x"], room["y"]],
               "start": list(start), "wide": bool(perp), "sea": bool(reach.get("sea")), "line_km": None if d is None else round(d, 2), "gis": words[word]}
        if d is not None:
            lx, ly = cell_at_km(grid, (qx, qy), start)
            row.update(line_cell=[lx, ly], cells_away=round(math.hypot(lx - start[0], ly - start[1]), 1))
            row["course"] = follow(parts[word], grid, start, (dx, dy))
            if (named is None and row["cells_away"] > NO_LINE_CELLS) or len(row["course"]) < 3:
                # a stream the ME-GIS map does not draw (the nearest line is the river it runs into, far off), or a line that stops where the river's rooms do
                # (follow() found nothing past the end): the course runs straight on the way it leaves
                row.update(no_line=True, course=[list(start)] + [[start[0] + dx * k, start[1] + dy * k] for k in (4.0, 10.0)])
            row["line_course"] = row["course"]
            row["course"] = route(row["line_course"], set(at), (room["x"], room["y"]), side, shy=shy)
            row["rise"] = rise_of(row["course"], folder.fine, folder.box, float(reach["level"]))     # (over the end's reach level: at most RISE_MOST for a course: a river's bank and its valley's side stand up to about 9 over it, a mountain flank (the Sirannon's 82 and 137, the Bruinen's 16 and 22) does not)
            row["clear_cells"] = round(sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(row["course"], row["course"][1:])), 1)
            # a course that runs back along the river's own mapped rooms leaves nothing: not an end
            back = [c for c in row["course"][2:] if any(math.hypot(c[0] - rooms[o]["x"], c[1] - rooms[o]["y"]) < 1.2 for o in wet if o != rid
                                                         and doc["rooms"].get(o) == doc["rooms"].get(rid))]
            if back:
                continue
        out.append(row)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--world", required=True)
    ap.add_argument("--map", required=True)
    ap.add_argument("--arda", required=True)
    ap.add_argument("--rivers", default="")
    ap.add_argument("--json")
    ap.add_argument("--check", action="store_true", help="the closing check on rivers_hand.json's FEAT.197 courses (exit 1 when a far end is off its line)")
    args = ap.parse_args()
    if args.check:
        short = check_courses(args.map, args.arda, args.world)
        for cid, far, off in short:
            print("FAIL %s: far end %s is %s cells off its ME-GIS line (at most %g; None: no line found)" % (cid, far, off, ON_LINE))
        print("every course's far end lies on its river's line" if not short else "%d course(s) fall short" % len(short))
        sys.exit(1 if short else 0)
    rows = listing(args.world, args.map, args.arda, set(filter(None, args.rivers.split(","))) or None)
    for r in sorted(rows, key=lambda r: (r["word"], r["room"])):
        print("%-12s %-6s %-6s %-26s %s end %s  line %s km, %s cells away at %s, course (%s cells clear) %s" % (
            r["word"], r["room"], r["side"], r["name"][:26], "W" if r["wide"] else "-", r["end_cell"], r["line_km"], r.get("cells_away"), r.get("line_cell"), r.get("clear_cells"), r.get("course")))
    if args.json:
        with open(args.json, "w") as handle:
            json.dump(rows, handle, indent=1)


if __name__ == "__main__":
    main()
