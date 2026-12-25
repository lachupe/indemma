"""The beds under a real fall: the pool let down under its curtain's foot and the upper reach's bed at the lip (split out of water_verdict.py;
water_verdict.sheet_beds() calls them and re-exports the names)."""
from __future__ import annotations

import numpy as np

from bake.shared import land_mask
from bake.shared.common import f16_down
from bake.shared.grid import CELL_UNITS, UNIT, east_cells, north_cells
from bake.shared.noise import value_noise

PLUNGE_PER_DROP = 0.3
PLUNGE_MOST = 2.5
PLUNGE_LEAST = 0.4
PLUNGE_REACH = 6


def plunge_pools(h, final, doc, parted, count, origin=(0, 0)):
    """Lowers the bed (h, in place) under the foot of every real fall; returns the points lowered (`origin`: sheet_beds())."""
    levels = {r["id"]: r["level"] for r in doc["reaches"]}
    (rows, columns), (oy, ox) = final.shape, origin
    lowered = 0
    for st in doc["steps"]:
        u, l = int(st["upper"]), int(st["lower"])
        if min(u, l) * count + max(u, l) not in parted or not st.get("foot") or l not in levels:
            continue
        depth = min(max(PLUNGE_PER_DROP * float(st["drop"]), PLUNGE_LEAST), PLUNGE_MOST)
        foot = [(p[0] - ox, p[1] - oy) for p in st["foot"]]
        xs, ys = [p[0] for p in foot], [p[1] for p in foot]
        y0, y1 = max(min(ys) - PLUNGE_REACH, 0), min(max(ys) + PLUNGE_REACH + 1, rows)
        x0, x1 = max(min(xs) - PLUNGE_REACH, 0), min(max(xs) + PLUNGE_REACH + 1, columns)
        if y0 >= y1 or x0 >= x1:
            continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        d = np.full(yy.shape, np.inf, np.float32)
        for p in foot:
            d = np.minimum(d, np.hypot(xx - p[0], yy - p[1]).astype(np.float32))
        share = np.clip(1.0 - d / PLUNGE_REACH, 0.0, 1.0)
        want = (levels[l] - depth * (share * share * (3.0 - 2.0 * share))).astype(np.float32)
        land = h[y0:y1, x0:x1]
        cut = (final[y0:y1, x0:x1] == l) & (share > 0.0) & (land > want)
        lowered += int(cut.sum())
        mine = final[y0:y1, x0:x1] == l
        land_mask.write(h, f16_down(want), cut, win=(y0, y1, x0, x1), keep=~mine | cut, ceiling=np.where(mine, np.maximum(land, want), np.nan))
    return lowered


LIP_UNDER = 1.2
LIP_REACH = 5


def lip_beds(h, final, doc, parted, count, origin=(0, 0)):
    """Raises the bed (h, in place) of the upper reach by the lip of every real fall; returns the points raised (`origin`: sheet_beds())."""
    levels = {r["id"]: r["level"] for r in doc["reaches"]}
    (rows, columns), (oy, ox) = final.shape, origin
    raised = 0
    for st in doc["steps"]:
        u, l = int(st["upper"]), int(st["lower"])
        if min(u, l) * count + max(u, l) not in parted or not st.get("lip") or u not in levels:
            continue
        lip = [(p[0] - ox, p[1] - oy) for p in st["lip"]]
        xs, ys = [p[0] for p in lip], [p[1] for p in lip]
        y0, y1 = max(min(ys) - LIP_REACH, 0), min(max(ys) + LIP_REACH + 1, rows)
        x0, x1 = max(min(xs) - LIP_REACH, 0), min(max(xs) + LIP_REACH + 1, columns)
        if y0 >= y1 or x0 >= x1:
            continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        d = np.full(yy.shape, np.inf, np.float32)
        for p in lip:
            d = np.minimum(d, np.hypot(xx - p[0], yy - p[1]).astype(np.float32))
        want = np.float32(levels[u] - LIP_UNDER)
        land = h[y0:y1, x0:x1]
        lift = (final[y0:y1, x0:x1] == u) & (d <= LIP_REACH) & (land < want)
        raised += int(lift.sum())
        mine = final[y0:y1, x0:x1] == u
        land_mask.write(h, np.full(land.shape, f16_down(want), np.float32), lift, win=(y0, y1, x0, x1), keep=~mine | lift)
    return raised


UNDER_SLOPE = 0.4
UNDER_WANDER_LEAST = 1.0
UNDER_WANDER = 8.0
UNDER_WANDER_POINTS = 3.5
UNDER_SHORE = 0.34


def under_water_reach(lift):
    """How far (fine points) past its rect a room under the water `lift` under it can shape the bed (under_water_bed())."""
    return int(np.ceil((UNDER_WANDER_LEAST + UNDER_WANDER + abs(float(lift)) / UNDER_SLOPE) / UNIT))


def shore_distance(shore, reach):
    """Each point's distance (units) to the nearest point of `shore` (a mask), (reach + 1) points' where none is within `reach`."""
    rows, columns = shore.shape
    padded = np.pad(shore, reach)
    out = np.full(shore.shape, (reach + 1) * UNIT, np.float32)
    for dy in range(-reach, reach + 1):
        for dx in range(-reach, reach + 1):
            r = np.hypot(dx, dy)
            if r <= reach:
                out = np.where(padded[reach + dy:reach + dy + rows, reach + dx:reach + dx + columns], np.minimum(out, r * UNIT), out)
    return out


def under_water_bed(land, C, wet, I, J, lev, stats, waded=None):
    """`land` let down to the bed under the rooms under the water (C.under_water, bake/land/fine.py under_water_of(): 110719 Sunken Wreck on
    110683 Shallow Gulf): on the water's points inside each one's rect no higher than its stand, the water's level `lev` and its lift
    (water_bake.water_reaches(), after the wading), and outside it no higher than that rising UNDER_SLOPE a unit from a flat bed's edge
    UNDER_WANDER_LEAST to UNDER_WANDER_LEAST + UNDER_WANDER units past the rect, wandering: no pit cut on the cell's lines (FIX.1376).
    Outside the rect it is also no lower than a shore's bed, UNDER_SHORE deep by the nearest dry or waded point and falling UNDER_SLOPE a
    unit from there; the ground of waded rooms (`waded`, a mask) is left as it is.
    I, J: the points' global columns and rows. Counts the points lowered into stats["under_water_bed"]."""
    under = list((getattr(C, "under_water", None) or {}).values())
    if not under:
        return land.astype(np.float32)
    x, y = east_cells(C.box, I), north_cells(C.box, J)
    edge = UNDER_WANDER_LEAST + UNDER_WANDER * value_noise(I / UNDER_WANDER_POINTS + 31.7, J / UNDER_WANDER_POINTS + 8.9)
    waded = np.zeros(wet.shape, bool) if waded is None else waded
    reach = max(int(np.ceil(abs(float(u["lift"])) / UNDER_SLOPE / UNIT)) for u in under) + 1
    shore = lev - (UNDER_SHORE + UNDER_SLOPE * np.maximum(shore_distance(~wet | waded, reach) - UNIT, 0.0))
    bed = np.full(wet.shape, np.inf, np.float32)
    for u in under:
        west, south, width, height = u["rect"][:4]
        d = np.hypot(np.maximum(np.maximum(west - x, x - west - width), 0.0),
                     np.maximum(np.maximum(south - y, y - south - height), 0.0)) * CELL_UNITS
        want = lev + float(u["lift"]) + UNDER_SLOPE * np.maximum(d - edge, 0.0)
        want = f16_down(np.where(d > 0.0, np.maximum(want, shore), want))
        bed = np.where(wet & ~waded, np.minimum(bed, want), bed).astype(np.float32)
    stats["under_water_bed"] += int((bed < land).sum())
    return np.minimum(land, bed).astype(np.float32)
