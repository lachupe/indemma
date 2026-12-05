"""The bank rule (water track S5, the user's general rule), on the final land: land within BANK_REACH of water is never under the water's surface
beside it. settle() raises the dry land there, once, as the last change to the land before the decks (planes_faces_stage.join_tiles()):

  want   W(p) + rise(d): W the lowest sheet of the water within BANK_REACH of the point (so the land beside a fall's foot is measured against the
         lower pool, never the upper lip), d the distance to that water, rise from BANK_RISE_NEAR at the waterline to BANK_RISE_FAR at the reach;
  cone   the raise falls to the land beyond it at BANK_SLOPE (45 degrees; BEND_SLOPE, 56, on the outside of a bend), never a dike with a face;
         beside a hand course's water (`gentle`) at valleys.SLOPE, the gentle bank of a river where no room is (FIX.372);
  never  lowers, never writes a wet point, a plate's stand or flat core, a deck's footprint (the plates are final: water track 4b; the decks have
         their own rule) nor a door's threshold. A point that wants more than DROP_MOST over the land is a ledge (a stream on a cliff): the water
         stands on it and the land falls away beyond, no wall is built; reported, not mended.

The rule's census is water_verdict.bank_faults(); this module is what makes it hold. Rules, not numbers: the thresholds are water_verdict's."""
from __future__ import annotations

import math

import numpy as np

from bake import valleys, water_verdict as V
from bake.common import f16_up
from bake.grid import FINE

MARGIN = 12          # points about a band: the reach, the cone and the bend disc


def _disc(radius):
    """[(dy, dx, distance in units)] the offsets within `radius` points, nearest first."""
    out = [(dy, dx, math.hypot(dy, dx) * V.POINT_UNITS) for dy in range(-radius, radius + 1) for dx in range(-radius, radius + 1)
           if 0 < dy * dy + dx * dx <= radius * radius]
    return sorted(out, key=lambda t: t[2])


def lowest_beside(sheet, radius):
    """(lowest sheet, its distance in units) within `radius` points of every point of a window of the sheet (NaN dry): inf where there is none.
    The nearest water of that height counts (offsets run nearest first, a lower sheet farther away wins).

    Worked per run of columns within `radius` of a wet column (bake-speed 4c): a point off every run has no water within the radius (inf, as the
    whole pass leaves it), and all the water within the radius of a run's point lies in that run, so each run alone gives the same values."""
    water = np.where(np.isnan(sheet), np.inf, sheet).astype(np.float32)
    low = np.full(water.shape, np.inf, np.float32)
    near = np.full(water.shape, np.inf, np.float32)
    cols = water.shape[1]
    wet = np.isfinite(water).any(axis=0)
    if not wet.any():
        return low, near
    reach = np.zeros(cols + 1, np.int32)        # a wet column's span of `radius` either side, as a running count
    for c in np.flatnonzero(wet):
        reach[max(c - radius, 0)] += 1
        reach[min(c + radius + 1, cols)] -= 1
    inside = np.cumsum(reach[:cols]) > 0
    edges = np.flatnonzero(np.diff(np.concatenate(([0], inside.astype(np.int8), [0]))))
    for a, b in zip(edges[0::2], edges[1::2]):
        low[:, a:b], near[:, a:b] = _lowest_run(water[:, a:b], radius)
    return low, near


def _lowest_run(water, radius):
    """lowest_beside() over one window of `water` (inf dry)."""
    low = np.full(water.shape, np.inf, np.float32)
    near = np.full(water.shape, np.inf, np.float32)
    rows, cols = water.shape
    for dy, dx, dist in _disc(radius):
        # in place on the part of the window whose offset point lies in it (bake-speed 4c): off the window the shifted value is inf, which
        # never takes (inf < x - 1e-3 is false), so the rest is left as the whole-window pass left it; the same values, no copies a step
        y0, y1, x0, x1 = max(-dy, 0), rows - max(dy, 0), max(-dx, 0), cols - max(dx, 0)
        if y1 <= y0 or x1 <= x0:
            continue
        v = water[y0 + dy:y1 + dy, x0 + dx:x1 + dx]
        here = low[y0:y1, x0:x1]
        take = v < here - 1e-3
        np.copyto(here, v, where=take)
        np.copyto(near[y0:y1, x0:x1], np.float32(dist), where=take)
    return low, near


def wanted(sheet, radius=None):
    """(want, low, near) over a window of the sheet: the height a dry point beside water must stand at (inf-less: NaN where no water is within the
    reach), with the lowest sheet and the distance to it."""
    radius = int(math.floor(V.BANK_REACH / V.POINT_UNITS + 1e-6)) if radius is None else radius
    low, near = lowest_beside(sheet, radius)
    rise = V.BANK_RISE_NEAR + (V.BANK_RISE_FAR - V.BANK_RISE_NEAR) * np.minimum(near / V.BANK_REACH, 1.0)
    want = np.where(np.isfinite(low), low + rise, np.nan)
    # the shore ring (R2): a point 8-adjacent to water stands over the lowest sheet beside it, whatever lower water lies farther within the reach
    ring = V._window_min(np.where(np.isnan(sheet), np.inf, sheet).astype(np.float32), 1)
    want = np.where(np.isfinite(ring), np.fmax(want, ring + V.BANK_RISE_NEAR), want)
    return want.astype(np.float32), low, near


def outside_bend(wet):
    """Bool: the points with less than BEND_SHARE of the disc BEND_REACH points about them water (the water curves away: the outside of a bend)."""
    total = np.zeros(wet.shape, np.float32)
    count = 0
    for dy, dx, _d in _disc(V.BEND_REACH) + [(0, 0, 0.0)]:
        total += V._shifted(wet.astype(np.float32), dy, dx, 0.0)
        count += 1
    return total / count < V.BEND_SHARE


def cone(target, slope, land, free, base=None):
    """The raise surface: `target` (-inf where no source) falling at `slope` (per source) a unit away, over the `free` points only, and only where
    it stands over `land` by at most DROP_MOST (a skirt over a cliff's foot is no bank). Returns (surface, converged)."""
    v = target.copy()
    s = slope.copy()
    straight, diagonal = V.POINT_UNITS, V.POINT_UNITS * math.sqrt(2.0)
    for _ in range(64):
        before = v.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if not (dy or dx):
                    continue
                step = diagonal if dy and dx else straight
                nv = V._shifted(v, dy, dx, -np.inf)
                ns = V._shifted(s, dy, dx, 0.0)
                cand = nv - ns * step
                take = free & (cand > v) & (cand > land) & (~V.over_drop(cand - V.BANK_RISE_FAR, land if base is None else base))
                v = np.where(take, cand, v)
                s = np.where(take, ns, s)
        if np.array_equal(before, v):
            return v, True
    return v, False


def door_mask(shape, box, doors, rooms_doc):
    """Bool: the rects of the doors' thresholds (bake/doors.py), where the land is held at the room's floor."""
    from bake import doors as doors_
    mask = np.zeros(shape, bool)
    for _d, _floor, (j0, j1, i0, i1), wgt in doors_.thresholds(shape, box, list(doors), rooms_doc):
        if np.any(wgt > 0):
            mask[j0:j1, i0:i1] = True
    return mask


def open_side_mask(shape, box, plates, sides):
    """Bool: the aprons of the open-water sides (bake/open_sides.py): the water runs out over them, no bank is raised there (the bake's verify
    holds no land over the room's water along the side)."""
    from bake import open_sides
    mask = np.zeros(shape, bool)
    for entry in sides:
        plate = plates.get(str(entry["room"]))
        if plate is None or entry["side"] not in open_sides.SIDES or "water" not in plate:
            continue
        rect, sea = open_sides.plate_rect(plate), open_sides.sea_plate(plate)
        i0, j0, i1, j1 = open_sides.apron_box(rect, entry["side"], box, FINE, sea)
        i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1, shape[1]), min(j1, shape[0])
        if i0 >= i1 or j0 >= j1:
            continue
        J, I = np.meshgrid(np.arange(j0, j1), np.arange(i0, i1), indexing="ij")
        mask[j0:j1, i0:i1] |= open_sides.apron(I, J, rect, entry["side"], box, FINE, sea)
    return mask


def near_water(wet, reach=None):
    """Bool: the points within `reach` units (default BANK_REACH) of water, a square window of the reach's points about each wet point."""
    near = np.asarray(wet, bool).copy()
    for _ in range(int(np.floor((V.BANK_REACH if reach is None else reach) / V.POINT_UNITS + 1e-6))):
        grown = near.copy()
        grown[1:] |= near[:-1]
        grown[:-1] |= near[1:]
        grown[:, 1:] |= near[:, :-1]
        grown[:, :-1] |= near[:, 1:]
        near = grown
    return near


def core_hold(shape, cores, wet):
    """Bool: the points of the rooms' flat `cores` ([i0, i1, j0, j1]) the bank pass leaves: a core off the water's reach is held whole; within it
    only the core's inner points (the core without its outer ring of points: where the room's floor is read) stay, so the core's rim beside water
    yields to the bank rule as a plate's stand does (q2 of 2026-11-03: 707's cabin core stood 1.6 under its pond, 112 R1 points)."""
    whole = np.zeros(shape, bool)
    inner = np.zeros(shape, bool)
    for i0, i1, j0, j1 in cores:
        whole[max(j0, 0):j1, max(i0, 0):i1] = True
        inner[max(j0 + 1, 0):max(j1 - 1, 0), max(i0 + 1, 0):max(i1 - 1, 0)] = True
    return (whole & ~near_water(wet)) | inner


def stand_hold(shape, box, plates, cores, wet, per_cell):
    """The bank pass's hold on the plates (BAKE.5 P3): the stands of `plates` (pits.held_mask() over their rims) stay as they are off the water's
    reach only; within it the bank rule wins, so the land a plate's true rim holds beside water is not left under the sheet (q of 2026-11-03:
    110719's rim, 8.6 units on its diagonals, held 4 points of -0.41 beside a river at 0.0 that the old stub radius 5 never reached). The plates'
    middles (they read their floors, R9) stay held wherever they are; the flat `cores` likewise, but for their outer ring of points within the
    reach (core_hold())."""
    from bake import pits
    middles = {k: {"c": p["c"], "rim": [2.0]} for k, p in plates.items()}
    return (pits.held_mask(shape, box, plates, (), None, per_cell) & ~near_water(wet)) | pits.held_mask(shape, box, middles, (), None, per_cell) | core_hold(shape, cores, wet)


def settle(land, final, sheet, held, passes=3, gentle=(), away=None, pieces=None):
    """_pass() until nothing is left to raise (the cone's rounding leaves a few points after one): the sums of the passes' reports. `gentle`:
    the reach ids whose water's raise falls at valleys.SLOPE (the hand courses), over the `away` points only (bool; None: everywhere).
    `pieces`: bake/join_pieces.Patches (FEAT.517 R2 A): each band of a pass an object, read back where all it reads is byte-equal."""
    total = None
    base = land.copy()          # (what the drop is measured against: a second pass must not build a wall a step at a time)
    soft = np.zeros(int(final.max()) + 1, bool)
    soft[[k for k in gentle if k < len(soft)]] = True
    for k in range(passes):
        got = _pass(land, final, sheet, held, base, soft, away, pieces, k)
        if total is None:
            total = got
        else:
            total["raised"] += got["raised"]
            total["most"] = max(total["most"], got["most"])
            for key, (n, most) in got["cells"].items():
                row = total["cells"].setdefault(key, [0, 0.0])
                row[0] += n
                row[1] = max(row[1], most)
            total["held"], total["ledge"] = got["held"], got["ledge"]
        if not got["raised"]:
            break
    return total


def _pass(land, final, sheet, held, base, soft, away=None, pieces=None, k=0):
    """Raises `land` (float16, rows north to south; changed in place) so no dry point within the reach stands under `want`, off the `held` points
    (bool: plates' stands and cores, decks, doors) and the water. `sheet`: water_verdict.sheet_grid(). Returns {"raised": points, "most": the
    highest raise, "ledge": dry points within the reach that stand more than DROP_MOST under their want (left), "held": points under their
    want that `held` kept, "cells": {(row // FINE, column // FINE): [points, most]} where the land was raised}. Band by band (V.BAND rows,
    MARGIN more read each side): a band reads only its window and writes only its rows, so each is an object of `pieces` (settle())."""
    rows = land.shape[0]
    raised = ledge = kept = 0
    most = 0.0
    cells = {}
    for r0 in range(0, rows, V.BAND):
        r1 = min(r0 + V.BAND, rows)
        w0, w1 = max(r0 - MARGIN, 0), min(r1 + MARGIN, rows)
        if not (final[w0:w1] > 0).any():
            continue
        dig = None
        got = None
        if pieces is not None:
            from bake.join_pieces import digest
            dig = digest(r0, r1, w0, w1, land[w0:w1], final[w0:w1], sheet[w0:w1], held[w0:w1], base[w0:w1], soft,
                         None if away is None else away[w0:w1])
            got = pieces.get("%d/%d" % (k, r0), dig)
        if got is None:
            got = _band(land, final, sheet, held, base, soft, away, r0, r1, w0, w1)
            if pieces is not None:
                pieces.put("%d/%d" % (k, r0), dig, got)
        b_kept, b_ledge, flat, values, b_cells = got
        kept += b_kept
        ledge += b_ledge
        if not len(flat):
            continue
        block = land[r0:r1]
        block[np.unravel_index(flat, block.shape)] = values
        raised += len(flat)
        for key, n, d in b_cells:
            c = cells.setdefault(key, [0, 0.0])
            c[0] += n
            c[1] = max(c[1], d)
        most = max(most, max(d for _k, _n, d in b_cells))
    return {"raised": raised, "most": round(most, 3), "ledge": ledge, "held": kept, "cells": cells}


def _band(land, final, sheet, held, base, soft, away, r0, r1, w0, w1):
    """One band of _pass() on its window: (points held, points on a ledge, the raised points as flat indices into land[r0:r1], their new
    values in land's dtype, [((cell row, cell column), points, most)] in the order the points come). Reads land only, never writes."""
    lab = final[w0:w1]
    wet = lab > 0
    want, low, _near = wanted(sheet[w0:w1])
    ring = V._window_min(np.where(np.isnan(sheet[w0:w1]), np.inf, sheet[w0:w1]).astype(np.float32), 1)
    level = np.where(np.isfinite(ring), np.fmax(low, ring), low)       # (the sheet the point stands under: V.over_drop() measures it)
    h = land[w0:w1].astype(np.float32)
    h0 = base[w0:w1].astype(np.float32)
    short = np.isfinite(want) & ~wet & (h < want - V.short_of(np.where(np.isfinite(want), want, 0.0), h))
    own = np.zeros(short.shape, bool)
    own[r0 - w0:r1 - w0] = True
    bad = short & own
    kept = int((bad & held[w0:w1]).sum())
    ledge = int((bad & ~held[w0:w1] & V.over_drop(level, h0)).sum())
    nothing = (kept, ledge, np.zeros(0, np.int64), np.zeros(0, land.dtype), [])
    source = short & ~held[w0:w1] & ~V.over_drop(level, h0)
    if not source.any():
        return nothing
    slope = np.where(outside_bend(wet), V.BEND_SLOPE, V.BANK_SLOPE).astype(np.float32)
    if soft[lab].any():         # the point's lowest water a hand course's: its raise falls gently (valleys.SLOPE)
        low_soft = lowest_beside(np.where(soft[lab], sheet[w0:w1], np.nan), int(math.floor(V.BANK_REACH / V.POINT_UNITS + 1e-6)))[0]
        gentle_here = np.isfinite(low_soft) & (low_soft <= low + 1e-3) & (True if away is None else away[w0:w1])
        slope = np.where(gentle_here, np.float32(valleys.SLOPE), slope).astype(np.float32)
    target = np.where(source, want, -np.inf).astype(np.float32)
    surface, _done = cone(target, np.where(source, slope, 0.0).astype(np.float32), h, ~wet & ~held[w0:w1], h0)
    new = np.where(surface > h, f16_up(np.where(np.isfinite(surface), surface, 0.0)), h)
    change = (new > h) & own
    if not change.any():
        return nothing
    mine = change[r0 - w0:r1 - w0]
    flat = np.flatnonzero(mine)
    values = new[change].astype(land.dtype)
    cells = {}
    js, is_ = np.nonzero(change)
    for j, i, d in zip(js + w0, is_, (new - h)[js, is_]):
        c = cells.setdefault((int(j) // FINE, int(i) // FINE), [0, 0.0])
        c[0] += 1
        c[1] = max(c[1], float(d))
    return kept, ledge, flat, values, [(key, n, d) for key, (n, d) in cells.items()]
