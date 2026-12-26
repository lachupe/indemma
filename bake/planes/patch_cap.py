from __future__ import annotations

import numpy as np

from bake.shared import found_layer

REACH = 8
APRON = 4
SLACK = 1.0
MOUND = 4.0
SPREAD = 0.5
SIDE_SLOPE = 1.0


def patches(spaces, rooms):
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
        window = fine[y0:y1, x0:x1]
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
        t = np.clip((d - APRON) / (REACH - APRON), 0.0, 1.0)
        eased = level + SLACK + (window - level - SLACK) * t * t * (3.0 - 2.0 * t)
        new = np.maximum(eased, np.minimum(window, under))
        move = free & (window > level + SLACK) & (new < window)
        window[move] = new[move]
        got[sid] = int(move.sum())
    return got


def apply(world, say=print, found=None):
    spaces = ((found or found_layer.load()).get("bake") or {}).get("spaces") or {}
    rooms = world.load("heights.json")["rooms"]
    fine = np.array(world.fine)
    got = cap(fine, rooms, patches(spaces, rooms))
    if got:
        meta = world.load("world.json")
        world.put_fine(fine, meta)
        world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    say("planes and faces: no mound beside a patch: %s" % (", ".join("%s %d points" % kv for kv in sorted(got.items())) or "none"))
    return got
