"""FEAT.287 step 1: the fit check of a gem in its socket (docs/tasks/backlog/features/FEAT.287.md, "Fit check"; the design note's section 3).

A gem is drawn only where its room(s) pass seven rules; a gem that fails one is not drawn (`drawn` false) and the bake names the room, the rule
and the numbers in a report line (surface.json `sockets.fails`, the bake's log), never a silent guess:

  R1 drawn in place     every room on or atop the gem is a room of the world at its whole cell: not a miniature's room drawn small, not squeezed
  R2 big enough         the gem's bed (its footprint and a border) fits its cells at the share (the whole cell, 80% in the mountains)
  R3 no water in the bed  no room of water, no river under the bed
  R4 fits the grid      a listed footprint lies on whole cells and the bed reaches no cell outside it; no room but the gem's own in its cells
                        (a neighbour cell joins only when named: the causeway corner's arms stood 4 m into the neighbours)
  R5 doors meet ways    a gem that draws its room's sides: every compass way in leaves within DOOR_SPREAD of a door (a gateway, a gate),
                        and no door looks onto a side with no way. A HIDDEN way needs no door: the model's wall stays plain wall there (the user,
                        2026-11-22: hidden doors stay hidden; stays_wall(), the one rule, which tools/gem_spec.py reads too)
  R6 ways walkable      every compass way in from outside reaches the bed within the walk limit. A corridor too steep for the walk limit gets a
                        STAIR on that way (the user, 2026-11-15: Weathertop's north path "a stair cut into the hill"): the surface's corridor
                        is laid again at the stair's grade (surface_corridors.corridor(), `stair`), and the side land lays its built steps on it
                        (bake/side_pieces/side_land.py, a made climbing way). A way too steep even for the stair's 45 degrees is a CLIMBED way, the kind
                        the map already has for a way up a face (surface_recipe.G_CLIMB, as a CLIMB exit or an up/down pair across a side): its
                        stair stays laid, the row lists it in `climbs`, and the final land's walk rule does not hold it (Weathertop's north way,
                        4950 at 7.2 under the crown at 17: the hand summit LH.18 is steep toward the north, HS.121 keeps the crown 9 over
                        4950, and today's map climbs that face too). Only a way past even a climb's grade fails. Checked again on the final land
                        after the planes (post()): the bed held flat at its level and no walked way in left over the walk rule (side_land's
                        faults). Up, down and climbed (CLIMB) ways are exempt: they climb by the storey step
  R8 exit table true    a row with an exit table (`exits`, FEAT.348; rows without one are not checked): every key is a real exit of the map (the room
                        on it, the direction among that room's exits), every way crossing between the gem's rooms on or atop it and a room outside
                        stands once in the table (one key of the way's two exits), and each `side` is the side the way ARRIVES at (arriving_side())
  R7 places known       every room's place is one this step lays (on, atop, away); a room atop the gem needs the gem's floor
  R14 threshold, set in  a door's `sill`: the walk meets the threshold (threshold_faults(), read by the stage and the release verify); doors
                        that disagree refuse (socket_bed.sill_of()). A `set_in` base needs a measured model height and a closed side
                        (set_in_plan()); the land it raises is set_in_land()'s, inside hold_beds()
  R15 rim (a WARNING)   on the final land (mark_rims()): a bed's side that meets held land at another level (another bed, a room's plate)
                        and drops more than CUT_GRADE x the free gap is listed on the row (`rim`: side, drop, gap); the gem stays drawn
                        (ADR 0151) and the faces' kinds draw that side as an owned rock cliff (rim_sides(), the one rule the verify reads; FIX.688)

A gem that fails: FAILED_KEEPS_OLD (the one switch) says what the place shows. True: its OLD drawing, as before the gem (the surface takes
its bed out again where the fail is found there: socket_bed.unlay(); the row's `fallback` "old" tells the game to stand the gem's model as
the old hand line did, with the room's own props, sides and icon). False: nothing of the gem (`fallback` "none"). The row and the report
line say why either way. (The session's recommendation of 2026-11-16, not yet the user's word.)

Phases (the bake's order: water first, terrain, entrances, sides and props): pre() is geometry, in the surface stage before the bed is laid
(a fail lays no bed: the room keeps its plate); stairs() after the corridors; post() on the final land at the end of the planes' join (a fail
leaves the bed as plain flat land, the gem undrawn).
"""
from __future__ import annotations

import math

from bake.shared import exit_rule
from bake.land import course_heights
from bake.sockets import bed_outline, waterway
from bake.inputs.ditch_spec import BEARING, ditch_fault, ditch_sides
from bake.shared.surface_math import rim_radius
from bake.shared.surface_recipe import NEED_PAD
from bake.shared import grid
from bake.shared import vocab

STEP1_PLACES = ("on", "atop", "away")
DOOR_SPREAD = 30.0      # degrees: a door meets a way leaving within this of its bearing
FLOOR_TOL = 0.05        # units: the bed on the final land meets its level within this (the gem's floor meets its bed)
GRADE_TOL = 0.01        # a corridor bent to its need ends at its grade: steep only past the grade and this (surface_corridors.corridor())
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home)
NEAR = 1e-6
FAILED_KEEPS_OLD = True  # a gem that fails the fit check leaves the place's old drawing (see above); False: draws nothing of it


def fallback():
    """What a failed gem's row tells the game (surface.json `sockets` row `fallback`): "old" or "none" (FAILED_KEEPS_OLD)."""
    return "old" if FAILED_KEEPS_OLD else "none"


def fault(rule, room, detail):
    return {"rule": rule, "room": str(room) if room is not None else "", "detail": detail}


def turned(bearing, turn):
    return (float(bearing) + float(turn)) % 360.0


def apart(a, b):
    d = abs((a - b) % 360.0)
    return min(d, 360.0 - d)


def door_bearings(s):
    """The bearings (degrees counter clockwise from east, on the grid) of a gem's doors: its piece's `doors` turned by `turn`, or its
    enclosure's gate side; None for a gem that names none (nothing to check)."""
    if s.get("doors") is not None:
        return [turned(b["bearing"] if isinstance(b, dict) else b, s["turn"]) for b in s["doors"]]      # (a measured door is {bearing, at, ...})
    if s.get("gate"):
        return [BEARING[s["gate"]]] if s["gate"] in BEARING else None
    return None


def give_hidden(sockets, map_rooms):
    """Writes each resolved socket's `hidden` [[room, direction]] (in place): the HIDDEN ways of its rooms, from the map's rooms (`map_rooms`,
    mapxml.read_map(): `hidden`, both faces of a way). A socket without it has no hidden way, so a door is asked of each way (the stricter)."""
    for s in sockets:
        s["hidden"] = [[i, d] for i in sorted(s["rooms"], key=int) for d in (map_rooms.get(i) or {}).get("hidden", ())]


def stays_wall(hidden, room, direction):
    """Whether the way `direction` of `room` is HIDDEN (`hidden` [[room, direction]], give_hidden()): the model needs no door there, its wall stays
    plain wall (the user, 2026-11-22). The one rule of the exception: the fit check (R5), the floor sockets and the model check (tools/gem_spec.py)."""
    return any(str(r) == str(room) and d == direction for r, d in hidden or ())


def way_bearings(s, rooms, centre):
    """[(bearing, outside room, stays plain wall)] of the compass ways into a socket: a member's compass exit to a room outside the socket, or,
    for a socket of no members (AWAY), the bearing from the bed's centre to each room it is entered from (plain wall when the row's exit table
    names that room's ways and all of them are HIDDEN: stays_wall())."""
    members = {i for i, place in s["rooms"].items() if place in ("on", "atop")}
    hidden = s.get("hidden")
    out = []
    if members:
        for i in sorted(members, key=int):
            for direction, targets, flags in rooms[i]["exits"]:
                if direction in BEARING and exit_rule.is_exit(flags):
                    out += [(BEARING[direction], t, stays_wall(hidden, i, direction)) for t in targets if t not in s["rooms"]]
        return out
    for i in sorted(s["rooms"], key=int):
        if i in rooms:
            keys = [e["direction"] for e in s.get("exits") or () if str(e["room"]) == i]
            wall = bool(keys) and all(stays_wall(hidden, i, d) for d in keys)
            out.append((math.degrees(math.atan2(rooms[i]["cy"] - centre[1], rooms[i]["cx"] - centre[0])) % 360.0, i, wall))
    return out


# the side a way leaves by (a compass way: its letter, directions.json's; up: the top, down: the bottom), and the side it arrives at (its opposite's)
LEAVING = dict({name: letter.upper() for name, letter in vocab.letters(4).items()}, up="top", down="bottom")
OPPOSITE = {name: LEAVING[back] for name, back in vocab.opposite().items()}


def arriving_side(direction, inside):
    """The side of a gem's footprint (in the world) an exit arrives at. A key on a room OUTSIDE the gem walks into it: west arrives at the
    E side, east at W, north at S, south at N, up at the bottom, down at the top. A key on a room ON or ATOP the gem walks out of it: the
    side it leaves by (west: W; up: top; down: bottom), which is the side the way from outside arrives at."""
    return (LEAVING if inside else OPPOSITE).get(direction, "")


def table(s, rooms):
    """R8: [fault] of a socket's exit table (`s["exits"]` [{"key", "room" bake id, "direction", "side", ...}], socket_bed.resolve()); empty for a
    socket without one. `rooms` {id: {"exits": [(direction, targets, flags)]}}. A key must be a real exit of its room; each way crossing between
    a room on or atop the gem and a room outside it is named by exactly one key (the way's two exits count as one; a gem of AWAY rooms
    has no member to cross into, so only its keys' truth and side are checked); a side is the arriving one (arriving_side())."""
    out = []
    if not s.get("exits"):
        return out
    members = {i for i, place in s["rooms"].items() if place in ("on", "atop")}
    named = {}              # way (frozenset of its two rooms) -> keys naming it
    for entry in s.get("exits") or ():
        room, direction, key = str(entry["room"]), entry["direction"], entry["key"]
        found = next((targets for d, targets, flags in rooms.get(room, {}).get("exits", ()) if d == direction and exit_rule.is_exit(flags)), None)
        if found is None:
            out.append(fault("R8", room, "%s is not an exit of the map" % key))
            continue
        want = arriving_side(direction, room in members)
        if entry.get("side") != want:
            out.append(fault("R8", room, "%s arrives at the %s side, the table says %s" % (key, want, entry.get("side"))))
        for t in found:
            if (room in members) != (t in members):
                named.setdefault(frozenset((room, str(t))), []).append(key)
    crossing = set()
    for i, r in rooms.items():
        for direction, targets, flags in r["exits"]:
            for t in targets:
                if exit_rule.is_exit(flags) and (i in members) != (t in members):
                    crossing.add(frozenset((i, str(t))))
    for way in sorted(crossing - set(named), key=lambda w: sorted(w, key=int)):
        a, b = sorted(way, key=int)
        out.append(fault("R8", a if a in members else b, "the way %s-%s into the gem is not in the exit table" % (a, b)))
    for way, keys in sorted(named.items(), key=lambda kv: sorted(kv[0], key=int)):
        if len(keys) > 1:
            out.append(fault("R8", sorted(way, key=int)[0], "the way %s is in the exit table %d times (%s)" % (
                "-".join(sorted(way, key=int)), len(keys), ", ".join(keys))))
    return out


def places(s):
    """R7 places known: [fault] of the rooms whose place this step does not lay, or an atop room on a gem that marks no floor."""
    out = []
    for i, place in sorted(s["rooms"].items()):
        if place not in STEP1_PLACES:
            out.append(fault("R7", i, "place %s is a later step" % place))
        elif place == "atop" and s.get("floor", 0.0) <= 0.0:
            out.append(fault("R7", i, "atop a gem that marks no floor"))
    if any(p in ("on", "atop") for p in s["rooms"].values()) and any(p == "away" for p in s["rooms"].values()):
        out.append(fault("R7", None, "rooms on the gem and away from it in one socket (step 1 lays one or the other)"))
    return out


def unplated(s, has):
    """R7: [fault] of the rooms ON or ATOP a land gem that have no plate of the land (`has`: the rooms with one), a room of a local space (a cave
    inside the rock): the gem cannot stand on it, and the fault says what the row must say instead."""
    return [fault("R7", i, "%s the gem but has no plate of the land (a room of a local space): take it off the row, or name its space in `space` "
                           "with the land rooms it is entered from as `away`; a model on this room's own floor is a `socket: floor` row" % place)
            for i, place in sorted(s["rooms"].items(), key=lambda kv: int(kv[0])) if place in ("on", "atop") and i not in has]


def grade_of(rec):
    """A corridor's grade as the surface judges it (surface_corridors.corridor(): its run takes NEED_PAD over its rise at its grade)."""
    return NEED_PAD * rec.get("d", 0.0) / max(rec.get("run", 0.0), 1e-6)


def over(rec, grade=None):
    """Whether a corridor (surface_corridors.corridor()'s record) is steeper than its grade (past GRADE_TOL), or than `grade` when given."""
    return bool(rec.get("steep")) and grade_of(rec) > (rec.get("g_walk", 0.0) if grade is None else grade) + GRADE_TOL


def pre(s, rooms, centre, box, share, rivers=()):
    """The geometry rules (R1-R5, R7) of a resolved socket (socket_bed.resolve()) whose bed is centred at `centre` (cells) with grid half
    extents `box` (units) at `share`: [fault], empty when it fits. `rooms` the surface's rooms ({id: {"rect", "cls", "cx", "cy", "exits",
    "realised", "terrain"}}), `rivers` [[(x, y) cells]]."""
    from bake.sockets import socket_bed
    out = places(s) + table(s, rooms) + list(s.get("r10") or ())
    # R12 a layout hint the rule cannot keep (bake/sockets/gem_layout.py; a `drop` naming no part is found when the row is read)
    out += [fault("R12", None, "hint %(hint)s %(part)s: %(detail)s" % f) for f in s.get("hint_faults") or ()]
    members = [i for i, place in s["rooms"].items() if place in ("on", "atop")]
    # R1 drawn in place (a miniature's own rooms in its bed are drawn in place by it)
    for i in members:
        r = rooms[i]
        if r.get("realised") and not (s["gem"] == "miniature" and s.get("space") in (r.get("space"), r.get("miniature"))):
            out.append(fault("R1", i, "a miniature's room, drawn small"))
        elif r["rect"][2] < 1.0 - NEAR or r["rect"][3] < 1.0 - NEAR:
            out.append(fault("R1", i, "squeezed to %.2f x %.2f of its cell" % (r["rect"][2], r["rect"][3])))
    # R2 big enough
    ok, why = socket_bed.fits(box, bed_outline.span_of(s), share)
    if not ok:
        out.append(fault("R2", members[0] if members else None, why))
    # R3 no water in the bed
    x0, x1 = centre[0] - box[0] / CELL, centre[0] + box[0] / CELL
    y0, y1 = centre[1] - box[1] / CELL, centre[1] + box[1] / CELL

    def overlaps(rect):
        w, s_, ww, hh = rect
        return min(x1, w + ww) - max(x0, w) > NEAR and min(y1, s_ + hh) - max(y0, s_) > NEAR
    for i, r in sorted(rooms.items(), key=lambda kv: int(kv[0])):
        if r["cls"] == "water" and overlaps(r["rect"]):
            out.append(fault("R3", i, "a room of water (%s) under the bed" % r.get("terrain", "water")))
    for k, points in enumerate(rivers):
        if river_in(points, (x0, y0, x1, y1)):
            out.append(fault("R3", None, "river %d runs under the bed" % k))
    # R4 fits the grid
    if s["cells"] is not None:
        cells = set(s["cells"])
        if any(c != (round(c[0]), round(c[1])) for c in s.get("cells_given", s["cells"])):
            out.append(fault("R4", None, "a listed cell is not a whole cell"))
        reach = covered_cells(x0, y0, x1, y1)
        stray = bed_outline.stray(s, reach, cells)
        if stray:
            out.append(fault("R4", None, "the bed reaches the cells %s, not listed" % stray[:4]))
        area = [(c[0] - 0.5, c[1] - 0.5, 1.0, 1.0) for c in (s.get("bed_cells") or cells)]
    else:
        w, h = s["span"]          # (a bed past its w x h cells is R2's: the share is at most the whole cells)
        area = [(centre[0] - w / 2.0, centre[1] - h / 2.0, float(w), float(h))]
    for i, r in sorted(rooms.items(), key=lambda kv: int(kv[0])):
        if i in s["rooms"]:
            continue
        rw, rs, rww, rhh = r["rect"]
        if any(min(a[0] + a[2], rw + rww) - max(a[0], rw) > NEAR and min(a[1] + a[3], rs + rhh) - max(a[1], rs) > NEAR for a in area):
            out.append(fault("R4", i, "a room not named by the gem stands in its cells"))
    # R5 doors meet ways
    if "sides" in (s.get("replaces") or ()):
        doors = door_bearings(s)
        if doors is not None:
            ways = way_bearings(s, rooms, centre)
            for bearing, t, wall in ways:
                if not wall and not any(apart(bearing, d) <= DOOR_SPREAD for d in doors):
                    out.append(fault("R5", t, "the way in at %.0f degrees meets no door (doors at %s)" % (bearing, [round(d) for d in doors])))
            for d in doors:
                if not any(apart(bearing, d) <= DOOR_SPREAD for bearing, _t, _wall in ways):
                    out.append(fault("R5", members[0] if members else None, "a door at %.0f degrees looks onto a side with no way" % d))
    return out


def covered_cells(x0, y0, x1, y1):
    """The whole cells (x, y) a box in cells reaches into (a cell (x, y) spans x +- 0.5)."""
    xs = range(int(math.floor(x0 + 0.5 + NEAR)), int(math.ceil(x1 + 0.5 - NEAR)))
    ys = range(int(math.floor(y0 + 0.5 + NEAR)), int(math.ceil(y1 + 0.5 - NEAR)))
    return {(x, y) for x in xs for y in ys}


def river_in(points, box):
    """Whether a river's line (cells) passes through a box (x0, y0, x1, y1), sampled every 1/8 cell."""
    x0, y0, x1, y1 = box
    pts = [tuple(p) for p in points]
    for a, b in zip(pts, pts[1:] or pts):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) * 8))
        for k in range(n + 1):
            x, y = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
            if x0 < x < x1 and y0 < y < y1:
                return True
    return False


def socket_ways(row):
    """{(a, b) sorted: (outside room, member)} of a laid socket row's compass ways in (surface.json `sockets` row, `ways_in`)."""
    return {tuple(sorted((t, u), key=int)): (t, u) for t, u in row.get("ways_in") or ()}


def stairs(rows, pairs, recs, lay_corridor):
    """R6 in the surface (after the corridors): every walked corridor into a laid socket's bed that stays too steep for the walk limit is
    laid again as a STAIR (`stair` in its pair's info: surface_corridors.corridor() at G_STAIR, its S-bends kept); one still too steep for
    the stair is a climbed way (its stair kept, listed in `climbs`) up to the climb's grade (surface_recipe.G_CLIMB), and only one past that
    fails the socket. `rows` socket_bed.lay()'s (edited: `stairs` and `climbs` [[outside, member]], `fails`, `drawn`), `pairs`
    walked_pairs()'s (edited), `recs` the corridors (returned, replaced where a stair is laid), `lay_corridor(key, info)` the corridor's own
    call."""
    from bake.shared.surface_recipe import G_CLIMB
    by_key = {}
    for row in rows:
        if row["laid"]:
            for key, way in socket_ways(row).items():
                by_key[key] = (row, way)
    out = []
    for rec in recs:
        key = (rec["a"], rec["b"])
        hit = by_key.get(key)
        info = pairs.get(key)
        if hit is None or info is None or info["kind"] != "walk" or info["climb"] or not over(rec):
            out.append(rec)
            continue
        row, (t, u) = hit
        info = dict(info, stair=True)
        again = lay_corridor(key, info)
        laid = again if again is not None else rec
        if over(laid, G_CLIMB):
            out.append(rec)
            row["fails"].append(fault("R6", t, "the way %s-%s rises %.2f over %.2f, grade %.2f: past a climb's %.2f even as a stair" % (
                t, u, laid.get("d", 0.0), laid.get("run", 0.0), grade_of(laid), G_CLIMB)))
            row["drawn"] = False
            continue
        if again is None or over(again):
            row.setdefault("climbs", []).append([t, u])     # steeper than the stair's 45 degrees: climbed, as the map's ways up a face
        pairs[key] = info
        row["stairs"].append([t, u])
        out.append(laid)
    return out


BED_HOLD_MARGIN = 0.5    # units inside the bed's edge (half less this) that hold_beds() keeps at the bed's level
THRESHOLD_TOL = 0.1      # units: a door's threshold meets its way's floor within this (the bed's level is rounded to a float16)
SET_IN_OVER = 2.0        # units inside the model's closed walls the land may come up (one fine point: over its top edge)
SET_IN_COVER = 0.4       # units the land's crest stands over the model's top
SET_IN_SLOPE = 1.1       # the land's fall away from the crest (rise over run): a rock slope, met by the land where it is higher
SET_IN_RETURN = 3.0      # units behind an open wall over which the raise comes in from nothing (the mouth's shoulders)
SET_IN_FADE = 4.0        # units over which the raise eases out before a cell it may not touch
SET_IN_ROUGH = 1.2       # units of the crest's wander (natural rock, no collar with an even outline)
SET_IN_SHORE = 1         # points beside water the raise leaves (the bank stays the water's)
SET_IN_DOOR_BACK = 0.3   # units behind a hung door's plane where the land may come over the model (set_in_cover(): the door and what is before it stay clear)
STEP_OF = {"east": (1, 0), "west": (-1, 0), "north": (0, 1), "south": (0, -1)}


def threshold_faults(row, floors):
    """R14, the one walk check of a door's sill, for the stage (socket_bed.lay()) and the release verify (bake/tools/verify.py): the row's `threshold`
    (its bed's level + sill x scale) meets the floor of its `sill_way` (`floors` {room: floor}) within THRESHOLD_TOL. No sill, no check."""
    if not row.get("sill"):
        return []
    way = str(row.get("sill_way"))
    if way not in floors:
        return [fault("R14", way, "the way to the threshold has no floor")]
    off = float(floors[way]) - float(row["threshold"])
    if abs(off) > THRESHOLD_TOL:
        return [fault("R14", way, "the way's floor %.2f misses the door's threshold %.2f by %.2f" % (float(floors[way]), float(row["threshold"]), off))]
    return []


def threshold_rooms(rows):
    """The rooms whose floor a drawn gem's door threshold stands on (surface.json `sockets.list` rows with a `sill`: their `sill_way`). The bed was
    laid from that floor, so the room planes hold it there (tools/planes_faces_stage.py): the one floor threshold_faults() reads. No sill, no room."""
    return {str(r["sill_way"]) for r in rows if r.get("sill") and r.get("laid") and r.get("drawn", True) and r.get("sill_way") is not None
            and not r.get("by_way")}       # (a `level: "way"` pad follows its room instead: pads_follow_ways())


def pads_follow_ways(sockets, rows, plates, planes):
    """Each drawn `level: "way"` pad put at the final floor of its main way in, once the room planes are solved (`planes` {room: (f, gx, gy)}, in place):
    its resolved socket (`sockets`, which every later lay() reads as `way_floor`), its row (`rows`, surface.json's: level, threshold) and its bed's
    plate (`plates`) and plane. The room is not held for it: the pad follows the room, the room is solved as with no gem. Returns {gem id: level}."""
    import numpy as np
    by_id, out = {s["id"]: s for s in sockets}, {}
    for row in rows:
        if not row.get("by_way") or not row.get("laid") or not row.get("drawn", True) or row.get("way_room") not in planes:
            continue
        floor = float(planes[row["way_room"]][0])
        level = float(np.float16(floor - float(row.get("sill") or 0.0) * float(row.get("scale", 1.0))))
        by_id[row["id"]]["way_floor"] = floor
        row["level"] = level
        if row.get("sill"):
            row["threshold"] = round(level + float(row["sill"]) * float(row.get("scale", 1.0)), 3)
        if row.get("bed") in plates:
            plates[row["bed"]]["f"] = level
        if row.get("bed") in planes:
            planes[row["bed"]] = (level, 0.0, 0.0)
        out[row["id"]] = level
    return out


def set_in_plan(s, rooms, centre, rivers=(), sockets=()):
    """([fault], plan) of a `set_in` base. `plan`: "open" the sides of the gem's own frame the land stays off (each with a door or a walked way,
    HIDDEN ones too: a real exit is never closed), "top" the model's height at its scale, "cells" where the land may rise: the gem's own cells
    and the cells round them that hold no room, no other gem and no river; "off" [[west, south, east, north] cells] the half cell next to a room
    whose compass way leads into such a cell (a portal's door stands there), which the land keeps off."""
    room = next(iter(sorted(s["rooms"], key=int)), None)
    top = float(s.get("model_height") or 0.0) * s.get("scale", 1.0)
    if top <= 0.0:
        return [fault("R14", room, "a set_in base needs the model's measured height (its piece's `height`)")], {}
    bearings = [float(d["bearing"]) if isinstance(d, dict) else float(d) for d in s.get("doors") or ()]
    bearings += [(b - s["turn"]) % 360.0 for b, _t, _wall in way_bearings(s, rooms, centre)]
    kept = sorted(side for side, b in BEARING.items() if any(apart(b, d) <= 45.0 for d in bearings))
    if not kept:
        return [fault("R14", room, "a set_in base needs a door or a way: no side stays open")], {}
    if len(kept) == 4:
        return [fault("R14", room, "a set_in base needs a closed side: every side has a door or a way")], {}
    own = {tuple(c) for c in s.get("cells") or ()} or {(int(round(centre[0])), int(round(centre[1])))}
    ring = {(x + dx, y + dy) for x, y in own for dx in (-1, 0, 1) for dy in (-1, 0, 1)} - own
    x0, x1 = min(c[0] for c in ring) - 2, max(c[0] for c in ring) + 2
    y0, y1 = min(c[1] for c in ring) - 2, max(c[1] for c in ring) + 2
    taken, off = set(), []
    for i, r in rooms.items():
        if not (x0 <= r["cx"] <= x1 and y0 <= r["cy"] <= y1):
            continue
        w, so, ww, hh = r["rect"]
        taken |= covered_cells(w, so, w + ww, so + hh)
        cell = (int(round(r["cx"])), int(round(r["cy"])))
        for direction, targets, flags in r["exits"]:
            if direction not in STEP_OF or not targets or not exit_rule.is_exit(flags):
                continue
            ex, ey = STEP_OF[direction]
            into = (cell[0] + ex, cell[1] + ey)
            if into in ring and not all(t in rooms and (int(round(rooms[t]["cx"])), int(round(rooms[t]["cy"]))) != into for t in targets):
                near = (into[0] - 0.5 * ex, into[1] - 0.5 * ey)     # (the middle of the side it comes in by)
                off.append([min(near[0], into[0]) - (0.5 if ey else 0.0), min(near[1], into[1]) - (0.5 if ex else 0.0),
                            max(near[0], into[0]) + (0.5 if ey else 0.0), max(near[1], into[1]) + (0.5 if ex else 0.0)])
    for other in sockets:
        if other is not s:
            taken |= {tuple(c) for c in other.get("cells") or ()}
    free = {c for c in ring - taken if not any(river_in(p, (c[0] - 0.5, c[1] - 0.5, c[0] + 0.5, c[1] + 0.5)) for p in rivers)}
    plan = {"open": kept, "top": round(top, 3), "cells": sorted([list(c) for c in own | free]), "off": sorted(off)}
    cover = set_in_cover(s, kept)
    return [], plan if cover is None else dict(plan, cover=cover)


def set_in_cover(s, kept):
    """How far along a `set_in` gem's one open side (units from its middle, toward the door) the land may come OVER the model: everything behind
    its hung door's plane (the row's `leaves`, their hinges in the model's frame) is buried, so only the front with the door and the top of
    its lip show (the user, 2026-11-24, of the Wolf's Gate: "dip into the mountain, only the tip showing and the door being visible"). An
    open mouth with no leaf (the Troll Caves) gives its measured `end` instead (the piece's gem block door: the point of the model's frame
    where its recess ends in rock), so it dips in the same way. None without either or with more than one open side: the land then stands
    round the walls only."""
    hinges = [n["hinge"] for leaf in s.get("leaves") or () for n in leaf.get("nodes") or () if n.get("hinge")]
    hinges += [d["end"] for d in s.get("doors") or () if isinstance(d, dict) and d.get("end")]
    if len(kept) != 1 or not hinges:
        return None
    b = math.radians(BEARING[kept[0]])
    plane = max(-float(h[0]) * math.cos(b) + float(h[2]) * math.sin(b) for h in hinges) * s.get("scale", 1.0)      # (the gem's frame: east -x, north +z)
    return round(plane - SET_IN_DOOR_BACK - point_reach(s.get("turn", 0.0)), 3)


def point_reach(turn):
    """Units along an axis of a gem's own frame (turned by `turn` degrees) that one triangle of the fine land spans: the land between two
    points is the slope from one to the other (side_land.Fine.at(), the game's GroundHeight), so a raised point within this of a bed point
    tilts the bed's land up to it. set_in_cover() keeps the first point over the model this far behind the door (the Wolf's Gate, 2026-11-24:
    the land ramped 6 units up across its door from a point 0.3 behind it, R6 read 4.96 at the bed's middle, the gem undrawn); post() reads
    the bed only where the whole triangle under a sample is the bed's."""
    a = math.radians(float(turn))
    return CELL / grid.FINE * (abs(math.cos(a)) + abs(math.sin(a)))


def open_along(side, ex, ey):
    """The coordinate of the gem's own frame (`ex` east, `ey` north) that grows toward its side `side`."""
    return {"east": ex, "west": -ex, "north": ey, "south": -ey}[side]


def away_row(row):
    """Whether socket row `row` is an AWAY gem's (every room of it away: its bed is its own plate, no room stands on it)."""
    rooms = row.get("rooms") or {}
    return bool(rooms) and all(place == "away" for place in rooms.values())


def bed_points(row, shape, west, north, per):
    """The points of a fine grid of `shape` (rows j north to south, columns i west to east, `per` points a cell, its box `west`/`north` in cells
    as side_land.Fine reads it) inside socket row `row`'s bed: its rectangle (`centre` cells, `half` less BED_HOLD_MARGIN, turned by `turn`).
    Returns (j0, i0, a bool mask of the window, the mask of its points in the bed's ditch: ditch_part()) or None."""
    import numpy as np
    rows_n, cols_n = shape
    cx, cy = (float(v) * CELL for v in row["centre"])
    hx, hy = float(row["half"][0]) - BED_HOLD_MARGIN, float(row["half"][1]) - BED_HOLD_MARGIN
    if hx <= 0.0 or hy <= 0.0:
        return None
    reach = math.hypot(hx, hy)
    i0 = max(int(math.floor(((cx - reach) / CELL - (west - 0.5)) * per - 0.5)), 0)
    i1 = min(int(math.ceil(((cx + reach) / CELL - (west - 0.5)) * per - 0.5)) + 1, cols_n)
    j0 = max(int(math.floor(((north + 0.5) - (cy + reach) / CELL) * per - 0.5)), 0)
    j1 = min(int(math.ceil(((north + 0.5) - (cy - reach) / CELL) * per - 0.5)) + 1, rows_n)
    if i1 <= i0 or j1 <= j0:
        return None
    ex, ey = own_axes(row, *np.mgrid[j0:j1, i0:i1], west, north, per)
    inside = held_part(row, ex, ey, hx, hy)
    return j0, i0, inside, inside & ditch_part(row, ex, ey)


def own_axes(row, jj, ii, west, north, per):
    """The points (rows `jj`, columns `ii`) of a fine grid (bed_points()) in socket row `row`'s own frame: (east, north) units from its middle."""
    x = ((ii + 0.5) / per + (west - 0.5)) * CELL - float(row["centre"][0]) * CELL
    y = ((north + 0.5) - (jj + 0.5) / per) * CELL - float(row["centre"][1]) * CELL
    a = math.radians(float(row.get("turn", 0.0)))
    c, s = math.cos(a), math.sin(a)
    return c * x + s * y, -s * x + c * y


def ring_lines(row, inset):
    """{side: how far from its middle, in units of its own size, the ring of gem `row` stands on that side}: `inset` in from the edge, and on
    the inner lip of its `ditch` where one runs before the side. The lip is where the drawn land starts down: one point of the fine grid in
    from the first point the ditch digs, so the ring and its ditch come from one row."""
    import numpy as np
    east, north = (float(v) / 2.0 - inset for v in row["size"])
    lines = {"east": east, "west": east, "north": north, "south": north}
    ditch = row.get("ditch")
    if not ditch or ditch_fault(ditch):
        return lines
    reach = int(math.ceil(math.hypot(*(float(v) for v in row["half"])) / CELL)) + 1
    left, top = int(math.floor(float(row["centre"][0]))) - reach, int(math.floor(float(row["centre"][1]))) + reach + 1
    points = (2 * reach + 2) * grid.FINE
    ex, ey = own_axes(row, *np.mgrid[0:points, 0:points], left, top, grid.FINE)
    held = held_part(row, ex, ey, *(float(v) - BED_HOLD_MARGIN for v in row["half"]))
    a = math.radians(float(row.get("turn", 0.0)))
    step = CELL / grid.FINE * (abs(math.cos(a)) + abs(math.sin(a)))
    for side in ditch_sides(ditch):
        dug = held & ditch_strip(row, side, ex, ey)
        if dug.any():
            lines[side] = min(lines[side], (float(open_along(side, ex, ey)[dug].min()) - step) / float(row.get("scale") or 1.0))
    return lines


def hedge_line(row):
    """What the game reads of a gem's hedge (`enclosure`): `lines`, where it stands on each side (ring_lines()), and `thick`, how thick it is."""
    ring = row["enclosure"]
    lines = ring_lines(row, float(ring["inset"]))
    height = float(ring.get("height") or course_heights.height_of("hedge"))
    return {"lines": {side: round(at, 4) for side, at in lines.items()}, "thick": round(course_heights.hedge_width(height), 4)}


def settlement_faults(row, records):
    """The faults (R12) of a settlement's parts (`row` with its `enclosure` as the game reads it): the town inside the hedge is its own houses,
    so each part belongs to a gate. None stands inside the hedge, and each reaches the hedge's line where a gate opens it."""
    ring, out = row["enclosure"], []
    for n, part in enumerate(row.get("parts") or ()):
        record = records.get(part["piece"]) or {}
        k, turn = float(part.get("scale") or 1.0), math.radians(float(part.get("turn") or 0.0))
        wide, deep = (float(record.get(side) or 0.0) * k / 2.0 for side in ("width", "depth"))
        reach = (abs(wide * math.cos(turn)) + abs(deep * math.sin(turn)), abs(wide * math.sin(turn)) + abs(deep * math.cos(turn)))
        east, north = (float(v) for v in part["at"])
        if -ring["lines"]["west"] + NEAR < east < ring["lines"]["east"] - NEAR and -ring["lines"]["south"] + NEAR < north < ring["lines"]["north"] - NEAR:
            out.append(fault("R12", None, "part %d %s stands inside the settlement's hedge" % (n, part["piece"])))
            continue
        met = False
        for gate in ring["gates"]:
            across = gate["side"] in ("east", "west")
            out_at, along, far, wide_at = (east, north, *reach) if across else (north, east, *reversed(reach))
            line = ring["lines"][gate["side"]] * (1 if gate["side"] in ("east", "north") else -1)
            met = met or abs(out_at - line) <= far + FLOOR_TOL and abs(along - gate["offset"]) <= wide_at
        if not met:
            out.append(fault("R12", None, "part %d %s meets no gate of the settlement's hedge" % (n, part["piece"])))
    return out


def ditch_part(row, ex, ey):
    """Which points (east, north of the gem's own frame) of a held bed lie in its `ditch` (a castle's dike before its gate: the Old Castle of
    Fornost, 3986 "the dike which was once used to stop the ferocious hordes", ADR 0155; Bree's dike on its west and south): the outermost
    `width` units of the held rectangle on each ditch side, along that whole side but its `gaps` (a road crossing). hold_beds() holds them
    `depth` under the bed's level; held_box() leaves them out, so post() reads the bed's level only where the gem stands. False everywhere
    for a row without one."""
    import numpy as np
    ditch = row.get("ditch")
    if not ditch or ditch_fault(ditch):
        return np.zeros(np.shape(ex), bool)
    mask = np.zeros(np.shape(ex), bool)
    for side in ditch_sides(ditch):
        mask |= ditch_strip(row, side, ex, ey)
    return mask


def ditch_strip(row, side, ex, ey):
    """ditch_part() of one side of the row's ditch."""
    ditch = row["ditch"]
    edge = float(row["half"][0 if side in ("east", "west") else 1]) - BED_HOLD_MARGIN
    part = open_along(side, ex, ey) >= edge - float(ditch["width"])
    along = ey if side in ("east", "west") else ex
    for gap in ditch.get("gaps", ()):
        if gap[0] == side:
            part &= ~((along >= float(gap[1])) & (along <= float(gap[2])))
    return part


def held_box(row):
    """((west, east), (south, north)) of the gem's own frame (units from its middle) inside which the land is its bed: the rectangle less
    BED_HOLD_MARGIN, on a `set_in` base less SET_IN_OVER at its closed walls and behind its `cover` (held_part(), without bed_outline's
    notches), and less its `ditch` (ditch_part()). post() reads the bed in it."""
    hx, hy = float(row["half"][0]) - BED_HOLD_MARGIN, float(row["half"][1]) - BED_HOLD_MARGIN
    box = {"east": hx, "west": hx, "north": hy, "south": hy}
    ditch = row.get("ditch")
    if ditch and not ditch_fault(ditch):
        for side in ditch_sides(ditch):
            box[side] -= float(ditch["width"])
    plan = row.get("set_in")
    if plan:
        for side in box:
            if side not in plan["open"]:
                box[side] -= SET_IN_OVER
        if plan.get("cover") is not None:
            back = {"east": "west", "west": "east", "north": "south", "south": "north"}[plan["open"][0]]
            box[back] = min(box[back], -float(plan["cover"]))
    return (-box["west"], box["east"]), (-box["south"], box["north"])


def held_part(row, ex, ey, hx, hy):
    """Which points (east, north of the gem's own frame) of the rectangle of half extents `hx`, `hy` are the bed's: all of it, but on a `set_in`
    base the SET_IN_OVER next to a closed wall of the model is the land's, which comes up over its top edge (set_in_land())."""
    import numpy as np
    inside = (np.abs(ex) <= hx) & (np.abs(ey) <= hy)
    plan = row.get("set_in")
    if plan:
        wx, wy = float(row["half"][0]) - BED_HOLD_MARGIN - SET_IN_OVER, float(row["half"][1]) - BED_HOLD_MARGIN - SET_IN_OVER
        for side, value, limit in (("east", ex, wx), ("west", -ex, wx), ("north", ey, wy), ("south", -ey, wy)):
            if side not in plan["open"]:
                inside = inside & (value <= limit)
        if plan.get("cover") is not None:       # behind the door's plane the land comes over the model (set_in_cover())
            inside = inside & (open_along(plan["open"][0], ex, ey) >= plan["cover"])
    return bed_outline.keep(row, inside, ex, ey, CELL)


def held_beds(rows):
    """The socket rows whose bed the passes after the surface keep (hold_beds(), bed_mask()): laid, drawn, AWAY gems with a bed."""
    return [r for r in rows if r.get("laid") and r.get("drawn", True) and away_row(r) and "half" in r and "level" in r]


def bed_mask(rows, shape, west, north, per, water=None):
    """A bool mask of `shape` of every held_beds() bed's points (bed_points()): the land passes after the surface keep off it (side land's
    notches, the banks: tools/planes_join.py adds it to their `held` and `firm`). `water` (bool of `shape`): points that are never the bed's
    (hold_beds())."""
    import numpy as np
    mask = np.zeros(shape, bool)
    for row in held_beds(rows):
        got = bed_points(row, shape, west, north, per)
        if got is not None:
            j0, i0, inside, _ditch = got
            mask[j0:j0 + inside.shape[0], i0:i0 + inside.shape[1]] |= inside
        if row.get("waterway"):
            mask |= waterway.mask_of(row, shape, west, north, per)
    return mask & ~water if water is not None else mask


def hold_beds(rows, fine, west, north, per, wet=None, water=None):
    """The bed of every laid, drawn AWAY gem put back at its level on the final land grid `fine` (in place): every point of bed_points(). The
    bed is the gem's: the passes after the surface (the side land, the banks, the pits, the valley cuts, the water's beds) shape the land round
    it, never under it (landing 4b17906d8, 2026-11-22: three new beds came out 1.15 to 1.64 off their levels where a way from a lower
    neighbour was notched into them, R6 failed and none was drawn). bed_mask() keeps the passes off it in the first place; this is the last
    word before R6. A gem with a room on or atop it keeps its land as the passes left it (its bed is its rooms' plates: the Crown of
    Weathertop). A `set_in` gem's land is raised first (set_in_land(); `wet`: the water, which it leaves), so the bed has the last word over it.
    A gem's `ditch` (ditch_part()) is held its depth under the level. `water` (bool over `fine`): points that are never the bed's, the
    open-water sides' strips as the verify reads them (bake/side_plan/open_sides.py checked_mask()): a river leaving a room through such a side runs
    on under a bed beside it (s1129o: gem.rivendell-house's bed at 14.0 set a corner of the Rapids 6969's east side 4.2 over its water).
    Returns {gem id: points set}."""
    set_in_land(rows, fine, west, north, per, wet)
    out = {}
    for row in held_beds(rows):
        got = bed_points(row, fine.shape, west, north, per)
        if got is None:
            continue
        j0, i0, inside, ditch = got
        window = fine[j0:j0 + inside.shape[0], i0:i0 + inside.shape[1]]
        if water is not None:
            inside = inside & ~water[j0:j0 + inside.shape[0], i0:i0 + inside.shape[1]]
            ditch = ditch & inside
        window[inside] = float(row["level"])
        if ditch.any():
            window[ditch] = float(row["level"]) - float(row["ditch"]["depth"])      # the dike before its gate (ditch_part())
        if row.get("waterway"):
            waterway.hold(row, fine, west, north, per)
        out[str(row["id"])] = int(inside.sum())
    return out


def set_in_land(rows, fine, west, north, per, wet=None):
    """The land of every drawn `set_in` gem raised round its model on the final land grid `fine` (in place): up against its closed walls and
    SET_IN_OVER over their top edge to its crest (the model's top + SET_IN_COVER, with a wander), falling away at SET_IN_SLOPE until it meets
    the land; only ever up. It comes in from nothing behind an open wall, so a door's wall and its approach stay as they are, and it stays in
    its plan's `cells` (set_in_plan()), easing out over SET_IN_FADE before their edge. With a plan's `cover` (set_in_cover()) it also stands at
    the crest over the model itself, behind the door's plane. `wet` (bool over `fine`): the water and SET_IN_SHORE points beside it are never
    raised, the rock ends at the bank with no easing (a river in a free cell beside the Wolf's Gate). Returns {gem id: points raised}."""
    import numpy as np
    from bake.shared.noise import value_noise
    out = {}
    for row in rows:
        plan = row.get("set_in")
        if not plan or not row.get("laid") or not row.get("drawn", True):
            continue
        cells = {tuple(c) for c in plan["cells"]}
        cx, cy = float(row["centre"][0]) * CELL, float(row["centre"][1]) * CELL
        mx, my = float(row["half"][0]) - BED_HOLD_MARGIN, float(row["half"][1]) - BED_HOLD_MARGIN
        crest = float(row["level"]) + float(plan["top"]) + SET_IN_COVER
        i0 = max(int((min(c[0] for c in cells) - 1 - (west - 0.5)) * per), 0)
        i1 = min(int((max(c[0] for c in cells) + 2 - (west - 0.5)) * per), fine.shape[1])
        j0 = max(int(((north + 0.5) - (max(c[1] for c in cells) + 2)) * per), 0)
        j1 = min(int(((north + 0.5) - (min(c[1] for c in cells) - 1)) * per), fine.shape[0])
        if i1 <= i0 or j1 <= j0:
            continue
        jj, ii = np.mgrid[j0:j1, i0:i1]
        wx = ((ii + 0.5) / per + (west - 0.5)) * CELL
        wy = ((north + 0.5) - (jj + 0.5) / per) * CELL
        a = math.radians(float(row.get("turn", 0.0)))
        c, sn = math.cos(a), math.sin(a)
        ex, ey = c * (wx - cx) + sn * (wy - cy), -sn * (wx - cx) + c * (wy - cy)
        qx, qy = np.abs(ex) - mx, np.abs(ey) - my
        d = np.hypot(np.maximum(qx, 0.0), np.maximum(qy, 0.0)) + np.minimum(np.maximum(qx, qy), 0.0)
        weight = np.ones(d.shape)       # the sides left open: nothing past their wall, coming in over SET_IN_RETURN behind it
        for side, value, half in (("east", ex, mx), ("west", -ex, mx), ("north", ey, my), ("south", -ey, my)):
            if side in plan["open"]:
                t = np.clip((half - value) / SET_IN_RETURN, 0.0, 1.0)
                weight = np.minimum(weight, t * t * (3.0 - 2.0 * t))
        cx_of, cy_of = np.floor(wx / CELL + 0.5).astype(int), np.floor(wy / CELL + 0.5).astype(int)
        allowed = np.zeros(d.shape, bool)
        for x, y in cells:
            allowed |= (cx_of == x) & (cy_of == y)
        for w, so, e, no in plan.get("off") or ():
            allowed &= ~((wx / CELL >= w) & (wx / CELL <= e) & (wy / CELL >= so) & (wy / CELL <= no))
        steps = int(math.ceil(SET_IN_FADE * per / CELL)) + 1            # the ease off the edge of its cells, a ring of points at a time
        ease, ring = np.zeros(d.shape), allowed | (fine[j0:j1, i0:i1] >= crest - SET_IN_ROUGH)     # (land already at the crest is no edge to ease from)
        for _ in range(steps):
            ease += ring
            inner = ring.copy()
            inner[1:, :] &= ring[:-1, :]
            inner[:-1, :] &= ring[1:, :]
            inner[:, 1:] &= ring[:, :-1]
            inner[:, :-1] &= ring[:, 1:]
            inner[0, :] = inner[-1, :] = inner[:, 0] = inner[:, -1] = False
            ring = inner
        weight = weight * np.clip((ease - 0.5) / (steps - 0.5), 0.0, 1.0)
        rough = SET_IN_ROUGH * (2.0 * value_noise(wx / 5.0 + 11.3, wy / 5.0 + 4.7) - 1.0) \
            + 0.5 * SET_IN_ROUGH * (2.0 * value_noise(wx / 2.3 + 2.9, wy / 2.3 + 7.1) - 1.0)
        full = crest + rough * np.clip(d / 2.0, 0.0, 1.0) - SET_IN_SLOPE * np.maximum(d, 0.0)
        over = np.zeros(d.shape, bool)
        if plan.get("cover") is not None:
            over = (d < 0.0) & (open_along(plan["open"][0], ex, ey) < plan["cover"])
            full = np.where(over, crest + np.abs(rough), full)         # (never under the crest: the model's top stays buried)
        window = fine[j0:j1, i0:i1]
        dry = np.ones(d.shape, bool)
        if wet is not None:
            near = wet[j0:j1, i0:i1].copy()
            for _ in range(SET_IN_SHORE):
                grown = near.copy()
                grown[1:, :] |= near[:-1, :]
                grown[:-1, :] |= near[1:, :]
                grown[:, 1:] |= near[:, :-1]
                grown[:, :-1] |= near[:, 1:]
                near = grown
            dry = ~near
        up = allowed & dry & ((d >= -SET_IN_OVER) | over) & (weight > 0.0) & (full > window)     # (eased from the land as it is, so the edge of the raise has no step)
        window[up] += ((full - window) * weight)[up]
        out[str(row["id"])] = int(up.sum())
    return out


def interior_samples(row, reach, bx, by):
    import numpy as np
    (x0, x1), (y0, y1) = held_box(row)
    if min(x1 - x0, y1 - y0) < 2 * reach:
        return
    xs = np.linspace(x0 + reach, x1 - reach, math.ceil((x1 - x0) / reach) - 1)
    ys = np.linspace(y0 + reach, y1 - reach, math.ceil((y1 - y0) / reach) - 1)
    x, y = np.meshgrid(xs, ys)
    inside = np.ones_like(x, dtype=bool)
    for dx in (-reach, 0.0, reach):
        for dy in (-reach, 0.0, reach):
            inside &= held_part(row, x + dx, y + dy, bx, by)
    yield from zip(x[inside], y[inside], strict=True)


def post(rows, land_at, steep_pairs, steep_walks):
    """R6 and the bed on the final land, at the end of the planes' join: for each drawn socket row (surface.json `sockets.list`, edited:
    `drawn`, `fails`), the land at its bed's middle and across its inner part meets its level within FLOOR_TOL, and none of its ways in is
    left over the walk rule by the side land (`steep_pairs` [[a, b]], bake/side_pieces/side_land.py) or by the surface (`steep_walks` [{a, b, ...}]).
    `land_at(x, y)` the final land at (units east, north). Returns the faults found, [(gem id, fault)]."""
    steep = {tuple(sorted((str(a), str(b)), key=int)) for a, b in steep_pairs}
    steep |= {tuple(sorted((str(w["a"]), str(w["b"])), key=int)) for w in steep_walks if w["grade"] > w["limit"] + GRADE_TOL}
    found = []
    for row in rows:
        if not row.get("laid") or not row.get("drawn", True):
            continue
        climbed = {tuple(sorted((str(a), str(b)), key=int)) for a, b in row.get("climbs") or ()}     # (a climbed way: no walk rule)
        new = []
        cx, cy = row["centre"]
        hx, hy = row["half"]
        a = math.radians(row.get("turn", 0.0))
        c, s = math.cos(a), math.sin(a)
        worst, read = 0.0, 0
        reach = point_reach(row.get("turn", 0.0))
        bx, by = hx - BED_HOLD_MARGIN, hy - BED_HOLD_MARGIN
        (x0, x1), (y0, y1) = held_box(row)
        wide, deep = x1 - x0 - 2.0 * reach, y1 - y0 - 2.0 * reach        # (the part whose triangles are all bed)
        for fx, fy in ((0.5, 0.5), (0.25, 0.25), (0.75, 0.25), (0.25, 0.75), (0.75, 0.75)):      # its middle and its quarters' middles
            if wide < 0.0 or deep < 0.0:
                break
            ex, ey = x0 + reach + fx * wide, y0 + reach + fy * deep
            if not all(bool(held_part(row, ex + dx, ey + dy, bx, by)) for dx in (-reach, reach) for dy in (-reach, reach)):
                continue                # (the land's triangles under the sample, all of them the bed's: bed_outline's notches, a buried part)
            x, y = cx * CELL + c * ex - s * ey, cy * CELL + s * ex + c * ey
            worst = max(worst, abs(float(land_at(x, y)) - row["level"]))
            read += 1
        if not read and (row.get("notches") or row.get("waterway")):
            for ex, ey in interior_samples(row, reach, bx, by):
                x, y = cx * CELL + c * ex - s * ey, cy * CELL + s * ex + c * ey
                worst = max(worst, abs(float(land_at(x, y)) - row["level"]))
                read += 1
        if not read:
            new.append(fault("R6", next(iter(row.get("floors") or {}), row.get("carrier")),
                             "the bed has no point whose land is all bed (set_in_cover(), held_part())"))
        if worst > FLOOR_TOL:
            member = next(iter(row.get("floors") or {}), row.get("carrier"))
            new.append(fault("R6", member, "the bed on the final land stands %.2f off its level %.2f" % (worst, row["level"])))
        for key, (t, u) in sorted(socket_ways(row).items()):
            if key in steep and key not in climbed:
                new.append(fault("R6", t, "the way %s-%s is over the walk rule on the final land%s" % (
                    t, u, " (a stair)" if [t, u] in row.get("stairs", []) else "")))
        if new:
            row["drawn"] = False
            row.setdefault("fails", []).extend(new)
            found += [(row["id"], f) for f in new]
    return found


RIM_RULE = "R15"         # a bed's side that drops more than the land between can ease: a WARNING (the gem stays drawn, ADR 0151), an owned cliff
RIM_REACH = 16.0         # units past a bed's outline the rim check looks for held land across (one cell)
RIM_STEP = 0.5           # units of the march outward from the outline
RIM_STATION = 1.0        # units between two stations along a side (from RIM_STATION in from its corners)


def _bed_frame(row):
    """(centre x, y units, cos, sin of the turn, half extents east, north) of a laid socket row's bed: its plate's outline (socket_bed.
    socket_sd()), where the free land round it begins."""
    a = math.radians(float(row.get("turn", 0.0)))
    return (float(row["centre"][0]) * CELL, float(row["centre"][1]) * CELL, math.cos(a), math.sin(a),
            float(row["half"][0]), float(row["half"][1]))


def rim_beds(rows):
    """The socket rows whose bed the rim check reads (rim_sides()): laid, drawn, with a bed's middle, half extents and level."""
    return [r for r in rows if r.get("laid") and r.get("drawn", True) and r.get("centre") and r.get("half") and r.get("level") is not None]


def rim_sides(row, rows, plates, floors=None):
    """R15, the one rule of a gem bed's rim (FIX.688; the stage, socket_fit.mark_rims(), and the release verify read it): each side of socket
    row `row`'s bed (north, east, south, west of the gem's own frame; its plate's outline, `half`) that meets held land at another level within
    RIM_REACH, whose drop is
    more than a steep natural slope carries in the free gap between them (surface_recipe.CUT_GRADE x the gap, surface_cuts.room_cuts()'
    test of a room's side). Held land across: another drawn gem's bed (`rows`, its outline at its level) or a room's plate
    (surface.json `plates`: its `rim` round `c`, at `floors`[id] (heights.json's final floor, else its `f`) on its `tilt`); not the bed's own
    rooms, not its ways in or climbs (their walk is R6's), not water or a bridge's deck. A drop under STEP_MAX is no different level.
    Returns [{rule, side, drop, gap, across, along: [from, to]}] (`along` units along the side, east or north of the gem's frame, where the
    side does not fit; `drop` and `gap` at the worst station), [] for a bed whose every side fits."""
    import numpy as np
    from bake.shared.surface_recipe import CUT_GRADE, STEEP_CUT
    floors = floors or {}
    cx, cy, c, s, hx, hy = _bed_frame(row)
    level = float(row["level"])
    own = {str(row.get("bed"))} | {str(i) for i in (row.get("rooms") or {})} | {str(i) for i in (row.get("floors") or {})}
    own |= {str(i) for pair in list(row.get("ways_in") or ()) + list(row.get("climbs") or ()) for i in pair}
    reach = math.hypot(hx, hy) + RIM_REACH
    others = []         # (id, inside(x, y) -> bool array, level(x, y))
    for other in rim_beds(rows):
        if other is row or other.get("id") == row.get("id"):
            continue
        ox, oy, oc, os_, ohx, ohy = _bed_frame(other)
        if math.hypot(ox - cx, oy - cy) > reach + math.hypot(ohx, ohy):
            continue

        def inside(x, y, ox=ox, oy=oy, oc=oc, os_=os_, ohx=ohx, ohy=ohy):
            ex, ey = oc * (x - ox) + os_ * (y - oy), -os_ * (x - ox) + oc * (y - oy)
            return (np.abs(ex) <= ohx) & (np.abs(ey) <= ohy)
        others.append((str(other.get("bed") or other["id"]), inside, lambda x, y, f=float(other["level"]): np.full(np.shape(x), f)))
    for pid, p in plates.items():
        pid = str(pid)
        if pid in own or p.get("kind") == "bridge" or p.get("class") == "water" or not p.get("rim") or "c" not in p:
            continue
        px, py = float(p["c"][0]) * CELL, float(p["c"][1]) * CELL
        if math.hypot(px - cx, py - cy) > reach + max(p["rim"]):
            continue
        tx, ty = (p.get("tilt") or (0.0, 0.0))
        f = float(floors.get(pid, p["f"]))

        def inside(x, y, px=px, py=py, rim=p["rim"]):
            return np.hypot(x - px, y - py) <= rim_radius(rim, np.arctan2(y - py, x - px))
        others.append((pid, inside, lambda x, y, px=px, py=py, f=f, tx=tx, ty=ty: f + tx * (x - px) + ty * (y - py)))
    out = []
    if not others:
        return out
    d = np.arange(0.0, RIM_REACH + RIM_STEP / 2.0, RIM_STEP)
    for side, (nx, ny) in sorted(STEP_OF.items(), key=lambda kv: BEARING[kv[0]]):
        edge, span = (hx, hy) if nx else (hy, hx)
        along = np.arange(-span + RIM_STATION, span - RIM_STATION + 1e-9, RIM_STATION) if span > RIM_STATION else np.array([0.0])
        # the stations' points in the gem's frame, (stations, steps): out from the outline along the side's normal
        ex = nx * (edge + d[None, :]) + (0.0 if nx else 1.0) * along[:, None]
        ey = ny * (edge + d[None, :]) + (1.0 if nx else 0.0) * along[:, None]
        x, y = cx + c * ex - s * ey, cy + s * ex + c * ey
        gap = np.full(along.shape, np.inf)
        drop = np.zeros(along.shape)
        who = np.full(along.shape, "", dtype=object)
        for oid, inside, at in others:
            hit = inside(x, y)
            first = np.where(hit.any(axis=1), np.argmax(hit, axis=1), -1)
            k = np.nonzero((first >= 0) & (d[np.maximum(first, 0)] < gap))[0]
            if not len(k):
                continue
            g = d[first[k]]
            gap[k] = g
            drop[k] = np.abs(level - at(x[k, first[k]], y[k, first[k]]))
            who[k] = oid
        bad = np.isfinite(gap) & (drop >= STEEP_CUT) & (drop > CUT_GRADE * np.where(np.isfinite(gap), gap, 0.0))
        if not bad.any():
            continue
        worst = int(np.argmax(np.where(bad, drop - CUT_GRADE * np.where(np.isfinite(gap), gap, 0.0), -np.inf)))
        out.append({"rule": RIM_RULE, "side": side, "drop": round(float(drop[worst]), 2), "gap": round(float(gap[worst]), 2),
                    "across": str(who[worst]), "along": [round(float(along[bad].min()), 2), round(float(along[bad].max()), 2)]})
    return out


def rim_floors(heights_rooms):
    """{room id: its final floor} of heights.json `rooms` (rim_sides()' `floors`)."""
    return {str(k): float(v["floor"]) for k, v in (heights_rooms or {}).items() if isinstance(v, dict) and v.get("floor") is not None}


def mark_rims(rows, plates, floors=None):
    """R15 on the final land (the end of the planes' join, after post()): each drawn bed's `rim` (rim_sides()), its sides that drop more than
    the land between can ease, which the faces' kinds draw as an owned cliff (bake/planes/face_kinds.py rim_points(), abrupt_face.rim_census()). A
    warning, never a fail: the gem stays drawn (ADR 0151: a hand gem is always drawn). Returns {gem id: its rim warnings} of the beds with any."""
    out = {}
    beds = rim_beds(rows)
    for row in rows:
        row.pop("rim", None)
    for row in beds:
        got = rim_sides(row, beds, plates, floors)
        if got:
            row["rim"] = got
            out[str(row["id"])] = got
    return out


def rim_band(row, warn, shape, west, north, per):
    """The fine points (a grid of `shape`, as bed_points() reads it) of the owned cliff of rim warning `warn` of socket row `row`: across
    the side `warn["side"]`, from a point inside the bed's held edge out to the land across (its `gap`) and a point past it, along the part
    `warn["along"]` that does not fit and a station either side. Returns (j0, i0, mask) or None."""
    import numpy as np
    cx, cy, c, s, hx, hy = _bed_frame(row)
    nx, ny = STEP_OF[warn["side"]]
    edge = hx if nx else hy
    pad = CELL / per
    lo, hi = edge - BED_HOLD_MARGIN - pad, edge + float(warn["gap"]) + pad
    a0, a1 = float(warn["along"][0]) - RIM_STATION, float(warn["along"][1]) + RIM_STATION
    reach = math.hypot(hi, max(abs(a0), abs(a1))) + pad
    rows_n, cols_n = shape
    i0 = max(int(math.floor(((cx - reach) / CELL - (west - 0.5)) * per - 0.5)), 0)
    i1 = min(int(math.ceil(((cx + reach) / CELL - (west - 0.5)) * per - 0.5)) + 1, cols_n)
    j0 = max(int(math.floor(((north + 0.5) - (cy + reach) / CELL) * per - 0.5)), 0)
    j1 = min(int(math.ceil(((north + 0.5) - (cy - reach) / CELL) * per - 0.5)) + 1, rows_n)
    if i1 <= i0 or j1 <= j0:
        return None
    jj, ii = np.mgrid[j0:j1, i0:i1]
    x = ((ii + 0.5) / per + (west - 0.5)) * CELL - cx
    y = ((north + 0.5) - (jj + 0.5) / per) * CELL - cy
    ex, ey = c * x + s * y, -s * x + c * y
    out_, along = (nx * ex, ey) if nx else (ny * ey, ex)
    return j0, i0, (out_ >= lo) & (out_ <= hi) & (along >= a0) & (along <= a1)


def line(row):
    """The report line of a socket row (the bake's log)."""
    if not row.get("laid"):
        head = "not laid"
    elif not row.get("drawn", True):
        head = "laid at %.2f, NOT DRAWN" % row["level"]
    else:
        head = "laid at %.2f, drawn" % row["level"]
    extra = ["%(rule)s %(room)s: %(detail)s" % f for f in row.get("fails") or []]
    if row.get("stairs"):
        extra.append("stairs on %s" % ", ".join("%s-%s" % tuple(p) for p in row["stairs"]))
    if row.get("climbs"):
        extra.append("climbed (steeper than a stair) %s" % ", ".join("%s-%s" % tuple(p) for p in row["climbs"]))
    if row.get("rim"):
        extra.append("warning %s rim cliffs %s" % (RIM_RULE, ", ".join("%(side)s %(drop).2f over %(gap).2f to %(across)s" % w for w in row["rim"])))
    if row.get("laid") is not None and not row.get("drawn", True) and row.get("fallback"):
        extra.append("draws %s" % ("its old drawing" if row["fallback"] == "old" else "nothing"))
    if row.get("reason") and not row.get("fails"):
        extra.append(row["reason"])
    return "socket %s: %s%s" % (row["id"], head, ("; " + "; ".join(extra)) if extra else "")
