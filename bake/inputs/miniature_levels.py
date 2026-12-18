"""FIX.366: the bake owns the floor height of a miniature. The game stands every space on a level and every room of it at that level
and the room's offset from it; the bake solves that level, after the rooms' planes (tools/room_planes.py solve()), so that it can be
the baked floor of the space's front room, and lays all the space's rooms, built and held alike, flat at it (the land follows the
planes), so that no room floats over its land and no earth comes up through its floor.

The level of a space (the answer's `levels`, tools/found_gd/steps/bake_answer.gd):
  "room"   the baked floor of its front room (a room of the world, or itself a room of another space, which is solved first);
  "cells" and a "room" space with no front room floor: the median of its rooms' floors less their offsets, over those on its ground
           (the land under them: the game's old settle_on_land());
  "none"   a space nested in another is one with its outermost space: the answer names that one (a room's `space`).
Every room of it STANDS at level + its offset: its lift (the lift the spaces' solve gave it, a hand's raising: the answer's `lift`) and the
relief of its space (relief_of(): the ground of the space's front room at the spot it stands at, the answer's `relief_at`, read off THIS bake's
plane of that room; FIX.914: found.json used to carry the relief the layout read off the previous bake's land, an echo that never settled).
The land (the planes) follows only the rooms within LIFT_OFF_LAND of their ground (on_ground(): the answer's `lift`, never the offset): a room lifted off it (a perch over its foot, a loft,
a step up a storey) floats over the land and keeps the plane the solve gave it, as on main -- else its plane raises the land under the
held rooms beside and under it (the perches' foot sank 4.6, the alley's HILLS 3.3, the built lofts were covered).
A stand that does not fit the land (below the room's solved plane: the room would sink under its ground) is not written: the room keeps its
plane, the floor main drew (the user's standing decision: floors stay, the land comes to the floor; FIX.366 bake 3 sank ten built rooms
0.25-2.0). Only a stand at or above the plane (a loft, a perch) is kept -- and a stand on a storey of its miniature under the entrance's
(the answer's `storey` < 0, dug(): a cellar its hut's way down leads to, 9175 A Hidden Cellar under 9174 Flimsy Hut), which is dug under the
land: it stands at level + offset, the land over it stays where it is (FIX.716: the plane kept every cellar on its hut's floor, so the way
down climbed nothing; "exits always win"). This is not surface.json's `stand_does_not_fit`, which tests the
plate against the mobs' ring (a part narrower than 2 x 1.6 units), nothing about heights.
A land room of the bake (FEAT.118) keeps its own floor; its space is given its level (which places its frame) and its other rooms
stand as any miniature's. A "cells" space with land rooms on its ground takes its level from THEM (the median of their floors less
offsets), so the ground of the space is one height: the built rooms are laid at the land rooms' floor, not at a terrace under it.
"""
from __future__ import annotations

import statistics

STAND_SINK_TOL = 0.05     # a lifted room's stand more than this below its solved plane sinks it under its own land: the stand does not fit

from bake.shared.grid import LEVEL_HEIGHT as STOREY  # noqa: E402  (FIX.800: the one home; Grid.LEVEL_HEIGHT: the client stands a room of storey s at its baked floor + s * STOREY (GroundHeight.stand_height()))

from bake.shared.grid import LIFT_OFF_LAND  # noqa: E402  (GroundHeight.LIFT_OFF_LAND, the game's; the one home of the bake's copy, tied by test_world_bake)


def dug(entry):
    """Whether a room of the answer's `levels` stands on a storey of its miniature under the entrance's (`storey` < 0, MapLayout.storey_in_space():
    a cellar, a hollow under a tree): dug under the land, its stand is written though it is below its plane. An answer without `storey` digs none."""
    return int((entry or {}).get("storey") or 0) < 0


def lift_of(entry):
    """How far a room of the answer's `levels` stands off its space's ground: its `lift` (GroundHeight.band_lift(), the number the game's
    GroundHeight.lifted_off_land() reads), 0 for a room the answer does not name. Never with the relief inside its front room (relief_of(),
    the land's own height there, not a lift): read as a lift, a relief of 0.28 made the bake call a room lifted the game holds on the land,
    so the bake never laid the land at its floor and it stood 0.8 over it (FIX.366, Entering a Damp Chamber)."""
    return float(entry["lift"]) if entry else 0.0


def relief_of(info, planes):
    """The relief a space stands on inside its front room (LayoutPlacement.stand()'s `relief`): the front room's plane of this bake at the
    space's spot (the answer's `relief_at`, [east, north] in units off the room's middle) less its floor there, 0 for a space the answer
    gives no spot (not on its ground, or no front room) or whose front room has no plane. `planes` {room: (floor, gx, gy)}, the slopes per
    unit east and north (tools/room_planes.py plane_row()). The one owner of the relief in the bake (FIX.914): read off the land this bake
    made, so found.json's `bake` section names only the spot, a function of the map and the hand layers."""
    spot = (info or {}).get("relief_at")
    plane = planes.get(str((info or {}).get("front") or ""))
    if not spot or plane is None:
        return 0.0
    return float(plane[1]) * float(spot[0]) + float(plane[2]) * float(spot[1])


def on_ground(entry):
    """Whether a room of the answer's `levels` stands on its space's ground (lift_of() within LIFT_OFF_LAND): the land is laid at its floor.
    The one test of it in the bake, the mirror of the game's GroundHeight.lifted_off_land() (MapLayout.on_its_ground()) on the same number
    and the same LIFT_OFF_LAND (facts row room.on_ground; tests/test_world_bake.py ties the constant)."""
    return abs(lift_of(entry)) <= LIFT_OFF_LAND


def lifted_off(entry):
    """Whether a room of the answer's `levels` stands off its space's ground (lift_of()): lifted over it by more than LIFT_OFF_LAND, or dug()
    under it by more."""
    lift = lift_of(entry)
    return lift > LIFT_OFF_LAND or (dug(entry) and lift < -LIFT_OFF_LAND)


def miniature_levels(levels, planes, land_rooms=(), steps=None, rects=None, sources=None):
    """(floors, space_levels, stands): `levels` the answer's {"rooms": {room: {"space", "lift", "storey"}}, "spaces": {space: {"by", "front",
    "relief_at"}}} (bake/inputs/spaces.py spaces_of()), each room's offset its lift and its space's relief (relief_of(), on these planes),
    `planes` {room: (floor, gx, gy)} of the global plane solve. floors: {room: floor} for every room on its space's ground (offset within
    LIFT_OFF_LAND) -- the caller sets the room's plane flat at it; space_levels: {space: level}; stands: {room: level + offset} for every
    room but a land room and one whose stand sinks below its plane (STAND_SINK_TOL) and is not dug(), the floor the room stands at (heights.json `stand`). A land room is in neither (its own floor stands).
    `steps` {room: its step}: a stepped terrace's rooms (surface_plates.terrace_steps(), ADR 0180, a miniature on a slope) stand that much over
    or under their space's level, and the space's level is read with it taken off.
    `rects` {room: its rectangle}: rooms laid on ONE rectangle have one land under them (the fine field stamps one floor there): a room
    lifted off its ground (or whose stand does not fit) that shares its rectangle with a room on its ground (floored here, or a land room)
    takes that room's floor as its own and stands where it stood (its stand, else its plane) -- FIX.764: 101676 A Crude Watchtower kept its
    plane 0.6 under its partner's floor (101674), so its plate read off the field.
    `sources` (a dict, filled in place): {room of `floors`: the room whose plane its floor is read from} -- the front room for a "room"
    space (through the chain of fronts), the member at the median for a median one, the floored mate for one laid by one_land(); the
    plane solve re-solves that room under a hand statement on a floored room (room_planes.solve(), FIX.976 round 5)."""
    rooms, spaces = (levels or {}).get("rooms") or {}, (levels or {}).get("spaces") or {}
    steps = steps or {}
    members = {}
    for room, entry in sorted(rooms.items(), key=lambda kv: int(kv[0])):
        if room in planes and entry["space"] in spaces:
            members.setdefault(entry["space"], []).append(room)
    memo, origin = {}, {}
    land_set = set(land_rooms)
    relief = {space: relief_of(info, planes) for space, info in spaces.items()}

    def offset(room):
        entry = rooms[room]
        return lift_of(entry) + relief.get(entry["space"], 0.0)

    def floor_of(room, stack):
        entry = rooms.get(room)
        if entry is not None and entry["space"] in spaces and entry["space"] not in stack:
            level = level_of(entry["space"], stack)
            if level is not None:
                return level + offset(room), origin[entry["space"]]
        return (planes[room][0], room) if room in planes else (None, None)

    def level_of(space, stack):
        if space in memo:
            return memo[space]
        mine = members.get(space)
        if not mine:
            return None
        info = spaces[space]
        level = None
        if info.get("by") == "room" and info.get("front"):
            level, origin[space] = floor_of(info["front"], stack | {space})
        if level is None:
            near = [m for m in mine if on_ground(rooms[m])] or mine
            near = [m for m in near if m in land_set] or near
            ground = {m: planes[m][0] - offset(m) - steps.get(m, 0.0) for m in near}
            level = float(statistics.median(ground.values()))
            origin[space] = min(near, key=lambda m: (abs(ground[m] - level), int(m)))
        memo[space] = round(level, 4)
        return memo[space]
    floors, space_levels, stands = {}, {}, {}
    found = {} if sources is None else sources
    for space in sorted(members):
        level = level_of(space, frozenset())
        space_levels[space] = level
        for room in members[space]:
            if room in land_set:
                continue
            stand = round(level + offset(room) + steps.get(room, 0.0), 4)
            if on_ground(rooms[room]):
                floors[room] = stand
                found[room] = origin[space]
            elif stand < planes[room][0] - STAND_SINK_TOL and not dug(rooms[room]):
                continue            # lifted by its offset yet the space's level puts it under its own land: it keeps its plane
            stands[room] = stand
    one_land(rooms, planes, land_set, rects or {}, floors, stands, found)
    return floors, space_levels, stands


def one_land(rooms, planes, land_set, rects, floors, stands, sources=None):
    """In place: the rooms of the answer's levels laid on one rectangle get one land floor, the floor of the one on its ground (`floors`, or
    a land room's plane); a lifted room among them keeps where it stands (its stand, else its plane, written as its stand)."""
    on_rect = {}
    for room in sorted(set(rooms) & set(planes) & set(rects), key=int):
        on_rect.setdefault(tuple(rects[room]), []).append(room)
    for mates in on_rect.values():
        ground = [m for m in mates if m in floors or m in land_set]
        if not ground:
            continue
        land = floors[ground[0]] if ground[0] in floors else planes[ground[0]][0]
        origin = sources.get(ground[0], ground[0]) if sources is not None else None
        for room in mates:
            if room in floors or room in land_set:
                continue
            stands.setdefault(room, round(planes[room][0], 4))
            floors[room] = land
            if sources is not None:
                sources[room] = origin


def off_storey_rows(realised, levels, ground_at, held=(), under=None):
    """Rows of heights.json for the realised rooms of a miniature the fine grid does not stamp and the planes' solve does not know, so no floor,
    no level and no platform: those drawn on another storey than 0 (118069 High in a Tree, 118070 Tree Top: a space on storey 1 over 118068's
    rope bridge; the canopy and the sides of such a room had none to stand on) and those under the water (`under`, {room: its room of water},
    fine.under_water_of(): 110719 Sunken Wreck under 110683 Shallow Gulf). `realised` {room: (west, south, width, height, storey)}, `levels` the
    answer's {room: {"space", "lift"}}, `ground_at(east, north)` the land at a place in cells, `held` the rows there are already ({room: row}).
    The rows are in the client's terms (GroundHeight.baked_floor()): `floor` and `level` the ground of the space under the room's middle (under the
    water: its room of water's floor, which water_verdict.levels() sets to the water's level and moves this row with, `under_water`), `stand` that
    and the room's lift where it is lifted off it or lies under the water (lift_of(): the ground is read under the room itself, so no relief of
    its front room is added, FIX.914), and `realised_storey` the storeys the client adds on top (drawn_floors() adds them for the side passes)."""
    under = under or {}
    rows = {}
    for room, rect in sorted(realised.items(), key=lambda kv: int(kv[0])):
        storey = int(rect[4])
        if room in held or room not in levels or (storey == 0 and room not in under):
            continue
        host = under.get(room)
        if host is not None and host in held:
            ground = float(held[host]["floor"])
        else:
            ground = float(ground_at(rect[0] + rect[2] / 2.0, rect[1] + rect[3] / 2.0))
        offset = lift_of(levels[room])
        row = {"floor": round(ground, 3), "level": round(ground, 4)}
        if storey:
            row["realised_storey"] = storey
        if host is not None:
            row["under_water"] = host
        if not on_ground(levels[room]):
            row["stand"] = round(ground + offset, 4)
        rows[room] = row
    return rows


def follow_water(rows):
    """heights.json `rooms` (in place, after the water's levels: water_verdict.levels()): a room under the water (off_storey_rows() `under_water`:
    110719 Sunken Wreck) stands its offset (stand - floor) under its room of water's level, which is its floor and level."""
    for r in rows.values():
        host = rows.get(str(r.get("under_water") or ""))
        if host is not None:
            offset = float(r.get("stand", r["floor"])) - float(r["floor"])
            r["floor"] = r["level"] = round(float(host["floor"]), 4)
            if "stand" in r:
                r["stand"] = round(float(host["floor"]) + offset, 4)
