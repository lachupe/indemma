"""The water's and the steps' rules of the room-height solve, in one place (BAKE.11): the first solve (room_heights()) and an area's
solve (solve_area()) both call these, where each had a copy of its own that drifted. A step's limit by its terrain and flags; the
dry rooms and land beside a water room (its banks); the water let down under them; the channel cut down where it still rises
downstream."""
from __future__ import annotations

import collections
import re

from bake.inputs.rect_points import drawn_at
from bake.shared import dry_ground
from bake.shared.common import WATERY, flow_order
from bake.shared.surface_recipe import MARSH_WORDS

ROUGH = frozenset({"HILLS", "MOUNTAINS"})
SAME_LEVEL, HELD_SHORT = 0.3, 0.02
LAKE_SPREAD = 4.0
LAKE_NAMES = re.compile(r"\b(lakes?|meres?|mirrormere|pools?|ponds?|tarns?|lochs?|lagoons?)\b", re.I)
BANK_UNDER = 0.1
BANK_STEP = 2.4
WALK_CAP = 4.6
SEA_SHORE_GAP = 0.25
WATER_GAP = 0.25
BRIDGE_GAP = 0.5


def step_limit(a, b, edge, rooms, settings, hand_climbs=None):
    """The most one room of the exit (a, b) may stand over the other: a hand's climb (`hand_climbs`, an area's listed ways) its own
    limit; a CLIMB exit (or one an area's solve consumed: a way up put into the land) `climb_max`; two rough rooms (hills, mountains)
    `rough_step_max`; any other `step_max`."""
    if hand_climbs and (a, b) in hand_climbs:
        return hand_climbs[(a, b)]
    if edge["climb"] or edge.get("consumed"):
        return settings["climb_max"]
    if rooms[a]["terrain"] in ROUGH and rooms[b]["terrain"] in ROUGH:
        return settings["rough_step_max"]
    return settings["step_max"]


def water_banks(water, rooms, at_cell, anywhere, prior_of, channel, silent, spread):
    """The ground beside each water room of `water` on the grid: {room: [("room", dry room) | ("bed", dry bed) | ("land", the land's height)]}. A dry
    room of the eight cells beside it, except one the river runs through (the foot of a waterfall: the channel, not its bank) and one
    of the hand's silent rooms (which no room hears, unless the water room is silent itself); where no room stands at all, the land's
    height, which goes with the rooms beside it (blend()), so with the river too (`spread[room]`). A river's dry bed (`dry_ground` "bed")
    has banks too and comes first: it is let down under the land beside it, then the water beside it under the bed (("bed", room))."""
    banks = {}
    beds = [i for i in water if dry_bed(rooms[i])]
    for i in beds + [i for i in water if rooms[i]["terrain"] in WATERY]:
        dry = []
        for cell in cells_beside(rooms[i]):
            if cell in anywhere:
                dry.extend(("bed" if dry_bed(rooms[j]) else "room", j) for j in dry_rooms_at(i, cell, rooms, at_cell, channel, silent))
            else:
                dry.append(("land", prior_of(*cell) + spread[i]))
        if dry:
            banks[i] = dry
    return banks


def cells_beside(room):
    x, y = drawn_at(room)
    return [(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]


def dry_rooms_at(i, cell, rooms, at_cell, channel, silent):
    mine = dry_bed(rooms[i])
    return [j for j in at_cell.get(cell, [])
            if rooms[j]["terrain"] not in WATERY and j not in channel and (j not in silent or i in silent) and not (mine and dry_bed(rooms[j]))]


def bank_rooms(ids, rooms, channel=(), silent=()):
    at_cell = collections.defaultdict(list)
    for i in ids:
        at_cell[drawn_at(rooms[i])].append(i)
    banks = {i: [j for cell in cells_beside(rooms[i]) for j in dry_rooms_at(i, cell, rooms, at_cell, channel, silent)]
             for i in ids if rooms[i]["terrain"] in WATERY}
    return {i: dry for i, dry in banks.items() if dry}


def dry_bed(room):
    return room.get("dry_ground") == dry_ground.BED


def under_banks(height, banks, below):
    return min((j if kind == "land" else height[j]) - (BANK_UNDER if kind == "bed" else below) for kind, j in banks)


def let_down_water(height, banks, below, drop, channel=(), let_down=None):
    """Each water room of `banks` let down to stand `below` under its lowest bank, at most `drop` in all (`let_down[room]`: what it was
    let down already, added to). A room of the channel that would need more than it has left is left where it is: the full drop would
    not bring it under that bank either, and every room downstream of it would be cut down with it. In place in `height`.
    Returns (the amounts moved in order, the channel rooms left over a bank)."""
    lowered, over_a_cliff = [], []
    for i, dry in banks.items():
        lowest = under_banks(height, dry, below)
        left = drop - (let_down.get(i, 0.0) if let_down is not None else 0.0)
        if height[i] > lowest and left > 0:
            if i in channel and height[i] - lowest > left:
                over_a_cliff.append(i)
                continue
            moved = min(height[i] - lowest, left)
            height[i] -= moved
            if let_down is not None:
                let_down[i] = let_down.get(i, 0.0) + moved
            lowered.append(moved)
    return lowered, over_a_cliff


def let_down_last(height, banks, below, drop, already, channel, holds):
    over = collections.defaultdict(list)
    for upper, lower, need in holds:
        if upper in banks and upper in height and lower in height and height[upper] - height[lower] >= need - 0.01:
            over[upper].append((lower, need))
    spent = dict(already)
    for _ in range(len(banks) + 1):
        moved = 0
        for i, dry in banks.items():
            if i not in height:
                continue
            lowest = under_banks(height, dry, below)
            left = drop - spent.get(i, 0.0)
            if left <= 0 or (i in channel and height[i] - lowest > left):
                continue
            want = max([lowest] + [height[j] + need for j, need in over.get(i, ())])
            if height[i] - want > 1e-9:
                step = min(height[i] - want, left)
                height[i] -= step
                spent[i] = spent.get(i, 0.0) + step
                moved += 1
        if not moved:
            break


def watery_room(room):
    """Whether a room's natural place's terrain, else its map terrain, is a terrain of water (WATER, RAPIDS, SHALLOW), whatever its name."""
    return (room.get("natural") or room["terrain"]) in WATERY


def water_room(room):
    """Whether a room is a room of water to the water stage (hand.water_floors()): watery_room(), and no marsh by its name."""
    return watery_room(room) and not MARSH_WORDS.search(room.get("name", ""))


def channel_pairs(flows, rooms):
    """The pairs of `flows` that run in the river's channel (the user, 2026-12-17: "We should cover channel only and channel is where
    the river flows"): both rooms a watery_room(), a marsh's shallows the river flows into included. A FLOW exit onto a dry bank is no part
    of it: the bank stands over its water."""
    return [(up, down) for up, down in flows if watery_room(rooms[up]) and watery_room(rooms[down])]


def cut_channel(flows, height, movable=None, holds=()):
    """The channel cut down wherever it still rises downstream: from the springs down, no room stands over a room upstream of it
    (`movable`: only these rooms are cut, an area's own). Nothing below moves a room of the channel, so no FLOW exit rises, unless a
    cut would break one of `holds` [(upper, lower, amount)] that is met: the hold wins. In place in `height`; returns the rooms in a
    ring of FLOW exits."""
    order, ring = flow_order(flows)
    upstream = collections.defaultdict(list)
    for up, down in flows:
        upstream[down].append(up)
    over = collections.defaultdict(list)
    for upper, lower, need in holds:
        if upper in height and lower in height and height[upper] - height[lower] >= need - 0.01:
            over[upper].append((lower, need))
    for i in order:
        if movable is None or i in movable:
            for up in upstream[i]:
                want = max([height[up]] + [height[j] + need for j, need in over.get(i, ())])
                if height[i] > want:
                    height[i] = want
    return ring
