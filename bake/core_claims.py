"""A room's stand area is its own (B7 of the cave/wall/ground blocks, step 3, 2026-11-29): in a planes tile the plates are rastered
first (bake/surface_window.py raster_plates(): each point to the plate whose shape it lies in, the nearest middle where two reach) and
the rooms' cores are laid over them after (planes_region.stand_areas_step()). A core point a neighbour's plate had rastered stayed the
neighbour's, held at the neighbour's plane: a corner of the floor 8 under it (16437 SW, its neighbour 16438's plane), a column 7 over it
(98041 E), a wedge of the Great Gates' terrace in the Threshold (16350 W), and heights.json still named the point the room's core.

One rule: a point of a room's core box is that room's against every other claim but another room's core box (two cores that overlap
keep the raster's partition) and a bridge's deck (the deck spans the bank's edge: bake/planes_region.py held_points_step()). A
word-rock's disc yields to any core, as before.

    claims(shape, origin, boxes)                 # int16 grid: how many core boxes cover each point of the window
    takes(mask, box, owner, k, counts, keep=(), give=())   # bool: the points of `mask` the room of plate `k` holds
    kept_box(sub)                                # the box inside a core whose every point is still the room's (peeled)
    narrowed(box, owner, origin, k)              # a crest's or canyon's member's core box after the narrowing (B7 step 4), or None

B7 step 4 (the user, 2026-11-29, option b; ADR 0168): a crest's or a canyon's narrowing (bake/canyon_planes.py _take()) gives a
member's stand up outside its strip on its walled sides, cutting into its core box. The ridge keeps its shape; the core the room keeps
(heights.json `core`, and its plate through bake/planes_faces.py) shrinks to the points it still holds, never under MIN_SIDE a side.
"""
from __future__ import annotations

import numpy as np


def box_mask(shape, origin, box):
    """Bool (rows, cols) of a window at `origin` (row, col of its first point): the box (c0, c1, c2, c3: columns, rows, ends
    exclusive, on the whole grid) clipped to it."""
    m = np.zeros(shape, bool)
    j0, i0 = origin
    c0, c1, c2, c3 = box
    a0, a1, b0, b1 = max(c2 - j0, 0), min(c3 - j0, shape[0]), max(c0 - i0, 0), min(c1 - i0, shape[1])
    if a0 < a1 and b0 < b1:
        m[a0:a1, b0:b1] = True
    return m


def claims(shape, origin, boxes):
    """Int16 (rows, cols): how many of the core `boxes` (an iterable of (c0, c1, c2, c3)) cover each point of the window."""
    n = np.zeros(shape, np.int16)
    for b in boxes:
        n += box_mask(shape, origin, b)
    return n


def takes(mask, box, owner, k, counts, keep=(), give=()):
    """Bool (rows, cols): the points of `mask` (the room's stand: its core, a built room's rect cover) the room of plate index `k` holds.
    Free points and its own always; a point another plate owns when it lies in no other room's core box (`counts`: claims() over every
    room's core box, `box` this room's core box mask) and that plate is no `keep` (a bridge's deck); a `give` plate's (a word-rock's disc)
    always."""
    other_core = (counts - box.astype(np.int16)) > 0
    free = (owner < 0) | (owner == k) | np.isin(owner, list(give))
    return mask & (free | (~other_core & ~np.isin(owner, list(keep))))


MIN_SIDE = 2            # points: the least core a room keeps a side (the stand step's 2 x 2, planes_region.stand_areas_step())


def kept_box(sub):
    """(a0, a1, b0, b1) of bool `sub` (a core box's points, True where the room still holds them): the border row or column holding the
    fewest of its own points peeled until every point left is its own; an empty box (a1 <= a0 or b1 <= b0) when none is."""
    a0, a1, b0, b1 = 0, sub.shape[0], 0, sub.shape[1]
    while a1 > a0 and b1 > b0 and not sub[a0:a1, b0:b1].all():
        blk = sub[a0:a1, b0:b1]
        side = min([(blk[0].mean(), "t"), (blk[-1].mean(), "b"), (blk[:, 0].mean(), "l"), (blk[:, -1].mean(), "r")])[1]
        if side == "t":
            a0 += 1
        elif side == "b":
            a1 -= 1
        elif side == "l":
            b0 += 1
        else:
            b1 -= 1
    return a0, a1, b0, b1


def narrowed(box, owner, origin, k):
    """The core box (c0, c1, c2, c3 on the whole grid) of the room of plate `k` after a narrowing took points of it (`owner`, the
    window's plate index grid at `origin`): the box unchanged when every point of it inside the window is still k's, the kept box
    (kept_box()) when that is at least MIN_SIDE x MIN_SIDE, else None (the core stays as it is: the caller lists it)."""
    j0, i0 = origin
    c0, c1, c2, c3 = box
    a0, a1, b0, b1 = max(c2 - j0, 0), min(c3 - j0, owner.shape[0]), max(c0 - i0, 0), min(c1 - i0, owner.shape[1])
    if a0 >= a1 or b0 >= b1:
        return tuple(box)
    sub = owner[a0:a1, b0:b1] == k
    if sub.all():
        return tuple(box)
    p0, p1, q0, q1 = kept_box(sub)
    if p1 - p0 < MIN_SIDE or q1 - q0 < MIN_SIDE:
        return None
    # (a box reaching past the window keeps its outer extent on that side: only the window's own rows and columns were peeled)
    n0 = c0 if q0 == 0 else i0 + b0 + q0
    n1 = c1 if q1 == b1 - b0 else i0 + b0 + q1
    n2 = c2 if p0 == 0 else j0 + a0 + p0
    n3 = c3 if p1 == a1 - a0 else j0 + a0 + p1
    return (int(n0), int(n1), int(n2), int(n3))
