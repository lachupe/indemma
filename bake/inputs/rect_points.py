"""The fine points a built room set off the grid holds at its floor (MAPEDIT.953, 970): the whole of its rectangle, not the
points whose centres it happens to hold.

A room between cells (a house miniature of 0.438 of a cell, 7 units, standing inside its front room's cell; a hand's half-cell
layout) has edges that fall between the fine grid's points (bake/shared/grid.py FINE, 2 units apart). grid.fine_points() keeps the
points whose centres the rectangle holds, so a strip up to a point wide along each side was land the solve raised freely, and
the land drawn between the room's last point and the next rose through its floor inside its walls (13982 Inside a Farm House: a
heap of earth in the barn's corner; 97493 Outpost: a mound in the hall). A built room's floor is level to its walls, so its core
box takes every point whose centre lies less than a point from the rectangle (cover()): every point the land drawn inside it is
interpolated from (bilinear, a point's reach) is then the room's, and the land is level up to its edge. Points another room's core holds stay that room's (planes_region's raster).

A room of whole cells is unchanged: its edges lie half way between points, the shared line its bands meet on."""
from __future__ import annotations

import math

from bake.shared.grid import FINE, fine_points

EPS = 1e-6


def off_grid(rect) -> bool:
    """Whether a rectangle in cells (west, south, width, height; a cell c spans c - 0.5 .. c + 0.5) has an edge off the cells' lines."""
    west, south, width, height = rect[:4]
    return any(abs(v - round(v)) > EPS for v in (west + 0.5, south + 0.5, width, height))


def edge_points(rect, box):
    """(i0, i1, j0, j1), half open, of the fine points whose centres lie less than a point from `rect` (grid.fine_points() of the
    rectangle grown by just under a point each way): the points the land inside it is drawn from."""
    west, south, width, height = rect[:4]
    reach = (1.0 - 1e-3) / FINE
    return fine_points((west - reach, south - reach, width + 2.0 * reach, height + 2.0 * reach), box)


def _overlap(a, b):
    """The area two rectangles (west, south, width, height) share, 0 where they only touch or miss."""
    ox = min(a[0] + a[2], b[0] + b[2]) - max(a[0], b[0])
    oy = min(a[1] + a[3], b[1] + b[3]) - max(a[1], b[1])
    return ox * oy if ox > EPS and oy > EPS else 0.0


def cover(rect, box, core, others=()):
    """A built room's core box (c0, c1, c2, c3: fine columns and rows, half open) widened to every point of edge_points() where the
    rectangle is off the grid; the core itself where it is on it, or where no rectangle is known. Only on a side with free land past it:
    a side another room's rectangle (`others`) lies against within a point is that room's to hold, as on whole cells (the compact
    miniature of space:cobblestone-street, rooms of a quarter cell side by side: 110630's core, grown into its neighbours' points, lost
    them to them and its plate's centre stood on their edge, 0.12 under its floor; the release verify's plate check). A room whose
    rectangle overlaps this one (the room a house miniature stands inside, 13984 round 13982) is no neighbour."""
    if rect is None or len(rect) < 4 or not off_grid(rect):
        return tuple(core)
    rect = tuple(rect[:4])
    i0, i1, j0, j1 = edge_points(rect, box)
    h0, h1, k0, k1 = fine_points(rect, box)
    w, s, ww, hh = rect
    reach = 1.0 / FINE
    beside = [tuple(o[:4]) for o in others if o is not None and len(o) >= 4 and _overlap(rect, o) <= 0.0]
    strips = {"w": (w - reach, s, reach, hh), "e": (w + ww, s, reach, hh), "s": (w, s - reach, ww, reach), "n": (w, s + hh, ww, reach)}
    taken = {side: any(_overlap(strip, o) > 0.0 for o in beside) for side, strip in strips.items()}
    i0, i1 = (h0 if taken["w"] else i0), (h1 if taken["e"] else i1)
    j0, j1 = (k0 if taken["n"] else j0), (k1 if taken["s"] else j1)      # (rows run north to south)
    c0, c1, c2, c3 = core
    return (min(c0, i0), max(c1, i1), min(c2, j0), max(c3, j1))


# --- Rooms and their rectangles, for the stages that once rounded a room to its cell (crest_planes, canyon_planes) ----------------
# A room's cells are rect_cells()'s (every cell its rectangle lies over by more than a sliver, the client's RectIndex
# rule); the room beside a side is the one whose rectangle reaches into the strip past that side. A crest's or a canyon's member set
# off the grid (8738, 6961, 8416, 8479, 8478, 110552 on adra) was its rounded cell: the points of the half cell it also covers
# were not laid, and the room across a side was looked up a cell off.
STEP = {"n": (0, 1), "e": (1, 0), "s": (0, -1), "w": (-1, 0)}
BESIDE_DEPTH = 0.25          # cells: how far past a side the room across is looked for


def rect_of(room, own=True):
    """A room record's rectangle in cells, (west, south, width, height), the cell c spanning [c - 0.5, c + 0.5): its `rect`
    (spaces.apply_rects(): the client draws it over more, less or other than its cell; a surface record's rect), else its own cell
    (`x`, `y`: where Indemma stands it, spaces.apply_positions(), else MMapper's) when `own`, else None. The bake's one rectangle
    accessor (FIX.800 step 8); with drawn_cell() the one answer to "where is this room drawn"."""
    if not room:
        return None
    rect = room.get("rect")
    if rect is not None and len(rect) >= 4:
        return tuple(float(v) for v in rect[:4])
    if own and "x" in room and "y" in room:
        return (float(room["x"]) - 0.5, float(room["y"]) - 0.5, 1.0, 1.0)
    return None


def drawn_cell(room):
    """Where a room is drawn, (east, north) in cells: its rectangle's middle (rect_of()), so a room the hand moved half a cell or
    drew over two cells is read where it stands, not at the cell it was authored on (FIX.798 step 4: the heights' prior, the cell
    index and every "who stands beside" read). A float pair; a room on its own cell gives that cell."""
    w, s, ww, hh = rect_of(room)
    return (w + ww / 2.0, s + hh / 2.0)


def drawn_at(room):
    """The cell a room is drawn on (FIX.798 step 4, drawn_cell(): its rectangle's middle, rounded half up): the key of the
    solve's cell index and of its "who stands beside" reads, so a room the hand moved or drew over another cell is found where it stands."""
    x, y = drawn_cell(room)
    return (int(math.floor(x + 0.5)), int(math.floor(y + 0.5)))


def ctx_rect(ctx, i):
    """A context's room's own rectangle (rect_of() without the own cell: None where it has none)."""
    return rect_of((ctx.rooms.get(i) or {}) if hasattr(ctx, "rooms") else None, own=False)


def cells_of(ctx, known):
    """The cells the rooms `known` ({id: (x, y) its point}) stand over: each room's rectangle's cells, its rounded point where it has none."""
    out = set()
    for i, (x, y) in known.items():
        rect = ctx_rect(ctx, i)
        if rect is None:
            out.add((int(round(x)), int(round(y))))
            continue
        xs, ys = rect_cells(rect)
        out.update((cx, cy) for cx in xs for cy in ys)
    return out


def beside(ctx, i, letter, point, rooms, skip=()):
    """The room of `rooms` across side `letter` of room `i` (the one whose rectangle reaches furthest into the strip BESIDE_DEPTH past
    that side), or None; for a room with no rectangle, the room at its rounded point's cell next door."""
    dx, dy = STEP[letter]
    rect = ctx_rect(ctx, i)
    if rect is None:
        x, y = point
        rect = (round(x) - 0.5, round(y) - 0.5, 1.0, 1.0)
    w, s, ww, hh = rect
    strip = (w + ww if dx > 0 else w - BESIDE_DEPTH if dx < 0 else w, s + hh if dy > 0 else s - BESIDE_DEPTH if dy < 0 else s,
             BESIDE_DEPTH if dx else ww, BESIDE_DEPTH if dy else hh)
    best, best_area = None, 1e-6
    for j in rooms:
        if j == i or j in skip:
            continue
        other = ctx_rect(ctx, j)
        if other is None:
            continue
        ox = min(strip[0] + strip[2], other[0] + other[2]) - max(strip[0], other[0])
        oy = min(strip[1] + strip[3], other[1] + other[3]) - max(strip[1], other[1])
        if ox > 1e-6 and oy > 1e-6 and ox * oy > best_area:
            best, best_area = j, ox * oy
    return best


def inside(ctx, i, point, px, py):
    """A mask of the points (px, py: cells) inside room `i`'s rectangle (its rounded point's cell where it has none)."""
    rect = ctx_rect(ctx, i)
    if rect is None:
        x, y = point
        rect = (round(x) - 0.5, round(y) - 0.5, 1.0, 1.0)
    w, s, ww, hh = rect
    return (px >= w) & (px < w + ww) & (py >= s) & (py < s + hh)


def side_line(ctx, i, letter, point):
    """Where side `letter` of room `i` runs, in cells (x for east and west, y for north and south)."""
    rect = ctx_rect(ctx, i)
    if rect is None:
        x, y = point
        rect = (round(x) - 0.5, round(y) - 0.5, 1.0, 1.0)
    w, s, ww, hh = rect
    return {"e": w + ww, "w": w, "n": s + hh, "s": s}[letter]


def world_room_cells(rooms, left_out=()):
    """The cells {(x, y)} the world's rooms on the land stand over (world_bake.py's `rooms`, storey 0): every cell of each room's rectangle
    (rect_cells(), rect_of()), not the cell its middle floors to: a room set off the grid stands over two."""
    out = set()
    for k, r in rooms.items():
        if r["z"] != 0 or k in left_out:
            continue
        xs, ys = rect_cells(rect_of(r))
        out.update((x, y) for x in xs for y in ys)
    return out


def rect_cells(rect):
    """(xs, ys): every cell a room's rect (west, south, width, height in cells; a cell x spans x - 0.5 .. x + 0.5) lies over by more
    than a sliver. A rect of whole cells gives its cells; a rect set off them by half a cell (a hand's half-cell position: MAPEDIT.64's
    107789 On a Flat Shelf of Rock at -75.5) gives both cells it straddles, so the cell the client rounds it into (MapLayout.point_cell())
    is owned whichever way it rounds. Before, one cell by floor(middle + 0.5) was marked and the client's other one was not: the
    room stood on a plinth of its own beside the land (the user, 2026-10-25: "Floor is flat, this is not even a miniature")."""
    w, s, ww, hh = rect
    eps = 1e-6
    xs = list(range(int(math.ceil(w - 0.5 + eps)), int(math.floor(w + ww + 0.5 - eps)) + 1))
    ys = list(range(int(math.ceil(s - 0.5 + eps)), int(math.floor(s + hh + 0.5 - eps)) + 1))
    return xs, ys
