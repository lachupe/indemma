"""The rule `displaced` of a hand's space (SpaceEntries.displaced_patch, sources_near): the rooms reached from its seed by exits whose ends
lie closer than the cut on the grid, and the rooms nearby that lead into them, until none joins."""
from __future__ import annotations

from bake.layout.map_state import HORIZONTAL, VERTICAL

WAYS = HORIZONTAL + VERTICAL


def _apart(a, b):
    return abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2])


def displaced_patch(state, seed, cut=-1):
    if cut < 0:
        cut = int(state.settings["space_cut"])
    seen = {seed}
    queue = [seed]
    head = 0
    while True:
        while head < len(queue):
            room = queue[head]
            head += 1
            here = state.cell(room)
            for direction in state.exits(room):
                if direction not in WAYS:
                    continue
                for other in state.targets(room, direction):
                    if other in seen or _apart(state.cell(other), here) >= cut:
                        continue
                    seen.add(other)
                    queue.append(other)
        joining = sources_near(state, seen, cut)
        if not joining:
            return queue
        for room in joining:
            seen.add(room)
            queue.append(room)


def sources_near(state, found, cut):
    cells = [state.cell(room) for room in found]
    low = (min(c[0] for c in cells), min(c[1] for c in cells))
    high = (max(c[0] for c in cells), max(c[1] for c in cells))
    joining = []
    for z in state.levels():
        for y in range(low[1] - cut + 1, high[1] + cut):
            for x in range(low[0] - cut + 1, high[0] + cut):
                for source in state.rooms_at((x, y, z)):
                    if source in found or source in joining:
                        continue
                    if any(direction in WAYS and any(target in found and _apart(state.cell(target), (x, y, z)) < cut
                                                     for target in state.targets(source, direction))
                           for direction in state.exits(source)):
                        joining.append(source)
    return joining
