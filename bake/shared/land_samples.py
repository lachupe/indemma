from __future__ import annotations

import math

import numpy as np

from bake.shared import grid, land_codecs
from bake.shared.world_io import as_folder, read_raster

PER = 8
CELL = grid.CELL_UNITS


def load_fine(world):
    return as_folder(world).fine


def fine_points(rect, box, columns, rows, fine=8):
    west, south, width, height = rect
    i0 = max(0, math.ceil((west - box["west"] + 0.5) * fine - 0.5))
    i1 = min(columns, math.ceil((west + width - box["west"] + 0.5) * fine - 0.5))
    j0 = max(0, math.floor((box["north"] + 0.5 - (south + height)) * fine - 0.5) + 1)
    j1 = min(rows, math.floor((box["north"] + 0.5 - south) * fine - 0.5) + 1)
    return i0, max(i0, i1), j0, max(j0, j1)


def block_of(entry):
    """(i0, i1, j0, j1) of the points the bake stamped for a room: its core plus its insets (heights.json)."""
    c, n = entry["core"], entry["inset"]
    return c[0] - n[3], c[1] + n[1], c[2] - n[0], c[3] + n[2]


def centre(entry, box):
    i0, i1, j0, j1 = block_of(entry)
    return box["west"] - 0.5 + (i0 + i1) / 16.0, box["north"] + 0.5 - (j0 + j1) / 16.0


def _fine_position(box, east, north, per_cell):
    fx = (east - box["west"] + 0.5) * per_cell - 0.5
    fy = (box["north"] + 0.5 - north) * per_cell - 0.5
    i, j = math.floor(fx), math.floor(fy)
    return i, j, fx - i, fy - j


def _bilinear(fine, i, j, tx, ty):
    if not (0 <= i < fine.shape[1] - 1 and 0 <= j < fine.shape[0] - 1):
        return None
    b = fine[j:j + 2, i:i + 2].astype(np.float64, copy=False)
    return float((b[0, 0] * (1 - tx) + b[0, 1] * tx) * (1 - ty) + (b[1, 0] * (1 - tx) + b[1, 1] * tx) * ty)


def sample_inside(fine, box, east, north, per_cell=grid.FINE):
    return _bilinear(fine, *_fine_position(box, east, north, per_cell))


def sample(fine, box, east, north):
    rows, columns = fine.shape
    i, j, tx, ty = _fine_position(box, east, north, grid.FINE)
    return _bilinear(fine, min(max(i, 0), columns - 2), min(max(j, 0), rows - 2), tx, ty)


def load_cuts(world):
    """cuts.bin (world.json surface.cuts) as a (rows, columns) uint8 array, None where the bake wrote none."""
    world = as_folder(world)
    spec = world.load("world.json").get("surface", {}).get("cuts")
    if not spec or not world.exists(spec["file"]):
        return None
    return read_raster(world, spec)


def sample_drawn(fine, cuts, box, east, north):
    """The land as drawn at one point (GroundHeight.land_at_point(): the checkerboard triangles, a cut's own side, 0 off the grid);
    sample() is bilinear across a cut. sample_drawn_many()'s arithmetic on Python floats; a point whose quad holds a cut byte is
    sample_drawn_many()'s, the one owner of the cut."""
    rows, columns = fine.shape
    west, top = box["west"], box["north"]
    if east < west - 0.5 or east > west + columns // PER - 0.5 or north > top + 0.5 or north < top - rows // PER + 1 - 0.5:
        return 0.0
    fx = float(np.float32((east - (west - 0.5)) * PER - 0.5))
    fy = float(np.float32(((top + 0.5) - north) * PER - 0.5))
    cx, cy = math.floor(fx), math.floor(fy)
    x0, x1 = min(max(cx, 0), columns - 1), min(max(cx + 1, 0), columns - 1)
    y0, y1 = min(max(cy, 0), rows - 1), min(max(cy + 1, 0), rows - 1)
    if cuts is not None and (cuts.item(y0, x0) or cuts.item(y0, x1) or cuts.item(y1, x0)):
        return float(sample_drawn_many(fine, cuts, box, np.array([east], np.float64), np.array([north], np.float64))[0])
    return _triangle(fine.item(y0, x0), fine.item(y0, x1), fine.item(y1, x0), fine.item(y1, x1), fx - cx, fy - cy,
                     ((cx + cy) & 1) == 0, _pick)


def sample_drawn_many(fine, cuts, box, east, north, whole=None, origin=(0, 0)):
    """sample_drawn() at arrays of points in cells (the one owner of the drawn land, GroundHeight.land_at_point() bit for bit: the
    fine index rounded to float32 as Godot's Vector2 holds it, 0 off the grid). `fine` and `cuts` may be a window of the grid: `whole`
    the grid's (rows, columns) and `origin` the window's first (column, row)."""
    shape, east, north = np.shape(east), np.ravel(east).astype(np.float64), np.ravel(north).astype(np.float64)
    rows, columns = fine.shape if whole is None else whole
    west, top = box["west"], box["north"]
    fx = ((east - (west - 0.5)) * PER - 0.5).astype(np.float32).astype(np.float64)
    fy = (((top + 0.5) - north) * PER - 0.5).astype(np.float32).astype(np.float64)
    cx, cy = np.floor(fx), np.floor(fy)
    heights = _drawn(fine, cuts, cx.astype(np.int64), cy.astype(np.int64), fx - cx, fy - cy, (rows, columns), origin)
    off = (east < west - 0.5) | (east > west + columns // PER - 0.5) | (north > top + 0.5) | (north < top - rows // PER + 1 - 0.5)
    return np.where(off, 0.0, heights).reshape(shape)


def lattice(fine, cuts, box, origin, step, count):
    """GroundHeight.lattice() on the fine grid: count x count points from `origin` (world x, z) every `step`, rows by z, as float32
    (the fine index in float64 and its fraction rounded to float32, as Godot's lattice reads it; 0 off the grid)."""
    rows, columns = fine.shape
    west, top = box["west"], box["north"]
    k = np.arange(count, dtype=np.float64)
    east = (float(origin[0]) + k * step) / CELL
    north = -(float(origin[1]) + k * step) / CELL
    px = (east - (west - 0.5)) * PER - 0.5
    py = ((top + 0.5) - north) * PER - 0.5
    cx, cy = np.floor(px), np.floor(py)
    tx = (px - cx).astype(np.float32).astype(np.float64)
    ty = (py - cy).astype(np.float32).astype(np.float64)
    inside_x = (east >= west - 0.5) & (east <= west + columns // PER - 0.5)
    inside_y = (north <= top + 0.5) & (north >= top - rows // PER + 0.5)
    grid = (np.repeat(cy, count), np.tile(cx, count), np.repeat(ty, count), np.tile(tx, count))
    heights = _drawn(fine, cuts, grid[1].astype(np.int64), grid[0].astype(np.int64), grid[3], grid[2])
    inside = np.repeat(inside_y, count) & np.tile(inside_x, count)
    return np.where(inside, heights, 0.0).astype(np.float32)


def _drawn(fine, cuts, cx, cy, tx, ty, whole=None, origin=(0, 0)):
    rows, columns = fine.shape if whole is None else whole
    x0, x1, y0, y1 = (np.clip(v, 0, n - 1) - at for v, n, at in ((cx, columns, origin[0]), (cx + 1, columns, origin[0]), (cy, rows, origin[1]),
                                                                (cy + 1, rows, origin[1])))
    h00, h10, h01, h11 = (fine[y, x].astype(np.float64) for y, x in ((y0, x0), (y0, x1), (y1, x0), (y1, x1)))
    tri = _triangle(h00, h10, h01, h11, tx, ty, ((cx + cy) & 1) == 0, np.where)
    if cuts is not None:
        tri = land_codecs.split_heights(tri, (h00, h10, h01, h11), *(cuts[y, x].astype(np.int64) for y, x in ((y0, x0), (y0, x1), (y1, x0))), tx, ty)
    return np.asarray(tri, np.float64)


def _triangle(h00, h10, h01, h11, tx, ty, even, pick):
    return pick(even, pick(tx >= ty, h00 + tx * (h10 - h00) + ty * (h11 - h10), h00 + ty * (h01 - h00) + tx * (h11 - h01)),
                pick(tx + ty <= 1.0, h00 + tx * (h10 - h00) + ty * (h01 - h00), h11 + (1 - tx) * (h01 - h11) + (1 - ty) * (h10 - h11)))


def _pick(chosen, then, other):
    return then if chosen else other


def sampled_at(sampler, x, z):
    """GroundHeight.land_at_point() over a sampler of whole cells (Source.SAMPLER): the cells' heights bilinearly, a cell's own at
    its corner."""
    cell_x, cell_y = x / CELL, -z / CELL
    i0, j0 = math.floor(cell_x), math.floor(cell_y)
    fx, fy = cell_x - i0, cell_y - j0
    if fx < 0.0001 and fy < 0.0001:
        return float(sampler(i0, j0))
    if fx > 0.9999 and fy > 0.9999:
        return float(sampler(i0 + 1, j0 + 1))
    low = _lerp(float(sampler(i0, j0)), float(sampler(i0 + 1, j0)), fx)
    high = _lerp(float(sampler(i0, j0 + 1)), float(sampler(i0 + 1, j0 + 1)), fx)
    return _lerp(low, high, fy)


def _lerp(a, b, t):
    return a + (b - a) * t


def canyon_rim(across, bed, depth, crossing):
    if across is None:
        return bed + depth
    return np.maximum(across, bed + np.minimum(depth, grid.STEEP_MIN)) if crossing else across
