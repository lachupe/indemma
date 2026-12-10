"""No cut through a floor (B7 of the cave/wall/ground blocks, 2026-11-29): after the last pass that writes the land (the join: the
steps, massifs, word cliffs, falls cut again, the mouths) and before the faces are tagged (bake/planes/face_kinds.py), no cut edge of cuts.bin
stays between two points of one room's stand area (its core, heights.json). A cut is a cliff's edge; inside a floor it is a crack in
where people stand (16428: nine cut edges along its core's west rim, the land continuous across them, a face line that wobbled a point
into the floor). One rule after every cut writer, as straight_faces.wander_off() is one rule after every face writer.

Which cores: every room on the land with a core but an upper storey and a fall room (bake/water/fall_cliff.py: air, cut by its own rule)."""
from __future__ import annotations

import numpy as np

from bake.shared.land_codecs import CUT_EAST, CUT_SOUTH, EAST_Q_SHIFT, Q_MASK, SOUTH_Q_SHIFT

EAST_BITS = CUT_EAST | (Q_MASK << EAST_Q_SHIFT)      # an east edge's cut and where along it the cut crosses
SOUTH_BITS = CUT_SOUTH | (Q_MASK << SOUTH_Q_SHIFT)


def floor_mask(shape, rooms, skip=()):
    """Bool (rows, cols): the cores of `rooms` (heights.json's: core [i0, i1, j0, j1], ends exclusive) but storeys and `skip`, labelled
    by room so two rooms' cores side by side stay apart: (mask, labels int32, 0 none)."""
    labels = np.zeros(shape, np.int32)
    n = 0
    for rid, r in sorted(rooms.items()):
        c = r.get("core")
        if not c or r.get("storey") or rid in skip or c[1] <= c[0] or c[3] <= c[2]:
            continue
        n += 1
        labels[max(c[2], 0):min(c[3], shape[0]), max(c[0], 0):min(c[1], shape[1])] = n
    return labels > 0, labels


def clear(cuts, rooms, skip=()):
    """Clears in place the cut edges of `cuts` (uint8 rows x cols, cuts.bin) whose two points lie in one room's core. Returns
    {"edges": cleared, "rooms": the number of cores that held one}."""
    _mask, labels = floor_mask(cuts.shape, rooms, skip)
    east = np.zeros(cuts.shape, bool)
    south = np.zeros(cuts.shape, bool)
    east[:, :-1] = (labels[:, :-1] > 0) & (labels[:, :-1] == labels[:, 1:]) & ((cuts[:, :-1] & CUT_EAST) > 0)
    south[:-1, :] = (labels[:-1, :] > 0) & (labels[:-1, :] == labels[1:, :]) & ((cuts[:-1, :] & CUT_SOUTH) > 0)
    hit = np.unique(labels[east | south])
    cuts[east] &= np.uint8(0xFF & ~EAST_BITS)
    cuts[south] &= np.uint8(0xFF & ~SOUTH_BITS)
    return {"edges": int(east.sum() + south.sum()), "rooms": int(len(hit))}


def apply(world, say=print, skip=()):
    """The rule on a world folder (bake/shared/world_io.py WorldFolder): cuts.bin read, cleared inside the floors, written back (deflated as
    mouth_land.py writes it) before the stage's contract records the files. Returns clear()'s report."""
    from bake.shared.land_samples import load_cuts
    cuts = load_cuts(world)
    if cuts is None:
        return {"edges": 0, "rooms": 0}
    cuts = np.array(cuts)
    got = clear(cuts, world.load("heights.json")["rooms"], skip)
    if got["edges"]:
        spec = world.load("world.json")["surface"]["cuts"]
        world.put_raster(spec["file"], cuts, 6)     # (mouth_land.py writes it at 6)
    say("planes and faces: no cut through a floor: %(edges)d cut edges cleared in %(rooms)d rooms' cores" % got)
    return got
