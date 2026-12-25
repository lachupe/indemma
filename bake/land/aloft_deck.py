"""The height of a deck up a tree (FIX.1692; fact land.under_aloft). The solver gives a room up a tree the floor its ladder and ways ask for,
and knows nothing of the land under its rect, so a deck can come out inside the hill. Here it is raised, once, on the finished land: the deck
stands UNDER_CLEAR over the highest land under its whole rect (the clearance a bridge keeps over the land rooms under it,
bake/land/deck_floor.py) and CLIMB_RISE_LEAST over the room its ladder comes up from (bake/shared/common.py). Decks joined by a compass
exit are one group and rise together by the group's greatest need, so no step comes between them. Raises only."""
from __future__ import annotations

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


def need_of(room_id, entry, rooms, floor_of, ground):
    """The least floor of one deck: UNDER_CLEAR over `ground` (the highest land under its rect), CLIMB_RISE_LEAST over the floor of the
    room its down exit comes to (`floor_of`)."""
    least = [float(entry["floor"])]
    if ground is not None:
        least.append(ground + UNDER_CLEAR)
    for direction, targets, _flags in (rooms.get(room_id) or {}).get("exits") or ():
        if direction == "down":
            least.extend(float(floor_of[str(t)]) + CLIMB_RISE_LEAST for t in targets if str(t) in floor_of)
    return max(least)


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


def raise_decks(fixed, rooms, floor_of, fine, box):
    """{deck: (was, now)} of the decks up a trees (`fixed` rows of kind aloft) raised to their least, a group by the most any of its members
    needs. `floor_of` {room: floor} of the plated rooms, `fine` the land. The caller writes the floors."""
    decks = aloft_of(fixed)
    need = {room_id: need_of(room_id, fixed[room_id], rooms, floor_of, ground_under(fine, box, fixed[room_id]["rect"])) for room_id in decks}
    out = {}
    for group in groups_of(decks, rooms):
        shift = max(need[room_id] - float(fixed[room_id]["floor"]) for room_id in group)
        if shift <= 1e-3:
            continue
        shift = float(np.ceil(shift / SHIFT_UNIT) * SHIFT_UNIT)
        for room_id in group:
            was = float(fixed[room_id]["floor"])
            out[room_id] = (was, float(np.float16(was + shift)))
    return out


def clearance_faults(fixed, fine, box, slack=0.01):
    """[(deck, short)] of the decks up a tree standing under UNDER_CLEAR over the highest land under their rect, read from finished data."""
    faults = []
    for room_id in sorted(aloft_of(fixed)):
        ground = ground_under(fine, box, fixed[room_id]["rect"])
        if ground is None:
            continue
        short = ground + UNDER_CLEAR - float(fixed[room_id]["floor"])
        if short > slack:
            faults.append((room_id, round(short, 3)))
    return faults
