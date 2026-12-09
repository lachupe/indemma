"""The ways the words put through a built wall (MAPEDIT.1398, Stone Passage 117618, the user: "it says opening in a stone wall. I see the
opening, but not the wall"). A room on the open land whose words say an opening, gap, breach, arch or hole in a wall (SAID; a rock's, a
cave's or a house's own wall is not one, NATURAL) has that wall on the side of a way, the way an arch (an opening or an arch) or a gap (a
breach, a gap or a hole) through it. The side is the one the words name; with none named, the room's one way, or of a room's two ways on one
line the first of north, east, south, west (the wall crosses the way there); a room with ways on more lines than one names no side.

mark() writes it on the way as `through_wall` [entrance type, wall kind], once, where the side passes split the edges (side_portals.split()):
the land pass, the frames' passes and side_compose read the one mark (side_compose.open_framed(), plan_openings())."""
from __future__ import annotations

import re
from collections import defaultdict

from bake import coarse_bodies as cb
from bake import drawn_sides

SAID = re.compile(r"\b(openings?|gaps?|breach(?:es)?|arch(?:es|way)?|holes?)\s+(?:in|through)\s+(?:a|an|the|its|this)\s+((?:[\w-]+\s+){0,3})walls?\b")
NATURAL = re.compile(r"\b(?:rock|rocky|cave|cavern|limestone|granite|slate[\w-]*|cliff|earth|curved|shed|straight|brick)\b")
RUINED = re.compile(r"\b(?:ruin\w*|broken|crumbl\w*|collapsed|fallen|tumbled)\b")
ARCHES = ("opening", "openings", "arch", "arches", "archway")
LAND = ("CITY", "FIELD", "FOREST", "HILLS", "BRUSH", "ROAD")
WAYS = ("open", "opening", "drawn")
NAMED = {"north": "north", "northern": "north", "south": "south", "southern": "south", "east": "east", "eastern": "east",
         "west": "west", "western": "west"}
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
ORDER = ("north", "east", "south", "west")


def faces(world, e):
    plates = world.get("plates") or {}
    out = []
    for rid, side in ((e.get("a") or "", e.get("dir_a")), (drawn_sides.across(e), e.get("dir_b") or OPPOSITE.get(e.get("dir_a") or "", ""))):
        room = world["rooms"].get(rid) or plates.get(rid)
        if rid and room and side in cb.SIDES:
            out.append((rid, room, side))
    return out


def said(room):
    """(entrance type, wall kind) of a room whose words put a way through a built wall, and the sides they name; None for any other room."""
    if room.get("terrain") not in LAND:
        return None
    m = SAID.search(re.sub(r"\s+", " ", (room.get("text") or "").lower()))
    if not m or NATURAL.search(m.group(2)):
        return None
    kind = "ruined_wall" if m.group(1).startswith("breach") or RUINED.search(m.group(2)) else "town_wall" if room["terrain"] == "CITY" else "drystone_wall"
    return ("archway" if m.group(1) in ARCHES else "gap", kind), {NAMED[w] for w in m.group(2).split() if w in NAMED}


def openings(world, edges):
    """{way key: (entrance type, wall kind)} over `edges`."""
    ways, room_of = defaultdict(list), {}
    for e in edges:
        if e.get("kind") in WAYS and (e.get("b") or e.get("across")):
            for rid, room, side in faces(world, e):
                ways[rid].append((side, e["key"]))
                room_of[rid] = room
    out = {}
    for rid in sorted(ways):
        got = said(room_of[rid])
        if not got:
            continue
        look, named = got
        own = sorted(ways[rid], key=lambda w: ORDER.index(w[0]))
        if named:
            chosen = [k for side, k in own if side in named]
        elif len(own) == 1 or len(own) == 2 and OPPOSITE[own[0][0]] == own[1][0]:
            chosen = [own[0][1]]
        else:
            chosen = []
        for k in chosen:
            out.setdefault(k, look)
    return out


def mark(world, edges):
    """`edges` with each way the words put through a wall carrying `through_wall` [entrance type, wall kind] (a copy of its record)."""
    got = openings(world, edges)
    return [dict(e, through_wall=list(got[e["key"]])) if e["key"] in got else e for e in edges]
