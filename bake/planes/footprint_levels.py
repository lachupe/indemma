"""FIX.971: the level a world footprint's ground stands at, the bake's (ADR 0286). The game stood a space with no level of its rooms
on the mean of the land under its cells (SpaceGround.unbaked(), deleted): across a cliff its words state, that mean laid flat ground
over the cliff (the tunnel under Trail End, 8657 N and 123123 N). The bake gives every world space a level, heights.json `spaces`
{space id: {"level"}}, which LayoutLand.space_level() reads, the one reader:

  a miniature: its level of FIX.366 (bake/inputs/miniature_levels.py);
  "room": the floor of its front room, a deck's of heights.json `fixed` where that room has no land of its own (a room up a tree);
  "cells" with a hand's ground room (a Portal other than the front with `stands` "room", the room whose ground the place shares, as the
  east priest's temple shares the hill of Among the Ruins 5705 above its front room's slope): that room's floor;
  "cells" whose front room is up a tree (heights.json `fixed`, kind "aloft"): the deck's floor, where its way in is
  (aloft_fronts.stand()), never the land under the branch;
  "cells", read where rooms meet its footprint, never a mean of the land across a face, the first of:
    1. the front room stands on it (a room of storey 0 on one of its cells: there is no side between them), or meets it openly (a room of
       storey 0 in a cell beside it whose side letter toward it is neither C nor L): its floor;
    2. the rooms that meet it openly agree within LAND_STEP: the median of their floors;
    3. they do not: the floor of the open room nearest the front room's floor; with no front floor, of the open room nearest the
       front Portal's spot;
    4. no room meets it openly: the far end of the face across the side of a room beside it, as closed_sides measures it
       (closed_sides.face_ends(): the floor and the face's rise, or less its fall): the front room's where it is beside, else the faces'
       median where their far ends agree within LAND_STEP, else the face of the room nearest the front Portal's spot;
    5. no room beside: the land at the front Portal's spot.
Every rule reads the side letters as the last steps leave them (final(): closed_sides and the exits rule first): the front room
of the tunnel under Trail End read open by the letter before closed_sides took rule 1, and closed_sides then shut that side (a cliff).
A footprint none of these reach has no level and is listed: a bake defect the rule test counts. Each level's rule is in the bake's report
(`by`), never in the game's file.

Whether a room and a footprint meet as one ground is the bake's too, where it knows both numbers: heights.json `spaces` {id: {"level",
"meets": [room ids]}} (meets()), the rooms of storey 0 beside the footprint whose side letter toward it, after closed_sides and the exits
rule, is neither C nor L, and whose floor is within LAND_STEP of its level, never a realised room of a miniature (its row has a
"level") and never a room off its ground (the answer's `levels` `rooms` lift past LIFT_OFF_LAND: miniature_levels.on_ground(), the bake's
mirror of the owner MapLayout.on_its_ground(), facts row room.on_ground). A miniature's footprint meets none. The game's
GroundEdges.room_meets_foot() reads that list and nothing else.
A space whose hand entry states `front_rise` (the stair from its front down into it) lies that far under the level the rules give.
"""
from __future__ import annotations

import math
import statistics

from bake.side_plan import closed_sides
from bake.inputs import miniature_levels
from bake.side_plan import side_record as sr
from bake.shared.grid import STEP_MAX as LAND_STEP

TOWARD = {"n": (0, 1), "e": (1, 0), "s": (0, -1), "w": (-1, 0)}
SHUT = (sr.CLIFF_LETTER, sr.CLIMB_LETTER)


def cells_of(blocks, box, storeys):
    """{(east, north) cell: [room ids]} of the rooms of storey 0 the land holds (closed_sides.blocks_of()), by the cells they take."""
    out = {}
    for rid, b in blocks.items():
        if storeys.get(rid) != 0:
            continue
        for cx in range(b[4][0], b[4][1] + 1):
            for cy in range(b[5][0], b[5][1] + 1):
                out.setdefault((box["west"] + cx, box["north"] - cy), []).append(rid)
    return out


def beside(footprint, rooms, at):
    """({room: floor} of the rooms that meet the footprint openly, {room: (floor, its side toward the footprint)} of those whose side is shut)."""
    cells = set(map(tuple, footprint))
    open_, shut = {}, {}
    for x, y in sorted(cells):
        for side, (dx, dy) in TOWARD.items():
            if (x + dx, y + dy) in cells:
                continue
            for rid in at.get((x + dx, y + dy), ()):
                row = rooms[rid]
                if row.get("floor") is None:
                    continue
                toward = sr.OPPOSITE[side]
                if row["sides"][sr.SIDE_ORDER.index(toward)] in SHUT:
                    shut.setdefault(rid, (float(row["floor"]), toward))
                else:
                    open_[rid] = float(row["floor"])
    return open_, shut


def nearest(rooms_at, blocks, spot):
    """The room of `rooms_at` whose middle is nearest `spot` (east, north), the lower id on a tie."""
    return min(sorted(rooms_at, key=int), key=lambda r: math.hypot(blocks[r][0] - spot[0], blocks[r][1] - spot[1]))


def level_of(space, rooms, blocks, at, face_end, land_at, fixed=None):
    """(the level of a space of the answer's `levels` `spaces` {"by", "front", "display", "footprint", "front_at", "rise"} that is no miniature, or
    None, the rule that gave it). `face_end(room, side)`: closed_sides.face_ends() of one side; `land_at(east, north)`: the final land;
    `fixed`: heights.json `fixed`."""
    front = space.get("front") or ""
    front_floor = (rooms.get(front) or {}).get("floor")
    spot = space.get("front_at")
    if space.get("by") == "room":
        stood = ((fixed or {}).get(front) or {}).get("floor") if front_floor is None else front_floor
        return (None, "room: no front floor") if stood is None else (round(float(stood), 4), "room")
    ground_floor = (rooms.get(space.get("ground_room") or "") or {}).get("floor")
    if space.get("by") == "cells" and ground_floor is not None:
        return round(float(ground_floor), 4), "ground room by hand"
    deck = (fixed or {}).get(front) or {}
    if space.get("by") == "cells" and front_floor is None and deck.get("kind") == "aloft":
        return round(float(deck["floor"]), 4), "front up a tree"
    if space.get("by") != "cells" or not space.get("footprint"):
        return None, "no footprint"
    if front_floor is not None and any(front in at.get(tuple(cell), ()) for cell in space["footprint"]):
        return round(float(front_floor), 4), "front on it"
    open_, shut = beside(space["footprint"], rooms, at)
    if front in open_:
        return round(open_[front], 4), "front open"
    if open_:
        floors = sorted(open_.values())
        if floors[-1] - floors[0] <= LAND_STEP:
            return round(float(statistics.median(floors)), 4), "open agree"
        if front_floor is not None:
            pick = min(sorted(open_, key=int), key=lambda r: abs(open_[r] - float(front_floor)))
            return round(open_[pick], 4), "open nearest the front floor"
        if spot is not None:
            return round(open_[nearest(open_, blocks, spot)], 4), "open nearest the front Portal"
        return None, "open disagree, no front"
    if shut:
        ends = {rid: floor + face_end(rid, side) for rid, (floor, side) in shut.items()}
        if front in ends:
            return round(ends[front], 4), "face of the front room"
        values = sorted(ends.values())
        if values[-1] - values[0] <= LAND_STEP:
            return round(float(statistics.median(values)), 4), "faces agree"
        if spot is not None:
            return round(ends[nearest(ends, blocks, spot)], 4), "face nearest the front Portal"
        return None, "faces disagree, no front"
    if spot is not None:
        return round(float(land_at(*spot)), 4), "land at the front Portal"
    return None, "nothing beside, no front Portal"


def levels(spec, rooms, blocks, box, storeys, miniatures, face_end, land_at, fixed=None):
    """({space id: {"level"}} for every world space of the answer's `levels` `spaces` (`spec`) that gets one, {space id: the rule} of those,
    {space id: why} of those that get none). `miniatures` {space id: level} (miniature_levels()), taken as they are."""
    at = cells_of(blocks, box, storeys)
    out, by, unlevelled = {}, {}, {}
    for sid in sorted(spec):
        if sid in miniatures:
            out[sid] = {"level": round(float(miniatures[sid]), 4)}
            by[sid] = "miniature"
            continue
        if spec[sid].get("display") == "miniature":
            continue
        level, how = level_of(spec[sid], rooms, blocks, at, face_end, land_at, fixed)
        if level is None:
            if spec[sid].get("footprint") or spec[sid].get("by") == "room":
                unlevelled[sid] = how
            continue
        out[sid] = {"level": round(level - float(spec[sid].get("rise", 0.0)), 4)}
        by[sid] = how
    return out, by, unlevelled


def left_off(spec, rooms, blocks, box, storeys, out, by, lifts=None):
    """{space id: {room: (floor - level, its open side letters toward the footprint)}} of every footprint of `out` but a miniature's, by any
    rule: each room that would meet it (meets()) but stands more than LAND_STEP off its level. Only a cell no room of storey 0 stands on is
    the footprint's own ground: across any other the room beside meets the room there, floor to floor, and is not listed."""
    lifts = lifts or {}
    at = cells_of(blocks, box, storeys)
    found = {}
    for sid, how in sorted(by.items()):
        footprint = set(map(tuple, (spec.get(sid) or {}).get("footprint") or ()))
        if how == "miniature":
            continue
        for x, y in sorted(footprint - set(at)):
            for side, (dx, dy) in TOWARD.items():
                if (x + dx, y + dy) in footprint:
                    continue
                for rid in at.get((x + dx, y + dy), ()):
                    row = rooms[rid]
                    letter = row["sides"][sr.SIDE_ORDER.index(sr.OPPOSITE[side])]
                    if row.get("floor") is None or "level" in row or letter in SHUT or not miniature_levels.on_ground(lifts.get(rid)):
                        continue
                    off = float(row["floor"]) - out[sid]["level"]
                    if abs(off) > LAND_STEP:
                        letters = found.setdefault(sid, {}).get(rid, (0.0, ""))[1]
                        found[sid][rid] = (round(off, 2), "".join(sorted(set(letters) | {letter})))
    return found


def meets(spec, rooms, blocks, box, storeys, out, by, lifts=None):
    """{space id: [room ids]} for every space of `out`: the rooms that meet its footprint as one ground, by the final side letters.
    `lifts` the answer's `levels` `rooms` ({room: {"lift", ...}})."""
    lifts = lifts or {}
    at = cells_of(blocks, box, storeys)
    found = {}
    for sid in sorted(out):
        footprint = (spec.get(sid) or {}).get("footprint")
        if by.get(sid) == "miniature" or not footprint:
            found[sid] = []
            continue
        open_, _shut = beside(footprint, rooms, at)
        level = out[sid]["level"]
        found[sid] = sorted((rid for rid, floor in open_.items() if abs(floor - level) <= LAND_STEP and "level" not in rooms[rid]
                             and miniature_levels.on_ground(lifts.get(rid))), key=int)
    return found


def final(rooms, spec, miniatures, lifts, blocks, box, storeys, face_end, land_at, settle_sides, fixed=None):
    """settle_sides(rooms) first, the last steps that write a side's letter (closed_sides, then the exits rule), then levels(), meets() and
    left_off() on those final letters, in one go: no rule reads a letter a later step can change. Returns (heights.json `spaces` {id:
    {"level", "meets"}}, what settle_sides returned, the report {"by", "unlevelled", "left_off"})."""
    settled = settle_sides(rooms)
    out, by, unlevelled = levels(spec, rooms, blocks, box, storeys, miniatures, face_end, land_at, fixed)
    for sid, ids in meets(spec, rooms, blocks, box, storeys, out, by, lifts).items():
        out[sid]["meets"] = ids
    return out, settled, {"by": by, "unlevelled": unlevelled, "left_off": left_off(spec, rooms, blocks, box, storeys, out, by, lifts)}


def stage(rooms, answer, miniatures, world, map_path, settle_sides, fixed=None):
    """final() on the final land of the world folder `world` and heights.json `rooms`, with the map's storeys."""
    import numpy as np
    from bake.shared import land_samples
    from bake.shared import mapxml
    box = world.load("world.json")["box"]
    fine = np.asarray(land_samples.load_fine(world))
    cuts = land_samples.load_cuts(world)
    blocks = closed_sides.blocks_of(rooms, box)
    storeys = {str(room.id): room.z for room in mapxml.rooms_of(map_path)}

    def face_end(rid, side):
        return closed_sides.face_ends(fine, cuts, box, blocks, {(rid, side)})[(rid, side)]

    def land_at(east, north):
        return land_samples.sample(fine, box, east, north)

    return final(rooms, (answer or {}).get("spaces") or {}, miniatures, (answer or {}).get("rooms") or {}, blocks, box, storeys, face_end,
                 land_at, settle_sides, fixed)
