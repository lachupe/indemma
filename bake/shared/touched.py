"""Rectangles of fine points and the planes tiles they meet (FEAT.163 step 3; since the reshaping's final merge, FEAT.517, only what the
planes tiles' pieces read: bake/planes/planes_keep.py PieceKeep grows a changed room's core by the tiles' read reach, planes_faces.READ_CELLS,
and names the tiles it meets; bake/tools/stage_twice.py counts the tiles a ledge course meets). The old touched area (a 1 mm floor compare, a 1e-4 plane compare, the surface tiles a hand height edit touched, the stage 2 notch
area) is deleted: a tile is solved again where an input piece it reads changed (bake/shared/tile_pieces.py), never by a tolerance.

Rectangles are (i0, i1, j0, j1), columns and rows of the fine grid, inclusive, y down.
"""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake.shared.grid import FINE  # noqa: E402


def grow(rect, cells):
    i0, i1, j0, j1 = rect
    d = cells * FINE
    return (i0 - d, i1 + d, j0 - d, j1 + d)


def points_of(cells, box):
    """A rectangle of map cells [x0, y0, x1, y1] (bake/reach.py's, x east, y up, inclusive) as fine points (i0, i1, j0, j1): cells_of()'s inverse."""
    x0, y0, x1, y1 = (int(v) for v in cells)
    return ((x0 - box["west"]) * FINE, (x1 - box["west"] + 1) * FINE - 1, (box["north"] - y1) * FINE, (box["north"] - y0 + 1) * FINE - 1)


def cells_of(rect, box):
    """A fine-point rectangle as map cells (x0, x1, y0, y1), x east, y up, inclusive."""
    i0, i1, j0, j1 = rect
    return (box["west"] + i0 // FINE, box["west"] + i1 // FINE, box["north"] - j1 // FINE, box["north"] - j0 // FINE)


def planes_tiles(rects, tiles, box):
    """The indexes into `tiles` ([(x0, x1, y0, y1) cells inclusive, ...], planes_faces_stage.tiles_of()'s cells) that meet a rectangle."""
    cells = [cells_of(r, box) for r in rects]
    out = []
    for k, (x0, x1, y0, y1) in enumerate(tiles):
        if any(x0 <= c[1] and c[0] <= x1 and y0 <= c[3] and c[2] <= y1 for c in cells):
            out.append(k)
    return out


def ledge_rect(ledge, box):
    """The fine-point rectangle (i0, i1, j0, j1) holding a ledge course (world units: x east, y up, z south)."""
    from bake.shared.grid import CELL_UNITS
    pts = ledge.get("course", [])
    i = [((p[0] / CELL_UNITS) - box["west"] + 0.5) * FINE - 0.5 for p in pts]
    j = [(box["north"] + 0.5 + p[2] / CELL_UNITS) * FINE - 0.5 for p in pts]
    return (int(min(i)) - 1, int(max(i)) + 1, int(min(j)) - 1, int(max(j)) + 1)
