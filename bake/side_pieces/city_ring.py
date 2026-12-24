"""The city ring: the ONE wall round a whole town or village (FIX.535; the user, 2026-11-15: "Each building must have walls. City walls
are additional, around the whole city. Higher, different. Not in every room - piers, sea, may be ruined walls stuff like that needs to be
extracted from the room description. When looking at miniature from the outside, this are the walls that define it's exits outside too."
and, of the village palisade: "Base it on it, if it fits, or replace with new solution everywhere. This should be a system").

Walls have two layers, one owner each:
  1. a BUILDING's wall: a room's own side with no exit, its kit's wall from corner to corner (bake/side_pieces/side_kits.py; FIX.530, FIX.532). Not here.
  2. the RING: the outline of a town's footprint, one wall of one kind per town, standing OUT of the outline (a building's own wall stays
     inside it), higher than a building's wall and of another look, a gate where a way of the town leaves, a tower where it turns outwards.
     This module is its only owner: towns() names the towns and their ring's kind, plan() the outline's sides, lay() the pieces.

FIX.536 (the user, 2026-11-15, overturning FIX.535's "no wall named, no ring"): "It is in general always a ring, except for exceptions:
piers, harbours, ferries, places where descriptions literally state, that there is some opening and exit out." Every town, village and camp
has a ring; the words choose only its KIND.

A settlement is a frame (an instance, a miniature, a hidden space) with settled ground (a CITY room under the open sky) and MIN_ROOMS rooms
that has MIN_SKY such rooms or whose names say what it is (NAMED: a camp, an encampment, a village, a hamlet, a settlement; a house with
a yard is a building); a frame with no CITY room whose names say so (a camp on open ground: every room of it); a cluster of MIN_ROOMS
neighbouring CITY rooms of the land; a palisaded settlement (the edge table's `rings` row). Its ring's kind, the first that answers:
  a hand's word here (HAND, by frame or area), the frame's `rings` row (palisade), its area's stated `town_edge` of regions.json (town_wall:
  stone; hedge, fence, low_wall), then the words of its rooms (a city wall, a palisade, a fence, a hedge: the one most rooms name, in one
  room of a place under SMALL rooms, two of a larger, a stone wall three), then the place's default (decided by Fable, 2026-11-15): a
  city (CITY_ROOMS rooms under the sky) and a dwarven place stone, a hobbit village and a farm a fence, an elven place its low wall, any
  other village, hamlet or camp a palisade. A hedge or fence is the side pass's course of that kind on the ring's line
  (lay_course()), a low wall the elven low wall's own modules (MODULE), behind a building too; where side_compose.town_courses() already
  laid it on an open room's side that course is the ring.
The outline: a side of a town's room on the town's main storey with no room of the town across it (a street's and a building's alike; a
palisaded settlement's the sides the edge table letters `r`). Not every side of it carries the wall (exceptions(), all from the room's
words or the edge table's stated facts): a pier's, quay's, dock's, harbour's, ferry's or ship's room (WATERFRONT in its name), a side the
edge table leaves open by a stated reason (`open_by`: waterfront, sea, bridge, bank, hand), a side whose own sentence states an opening
or a way out (OPENING_SAID), in a hedge, fence or low-wall town a closed side whose kit face is a balustrade or the low wall itself
(side_kits.railed()). The sea or a river beside a town is no exception, but in a harbour town (its rooms name its piers, quays, coves:
harbour()) a side on the water whose own words name no wall stands open, the ring ending at the shore (open_shore(), FIX.545); only where
the ring's line itself lies in the water, or its course finds no footing, nothing stands (`water`, `no ground`: the land's fact). A room whose words name a ruined, broken or crumbling wall has the ring ruined (stone
only: stretches of the wall and stretches of its ruin).

Pieces (lay_side()): the kind's module from corner to corner on a line OUT units out of the side, at the side's scale; at a corner where the
ring turns outwards the two runs meet (each runs OUT further) and a stone ring stands its tower; where it turns inwards each stops OUT short.
A way out (the side's own exit) is a gate: GATE wide left clear about the way, a stone ring's gatehouse or a palisaded settlement's own gate
(the `rings` row's model) standing over it. Any other way that crosses the ring's line keeps its corridor clear. The pieces are the SIDE's
(its own key) where the room is an open street's with no exit: the ring in place of the room-high town wall FIX.530 gave it (a street is
no building). Behind a building's wall, and at a way (the gate, its flanks), they stand under the pseudo key ring_key(), shown with the
room whatever its roof does with the room's own walls: the building keeps its kit wall, the ring stands behind it.
"""
from __future__ import annotations

import math
import os
import re
import sys
import zlib
from collections import Counter, namedtuple

from bake.coarse_plan import plan_world as pw
from bake.inputs import town_hedge
from bake.inputs.curtain_spec import WALL_KITS
from bake.room_rules import wall_kits
from bake.room_rules.side_records.city_way import fenced_inside
from bake.shared import grid, meet
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import hedge_ring, model_floor
from bake.side_pieces import side_kits as sk
from bake.sockets import curtain_walls, gem_layout

STONE, RUINED, PALISADE = "stone", "ruined", "palisade"
LAID = (STONE, RUINED, PALISADE)
LOW_WALL = "low_wall"
COURSE = {"hedge": "hedgerow", "fence": "fence"}
YIELDING = (*COURSE, LOW_WALL)
STATED = {"town_wall": STONE, "hedge": "hedge", "fence": "fence", "low_wall": "low_wall"}
HAND = {"space:lorien": "hedge"}
RING_HOUSES = {"space:tharbad": [("11527:east|", "11493:south|", "11493:east|", "quay_house")]}
MIN_ROOMS = 3
MIN_SKY = 4
CITY_ROOMS = 20
SMALL = 8
HOBBIT = re.compile(r"\b(?:hobbits?|hobbiton|smials?)\b", re.I)
DWARVEN = re.compile(r"\b(?:dwarven|dwarvish|dwarves|dwarf)\b", re.I)
NAMED = re.compile(r"\b(?:camps?|encampments?|villages?|hamlets?|settlements?)\b", re.I)
FARM = re.compile(r"\b(?:farm\w*|homesteads?|cottages?|orchards?|corrals?)\b", re.I)
ELVEN = re.compile(r"\b(?:elven|elvish|elves|elf)\b", re.I)
HEDGE_SAID = re.compile(r"\bhedges?\b|\bhedgerows?\b", re.I)
FENCE_SAID = re.compile(r"\bfences?\b|\bfenced\b", re.I)
CITY = "CITY"
from bake.shared.grid import RING_OUT as OUT  # noqa: E402
INWARD_MOST = 1.5
from bake.shared.grid import RING_SINK as SINK  # noqa: E402
GATE_EDGE = 0.1
SLOT = 4.0
MODULE_OVERLAP = 1.08
from bake.shared.grid import ROOF_EAVE as EAVE  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from bake.shared import code_ran, gate_tower, surface_rank
from bake.shared.grid import city_wall_scale
GATE = {STONE: 7.0, RUINED: 7.0, PALISADE: 5.9, LOW_WALL: 7.0}
MODULE = {STONE: ("props/meshy-urgent/Town_Wall_Stone_Module", 4.0, 6.0, 1.4), PALISADE: ("props/meshy-urgent/Palisade_Run_Village", 4.0, 2.4, 0.44),
          "ruin": ("props/meshy-urgent/Ruin_Wall_Run_Mannish", 4.0, 2.03, 0.49), LOW_WALL: (sk.wall_kits.kit_file(sk.CRESTS[sk.ELVEN_LOW][0]), 4.0, 1.0, 0.5)}
WALL_WALK = {"props/meshy-p1/Wall_Ashlar_Straight": 3.83, "props/meshy-urgent/Town_Wall_Stone_Module": 5.315}
TOWER = ("props/meshy-urgent/Town_Wall_Corner_Tower", 9.0)
GATEHOUSE = "props/meshy-mapedits-c/Tharbad_Gate_Tower"
OUTSIDE_MOST = 1.3
COURSE_LINE_TOL = 0.01
RUIN_SHARE = 0.45
LOOK = ["", -1.0, "", [1.0, 1.0, 1.0]]
SHADE = 2
SIDES = ("west", "north", "east", "south")
CourseView = namedtuple("CourseView", "space course segments rooms home")
TowerPlace = namedtuple("TowerPlace", "segment assembly file size x y")
JOINT_CLEAR = 3.0
RUN_TOL = 0.002
RING_LETTER = "r"
OPEN_BY = ("waterfront", "sea", "bridge", "bank", "hand")
WALL_SAID = re.compile(r"\b(?:city|town|outer|curtain|defensive)[ -]walls?\b|\bwalls? of the (?:city|town|fortress|citadel)\b|\bramparts?\b|\bbattlements?\b", re.I)
PALISADE_SAID = re.compile(r"\bpalisades?\b|\bstockades?\b", re.I)
RUIN_SAID = re.compile(r"\b(?:ruin\w*|crumbl\w*|broken|collapsed|tumbled|breach\w*)\b[^.]{0,40}\bwalls?\b|\bwalls?\b[^.]{0,40}\b(?:ruin\w*|crumbl\w*|broken|collapsed|tumbled|breach\w*)\b", re.I)
RUIN_DENIED = re.compile(r"\b(?:in (?:good|fine|sound) (?:condition|repair|shape)|well[- ]kept|intact|well maintained)\b", re.I)
WATERFRONT = re.compile(r"\b(?:coves?|beach(?:es)?|piers?|quays?|docks?|wharf|wharves|jetty|jetties|harbou?rs?|landing|ferry|ferries|ship|deck|gangway)\b", re.I)
OPENING_SAID = re.compile(r"\b(?:openings?|gaps?|breach\w*|way out|ways out|exit|exits|leads? out|open to the)\b", re.I)
WET = tuple(pw.WET_TERRAINS) + ("SHALLOW", "WATER", "RAPIDS", "UNDERWATER")
WAY_KINDS = ("opening", "drawn", "open")
DISTANT_WALL = re.compile(r"\b(?:city|town) walls?\b[^.]{0,48}\bin the distance\b", re.I)
OUTSIDE_GATE = re.compile(r"\b(?:outside|before|approaching)\b[^.]*\bgates?\b", re.I)
NO_EXIT = ("closed", "void")


def ring_key(room, n=0, of=""):
    """The pseudo side of a ring's pieces that are not a side's own (a gate's flanks and gatehouse, the ring behind a building's wall): shown
    with `room` (SidePieces.rooms_of(), is_ring()), whatever the room's roof or model does with the room's own walls. `of`: the building the
    ring stands behind when that is not `room` ("ring:town/12855#12854.0"): each building numbers its own, so no two frames' rings share a key
    (the Dunland camp, 2026-11-16: the ring laid in the shelter's frame took the keys of the camp's own, and the camp's palisade went). A
    building of the town entered apart (its own frame, the shelter 12858) is no member: its frame is not drawn from the town, a ring laid
    there never shows; the way into it is the town's side, the ring standing on it with the way kept clear (plan()'s `into`)."""
    return "ring:town/%s#%s%d" % (room, of + "." if of else "", n)


def text_of(fact):
    return "%s. %s" % (fact.get("name") or "", fact.get("text") or "")


def kind_of(place, rooms, facts, areas, stated, ringed, members=0, open_city=0):
    """(kind, by) of a settlement's ring, never none (the user, 2026-11-15: "It is in general always a ring"): see the module's words.
    `rooms` its rooms, `areas` {room: area}, `stated` {area: town_edge}, `members` and `open_city` its sizes."""
    if place in HAND:
        return HAND[place], "hand"
    if ringed:
        return PALISADE, "the edge table's ring (a palisaded settlement)"
    area = Counter(areas.get(r, "") for r in rooms if facts.get(r, {}).get("terrain") == CITY).most_common(1)
    area = area[0][0] if area else ""
    if area in HAND:
        return HAND[area], "hand"
    if STATED.get(stated.get(area, "")):
        return STATED[stated[area]], "town_edge %s of %s" % (stated[area], area)
    texts = [text_of(facts.get(r) or {}) for r in rooms]
    need = 1 if members < SMALL else 2
    said = [(sum(1 for t in texts if rx.search(t)), kind, least) for rx, kind, least in
            ((WALL_SAID, STONE, 1 if members < SMALL else 3), (PALISADE_SAID, PALISADE, need), (FENCE_SAID, "fence", need), (HEDGE_SAID, "hedge", need))]
    said = [(n, kind) for n, kind, least in said if n >= least]
    if said:
        n, kind = max(said, key=lambda x: x[0])
        return kind, "named in %d rooms" % n
    names = [str((facts.get(r) or {}).get("name") or "") for r in rooms]
    if open_city >= CITY_ROOMS:
        return STONE, "default: a city's stone wall"
    if DWARVEN.search(place) or sum(1 for t in texts if DWARVEN.search(t)) >= 2:
        return STONE, "default: a dwarven place's stone wall"
    if HOBBIT.search(place) or sum(1 for t in texts if HOBBIT.search(t)) >= 2:
        return "fence", "default: a hobbit village's fence"
    if ELVEN.search(place) or sum(1 for t in texts if ELVEN.search(t)) >= 2:
        return "low_wall", "default: an elven place's low wall"
    if FARM.search(place) or sum(1 for t in names if FARM.search(t)) >= 2 and not any(NAMED.search(t) for t in names):
        return "fence", "default: a farm's fence"
    return PALISADE, "default: a village's or camp's palisade"


def fill_between(rows, facts, member, sky, rounds=2):
    """`member` with the open rooms of `rows` (under the sky, on dry land, no road) that meet two or more of the town's rooms side by side: a
    field, a market or a park between the streets is inside the ring, not a hole in it (Bree's woodworkers' cabins 117619)."""
    member = list(member)
    rect = {r: tuple(float(v) for v in rows[r][:4]) for r in rows}

    def meets(a, b):
        return int(rows[a][4]) == int(rows[b][4]) and grid.sides_touch(rect[a], rect[b])

    for _ in range(rounds):
        inside = set(member)
        more = [r for r in sorted(rows) if r not in inside and sky(r) == "open" and (facts.get(r) or {}).get("terrain") not in WET + ("ROAD",)
                and sum(1 for o in inside if meets(r, o)) >= 2]
        if not more:
            break
        member += more
    return member


def towns(table, facts, town_edge):
    """The towns of the edge table: {"kind": {room: the ring's kind} of each town's rooms on its main storey, "town": {room: place} of every
    room of a town, "sides": {"room:side": kind} the edge table letters as a ring's, "stacked": {"room:side"} a side that looks under the
    town's rooms of another storey (side_city.stacked_town()'s rule on the table's rows), "gates": {room: (side, model row)} a palisaded
    settlement's front way, "places": {place: {"kind", "by", "rooms"}} for the report}. `facts` {room: {"terrain", "name", "text"}}."""
    areas, stated = town_edge or ({}, {})
    out = {"kind": {}, "town": {}, "sides": {}, "stacked": set(), "gates": {}, "places": {}, "ringed": set(), "open": set(),
           "frame": {rid: fid for fid, f in (table.get("frames") or {}).items() for rid in f["rooms"]}}
    groups = {fid: (f["rooms"], f.get("rings") or ()) for fid, f in (table.get("frames") or {}).items()}
    moved = table.get("world") or {}
    cells = {}
    for rid, fact in facts.items():
        if fact.get("terrain") == CITY and rid not in out["frame"] and "x" in fact:
            if DISTANT_WALL.search(str(fact.get("text") or "")):
                continue
            cells.setdefault((int(fact["x"]), int(fact["y"])), []).append(rid)
    seen = set()
    for cell in sorted(cells):
        if cell in seen:
            continue
        stack, cluster = [cell], []
        seen.add(cell)
        while stack:
            x, y = stack.pop()
            cluster += cells[(x, y)]
            for nb in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if nb in cells and nb not in seen:
                    seen.add(nb)
                    stack.append(nb)
        first = sorted(cluster)[0]
        groups["land:%s/%s" % (areas.get(first, ""), first)] = ({r: moved.get(r) or [float(facts[r]["x"]), float(facts[r]["y"]), 1.0, 1.0, 0] for r in cluster}, ())
    for place in sorted(groups):
        rows, rings = groups[place]
        def sky(r, rows=rows):
            return str(rows[r][8]) if len(rows[r]) > 8 else "open"
        member = [r for r in rows if sky(r) != "underground" and (facts.get(r, {}).get("terrain") == CITY or sky(r) == "roofed")]
        open_city = [r for r in member if facts.get(r, {}).get("terrain") == CITY and sky(r) == "open"]
        names = [str((facts.get(r) or {}).get("name") or "") for r in rows]
        if rings:
            member = [r for r in rows if RING_LETTER in str(rows[r][7])]
        elif open_city and (len(member) >= MIN_ROOMS and (len(open_city) >= MIN_SKY or NAMED.search(place) or any(NAMED.search(t) for t in names))
                            or place.startswith("land:") and STATED.get(stated.get(place[5:].split("/")[0], "")) == STONE):
            pass
        elif not open_city and not place.startswith("land:") and (NAMED.search(place) or sum(1 for t in names if NAMED.search(t)) >= 2) \
                and any(sky(r) == "roofed" for r in rows) and sum(1 for r in rows if sky(r) == "open") >= 2:
            member = [r for r in rows if sky(r) != "underground" and facts.get(r, {}).get("terrain") not in WET]
        else:
            continue
        if not rings and not place.startswith("land:"):
            member = fill_between(rows, facts, member, sky)
            member = [r for r in member if not (OUTSIDE_GATE.search(str((facts.get(r) or {}).get("name") or "")) and max(float(rows[r][2]), float(rows[r][3])) <= OUTSIDE_MOST)]
        kind, by = kind_of(place, list(rows), facts, areas, stated, bool(rings), len(member), len(open_city))
        storey = Counter(int(rows[r][4]) for r in (open_city or member)).most_common(1)[0][0] if (open_city or member) else 0
        out["places"][place] = {"kind": kind, "by": by, "rooms": len(member)}
        out["ringed"].update({place} if rings else ())
        out["open"].update(open_city)
        level = {tuple(float(v) for v in rows[r][:4]) for r in member if len(rows[r]) <= 5 or not float(rows[r][5] or 0.0)}
        for r in member:
            out["town"][r] = place
            if len(rows[r]) > 5 and float(rows[r][5] or 0.0) and tuple(float(v) for v in rows[r][:4]) in level:
                continue
            if int(rows[r][4]) == storey or rings:
                out["kind"][r] = kind
        for r in member if rings else ():
            for i, side in enumerate(SIDES):
                if str(rows[r][7])[i:i + 1] == RING_LETTER:
                    out["sides"]["%s:%s" % (r, side)] = kind
        for ring in rings:
            if ring.get("gate"):
                out["gates"][str(ring.get("room") or ring["key"].split("/")[-1].split("#")[0])] = (ring["gate"], ring.get("gate_model") or {})
        rect = {r: (float(rows[r][0]), float(rows[r][1]), float(rows[r][0]) + float(rows[r][2]), float(rows[r][1]) + float(rows[r][3])) for r in member}
        if not rings:
            for r in islands({r: rect[r] for r in member if r in out["kind"]}, {r for r in member if sky(r) == "open"}):
                del out["kind"][r]
        for r in member:
            if r not in out["kind"] or rings:
                continue
            x0, y0, x1, y1 = rect[r]
            probes = {"north": (x0, y1, x1, y1 + 0.5), "south": (x0, y0 - 0.5, x1, y0), "east": (x1, y0, x1 + 0.5, y1), "west": (x0 - 0.5, y0, x0, y1)}
            for side, box in probes.items():
                for o in member:
                    if o != r and int(rows[o][4]) < storey and overlap(rect[o], box):
                        out["stacked"].add("%s:%s" % (r, side))
                        break
    return out


def islands(rects, streets):
    """The rooms of `rects` ({room: (x0, y0, x1, y1)}, one storey of a town) in groups of touching rooms with no room of `streets` (its open
    CITY rooms) among them: a building of the town laid apart from it, which keeps its own walls and gets no ring."""
    left, out = set(rects), []
    while left:
        group, walk = set(), [left.pop()]
        while walk:
            r = walk.pop()
            group.add(r)
            a = rects[r]
            near = [o for o in left if grid.rects_meet(grid.sized(a), grid.sized(rects[o]))]
            for o in near:
                left.discard(o)
                walk.append(o)
        if not group & streets:
            out += sorted(group)
    return out


def overlap(a, b):
    return grid.rects_overlap(grid.sized(a), grid.sized(b))


def exception(e, here, there, side, closure, fact, across):
    """Why a side of the outline carries no ring ("" : it does). The user, 2026-11-15: "It is in general always a ring, except for exceptions:
    piers, harbours, ferries, places where descriptions literally state, that there is some opening and exit out": a side the edge table
    leaves open by a stated reason (`open_by`), a pier's, quay's, harbour's, ferry's or ship's room (its name), a side whose own sentence
    states an opening or a way out. Nothing else: the sea or a river beside a town is no exception (the wall stands on the shore)."""
    if (closure or {}).get("open_by") in OPEN_BY:
        return str(closure["open_by"])
    if WATERFRONT.search(fact.get("name") or ""):
        return "waterfront"
    if e.get("kind") in NO_EXIT and OPENING_SAID.search(pw.side_sentences(fact.get("text"), side)):
        return "opening"
    return ""


HAND_BUILT = ("drystone_wall", "ruined_wall", "fence", "hedgerow")


def own_closure(e):
    """Whether a face of edge `e` states its own closure (a closure kind, not "none"): a building's wall or an enclosure's fence on the outline of a
    palisaded settlement (Settlements.ring_own_side(), MAPEDIT.1143: the Animal Pen 13236's north). The room keeps its side's pieces and the ring
    stands behind it under ring_key(), as behind a roofed building; open ground's side (kind "none", `open_by` palisade) is the ring's own."""
    return any((e.get(c) or {}).get("kind", "none") not in ("none", "") for c in ("closure_a", "closure_b"))


def ringed(world, room):
    """Whether `room` is of a palisaded settlement (towns()' `ringed`): the ring of its frame's `rings` row."""
    ring = world.get("ring") or {}
    return (ring.get("town") or {}).get(room) in (ring.get("ringed") or ())


def is_ring_piece(p):
    """Whether piece `p` is one of the ring's (its modules, towers, gatehouse, a palisade's gate): not the room's own wall."""
    files = [m[0] for m in MODULE.values()] + [TOWER[0], GATEHOUSE, "Palisade_Gate"] + kit_ring_files() + assembly_files()
    return any(f in str(p.mesh) for f in files)


KIT_PIECES = ("wall", "tower", "gate")
_KIT_FILES = None
_ASSEMBLY_FILES = None


def mesh_path(record):
    path = str((record or {}).get("path") or "")
    if path.startswith("res://assets/"):
        path = path[len("res://assets/"):]
    return path[:-4] if path.endswith(".glb") else path


def curtain_records():
    return gem_layout.pieces()


def kit_ring_files():
    global _KIT_FILES
    if _KIT_FILES is None:
        records = curtain_records()
        files = set()
        for kit in WALL_KITS.values():
            for key in KIT_PIECES:
                file = mesh_path(records.get(kit.get(key) or ""))
                if file:
                    files.add(file)
        _KIT_FILES = sorted(files)
    return _KIT_FILES


def assembly_files():
    global _ASSEMBLY_FILES
    if _ASSEMBLY_FILES is None:
        from bake.inputs import gate_assembly
        _ASSEMBLY_FILES = sorted({*gate_assembly.files(), *town_hedge.files()})
    return _ASSEMBLY_FILES


def curtain_wall(spec):
    """(file, length, tall, thick) of the ring wall of gem curtain `spec`, or None when its kit wall is the stone ring's own module."""
    if not spec or not spec.get("kit"):
        return None
    kit = WALL_KITS.get(str(spec["kit"]))
    records = curtain_records()
    rec = records.get((kit or {}).get("wall") or "")
    if not rec:
        return None
    file = mesh_path(rec)
    if not file or file == MODULE[STONE][0]:
        return None
    k, length, thick = curtain_walls.wall_size(spec, records)
    return (file, length, float(rec["height"]) * k, thick)


def curtain_tower(spec):
    if curtain_wall(spec) is None:
        return None
    kit = WALL_KITS.get(str(spec["kit"]))
    records = curtain_records()
    wall = records.get((kit or {}).get("wall") or "")
    rec = records.get((kit or {}).get("tower") or "")
    if not wall or not rec:
        return None
    file = mesh_path(rec)
    if not file or file == TOWER[0]:
        return None
    k = float(spec.get("height", wall["height"])) / float(wall["height"])
    return (file, float(spec.get("tower_height", float(rec["height"]) * k)))


def curtain_gate(spec):
    if curtain_wall(spec) is None:
        return None
    kit = WALL_KITS.get(str(spec["kit"]))
    records = curtain_records()
    rec = records.get((kit or {}).get("gate") or "")
    file = mesh_path(rec)
    if not rec or not file:
        return None
    scale = float(spec.get("gate_scale", 1.0))
    return {"path": file, "width": float(rec["width"]) * scale, "height": float(rec["height"]) * scale,
            "depth": float(rec.get("depth", rec["width"])) * scale}


def palisade_gate_model():
    model = wall_kits.ring_gates()["models"]["town"]
    out = {"path": mesh_path({"path": model["path"]}), "width": float(model["width"]), "height": float(model["height"]),
           "depth": float(model["depth"])}
    if model.get("opening"):
        out["opening"] = float(model["opening"])
    return out


def module_of(row, which):
    if which == STONE and row.get("ring_wall"):
        return row["ring_wall"]
    return MODULE[which]


def tower_of(row):
    return row.get("tower_piece") or TOWER


def gate_model_of(row, model=("", None)):
    gate_model = model[1] if row["gate"] and model[0] == row["side"] else None
    if row["gate"] and gate_model is None:
        if row.get("pal_gate"):
            gate_model = palisade_gate_model()
        elif row.get("arch_gate") and row.get("kit_gate"):
            gate_model = row["kit_gate"]
    return gate_model


def hand_open(hand, room, side, e):
    """"hand" where a hand line (data/overlays/sides_hand.json, side_hand.hand_sides()) gives the side of the outline a natural kind (rock, a
    shore, a cliff, reeds) and the side has no way: the hand chose its look, the town's wall does not stand there (MAPEDIT.914, the user,
    2026-11-17, at the Grey Havens' Rocky Crag 1619: "this and i think all western rooms shall have no walls"; "still walls" on 2026-11-20,
    when the frames' sides read no hand line at all). A built kind (a wall, a fence) keeps the ring behind it; "" otherwise."""
    given = (hand or {}).get((room, side))
    return "hand" if given and given[0] not in HAND_BUILT and e.get("kind") in NO_EXIT else ""


def course_storey(world, rid):
    """Whether room `rid` stands on the ground the ring stands on: storey 0, not a deck a wall's height over or under it."""
    row = (world.get("frame_rows") or {}).get(rid)
    return row is None or (int(row[4]) == 0 and (len(row) < 6 or abs(float(row[5] or 0.0)) < pw.DECK_APART - EPS))


def rail_on_course_wall(world, e):
    if e.get("kind") not in NO_EXIT or not any((e.get(k) or {}).get("low") for k in ("kit_a", "kit_b")):
        return False
    from bake.inputs import ring_course
    courses, rows = world.get("ring_courses") or {}, world.get("frame_rows") or {}
    frame = (world.get("ring") or {}).get("frame") or {}
    for rid, side in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b"))):
        if rid not in rows or course_storey(world, rid):
            continue
        floor = int(rows[rid][4]) * LEVEL_HEIGHT + float(rows[rid][5] or 0.0)
        walls = ring_course.walls_at(courses.get(frame.get(rid)), rows[rid], side)
        if floor > 0.0 and any(s["assembly"] and box_size(assembly_of(world, frame[rid], s).wall)[1] > floor for s in walls):
            return True
    return False


def course_places(world):
    stated = world.get("ring_courses") or {}
    if not stated:
        return {}
    ring = world.get("ring") or {}
    places = set((ring.get("town") or {}).values()) | set((ring.get("places") or {}).keys())
    return {place: courses for place, courses in stated.items() if place in places}


def course_views(world):
    """The walls of the stated courses among this storey's rooms: a course's own town's (`home`) and each space's its palisade runs `beyond` on. The
    segments go against the walk, as the models' x does (+z out of the town)."""
    from bake.inputs import ring_course
    ring = world.get("ring") or {}
    town, frame = ring.get("town") or {}, ring.get("frame") or {}
    level = sorted(rid for rid in world.get("rooms") or {} if course_storey(world, rid))
    out = []
    for space, courses in sorted(course_places(world).items()):
        home = [rid for rid in level if town.get(rid) == space]
        for course in courses:
            segments = ring_course.wall_segments(course)[::-1]
            if home:
                out.append(CourseView(space, course, segments, home, True))
            for beyond in sorted({s["beyond"] for s in segments} - {""}):
                rooms = [rid for rid in level if frame.get(rid) == beyond]
                if rooms:
                    out.append(CourseView(space, course, ring_course.segments_beyond(course, beyond)[::-1], rooms, False))
    return out


def room_rect(world, rid):
    room = (world.get("rooms") or {}).get(rid)
    if room and room.get("rect"):
        return tuple(room["rect"])
    row = (world.get("frame_rows") or {}).get(rid)
    if isinstance(row, (list, tuple)) and len(row) >= 4:
        return (float(row[0]) + 0.5, float(row[1]) + 0.5, float(row[0]) + float(row[2]) + 0.5, float(row[1]) + float(row[3]) + 0.5)
    return pw.drawn_rect(room) if room else None


def stretch_lattice(world, e):
    try:
        st = pw.stretch_of(world.get("rooms") or {}, e)
    except (KeyError, TypeError, ValueError):
        st = None
    if st is not None:
        return st
    for room, side in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b"))):
        room_data = (world.get("rooms") or {}).get(room)
        if room_data is not None and side in pw.SIDES:
            p, q = pw.corners_of(room_data, side)
            return min(p, q), max(p, q)
    return None


EPS = 1e-6


def seg_rect(a, b, rect):
    x0, y0, x1, y1 = rect
    if abs(a[0] - b[0]) <= EPS:
        x = a[0]
        lo, hi = max(min(a[1], b[1]), y0 + EPS), min(max(a[1], b[1]), y1 - EPS)
        return x0 + EPS < x < x1 - EPS and hi - lo > EPS
    y = a[1]
    lo, hi = max(min(a[0], b[0]), x0 + EPS), min(max(a[0], b[0]), x1 - EPS)
    return y0 + EPS < y < y1 - EPS and hi - lo > EPS


def seg_cross(a, b, c, d):
    ah = abs(a[1] - b[1]) <= EPS
    ch = abs(c[1] - d[1]) <= EPS
    if ah == ch:
        return False
    if ah:
        x, y = c[0], a[1]
        return min(a[0], b[0]) + EPS < x < max(a[0], b[0]) - EPS and min(c[1], d[1]) + EPS < y < max(c[1], d[1]) - EPS
    x, y = a[0], c[1]
    return min(c[0], d[0]) + EPS < x < max(c[0], d[0]) - EPS and min(a[1], b[1]) + EPS < y < max(a[1], b[1]) - EPS


def check_course(world, place, course, edges):
    from bake.inputs import ring_course
    why = ring_course.course_fault(course)
    if why:
        raise ValueError("ring_course %s: %s" % (place, why))
    segs = [(ring_course.lattice(s["a"]), ring_course.lattice(s["b"])) for s in ring_course.segments(course)]
    town = (world.get("ring") or {}).get("town") or {}
    place_rooms = {rid for rid, p in town.items() if p == place}
    for rid in sorted(place_rooms):
        rect = room_rect(world, rid)
        if rect and any(seg_rect(a, b, rect) for a, b in segs):
            raise ValueError("ring_course %s crosses room %s" % (place, rid))
        if rect and course_storey(world, rid) and any(ring_course.stands_outside(s, rect) for s in ring_course.wall_segments(course)):
            raise ValueError("ring_course %s has room %s of the town on the outer side of its wall" % (place, rid))
    for room, cells in sorted((world.get("legend_homes") or {}).items()):
        if place_rooms and room not in place_rooms and town.get(room) != place:
            continue
        for cx, cy in cells:
            rect = (float(cx), float(cy), float(cx) + 1.0, float(cy) + 1.0)
            if any(seg_rect(a, b, rect) for a, b in segs):
                raise ValueError("ring_course %s crosses a home at %s,%s" % (place, cx, cy))
    seen = set()
    for e in list(edges or ()) + list(world.get("storey_edges") or ()):
        if e.get("key") in seen or e.get("kind") not in WAY_KINDS:
            continue
        seen.add(e.get("key"))
        if e.get("a") not in place_rooms and e.get("b") not in place_rooms:
            continue
        st = stretch_lattice(world, e)
        if st is None:
            continue
        for a, b in segs:
            if seg_cross(st[0], st[1], a, b):
                raise ValueError("ring_course %s crosses way %s" % (place, e["key"]))


def overlaps_line(a, b, c, d):
    ah, ch = abs(a[1] - b[1]) <= EPS, abs(c[1] - d[1]) <= EPS
    if ah != ch:
        return False
    if ah:
        if abs(a[1] - c[1]) > COURSE_LINE_TOL:
            return False
        lo, hi = max(min(a[0], b[0]), min(c[0], d[0])), min(max(a[0], b[0]), max(c[0], d[0]))
    else:
        if abs(a[0] - c[0]) > COURSE_LINE_TOL:
            return False
        lo, hi = max(min(a[1], b[1]), min(c[1], d[1])), min(max(a[1], b[1]), max(c[1], d[1]))
    return hi - lo > 0.05


def on_segments(world, e, segments):
    from bake.inputs import ring_course
    st = stretch_lattice(world, e)
    return st is not None and any(overlaps_line(st[0], st[1], ring_course.lattice(s["a"]), ring_course.lattice(s["b"])) for s in segments)


def course_way_edges(world, edges):
    out = set()
    for view in course_views(world):
        rooms = set(view.rooms)
        for e in edges or ():
            if e.get("kind") in WAY_KINDS and (e.get("a") in rooms or e.get("b") in rooms) and on_segments(world, e, view.segments):
                out.add(e["key"])
    return out


def course_open_ground(world, e):
    from bake.inputs import ring_course
    courses = course_places(world)
    if not courses or e.get("kind") not in NO_EXIT:
        return False
    room = (world.get("rooms") or {}).get(e.get("a"))
    ring = world.get("ring") or {}
    if room is None or e.get("dir_a") not in pw.SIDES or not course_storey(world, e.get("a")):
        return False
    if (e.get("kit_a") or {}).get("roofed") or room.get("sky") == "roofed" or e.get("b") and ((e.get("kit_b") or {}).get("roofed") or room_roofed(world, e["b"])):
        return False
    frame = (ring.get("frame") or {}).get(e.get("a"))
    if any(on_segments(world, e, ring_course.segments_beyond(course, frame)) for own in courses.values() for course in own):
        return True
    if hedge_ring.closes(world, e):
        return True
    town = ring.get("town") or {}
    own = courses.get(town.get(e.get("a"))) or courses.get(town.get(e.get("b"))) or courses.get(frame)
    if not own:
        return False
    if any(on_segments(world, e, ring_course.wall_segments(course)) for course in own if ring_course.is_open(course)):
        return True
    if e.get("b") or not courses.get(town.get(e.get("a"))):
        return False
    st = stretch_lattice(world, e)
    if st is None:
        return False
    mid = ((st[0][0] + st[1][0]) / 2.0, (st[0][1] + st[1][1]) / 2.0)
    return any(ring_course.inside(ring_course.lattice_points(ring_course.chained(course)), mid[0], mid[1]) for course in own if not ring_course.is_open(course))


def course_wall(spec):
    file = (curtain_wall(spec) or MODULE[STONE])[0]
    length, tall, thick = box_size(file)
    scale = city_wall_scale(WALL_WALK.get(file, tall))
    return (file, length * scale, tall * scale, thick * scale)


def box_size(file):
    lo, hi = sk.box(file)
    return tuple(float(h - l) for l, h in zip(lo, hi, strict=True))


def assembly_of(world, space, segment):
    table = world.get("gate_assemblies") or {}
    if segment["assembly"] not in table:
        raise ValueError("ring_course %s: its palisade names the assembly %r, data/props/gate_assembly.json holds %s"
                         % (space, segment["assembly"], ", ".join(map(repr, sorted(table))) or "none"))
    return table[segment["assembly"]]


def assembly_wall(assembly):
    """(file, length of a run, tall, thick) of an assembly's wall; it raises when the installed model is not as long as the assembly says."""
    length, tall, thick = box_size(assembly.wall)
    if abs(length - assembly.wall_length) > RUN_TOL:
        raise ValueError("gate_assembly %s: its wall is %.3f m long, the model %s %.3f m" % (assembly.name, assembly.wall_length, assembly.wall, length))
    for other in assembly.others:
        if any(abs(a - b) > RUN_TOL for a, b in zip(box_size(other), (length, tall, thick), strict=True)):
            raise ValueError("gate_assembly %s: %s has not the size of its wall %s" % (assembly.name, other, assembly.wall))
    return (assembly.wall, assembly.wall_length, tall, thick)


def gate_half(assembly):
    from bake.inputs import gate_assembly
    return gate_assembly.closing_half(assembly, assembly.wall_length, sk.box)


def turned_run(assembly, at, walked, gates):
    """Whether the run whose middle is `at` along its side is laid mirrored: `alternate` turns every other run, so a joint meets its own mirror
    image; `from_gate` turns those right of the gate as seen from outside. `walked`: where the run is along the course's walk, `gates` its gates."""
    if assembly.handed == "alternate":
        return int(at / assembly.wall_length + EPS) % 2 == 1
    if assembly.handed == "from_gate" and gates:
        return walked < min(gates, key=lambda gate: abs(gate - walked))
    return False


def run_file(assembly, at, side):
    """The model of the run whose middle is `at` along its side: the wall's and its others' in turn, begun anew by each side's own lot, so no two neighbours are alike."""
    files = (assembly.wall, *assembly.others)
    return files[(int(at / assembly.wall_length + EPS) + zlib.crc32(side.encode())) % len(files)]


def whole_sides(space, segment, assembly, length):
    """It raises when a side of a wall whose runs are turned or jointed is no whole number of runs: a cut run has no end that meets its neighbour's."""
    runs = length / assembly.wall_length
    if assembly.whole and abs(runs - round(runs)) * assembly.wall_length > RUN_TOL:
        raise ValueError("ring_course %s: the side %s-%s of the assembly %s is %.2f runs of its wall" % (space, segment["a"], segment["b"], assembly.name, runs))


def gate_gap(space, assembly, at):
    """The stretch of its side a gate at `at` takes out of the wall."""
    half = gate_half(assembly)
    runs = (at - half) / assembly.wall_length
    if assembly.whole and abs(runs - round(runs)) * assembly.wall_length > RUN_TOL:
        raise ValueError("ring_course %s: the gate %s stands %.2f along its side, no joint of its %.2f runs" % (space, assembly.name, at, assembly.wall_length))
    return at - half, at + half


def gate_cover(space, assembly, wall, way, foot):
    """The run of the wall that stands in the gate's place while the way is not found."""
    file, length, tall, thick = wall
    wide = 2.0 * gate_half(assembly)
    if wide > length + RUN_TOL:
        raise ValueError("ring_course %s: one run of the wall closes no gap of %.2f, and the gate %s stands on %s, a way to be found" % (space, wide, assembly.name, way))
    return course_cover(file, tall, thick, wide, tall, thick, foot)


def joints_of(assembly, laid, gaps):
    """Where along a side the joint's piece stands: every `every`-th joint of two of the runs `laid` [(middle, length)], none within JOINT_CLEAR of a gate."""
    if assembly.joint is None:
        return []
    ends = {round((at + along / 2.0) / assembly.wall_length) for at, along in laid} & {round((at - along / 2.0) / assembly.wall_length) for at, along in laid}
    spots = [i * assembly.wall_length for i in sorted(ends) if i % assembly.joint.every == 0]
    return [at for at in spots if all(at < lo - JOINT_CLEAR or at > hi + JOINT_CLEAR for lo, hi in gaps)]


def whole_runs(length, gaps, module):
    out = []
    for u0, u1 in free_spans(length, gaps):
        back = any(abs(a - u1) <= EPS for a, _ in gaps) and not any(abs(b - u0) <= EPS for _, b in gaps)
        whole = int((u1 - u0) / module + EPS)
        runs = [((i + 0.5) * module, module) for i in range(whole)]
        rest = (u1 - u0) - whole * module
        if rest > sk.TILE_LEAST:
            runs.append((whole * module + rest / 2.0, rest))
        out += [(u1 - at if back else u0 + at, along) for at, along in runs]
    return sorted(out)


def lapped_runs(length, gaps, module):
    out = []
    for u0, u1 in free_spans(length, gaps):
        if u1 - u0 < module:
            out.append(((u0 + u1) / 2.0, u1 - u0))
            continue
        tiles = max(1, int(math.ceil((u1 - u0) / module - 1e-6)))
        step = (u1 - u0 - module) / (tiles - 1) if tiles > 1 else 0.0
        out += [(u0 + module / 2.0 + i * step, module) for i in range(tiles)]
    return out


def rect_middle(P, rect):
    return P.plan_to_world(((rect[0] + rect[2]) / 2.0, (rect[1] + rect[3]) / 2.0))


def gate_parts(P, g, at, out, assembly, foot):
    middle = g.xy(at, box_size(assembly.wall)[2] / 2.0)
    turn = math.atan2(out[0], -out[1])
    ps = []
    for part in assembly.parts:
        size = box_size(part.file)
        register_file(part.file, size[2])
        across, up, front = part.position
        X = middle[0] + across * math.cos(turn) + front * math.sin(turn)
        Y = middle[1] + across * math.sin(turn) - front * math.cos(turn)
        ps.append(place(P, g, part.file, "kit_door", X, Y, out, size, foot + up, lifted=up > 0.0))
    return ps


def gate_foot(assembly, foot, walked):
    while True:
        lowered = min([foot] + [model_floor.seated(part.file, foot + part.position[1], walked) - part.position[1] for part in assembly.parts])
        if lowered >= foot - EPS:
            return foot
        foot = lowered


def parts_apart(P, world, space, g, laid, assembly, rooms):
    for part, p in zip(assembly.parts, laid, strict=True):
        wide, _, deep = box_size(part.file)
        half = (abs(g.dx) * wide / 2.0 + abs(g.nx) * deep / 2.0, abs(g.dy) * wide / 2.0 + abs(g.ny) * deep / 2.0)
        for other in sorted(set(world["rooms"]) - rooms):
            if not course_storey(world, other):
                continue
            x0, y0, x1, y1 = room_rect(world, other)
            low, high = P.plan_to_world((x0, y0)), P.plan_to_world((x1, y1))
            if min(p.x + half[0], high[0]) - max(p.x - half[0], low[0]) > EPS and min(p.y + half[1], high[1]) - max(p.y - half[1], low[1]) > EPS:
                raise ValueError("ring_course %s: %s of the gate %s stands in room %s" % (space, part.file.rsplit("/", 1)[-1], assembly.name, other))


def hung_gate(assembly, foot):
    return {"path": sk.ROOT % assembly.leaf, "shade": SHADE, "foot": round(foot, 3), "out": round(box_size(assembly.wall)[2] / 2.0, 4),
            "size": [assembly.width, assembly.height, round(box_size(assembly.leaf)[2], 3)], "offset": list(assembly.leaf_offset),
            "leaves": [{"hinge": list(leaf.hinge), "axis": list(leaf.axis), "stretch": list(leaf.stretch)} for leaf in assembly.leaves]}


def wall_piece(P, g, file, X, Y, out, tall, along, low, foot, lifted=False, mirror=False):
    lo, hi = sk.box(file)
    scale = tall / (hi[1] - lo[1])
    wide, low = round(min(along / scale, hi[0] - lo[0]), 3), round(low / scale, 3)
    cut = (wide, low) if low or wide < hi[0] - lo[0] - 0.002 else None
    lo, hi = sk.cut_box(file, cut) if cut else (lo, hi)
    size = [(h - l) * scale for l, h in zip(lo, hi, strict=True)]
    return place(P, g, file, "kit_wall", X, Y, out, size, foot + low * scale, lifted, cut, mirror)


def course_cover(file, tall, thick, wide, high, deep, foot=-SINK):
    scale = max(1.0, high / tall)
    lo, hi = sk.box(file)
    return {"path": sk.ROOT % file, "scale": round(scale * tall / (hi[1] - lo[1]), 4), "width": round(wide, 3), "height": round(high, 3),
            "foot": round(foot, 3), "shade": SHADE, "span": [round(thick - deep, 3), round(thick, 3)]}


def course_tower(spec):
    if spec:
        outer_wall = curtain_wall(spec)
        outer_tower = curtain_tower(spec)
        if outer_tower:
            file, tall = (outer_wall[0], outer_wall[2]) if outer_wall else (MODULE[STONE][0], MODULE[STONE][2])
            return (outer_tower[0], outer_tower[1] * city_wall_scale(WALL_WALK.get(file, tall)))
    file, tall = TOWER
    return (file, tall * city_wall_scale(WALL_WALK.get(MODULE[STONE][0], MODULE[STONE][2])))


def way_stretch_world(P, world, e):
    st = stretch_lattice(world, e)
    if st is None:
        return None
    return P.plan_to_world(st[0]), P.plan_to_world(st[1])


def line_overlap(g, a, b):
    u1, v1 = g.uv(*a)
    u2, v2 = g.uv(*b)
    if abs(v1) > COURSE_LINE_TOL or abs(v2) > COURSE_LINE_TOL:
        return None
    lo, hi = max(0.0, min(u1, u2)), min(g.L, max(u1, u2))
    return (lo, hi) if hi - lo > 0.05 else None


def merge_spans(spans):
    out = []
    for a, b in sorted(spans):
        if out and a <= out[-1][1] + 1e-6:
            out[-1] = (out[-1][0], max(out[-1][1], b))
        else:
            out.append((a, b))
    return out


def free_spans(length, gaps):
    out, at = [], 0.0
    for a, b in merge_spans(gaps):
        a, b = max(0.0, a), min(length, b)
        if a - at > 0.05:
            out.append((at, a))
        at = max(at, b)
    if length - at > 0.05:
        out.append((at, length))
    return out


def course_gate_model(world, e, spec):
    if (e.get("door") or {}).get("leaf") == "palisade_gate":
        return palisade_gate_model()
    if spec and arch_way(world, e):
        return curtain_gate(spec)
    return None


def arch_way(world, e):
    row = (world.get("way_sides") or {}).get(e.get("edge") or e.get("key")) or {}
    return (e.get("portal") or {}).get("piece") == "gate" or (row.get("frame") or {}).get("kind") == "kit_gate"


def nearest_anchor(anchors, X, Y):
    return min(anchors, key=lambda item: ((item[1] - X) ** 2 + (item[2] - Y) ** 2, item[0]))[0]


def course_way_faces(world, e, place_rooms):
    """The faces of way edge `e` with the edge bake's per-face cover answer."""
    key = e.get("edge") or e.get("key")
    row = (world.get("way_sides") or {}).get(key) or {}
    out = []
    for face in (row.get("faces") or {}).values():
        out.append((str(face.get("room") or ""), str(face.get("dir") or ""), bool(face.get("covered"))))
    if out:
        return out
    disc = e.get("discovery") or {}
    for f, room, side in (("a", e.get("a"), e.get("dir_a")),
                          ("b", e.get("b"), e.get("dir_b") or pw.OPPOSITE.get(e.get("dir_a") or "", ""))):
        if str(room or "") in place_rooms:
            out.append((str(room), str(side or ""), bool(disc.get("covered_" + f, disc.get("secret_" + f, disc.get("secret"))))))
    return out


def way_face_height(world, e, room, side):
    key = e.get("edge") or e.get("key")
    row = (world.get("way_sides") or {}).get(key) or {}
    for face in (row.get("faces") or {}).values():
        if str(face.get("room") or "") == str(room) and str(face.get("dir") or "") == str(side):
            height = float((face.get("window") or {}).get("height") or 0.0)
            if height > 0.0:
                return height
    height = float(((e.get("doorway") or {}).get("opening") or {}).get("height") or 0.0)
    return height if height > 0.0 else 0.0


def room_roofed(world, rid):
    row = (world.get("frame_rows") or {}).get(rid)
    if row is not None and len(row) > 8:
        return str(row[8]) == "roofed"
    return str(((world.get("rooms") or {}).get(rid) or {}).get("sky") or "") == "roofed"


def secret_way(e):
    return bool((e.get("discovery") or {}).get("secret") or (e.get("door") or {}).get("secret"))


def course_reachable(edges, place_rooms):
    place = set(place_rooms)
    beside = {}
    outside = set()
    for e in edges:
        if e.get("kind") not in WAY_KINDS or secret_way(e):
            continue
        a, b = str(e.get("a") or ""), str(e.get("b") or "")
        if a in place and b in place:
            beside.setdefault(a, set()).add(b)
            beside.setdefault(b, set()).add(a)
        elif a in place:
            outside.add(a)
        elif b in place:
            outside.add(b)
    roots = set(outside)
    if not roots:
        roots = {r for r, near in beside.items() if near} or set(place)
    reached, walk = set(roots), list(roots)
    while walk:
        room = walk.pop()
        for other in beside.get(room, ()):
            if other not in reached:
                reached.add(other)
                walk.append(other)
    return reached


def course_shown_with(world, edges, place_rooms):
    from collections import defaultdict
    ring = world.get("ring") or {}
    kinds, town, streets = ring.get("kind") or {}, ring.get("town") or {}, ring.get("open") or ()
    every = list(edges or ()) + list(world.get("storey_edges") or ())
    reachable = course_reachable(every, place_rooms)
    beside = defaultdict(set)
    for e in every:
        a, b = e.get("a"), e.get("b")
        if a and b and a in place_rooms and b in place_rooms:
            beside[a].add(b)
            beside[b].add(a)
    roofed = {rid for rid in place_rooms if room_roofed(world, rid)}

    def shown_with(room):
        walk, seen = [room], {room}
        while walk:
            nxt = []
            for r in walk:
                near = sorted(o for o in beside.get(r, ()) if o in kinds and o in reachable and o not in roofed and (o in world["rooms"] or o in streets))
                if near:
                    return near[0]
                nxt += [o for o in sorted(beside.get(r, ())) if o not in seen and o in reachable and town.get(o) == town.get(room)]
                seen.update(nxt)
            walk = nxt
        return room
    return shown_with, roofed, reachable


def tower_spots(P, world, space, course, spec):
    """The towers of `course`: where wall runs meet at a corner, at an open course's ends that run into no room, and where the course states one. The
    assembly of the runs there gives its tower, standing on the walls' middle line (at an inner corner only where the assembly says `corners` all, at an end set
    inward by half its width); a wall without an assembly has the town's own, standing wholly outside the line."""
    from bake.inputs import ring_course
    rects = [rect for rect in (room_rect(world, rid) for rid in world["rooms"] if course_storey(world, rid)) if rect]
    out = []

    def stand(at, segments, inward=(0.0, 0.0), outer=True):
        named = {s["assembly"] for s in segments}
        assembly = assembly_of(world, space, segments[0]) if len(named) == 1 and named != {""} else None
        if assembly and (assembly.tower is None or (not outer and assembly.corners != "all")):
            return
        X, Y = P.plan_to_world(ring_course.lattice(at))
        if assembly:
            file, size = assembly.tower, box_size(assembly.tower)
        else:
            file, tall = course_tower(spec)
            native = box_size(file)
            size = tuple(v * (tall / max(native[1], 0.01)) for v in native)
        normals, shift_x, shift_y = [], 0.0, 0.0
        for s in segments:
            n = ring_course.outward(s["a"], s["b"])
            if n not in normals:
                normals.append(n)
        for nx, ny in normals:
            far = box_size(assembly.wall)[2] / 2.0 if assembly else None
            if far is None:
                g = normals[0]
                far = size[0] / 2.0 * abs(nx * g[1] - ny * g[0]) + size[2] / 2.0 * abs(nx * g[0] + ny * g[1])
            shift_x, shift_y = shift_x + far * nx, shift_y + far * ny
        spot = TowerPlace(segments[0], assembly, file, size, X + shift_x + inward[0] * size[0] / 2.0, Y + shift_y + inward[1] * size[0] / 2.0)
        if not any(math.dist((spot.x, spot.y), (o.x, o.y)) <= EPS for o in out):
            out.append(spot)

    for corner in reversed(ring_course.corners(course)):
        stand(corner.at, [corner.after, corner.before], outer=corner.outer)
    for end in ring_course.ends(course):
        n = ring_course.outward(end.segment["a"], end.segment["b"])
        x, y = (v + (end.ahead[i] + n[i]) * RUN_TOL for i, v in enumerate(ring_course.lattice(end.at)))
        if not any(x0 < x < x1 and y0 < y < y1 for x0, y0, x1, y1 in rects):
            stand(end.at, [end.segment], inward=(-end.ahead[0], -end.ahead[1]))
    for at in ring_course.towers(course):
        on = [s for s in ring_course.wall_segments(course) if ring_course.on_side(s, at)]
        if not on:
            raise ValueError("ring_course %s: its tower at %s stands on none of its walls" % (space, list(at)))
        stand(at, on[::-1])
    return out


def lay_course_ring(P, world, edges, ground, index, counts):
    import numpy as np
    from bake.inputs import ring_course
    from bake.side_pieces import way_clear
    views = course_views(world)
    if not views:
        return None
    pieces, geos, plan_rows, apart, gate_ways, key_counts = {}, {}, {}, {}, {}, {}
    register()
    for space, course, segments, place_rooms, home in views:
        place_set = set(place_rooms)
        spec = (world.get("gem_walls") or {}).get(space)
        anchors = []
        for rid in place_rooms:
            rect = room_rect(world, rid)
            if rect is None:
                continue
            anchors.append((rid, *rect_middle(P, rect)))
        if not anchors:
            continue
        levels = {rid: float(ground.at([x], [y])[0]) for rid, x, y in anchors}
        if not home:
            rects = {rid: room_rect(world, rid) for rid in levels}
            beside = {rid for seg in segments for rid in ring_course.beside(seg, rects)}
            if not beside:
                raise ValueError("ring_course %s: no room beyond stands beside its palisade" % space)
            levels = {rid: level for rid, level in levels.items() if rid in beside}
        elif ring_course.is_open(course):
            rects = {rid: room_rect(world, rid) for rid in levels}
            levels = {rid: levels[rid] for rid in {rid for seg in segments for rid in ring_course.beside(seg, rects)}} or levels
        town_level = ring_course.town_level(list(levels.values()))
        town_foot, land_foot = town_level - SINK, town_level + surface_rank.offset("frame_land")
        shown_with, roofed, reachable = course_shown_with(world, edges, place_set)
        anchors = [a for a in anchors if a[0] in reachable] or anchors

        def room_beside_piece(X, Y, anchors=anchors, shown_with=shown_with, roofed=roofed):
            room = nearest_anchor(anchors, X, Y)
            return shown_with(room) if room in roofed else room

        all_edges = {}
        for e in list(edges or ()) + list(world.get("storey_edges") or ()):
            if e.get("key") not in all_edges and e.get("kind") in WAY_KINDS and (e.get("a") in place_set or e.get("b") in place_set):
                all_edges[e["key"]] = e
        runs, clear_ways, walked = [], [], ring_course.walked(course)
        for seg in segments:
            assembly = assembly_of(world, space, seg) if seg["assembly"] else None
            ring_wall = assembly_wall(assembly) if assembly else course_wall(spec)
            file, module_len, tall, thick = ring_wall
            foot = land_foot if assembly else town_foot
            for each in (file, *(assembly.others if assembly else ())):
                register_file(each, thick)
            p, q = P.plan_to_world(ring_course.lattice(seg["b"])), P.plan_to_world(ring_course.lattice(seg["a"]))
            outward = ring_course.outward(seg["a"], seg["b"])
            band = thick
            run_geo = P.Geo("ring:course/%s#%d" % (space, len(runs)), p, q, outward, 0.0, band,
                            P.sc.run_course("ring:course/%s#%d" % (space, len(runs)), 1, band))
            if assembly:
                whole_sides(space, seg, assembly, run_geo.L)
            ways = P.corridors_near(index, *P.box_of(run_geo))
            clear_ways.extend(ways)
            gaps, gates, closures, hidden_spans = [], [], [], []
            for e in all_edges.values():
                wst = way_stretch_world(P, world, e)
                if wst is None:
                    continue
                ov = line_overlap(run_geo, wst[0], wst[1])
                if ov is None:
                    continue
                faces = course_way_faces(world, e, place_set)
                edge_room = e.get("a") if e.get("a") in place_set else e.get("b")
                edge_side = e.get("dir_a") if edge_room == e.get("a") else (e.get("dir_b") or pw.OPPOSITE.get(e.get("dir_a") or "", ""))
                if assembly:
                    at = (ov[0] + ov[1]) / 2.0
                    gaps.append(gate_gap(space, assembly, at))
                    sought = any(covered for _room, _side, covered in faces)
                    if sought:
                        hidden_spans.append(gaps[-1])
                    own_level = float(ground.at(*([v] for v in rect_middle(P, room_rect(world, edge_room))))[0])
                    seat = gate_foot(assembly, land_foot, town_level)
                    row = {"room": edge_room, "side": edge_side or "", "kind": seg["kind"], "why": "", "gate": True, "into": False, "ruined": False,
                           "roofed": False, "course": True, "ring_wall": ring_wall, "ring_kit": "",
                           "cut": {"width": assembly.width, "height": assembly.height, "shape": "open"},
                           "cover_wall": gate_cover(space, assembly, ring_wall, e["key"], land_foot - own_level) if sought else None,
                           "hung": hung_gate(assembly, seat - own_level)}
                    gate_ps = gate_parts(P, run_geo, at, outward, assembly, seat)
                    parts_apart(P, world, space, run_geo, gate_ps, assembly, {e.get("a"), e.get("b")})
                    gates.append({"edge": e["key"], "row": row, "at": at, "pieces": gate_ps})
                    continue
                gate_model = course_gate_model(world, e, spec)
                own = [w for w in ways if w.get("key") == e["key"] or w.get("key") == "%s:%s|" % (e.get("a"), e.get("dir_a"))]
                at = (ov[0] + ov[1]) / 2.0
                wide = float((gate_model or {}).get("width") or 0.0)
                if not wide:
                    way_w = max(float(own[0].get("w") or 0.0) if own else 0.0, way_clear.CLEAR_WAY)
                    wide = min(GATE[STONE], way_w + 2.0 * (SLOT * (MODULE_OVERLAP - 1.0) / 2.0 + GATE_EDGE))
                lo, hi = max(0.0, at - wide / 2.0), min(run_geo.L, at + wide / 2.0)
                if hi - lo < 0.1:
                    continue
                if any(covered for _room, _side, covered in faces):
                    hidden_spans.append((lo, hi))
                gaps.append((lo, hi))
                gate_ps = []
                opening_h = tall
                if gate_model and gate_model.get("path"):
                    depth = float(gate_model["depth"])
                    X, Y = run_geo.xy(at, depth / 2.0)
                    least, most = sk.box(str(gate_model["path"]))
                    sk.PROPS[str(gate_model["path"])] = round(depth / max(most[2] - least[2], 0.01), 4)
                    height = float(gate_model["height"])
                    seat = model_floor.seated(str(gate_model["path"]), town_foot, town_level, height / max(most[1] - least[1], 0.01))
                    gate_ps.append(place(P, run_geo, str(gate_model["path"]), "kit_door", X, Y, outward, (wide, height, depth), seat))
                    opening_h, low = min(tall, height), height + seat - town_foot
                    if gate_model.get("opening"):
                        height = way_face_height(world, e, edge_room, edge_side)
                        opening_h = min(tall, height) if height > 0.0 else opening_h
                else:
                    height = way_face_height(world, e, edge_room, edge_side)
                    opening_h = min(tall, height) if height > 0.0 else tall
                    low = opening_h + SINK
                if low < tall - 0.01:
                    parts = max(1, math.ceil((hi - lo) / module_len - 1e-6))
                    each = (hi - lo) / parts
                    for part in range(parts):
                        X, Y = run_geo.xy(lo + (part + 0.5) * each, thick / 2.0)
                        closures.append(wall_piece(P, run_geo, file, X, Y, outward, tall, each, low, town_foot, lifted=True))
                cut_width = float(gate_model["opening"]) if gate_model and gate_model.get("opening") else wide
                cut_height = way_face_height(world, e, edge_room, edge_side) if gate_model and gate_model.get("opening") else opening_h
                cut_height = cut_height if cut_height > 0.0 else opening_h
                row = {"room": edge_room, "side": edge_side or "", "kind": STONE, "why": "", "gate": True,
                       "into": False, "ruined": False, "roofed": False, "course": True,
                       "ring_wall": ring_wall, "ring_kit": str((spec or {}).get("kit") or "grey-castle"),
                       "cut": {"width": round(cut_width, 2), "height": round(cut_height, 2), "shape": "open"}
                              if (not gate_ps or (gate_model and gate_model.get("opening"))) else None}
                if (e.get("door") or {}).get("leaf") == "palisade_gate":
                    row["pal_gate"] = True
                if gate_ps:
                    row["arch_gate"] = True
                high = float(gate_model["height"]) if row.get("arch_gate") else cut_height + SINK
                deep = max(thick, float(gate_model["depth"])) if row.get("pal_gate") else thick
                row["cover_wall"] = course_cover(file, tall, thick, hi - lo, high, deep)
                gates.append({"edge": e["key"], "row": row, "at": at, "pieces": gate_ps})
            runs.append({"segment": seg, "geo": run_geo, "p": p, "q": q, "out": outward, "band": band, "records": [], "gates": gates, "gaps": gaps, "closures": closures,
                         "hidden": hidden_spans, "wall": ring_wall, "foot": foot, "assembly": assembly, "end": walked[seg["b"]] * CELL})
        spots = tower_spots(P, world, space, course, spec) if home else []
        gates_walked = [run["end"] - gate["at"] for run in runs for gate in run["gates"]]
        for run in runs:
            g, assembly, (file, module_len, tall, thick) = run["geo"], run["assembly"], run["wall"]
            laid = []
            for u, along in (whole_runs if assembly else lapped_runs)(g.L, run["gaps"], module_len):
                pts = [g.xy(u + t * along, thick / 2.0) for t in (-0.45, -0.2, 0.0, 0.2, 0.45)]
                xs, ys = [pt[0] for pt in pts], [pt[1] for pt in pts]
                if np.count_nonzero(~np.isnan(ground.water_at(xs, ys))) >= 3:
                    continue
                X, Y = g.xy(u, thick / 2.0)
                mirror = bool(assembly) and turned_run(assembly, u, run["end"] - u, gates_walked)
                laid.append((u, along))
                run["records"].append((room_beside_piece(X, Y), wall_piece(P, g, run_file(assembly, u, g.key) if assembly else file, X, Y, run["out"], tall, along, 0.0, run["foot"], mirror=mirror)))
            run["records"] += [(room_beside_piece(piece.x, piece.y), piece) for piece in run["closures"]]
            for u in joints_of(assembly, laid, run["gaps"]) if assembly else ():
                X, Y = g.xy(u, thick / 2.0 + assembly.joint.forward)
                if all(math.dist(g.xy(u, thick / 2.0), (spot.x, spot.y)) >= JOINT_CLEAR for spot in spots):
                    size = box_size(assembly.joint.file)
                    register_file(assembly.joint.file, size[2])
                    run["records"].append((room_beside_piece(X, Y), place(P, g, assembly.joint.file, "kit_seam", X, Y, run["out"], size, run["foot"])))
            counts["ring_pieces"] += len(run["records"]) + sum(len(gate["pieces"]) for gate in run["gates"])
        for spot in spots:
            run = next(run for run in runs if run["segment"] == spot.segment)
            g = run["geo"]
            u, _ = g.uv(spot.x, spot.y)
            if any(lo - 1e-6 <= u <= hi + 1e-6 for lo, hi in run["hidden"]):
                continue
            sk.PROPS[spot.file] = 0.0
            piece = place(P, g, spot.file, "kit_post", spot.x, spot.y, run["out"], spot.size, land_foot if spot.assembly else town_foot)
            clear_ways.extend(P.corridors_near(index, spot.x - 8.0, spot.y - 8.0, spot.x + 8.0, spot.y + 8.0))
            run["records"].append((room_beside_piece(spot.x, spot.y), piece))
            counts["ring_pieces"] += 1
        kept = {id(p) for p in clear([p for run in runs for _, p in run["records"]], clear_ways, ground)}
        for run in runs:
            groups = {}
            for room, piece in run["records"]:
                if id(piece) in kept:
                    groups.setdefault(room, []).append(piece)
            keys = []
            for room, ps in sorted(groups.items()):
                key = ring_key(room, key_counts.get(room, 0), "course")
                key_counts[room] = key_counts.get(room, 0) + 1
                band = run["band"]
                geos[key] = P.Geo(key, run["p"], run["q"], run["out"], 0.0, band, P.sc.run_course(key, 1, band))
                pieces[key] = ps
                keys.append(key)
            for gate in run["gates"]:
                if not keys:
                    continue
                mid = run["geo"].xy(gate["at"], 0.0)
                best = min(keys, key=lambda k: min((p.x - mid[0]) ** 2 + (p.y - mid[1]) ** 2 for p in pieces[k]))
                plan_rows[gate["edge"]] = gate["row"]
                apart[gate["edge"]] = best
                if gate["pieces"]:
                    room = room_beside_piece(*mid)
                    key = ring_key(room, key_counts.get(room, 0), "course")
                    key_counts[room] = key_counts.get(room, 0) + 1
                    geos[key] = P.Geo(key, run["p"], run["q"], run["out"], 0.0, run["band"], P.sc.run_course(key, 1, run["band"]))
                    pieces[key] = gate["pieces"]
                    gate_ways[key] = gate["edge"]
    if not pieces:
        return None
    return {"pieces": pieces, "geos": geos, "plan": plan_rows, "apart": apart, "gate_ways": gate_ways}


def across_stone(ring, e, here, there, closure, record):
    """Whether side `here` of `e`, itself of no stone ring, is a fence or a palisade with a stone ring's room of another town across the
    frame border: the map's neighbour (`across_map`), or the way's other room where it is drawn in another frame."""
    kinds, town, frames = ring["kind"], ring.get("town") or {}, ring.get("frame") or {}
    far = e.get("across_map") or (there if there and e.get("b") and frames.get(there, "") != frames.get(here, "") else "")
    if kinds.get(far) not in (STONE, RUINED) or kinds.get(here) in (STONE, RUINED) or town.get(far) == town.get(here):
        return False
    own = {record.get("blocker"), (record.get("enclosure") or {}).get("kind"), (closure or {}).get("kind"), kinds.get(here)}
    return bool(own & {PALISADE, "fence"}) or (e.get("door") or {}).get("leaf") == "palisade_gate"


def plan(world, edges, sides=None):
    """{edge key: {"room", "side", "kind", "why" ("" or why no ring stands), "gate" (a way out), "ruined", "roofed", "out" (+1: the ring stands
    on face a's normal side, -1 the other)}} of the outline's sides among `edges`, for world["ring"] (towns()); {} with none. A fence or
    palisade side whose map neighbour in another frame is a stone ring's room takes the stone course (across_stone()); `sides` the composed records."""
    ring = world.get("ring") or {}
    kinds, town, lettered, stacked = ring.get("kind") or {}, ring.get("town") or {}, ring.get("sides") or {}, ring.get("stacked") or ()
    if not kinds:
        return {}
    courses = course_places(world)
    for place, own in sorted(courses.items()):
        for course in own:
            check_course(world, place, course, edges)
    every = dict(world.get("plates") or {}, **world["rooms"])
    frame_of = ring.get("frame") or {}
    outside = {}
    for place in {town[r] for r in world["rooms"] if r in kinds}:
        outside[place] = Outside([pw.drawn_rect(world["rooms"][r]) for r in world["rooms"] if town.get(r) == place])
    out = {}
    for e in edges:
        da = e.get("dir_a")
        if da not in pw.SIDES:
            continue
        faces = [(e.get("a"), e.get("b") or e.get("across"), da, e.get("closure_a"), e.get("kit_a"), 1)]
        if e.get("b"):
            faces.append((e["b"], e.get("a"), e.get("dir_b") or pw.OPPOSITE[da], e.get("closure_b"), e.get("kit_b"), -1))
        for here, there, side, closure, kit, sign in faces:
            walled = across_stone(ring, e, here, there, closure, (sides or {}).get(e["key"]) or {})
            if not (here in kinds or walled) or here not in world["rooms"] or e["key"] in out or here in (world.get("aloft") or ()):
                continue
            if town.get(here) in courses:
                continue
            tag = "%s:%s" % (here, side)
            if walled:
                pass
            elif town.get(here) in (ring.get("ringed") or ()):
                if tag not in lettered and not (e.get("kind") in WAY_KINDS and (ring.get("gates") or {}).get(here, ("",))[0] == side):
                    continue
            elif there and town.get(there) == town.get(here) or tag in stacked and not (e.get("kind") in WAY_KINDS and there) \
                    or not outside[town[here]].beyond(pw.stretch_of(world["rooms"], e), pw.SIDES[side]):
                continue
            fact = every[here]
            why = exception(e, here, there, side, closure, fact, every.get(there or "")) or hand_open(world.get("hand_sides"), here, side, e) \
                or ("rail" if kinds.get(here) in YIELDING and e.get("kind") in NO_EXIT and sk.railed(kit) else "")
            into = e.get("kind") in WAY_KINDS and there and frame_of.get(there, "") not in ("", frame_of.get(here, ""))
            kind = STONE if walled else kinds[here]
            door = e.get("door") or {}
            portal = e.get("portal") or {}
            spec = (world.get("gem_walls") or {}).get(town.get(here, ""))
            kit_gate = curtain_gate(spec) if spec else None
            palisade_way = e.get("kind") in WAY_KINDS and door.get("leaf") == "palisade_gate" and kind in (STONE, PALISADE)
            pal_gate = palisade_way and not secret_way(e) and not fenced_inside(e)
            arch_gate = e.get("kind") in WAY_KINDS and portal.get("piece") == "gate" and bool(kit_gate)
            if palisade_way and not walled:
                kind = PALISADE
            ruined = not walled and kind == STONE and bool(RUIN_SAID.search(text_of(fact))) and not RUIN_DENIED.search(text_of(fact)) and e.get("kind") not in WAY_KINDS
            row = {"room": here, "side": side, "kind": kind, "why": why, "gate": e.get("kind") in WAY_KINDS, "into": bool(into), "ruined": ruined,
                   "roofed": bool((kit or {}).get("roofed")), "out": sign}
            if pal_gate:
                row["pal_gate"] = True
            if arch_gate:
                row["arch_gate"] = True
            if spec:
                row["ring_wall"] = curtain_wall(spec)
                row["tower_piece"] = curtain_tower(spec)
                row["kit_gate"] = kit_gate
            out[e["key"]] = row
            if into:
                out[e["key"]]["front"] = front_of(e, here)
    return out


def front_of(e, room):
    """(along, width, depth) units of the building model a front way `e` from `room` stands beyond its side (bake/planes/building_fronts.py: a
    hut, house, tower or chapel drawn as a model, its front on the side line, its footprint outside), or None (no such model, or a hand set
    it inside the room). The ring goes round that footprint, never between the town and the building it enters (the user, 2026-11-16, at
    the Dunland camp's hide hut 12858: "cut off the village like twice", a wall and the palisade across the way)."""
    from bake.planes import building_fronts as bf
    front = bf.beyond(e, room)
    if front is None:
        return None
    width, depth = bf.size_of(front)
    return float((front.get("hand") or {}).get("along", 0.0)), width, depth


class Outside:
    """What lies outside a town's rooms on one storey: the lattice round their rectangles (RES points a cell, MARGIN cells out) flooded from
    its border through whatever no room covers. A yard the rooms enclose is not outside."""
    RES, MARGIN = 8, 2

    def __init__(self, rects):
        from collections import deque
        self.x0 = math.floor(min(r[0] for r in rects)) - self.MARGIN
        self.y0 = math.floor(min(r[1] for r in rects)) - self.MARGIN
        self.w = (math.ceil(max(r[2] for r in rects)) + self.MARGIN - self.x0) * self.RES
        self.h = (math.ceil(max(r[3] for r in rects)) + self.MARGIN - self.y0) * self.RES
        covered = bytearray(self.w * self.h)
        for x0, y0, x1, y1 in rects:
            for j in range(max(0, int(round((y0 - self.y0) * self.RES))), min(self.h, int(round((y1 - self.y0) * self.RES)))):
                a, b = max(0, int(round((x0 - self.x0) * self.RES))), min(self.w, int(round((x1 - self.x0) * self.RES)))
                covered[j * self.w + a:j * self.w + b] = b"\x01" * max(0, b - a)
        self.out = bytearray(self.w * self.h)
        queue = deque([0])
        self.out[0] = 1
        while queue:
            i = queue.popleft()
            x, y = i % self.w, i // self.w
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < self.w and 0 <= ny < self.h and not covered[ny * self.w + nx] and not self.out[ny * self.w + nx]:
                    self.out[ny * self.w + nx] = 1
                    queue.append(ny * self.w + nx)

    def beyond(self, stretch, n):
        """Whether the ground just past a side's stretch (lattice corners (p, q)), on the side `n` points to, is outside: half its samples or more."""
        if stretch is None:
            return False
        (px, py), (qx, qy) = stretch
        hits = 0
        for t in (0.1, 0.3, 0.5, 0.7, 0.9):
            x = px + (qx - px) * t + n[0] * 1.5 / self.RES
            y = py + (qy - py) * t + n[1] * 1.5 / self.RES
            i, j = int(math.floor((x - self.x0) * self.RES)), int(math.floor((y - self.y0) * self.RES))
            hits += 1 if 0 <= i < self.w and 0 <= j < self.h and self.out[j * self.w + i] else 0
        return hits >= 3


def unit(*parts):
    return (zlib.crc32("|".join(str(p) for p in parts).encode()) & 0xffffff) / float(0x1000000)


def segment(P, world, e):
    """(p, q) in world units of edge `e`'s stretch (side_pieces.geo_of()'s line), or None."""
    st = pw.stretch_of(world["rooms"], e) if e.get("a") in world["rooms"] or e.get("b") in world["rooms"] else None
    if st is None:
        return None
    return P.plan_to_world(st[0]), P.plan_to_world(st[1])


def fit_ring_houses(world, rows, segs, plots=RING_HOUSES):
    towns = (world.get("ring") or {}).get("town") or {}
    for town, lots in plots.items():
        for street, turn, back, design in lots:
            if not all(key in segs and towns.get(rows[key]["room"]) == town and rows[key]["kind"] == STONE for key in (street, turn, back)):
                continue
            if rows[street]["gate"] or rows[turn]["gate"] or rows[street]["roofed"] or not rows[turn]["roofed"]:
                continue
            p, q, normal = segs[street]
            if normal != segs[back][2] or not math.isclose(math.dist(p, q), CELL):
                continue
            shifted = tuple((x + CELL * normal[0], y + CELL * normal[1]) for x, y in (p, q))
            if not any({a, b} == set(segs[turn][:2]) and b in segs[back][:2] for a, b in zip((p, q), shifted, strict=True)):
                continue
            rect = pw.drawn_rect(world["rooms"][rows[street]["room"]])
            lot = tuple(v + normal[i % 2] for i, v in enumerate(rect))
            if any(pw.rects_share(lot, pw.drawn_rect(room)) for room in world["rooms"].values()):
                continue
            segs[street] = (*shifted, normal)
            rows[street]["house"] = design
            rows[turn]["why"] = "party wall"
            del segs[turn]


def ends_of(segs):
    """{key: (lo, hi)} how each ring side's run changes at its two ends: +OUT where the ring turns outwards there (the two runs meet at the
    corner), -OUT where it turns inwards, 0 where it runs straight on or ends. `segs` {key: (p, q, (ox, oy))}: the line and the way out."""
    at = {}
    for key, (p, q, o) in segs.items():
        for pt, away in ((p, (q[0] - p[0], q[1] - p[1])), (q, (p[0] - q[0], p[1] - q[1]))):
            n = math.hypot(*away) or 1.0
            at.setdefault((round(pt[0], 2), round(pt[1], 2)), []).append((key, (away[0] / n, away[1] / n), o))
    out, corners = {}, {}
    for key, (p, q, o) in segs.items():
        both = []
        for pt, mine in ((p, (q[0] - p[0], q[1] - p[1])), (q, (p[0] - q[0], p[1] - q[1]))):
            turn = 0.0
            for other, away, oo in at.get((round(pt[0], 2), round(pt[1], 2)), ()):
                if other == key:
                    continue
                dot = away[0] * o[0] + away[1] * o[1]
                if dot < -0.9:
                    turn = 1.0
                    corners.setdefault((round(pt[0], 2), round(pt[1], 2)), {})[key] = o
                elif dot > 0.9 and turn == 0.0:
                    turn = -1.0
            both.append(turn)
        out[key] = tuple(both)
    return out, corners


def place(P, g, file, role, X, Y, out, size, foot, lifted=False, cut=None, mirror=False):
    """One model as a Piece of side `g` at world (X, Y), its back turned to `out` (the way out of the town), `size` (along, height, depth);
    `mirror`: its mirrored copy, whole only."""
    lo, hi = sk.cut_box(file, cut) if cut else sk.box(file)
    if mirror:
        lo, hi = (-hi[0], lo[1], lo[2]), (-lo[0], hi[1], hi[2])
    native = [max(h - l, 0.01) for l, h in zip(lo, hi, strict=True)]
    scale = [size[i] / native[i] for i in range(3)]
    ox, oz = out[0], -out[1]
    turn = math.atan2(ox, oz)
    mid = (-(lo[0] + hi[0]) / 2.0 * scale[0], -lo[1] * scale[1], -(lo[2] + hi[2]) / 2.0 * scale[2])
    mx = mid[0] * math.cos(turn) + mid[2] * math.sin(turn)
    mz = -mid[0] * math.sin(turn) + mid[2] * math.cos(turn)
    u, v = g.uv(X, Y)
    p = sk.piece(P, g, sk.cut_name(file, cut) if cut else sk.mesh_name(file, mirror), role, u, v, size[0], size[1], turn, sk.look_of(LOOK), SHADE, foot + mid[1], lifted, scale[2])
    p.held_up = lifted
    p.x, p.y = X + mx, Y - mz
    return p


def register_file(file, thick):
    sk.PROPS[file] = round(thick / max(sk.box(file)[1][2] - sk.box(file)[0][2], 0.01), 4)


def register():
    """The ring's models in the kits table (side_kits.PROPS: each at a size of its own)."""
    for file, _, _, thick in MODULE.values():
        register_file(file, thick)
    sk.PROPS[GATEHOUSE] = 1.0
    sk.PROPS[TOWER[0]] = 0.0


def module_key(kind):
    """The MODULE key a ring of `kind` is laid of: its own, a ruined ring's sound stretches the stone one."""
    return kind if kind in MODULE else STONE


def reach_of(row, kind, turn, along_x):
    """How far a side's run of `kind` goes on past the side's end (under 0: stops short of it) where the ring turns by `turn` (ends_of()). A low wall has no
    tower to stand in the corner: there the run along x fills the corner square and the run along y butts against it."""
    thick = module_of(row, module_key(kind))[3]
    if kind == LOW_WALL and turn:
        return OUT * turn + (thick / 2.0 if along_x else -thick / 2.0)
    return OUT if turn > 0 else -min(OUT - thick / 2.0, INWARD_MOST) if turn < 0 else 0.0


def gate_cut(row, kind, wide, k):
    """FIX.922 slice 5 (the user: "the door does not quite fit the opening"): the opening a ring's gate with no gate model and no gatehouse cuts
    in the ring, as the way's opening (side_pieces.cut_of() reads it, way_records.set_walls() writes it once): {width, height, shape "open"}:
    the gap `wide` between its flanks, as tall as the lower flank module (a ruined ring's broken run where it is ruined; MODULE), open to the
    top (no lintel). A gate model or a gatehouse is a model's opening, not this one: None."""
    tall = module_of(row, "ruin" if row.get("ruined") else module_key(kind))[2]
    return {"width": round(float(wide), 2), "height": round(float(tall) * float(k), 2), "shape": "open"}


def course_cut(pieces, wide):
    """FIX.922 slice 5: the opening a hedge or fence ring's gate cuts: the way's gap `wide`, as tall as the tallest piece of the
    course laid beside it, open to the top; None where nothing stood (no seat: the way stays unowned, a T8 failure, never a leaf in nothing)."""
    tall = max((float(p.h) for p in pieces if float(getattr(p, "h", 0.0) or 0.0) > 0.0), default=0.0)
    return {"width": round(float(wide), 2), "height": round(tall, 2), "shape": "open"} if tall > 0.0 else None


def stand_tower(P, world, e, row, g, ways, ground):
    import numpy as np
    register()
    own = [w for w in ways if w.get("key") == e["key"]]
    at = own[0]["u"] if own and "u" in own[0] else g.L / 2.0
    middle = -gate_tower.SEAT * row["out"]
    X, Y = g.xy(at, middle)
    lo, hi = sk.box(GATEHOUSE)
    walked = float(np.min(ground.at(*zip(*[g.xy(at, middle + t * gate_tower.LEGS["deep"]) for t in (-0.8, -0.4, 0.0, 0.4, 0.8)], strict=True))))
    foot = model_floor.seated(GATEHOUSE, walked - SINK, walked)
    out = (g.nx * row["out"], g.ny * row["out"])
    row["tower"] = (X, Y, g.dx, g.dy, *out)
    return place(P, g, GATEHOUSE, "kit_door", X, Y, out, [h - l for l, h in zip(lo, hi, strict=True)], foot)


def towerless(plans, edges):
    stood = {row["room"] for rows in plans for row in rows.values() if row.get("tower")}
    return [(e["key"], "its gate tower found no gate of a stone ring") for e in edges if gate_tower.held_by(e) and gate_tower.held_by(e) not in stood]


def lay_side(P, world, e, row, g, ends, ground, ways, gate_model=None, ceded=()):
    """The ring's pieces of one side of the outline (`row`: plan()'s) on side frame `g`. `ends`: ends_of()'s
    pair; `ways`: the corridors near (side_pieces.corridors_near()); `ceded` [(u0, u1)] the stretches of the side another key or a gate tower owns:
    the modules tile up to each, one that reaches the side's end takes the ring's corner there with it. A gate under a tower (stand_tower()) cuts
    nothing of its own: the tower is the gate, the ring runs into its stubs."""
    import numpy as np  # noqa: I001
    from bake.side_pieces import side_stretches as stretches, way_clear
    k = P.sm.scale_of(world, e)
    out = (g.nx * row["out"], g.ny * row["out"])
    off = (OUT * k + (CELL if row.get("house") else 0.0)) * row["out"]
    kind = row["kind"]
    if kind in COURSE:
        mounds = not world.get("diked")
        if row.get("front"):
            far = row["out"] * (OUT * k + row["front"][2])
            legs = ((g.xy(0.0, off), g.xy(0.0, far), (-g.dx, -g.dy)), (g.xy(0.0, far), g.xy(g.L, far), out), (g.xy(g.L, far), g.xy(g.L, off), (g.dx, g.dy)))
            return clear([p for a, b, o in legs for p in lay_course(P, e, g, kind, o, 0.0, ground, (a, b), mounds)], ways, ground)
        laid = lay_course(P, e, g, kind, out, off, ground, mounds=mounds)
        ps = clear(laid, ways, ground)
        if laid and not ps and clear(laid, [w for w in ways if not w.get("bridge")], ground):
            row["bridge_held"] = True
        if row["gate"]:
            own = [w for w in ways if w.get("key") == e["key"]]
            wide = max(float(own[0].get("w") or 0.0) if own else 0.0, way_clear.CLEAR_WAY * k)
            row["cut"] = course_cut(ps, wide)
        return ps
    register()
    if kind == STONE and row.get("ring_wall") and not row.get("ruined"):
        register_file(row["ring_wall"][0], row["ring_wall"][3])
    reach = [reach_of(row, kind, t, abs(g.dx) > abs(g.dy)) for t in ends]
    lo, hi = -reach[0] * k, g.L + reach[1] * k
    spans, pieces = [(lo, hi)], []
    if row["gate"] and not row.get("tower") and (not row.get("into") or kind in (STONE, RUINED, LOW_WALL) or gate_model):
        own = [w for w in ways if w["key"] == e["key"]]
        at = own[0]["u"] if own and "u" in own[0] else g.L / 2.0
        wide = (float((gate_model or {}).get("width") or 0.0) or GATE[kind]) * k
        if not gate_model and kind in (STONE, RUINED, LOW_WALL):
            way = max(float(own[0].get("w") or 0.0) if own else 0.0, way_clear.CLEAR_WAY * k)
            wide = min(wide, way + 2.0 * (SLOT * k * (MODULE_OVERLAP - 1.0) / 2.0 + GATE_EDGE * k))
        at = min(max(at, lo + wide / 2.0), hi - wide / 2.0) if hi - lo > wide else (lo + hi) / 2.0
        row["cut"] = None if gate_model or fenced_inside(e) else gate_cut(row, kind, wide, k)
        spans = [(a, b) for a, b in ((lo, at - wide / 2.0), (at + wide / 2.0, hi)) if b - a > 0.05]
        if gate_model and gate_model.get("path"):
            X, Y = g.xy(at, off)
            walked = float(np.min(ground.at(*zip(*[g.xy(at + t * wide, off) for t in (-0.4, 0.0, 0.4)], strict=True))))
            tall = float(gate_model["height"]) * k
            foot = model_floor.seated(str(gate_model["path"]), walked - SINK * k, walked, tall / sk.bounds(str(gate_model["path"]))[1])
            sk.PROPS[str(gate_model["path"])] = round(float(gate_model["depth"]) / max(sk.box(str(gate_model["path"]))[1][2] - sk.box(str(gate_model["path"]))[0][2], 0.01), 4)
            pieces.append(place(P, g, str(gate_model["path"]), "kit_door", X, Y, out, (wide, tall, float(gate_model["depth"])), foot))
    others = stretches.merged([(lo if a <= 1e-6 else a, hi if b >= g.L - 1e-6 else b) for a, b in ceded])

    def course(p0, p1, facing, tag=""):
        """The ring's modules from world point p0 to p1, their backs to `facing`. A low wall's stand end to end (their ends are cut flat), each its
        full height over the highest ground along it."""
        length = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
        if length < 0.05:
            return
        at = lambda s: (p0[0] + (p1[0] - p0[0]) * s / length, p0[1] + (p1[1] - p0[1]) * s / length)
        n = max(1, int(math.floor(length / (SLOT * k) + 0.5)))
        each = length / n
        for i in range(n):
            u = each * (i + 0.5)
            pts = [at(u + t * each) for t in (-0.45, -0.2, 0.0, 0.2, 0.45)]
            xs, ys = [q[0] for q in pts], [q[1] for q in pts]
            if np.count_nonzero(~np.isnan(ground.water_at(xs, ys))) >= 3:
                row["wet"] = row.get("wet", 0) + 1
                continue
            which = "ruin" if row["ruined"] and unit(e["key"] + tag, "ruin", i) < RUIN_SHARE else module_key(kind)
            file, _, tall, thick = module_of(row, which)
            X, Y = at(u)
            foot = float(np.sort(np.asarray(ground.at(xs, ys), float))[1])
            if kind == LOW_WALL:
                rise = max(0.0, float(np.max(np.asarray(ground.at(xs, ys), float))) - foot)
                pieces.append(place(P, g, file, "kit_wall", X, Y, facing, (each, tall * k + rise, thick), foot - sk.PARAPET_SINK))
                continue
            pieces.append(place(P, g, file, "kit_wall", X, Y, facing, (each * MODULE_OVERLAP, tall * k, thick), foot - SINK * k))
    if row.get("front"):
        far = row["out"] * (OUT * k + row["front"][2])
        course(g.xy(lo, off), g.xy(lo, far), (-g.dx, -g.dy), "<")
        for a, b in stretches.minus([(lo, hi)], others):
            course(g.xy(a, far), g.xy(b, far), out, "^")
        course(g.xy(hi, far), g.xy(hi, off), (g.dx, g.dy), ">")
        return clear(pieces, ways, ground)
    if kind == LOW_WALL:
        others = stretches.merged(others + way_spans(g, off, ways, MODULE[LOW_WALL][2] * k))
    for a, b in stretches.minus(spans, others):
        course(g.xy(a, off), g.xy(b, off), out)
    kept = clear(pieces, ways, ground)
    if kind == LOW_WALL and pieces and not kept and clear(pieces, [w for w in ways if not w.get("bridge")], ground):
        row["bridge_held"] = True
    return kept


def lay_course(P, e, g, kind, out, off, ground, line=None, mounds=True, height=None):
    """A hedge or fence ring's pieces of one side: the side pass's own course of that kind (side_pieces.lay_course(), a town's
    hedge as side_bodies.lay_hedge()) on the ring's line, standing on the ground, none in the water. `kind`: a ring's (COURSE) or a course kind of
    the side pass (side_pieces.SPEC). `mounds` and `height`: lay_hedge()'s."""
    import random
    p, q = line or (g.xy(0.0, off), g.xy(g.L, off))
    if math.hypot(q[0] - p[0], q[1] - p[1]) < 0.05:
        return []
    half = P.ENCLOSURE_BAND / 2.0
    tag = "" if line is None else "%.0f,%.0f" % p
    line = P.Geo(g.key, p, q, out, -half, half, P.sc.run_course(g.key + "#ring" + tag, 1, P.ENCLOSURE_BAND))
    rng = random.Random(zlib.crc32((g.key + "|ring" + tag).encode()))
    ps = P.sb.lay_hedge(P, line, rng, e, mounds, height or P.sb.HEDGE_H) if kind in ("hedge", "hedgerow") else P.lay_course(line, rng, COURSE.get(kind, kind), 0.0, line.L)
    ps, _ = P.stand(ground, ps)
    ps = P.stack_walls(line, ps)
    ps, _ = P.sw.out_of_water(ps, ground)
    return ps


def way_apart(P, g, key, leaf, width=2.4):
    """A corridor (side_pieces.exit_way()'s record) across the middle of side `g` for a way into a place of the town entered apart whose face
    laid none (the client's kit door, a secret's leaf): the ring runs whole over the side but clear() keeps this way, as it keeps a corridor's
    (batch D4, decision 2: a ring never crosses a way; Tharbad 11492 east had the ring's modules over its door)."""
    return dict(P.exit_way(g, g.L / 2.0, width, leaf=leaf), key=key, to="")


def shared_ways(world, row, edges):
    """The keys of the ways out of the rooms drawn on the same rectangle as ring row `row`'s room, on its side (decision 10, batch D4b, decided
    by Fable 2026-11-26): the ring yields to every door of every room on a shared rectangle, whoever draws the door (the bake or the client). Tharbad's
    tower 11491, its cellar 11492 and 116238 stand on one rectangle; the ring of 11491's east stood its town-wall module over 11492's door east
    to the Dungeons of Tharbad 11696. `edges`: the storey's (world["storey_edges"], every deck's: a cellar's floor is its own deck)."""
    rooms = world.get("rooms") or {}
    here = rooms.get(row["room"])
    if here is None:
        return []
    rect = pw.drawn_rect(here)
    if not any(r != row["room"] and all(meet.on_one_line(u, v) for u, v in zip(pw.drawn_rect(rooms[r]), rect, strict=True)) for r in rooms_near_rect(rooms, rect)):
        return []
    out = []
    for e in list(world.get("storey_edges") or ()) + list(edges):
        if e.get("kind") not in WAY_KINDS or e["key"] in out:
            continue
        for room, side in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b") or pw.OPPOSITE.get(e.get("dir_a"), ""))):
            if room and room != row["room"] and side == row["side"] and room in rooms \
                    and all(meet.on_one_line(u, v) for u, v in zip(pw.drawn_rect(rooms[room]), rect, strict=False)):
                out.append(e["key"])
                break
    return out


@code_ran.memo(1, key=lambda rooms: (id(rooms), len(rooms)))
def _west_index(rooms):
    index = {}
    for rid, r in rooms.items():
        index.setdefault(int(math.floor(pw.drawn_rect(r)[0])), []).append(rid)
    return index


def rooms_near_rect(rooms, rect):
    """The rooms whose rectangle's west lies within one unit of `rect`'s: the only ones shared_ways() can find on the same rectangle."""
    index = _west_index(rooms)
    f = int(math.floor(rect[0]))
    return [rid for k in (f - 1, f, f + 1) for rid in index.get(k, ())]


def way_spans(g, off, ways, tall):
    """The stretches [(u0, u1)] of the line `off` out of side frame `g` that the corridors of `ways` cross, for a wall `tall` high: a low wall is cut
    at each way's own width and runs whole up to it, where clear() would drop the module the way touches."""
    from bake.side_pieces import way_clear
    x0, y0 = g.xy(0.0, off)
    out = []
    for w in ways:
        turn = g.dy * w["ax"] - g.dx * w["ay"]
        if abs(turn) < 0.5 or tall <= w.get("h", way_clear.CLEAR_H):
            continue
        at = -((y0 - w["cy"]) * w["ax"] - (x0 - w["cx"]) * w["ay"]) / turn
        along = (x0 + g.dx * at - w["cx"]) * w["ax"] + (y0 + g.dy * at - w["cy"]) * w["ay"]
        if abs(along) < w["hl"]:
            out.append((at - w["hw"] / abs(turn), at + w["hw"] / abs(turn)))
    return out


def clear(pieces, ways, ground):
    """`pieces` without those that stand in a way's corridor (verify()'s T3; a gate's own piece is the way's), each way at its own clear height:
    a bridge's deck and approaches at BRIDGE_CLEAR_H (T9, side_pieces.bridges_of()), as side_pieces.clear_ways() and verify() read them. Before
    2026-12-05 every way was cleared at CLEAR_H, so a course's tuft stood on a bridge's approach (bridge:2434, the FIX.922 slice 5 trial)."""
    import numpy as np

    from bake.side_pieces import way_clear
    keep = []
    for p in pieces:
        hit = p.role != "kit_door" and not getattr(p, "held_up", False) and any(len(way_clear.corridor_hits(np.array([p.x]), np.array([p.y]), np.array([p.wr]), np.array([p.h]), np.array([p.z]), ground.at,
                                                                  w["cx"], w["cy"], w["ax"], w["ay"], w["hw"], w["hl"], w.get("h", way_clear.CLEAR_H))) for w in ways)
        if not hit:
            keep.append(p)
    return keep


SHORE_BEYOND = 3.0
WALL_NAMED = re.compile(r"\bwalls?\b|\bramparts?\b|\bbattlements?\b", re.I)
COMPOUND_SIDE = re.compile(r"\b(?:north|south)-?(?:east|west)(?:ern)?\b", re.I)


def harbour(world, place):
    """Whether settlement `place` is a harbour town by its words: one of its rooms' names is a pier's, quay's, dock's, harbour's, cove's
    or beach's (WATERFRONT), as Grey Havens' quays and piers."""
    town = (world.get("ring") or {}).get("town") or {}
    every = dict(world.get("plates") or {}, **world["rooms"])
    return any(WATERFRONT.search(str((every.get(r) or {}).get("name") or "")) for r, p in town.items() if p == place)


def open_shore(P, world, e, row, seg, out, ground):
    """Whether a side of a harbour town's outline faces the water and stands open (FIX.545; the user, 2026-11-16, on Harlond and Forlond:
    "Both have very open harbours, may be there is not much of walls"): the town is a harbour by its words (harbour()), the side is no
    gate, its own sentence names no wall, and beyond the ring's line (SHORE_BEYOND) lies water along most of it. The ring runs on the
    land sides and ends at the shore. Any other town keeps its wall on the shore (FIX.536: the sea beside a town is no exception)."""
    import numpy as np
    if row["gate"] or not harbour(world, ((world.get("ring") or {}).get("town") or {}).get(row["room"])):
        return False
    fact = dict(world.get("plates") or {}, **world["rooms"]).get(row["room"]) or {}
    if WALL_NAMED.search(pw.side_sentences(COMPOUND_SIDE.sub("corner", fact.get("text") or ""), row["side"])):
        return False
    k = P.sm.scale_of(world, e)
    far = (OUT + SHORE_BEYOND) * k
    ts = (0.1, 0.3, 0.5, 0.7, 0.9)
    xs = [seg[0][0] + (seg[1][0] - seg[0][0]) * t + out[0] * far for t in ts]
    ys = [seg[0][1] + (seg[1][1] - seg[0][1]) * t + out[1] * far for t in ts]
    return int(np.count_nonzero(wet_at(ground, xs, ys))) >= 3


def wet_at(ground, xs, ys):
    """Whether world points (xs, ys) lie in water: the land's water sheet, or a frame land's sea and bodies (side_frames.flat_ground()'s
    `land_wet`: a frame's ground carries no sheet, its sea is the frame land's)."""
    import numpy as np
    wet = ~np.isnan(np.asarray(ground.water_at(xs, ys), float))
    land = getattr(ground, "land_wet", None)
    if land is not None:
        px = np.floor((np.asarray(xs, float) / CELL - (ground.west - 0.5)) * ground.per).astype(np.int64)
        py = np.floor(((ground.north + 0.5) - np.asarray(ys, float) / CELL) * ground.per).astype(np.int64)
        inside = (px >= 0) & (px < land.shape[1]) & (py >= 0) & (py < land.shape[0])
        wet |= inside & land[np.clip(py, 0, land.shape[0] - 1), np.clip(px, 0, land.shape[1] - 1)]
    return wet


def plan_ring(P, world, edges, by_key, geos, ground, index, held, counts, sides=None):
    """The rings of `world`, laid as candidates BEFORE the side pass's keys (FIX.793 S4b, option (A); ADR 0234): no side's pieces are read
    or written here. Returns the ring's plan R: {"result": {"plan": plan(), "laid": [], "flanks": [], "apart": {}, ...}, "stones": {key:
    (ps before the towers, the ring's stones, g)}, "towers", "gate_side" (the keys on a gate tower's side: its footprint is the tower's, the
    side lays nothing), "cover" (the stretches of each ring side's line a tower's own footprint covers, gate_tower.covered(): the
    ring runs into the tower there), "tower_rooms" (every other side the tower's footprint crosses: a span they lay round,
    tower_spans()), "gate_yield" (a stone ring's gate side: the side lays no enclosure course under the ring's gate)}. place() then decides,
    with the sides' candidates, which ring stands where; tower_spans() gives the footprint as spans. `held`: sides another drawer shows before
    laying (a bridge, a mouth: no ring)."""
    more = [e for e in world.get("ring_edges") or () if e["key"] not in by_key]
    edges, by_key = list(edges) + more, dict({e["key"]: e for e in more}, **by_key)
    rows = plan(world, edges, sides)
    course = lay_course_ring(P, world, edges, ground, index, counts) if course_places(world) and not world.get("deck") else None
    hedge = hedge_ring.lay(P, world, edges, ground) if world.get("town_hedges") and not world.get("deck") else {}
    if hedge:
        course = course or {"pieces": {}, "geos": {}, "plan": {}, "apart": {}, "gate_ways": {}}
        counts["ring_pieces"] += sum(map(len, hedge["pieces"].values()))
        course["pieces"].update(hedge["pieces"])
        course["geos"].update(hedge["geos"])
    result = {"plan": rows, "laid": [], "flanks": [], "apart": {}, "towns": header_towns(world), "ring_town": (world.get("ring") or {}).get("town") or {}}
    gem_pieces, gem_geos = {}, {}
    result["gems"] = lay_gems(P, world, gem_pieces, gem_geos, ground, index, counts)
    R = {"result": result, "stones": {}, "towers": [], "cover": {}, "gate_side": set(), "tower_rooms": {}, "gate_yield": set(), "rows": rows, "by_key": by_key,
         "edges": edges, "gem_pieces": gem_pieces, "gem_geos": gem_geos, "segs": [], "lay": {}}
    R["course"] = course
    if not rows:
        if course:
            rows.update(course["plan"])
            result["plan"] = rows
            result["apart"].update(course["apart"])
            result["gate_ways"] = course["gate_ways"]
            result.setdefault("tower_gate", [])
            R["rows"] = rows
        return R
    gates = (world.get("ring") or {}).get("gates") or {}
    segs = {}
    for key, row in rows.items():
        if row["why"]:
            continue
        seg = segment(P, world, by_key[key])
        if held.get(key) in ("bridge", "mouth") or seg is None:
            row["why"] = held.get(key) or "no line"
            continue
        n = pw.SIDES[by_key[key]["dir_a"]]
        if open_shore(P, world, by_key[key], row, seg, (n[0] * row["out"], n[1] * row["out"]), ground):
            row["why"] = "shore"
            continue
        segs[key] = (seg[0], seg[1], (n[0] * row["out"], n[1] * row["out"]))
    fit_ring_houses(world, rows, segs)
    ends, corners = ends_of(segs)
    roofed = {r["room"] for r in rows.values() if r["roofed"]}
    beside = {}
    for e in edges:
        other = e.get("b") or e.get("across")
        if e.get("a") and other:
            beside.setdefault(e["a"], set()).add(other)
            beside.setdefault(other, set()).add(e["a"])

    def shown_with(room):
        """The room a ring's pieces behind building `room` are shown with: a street of the town beside it (the game draws a side's pieces
        with its rooms, and from far a roofed room is its roof alone), else the room."""
        kinds = (world.get("ring") or {}).get("kind") or {}
        town = (world.get("ring") or {}).get("town") or {}
        streets = (world.get("ring") or {}).get("open") or ()
        walk, seen = [room], {room}
        while walk:
            nxt = []
            for r in walk:
                near = sorted(o for o in beside.get(r, ()) if o in kinds and o not in roofed and (o in world["rooms"] or o in streets))
                if near:
                    return near[0]
                nxt += [o for o in sorted(beside.get(r, ())) if o not in seen and town.get(o) == town.get(room)]
                seen.update(nxt)
            walk = nxt
        return room

    across = {}
    for e in edges:
        if e.get("a") and e.get("b") and e.get("dir_a") in pw.SIDES:
            across[(e["a"], e["dir_a"])] = e["b"]
            across[(e["b"], e.get("dir_b") or pw.OPPOSITE[e["dir_a"]])] = e["a"]
    R["shown_with"], R["ends"] = shown_with, ends
    towers = {}
    for pt, sides in sorted(corners.items()):
        keys = sorted(sides)
        if len(keys) != 2 or any(k not in ends or rows[k]["kind"] != STONE or rows[k]["ruined"] or rows[k]["gate"] for k in keys):
            continue
        if any(ends[k] == (1.0, 1.0) for k in keys):
            continue
        o = (sides[keys[0]][0] + sides[keys[1]][0], sides[keys[0]][1] + sides[keys[1]][1])
        towers.setdefault(keys[0], []).append((pt, o, any(rows[k]["roofed"] for k in keys)))

    def side_of(key):
        if geos.get(key) is not None:
            return geos[key]
        p, q, _ = segs[key]
        return P.Geo(key, p, q, pw.SIDES[by_key[key]["dir_a"]], -P.ENCLOSURE_BAND / 2.0, P.ENCLOSURE_BAND / 2.0, P.sc.run_course(key, 1, P.ENCLOSURE_BAND))
    lines, stood = {key: side_of(key) for key in sorted(segs)}, {}
    for key, g in lines.items():
        row = rows[key]
        if row["gate"] and row["kind"] == STONE and gate_tower.held_by(by_key[key]) == row["room"] and row["room"] not in {rows[k]["room"] for k in stood}:
            stood[key] = stand_tower(P, world, by_key[key], row, g, P.corridors_near(index, *P.box_of(g)), ground)
    for key, g in lines.items():
        off = OUT * P.sm.scale_of(world, by_key[key])
        R["cover"][key] = covered_on(g, [rows[k]["tower"] for k in sorted(stood)], off * rows[key]["out"], off)
    for key, g in lines.items():
        row, e = rows[key], by_key[key]
        ways = P.corridors_near(index, *P.box_of(g))
        if row["gate"] and row.get("into") and not any(w.get("key") in (key, "%s:%s|" % (row["room"], row["side"])) for w in ways):
            ways = ways + [way_apart(P, g, key, P.leaf_way(world, e))]
        for other in shared_ways(world, row, edges):
            if not any(w.get("key") in (other, "%s:%s|" % (other.split("|")[0].split(":")[0], row["side"])) for w in ways):
                ways = ways + [way_apart(P, g, other, P.leaf_way(world, by_key.get(other) or {"key": other}))]
        model = gates.get(row["room"], ("", None))
        gate_model = gate_model_of(row, model)
        given = (g, ends[key], ground, ways, gate_model)
        ps = ([stood[key]] if key in stood else []) + lay_side(P, world, e, row, *given, ceded=R["cover"][key])
        R["lay"][key] = (world, e, dict(row), *given)
        tw = []
        for (cx, cy), o, eaves in towers.get(key, ()):
            k = P.sm.scale_of(world, e)
            n = math.hypot(*o) or 1.0
            tower_file, tower_tall = tower_of(row)
            if tower_file != TOWER[0]:
                sk.PROPS[tower_file] = 0.0
            lo3, hi3 = sk.box(tower_file)
            s = tower_tall * k / max(hi3[1] - lo3[1], 0.01)
            push = max(0.0, ((hi3[0] - lo3[0]) * s / 2.0 + EAVE * k * n) / (OUT * k * n) - 1.0) if eaves else 0.0
            X, Y = cx + o[0] * OUT * k * (1.0 + push), cy + o[1] * OUT * k * (1.0 + push)
            tw.append(place(P, g, tower_file, "kit_post", X, Y, (o[0] / n, o[1] / n), [(h - l) * s for l, h in zip(lo3, hi3, strict=False)], float(ground.at([X], [Y])[0]) - SINK * k))
        tw = clear(tw, ways, ground)
        counts["ring_pieces"] += len(ps) + len(tw); counts["ring_sides"] += 1; counts["ring_gates"] += 1 if row["gate"] else 0
        R["stones"][key] = (ps + tw, g)
        if row["gate"] and row["kind"] in (STONE, RUINED) and (ps or tw):
            R["gate_yield"].add(key)
            counts["ring_gate_courses_yielded"] += 1
    R["segs"] = sorted(segs)
    of_rooms = {}
    for e in edges:
        for r in (e.get("a"), e.get("b")):
            if r:
                of_rooms.setdefault(r, set()).add(e["key"])
    members, result["tower_gate"] = (world.get("ring") or {}).get("kind") or {}, []
    for key in stood:
        room, side = rows[key]["room"], rows[key]["side"]
        gate = {key} | {k for k in of_rooms[room] if (room, side) in ((by_key[k].get("a"), by_key[k].get("dir_a")), (by_key[k].get("b"), by_key[k].get("dir_b")))}
        R["towers"].append((rows[key]["tower"], key))
        result["tower_gate"] = sorted(gate.union(result["tower_gate"]))
        outer = across.get((room, side))
        R["gate_side"] |= gate | (of_rooms[outer] if outer and outer not in members else set())
    for key in sorted(set(geos) - R["gate_side"]):
        crossed = [tower for tower, _ in R["towers"] if geos[key] is not None and covered_on(geos[key], [tower])]
        if crossed:
            R["tower_rooms"][key] = crossed
    for key, (ps, g) in list(R["stones"].items()):
        keep = [p for p in ps if p.role != "kit_post" or not any(gate_tower.inside(t, p.x, p.y) for t, _ in R["towers"])]
        counts["ring_tower_cleared"] += len(ps) - len(keep)
        keep, fell = P.ss.unrested(keep)
        counts["stones_unrested"] += fell
        R["stones"][key] = (ps, keep, g)
    if course:
        rows.update(course["plan"])
        result["plan"] = rows
        result["apart"].update(course["apart"])
        result["gate_ways"] = course["gate_ways"]
        R["rows"] = rows
    return R


def laid_round(P, R, key, ceded):
    """The ring's pieces of side `key` (plan_ring()'s R) round the stretches `ceded` [(u0, u1)] of it another key owns: the modules laid again up to
    them (lay_side()) and to a gate tower's own; a corner's tower stands unless its middle lies in one."""
    _, stood, _ = R["stones"][key]
    laid = lay_side(P, *R["lay"][key], ceded=list(ceded) + R["cover"].get(key, []))
    return laid + [p for p in stood if p.role == "kit_post" and not any(a - 1e-6 <= p.u <= b + 1e-6 for a, b in ceded)]


def tower_spans(R, geos):
    """{key: [(u0, u1)]}: the stretches of the sides a gate tower crosses (R["tower_rooms"]) that its own footprint covers
    (gate_tower.covered()), known before laying (plan_ring()): those sides lay round it as round a plot's model (side_pieces.candidates(), `taken`'s
    path), the tower their wall there; the gate side's own keys (R["gate_side"]) lay nothing (candidates())."""
    out = {}
    for key, towers in sorted(R["tower_rooms"].items()):
        g = geos.get(key)
        if g is None:
            continue
        spans = covered_on(g, towers)
        if spans:
            out[key] = spans
    return out


def covered_on(g, towers, v=0.0, past=0.0):
    spans = [span for tower in towers for span in gate_tower.covered(tower, *g.xy(0.0, v), g.dx, g.dy)]
    return [(max(-past, a), min(g.L + past, b)) for a, b in spans if min(g.L + past, b) - max(-past, a) > 1e-6]


def own_course(kind, own_stones, before):
    """Whether a side's own candidates `own_stones` are its town's course already, so a ring of `kind` (`before`, its stones) is not laid beside it:
    mostly the ring's own mesh, or for a low wall the drystone course of a people without a low wall of their own make
    (side_compose.low_town_walls())."""
    from bake.side_pieces.side_compose import TOWN_EDGE_KINDS
    own = Counter(str(p.mesh) for p in own_stones if not str(p.mesh).startswith("kit:")).most_common(1)
    return bool(own) and own[0][0] in {str(p.mesh) for p in before} \
        or kind == LOW_WALL and any(p.kind == TOWN_EDGE_KINDS[LOW_WALL][1] for p in own_stones)


def place_rings(P, R, stones_of, world, city, held, why, counts, extra=None):
    """Where each ring of R (plan_ring()) stands, decided with the sides' candidate stones (`stones_of(key)`: side_pieces.candidates(), not
    laid yet; FIX.793 S4b): {"pieces": {key: the ring's stones}, "geos": {key: g}, "owned": {the keys whose line the ring lays in place of the
    side's own candidates}}. A side of the outline with the ring has it in place of its own course where the room is an open street's with no
    exit (the ring is its closure), beside it where the room is a building's (under a pseudo key, ring_key()); where the side's own course of
    the town's stated edge stands, that course is the ring (no second one). Nothing laid is taken away: the owner is chosen before any stone is
    written. `city`: the keys the city keeps (their flanks under ring_key()); `held`, `why`: the side pass's (a side the ring closes loses its
    hold)."""
    result, rows, by_key = R["result"], R["rows"], R["by_key"]
    out = {"pieces": dict(R["gem_pieces"]), "geos": dict(R["gem_geos"]), "owned": set()}
    if R.get("course"):
        out["pieces"].update(R["course"]["pieces"])
        out["geos"].update(R["course"]["geos"])
    from bake.side_pieces import side_houses

    def shown_with(room):
        return R["shown_with"](room)
    for key in R["segs"]:
        if key not in R["stones"]:
            continue
        row, e = rows[key], by_key[key]
        before, ps, g = R["stones"][key]
        own_stones = stones_of(key)
        if not before and (row.get("wet") or row["kind"] in YIELDING and not row["gate"]):
            row["why"] = "water" if row.get("wet") else "bridge" if row.get("bridge_held") else "no ground"
            continue
        if before and row["kind"] in YIELDING and not row["gate"] and own_course(row["kind"], own_stones, before):
            result["laid"].append(key)
            continue
        if row["kind"] in YIELDING and row["gate"] and key not in city:
            continue
        if key in city or row["gate"] or row["roofed"] or own_closure(e) and ringed(world, row["room"]) or held.get(key) == "model" or row["kind"] in YIELDING \
                or any(side_houses.is_row_piece(p) for p in own_stones):
            if before:
                shown = shown_with(row["room"]) if row["roofed"] else row["room"]
                of = "" if shown == row["room"] else row["room"]
                n = 0
                while ring_key(shown, n, of) in result["flanks"]:
                    n += 1
                fk = ring_key(shown, n, of)
                out["pieces"][fk], out["geos"][fk] = ps, g
                result["flanks"].append(fk)
                result["apart"][key] = fk
            elif os.environ.get("RING_DEBUG"):
                sys.stderr.write("ring: %s not laid: no module stood (L %.1f)\n" % (key, g.L))
            continue
        if before:
            out["pieces"][key], out["geos"][key] = ps, g
            out["owned"].add(key)
            if extra is not None:
                k = P.sm.scale_of(world, e)
                extra[key] = [s for s in ((0.0, OUT * k) if R["ends"][key][0] < 0 else None, (g.L - OUT * k, g.L) if R["ends"][key][1] < 0 else None) if s] + [(max(0.0, a), min(g.L, b)) for a, b in R["cover"].get(key, ())]
            why.pop(key, None); held.pop(key, None)
            result["laid"].append(key)
        elif os.environ.get("RING_DEBUG"):
            sys.stderr.write("ring: %s not laid: no module stood (L %.1f)\n" % (key, g.L))
    result["tower_sides"] = set(R["gate_side"])
    towers = [k for _, k in R["towers"] if k in result["apart"]]
    for key in R["segs"]:
        if towers and R["cover"].get(key) and not R["stones"][key][0] and key not in result["apart"]:
            result["apart"][key] = result["apart"][towers[0]]
            result["tower_sides"].add(key)
    return out


GEM_INSET = 0.3
GEM_GATE = 5.0
GEM_SIDES = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


def gem_rings(rows):
    """The rows of drawn gems (surface.json `sockets`) whose `enclosure` is a course kind (COURSE: Bree's hedge): their ring is laid here."""
    return [r for r in rows or () if r.get("laid") and r.get("drawn") and str((r.get("enclosure") or {}).get("kind", "")) in COURSE
            and isinstance(r.get("size"), list) and r.get("carrier")]


def gem_lines(row):
    """{side: how far from its middle a gem's ring stands there} (socket_fit.ring_lines())."""
    from bake.sockets import socket_fit
    return socket_fit.ring_lines(row, float(row["enclosure"].get("inset", GEM_INSET)))


def gem_spans(row, side, lines=None):
    """The stretches (offsets along `side` of the gem's own frame: east for a north or south side, north for an east or west one, the gates'
    `offset`) of a gem ring's side that stand the course: the whole side less each gate's gap and each `open` span [side, from, to]."""
    enclosure = row["enclosure"]
    lines = gem_lines(row) if lines is None else lines
    first, last = ("west", "east") if side in ("north", "south") else ("south", "north")
    cuts = [(float(g.get("offset", 0.0)) - float(enclosure.get("gate_width", GEM_GATE)) / 2.0,
             float(g.get("offset", 0.0)) + float(enclosure.get("gate_width", GEM_GATE)) / 2.0) for g in enclosure.get("gates") or () if g.get("side") == side]
    cuts += [(min(float(o[1]), float(o[2])), max(float(o[1]), float(o[2]))) for o in enclosure.get("open") or () if o and o[0] == side]
    spans = [(-lines[first], lines[last])]
    for a, b in cuts:
        spans = [piece for lo, hi in spans for piece in ((lo, min(hi, a)), (max(lo, b), hi)) if piece[1] - piece[0] > 1e-6]
    return [(lo, hi) for lo, hi in spans if hi - lo >= 1.0]


def gem_frame(row):
    """(to_world, turned) of a gem's own frame: to_world(x, y) the world point (units, the side pass's) of [east, north] units of the gem at
    its `turn` (degrees counter clockwise) and `scale`, about its `centre` (cells: a cell's middle is its number, side_city.along_dist());
    turned(x, y) a direction."""
    a = math.radians(float(row.get("turn", 0.0)))
    c, s = math.cos(a), math.sin(a)
    k = float(row.get("scale", 1.0))
    cx, cy = float(row["centre"][0]) * CELL, float(row["centre"][1]) * CELL
    return (lambda x, y: (cx + k * (c * x - s * y), cy + k * (s * x + c * y))), (lambda x, y: (c * x - s * y, s * x + c * y))


def lay_gems(P, world, pieces, geos, ground, index, counts):
    """FIX.773: the ring of a drawn gem whose enclosure is a course (Bree's hedge): the side pass's course of that kind (lay_course(), a hedge
    as side_bodies.lay_hedge(), the same body a town's stated hedge is) along each side of the gem's rectangle (gem_lines()), its
    gaps at the gates the bake decided (socket_bed.gates_of()) and at the row's `open` spans, under the pseudo keys ring_key(carrier, n, gem)
    shown with the room that carries the gem (GemStand.carrier()). A gem whose land is dug (the row's `ditch`) stands no
    mounds of its own. The game stands no ring of its own for such a gem: one drawer, the
    town's. Returns {gem id: [keys]}."""
    out = {}
    for row in world.get("gem_rings") or ():
        gem, kind, carrier = str(row["id"]), str(row["enclosure"]["kind"]), str(row["carrier"])
        lines = gem_lines(row)
        to_world, turned = gem_frame(row)
        keys = out.setdefault(gem, [])
        for side, o in GEM_SIDES.items():
            for lo, hi in gem_spans(row, side, lines):
                if side in ("north", "south"):
                    p, q = to_world(lo, o[1] * lines[side]), to_world(hi, o[1] * lines[side])
                else:
                    p, q = to_world(o[0] * lines[side], lo), to_world(o[0] * lines[side], hi)
                n = turned(*o)
                key = ring_key(carrier, len(keys), gem)
                g = P.Geo(key, p, q, n, -P.ENCLOSURE_BAND / 2.0, P.ENCLOSURE_BAND / 2.0, P.sc.run_course(key, 1, P.ENCLOSURE_BAND))
                ps = clear(lay_course(P, None, g, kind, n, 0.0, ground, line=(p, q), mounds=not row.get("ditch"), height=row["enclosure"].get("height")), P.corridors_near(index, *P.box_of(g)), ground)
                if ps:
                    pieces[key], geos[key] = ps, g
                    keys.append(key)
                    counts["gem_ring_pieces"] += len(ps)
    return out


def report(world, result):
    places = (world.get("ring") or {}).get("places") or {}
    rows = result.get("plan") or {}
    lines = ["city rings: %d sides of the outline, %d laid, %d a way's flanks; no ring by its words %s" % (
        len(rows), len(result.get("laid") or ()), len(result.get("flanks") or ()), dict(Counter(r["why"] for r in rows.values() if r["why"])))]
    return "\n".join(lines)


def outline(ring):
    """The "room:side" tags the edge table letters as a ring's (towns()' `sides`), a set."""
    return frozenset((ring or {}).get("sides") or ())


def lettered(e, tags, here):
    """Whether closed edge `e` of a storey's rooms `here` is a lettered ring side (outline()): composed and laid with the storey's courses."""
    return bool(tags) and e.get("a") in here and (not e.get("b") or e["b"] in here) and \
        any("%s:%s" % (room, side) in tags for room, side in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b") or pw.OPPOSITE.get(e.get("dir_a") or ""))) if room)


def header(result):
    """side_pieces.bin's header rows of a pass's ring (lay()'s result): {key: [kind, why no ring stands, 1 a gate, 1 its pieces laid, its
    settlement, the pseudo key its pieces stand under ("" : the side's own)]}."""
    laid = set(result.get("laid") or ()) | set(result.get("apart") or ())
    town = (result.get("ring_town") or {})
    apart = result.get("apart") or {}
    return {k: [r["kind"], r["why"], int(r["gate"]), int(k in laid), town.get(r["room"], ""), apart.get(k, "")] for k, r in (result.get("plan") or {}).items()}


def header_towns(world):
    """The header's `ring_towns`: {place: [kind, by, rooms]} of every settlement (towns()' places)."""
    return {p: [v["kind"], v["by"], v["rooms"]] for p, v in ((world.get("ring") or {}).get("places") or {}).items()}
