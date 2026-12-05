"""The beds under a real fall: the pool let down under its curtain's foot and the upper reach's bed at the lip (split out of water_verdict.py;
water_verdict.sheet_beds() calls them and re-exports the names)."""
from __future__ import annotations

import numpy as np

from bake import land_mask
from bake.common import f16_down

## The pool let down under a real fall (the waterfall rework, MAPEDIT.108, proposal item 5 the user accepted: "the pool let down under
## the fall, with a foam ring"): round the middle of each curtain's foot (the steps sheet_beds() parts), within PLUNGE_REACH points, the
## lower reach's bed at least PLUNGE_PER_DROP of the drop under its level (PLUNGE_MOST at the most), easing back to the bed as it was at
## the pool's rim. Only lowers, only the lower reach's own points: the banks and the other reaches are not touched.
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
        # distance to the foot's points (the pool follows the curtain's foot, not a circle round its middle), as a share of the reach
        d = np.full(yy.shape, np.inf, np.float32)
        for p in foot:
            d = np.minimum(d, np.hypot(xx - p[0], yy - p[1]).astype(np.float32))
        share = np.clip(1.0 - d / PLUNGE_REACH, 0.0, 1.0)
        want = (levels[l] - depth * (share * share * (3.0 - 2.0 * share))).astype(np.float32)
        land = h[y0:y1, x0:x1]
        cut = (final[y0:y1, x0:x1] == l) & (share > 0.0) & (land > want)
        lowered += int(cut.sum())
        # (the rule's points hold: only the reach's other points may settle, never over the pool: bake/land_mask.py)
        mine = final[y0:y1, x0:x1] == l
        land_mask.write(h, f16_down(want), cut, win=(y0, y1, x0, x1), keep=~mine | cut, ceiling=np.where(mine, np.maximum(land, want), np.nan))
    return lowered


## The lip of a real fall (the steps sheet_beds() parts): within LIP_REACH points of its lip the upper reach's own bed stands at most
## LIP_UNDER under its level. Its sheet is flat now (the curtain parts it from the reach below), but the bed kept the ramp the planes
## stage carved for the one sloping sheet the two reaches had been: at 8196's fall from 8197 (10.3) the bed stood 6.5 under the sheet at
## the lip, rising over 4 points, and the flat sheet hung over it as a slab (the trial landing of 2026-10-26). Only raises, only the
## upper reach's own points.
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


def under_water_bed(land, C, wet, raster, lev, stats):
    """`land` let down to the bed under the rooms under the water (C.under_water, bake/fine.py under_water_of(): 110719 Sunken Wreck on
    110683 Shallow Gulf): on the water's points inside each one's rect (`raster`(rects) > 0) no higher than its stand, the water's level `lev`
    and its lift (water_bake.water_reaches(), after the wading). Counts the points into stats["under_water_bed"]."""
    bed = np.full(wet.shape, np.inf, np.float32)
    for u in (getattr(C, "under_water", None) or {}).values():
        inside = wet & (raster([tuple(u["rect"])]) > 0)
        bed = np.where(inside, np.minimum(bed, f16_down(lev + float(u["lift"]))), bed).astype(np.float32)
    stats["under_water_bed"] += int(np.isfinite(bed).sum())
    return np.minimum(land, bed).astype(np.float32)
