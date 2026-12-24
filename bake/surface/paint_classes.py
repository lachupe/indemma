import math
import time

import numpy as np

from bake.rooms import trail_rooms
from bake.shared.grid import FINE
from bake.shared.noise import value_noise
from bake.shared.surface_math import blur
from bake.shared.surface_recipe import MARSH_WORDS

PAINT_CLASS_TEXELS = 2
PAINT_MARGIN = 2


def paint_area(C):
    """The paint's window in the box's fine points (j0, j1, i0, i1), from the owned cells' bounding box and PAINT_MARGIN; None with nothing owned."""
    owned = C.owned
    ys, xs = np.nonzero(owned)
    if not len(xs):
        return None
    cx0, cx1 = max(int(xs.min()) - PAINT_MARGIN, 0), min(int(xs.max()) + PAINT_MARGIN + 1, owned.shape[1])
    cy0, cy1 = max(int(ys.min()) - PAINT_MARGIN, 0), min(int(ys.max()) + PAINT_MARGIN + 1, owned.shape[0])
    return cy0 * FINE, cy1 * FINE, cx0 * FINE, cx1 * FINE


def wet_room(r):
    return r is not None and not r.get("dry_ground") and (r["terrain"] == "SHALLOW" or bool(MARSH_WORDS.search(r.get("name", ""))))


def paint_classes_cells(C):
    """The rooms' terrains per cell of the box (rows north to south) as weights (forest, marsh, stony, brush) and which cells have a room; the cells
    with no room take their neighbours' over up to 3 cells (else none: grass)."""
    rows, cols = C.box["north"] - C.box["south"] + 1, C.box["east"] - C.box["west"] + 1
    val = np.zeros((rows, cols, 4), np.float32)
    known = np.zeros((rows, cols), bool)
    for r in sorted(C.rooms.values(), key=lambda r: (r["w"] * r["h"], int(r["id"])), reverse=True):
        w, s, ww, hh = r["rect"]
        t = r["terrain"]
        v = (1.0 if t == "FOREST" else 0.0, 1.0 if wet_room(r) else 0.0,
             1.0 if (r["cls"] == "rock" or t == "MOUNTAINS") else trail_rooms.hills_stony(r) if t == "HILLS" else 0.0, 1.0 if t == "BRUSH" else 0.0)
        xs = range(int(math.floor(w + 0.5 + 1e-9)), int(math.ceil(w + ww - 0.5 - 1e-9)) + 1)
        ys = range(int(math.floor(s + 0.5 + 1e-9)), int(math.ceil(s + hh - 0.5 - 1e-9)) + 1)
        for x in xs:
            for y in ys:
                cx, cy = x - C.box["west"], C.box["north"] - y
                if 0 <= cx < cols and 0 <= cy < rows:
                    val[cy, cx] = v
                    known[cy, cx] = True
    for _ in range(3):
        p = np.pad(val, ((1, 1), (1, 1), (0, 0)))
        pk = np.pad(known, 1).astype(np.float32)
        num = sum(p[1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols] * pk[1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols, None] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
        den = sum(pk[1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
        new = (~known) & (den > 0)
        val = np.where(new[..., None], num / np.maximum(den, 1)[..., None], val)
        known = known | new
    return val, known


def paint_classes(C, area):
    """paint_classes.bin over the paint's area: the cells' weights read at a point warped by the lattice noise (+-6 units), at 4 units a sample, a
    blur of about a cell, then the mean of 2 x 2 samples (8 units, PAINT_CLASS_TEXELS a cell). uint8 rows x columns x 4."""
    j0, j1, i0, i1 = area
    cells, _ = paint_classes_cells(C)
    sub = 2
    per = PAINT_CLASS_TEXELS * sub
    rows = (j1 - j0) // FINE * per
    cols = (i1 - i0) // FINE * per
    cy0, cx0 = j0 // FINE, i0 // FINE
    J, I = np.meshgrid(np.arange(rows), np.arange(cols), indexing="ij")
    gx = cx0 + (I + 0.5) / per
    gy = cy0 + (J + 0.5) / per
    ux, uy = gx * 16.0, gy * 16.0
    wx = (value_noise(ux / 23.0 + 5.3, uy / 23.0 + 2.9) - 0.5) * 2.0 * 6.0 + (value_noise(ux / 9.0 + 1.7, uy / 9.0 + 8.1) - 0.5) * 2.0 * 2.0
    wy = (value_noise(ux / 23.0 + 9.7, uy / 23.0 + 4.4) - 0.5) * 2.0 * 6.0 + (value_noise(ux / 9.0 + 6.2, uy / 9.0 + 0.3) - 0.5) * 2.0 * 2.0
    sx = np.clip(np.floor(gx + wx / 16.0).astype(np.int64), 0, cells.shape[1] - 1)
    sy = np.clip(np.floor(gy + wy / 16.0).astype(np.int64), 0, cells.shape[0] - 1)
    out = np.zeros((rows // sub, cols // sub, 4), np.uint8)
    for c in range(4):
        v = cells[sy, sx, c].astype(np.float64)
        v = blur(v, 1, passes=3)
        v = v.reshape(rows // sub, sub, cols // sub, sub).mean(axis=(1, 3))
        out[..., c] = np.clip(np.round(v * 255.0), 0, 255).astype(np.uint8)
    return out


def paint_cells(C, area):
    """The paint's window as cells [west, south, east, north] (inclusive), from paint_area()'s points."""
    j0, j1, i0, i1 = area
    return [C.box["west"] + i0 // FINE, C.box["north"] - (j1 // FINE - 1), C.box["west"] + i1 // FINE - 1, C.box["north"] - j0 // FINE]


def paint_classes_layer(C):
    """paint_classes.bin's array alone (uint8 rows x columns x 4) over paint_area(), with the window's cells: what the surface makes. The planes
    stage reads and changes the classes, so they are written before it; paint.bin and paint_ways.bin, which stand on the plates the planes stage
    moves, are made after it (paint_layers(), bake/paint_stage.py; BAKE.3 step 2b). None with nothing owned."""
    t = time.time()
    area = paint_area(C)
    if area is None:
        return None
    classes = paint_classes(C, area)
    return {"classes": classes, "area": area, "cells": paint_cells(C, area), "seconds": round(time.time() - t, 1)}
