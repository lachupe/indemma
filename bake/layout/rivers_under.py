"""Rivers led under their bridges (LayoutLand.place_under_bridges, rivers_under, waters_of, across, hand_river_under, over_by_hand,
afloat_by_hand): a world water room between two waters two cells apart, or across a hand's bridge, put on its bridge's cell; the room it
passes under and the two waters it runs between are its `under` entry."""
from __future__ import annotations

from bake.layout.map_state import HORIZONTAL, VERTICAL, WORLD
from bake.layout.world_index import enter, leave, world_at


def _by_hand(state, rid):
    return str(state.moved.get(rid, {}).get("by", "")) == "hand"


def over_by_hand(state, rid):
    if not _by_hand(state, rid) or state.water(rid) or state.deathtrap(rid):
        return False
    entry = state.hand.get(rid)
    return isinstance(entry, dict) and bool(entry.get("over", False))


def _dist2(a, b):
    return sum((a[k] - b[k]) ** 2 for k in range(3))


def joined(state, a, b):
    return any(b in state.targets(a, d) or a in state.targets(b, d) for d in HORIZONTAL + VERTICAL)


def waters_of(state, rid):
    waters = []
    for direction in HORIZONTAL + VERTICAL:
        for other in state.targets(rid, direction):
            if other != rid and other not in waters and state.frame_of_room(other) == WORLD and state.water(other):
                waters.append(other)
    return waters


def across(state, rid, waters):
    here = state.cell_of(rid)
    for a in waters:
        for b in waters:
            ca, cb = state.cell_of(a), state.cell_of(b)
            if a < b and tuple(ca[k] + cb[k] for k in range(3)) == tuple(2 * h for h in here) and _dist2(ca, here) == 1:
                return [a, b]
    return []


def hand_river_under(state, rid, taken):
    if not _by_hand(state, rid) or rid not in state.rooms or state.frame_of_room(rid) != WORLD or not state.water(rid) or state.deathtrap(rid):
        return []
    cell = state.cell_of(rid)
    bridge = next((room for room in world_at(state, cell) if room != rid and room in state.bridges and not state.water(room)
                   and not state.deathtrap(room) and room not in taken), "")
    if not bridge:
        return []
    waters = []
    for direction in HORIZONTAL:
        for other in state.targets(rid, direction):
            if other != rid and other not in waters and state.frame_of_room(other) == WORLD and state.water(other) \
                    and _dist2(state.cell_of(other), cell) == 1:
                waters.append(other)
    if not waters:
        return []
    return [bridge, waters[0], waters[1] if len(waters) > 1 else waters[0]]


def _between_waters(state, rid, waters, river, taken):
    for a in waters:
        for b in waters:
            if a >= b:
                continue
            ca, cb = state.cell_of(a), state.cell_of(b)
            step = (cb[0] - ca[0], cb[1] - ca[1], cb[2] - ca[2])
            if step[2] != 0 or not ((abs(step[0]) == 2 and step[1] == 0) or (abs(step[1]) == 2 and step[0] == 0)):
                continue
            middle = (ca[0] + int(step[0] / 2), ca[1] + int(step[1] / 2), ca[2])
            if state.cell_of(rid) == middle or joined(state, a, b):
                continue
            for room in world_at(state, middle):
                if not state.water(room) and not state.deathtrap(room) and room not in taken \
                        and (river or room in state.targets(rid, "up")):
                    return [room, a, b]
    return []


def _under_hand_bridge(state, rid, taken):
    cell = state.cell_of(rid)
    for room in world_at(state, cell):
        if room == rid or room in taken or not over_by_hand(state, room) or state.cell_of(room) != cell:
            continue
        sides = []
        for direction in HORIZONTAL:
            for other in state.targets(rid, direction):
                if other not in (room, rid) and state.frame_of_room(other) == WORLD and _dist2(state.cell_of(other), cell) == 1 \
                        and other not in sides:
                    sides.append(other)
        for a in sides:
            for b in sides:
                if a < b and tuple(state.cell_of(a)[k] + state.cell_of(b)[k] for k in range(3)) == tuple(2 * c for c in cell):
                    return [room, a, b]
    return []


def rivers_under(state):
    moved, taken = {}, set()
    for rid in state.rooms:
        if state.frame_of_room(rid) != WORLD or rid in state.moved or state.kept(rid):
            continue
        river = state.water(rid)
        waters = waters_of(state, rid)
        found = _between_waters(state, rid, waters, river, taken)
        if not found and not river:
            found = _under_hand_bridge(state, rid, taken)
        pair = across(state, rid, waters) if not found and river else []
        if pair:
            for room in world_at(state, state.cell_of(rid)):
                if room != rid and not state.water(room) and not state.deathtrap(room) and room not in taken and _by_hand(state, room):
                    found = [room, pair[0], pair[1]]
                    break
        if found:
            moved[rid] = found
            taken.add(found[0])
    for rid in state.moved:
        if rid in moved:
            continue
        under = hand_river_under(state, rid, taken)
        if under:
            moved[rid] = under
            taken.add(under[0])
    return moved


def place_under_bridges(state):
    for rid in state.under:
        state.local.pop(rid, None)
    state.under = {}
    moved = rivers_under(state)
    for rid, entry in moved.items():
        to = state.cell_of(entry[0])
        leave(state.world_cells, rid, state.cells_under(rid))
        state.local[rid] = to
        state.centres.pop(rid, None)
        enter(state.world_cells, rid, state.cells_under(rid))
        state.under[rid] = entry
