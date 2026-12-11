"""A room's stand area is its own (B7 of the cave/wall/ground blocks, step 3, 2026-11-29): in a planes tile the plates are rastered
first (bake/surface/surface_window.py raster_plates(): each point to the plate whose shape it lies in, the nearest middle where two reach) and
the rooms' cores are laid over them after (planes_region.stand_areas_step()). A core point a neighbour's plate had rastered stayed the
neighbour's, held at the neighbour's plane: a corner of the floor 8 under it (16437 SW, its neighbour 16438's plane), a column 7 over it
(98041 E), a wedge of the Great Gates' terrace in the Threshold (16350 W), and heights.json still named the point the room's core.

One rule: a point of a room's core box is that room's against every other claim but another room's core box (two cores that overlap
keep the raster's partition) and a bridge's deck (the deck spans the bank's edge: bake/planes/planes_region.py held_points_step()). A
word-rock's disc yields to any core, as before.

    claims(shape, origin, boxes)                 # int16 grid: how many core boxes cover each point of the window
    takes(mask, box, owner, k, counts, keep=(), give=())   # bool: the points of `mask` the room of plate `k` holds
    kept_box(sub)                                # the box inside a core whose every point is still the room's (peeled)
    narrowed(box, owner, origin, k)              # a crest's or canyon's member's core box after the narrowing (B7 step 4), or None

Two cores over the same points (FIX.878, 2026-12-04): the raster's partition (the nearest middle) cut a house drawn inside its
front room's cell in two (121320 Inside a Decaying Building inside 121318 Broken Fields: its 4 x 3 core's west and east columns
the field's, its plate peeled to 2 x 3, its trapdoor fitting nowhere), and split a building's storeys realised on one plot between
them (2201 Below the Tree / 2202 At the Base of a Large Tree: 8 x 8 cores, one plate 8 x 1). One rule, the owner rule (the user,
2026-12-03: "the miniatore or instance should always take ownership"):

    inside(rect, other)                          # a room's rectangle lies inside another's, smaller: drawn inside it
    yields_to(i, rects)                          # the rooms room i is drawn inside: their claim on i's core is given to i
    same_land(i, rects)                          # the rooms on i's very rectangle (a building's storeys): one land, one plate box

A room drawn inside another's rectangle takes every point of its stand from it (stand_areas_step's `give`); rooms on one rectangle
stand on one land, so neither's plate is peeled by the other's points (planes_faces round 4b, Mates.own_points()). Cores that overlap
otherwise keep the raster's partition.

Rooms too small for two fine points (FIX.890, 2026-12-04): stand_block() widens a rectangle under MIN_SIDE points to MIN_SIDE round
its centre, so neighbours a sixth of a cell wide (Hobbiton's holes, Combe) share a row or column of their 2 x 2 cores; six of them in
a cell's 8 points cannot hold 2 each apart. The shared points are both rooms' stand: the raster gives the land to one, and neither's
plate is peeled by the other's points (widened_mates(), Mates.own_points()).

    stand_block(points, rect, box, columns, rows)   # a room's block: its rectangle's points, widened to MIN_SIDE a side
    widened_mates(i, rects, boxes)               # the rooms whose core shares points with i's only through that widening
    Mates(k_of, rects, boxes).own_points(owner, i)   # the points room i's plate may stand on (round 4b's peel)

B7 step 4 (the user, 2026-11-29, option b; ADR 0168): a crest's or a canyon's narrowing (bake/planes/canyon_planes.py _take()) gives a
member's stand up outside its strip on its walled sides, cutting into its core box. The ridge keeps its shape; the core the room keeps
(heights.json `core`, and its plate through bake/planes/planes_faces.py) shrinks to the points it still holds, never under MIN_SIDE a side.
"""
from __future__ import annotations

import math

import numpy as np

from bake.shared import grid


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


EPS = 1e-6              # cells: rectangles' edges this close are one edge


def _rect(r):
    return tuple(float(v) for v in r[:4]) if r is not None and len(r) >= 4 else None


def same_rect(a, b):
    """Whether two rectangles (west, south, width, height in cells) are one."""
    a, b = _rect(a), _rect(b)
    return a is not None and b is not None and all(abs(x - y) <= EPS for x, y in zip(a, b))


def inside(rect, other):
    """Whether `rect` lies inside `other` and is smaller than it: a room drawn inside another's rectangle (a house miniature or an
    instance's room in its front room's cell)."""
    a, b = _rect(rect), _rect(other)
    if a is None or b is None or same_rect(a, b):
        return False
    return (a[0] >= b[0] - EPS and a[1] >= b[1] - EPS and a[0] + a[2] <= b[0] + b[2] + EPS and a[1] + a[3] <= b[1] + b[3] + EPS)


def yields_to(i, rects):
    """The rooms (keys of `rects`, {room: rectangle}) room `i` is drawn inside: the points their cores share with i's are i's."""
    return [o for o, r in rects.items() if o != i and inside(rects.get(i), r)]


def same_land(i, rects):
    """The other rooms on room `i`'s very rectangle (a building's storeys realised on one plot): they stand on one land."""
    return Mates({}, rects, {}).same_land(i)


TOUCH = 1e-3            # cells: rectangles overlapping less than this only touch (the layout's float32 edges: 162.0 + 1/6 is 162.16666...7
                        # against its neighbour's west 162.166656; a fine point is 0.125)


def share_land(a, b):
    """Whether two rectangles share land (more than an edge or a corner, TOUCH): bake/shared/grid.py rects_overlap() at the layout's float32 width."""
    a, b = _rect(a), _rect(b)
    return a is not None and b is not None and grid.rects_overlap(a, b, TOUCH)


def boxes_overlap(a, b):
    """Whether two core boxes (c0, c1, c2, c3: columns, rows, ends exclusive) share a point."""
    return a[0] < b[1] and b[0] < a[1] and a[2] < b[3] and b[2] < a[3]


def widened_mates(i, rects, boxes):
    """The rooms whose core box shares points with room `i`'s though their rectangles share no land (FIX.890): only stand_block()'s
    widening makes that (a rectangle under MIN_SIDE points wide, Hobbiton's holes at a sixth of a cell, Combe's at a fifth): the
    points between the two are both rooms' stand. `boxes` {room: core box}."""
    mine = boxes.get(i)
    if mine is None or rects.get(i) is None:
        return []
    return [o for o, b in boxes.items() if o != i and o in rects and boxes_overlap(mine, b) and not share_land(rects[i], rects[o])]


class Mates:
    """own_points() over one write's rooms (a tile's commit asks it twice a room): `k_of` {room: plate index}, `rects` {room: rectangle},
    `boxes` {room: core box}, the rooms on a rectangle found by its west edge (WEST_BUCKET cells, far wider than EPS) and the rooms of
    a plate by its index, never by a scan of every room."""

    WEST_BUCKET = 1e-3

    def __init__(self, k_of, rects, boxes):
        self.k_of, self.rects, self.boxes = k_of, rects, boxes
        self.by_west, self.of_plate = {}, {}
        self.order = {o: n for n, o in enumerate(rects)}
        for o, r in rects.items():
            a = _rect(r)
            if a is not None:
                self.by_west.setdefault(math.floor(a[0] / self.WEST_BUCKET), []).append(o)
        for o in boxes:
            if o in k_of:
                self.of_plate.setdefault(k_of[o], []).append(o)

    def same_land(self, i):
        a = _rect(self.rects.get(i))
        if a is None:
            return []
        b = math.floor(a[0] / self.WEST_BUCKET)
        near = [o for key in (b - 1, b, b + 1) for o in self.by_west.get(key, ()) if o != i and same_rect(a, self.rects[o])]
        return sorted(near, key=self.order.__getitem__)

    def own_points(self, owner, i):
        """Bool of `owner` (plate indices): the points room `i`'s plate may stand on (planes_faces round 4b): its own, those of the
        rooms on its very rectangle (same_land()) and those of the neighbours its widened core shares points with (widened_mates())."""
        near = {i: self.boxes[i]} if i in self.boxes else {}
        for k in np.unique(owner).tolist():
            for o in self.of_plate.get(k, ()):
                near[o] = self.boxes[o]
        mates = [i] + self.same_land(i) + widened_mates(i, self.rects, near)
        return np.isin(owner, [self.k_of[o] for o in mates if o in self.k_of])


MIN_SIDE = 2            # points: the least core a room keeps a side (the stand step's 2 x 2, planes_region.stand_areas_step())


def stand_block(points, rect, box, columns, rows):
    """(i0, i1, j0, j1), half open: the fine points a room's block covers (bake/land/fine.py fine_field()): `points` the points its
    rectangle holds (grid.fine_points()), widened to MIN_SIDE round the rectangle's centre on an axis where it holds fewer. The
    widened block may share points with a neighbour's: both stand on them (widened_mates()), neither's plate is peeled by them."""
    from bake.shared.grid import FINE
    i0, i1, j0, j1 = points
    west, south, width, height = rect
    if i1 - i0 < MIN_SIDE:
        centre = (west + width / 2.0 - (box["west"] - 0.5)) * FINE
        i0 = min(max(0, int(round(centre)) - MIN_SIDE // 2), columns - MIN_SIDE)
        i1 = i0 + MIN_SIDE
    if j1 - j0 < MIN_SIDE:
        centre = (box["north"] + 0.5 - (south + height / 2.0)) * FINE
        j0 = min(max(0, int(round(centre)) - MIN_SIDE // 2), rows - MIN_SIDE)
        j1 = j0 + MIN_SIDE
    return i0, i1, j0, j1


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
