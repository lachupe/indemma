"""FIX.971: the level a world footprint's ground stands at, the bake's (ADR 0286). The game stood a space with no level of its rooms
on the mean of the land under its cells (SpaceGround.unbaked(), deleted): across a cliff its words state, that mean laid flat ground
over the cliff (the tunnel under Trail End, 8657 N and 123123 N). The bake gives every world space a level, heights.json `spaces`
{space id: {"level"}}, which LayoutLand.space_level() reads, the one reader:

  a miniature: its level of FIX.366 (bake/inputs/miniature_levels.py);
  "room": the floor of its front room;
  "cells" with a hand's ground room (a Portal other than the front with `stands` "room", the room whose ground the place shares, as the
  east priest's temple shares the hill of Among the Ruins 5705 above its front room's slope): that room's floor;
  "cells", read where rooms meet its footprint, never a mean of the land across a face, the first of:
    1. the front room meets it openly (a room of storey 0 in a cell beside it whose side letter toward it is neither C nor L): its floor;
    2. the rooms that meet it openly agree within LAND_STEP: the median of their floors;
    3. they do not: the floor of the open room nearest the front room's floor; with no front floor, of the open room nearest the
       front Portal's spot;
    4. no room meets it openly: the far end of the face across the side of a room beside it, as closed_sides measures it
       (closed_sides.face_ends(): the floor and the face's rise, or less its fall): the front room's where it is beside, else the faces'
       median where their far ends agree within LAND_STEP, else the face of the room nearest the front Portal's spot;
    5. no room beside: the land at the front Portal's spot.
The level is decided once (FIX.976, option 1 of its order question, the Stabilize session's choice): every rule reads the side letters
as they stand before closed_sides, the floors as the planes stage ends and the land before the stamp (decide()); stamp() lays the level
into the land under the footprint; closed_sides and the exits rule then measure that land, and their letters are final. meets() and
left_off() only read those letters; nothing moves a level after the stamp (ADR 0288's order, the level after the final letters, is
replaced: the land the letters are measured on now holds the level, so the letters follow the level and never the reverse).
A footprint is laid into the land only where it is seated on it (seats(), FIX.976 round 3, the Stabilize session's revision of ADR
0423 after the bake1217zk reds): its level within SEAT_LIMIT of the land the rooms and the hand shaped under its cells, and no land of
that shaping more than SEAT_LIMIT above it (a cave under its hill, a gem's summit). An unseated footprint keeps that land; its level
still stands in heights.json and its offset is reported (`on_the_land`). left_off() judges only the laid footprints. A miniature's
footprint is a footprint like any other (FIX.976 round 4, the Stabilize session's decision): its level of FIX.366 is laid by the same
stamp under the same seat rule; no stage lays it before. A land space (FEAT.118: its rooms are land rooms of the bake, the land's own
plates) keeps its level and is never stamped, and the stamp keeps every held AWAY gem's bed (socket_fit.bed_mask(): planes_join's
hold_beds() laid it at its level before), as it keeps the rooms' blocks and the doors' thresholds (FIX.976 round 5).
A footprint none of these reach has no level and is listed: a bake defect the rule test counts. Each level's rule is in the bake's report
(`by`), never in the game's file.

Whether a room and a footprint meet as one ground is the bake's too, where it knows both numbers: heights.json `spaces` {id: {"level",
"meets": [room ids]}} (meets()), the rooms of storey 0 beside the footprint whose side letter toward it, after closed_sides and the exits
rule, is neither C nor L, and whose floor is within LAND_STEP of its level, never a realised room of a miniature (its row has a
"level") and never a room off its ground (the answer's `levels` `rooms` lift past LIFT_OFF_LAND: miniature_levels.on_ground(), the bake's
mirror of the owner MapLayout.on_its_ground(), facts row room.on_ground). A miniature's footprint meets none. The game's
GroundEdges.room_meets_foot() reads that list and nothing else.
"""
from __future__ import annotations

import math
import statistics

from bake.side_plan import closed_sides
from bake.inputs import miniature_levels
from bake.side_plan import side_record as sr
from bake.shared.grid import FINE, STEP_MAX as LAND_STEP
from bake.land.room_heights import SEAT_LIMIT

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


def level_of(space, rooms, blocks, at, face_end, land_at):
    """(the level of a space of the answer's `levels` `spaces` {"by", "front", "display", "footprint", "front_at"} that is no miniature, or
    None, the rule that gave it). `face_end(room, side)`: closed_sides.face_ends() of one side; `land_at(east, north)`: the final land."""
    front = space.get("front") or ""
    front_floor = (rooms.get(front) or {}).get("floor")
    spot = space.get("front_at")
    if space.get("by") == "room":
        return (None, "room: no front floor") if front_floor is None else (round(float(front_floor), 4), "room")
    ground_floor = (rooms.get(space.get("ground_room") or "") or {}).get("floor")
    if space.get("by") == "cells" and ground_floor is not None:
        return round(float(ground_floor), 4), "ground room by hand"
    if space.get("by") != "cells" or not space.get("footprint"):
        return None, "no footprint"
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


def levels(spec, rooms, blocks, box, storeys, miniatures, face_end, land_at):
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
        level, how = level_of(spec[sid], rooms, blocks, at, face_end, land_at)
        if level is None:
            if spec[sid].get("footprint") or spec[sid].get("by") == "room":
                unlevelled[sid] = how
            continue
        out[sid] = {"level": level}
        by[sid] = how
    return out, by, unlevelled


def left_off(spec, rooms, blocks, box, storeys, out, laid, lifts=None):
    """{space id: {room: (floor - level, its side letter toward the footprint)}} of every footprint stamp() laid (`laid`), each room that
    would meet it (meets()) but stands more than LAND_STEP off its level with its side toward it open: a seam the land's own side rule left."""
    lifts = lifts or {}
    at = cells_of(blocks, box, storeys)
    found = {}
    for sid in sorted(set(out) & set(laid)):
        footprint = (spec.get(sid) or {}).get("footprint")
        if not footprint:
            continue
        open_, _shut = beside(footprint, rooms, at)
        level = out[sid]["level"]
        for rid, floor in sorted(open_.items()):
            if abs(floor - level) <= LAND_STEP or "level" in rooms[rid] or not miniature_levels.on_ground(lifts.get(rid)):
                continue
            letters = {rooms[rid]["sides"][sr.SIDE_ORDER.index(sr.OPPOSITE[side])] for x, y in footprint
                       for side, (dx, dy) in TOWARD.items() if rid in at.get((x + dx, y + dy), ())}
            found.setdefault(sid, {})[rid] = (round(floor - level, 2), "".join(sorted(letters)))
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


def seats(level, land):
    """Whether a footprint of `level` is laid into the land: `land` (the land the planes stage shaped, before the stamp, at the points the
    stamp would write) stands within SEAT_LIMIT of it on the mean and nowhere more than SEAT_LIMIT above it, no cover built over it."""
    return abs(float(land.mean()) - level) <= SEAT_LIMIT and float(land.max()) - level <= SEAT_LIMIT


def stamp(fine, box, spec, out, held):
    """The level of every footprint of `out`, a miniature's as any other, laid into `fine` (in place) under its cells where seats() it on
    the land `fine` holds, but the points `held` (bool, the rooms' blocks, the doors' thresholds, the water, the mouths' land), by
    land_mask.write() over the footprint's window with `held` kept. Returns ({space id: points laid}, {space id unseated: mean land - level})."""
    import numpy as np
    from bake.shared import land_mask
    rows, columns = fine.shape
    laid, on_the_land = {}, {}
    for sid in sorted(out):
        footprint = (spec.get(sid) or {}).get("footprint")
        if not footprint:
            continue
        under = np.zeros(fine.shape, bool)
        for x, y in set(map(tuple, footprint)):
            i0, j0 = (x - box["west"]) * FINE, (box["north"] - y) * FINE
            under[max(j0, 0):max(min(j0 + FINE, rows), 0), max(i0, 0):max(min(i0 + FINE, columns), 0)] = True
        free = under & ~held
        if not free.any():
            laid[sid] = 0
            continue
        level = out[sid]["level"]
        if not seats(level, fine[free]):
            on_the_land[sid] = round(float(fine[free].mean()) - level, 2)
            continue
        js, is_ = np.nonzero(under)
        j0, j1, i0, i1 = int(js.min()), int(js.max()) + 1, int(is_.min()), int(is_.max()) + 1
        keep = held[j0:j1, i0:i1]
        laid[sid] = land_mask.write(fine, np.full((j1 - j0, i1 - i0), level, fine.dtype), mask=under[j0:j1, i0:i1] & ~keep,
                                    win=(j0, j1, i0, i1), keep=keep)["written"]
    return laid, on_the_land


def decide(spec, rooms, miniatures, fine, cuts, box, storeys, held, land=()):
    """levels() on the letters and floors of heights.json `rooms` before closed_sides and on the land `fine` before the stamp, then stamp()
    into `fine` where seats() holds: the one decision of each footprint's level and of whether it is laid. A land space (`land`, the ids
    spaces.land_spaces() gives: a miniature whose rooms are land rooms of the bake, FEAT.118) keeps its level and is never stamped: its rooms
    are the land's own plates. Returns ({space id: {"level"}}, by, unlevelled, laid, on_the_land, storeys)."""
    from bake.shared import land_samples
    blocks = closed_sides.blocks_of(rooms, box)
    before = fine.copy()

    def face_end(rid, side):
        return closed_sides.face_ends(before, cuts, box, blocks, {(rid, side)})[(rid, side)]

    def land_at(east, north):
        return land_samples.sample(before, box, east, north)

    out, by, unlevelled = levels(spec, rooms, blocks, box, storeys, miniatures, face_end, land_at)
    laid, on_the_land = stamp(fine, box, spec, {sid: row for sid, row in out.items() if sid not in set(land)}, held)
    return out, by, unlevelled, laid, on_the_land, storeys


def final(rooms, spec, lifts, blocks, box, decided, settle_sides):
    """settle_sides(rooms) first, the last steps that write a side's letter (closed_sides on the stamped land, then the exits rule), then
    meets() and left_off() of the decided levels on those final letters; the levels stay as decided. Returns (heights.json `spaces` {id:
    {"level", "meets"}}, what settle_sides returned, the report {"by", "unlevelled", "left_off", "laid", "on_the_land"})."""
    out, by, unlevelled, laid, on_the_land, storeys = decided
    settled = settle_sides(rooms)
    spaces = {sid: dict(row) for sid, row in out.items()}
    for sid, ids in meets(spec, rooms, blocks, box, storeys, spaces, by, lifts).items():
        spaces[sid]["meets"] = ids
    return spaces, settled, {"by": by, "unlevelled": unlevelled, "laid": laid, "on_the_land": on_the_land,
                             "left_off": left_off(spec, rooms, blocks, box, storeys, spaces, laid, lifts)}


def kept(shape, box, rooms, doors, sockets=()):
    """The points no stamp() moves, of the grid of `shape`: each room's block (heights.json `rooms`), each door's whole threshold
    (door_sites.whole_mask(), `doors` world.json's list), which holds the land at the door room's floor out into the footprint, and each
    held AWAY gem's bed (socket_fit.bed_mask(), `sockets` surface.json's list), which planes_join's hold_beds() laid at its level."""
    from bake.edges import door_sites
    from bake.shared import land_samples
    from bake.sockets import socket_fit
    held = door_sites.whole_mask(shape, box, doors, rooms) | socket_fit.bed_mask(list(sockets), shape, box["west"], box["north"], FINE)
    for row in rooms.values():
        if row.get("core") and row.get("inset"):
            i0, i1, j0, j1 = land_samples.block_of(row)
            held[max(j0, 0):max(j1, 0), max(i0, 0):max(i1, 0)] = True
    return held


def lay(world, map_path, answer, miniatures, land=()):
    """decide() on the world folder `world` as the planes stage leaves its land and floors (after the floor cuts, before the contract records
    the files): the levels laid into height_fine.bin, none of a land space (`land`). Returns what final() takes as `decided`."""
    import numpy as np
    from bake.shared import land_samples, mapxml
    from bake.planes import mouth_held, walked_surface
    meta = world.load("world.json")
    box = meta["box"]
    rooms = world.load("heights.json")["rooms"]
    fine = np.array(land_samples.load_fine(world)).astype(np.float32)
    held = walked_surface.water_surface(world, fine) > fine + 0.05
    held |= mouth_held.laid_mask(world, fine.shape)
    held |= kept(fine.shape, box, rooms, (meta.get("doors") or {}).get("list") or [],
                 (world.load("surface.json").get("sockets") or {}).get("list") or [])
    decided = decide((answer or {}).get("spaces") or {}, rooms, miniatures, fine, land_samples.load_cuts(world), box,
                     {str(room.id): room.z for room in mapxml.rooms_of(map_path)}, held, land)
    world.put_fine(fine, meta)
    world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    return decided


def stage(rooms, answer, decided, world, settle_sides):
    """final() on heights.json `rooms`, after lay() stamped the levels `decided` (with the map's storeys)."""
    box = world.load("world.json")["box"]
    return final(rooms, (answer or {}).get("spaces") or {}, (answer or {}).get("rooms") or {}, closed_sides.blocks_of(rooms, box), box,
                 decided, settle_sides)
