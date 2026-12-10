"""A dock's root (water_verdict.dock_decks()): where a dock's footprint (its plate rect, let down under the deck after the planes stage's
last face wander, bake/straight_faces.py wander_off()) meets higher land beyond a land side, the face stands on face_line's wandering line,
as every natural face does (the user's rule: nothing natural on a cell line). Before it the cut's edge was the rect's side: a whole cell
side on its cell line where the footprint fills its cell (105294's dock by 105295, --verify in the 2026-11-01c release)."""
from __future__ import annotations

import numpy as np

from bake.shared.common import f16_down, f16_up, is_deck
from bake.shared.grid import FINE, UNIT, east_units, north_units

SHARE = 0.6                 # face_line.SHARES' second: the root's bays 0 to 2 * 0.6 * WANDER = 4.2 units out (two points)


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


def bank_heights(final, doc, plates, box):
    """float32 grid: the height the bank rule (banks.wanted()) holds each dry point beside water at, NaN where none: a dock's root never lets the
    land down under it. Worked out only in the bands holding a row wander() reads (each dock's footprint and reach_points() past it; bake-speed
    4c: the whole map's bands took 6-7 s for ~18 docks); a band's values are the same either way, the rest stays NaN."""
    from bake.water import water_verdict as V
    from bake.water import banks
    if not doc.get("reaches"):
        return np.full(final.shape, np.nan, np.float32)
    sheet = V.sheet_grid(final, doc)
    rows = np.zeros(sheet.shape[0], bool)
    reach = reach_points()
    for d in doc.get("docks") or []:
        plate = plates.get(d["room"])
        if plate is not None:
            j0, j1, i0, i1 = V._points_of(V._rect(plate), box, sheet.shape)
            if j0 < j1 and i0 < i1:
                rows[max(j0 - reach, 0):min(j1 + reach, sheet.shape[0])] = True
    out = np.full(sheet.shape, np.nan, np.float32)
    for r0, r1, w0, w1 in V._bands(sheet.shape[0], int(np.floor(V.BANK_REACH / V.POINT_UNITS + 1e-6)) + 1):
        if rows[r0:r1].any():
            out[r0:r1] = banks.wanted(sheet[w0:w1])[0][r0 - w0:r1 - w0]
    out[final > 0] = np.nan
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
    moved = 0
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
            land[js[hit], cs[hit]] = target[hit]
            moved += int(hit.sum())
    return moved
