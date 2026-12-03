"""The ledges' notch and the ledges a bake ships: their one owner (ADR 0240, FEAT.207).

A ledge is a way up a face the client's planner zigzags over the land (bake/steps/ledge_input.gd: GroundLedges.ledge_course()). Look9, ways5
round 4 (5b61aa129): "the shelf stands on the slope as a rib; a real notch needs the bake to cut the land under each ledge lane". Under each
lane the land is cut down to the tread over NOTCH_FLAT units into the face and rises back to the face over NOTCH_BACK more, so the face
stands back above the tread and the shelf lies IN it.

The order (bake/release.sh): the land is baked once, through the planes stage's join; the planner plans the courses on that land; cut()
then lowers the land under the lanes, the last change to the land, and everything after it (paint, way records, cover, side pieces, cave
shell: world_bake.finish_stage) reads the notched land. Until 2026-12-03 the surface cut the notch and a second planes stage solved the
land again over it, which took the cut back out at all but a handful of points (15 of 433 on the release of that day).

Only lowers. Never a point held(): a room's flat core or its plate's stand, a deck, a door's threshold, a cave mouth's own land; never the
water. document() is what a bake writes about its ledges (ledges.json, world.json `ledges`): the write stage's "none planned yet", cut()'s
shipped courses; bake/verify.py ledge_faults() reads both back.
"""
from __future__ import annotations

import json
import math
import os
import time

import numpy as np

from bake.grid import FINE
from bake.noise import smoothstep
from bake.surface_math import east_units, north_units

NOTCH_FLAT = 2.0                # units into the face (from the lane's line) the land lies at the tread
NOTCH_BACK = 2.0                # ... then back up to the face over this, as a wall NOTCH_WALL a unit (the face standing back)
NOTCH_WALL = 4.0
NOTCH_UNDER = 0.1               # the land under the tread by this (GroundLedges.LEDGE_OVER 0.12 over it)
NOTCH_SIDE = 0.6                # units past a lane's two ends the cut runs on, eased out
NOTCH_OUT = 0.6                 # units off the face (from the lane's line outward) it takes too
LEDGES = "ledges.json"


def lower(box, h, ledges, held, wet=None):
    """NOTCH_*: `h` (rows north to south, FINE points a cell) lowered in place under every lane of `ledges` ([{"course": [[x, y, z], ...]}],
    world units: x east, y up, z south), never where `held` or `wet` (bool masks over the grid; None: nothing). Returns a bool mask of the
    points lowered."""
    rows, columns = h.shape
    cut = np.zeros(h.shape, bool)
    for ledge in ledges:
        course = np.asarray(ledge.get("course", []), np.float64)
        if len(course) < 4:
            continue
        foot, top = course[0], course[-1]
        out = np.array([foot[0] - top[0], foot[2] - top[2]])
        n = float(np.hypot(*out))
        out = out / n if n > 0.01 else np.array([0.0, 1.0])
        lanes = course[1:-1]
        for a, b in zip(lanes[:-1], lanes[1:]):
            pa, pb = np.array([a[0], a[2]]), np.array([b[0], b[2]])
            lo = np.minimum(pa, pb) - (NOTCH_FLAT + NOTCH_BACK + NOTCH_SIDE)
            hi = np.maximum(pa, pb) + (NOTCH_FLAT + NOTCH_BACK + NOTCH_SIDE)
            # world x east = units east; world z south = -north units
            i0 = max(int(math.floor((lo[0] / 16.0 - (box["west"] - 0.5)) * FINE - 0.5)), 0)
            i1 = min(int(math.ceil((hi[0] / 16.0 - (box["west"] - 0.5)) * FINE - 0.5)) + 1, columns)
            j0 = max(int(math.floor(((box["north"] + 0.5) + lo[1] / 16.0) * FINE - 0.5)), 0)
            j1 = min(int(math.ceil(((box["north"] + 0.5) + hi[1] / 16.0) * FINE - 0.5)) + 1, rows)
            if i0 >= i1 or j0 >= j1:
                continue
            x = east_units(box, np.arange(i0, i1))[None, :]
            z = -north_units(box, np.arange(j0, j1))[:, None]
            seg = pb - pa
            L2 = max(float(seg @ seg), 1e-9)
            u = ((x - pa[0]) * seg[0] + (z - pa[1]) * seg[1]) / L2
            uc = np.clip(u, 0.0, 1.0)
            cx, cz = pa[0] + uc * seg[0], pa[1] + uc * seg[1]
            vx, vz = x - cx, z - cz
            into = -(vx * out[0] + vz * out[1])                       # units into the face from the lane's line
            beyond = np.hypot(vx + into * out[0], vz + into * out[1])  # past the lane's ends
            tread = a[1] + uc * (b[1] - a[1]) - NOTCH_UNDER
            want = tread + np.where(into <= NOTCH_FLAT, 0.0, (into - NOTCH_FLAT) * NOTCH_WALL)
            side = 1.0 - smoothstep(0.0, NOTCH_SIDE, beyond)
            inside = (into >= -NOTCH_OUT) & (into <= NOTCH_FLAT + NOTCH_BACK) & (side > 0.0)
            block = h[j0:j1, i0:i1]
            target = block + (want - block) * side
            free = inside & (target < block - 1e-3)
            if held is not None:
                free &= ~held[j0:j1, i0:i1]
            if wet is not None:
                free &= ~wet[j0:j1, i0:i1]
            block[free] = target[free].astype(block.dtype)
            cut[j0:j1, i0:i1] |= free
    return cut


def held(world, meta, shape):
    """The points of the baked `world` (a WorldFolder, as the planes stage left it) no notch lowers: the rooms' flat cores and their plates'
    stands (bake/pits.py held_mask(), what the join's own last passes hold), the decks, the doors' thresholds where whole (what --verify
    reads, bake/doors.py) and the cave mouths' own land."""
    from bake import doors, pits
    from bake.mouth_held import laid_mask
    from bake.water_verdict import deck_mask
    box = meta["box"]
    plates = world.json("surface.json")["plates"] if world.exists("surface.json") else {}
    rooms = world.json("heights.json")["rooms"]
    mask = pits.held_mask(shape, box, {k: p for k, p in plates.items() if "c" in p}, [r["core"] for r in rooms.values() if r.get("core")], None, FINE)
    mask |= deck_mask(plates, box, shape)
    listed = (meta.get("doors") or {}).get("list") or []
    if listed:
        decks = (world.json("water.json").get("decks") or {}) if world.exists("water.json") else {}
        mask |= doors.whole_mask(shape, box, listed, doors.game_floors(rooms, decks))
    return mask | laid_mask(world, shape)


def document(path):
    """(world.json's `ledges` entry, ledges.json's document) of the planner's file `path` (None: none planned). `planned` (null without a
    file) and `left_to_ladders` say why `count` may be short of what the planner found: --verify holds count + left_to_ladders == planned
    and no planned ledges shipping none (bake/verify.py ledge_faults())."""
    from bake.hand import planned_ledges, read_ledges
    shipped = read_ledges(path)
    planned = len(planned_ledges(path)) if path else None
    entry = {"file": LEDGES, "count": len(shipped), "planned": planned,
             "left_to_ladders": (planned - len(shipped)) if planned is not None else 0,
             "why_left": "a stretch between two lane points steeper than a lane (bake/hand.py read_ledges())",
             "from": "bake/steps/ledge_input.gd on the land before the notch (bake/ledge_notch.py cut())" if path else
                     "no --ledges: none planned, the client draws a ladder up those faces"}
    doc = {"schema": 1, "tool": "tools/world_bake.py", "what": "the ledges' courses (world units: x east, y up, z south) the bake notched "
           "under their lanes; the client draws these", "ledges": shipped}
    return entry, doc


def ship(folder, meta, path):
    """ledges.json written into `folder` and world.json's `ledges` set in `meta` (the caller writes the document): document()."""
    meta["ledges"], doc = document(path)
    text = json.dumps(doc, ensure_ascii=False) + "\n"
    if hasattr(folder, "write_text"):
        folder.write_text(LEDGES, text)
    else:
        with open(os.path.join(folder, LEDGES), "w") as handle:
            handle.write(text)
    return doc["ledges"]


def cut(out, path, say=print):
    """The finish stage's first step: the ledges the planner's file `path` holds notched into the land of the world folder `out` (the
    land as the planes stage left it, the one the courses were planned on), and shipped (ship()). The grid, height.bin and world.json
    are written as one (WorldFolder.put_fine()). Without `path` nothing is read or written. Returns {"ledges", "points", "most"}."""
    if not path:
        return {"ledges": 0, "points": 0, "most": 0.0}
    from bake.world_io import WorldFolder, read_fine_grid, read_runs, runs_mask
    began = time.time()
    world = WorldFolder(out, held=True)
    meta = world.load("world.json")
    shipped = ship(world, meta, path)
    fine = read_fine_grid(world, meta).astype(np.float32)
    before = fine.copy()
    runs = read_runs(world)
    lowered = lower(meta["box"], fine, shipped, held(world, meta, fine.shape), None if runs is None else runs_mask(runs, fine.shape))
    points = int(lowered.sum())
    most = float((before - fine).max()) if points else 0.0
    if points:
        world.put_fine(fine, meta)
    world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    world.flush()
    say("  ledges: %d notched (%d points cut under their lanes, the most %.2f) in %.1fs" % (len(shipped), points, most, time.time() - began))
    return {"ledges": len(shipped), "points": points, "most": round(most, 3)}
