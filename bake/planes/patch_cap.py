"""No mound beside a patch miniature (MAPEDIT.1152, "why is this a hill?"): a patch's rooms are land rooms inside one world cell, held level,
and the roomless land in that cell's corners keeps the natural slope, so it stands over them as domes. After the join (the last pass that
writes the land) and before the stage's contract records the files, such land is eased down to the patch's level.

Which places: a `patch` space shown as a miniature over one footprint cell, every room of it a land room on storey 0, their floors level
(SPREAD), with land more than MOUND over that level within REACH of their cores. Land is only lowered: at a core's edge to SLACK over the
level, eased back to what it was at REACH; no core of any room moves, and no land goes further under another room's floor than SIDE_SLOPE
allows (the land beside the front room stays up)."""
from __future__ import annotations

import numpy as np

from bake.shared import found_layer
from bake.shared.land_samples import load_fine

REACH = 8            # fine points (one cell) from the patch's cores
SLACK = 1.0          # land this little over the patch's level is left as it is
MOUND = 4.0          # a place with no land this far over its level has no mound: nothing of it moves
SPREAD = 0.5         # the patch's floors are one level
SIDE_SLOPE = 0.5     # the fall a point of distance from another room's floor may have


def patches(spaces, rooms):
    """[(space id, [core], level)] of found.json's `bake.spaces` over heights.json's `rooms` (core [i0, i1, j0, j1], ends exclusive)."""
    out = []
    for sid, sp in sorted(spaces.items()):
        if sp.get("family") != "patch" or sp.get("display") != "miniature" or len(sp.get("footprint") or ()) != 1:
            continue
        rows = [rooms.get(str(r)) for r in sp.get("rooms") or ()]
        if not rows or any(not r or not r.get("land") or r.get("storey") or not r.get("core") for r in rows):
            continue
        floors = [r["floor"] for r in rows]
        if max(floors) - min(floors) <= SPREAD:
            out.append((sid, [r["core"] for r in rows], max(floors)))
    return out


def _distance(core, x, y):
    dx = np.maximum(np.maximum(core[0] - x, x - (core[1] - 1)), 0)
    dy = np.maximum(np.maximum(core[2] - y, y - (core[3] - 1)), 0)
    return np.hypot(dx, dy)


def cap(fine, rooms, found):
    """Lowers in place the land of `fine` (rows x cols) round each of `found` (patches()); `rooms`: heights.json's. Returns {space id:
    points lowered} of the places that had a mound."""
    stand = [(r["core"], r["floor"]) for r in rooms.values() if r.get("core") and not r.get("storey")]
    got = {}
    for sid, cores, level in found:
        x0 = max(min(c[0] for c in cores) - REACH, 0)
        x1 = min(max(c[1] for c in cores) + REACH, fine.shape[1])
        y0 = max(min(c[2] for c in cores) - REACH, 0)
        y1 = min(max(c[3] for c in cores) + REACH, fine.shape[0])
        if x1 <= x0 or y1 <= y0:
            continue
        y, x = np.mgrid[y0:y1, x0:x1]
        window = fine[y0:y1, x0:x1]          # a view: written through
        d = np.min([_distance(c, x, y) for c in cores], axis=0)
        held = np.zeros(window.shape, bool)
        under = np.full(window.shape, -np.inf)
        for c, floor in stand:
            held[max(c[2] - y0, 0):max(c[3] - y0, 0), max(c[0] - x0, 0):max(c[1] - x0, 0)] = True
            if c[1] > x0 - 2 * REACH and c[0] < x1 + 2 * REACH and c[3] > y0 - 2 * REACH and c[2] < y1 + 2 * REACH:
                under = np.maximum(under, floor - SIDE_SLOPE * _distance(c, x, y))
        free = ~held & (d < REACH)
        if not (free & (window > level + MOUND)).any():
            continue
        t = d / REACH
        eased = level + SLACK + (window - level - SLACK) * t * t * (3.0 - 2.0 * t)
        new = np.maximum(eased, np.minimum(window, under))
        move = free & (window > level + SLACK) & (new < window)
        window[move] = new[move]
        got[sid] = int(move.sum())
    return got


def apply(world, say=print, found=None):
    """The rule on a world folder (bake/shared/world_io.py WorldFolder): the land's grid read, capped, written back with height.bin and
    world.json's record of both. `found`: the parsed found layer (None: the shipped one). Returns cap()'s report."""
    spaces = ((found or found_layer.load()).get("bake") or {}).get("spaces") or {}
    rooms = world.load("heights.json")["rooms"]
    fine = np.array(load_fine(world))
    got = cap(fine, rooms, patches(spaces, rooms))
    if got:
        meta = world.load("world.json")
        world.put_fine(fine, meta)
        world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    say("planes and faces: no mound beside a patch: %s" % (", ".join("%s %d points" % kv for kv in sorted(got.items())) or "none"))
    return got
