"""The ledges' courses of the land (LedgeInput.courses and PathClimbPieces.pieces in Python): every way over the ground drawn as a ledge, a
way up or down between two rooms and a steep path's climb out of a room's side, with its course planned on stage 1's land and the
planner's own verdict `whole`. Release step 6w puts them as `ledge_course` pieces (bake/ways/way_pieces.py); the world bake notches the
land under the whole ones and ships them; the release's verify holds the shipped against the planned."""
from __future__ import annotations

import math

from bake.layout.land_layout import CELL, OFFSETS
from bake.ways import ground_between, ledge_course
from bake.shared import vec32 as v

ACROSS = 4.0
SNAP = 0.001
LEAST = 4


def snapped(value):
    return math.floor(value / SNAP + 0.5) * SNAP


def climbs(laid, rid):
    found = []
    if not laid.paths_drawn:
        return found
    sides = set()
    for record in laid.paths_touching(rid):
        climb = record.get("climb") or {}
        if not record.get("steep") or not climb or str(climb.get("room", "")) != rid:
            continue
        side = int(climb["side"])
        if side in sides:
            continue
        sides.add(side)
        rise = float(climb["rise"])
        a = v.v3(*laid.edge_point(rid, side))
        rect = v.rect(laid.rect_of(rid))
        middle = v.center(rect)
        out = v.v2(*OFFSETS[side])
        half = v.v2(rect[2] * 0.5, rect[3] * 0.5)
        edge = v.v2(middle[0] + v.r(out[0] * half[0]), middle[1] + v.r(out[1] * half[1]))
        past = v.add(v.mul(edge, CELL), v.mul(out, ACROSS))
        land = laid.land_holds(rid)
        b = v.v3(past[0], laid.at(past[0], -past[1]) if land else a[1] + rise, -past[1])
        pair = sorted((str(record.get("from", "")), str(record.get("to", ""))))
        way = ground_between.between(laid, a, b, land, "", False, False, False, False, "", True, "|".join(pair))
        found.append((record, way))
    return found


def key_of(rooms, course):
    return "|".join(sorted(str(rid) for rid in rooms)) + "|%d" % len(course)


def part(rooms, course, found_in):
    if len(course) < LEAST:
        return None
    return key_of(rooms, course), {"rooms": [str(rid) for rid in rooms], "course": [[snapped(p[0]), snapped(p[1]), snapped(p[2])] for p in course],
                                   "whole": ledge_course.ledge_whole(course), "found_in": found_in}


def parts_of(ways, rid):
    found = []
    shown = ways.placed_ways(rid)
    for slot, direction in enumerate(("up", "down")):
        planned = (shown.get(direction) or {}).get("ground_way") or {}
        if str(planned.get("piece", "")) == "ledge":
            found.append(part([rid, ways.far(rid, direction)], planned.get("course") or [], [rid, slot]))
    for k, (record, way) in enumerate(climbs(ways.laid, rid)):
        if str(way.get("piece", "")) == "ledge":
            found.append(part([record.get("from", ""), record.get("to", "")], way.get("course") or [], [rid, 2 + k]))
    return [list(made) for made in found if made is not None]


def joined(parts):
    found = {}
    for key, value in parts:
        if key not in found:
            found[key] = value
    return found


def courses(ways, ids):
    from bake.ways import placed_ways
    return joined([made for rid in placed_ways.ordered(list(ids)) for made in parts_of(ways, rid)])


def in_order(pieces):
    def rank(item):
        rid, slot = item[1].get("found_in") or ("", 0)
        return (int(rid) if str(rid).lstrip("-").isdigit() else math.inf, str(rid), int(slot), item[0])
    return [value for _key, value in sorted(pieces.items(), key=rank)]


def planned(pieces):
    return [{"rooms": value["rooms"], "course": value["course"], "whole": bool(value["whole"])} for value in in_order(pieces)]


def kept(pieces):
    return [{"rooms": ledge["rooms"], "course": ledge["course"]} for ledge in planned(pieces) if ledge["whole"]]
