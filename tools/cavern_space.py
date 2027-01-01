#!/usr/bin/env python3
"""Makes room for a cavern at its proper size (FEAT.212; the user, 2026-11-24: "how big is this cavern really? lets make it proper size,
make space on the map, move this and that out, place the cavern").

Writes a tools/place_by_hand.py spec: the cavern's room grown to W x H cells, and every room of its cave beyond it moved out by
the growth, as columns and rows put into the cave's frame. The cave is a frame of its own (its rooms never stand on the world's
grid), so nothing outside it moves. Columns and rows go in on whole storeys, all of them, so a way up or down still stands over
its room, and on the side of the cavern with fewer rooms to move. Every room keeps the direction it lies in from every other:
the cavern's neighbours still meet it, other ways only grow longer. Apply and check the spec with tools/place_by_hand.py, which
puts the layer back if a room is left lost or two rectangles clash.

    tools/cavern_space.py FRAME ROOM W H --out=tools/place_by_hand/cavern-NAME.json [--why=TEXT]
    tools/cavern_space.py FRAME ROOM[,ROOM...]:WxH ... [--side=ne|nw|se|sw] --out=...   several growths in one spec, each seeing the moves
                                                       before it; ROOM,ROOM,... a block (a hall of four) grown as one; any frame, cave or town
    tools/cavern_space.py --propose [--least=7]      the caverns whose words say vast and their room counts (bake/cave_shell)"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.cave_shell import rooms as R  # noqa: E402

EDGES = "data/world/edges.json.gz"
WHO = "the user, 2026-11-24: \"how big is this cavern really? lets make it proper size, make space on the map, move this and that out, place the cavern\""
# Size words of a room's name and words, and what they weigh (a name's count double): the cavern's proposed size follows the sum.
SIZE_WORDS = ((r"\b(enormous|immense|gigantic|colossal|titanic|vast|cavernous)\b", 3), (r"\b(huge|great|giant|massive|tremendous)\b", 2),
              (r"\b(large|wide|broad|spacious|big|high|lofty|tall)\b", 1), (r"ceiling (is )?(lost|hidden|vanish|disappear|cannot be seen|too high|beyond)", 2),
              (r"(can ?not|can't|unable to) (see|make out) (the )?(far|other|end|walls?|ceiling)", 2), (r"echo", 1))
EPS = 1e-6


def weight(name, desc):
    """The size words' weight of a room: a name's word counts double."""
    total = 0
    for pattern, w in SIZE_WORDS:
        total += 2 * w * bool(re.search(pattern, name, re.I)) + w * bool(re.search(pattern, desc, re.I))
    return total


def proposed(score):
    """The cells a cavern of that weight is drawn: 3 x 3 from 10, 2 x 2 from 7, else as it is."""
    return 3 if score >= 10 else 2 if score >= 7 else 1


def plan(place, rooms, w, h, side=None):
    """[(room, (cx, cy, storey), (width, height))] of every room the growth moves or sizes, the grown first; cells of the frame.
    `rooms` one room, or a block of one-cell rooms filling a rectangle on one storey (a hall of four): each becomes W x H, side by side,
    so the block stays a block, W and H times larger. `side` (sx, sy), each 1 or -1, forces where the columns and rows go in (east/north
    or west/south); else the side with fewer rooms. A room on another storey over the block's inside keeps its place (stairs into a
    grown block: check them)."""
    block = [rooms] if isinstance(rooms, str) else list(rooms)
    cells = [place.rooms[k] for k in block]
    if any((c.width, c.height) != (1.0, 1.0) for c in cells) or len({c.storey for c in cells}) != 1:
        raise SystemExit("%s: grow one-cell rooms of one storey" % ", ".join(block))
    bx0, by0 = min(c.west for c in cells), min(c.south for c in cells)
    bx1, by1 = max(c.west + 1 for c in cells), max(c.south + 1 for c in cells)
    n, m = round(bx1 - bx0), round(by1 - by0)
    if n * m != len(cells):
        raise SystemExit("%s do not fill a rectangle" % ", ".join(block))
    others = [o for k, o in place.rooms.items() if k not in block]
    east = sum(o.west >= bx1 - EPS for o in others)
    west = sum(o.west + o.width <= bx0 + EPS for o in others)
    north = sum(o.south >= by1 - EPS for o in others)
    south = sum(o.south + o.height <= by0 + EPS for o in others)
    sx = 1 if east <= west else -1           # the side the columns go in on
    sy = 1 if north <= south else -1
    if side is not None:
        sx, sy = side
    dx, dy = n * (w - 1), m * (h - 1)
    x0 = bx0 if sx > 0 else bx0 - dx
    y0 = by0 if sy > 0 else by0 - dy
    out = []
    for k, c in zip(block, cells):
        i, j = round(c.west - bx0), round(c.south - by0)
        out.append((k, (x0 + i * w + w / 2, y0 + j * h + h / 2, c.storey), (w, h)))
    for k, o in place.rooms.items():
        if k in block:
            continue
        mx = dx * sx if (o.west >= bx1 - EPS if sx > 0 else o.west + o.width <= bx0 + EPS) else 0
        my = dy * sy if (o.south >= by1 - EPS if sy > 0 else o.south + o.height <= by0 + EPS) else 0
        if mx or my:
            out.append((k, (o.west + o.width / 2 + mx, o.south + o.height / 2 + my, o.storey), (o.width, o.height)))
    return out


def chain(place, grows, side=None):
    """Grows `grows` [(room or block, w, h)] in turn on `place` (changed in memory, so each sees the moves before it): {room: (cx, cy,
    storey, width, height)} of every room any of them moved or sized. A hall of several rooms goes in as ONE block, not room by room."""
    moved = {}
    for room, w, h in grows:
        for k, (cx, cy, storey), (rw, rh) in plan(place, room, w, h, side):
            o = place.rooms[k]
            o.west, o.south, o.width, o.height = cx - rw / 2, cy - rh / 2, float(rw), float(rh)
            moved[k] = (cx, cy, storey, rw, rh)
    return moved


def touching(a, b):
    """Whether rectangles a and b (west, south, width, height) share a stretch of side: the axis ("x" side by side, "y" one over the
    other) or None."""
    ax0, ay0, ax1, ay1 = a[0], a[1], a[0] + a[2], a[1] + a[3]
    bx0, by0, bx1, by1 = b[0], b[1], b[0] + b[2], b[1] + b[3]
    if (abs(ax1 - bx0) < EPS or abs(bx1 - ax0) < EPS) and min(ay1, by1) - max(ay0, by0) > EPS:
        return "x"
    if (abs(ay1 - by0) < EPS or abs(by1 - ay0) < EPS) and min(ax1, bx1) - max(ax0, bx0) > EPS:
        return "y"
    return None


def mend(place, before, ways, moved, grown):
    """The level ways the inserted rows and columns pulled apart (their rooms met before and no longer do): the room of each that
    moved, not grown, stretched back across the gap to meet the other, so a built place keeps its door, not a line (the Blue
    Mountains session, 2026-11-24). `ways` [(a, b)] on one storey; changes `place` and `moved`. The ways it could not mend."""
    rect = lambda r: (r.west, r.south, r.width, r.height)  # noqa: E731
    left = []
    for a, b in ways:
        if a not in place.rooms or b not in place.rooms or not touching(before[a], before[b]) or touching(rect(place.rooms[a]), rect(place.rooms[b])):
            continue
        mover = b if b in moved and b not in grown else a if a in moved and a not in grown else None
        if mover is None:
            left.append((a, b))
            continue
        m, o = place.rooms[mover], place.rooms[a if mover == b else b]
        if touching(before[a], before[b]) == "x":
            if m.west > o.west:
                m.width, m.west = m.width + (m.west - (o.west + o.width)), o.west + o.width
            else:
                m.width = o.west - m.west
        else:
            if m.south > o.south:
                m.height, m.south = m.height + (m.south - (o.south + o.height)), o.south + o.height
            else:
                m.height = o.south - m.south
        moved[mover] = (m.west + m.width / 2, m.south + m.height / 2, m.storey, m.width, m.height)
        if not touching(rect(m), rect(o)):
            left.append((a, b))
    return left


def level_ways(frame, edges):
    """[(a, b)] of the frame's level exits between two of its rooms (the edge table)."""
    import gzip
    with gzip.open(edges, "rt") as handle:
        table = json.load(handle)
    rows = table["frames"][frame]["rooms"]
    return [(e["a"], e["b"]) for e in table["edges"] if e.get("a") in rows and e.get("b") in rows and e.get("kind") != "closed"
            and (e.get("exit_a") or e.get("exit_b")) and e.get("passage") != "vertical"]


def spec(frame, grows, why, edges=EDGES, side=None, name=None, keep_sizes=False, who=WHO):
    place = R.load(frame, edges)
    grown = {k for rooms, _, _ in grows for k in ([rooms] if isinstance(rooms, str) else rooms)}
    before = {k: (r.west, r.south, r.width, r.height) for k, r in place.rooms.items()}
    moved = chain(place, grows, side)
    # A cave's rooms keep their size (keep_sizes): a way pulled apart is a short tunnel the cave shell carves; a built place's room
    # stretches back to keep its door (the user, 2026-11-25: "do not overdo on stretching rooms, as we did in moria").
    left = [] if keep_sizes else mend(place, before, level_ways(frame, edges), moved, grown)
    for a, b in left:
        print("cavern_space: the way %s - %s no longer meets: check it (place_by_hand check), or move it by hand" % (a, b))
    rows = []
    for k, (cx, cy, storey, rw, rh) in sorted(moved.items(), key=lambda kv: (kv[0] not in grown, kv[0])):
        stretched = (rw, rh) != (before[k][2], before[k][3]) and k not in grown
        line = {"room": "map:%s" % k, "frame": frame, "at": [round(cx, 4), round(cy, 4), float(storey)],
                "evidence": "%s: %s" % (who, ("%s grown to %g x %g cells: %s" % (place.rooms[k].name, rw, rh, why)) if k in grown
                                         else ("stretched across the rows put in for %s, so its way still meets" % ", ".join(sorted(grown))) if stretched
                                         else "moved out of the way of %s, its direction from every room kept" % ", ".join(sorted(grown)))}
        if (rw, rh) != (1.0, 1.0):
            line["size"] = [rw, rh]
        rows.append(line)
    return {"name": name or "cavern-%s" % "-".join(sorted(grown)), "who": who, "rooms": rows}


def propose(least, edges=EDGES):
    """The caverns of the waves whose words weigh `least` or more, heaviest first: [(weight, frame, room, name, cells)]."""
    import gzip
    with gzip.open(edges, "rt") as handle:
        table = json.load(handle)
    names = R.read_map(R.default_map())
    with open("data/cave_shell_waves.json") as handle:
        frames = [f for wave in json.load(handle)["waves"] for f in wave["frames"]]
    out = []
    for frame in frames:
        for k, row in table["frames"][frame]["rooms"].items():
            if row[9] not in R.CAVE_TERRAINS:
                continue
            n = names.get(k, {})
            score = weight(n.get("name", ""), n.get("desc", ""))
            if score >= least:
                out.append((score, frame, k, n.get("name", ""), proposed(score)))
    return sorted(out, reverse=True)


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("frame", nargs="?")
    p.add_argument("grow", nargs="*", help="ROOM:WxH, grown in turn (or ROOM W H, one room)")
    p.add_argument("--side", choices=("ne", "nw", "se", "sw"), help="where every growth's columns and rows go in (a block stays a block)")
    p.add_argument("--name", help="the spec's name (default cavern-ROOMS)")
    p.add_argument("--out")
    p.add_argument("--why", default="its words make it a great cavern")
    p.add_argument("--who", default=WHO, help="who asked for it and when, in their words")
    p.add_argument("--keep-sizes", action="store_true", help="moved rooms keep their size; a way pulled apart is a tunnel the shell carves (caves)")
    p.add_argument("--edges", default=EDGES)
    p.add_argument("--propose", action="store_true")
    p.add_argument("--least", type=int, default=7)
    a = p.parse_args(argv)
    if a.propose:
        for row in propose(a.least, a.edges):
            print("%2d  %-40s %-8s %-40s %dx%d" % (row[0], row[1], row[2], row[3], row[4], row[4]))
        return 0
    if len(a.grow) == 3 and ":" not in a.grow[0]:
        grows = [(a.grow[0], int(a.grow[1]), int(a.grow[2]))]
    else:
        grows = [(g.split(":")[0].split(","), int(g.split(":")[1].split("x")[0]), int(g.split(":")[1].split("x")[1])) for g in a.grow]
    if not (a.frame and grows and a.out):
        p.error("FRAME ROOM:WxH [ROOM:WxH ...] --out=SPEC")
    side = None if not a.side else (1 if a.side[1] == "e" else -1, 1 if a.side[0] == "n" else -1)
    doc = spec(a.frame, grows, a.why, a.edges, side, a.name, a.keep_sizes, a.who)
    with open(a.out, "w") as handle:
        json.dump(doc, handle, indent=1)
        handle.write("\n")
    print("%s: %d rooms (the cavern and %d moved)" % (a.out, len(doc["rooms"]), len(doc["rooms"]) - 1))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
