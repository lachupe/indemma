"""A dock's root (water_verdict.dock_decks()): where a dock's footprint (its plate rect, let down under the deck after the planes stage's
last face wander, bake/straight_faces.py wander_off()) meets higher land beyond a land side, the face stands on face_line's wandering line,
as every natural face does (the user's rule: nothing natural on a cell line). Before it the cut's edge was the rect's side: a whole cell
side on its cell line where the footprint fills its cell (105294's dock by 105295, --verify in the 2026-11-01c release)."""
from __future__ import annotations

import numpy as np

from bake.shared import land_mask
from bake.shared.common import f16_down, f16_up, is_deck
from bake.shared.grid import FINE, UNIT, east_units, north_units

SHARE = 0.6


def keep_mask(shape, box, plates):
    """The points a dock's root never lets down: every land plate's stand (bake/land/pits.py held_mask()) and the built cells."""
    from bake.water.cell_classes import cell_classes
    from bake.land import pits
    land_plates = {k: p for k, p in plates.items() if "water" not in p and p.get("class") != "water" and not is_deck(p)}
    keep = pits.held_mask(shape, box, land_plates, (), None, FINE)
    built, _water, _room = cell_classes(box, plates)
    keep |= np.repeat(np.repeat(built, FINE, axis=0), FINE, axis=1)[:shape[0], :shape[1]]
    return keep


def reach_points():
    """How many points past a dock's footprint wander() reads and lets down (and reads `bank` at)."""
    from bake.land import face_line
    return int(np.ceil(2.0 * SHARE * face_line.WANDER / UNIT)) + 1


def _sheet_box(final, model, w0, w1, u0, u1):
    from bake.water import water_verdict as V
    sub = np.full((w1 - w0, u1 - u0), np.nan, np.float32)
    for y0, x0, (a0, a1), (b0, b1), (ty, tx), (oy, ox) in V._tiles(final.shape):
        y1, x1 = y0 + ty, x0 + tx
        if y1 <= w0 or y0 >= w1 or x1 <= u0 or x0 >= u1:
            continue
        lab = final[a0:a1, b0:b1].astype(np.int64)
        if not (lab > 0).any():
            continue
        wet = lab > 0
        tile = V.tile_sheet(lab, model, None)
        py0, py1 = max(y0, w0), min(y1, w1)
        px0, px1 = max(x0, u0), min(x1, u1)
        sy0, sy1 = oy + py0 - y0, oy + py1 - y0
        sx0, sx1 = ox + px0 - x0, ox + px1 - x0
        sub[py0 - w0:py1 - w0, px0 - u0:px1 - u0] = np.where(wet[sy0:sy1, sx0:sx1], tile[sy0:sy1, sx0:sx1], np.nan)
    return sub


def bank_heights(final, doc, plates, box):
    """float32 grid: the height the bank rule (banks.wanted()) holds each dry point beside water at, NaN where none: a dock's root never lets the
    land down under it. Worked out only in the box holding each dock's footprint and reach_points() past it; the values wander() reads are the
    same either way, the rest stays NaN."""
    from bake.water import water_verdict as V
    from bake.water import banks
    out = np.full(final.shape, np.nan, np.float32)
    if not doc.get("reaches"):
        return out
    reach = reach_points()
    pad = int(np.floor(V.BANK_REACH / V.POINT_UNITS + 1e-6)) + 1
    model = None
    for d in doc.get("docks") or []:
        plate = plates.get(d["room"])
        if plate is None:
            continue
        j0, j1, i0, i1 = V._points_of(V._rect(plate), box, final.shape)
        if j0 >= j1 or i0 >= i1:
            continue
        r0, r1 = max(j0 - reach, 0), min(j1 + reach, final.shape[0])
        c0, c1 = max(i0 - reach, 0), min(i1 + reach, final.shape[1])
        w0, w1 = max(r0 - pad, 0), min(r1 + pad, final.shape[0])
        u0, u1 = max(c0 - pad, 0), min(c1 + pad, final.shape[1])
        if not (final[w0:w1, u0:u1] > 0).any():
            continue
        if model is None:
            model = V.SheetModel(doc)
        sub = _sheet_box(final, model, w0, w1, u0, u1)
        want = banks.wanted(sub)[0][r0 - w0:r1 - w0, c0 - u0:c1 - u0]
        out[r0:r1, c0:c1] = np.where(final[r0:r1, c0:c1] > 0, np.nan, want)
    return out


def wander(land, wet, box, j0, j1, i0, i1, top, keep, land_sides, bank=None):
    """The dry land beyond each land side of the footprint (rows j0..j1, columns i0..i1; `land_sides(wet, ...)` names them) lets down to the
    deck's top out to SHARE * WANDER plus the line's own offset there, never at a `keep` point, and never under `bank` (same shape as `land`,
    NaN where there is none: the height the bank rule, banks.py, raised the land beside water to; q2 of 2026-11-03: the root let 105294's bank
    from 5.3 down to the top 4.25, under the sheet beside it). `land` changed in place; returns the points let down."""
    from bake.land import face_line
    rows, columns = land.shape
    reach = reach_points()
    level = f16_down(np.float32(top))
    lower = {}
    for axis, reverse in land_sides(wet, j0, j1, i0, i1):
        letter = {(1, False): "w", (1, True): "e", (0, False): "n", (0, True): "s"}[(axis, reverse)]
        for k in range(reach):
            if axis == 1:
                col = i1 + k if reverse else i0 - 1 - k
                if not 0 <= col < columns:
                    continue
                js, cs = np.arange(j0, j1), np.full(j1 - j0, col)
            else:
                row = j1 + k if reverse else j0 - 1 - k
                if not 0 <= row < rows:
                    continue
                js, cs = np.full(i1 - i0, row), np.arange(i0, i1)
            xs, zs = east_units(box, cs), north_units(box, js)
            grow = SHARE * face_line.WANDER + face_line.toward(xs, zs, letter, SHARE)
            target = np.full(len(js), level, np.float32)
            if bank is not None:
                floor = bank[js, cs]
                target = np.where(np.isfinite(floor), f16_up(np.where(np.isfinite(floor), floor, 0.0)), target)
                target = np.maximum(target, level)
            hit = ((k + 0.5) * UNIT < grow) & ~wet[js, cs] & ~keep[js, cs] & (land[js, cs] > target)
            lower.update(zip(zip(js[hit].tolist(), cs[hit].tolist(), strict=True), target[hit].tolist(), strict=True))
    if lower:
        land_mask.write_points(land, *np.transpose(list(lower)), list(lower.values()), floor=list(lower.values()))
    return len(lower)
