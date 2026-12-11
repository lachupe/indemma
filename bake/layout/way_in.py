"""A space's way in when its own front leads into none of its rooms (SpaceEntries.way_in_of): of the rooms outside that lead in, in
map order, the first exit into a room it holds, the sides before up and down."""
from __future__ import annotations

from bake.layout.map_state import HORIZONTAL, VERTICAL


def way_in_of(state, claimed):
    incoming = state.incoming()
    outside = {source for room in claimed for source in incoming.get(room, ()) if source not in claimed}
    rooms = sorted(outside, key=int)
    for directions in (HORIZONTAL, VERTICAL):
        for room in rooms:
            for direction in directions:
                for target in state.targets(room, direction):
                    if target in claimed:
                        return [room, direction, target]
    return []
