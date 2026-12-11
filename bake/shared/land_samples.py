from __future__ import annotations

import math

import numpy as np

from bake.shared import land_codecs
from bake.shared.world_io import as_folder, read_raster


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


def sample(fine, box, east, north):
    rows, columns = fine.shape
    fx = (east - box["west"] + 0.5) * 8 - 0.5
    fy = (box["north"] + 0.5 - north) * 8 - 0.5
    i0, j0 = int(math.floor(fx)), int(math.floor(fy))
    tx, ty = fx - i0, fy - j0
    i0, j0 = min(max(i0, 0), columns - 2), min(max(j0, 0), rows - 2)
    b = fine[j0:j0 + 2, i0:i0 + 2].astype(np.float64)
    return float((b[0, 0] * (1 - tx) + b[0, 1] * tx) * (1 - ty) + (b[1, 0] * (1 - tx) + b[1, 1] * tx) * ty)


def load_cuts(world):
    """cuts.bin (world.json surface.cuts) as a (rows, columns) uint8 array, None where the bake wrote none."""
    world = as_folder(world)
    spec = world.load("world.json").get("surface", {}).get("cuts")
    if not spec or not world.exists(spec["file"]):
        return None
    return read_raster(world, spec)


def sample_drawn(fine, cuts, box, east, north):
    """The land as drawn at one point (GroundHeight.at(): the checkerboard triangles, a cut's own side); sample() is bilinear across a cut."""
    return float(sample_drawn_many(fine, cuts, box, np.array([east], np.float64), np.array([north], np.float64))[0])


def sample_drawn_many(fine, cuts, box, east, north):
    """sample_drawn() at arrays of points (the one owner of the drawn land)."""
    shape, east, north = np.shape(east), np.ravel(east).astype(np.float64), np.ravel(north).astype(np.float64)
    rows, columns = fine.shape
    fx = ((east - (box["west"] - 0.5)) * 8 - 0.5).astype(np.float32).astype(np.float64)
    fy = (((box["north"] + 0.5) - north) * 8 - 0.5).astype(np.float32).astype(np.float64)
    cx, cy = np.floor(fx).astype(np.int64), np.floor(fy).astype(np.int64)
    tx, ty = fx - cx, fy - cy
    x0, x1, y0, y1 = (np.clip(v, 0, n - 1) for v, n in ((cx, columns), (cx + 1, columns), (cy, rows), (cy + 1, rows)))
    h00, h10, h01, h11 = (fine[y, x].astype(np.float64) for y, x in ((y0, x0), (y0, x1), (y1, x0), (y1, x1)))
    even = ((cx + cy) & 1) == 0
    tri = np.where(even, np.where(tx >= ty, h00 + tx * (h10 - h00) + ty * (h11 - h10), h00 + ty * (h01 - h00) + tx * (h11 - h01)),
                   np.where(tx + ty <= 1.0, h00 + tx * (h10 - h00) + ty * (h01 - h00), h11 + (1 - tx) * (h01 - h11) + (1 - ty) * (h10 - h11)))
    if cuts is not None:
        tri = land_codecs.split_heights(tri, (h00, h10, h01, h11), *(cuts[y, x].astype(np.int64) for y, x in ((y0, x0), (y0, x1), (y1, x0))), tx, ty)
    return np.asarray(tri, np.float64).reshape(shape)
