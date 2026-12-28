"""The height of a deck up a tree and the cells it stands over (FIX.1692; fact land.under_aloft). The solver gives a room up a tree the floor
its ladder and ways ask for, and knows nothing of the land under its rect, so a deck can come out inside the hill. Here it is raised, once, on
the finished surface: the deck stands UNDER_CLEAR over the highest land under its whole rect (the clearance a bridge keeps over the land rooms
under it, bake/land/deck_floor.py) and CLIMB_RISE_LEAST over the room its ladder comes up from (bake/shared/common.py). Decks joined by a compass
exit are one group and rise together by the group's greatest need, so no step comes between them; a ladder that starts on another deck counts
that deck where it was raised to. Raises only. The planes stage then holds what the raise measured: the land of the decks' cells (deck_cells())
and the floors of the rooms at the ladders' feet (ladder_feet())."""
from __future__ import annotations

import math

import numpy as np

from bake.land.deck_floor import UNDER_CLEAR
from bake.shared.common import CLIMB_RISE_LEAST, COMPASS
from bake.shared.grid import fine_points

SHIFT_UNIT = 1.0 / 64.0


def ground_under(fine, box, rect):
    """The highest land under a rect (cells), None where it holds no point."""
    i0, i1, j0, j1 = fine_points(rect, box)
    block = np.asarray(fine, np.float32)[j0:j1, i0:i1]
    return float(block.max()) if block.size else None


def aloft_of(fixed):
    return {room_id for room_id, entry in fixed.items() if entry.get("kind") == "aloft" and entry.get("rect")}


def deck_cells(fixed):
    """The cells (x, y) the decks' rects reach into, the cell c spanning [c - 0.5, c + 0.5)."""
    out = set()
    for room_id in aloft_of(fixed):
        west, south, wide, deep = (float(v) for v in fixed[room_id]["rect"][:4])
        out.update((x, y) for x in range(math.floor(west + 0.5), math.ceil(west + wide + 0.5))
                   for y in range(math.floor(south + 0.5), math.ceil(south + deep + 0.5)))
    return out


def exits_of(map_rooms):
    """{room: {"exits": [(direction, targets, flags)]}} of the map's rooms (mapxml.rooms_of()), as the bake's own rows hold them."""
    return {room.id: {"exits": [(way.dir, list(way.to), list(way.flags)) for way in room.exits]} for room in map_rooms}


def below(room_id, rooms):
    """The rooms the down exits of a room come to."""
    return [str(target) for direction, targets, _flags in (rooms.get(room_id) or {}).get("exits") or () if direction == "down" for target in targets]


def ladder_feet(fixed, rooms):
    """The rooms on the ground the decks' ladders come up from."""
    decks = aloft_of(fixed)
    return {foot for room_id in decks for foot in below(room_id, rooms)} - decks


def groups_of(decks, rooms):
    """The decks joined by a compass exit, each a sorted list of room ids."""
    parent = {room_id: room_id for room_id in decks}

    def root(room_id):
        while parent[room_id] != room_id:
            parent[room_id] = parent[parent[room_id]]
            room_id = parent[room_id]
        return room_id

    for room_id in decks:
        for direction, targets, _flags in (rooms.get(room_id) or {}).get("exits") or ():
            if direction in COMPASS:
                for target in targets:
                    if str(target) in parent:
                        parent[root(str(target))] = root(room_id)
    out = {}
    for room_id in decks:
        out.setdefault(root(room_id), []).append(room_id)
    return [sorted(group) for _, group in sorted(out.items())]


def stored(floor):
    """The least float16 at or over a floor, as the land and its floors are kept."""
    near = np.float16(floor)
    return float(near if float(near) >= floor else np.nextafter(near, np.float16(np.inf)))


def raise_decks(fixed, rooms, floor_of, fine, box):
    """{deck: (was, now)} of the decks up trees (`fixed` rows of kind aloft) raised to their least, a group by the most any of its members
    needs, from the bottom up: a group over a raised deck is measured again until none moves. `floor_of` {room: floor} of the plated rooms,
    `fine` the land. The caller writes the floors."""
    decks = aloft_of(fixed)
    was = {room_id: float(fixed[room_id]["floor"]) for room_id in decks}
    now = dict(was)
    ground = {room_id: ground_under(fine, box, fixed[room_id]["rect"]) for room_id in decks}
    groups = groups_of(decks, rooms)

    def need(room_id, group):
        least = [now[room_id]] if ground[room_id] is None else [now[room_id], ground[room_id] + UNDER_CLEAR]
        feet = [now.get(foot, floor_of.get(foot)) for foot in below(room_id, rooms) if foot not in group]
        return max(least + [float(floor) + CLIMB_RISE_LEAST for floor in feet if floor is not None])

    for _ in groups:
        moved = False
        for group in groups:
            shift = max(need(room_id, group) - now[room_id] for room_id in group)
            if shift > 1e-3:
                moved = True
                shift = float(np.ceil(shift / SHIFT_UNIT) * SHIFT_UNIT)
                now.update({room_id: stored(now[room_id] + shift) for room_id in group})
        if not moved:
            break
    return {room_id: (was[room_id], now[room_id]) for room_id in sorted(decks) if now[room_id] > was[room_id]}


def settle(fixed, rooms, rows, fine, box):
    """raise_decks() written into the `fixed` rows; `rows` the plated rooms' (heights.json `rooms`). {deck: [was, now]} for the report."""
    raised = raise_decks(fixed, rooms, {room_id: row["floor"] for room_id, row in rows.items()}, fine, box)
    for room_id, (_was, now) in raised.items():
        fixed[room_id]["floor"] = now
    return {room_id: [round(was, 3), round(now, 3)] for room_id, (was, now) in raised.items()}


def faults(fixed, rooms, floor_of, fine, box, slack=0.01):
    """[(deck, short, over)] of the decks standing under UNDER_CLEAR over the highest land under their rect (`over` "land") or under
    CLIMB_RISE_LEAST over a room their ladder comes up from (`over` that room), read from finished data."""
    out = []
    floors = {**floor_of, **{room_id: fixed[room_id]["floor"] for room_id in fixed if "floor" in fixed[room_id]}}
    for room_id in sorted(aloft_of(fixed)):
        ground = ground_under(fine, box, fixed[room_id]["rect"])
        least = [] if ground is None else [("land", ground + UNDER_CLEAR)]
        least += [(foot, float(floors[foot]) + CLIMB_RISE_LEAST) for foot in below(room_id, rooms) if foot in floors]
        for over, floor in least:
            short = floor - float(fixed[room_id]["floor"])
            if short > slack:
                out.append((room_id, round(short, 3), over))
    return out
