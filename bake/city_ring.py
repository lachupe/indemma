"""The city ring: the ONE wall round a whole town or village (FIX.535; the user, 2026-11-15: "Each building must have walls. City walls
are additional, around the whole city. Higher, different. Not in every room - piers, sea, may be ruined walls stuff like that needs to be
extracted from the room description. When looking at miniature from the outside, this are the walls that define it's exits outside too."
and, of the village palisade: "Base it on it, if it fits, or replace with new solution everywhere. This should be a system").

Walls have two layers, one owner each:
  1. a BUILDING's wall: a room's own side with no exit, its kit's wall from corner to corner (bake/side_kits.py; FIX.530, FIX.532). Not here.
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
  other village, hamlet or camp a palisade. A hedge, fence or low wall is the side pass's course of that kind on the ring's line
  (lay_course()), behind a building too; where side_compose.town_courses() already laid it on an open room's side that course is the ring.
The outline: a side of a town's room on the town's main storey with no room of the town across it (a street's and a building's alike; a
palisaded settlement's the sides the edge table letters `r`). Not every side of it carries the wall (exceptions(), all from the room's
words or the edge table's stated facts): a pier's, quay's, dock's, harbour's, ferry's or ship's room (WATERFRONT in its name), a side the
edge table leaves open by a stated reason (`open_by`: waterfront, sea, bridge, bank, hand), a side whose own sentence states an opening
or a way out (OPENING_SAID). The sea or a river beside a town is no exception, but in a harbour town (its rooms name its piers, quays, coves: harbour()) a side
on the water whose own words name no wall stands open, the ring ending at the shore (open_shore(), FIX.545); only where the ring's line itself lies in the water, or
its course finds no footing, nothing stands (`water`, `no ground`: the land's fact). A room whose words name a ruined, broken or crumbling wall has the ring ruined (stone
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
from collections import Counter

from bake import coarse_bodies as cb
from bake import side_kits as sk

STONE, RUINED, PALISADE = "stone", "ruined", "palisade"
LAID = (STONE, RUINED, PALISADE)                    # the kinds laid as modules
COURSE = {"hedge": "hedgerow", "fence": "fence", "low_wall": "drystone_wall"}     # the kinds laid as the side pass's course of that kind (side_pieces.SPEC)
STATED = {"town_wall": STONE, "hedge": "hedge", "fence": "fence", "low_wall": "low_wall"}     # regions.json town_edge -> the ring's kind
HAND = {"space:lorien": "hedge"}                    # Caras Galadhon's wall is green: a hedge, never stone (MapPresentation.earth_wall_top())
MIN_ROOMS = 3                                       # rooms that make a place with settled ground (a CITY room under the sky) a settlement ...
MIN_SKY = 4                                         # ... where it has this many CITY rooms under the sky, or its names say what it is (NAMED): a house with a yard is a building
CITY_ROOMS = 20                                     # CITY rooms under the sky from which a settlement is a city: its default ring is stone
SMALL = 8                                           # rooms under which one room's word names the ring's kind (a camp of four rooms); else two, a stone wall three
HOBBIT = re.compile(r"\b(?:hobbits?|hobbiton|smials?)\b", re.I)
DWARVEN = re.compile(r"\b(?:dwarven|dwarvish|dwarves|dwarf)\b", re.I)
NAMED = re.compile(r"\b(?:camps?|encampments?|villages?|hamlets?|settlements?)\b", re.I)      # a settlement with no CITY room: its rooms' names
FARM = re.compile(r"\b(?:farm\w*|homesteads?|cottages?|orchards?|corrals?)\b", re.I)
ELVEN = re.compile(r"\b(?:elven|elvish|elves|elf)\b", re.I)
HEDGE_SAID = re.compile(r"\bhedges?\b|\bhedgerows?\b", re.I)
FENCE_SAID = re.compile(r"\bfences?\b|\bfenced\b", re.I)
CITY = "CITY"
OUT = 2.2                                           # units: the ring's line out of the outline: clear of a building's eaves (MapRoof.EAVE 1.3) by half its own thickness and a hand more; at 1.0 a roof swallowed it
                                                    # Every town alike: Fornost's own wider line (GAP 6.0, 2026-11-17, the user 2026-11-16: "Wider gap from houses")
                                                    # is gone; the user, 2026-11-22 (MAPEDIT.602, 611): "I guess bring the wall back closer, likely everywhere"
TUCK = 0.12                                                     # share of a gatehouse's width each flank wall runs into its side (lay_side()); its own number, not RoomCeiling.TUCK (equal by chance)
INWARD_MOST = 1.5                                   # units a run stops short of a corner the ring turns inwards at, at the most (the run it meets closes the rest)
from bake.grid import RING_SINK as SINK  # noqa: E402  a module's foot under the lowest ground on its line (PalisadeRing.SINK, one home: FIX.800)
GATE_EDGE = 0.1                                     # units a stone ring's gate keeps its flank modules off the way's corridor (lay_side(), FIX.765)
SLOT = 4.0                                          # a module's length (LowWallRun.PIECES: 4.0)
MODULE_OVERLAP = 1.08                               # each module this much longer than its slot: at 1.02 the models' bevelled ends left a see-through slit (MAPEDIT.602)
from bake.grid import ROOF_EAVE as EAVE  # noqa: E402  units a roofed neighbour's eaves reach over a side (MapRoof.EAVE): a gate tower keeps clear of them
GATE = {STONE: 7.0, RUINED: 7.0, PALISADE: 5.9}     # the clear width a gate leaves in the ring (the gate model's own width)
# file, length, height, thickness (LowWallRun.PIECES town_wall and palisade; the urgent batch's ruin run)
MODULE = {STONE: ("props/meshy-urgent/Town_Wall_Stone_Module", 4.0, 6.0, 1.4), PALISADE: ("props/meshy-urgent/Palisade_Run_Village", 4.0, 2.4, 0.44),
          "ruin": ("props/meshy-urgent/Ruin_Wall_Run_Mannish", 4.0, 2.03, 0.49)}       # each at its own height: no model is rescaled
TOWER = ("props/meshy-urgent/Town_Wall_Corner_Tower", 9.0)           # LowWallRun.WALL_TOWER: file, height
GATEHOUSE = ("props/meshy-mapedits-c/Tharbad_Gate_Tower", 30.83, 17.5, 23.94)     # file, width, height, depth: the 12k gate tower with a passage
                                                    # (MAPEDIT.485, FIX.540; the user, 2026-11-16: "It has to be high polygon, like 12k models")
TOWER_MARGIN = 1.0                                  # units round a gate tower's footprint that in_tower() counts too (a wall's half thickness and a hand)
GATE_ROOM = (1.3, 16.0, 2)                          # FIX.540: a stone ring's gatehouse stands in the middle of its gate rooms: at most this many
GATEHOUSE_KEPT = frozenset({"11215"})              # the gate rooms whose gatehouse stands (Tharbad north). The user, 2026-11-17, on Tharbad's south gate: "Just get
                                                    # rid of the gate for south gate. And get rid of the gate for any other city that fails. We need a better gate or
                                                    # something. If it works for the N gate - thats about enough." Elsewhere the gate is the ring's opening alone,
                                                    # the wall up to it on both sides, till a better gate model (FEAT ticket)
                                                    # rooms wide (the room's side and the corners the ring turns at; its height in the model's own
                                                    # proportion), a room deep,
                                                    # over at most this many rooms along the way (Outside and Inside the North Gate of Tharbad:
                                                    # half of each, right over the gate between them; the other halves are the ring's walls)
RUIN_SHARE = 0.45                                   # of a ruined ring's modules: the share that is the ruin's low run
LOOK = ["", -1.0, "", [1.0, 1.0, 1.0]]              # the models' own colours (side_frames.RING_LOOK)
SHADE = 2
SIDES = ("west", "north", "east", "south")          # Grid.SIDES: a frame row's wall letters
RING_LETTER = "r"
OPEN_BY = ("waterfront", "sea", "bridge", "bank", "hand")
WALL_SAID = re.compile(r"\b(?:city|town|outer|curtain|defensive)[ -]walls?\b|\bwalls? of the (?:city|town|fortress|citadel)\b|\bramparts?\b|\bbattlements?\b", re.I)
PALISADE_SAID = re.compile(r"\bpalisades?\b|\bstockades?\b", re.I)
RUIN_SAID = re.compile(r"\b(?:ruin\w*|crumbl\w*|broken|collapsed|tumbled|breach\w*)\b[^.]{0,40}\bwalls?\b|\bwalls?\b[^.]{0,40}\b(?:ruin\w*|crumbl\w*|broken|collapsed|tumbled|breach\w*)\b", re.I)
RUIN_DENIED = re.compile(r"\b(?:in (?:good|fine|sound) (?:condition|repair|shape)|well[- ]kept|intact|well maintained)\b", re.I)    # 11541: "Some bricks
                                                    # at the top of the wall crumble, but overall it is in good condition": a sound wall (MAPEDIT.485 shots)
WATERFRONT = re.compile(r"\b(?:coves?|beach(?:es)?|piers?|quays?|docks?|wharf|wharves|jetty|jetties|harbou?rs?|landing|ferry|ferries|ship|deck|gangway)\b", re.I)
OPENING_SAID = re.compile(r"\b(?:openings?|gaps?|breach\w*|way out|ways out|exit|exits|leads? out|open to the)\b", re.I)      # a side's own sentence that states a way out
WET = tuple(cb.WET_TERRAINS) + ("SHALLOW", "WATER", "RAPIDS", "UNDERWATER")
WAY_KINDS = ("opening", "drawn", "open")
OUTSIDE_GATE = re.compile(r"\b(?:outside|before|approaching)\b[^.]*\bgates?\b", re.I)      # a room before a town's gate, outside its wall
GATE_NAMED = re.compile(r"\b(?:inside|outside|under|within)\b[^.]*\bgates?\b", re.I)      # FIX.540: a room the gate itself is (its name)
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
    rect = {r: (float(rows[r][0]), float(rows[r][1]), float(rows[r][0]) + float(rows[r][2]), float(rows[r][1]) + float(rows[r][3]), int(rows[r][4])) for r in rows}

    def meets(a, b):
        ax0, ay0, ax1, ay1, az = rect[a]
        bx0, by0, bx1, by1, bz = rect[b]
        if az != bz:
            return False
        side_x = (abs(ax1 - bx0) < 1e-6 or abs(bx1 - ax0) < 1e-6) and min(ay1, by1) - max(ay0, by0) > 1e-6
        side_y = (abs(ay1 - by0) < 1e-6 or abs(by1 - ay0) < 1e-6) and min(ax1, bx1) - max(ax0, bx0) > 1e-6
        return side_x or side_y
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
    for rid, fact in facts.items():                               # the land's CITY rooms: each cluster of neighbours is one place
        if fact.get("terrain") == CITY and rid not in out["frame"] and "x" in fact:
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
        sky = lambda r: str(rows[r][8]) if len(rows[r]) > 8 else "open"
        member = [r for r in rows if sky(r) != "underground" and (facts.get(r, {}).get("terrain") == CITY or sky(r) == "roofed")]
        open_city = [r for r in member if facts.get(r, {}).get("terrain") == CITY and sky(r) == "open"]
        names = [str((facts.get(r) or {}).get("name") or "") for r in rows]
        if rings:
            member = [r for r in rows if RING_LETTER in str(rows[r][7])]
        elif open_city and (len(member) >= MIN_ROOMS and (len(open_city) >= MIN_SKY or NAMED.search(place) or any(NAMED.search(t) for t in names))
                            or place.startswith("land:") and STATED.get(stated.get(place[5:].split("/")[0], "")) == STONE):
            pass                                                  # settled ground under the sky and rooms round it: a town, a village, a camp (a walled town's road before its gate too)
        elif not open_city and not place.startswith("land:") and (NAMED.search(place) or sum(1 for t in names if NAMED.search(t)) >= 2) \
                and any(sky(r) == "roofed" for r in rows) and sum(1 for r in rows if sky(r) == "open") >= 2:
            member = [r for r in rows if sky(r) != "underground" and facts.get(r, {}).get("terrain") not in WET]      # a camp or village on open ground: every room of it
        else:
            continue
        if not rings and not place.startswith("land:"):
            member = fill_between(rows, facts, member, sky)      # Bree 117619 (FIX.532's shots): an open field between the town's rooms is the town's
            member = [r for r in member if not (OUTSIDE_GATE.search(str((facts.get(r) or {}).get("name") or "")) and max(float(rows[r][2]), float(rows[r][3])) <= GATE_ROOM[0])]     # Outside the North Gate, a passage: before
            # the wall, not in the town. The ring ran out round it, two flank walls standing loose either side of the gatehouse (the user,
            # 2026-11-16: "put the wall in line"); now the wall runs straight past it, the gatehouse in the line over Inside the Gate. A street
            # wider than the gatehouse before the gate (Tharbad's Outside the South Gate 11602, 3 cells) stays the town's: the wall on its far
            # side, the gatehouse in that line over it (lay_side()); out of the town it stood walled twice, its own city wall and the ring
        kind, by = kind_of(place, list(rows), facts, areas, stated, bool(rings), len(member), len(open_city))
        storey = Counter(int(rows[r][4]) for r in (open_city or member)).most_common(1)[0][0] if (open_city or member) else 0
        out["places"][place] = {"kind": kind, "by": by, "rooms": len(member)}
        out["ringed"].update({place} if rings else ())
        out["open"].update(open_city)                            # the town's streets under the sky: what a ring behind a building is shown with
        level = {tuple(float(v) for v in rows[r][:4]) for r in member if len(rows[r]) <= 5 or not float(rows[r][5] or 0.0)}
        for r in member:
            out["town"][r] = place
            if len(rows[r]) > 5 and float(rows[r][5] or 0.0) and tuple(float(v) for v in rows[r][:4]) in level:
                continue                                          # a cellar or an upper room stacked on a room of the town's cell: one ring, the
                                                                  # ground room's (FIX.541's shots: Tharbad's NE tower 11491/11492/116238 laid three)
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
                del out["kind"][r]                                # rooms of the town laid apart with no street among them (Fornost's 3981-3982,
                                                                  # 3945-3946 far west of the town): each stood in a ring box of its own
        for r in member:
            if r not in out["kind"] or rings:
                continue
            x0, y0, x1, y1 = rect[r]
            probes = {"north": (x0, y1, x1, y1 + 0.5), "south": (x0, y0 - 0.5, x1, y0), "east": (x1, y0, x1 + 0.5, y1), "west": (x0 - 0.5, y0, x0, y1)}
            for side, box in probes.items():
                for o in member:
                    if o != r and int(rows[o][4]) < storey and overlap(rect[o], box):
                        out["stacked"].add("%s:%s" % (r, side))   # the town goes on below across the side (a bridge over a street, 11526 over
                        break                                     # 11575); a room above (a tower's roof, an upper floor, a roof's fall
                                                                  # 11585-11588) leaves the side on the outline: Tharbad's NE tower stood outside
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
            near = [o for o in left if min(a[2], rects[o][2]) - max(a[0], rects[o][0]) > -1e-6 and min(a[3], rects[o][3]) - max(a[1], rects[o][1]) > -1e-6]
            for o in near:
                left.discard(o)
                walk.append(o)
        if not group & streets:
            out += sorted(group)
    return out


def overlap(a, b, eps=1e-6):
    return min(a[2], b[2]) - max(a[0], b[0]) > eps and min(a[3], b[3]) - max(a[1], b[1]) > eps


def exception(e, here, there, side, closure, fact, across):
    """Why a side of the outline carries no ring ("" : it does). The user, 2026-11-15: "It is in general always a ring, except for exceptions:
    piers, harbours, ferries, places where descriptions literally state, that there is some opening and exit out": a side the edge table
    leaves open by a stated reason (`open_by`), a pier's, quay's, harbour's, ferry's or ship's room (its name), a side whose own sentence
    states an opening or a way out. Nothing else: the sea or a river beside a town is no exception (the wall stands on the shore)."""
    if (closure or {}).get("open_by") in OPEN_BY:
        return str(closure["open_by"])
    if WATERFRONT.search(fact.get("name") or ""):
        return "waterfront"
    if e.get("kind") in NO_EXIT and OPENING_SAID.search(cb.side_sentences(fact.get("text"), side)):
        return "opening"
    return ""


HAND_BUILT = ("drystone_wall", "ruined_wall", "fence", "hedgerow")     # a hand line's built kinds (side_hand.HAND_KINDS): the ring still stands behind them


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
    files = [m[0] for m in MODULE.values()] + [TOWER[0], GATEHOUSE[0], "Palisade_Gate"]
    return any(f in str(p.mesh) for f in files)


def hand_open(hand, room, side, e):
    """"hand" where a hand line (data/overlays/sides_hand.json, side_hand.hand_sides()) gives the side of the outline a natural kind (rock, a
    shore, a cliff, reeds) and the side has no way: the hand chose its look, the town's wall does not stand there (MAPEDIT.914, the user,
    2026-11-17, at the Grey Havens' Rocky Crag 1619: "this and i think all western rooms shall have no walls"; "still walls" on 2026-11-20,
    when the frames' sides read no hand line at all). A built kind (a wall, a fence) keeps the ring behind it; "" otherwise."""
    given = (hand or {}).get((room, side))
    return "hand" if given and given[0] not in HAND_BUILT and e.get("kind") in NO_EXIT else ""


def plan(world, edges):
    """{edge key: {"room", "side", "kind", "why" ("" or why no ring stands), "gate" (a way out), "ruined", "roofed", "out" (+1: the ring stands
    on face a's normal side, -1 the other)}} of the outline's sides among `edges`, for world["ring"] (towns()); {} with none."""
    ring = world.get("ring") or {}
    kinds, town, lettered, stacked = ring.get("kind") or {}, ring.get("town") or {}, ring.get("sides") or {}, ring.get("stacked") or ()
    if not kinds:
        return {}
    every = dict(world.get("plates") or {}, **world["rooms"])
    frame_of = ring.get("frame") or {}
    outside = {}
    for place in {town[r] for r in world["rooms"] if r in kinds}:
        outside[place] = Outside([rect_of(world["rooms"][r]) for r in world["rooms"] if town.get(r) == place])
    out = {}
    for e in edges:
        da = e.get("dir_a")
        if da not in cb.SIDES:
            continue
        faces = [(e.get("a"), e.get("b") or e.get("across"), da, e.get("closure_a"), e.get("kit_a"), 1)]      # a way laid by one face (side_portals.one_face()) names its room across
        if e.get("b"):
            faces.append((e["b"], e.get("a"), e.get("dir_b") or cb.OPPOSITE[da], e.get("closure_b"), e.get("kit_b"), -1))
        for here, there, side, closure, kit, sign in faces:
            if here not in kinds or here not in world["rooms"] or e["key"] in out or here in (world.get("aloft") or ()):
                continue                                          # (a room up a tree: its side is its canopy, no ring in the air)
            tag = "%s:%s" % (here, side)
            if town.get(here) in (ring.get("ringed") or ()):
                if tag not in lettered and not (e.get("kind") in WAY_KINDS and (ring.get("gates") or {}).get(here, ("",))[0] == side):
                    continue                                      # a palisaded settlement: the lettered sides and its one front way
            elif there and town.get(there) == town.get(here) or tag in stacked and not (e.get("kind") in WAY_KINDS and there) \
                    or not outside[town[here]].beyond(cb.stretch_of(world["rooms"], e), cb.SIDES[side]):
                continue                                          # no outline: the town's own rooms, or a yard they enclose, lie beyond (a way out
                                                                  # under a room of another storey is still the gate: FIX.540, Fornost)
            fact = every[here]
            why = exception(e, here, there, side, closure, fact, every.get(there or "")) or hand_open(world.get("hand_sides"), here, side, e)
            into = e.get("kind") in WAY_KINDS and there and frame_of.get(there, "") not in ("", frame_of.get(here, ""))
            # a way into a place of the town entered apart (a house, a cellar): no gate of the ring, but the ring stands on the side (its way's
            # corridor kept clear, clear()); before 2026-11-16 the side had no ring at all and Fornost's north stood open (the user: "holes")
            kind = kinds[here]
            # a way through the ring is its gate in a whole wall, never a breach (FIX.765, decided by Fable 2026-12-02 at Fornost's 3902 west:
            # "a DOOR way through a town ring is the ring's gate, never a ruin_breach")
            ruined = kind == STONE and bool(RUIN_SAID.search(text_of(fact))) and not RUIN_DENIED.search(text_of(fact)) and e.get("kind") not in WAY_KINDS
            out[e["key"]] = {"room": here, "side": side, "kind": kind, "why": why, "gate": e.get("kind") in WAY_KINDS, "into": bool(into), "ruined": ruined,
                             "roofed": bool((kit or {}).get("roofed")), "out": sign}
            if into:
                out[e["key"]]["front"] = front_of(e, here)
            if there and (every.get(there) or {}).get("terrain") in WET:
                out[e["key"]]["no_tower"] = True                  # a way out into the water (a pond, a shore: Grey Havens' Small Cove 1714 and Small Beach
                                                                  # 1770, m1115aw's shots): a gap in the wall, no gatehouse standing in the shallows
    return out


def front_of(e, room):
    """(along, width, depth) units of the building model a front way `e` from `room` stands beyond its side (bake/building_fronts.py: a
    hut, house, tower or chapel drawn as a model, its front on the side line, its footprint outside), or None (no such model, or a hand set
    it inside the room). The ring goes round that footprint, never between the town and the building it enters (the user, 2026-11-16, at
    the Dunland camp's hide hut 12858: "cut off the village like twice", a wall and the palisade across the way)."""
    from bake import building_fronts as bf
    front = bf.beyond(e, room)
    if front is None:
        return None
    width, depth = bf.size_of(front)
    return float((front.get("hand") or {}).get("along", 0.0)), width, depth


def rect_of(room):
    """(west, south, east, north) of a world's room on the lattice coarse_bodies.corners_of() reads."""
    (x0, y1), (x1, _) = cb.corners_of(room, "north")
    (_, y0), _ = cb.corners_of(room, "south")
    return (min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1))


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
    st = cb.stretch_of(world["rooms"], e) if e.get("a") in world["rooms"] or e.get("b") in world["rooms"] else None
    if st is None:
        return None
    return P.plan_to_world(st[0]), P.plan_to_world(st[1])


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
                dot = away[0] * o[0] + away[1] * o[1]            # the other run leaves the corner along this side's way out (+1) or back from it (-1)
                if dot < -0.9:
                    turn = 1.0                                    # outwards: a room's own corner
                    corners.setdefault((round(pt[0], 2), round(pt[1], 2)), {})[key] = o
                elif dot > 0.9 and turn == 0.0:
                    turn = -1.0                                   # inwards: the ring turns round a room beside
            both.append(turn)
        out[key] = tuple(both)
    return out, corners


def place(P, g, file, role, X, Y, out, size, foot):
    """One model as a Piece of side `g` at world (X, Y), its back turned to `out` (the way out of the town), `size` (along, height, depth)."""
    lo, hi = sk.box(file)
    native = [max(h - l, 0.01) for l, h in zip(lo, hi)]
    scale = [size[i] / native[i] for i in range(3)]
    ox, oz = out[0], -out[1]                                      # the window's x, z
    turn = math.atan2(ox, oz)                                     # CaveKit.facing()
    mid = (-(lo[0] + hi[0]) / 2.0 * scale[0], -lo[1] * scale[1], -(lo[2] + hi[2]) / 2.0 * scale[2])
    mx = mid[0] * math.cos(turn) + mid[2] * math.sin(turn)
    mz = -mid[0] * math.sin(turn) + mid[2] * math.cos(turn)
    u, v = g.uv(X, Y)
    p = sk.piece(P, g, sk.mesh_name(file), role, u, v, size[0], size[1], turn, sk.look_of(LOOK), SHADE, foot + mid[1], False)
    p.x, p.y = X + mx, Y - mz
    return p


def register():
    """The ring's models in the kits table (side_kits.PROPS: each at a size of its own)."""
    for file, _, _, thick in MODULE.values():
        sk.PROPS[file] = round(thick / max(sk.box(file)[1][2] - sk.box(file)[0][2], 0.01), 4)
    sk.PROPS[GATEHOUSE[0]] = round(GATE_ROOM[1] / max(sk.box(GATEHOUSE[0])[1][2] - sk.box(GATEHOUSE[0])[0][2], 0.01), 4)      # the gate room's depth (FIX.540)
    sk.PROPS[TOWER[0]] = 0.0


def gate_cut(row, kind, wide, k):
    """FIX.922 slice 5 (the user: "the door does not quite fit the opening"): the opening a ring's gate with no gate model and no gatehouse cuts
    in the ring, as the way's opening (side_pieces.cut_of() reads it, way_records.set_walls() writes it once): {width, height, shape "open"}:
    the gap `wide` between its flanks, as tall as the lower flank module (a ruined ring's broken run where it is ruined; MODULE), open to the
    top (no lintel). A gate model or a gatehouse is a model's opening, not this one: None."""
    tall = MODULE["ruin"][2] if row.get("ruined") else MODULE[PALISADE if kind == PALISADE else STONE][2]
    return {"width": round(float(wide), 2), "height": round(float(tall) * float(k), 2), "shape": "open"}


def course_cut(pieces, wide):
    """FIX.922 slice 5: the opening a hedge, fence or low-wall ring's gate cuts: the way's gap `wide`, as tall as the tallest piece of the
    course laid beside it, open to the top; None where nothing stood (no seat: the way stays unowned, a T8 failure, never a leaf in nothing)."""
    tall = max((float(p.h) for p in pieces if float(getattr(p, "h", 0.0) or 0.0) > 0.0), default=0.0)
    return {"width": round(float(wide), 2), "height": round(tall, 2), "shape": "open"} if tall > 0.0 else None


def lay_side(P, world, e, row, g, ends, ground, ways, gate_model=None, gate_rooms=1, chain=(), roofs=frozenset()):
    """The ring's pieces of one side of the outline (`row`: plan()'s) on side frame `g`. `ends`: ends_of()'s
    pair; `ways`: the corridors near (side_pieces.corridors_near()); `chain`: the gate's room and the rooms inward along its way, `roofs` the
    roofed rooms (a gatehouse keeps clear of the eaves of the room behind it)."""
    from bake import side_checks as chk
    import numpy as np
    register()
    k = P.sm.scale_of(world, e)
    out = (g.nx * row["out"], g.ny * row["out"])
    off = OUT * k * row["out"]
    kind = row["kind"]
    if kind in COURSE:
        if row.get("front"):                                      # round a building model beyond the side (front_of()), as lay_side's own runs below
            far = row["out"] * (OUT * k + row["front"][2])
            legs = ((g.xy(0.0, off), g.xy(0.0, far), (-g.dx, -g.dy)), (g.xy(0.0, far), g.xy(g.L, far), out), (g.xy(g.L, far), g.xy(g.L, off), (g.dx, g.dy)))
            return clear([p for a, b, o in legs for p in lay_course(P, e, g, kind, o, 0.0, ground, (a, b))], ways, ground)
        laid = lay_course(P, e, g, kind, out, off, ground)
        ps = clear(laid, ways, ground)
        if laid and not ps and clear(laid, [w for w in ways if not w.get("bridge")], ground):
            row["bridge_held"] = True                             # every stone stood in a bridge's way (T9): the bridge's exception, not "no ground"
        if row["gate"]:
            # FIX.922 slice 5 (B, Fable 2026-12-05: "no leaf in nothing; the line's owner lays the seat course"): a hedge, fence or low-wall
            # ring's gate is its course with the way's gap (clear() keeps the way's corridor), and that gap is the way's opening (course_cut());
            # it laid nothing before (Bree's west gate 117094, 1919's fence), so the leaf stood in nothing. place_rings() takes it only where
            # the city holds the key (nobody else lays it).
            from bake import side_checks as chk
            own = [w for w in ways if w.get("key") == e["key"]]
            wide = max(float(own[0].get("w") or 0.0) if own else 0.0, chk.CLEAR_WAY * k)
            row["cut"] = course_cut(ps, wide)
        return ps
    reach = [OUT if t > 0 else min(OUT - MODULE[PALISADE if kind == PALISADE else STONE][3] / 2.0, INWARD_MOST) if t < 0 else 0.0 for t in ends]
    lo, hi = -ends[0] * reach[0] * k, g.L + ends[1] * reach[1] * k      # outwards: to the corner of the two lines; inwards: into the body of the run it meets
    spans, pieces = [(lo, hi)], []
    if row["gate"] and (not row.get("into") or kind in (STONE, RUINED)):     # a way into a place entered apart: a palisade ring runs whole, clear() keeps its way;
        # a stone ring stands its gate in a whole wall there too (FIX.765, Fable 2026-12-02: Fornost's 3902 west into the ruins' instance): the
        # corridor's clear() took two whole modules out (102572 N: a hole 7.7 wide beside a way 2.9 wide)
        own = [w for w in ways if w["key"] == e["key"]]       # (FIX.541's shots: Tharbad 11493's hole plugged by the dungeon's way-in model)
        at = own[0]["u"] if own and "u" in own[0] else g.L / 2.0
        wide = (float((gate_model or {}).get("width") or 0.0) or GATE[kind]) * k
        if not gate_model and kind in (STONE, RUINED):
            # FIX.765 (Fable, 2026-12-02: the gate in a whole wall): a stone ring's gate with no gate model is as wide as its way (its own
            # corridor's width, else the clear way), the wall run up to its frame (a gatehouse, below, widens it again); at GATE wide its flanks
            # left the way's run bare (T8) once the side's own course stood down under the ring (Fornost 102572 N, 3851 W, 108503 E)
            # (the clear way at least, and the reach a module's overlap (MODULE_OVERLAP) and a hand take past its slot, each side: the flanks
            # stand clear of the way's corridor, T3, and run to its frame, T8)
            way = max(float(own[0].get("w") or 0.0) if own else 0.0, chk.CLEAR_WAY * k)
            wide = min(wide, way + 2.0 * (SLOT * k * (MODULE_OVERLAP - 1.0) / 2.0 + GATE_EDGE * k))
        room = not gate_model and kind in (STONE, RUINED) and not row["ruined"] and not row.get("into") and not row.get("no_tower") \
            and bool(GATEHOUSE_KEPT & ({row["room"]} | set(chain)))       # FIX.540, the user 2026-11-17: the gatehouse only where it works (Tharbad north)      # a way into a place entered apart: the gap alone, no gatehouse (FIX.541)
        if room and g.L > GATE_ROOM[0] * cb.CELL * k + 1e-6:     # the outer gate room is a street along the wall, wider than the gatehouse (Tharbad's
            gate_rooms = 1                                        # Outside the South Gate 11602, 3 cells): the tower stands in the wall line over it, not a
                                                                  # room in, behind a tower-wide hole (m1115aw's shots, 2026-11-16); a passage (11215) keeps it
        if room:                                                  # FIX.540 (the user, 2026-11-14: "The gate is the whole room"): the gatehouse is
            eave = [EAVE * k if ends[i] == 0 else 0.0 for i in (0, 1)]       # the gate room's front, as wide as the room's side, clear of a roofed
            wide = max(wide, min(hi - lo - eave[0] - eave[1], GATE_ROOM[0] * cb.CELL * k))      # neighbour's eaves where the line runs on (Fornost)
        at = min(max(at, lo + wide / 2.0), hi - wide / 2.0) if hi - lo > wide else (lo + hi) / 2.0
        tuck = TUCK * wide if room else 0.0                       # the flanks run into the gatehouse's sides, narrower at the foot than its battlements
        row["cut"] = gate_cut(row, kind, wide, k) if not gate_model and not room else None      # FIX.922 slice 5: the gap this ring cuts is the way's opening
        spans = [(a, b) for a, b in ((lo, at - wide / 2.0 + tuck), (at + wide / 2.0 - tuck, hi)) if b - a > 0.05]      # (m1115bb's shots: paving past it)
        deep = GATE_ROOM[1]                                       # the depth the kits table draws it at (register()), as a module's thickness
        X, Y = g.xy(at, off)
        foot = float(np.min(ground.at(*zip(*[g.xy(at + t * wide, off) for t in (-0.4, 0.0, 0.4)])))) - SINK * k
        if gate_model and gate_model.get("path"):
            sk.PROPS[str(gate_model["path"])] = round(float(gate_model["depth"]) / max(sk.box(str(gate_model["path"]))[1][2] - sk.box(str(gate_model["path"]))[0][2], 0.01), 4)
            pieces.append(place(P, g, str(gate_model["path"]), "kit_door", X, Y, out, (wide, float(gate_model["height"]) * k, float(gate_model["depth"])), foot))
        elif room:                                                # a room deep, in the middle of the gate's rooms (the user, 2026-11-16: "It shall
            trim = EAVE * k if len(chain) > gate_rooms and chain[gate_rooms] in roofs else 0.0      # a roofed room behind: the tower a roof's eave
            deep -= trim                                          # shallower, its front on the same line (Fornost 3855: the roof north of the gate cut into it)
            X, Y = g.xy(at, -row["out"] * (cb.CELL * k * 1.5 - trim / 2.0) if gate_rooms > 1 else off - row["out"] * (deep - MODULE[STONE][3]) / 2.0)      # one room:
                                                                  # its front on the ring's line, flush with the flanks (m1115bb's shots: half a cell in, open in front)      # a one-room gate: over the room (Fornost 3855's inner door went)      # on the inner gate room ("the gate should sit closer to the south")
            pieces.append(place(P, g, GATEHOUSE[0], "kit_door", X, Y, out, (wide, wide * GATEHOUSE[2] / GATEHOUSE[1], deep), foot))      # The gate should be right below the gate")
            row["tower"] = (X, Y, g.dx, g.dy, g.nx, g.ny, wide, deep, pieces[-1], gate_rooms)      # on Inside the Gate where the gate is two rooms (the
                                                              # outer one only walls), else over the one room's way out; nothing else stands in it (in_tower(), tower_spans())
    def course(p0, p1, facing, tag=""):
        """The ring's modules from world point p0 to p1, their backs to `facing`."""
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
                continue                                          # no wall stands in the water
            which = "ruin" if row["ruined"] and unit(e["key"] + tag, "ruin", i) < RUIN_SHARE else PALISADE if kind == PALISADE else STONE
            file, _, tall, thick = MODULE[which]
            X, Y = at(u)
            foot = float(np.sort(np.asarray(ground.at(xs, ys), float))[1])     # the second lowest of five: one sample in a cut (a stair's hole, a cellar's
            pieces.append(place(P, g, file, "kit_wall", X, Y, facing, (each * MODULE_OVERLAP, tall * k, thick), foot - SINK * k))   # mouth) sank a whole module (Tharbad 11529/11491's low steps)
    if row.get("front"):                                          # a building drawn as a model beyond the side (front_of()): the ring goes round its
        far = row["out"] * (OUT * k + row["front"][2])           # footprint, out from the side's ends and behind it, the way into it inside the ring
        course(g.xy(lo, off), g.xy(lo, far), (-g.dx, -g.dy), "<")
        course(g.xy(lo, far), g.xy(hi, far), out, "^")
        course(g.xy(hi, far), g.xy(hi, off), (g.dx, g.dy), ">")
        return clear(pieces, ways, ground)
    for a, b in spans:
        course(g.xy(a, off), g.xy(b, off), out)
    return clear(pieces, ways, ground)


def gate_rooms(world, row, across):
    """How many rooms deep a stone ring's gatehouse is (FIX.540): the gate's own room, and the rooms inward along the way while the room's
    name says it is the gate too (Outside the North Gate of Tharbad, then Inside the North Gate), at most GATE_ROOM[2]."""
    kinds = (world.get("ring") or {}).get("kind") or {}
    every = dict(world.get("plates") or {}, **world["rooms"])
    n, here = 1, row["room"]
    while n < GATE_ROOM[2]:
        there = across.get((here, cb.OPPOSITE[row["side"]]))
        if not there or there not in kinds or not GATE_NAMED.search(str((every.get(there) or {}).get("name") or "")):
            break
        n, here = n + 1, there
    return n if GATE_NAMED.search(str((every.get(row["room"]) or {}).get("name") or "")) else 1


def lay_course(P, e, g, kind, out, off, ground, line=None):
    """A hedge, fence or low-wall ring's pieces of one side: the side pass's own course of that kind (side_pieces.lay_course(), a town's
    hedge as side_bodies.lay_hedge()) on the ring's line, standing on the ground, none in the water. `kind`: a ring's (COURSE) or a course kind of
    the side pass (side_pieces.SPEC: a city's own way's closure, own_ways())."""
    import random
    p, q = line or (g.xy(0.0, off), g.xy(g.L, off))             # `line`: the two world points of a run off the side (round a building's model)
    if math.hypot(q[0] - p[0], q[1] - p[1]) < 0.05:
        return []
    half = P.ENCLOSURE_BAND / 2.0
    tag = "" if line is None else "%.0f,%.0f" % p
    line = P.Geo(g.key, p, q, out, -half, half, P.sc.run_course(g.key + "#ring" + tag, 1, P.ENCLOSURE_BAND))
    rng = random.Random(zlib.crc32((g.key + "|ring" + tag).encode()))
    ps = P.sb.lay_hedge(P, line, rng, e) if kind in ("hedge", "hedgerow") else P.lay_course(line, rng, COURSE.get(kind, kind), 0.0, line.L)      # a ring's kind, or the side pass's (own_ways())
    ps, _ = P.stand(ground, ps)
    ps = P.stack_walls(line, ps)
    ps, _ = P.sw.out_of_water(ps, ground)
    return ps


def own_ways(P, world, own, by_key, sides, rows, ground, index, counts):
    """FIX.933 (Fable, 2026-12-05: "no leaf in nothing; the line's owner lays the seat course"; "the city's own wall lays the course and carries
    the opening ... the city holds the key, so the city is the owner"): the seat of every way the city keeps (`own`, side_city.own_keys()) whose
    row hangs a leaf (side_pieces.leaf_way()) where nothing else of the city stands: no ring on its side (`rows`, plan(): a ring row whose ring
    stands lays its gate, lay_side()) and no doorway piece (the edge's `doorway` names its opening). The city lays there the course its edge's
    closure names (the side record's course, side_pieces.course_kind(): a fence, a hedge, rock) on the side's line, the way's gap kept (clear()
    on its corridor, way_apart() where its face laid none), as a course ring's gate (lay_side()); that gap is the way's opening (course_cut()).
    Before, nothing was laid there (side_pieces.run(): the city's key, CITY_DRAWN) and face.wall read `course:city`: a leaf in nothing (115146 N,
    115198 S, 13228 E). Returns {"pieces": {pseudo key: ps}, "geos": {pseudo key: g}, "apart": {key: pseudo key}, "cuts": {key: cut}}: the
    pieces under ring_key() of the way's room in this pass's world (shown with it, whatever frame the other face stands in), no cut where
    nothing stood (face_walls() then reads no seat: a T8 failure, never a leaf in nothing)."""
    from bake import side_checks as chk
    out = {"pieces": {}, "geos": {}, "apart": {}, "cuts": {}}
    rooms = world["rooms"]
    for key in sorted(own):
        e = by_key.get(key)
        if e is None or e.get("dir_a") not in cb.SIDES or (key in rows and not rows[key]["why"]) or ((e.get("doorway") or {}).get("opening")) \
                or not P.leaf_way(world, e):
            continue
        rec = sides.get(key) or {}
        kind = P.course_kind(rec) if ("blocker" in rec or "enclosure" in rec or P.sb.body_of(rec)) else ""
        seg = segment(P, world, e)
        if not kind or seg is None:
            counts["city_ways_no_course"] += 1
            continue
        room = e["a"] if e.get("a") in rooms else e.get("b")
        n = cb.SIDES[e["dir_a"]]
        g = P.Geo(key, seg[0], seg[1], n, -P.ENCLOSURE_BAND / 2.0, P.ENCLOSURE_BAND / 2.0, P.sc.run_course(key, 1, P.ENCLOSURE_BAND))
        k = P.sm.scale_of(world, e)
        width = P.window_width(world.get("way_sides") or {}, e)
        ways = P.corridors_near(index, *P.box_of(g))
        mine = [w for w in ways if w.get("key") in (key, "%s:%s|" % (e.get("a"), e["dir_a"]))]
        if not mine:
            mine = [way_apart(P, g, key, width)]
            ways = ways + mine
        ps = clear(lay_course(P, e, g, kind, n, 0.0, ground), ways, ground)
        cut = course_cut(ps, max(float(mine[0].get("w") or 0.0), chk.CLEAR_WAY * k))
        counts["city_ways_laid"] += 1 if ps else 0
        if not ps:
            continue
        nth = 0
        while ring_key(room, nth, "way") in out["pieces"]:
            nth += 1
        fk = ring_key(room, nth, "way")
        out["pieces"][fk], out["geos"][fk], out["apart"][key] = ps, g, fk
        if cut:
            out["cuts"][key] = cut
    return out


def way_apart(P, g, key, width=2.4):
    """A corridor (side_pieces.exit_way()'s record) across the middle of side `g` for a way into a place of the town entered apart whose face
    laid none (the client's kit door, a secret's leaf): the ring runs whole over the side but clear() keeps this way, as it keeps a corridor's
    (batch D4, decision 2: a ring never crosses a way; Tharbad 11492 east had the ring's modules over its door)."""
    return dict(P.exit_way(g, g.L / 2.0, width), key=key, to="")      # the one window (side_pieces.exit_way())


def shared_ways(world, row, edges):
    """The keys of the ways out of the rooms drawn on the same rectangle as ring row `row`'s room, on its side (decision 10, batch D4b, decided
    by Fable 2026-11-26): the ring yields to every door of every room on a shared rectangle, whoever draws the door (the bake or the client). Tharbad's
    tower 11491, its cellar 11492 and 116238 stand on one rectangle; the ring of 11491's east stood its town-wall module over 11492's door east
    to the Dungeons of Tharbad 11696. `edges`: the storey's (world["storey_edges"], every deck's: a cellar's floor is its own deck)."""
    rooms = world.get("rooms") or {}
    here = rooms.get(row["room"])
    if here is None:
        return []
    rect = rect_of(here)
    if not any(r != row["room"] and all(abs(u - v) < 1e-3 for u, v in zip(rect_of(rooms[r]), rect)) for r in rooms_near_rect(rooms, rect)):
        return []       # no other room on this rectangle: no way of one (the scan below finds the same nothing)
    out = []
    for e in list(world.get("storey_edges") or ()) + list(edges):
        if e.get("kind") not in WAY_KINDS or e["key"] in out:
            continue
        for room, side in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b") or cb.OPPOSITE.get(e.get("dir_a"), ""))):
            if room and room != row["room"] and side == row["side"] and room in rooms \
                    and all(abs(u - v) < 1e-3 for u, v in zip(rect_of(rooms[room]), rect)):
                out.append(e["key"])
                break
    return out


_RECTS = {}        # id(rooms) -> (rooms, its size, {floor(west): [room]}): rooms_near_rect()'s index (one world a process, as coarse_bodies._NEAR)


def rooms_near_rect(rooms, rect):
    """The rooms whose rectangle's west lies within one unit of `rect`'s: the only ones shared_ways() can find on the same rectangle."""
    held = _RECTS.get(id(rooms))
    if held is None or held[0] is not rooms or held[1] != len(rooms):
        index = {}
        for rid, r in rooms.items():
            index.setdefault(int(math.floor(rect_of(r)[0])), []).append(rid)
        held = _RECTS[id(rooms)] = (rooms, len(rooms), index)
    f = int(math.floor(rect[0]))
    return [rid for k in (f - 1, f, f + 1) for rid in held[2].get(k, ())]


def clear(pieces, ways, ground):
    """`pieces` without those that stand in a way's corridor (verify()'s T3; a gate's own piece is the way's), each way at its own clear height:
    a bridge's deck and approaches at BRIDGE_CLEAR_H (T9, side_pieces.bridges_of()), as side_pieces.clear_ways() and verify() read them. Before
    2026-12-05 every way was cleared at CLEAR_H, so a course's tuft stood on a bridge's approach (bridge:2434, the FIX.922 slice 5 trial)."""
    from bake import side_checks as chk
    import numpy as np
    keep = []
    for p in pieces:                                              # a way's corridor stays clear (verify()'s T3): the side's own gate's, another room's
        hit = p.role != "kit_door" and any(len(chk.corridor_hits(np.array([p.x]), np.array([p.y]), np.array([p.wr]), np.array([p.h]), np.array([p.z]), ground.at,
                                                                  w["cx"], w["cy"], w["ax"], w["ay"], w["hw"], w["hl"], w.get("h", chk.CLEAR_H))) for w in ways)
        if not hit:
            keep.append(p)
    return keep


SHORE_BEYOND = 3.0                                   # units past the ring's line where open_shore() looks for the water
WALL_NAMED = re.compile(r"\bwalls?\b|\bramparts?\b|\bbattlements?\b", re.I)
COMPOUND_SIDE = re.compile(r"\b(?:north|south)-?(?:east|west)(?:ern)?\b", re.I)     # "the north-east corner of the city wall" (1612) names no wall to the north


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
    if WALL_NAMED.search(cb.side_sentences(COMPOUND_SIDE.sub("corner", fact.get("text") or ""), row["side"])):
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
        from bake.side_pieces import CELL
        px = np.floor((np.asarray(xs, float) / CELL - (ground.west - 0.5)) * ground.per).astype(np.int64)
        py = np.floor(((ground.north + 0.5) - np.asarray(ys, float) / CELL) * ground.per).astype(np.int64)
        inside = (px >= 0) & (px < land.shape[1]) & (py >= 0) & (py < land.shape[0])
        wet |= inside & land[np.clip(py, 0, land.shape[0] - 1), np.clip(px, 0, land.shape[1] - 1)]
    return wet


def plan_ring(P, world, edges, by_key, geos, ground, index, held, counts):
    """The rings of `world`, laid as candidates BEFORE the side pass's keys (FIX.793 S4b, option (A); ADR 0234): no side's pieces are read
    or written here. Returns the ring's plan R: {"result": {"plan": plan(), "laid": [], "flanks": [], "apart": {}, ...}, "stones": {key:
    (ps before the towers, the ring's stones, g)}, "towers", "gate_side" (the keys on a gate tower's side: its footprint is the tower's, the
    side keeps its kit door alone), "tower_rooms" (the other sides of the gate's rooms: the tower's footprint a span they lay round,
    tower_spans()), "gate_yield" (a stone ring's gate side: the side lays no enclosure course under the ring's gate)}. place() then decides,
    with the sides' candidates, which ring stands where; tower_spans() gives the footprint as spans. `held`: sides another drawer shows before
    laying (a bridge, a mouth: no ring)."""
    more = [e for e in world.get("ring_edges") or () if e["key"] not in by_key]      # a frame's storey: its rooms' edges the storey does not lay, its ways out to the land among them (side_frames.lay_storey())
    edges, by_key = list(edges) + more, dict({e["key"]: e for e in more}, **by_key)
    rows = plan(world, edges)
    result = {"plan": rows, "laid": [], "flanks": [], "apart": {}, "towns": header_towns(world), "ring_town": (world.get("ring") or {}).get("town") or {}}
    gem_pieces, gem_geos = {}, {}
    result["gems"] = lay_gems(P, world, gem_pieces, gem_geos, ground, index, counts)
    R = {"result": result, "stones": {}, "towers": [], "gate_side": set(), "tower_rooms": {}, "gate_yield": set(), "rows": rows, "by_key": by_key,
         "edges": edges, "gem_pieces": gem_pieces, "gem_geos": gem_geos, "segs": []}
    if not rows:
        return R
    gates = (world.get("ring") or {}).get("gates") or {}
    segs = {}
    for key, row in rows.items():
        if row["why"]:
            continue
        seg = segment(P, world, by_key[key])
        if held.get(key) in ("bridge", "mouth") or seg is None:
            row["why"] = held.get(key) or "no line"              # a bridge's deck or a cave's mouth is that side (another drawer's); a side with no line in this world
            continue
        n = cb.SIDES[by_key[key]["dir_a"]]
        if open_shore(P, world, by_key[key], row, seg, (n[0] * row["out"], n[1] * row["out"]), ground):
            row["why"] = "shore"                                  # a harbour town's side on the water: open, the ring ends at the shore (FIX.545)
            continue
        segs[key] = (seg[0], seg[1], (n[0] * row["out"], n[1] * row["out"]))
    ends, corners = ends_of(segs)
    roofed = {r["room"] for r in rows.values() if r["roofed"]}
    beside = {}
    for e in edges:
        other = e.get("b") or e.get("across")                     # a way laid by one face (side_portals.one_face()) names its room across: the
        if e.get("a") and other:                                  # Dunland camp's shelter is beside the camp (FIX.536's shots: no ring shown)
            beside.setdefault(e["a"], set()).add(other)
            beside.setdefault(other, set()).add(e["a"])

    def shown_with(room):
        """The room a ring's pieces behind building `room` are shown with: a street of the town beside it (the game draws a side's pieces
        with its rooms, and from far a roofed room is its roof alone), else the room."""
        kinds = (world.get("ring") or {}).get("kind") or {}
        town = (world.get("ring") or {}).get("town") or {}
        streets = (world.get("ring") or {}).get("open") or ()
        walk, seen = [room], {room}
        while walk:                                               # the nearest street through the town's roofed rooms, in this frame or
            nxt = []                                              # across
            for r in walk:                                        # 
                near = sorted(o for o in beside.get(r, ()) if o in kinds and o not in roofed and (o in world["rooms"] or o in streets))
                if near:
                    return near[0]
                nxt += [o for o in sorted(beside.get(r, ())) if o not in seen and town.get(o) == town.get(room)]
                seen.update(nxt)
            walk = nxt
        return room

    roofs = {e.get(f) for e in edges for f, kf in (("a", "kit_a"), ("b", "kit_b")) if e.get(f) and (e.get(kf) or {}).get("roofed")}
    across = {}
    for e in edges:
        if e.get("a") and e.get("b") and e.get("dir_a") in cb.SIDES:
            across[(e["a"], e["dir_a"])] = e["b"]
            across[(e["b"], e.get("dir_b") or cb.OPPOSITE[e["dir_a"]])] = e["a"]
    R["shown_with"], R["ends"] = shown_with, ends
    towers = {}
    for pt, sides in sorted(corners.items()):                    # a stone ring's tower where it turns outwards: the corner's first side lays it
        keys = sorted(sides)
        if len(keys) != 2 or any(k not in ends or rows[k]["kind"] != STONE or rows[k]["ruined"] or rows[k]["gate"] for k in keys):
            continue
        if any(ends[k] == (1.0, 1.0) for k in keys):
            continue                                              # a jog one room wide (the ring turns outwards at both its ends): no tower each 16 units
        o = (sides[keys[0]][0] + sides[keys[1]][0], sides[keys[0]][1] + sides[keys[1]][1])
        towers.setdefault(keys[0], []).append((pt, o, any(rows[k]["roofed"] for k in keys)))
    towered = set()
    for key in sorted(segs):                                      # one gate tower a room (Grey Havens 1714: ways out on three sides stood three
        if rows[key]["gate"] and not rows[key].get("no_tower"):  # towers in one room, FIX.535's shots): the first gate's, the others a gap alone (a way
            rows[key]["no_tower"] = rows[key]["room"] in towered  # into the water has none, plan())
            towered.add(rows[key]["room"])
    for key in sorted(segs):
        row, e = rows[key], by_key[key]
        g = geos.get(key)
        if g is None:
            p, q, _ = segs[key]
            g = P.Geo(key, p, q, cb.SIDES[e["dir_a"]], -P.ENCLOSURE_BAND / 2.0, P.ENCLOSURE_BAND / 2.0, P.sc.run_course(key, 1, P.ENCLOSURE_BAND))
        ways = P.corridors_near(index, *P.box_of(g))
        if row["gate"] and row.get("into") and not any(w.get("key") in (key, "%s:%s|" % (row["room"], row["side"])) for w in ways):
            ways = ways + [way_apart(P, g, key)]     # batch D4 (decision 2): the way's corridor, where its face drew none (the client's kit door, 11492 east)
        for other in shared_ways(world, row, edges):  # decision 10 (batch D4b): a door of another room on the same rectangle, whoever draws it
            if not any(w.get("key") in (other, "%s:%s|" % (other.split("|")[0].split(":")[0], row["side"])) for w in ways):
                ways = ways + [way_apart(P, g, other)]
        model = gates.get(row["room"], ("", None))
        chain = [row["room"]]
        while row["gate"] and len(chain) < 4 and across.get((chain[-1], cb.OPPOSITE[row["side"]])):
            chain.append(across[(chain[-1], cb.OPPOSITE[row["side"]])])
        ps = lay_side(P, world, e, row, g, ends[key], ground, ways, model[1] if row["gate"] and model[0] == row["side"] else None,
                      gate_rooms(world, row, across) if row["gate"] else 1, chain, roofs)
        tw = []
        for (cx, cy), o, eaves in towers.get(key, ()):
            k = P.sm.scale_of(world, e)
            n = math.hypot(*o) or 1.0
            lo3, hi3 = sk.box(TOWER[0])
            s = TOWER[1] * k / max(hi3[1] - lo3[1], 0.01)
            push = max(0.0, ((hi3[0] - lo3[0]) * s / 2.0 + EAVE * k * n) / (OUT * k * n) - 1.0) if eaves else 0.0      # a roofed room at the corner: the
            X, Y = cx + o[0] * OUT * k * (1.0 + push), cy + o[1] * OUT * k * (1.0 + push)      # tower out along the diagonal till it clears the eaves (Fornost 3902)
            tw.append(place(P, g, TOWER[0], "kit_post", X, Y, (o[0] / n, o[1] / n), [(h - l) * s for l, h in zip(lo3, hi3)], float(ground.at([X], [Y])[0]) - SINK * k))
        tw = clear(tw, ways, ground)
        counts["ring_pieces"] += len(ps) + len(tw); counts["ring_sides"] += 1; counts["ring_gates"] += 1 if row["gate"] else 0
        R["stones"][key] = (ps + tw, g)
        if row["gate"] and row["kind"] in (STONE, RUINED) and (ps or tw):      # a palisade ring's gate keeps the side's own run (the Dunlending camps)
            # FIX.765 (Fable, 2026-12-02): the ring's gate is the side's wall: the side's own course of its words (a ruin course with its breach,
            # 3902 west) does not stand under it; the way's own pieces (its entrance, frame and leaf) stay. A candidate rule: the side lays no
            # enclosure course there (side_pieces.candidates()), never a drop after laying
            R["gate_yield"].add(key)
            counts["ring_gate_courses_yielded"] += 1
    R["segs"] = sorted(segs)
    key_of = {id(r): k for k, r in rows.items()}
    for r in rows.values():
        if r.get("tower"):
            rooms, here = {r["room"]}, r["room"]
            for _ in range(r["tower"][9] - 1):                  # the gate's rooms inward along the way (gate_rooms())
                here = across.get((here, cb.OPPOSITE[r["side"]]))
                rooms.add(here)
            R["towers"].append((r["tower"][:9], rooms, {key_of[id(r)]} | {e["key"] for e in edges if (e.get("a"), e.get("dir_a")) == (r["room"], r["side"]) or (e.get("b"), e.get("dir_b")) == (r["room"], r["side"])}, key_of[id(r)]))
    result["tower_ways"] = sorted({e["key"] for t in R["towers"] for e in edges if e.get("kind") in WAY_KINDS and (e.get("a") in t[1] and e.get("b") in t[1]
                                                                                                    or len(t[1]) == 1 and (e.get("a") in t[1] or e.get("b") in t[1])
                                                                                                    or e["key"] in t[2] and len(t[1]) == 1)}
                                 | {r_key for r_key, r in rows.items() if r.get("tower")})      # and the gate's own way out: no city wall across it
    # the ways the tower stands over (between its gate rooms, or a one-room gate's way out): its arch is their open gate, no leaf hangs
    # (side_frames' header "tower_ways", SidePieces.under_tower(); MAPEDIT.827: "a dark door leaf ... still stands in the gatehouse arch")
    of_rooms = {}
    for e in edges:
        for r in (e.get("a"), e.get("b")):
            if r:
                of_rooms.setdefault(r, set()).add(e["key"])
    for t in R["towers"]:
        R["gate_side"] |= t[2]
        for k in set().union(*(of_rooms.get(r, set()) for r in t[1])) - t[2]:
            R["tower_rooms"].setdefault(k, []).append(t[0])
    owns = {id(t[0][8]) for t in R["towers"]}            # no tower clears another (a room with gates on several sides: Grey Havens 1714)
    for key, (ps, g) in list(R["stones"].items()):        # the ring's own runs end at the tower's faces (FIX.540): its own stones, laid round it
        keep = [p for p in ps if id(p) in owns or not any(in_tower(p, t[0], key in t[2]) for t in R["towers"])]
        if len(keep) < len(ps):
            counts["ring_tower_cleared"] += len(ps) - len(keep)
            result.setdefault("tower_sides", set()).add(key)
        keep, fell = P.ss.unrested(keep)                    # FIX.792: no upper course over a stone the tower or a way took (the ring's own stack)
        counts["stones_unrested"] += fell
        R["stones"][key] = (ps, keep, g)
    return R


def in_tower(p, tower, gate_side, margin=None):
    """Whether piece `p` stands in gate tower `tower` (X, Y, along x, along y, out x, out y, width, depth, the tower's piece)'s footprint, a
    margin round it (TOWER_MARGIN): nothing but the tower stands there (FIX.540; the user, 2026-11-16: "The walls (ring) needs to integrate this
    items properly"). On the gate side itself (`gate_side`) every piece but a kit door is the tower's (the ring's opening is the gate)."""
    X, Y, dx, dy, nx, ny, wide, deep, _ = tower
    margin = TOWER_MARGIN if margin is None else margin
    a, b = (p.x - X) * dx + (p.y - Y) * dy, (p.x - X) * nx + (p.y - Y) * ny
    return gate_side and p.role != "kit_door" or abs(a) <= wide / 2.0 + margin and abs(b) <= deep / 2.0 + margin


def tower_spans(R, geos):
    """{key: [(u0, u1)]}: a gate tower's footprint (and its margin) as spans along the sides of the gate's rooms (R["tower_rooms"]), known
    before laying (plan_ring()): those sides lay round it as round a plot's model (side_pieces.candidates(), `taken`'s path), the tower their
    wall there; the gate side's own keys (R["gate_side"]) keep their kit door alone (candidates())."""
    out = {}
    for key, towers in sorted(R["tower_rooms"].items()):
        g = geos.get(key)
        if g is None:
            continue
        for X, Y, dx, dy, nx, ny, wide, deep, _ in towers:
            hw, hd = wide / 2.0 + TOWER_MARGIN, deep / 2.0 + TOWER_MARGIN
            corners = [g.uv(X + s * hw * dx + t * hd * nx, Y + s * hw * dy + t * hd * ny) for s in (-1, 1) for t in (-1, 1)]
            us, vs = [c[0] for c in corners], [c[1] for c in corners]
            band = max(abs(g.lo), abs(g.hi), 1.0)
            if max(vs) < -band or min(vs) > band:
                continue                                          # the footprint stands off this side's band
            lo, hi = max(0.0, min(us)), min(g.L, max(us))
            if hi - lo > 1e-6:
                out.setdefault(key, []).append((lo, hi))
    return out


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
    from bake import side_houses

    def shown_with(room):
        return R["shown_with"](room)
    for key in R["segs"]:
        if key not in R["stones"]:
            continue
        row, e = rows[key], by_key[key]
        before, ps, g = R["stones"][key]
        own_stones = stones_of(key)
        if not before and (row.get("wet") or row["kind"] in COURSE and not row["gate"]):
            row["why"] = "water" if row.get("wet") else "bridge" if row.get("bridge_held") else "no ground"      # the ring's whole line lies in the water, or no piece of its course found footing: the land's fact, no exception of the words
            continue
        if row["kind"] in COURSE and not row["gate"] and (Counter(str(p.mesh) for p in own_stones if not str(p.mesh).startswith("kit:")).most_common(1) or [("",)])[0][0] in {str(p.mesh) for p in before} if before else False:
            result["laid"].append(key)                           # the side pass's own course of the town's stated edge stands on the side (side_compose.town_courses());
                                                                  # the side's main piece one of the course's: a field edge's rocks with a few mounds is no hedge (Bree 117619 N, m1115bb)
            continue
        if row["kind"] in COURSE and row["gate"] and key not in city:
            continue                                         # FIX.922 slice 5: a course ring's gate the side pass lays itself (its field-gate posts)
        if key in city or row["gate"] or row["roofed"] or own_closure(e) and ringed(world, row["room"]) or held.get(key) == "model" or row["kind"] in COURSE \
                or any(side_houses.is_row_piece(p) for p in own_stones):      # FEAT.271 1b: a town side's row of houses stays, the ring behind its backs
            if before:                                       # a way's ring (its flanks and its gate, beside whatever draws the way itself) and the ring behind a building's own wall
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
        if before:                                           # an open street's side with no exit: the ring is its closure, in place of the room-high town wall
            out["pieces"][key], out["geos"][key] = ps, g
            out["owned"].add(key)
            if extra is not None:                            # where the ring turns inwards the run it meets closes the side's end (side_pieces' wall_extra: no gap of this side's)
                k = P.sm.scale_of(world, e)
                extra[key] = [s for s in ((0.0, OUT * k) if R["ends"][key][0] < 0 else None, (g.L - OUT * k, g.L) if R["ends"][key][1] < 0 else None) if s]
            why.pop(key, None); held.pop(key, None)
            result["laid"].append(key)
        elif os.environ.get("RING_DEBUG"):
            sys.stderr.write("ring: %s not laid: no module stood (L %.1f)\n" % (key, g.L))
    towered_key = {r["room"]: k for k, r in rows.items() if r.get("tower")}
    for k, r in rows.items():                                     # a room's other gates share its one tower: their ring is the tower (header())
        if r.get("no_tower") and r["room"] in towered_key:
            result["apart"][k] = result["apart"].get(towered_key[r["room"]], towered_key[r["room"]])
    for key in result["laid"]:                                    # a side of the outline the tower took whole: its ring is the tower (header()'s pseudo key)
        before, ps, g = R["stones"].get(key, ((), (), None))
        if before and not ps and key not in result["apart"]:
            under = next((result["apart"].get(t[3]) for t in R["towers"] if any(in_tower(p, t[0], key in t[2]) for p in before)), None)
            if under:
                result["apart"][key] = under
    result["tower_sides"] = set(result.get("tower_sides") or ()) | R["gate_side"]      # the sides a tower stands on (side_pieces' T8: the tower is their enclosure); run() adds tower_spans()' keys
    return out


GEM_INSET = 0.3                                     # units the ring's line runs inside a gem's edge when its row names no `inset`
GEM_GATE = 5.0                                      # units of gap a gate leaves in a gem's ring when its row names no `gate_width`
GEM_SIDES = {"north": ((-1, 1), (1, 1), (0, 1)), "south": ((-1, -1), (1, -1), (0, -1)),
             "east": ((1, -1), (1, 1), (1, 0)), "west": ((-1, -1), (-1, 1), (-1, 0))}     # a side's two ends (signs of the half extents) and its way out


def gem_rings(rows):
    """The rows of drawn gems (surface.json `sockets`) whose `enclosure` is a course kind (COURSE: Bree's hedge): their ring is laid here."""
    return [r for r in rows or () if r.get("laid") and r.get("drawn") and str((r.get("enclosure") or {}).get("kind", "")) in COURSE
            and isinstance(r.get("size"), list) and r.get("carrier")]


def gem_spans(row, side):
    """The stretches (offsets along `side` of the gem's own frame: east for a north or south side, north for an east or west one, the gates'
    `offset`) of a gem ring's side that stand the course: the whole side less each gate's gap and each `open` span [side, from, to]."""
    enclosure = row["enclosure"]
    inset = float(enclosure.get("inset", GEM_INSET))
    half = float(row["size"][0 if side in ("north", "south") else 1]) / 2.0 - inset
    cuts = [(float(g.get("offset", 0.0)) - float(enclosure.get("gate_width", GEM_GATE)) / 2.0,
             float(g.get("offset", 0.0)) + float(enclosure.get("gate_width", GEM_GATE)) / 2.0) for g in enclosure.get("gates") or () if g.get("side") == side]
    cuts += [(min(float(o[1]), float(o[2])), max(float(o[1]), float(o[2]))) for o in enclosure.get("open") or () if o and o[0] == side]
    spans = [(-half, half)]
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
    cx, cy = float(row["centre"][0]) * cb.CELL, float(row["centre"][1]) * cb.CELL
    return (lambda x, y: (cx + k * (c * x - s * y), cy + k * (s * x + c * y))), (lambda x, y: (c * x - s * y, s * x + c * y))


def lay_gems(P, world, pieces, geos, ground, index, counts):
    """FIX.773: the ring of a drawn gem whose enclosure is a course (Bree's hedge): the side pass's course of that kind (lay_course(), a hedge
    as side_bodies.lay_hedge(), the same body a town's stated hedge is) along each side of the gem's rectangle, `inset` inside its edge, its
    gaps at the gates the bake decided (socket_bed.gates_of()) and at the row's `open` spans, under the pseudo keys ring_key(carrier, n, gem)
    shown with the room that carries the gem (GemStand.carrier()). The game stands no ring of its own for such a gem: one drawer, the
    town's. Returns {gem id: [keys]}."""
    out = {}
    for row in world.get("gem_rings") or ():
        gem, kind, carrier = str(row["id"]), str(row["enclosure"]["kind"]), str(row["carrier"])
        inset = float(row["enclosure"].get("inset", GEM_INSET))
        hx, hy = float(row["size"][0]) / 2.0 - inset, float(row["size"][1]) / 2.0 - inset
        to_world, turned = gem_frame(row)
        keys = out.setdefault(gem, [])
        for side, (a, b, o) in GEM_SIDES.items():
            for lo, hi in gem_spans(row, side):
                if side in ("north", "south"):
                    p, q = to_world(lo, b[1] * hy), to_world(hi, b[1] * hy)
                else:
                    p, q = to_world(a[0] * hx, lo), to_world(a[0] * hx, hi)
                n = turned(*o)
                key = ring_key(carrier, len(keys), gem)
                g = P.Geo(key, p, q, n, -P.ENCLOSURE_BAND / 2.0, P.ENCLOSURE_BAND / 2.0, P.sc.run_course(key, 1, P.ENCLOSURE_BAND))
                ps = clear(lay_course(P, None, g, kind, n, 0.0, ground, line=(p, q)), P.corridors_near(index, *P.box_of(g)), ground)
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
        any("%s:%s" % (room, side) in tags for room, side in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b") or cb.OPPOSITE.get(e.get("dir_a") or ""))) if room)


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
