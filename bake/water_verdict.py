"""The water's rules as code (water track S1, docs: the design's section 3): fault functions that say, of a baked world's final land, where
the water, its banks, its closed sides, its decks and its steps break a rule any correct map satisfies. A rule names no room and no map
number; a count of faults is a report (the census, verify's notes, the ratchet of tests/test_water_verdict_ratchet.py that may only go down).

    R1 bank_faults       no dry point within BANK_REACH of water stands under the lowest sheet of the water within that reach (a door's threshold is left: it opens onto water on purpose)
    R2 shore_faults      the land of every dry point beside water (the shore ring) is not under the water's sheet beside it
    R3 outline_faults    no run of STRAIGHT_RUN shore edges along a cell line, no square convex water corner on a cell corner
    R4 deck_faults       no dry point of a deck's footprint within DECK_CLEAR under its top (or over it by ABOVE_MOST), no earth under a dock below its water
    R5 level_faults      every room of water's floor equals its reach's level, and heights.json holds no `water` field
    R6 closed_faults     every closed side of a room of water has land CLOSED_BANK over it along CLOSED_SHARE of the side, a `C`, a `closed`
    R7 fall_faults       every step's `fall` is is_fall(step) and every fall (and inflow) has a `falls` entry
    R8 bed_faults        every wet point's bed is SHEET_BED under its sheet
    R9 plate_faults      every plate's floor reads at its centre on the shipped land (4b: the plates are final)
    R10 channel_faults   rooms of water side by side (not two marshes: pools) keep their water joined, through a channel CHANNEL_LEAST points across where both are as wide

The rules below take the sheet as the reach's level (water.json `levels` by reach id); the sheet itself is decided in this module (S2:
sheet_window(), sheet_beds(), mark_falls(), write()) and shipped as water_sheet.bin and water.json `fall` / `falls`; R2's shipped-height
form and R8's quad-tilt half read the file. R7's `falls` and R6's `closed` do not exist in the pack yet, so
their counts are the whole debt the later stages pay.

    python3 bake/water_verdict.py census <world folder>      per-rule counts and the worst places (a report, never a threshold)

Windows: the sweeps run in bands of BAND rows with a margin, so a 50-million-point grid stays in a few hundred megabytes."""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np

if __package__ in (None, ""):
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import exit_rule  # noqa: E402
from bake import water_model
from bake.side_plan import side_record
from bake.shared import land_codecs, solver, vocab  # noqa: E402
from bake.shared.common import UnionFind, f16_down, is_deck  # noqa: E402
from bake.shared.grid import FINE, STEP_MAX, UNIT, east_cells, north_cells  # noqa: E402

## ---- The thresholds. Each is one number here; the user's taste answers (design section 5) are one-line changes. ----
## How far from water the land may not stand under the water's surface (units; a point is POINT_UNITS across).
BANK_REACH = 8.0
## The clearance under a deck's top (units): the client's slab (land_codecs.DECK_THICKNESS, generated into LandCodecs for ObjectBridges) and a
## margin, so no land sits inside the slab or shows through its planks. The one constant: bake/bridges_under and the dock rule read it here.
DECK_MARGIN = 0.25
DECK_CLEAR = land_codecs.DECK_THICKNESS + DECK_MARGIN
## A deck has one walking surface (FIX.525) and one surface per point (B8, FIX.620): the land at a deck's walked end rests under the deck's UNDERSIDE (its
## top less DECK_THICKNESS) by END_CLEARANCE, more than the census gap (0.032) and the float16 step at any floor the map has, never 0.02 under the top
## where two faces (land and planks) sat within a step of each other and flickered. The one number for every deck end (_ramp()).
END_CLEARANCE = 0.05
WALK_CLEAR = land_codecs.DECK_THICKNESS + END_CLEARANCE
## How high a closed side's bank stands over the water (units), and the share of the side that holds it.
CLOSED_BANK = STEP_MAX
CLOSED_SHARE = 0.8
## Land more than this under the water beside it is a drop (a stream on a ledge over a valley): no bank is made over it, in the plane solve (closed
## sides) or in the bank pass (banks.py): the water stands on a ledge there and the land falls away beyond it, a face, not a dike.
DROP_MOST = 3.0


def over_drop(level, land):
    """Bool: `level` (the sheet a dry point must stand at: the lowest beside it within the reach, the shore ring's for a point beside water) stands
    more than DROP_MOST over `land`: a ledge. The ONE measure of "a drop": banks.py leaves such a point (no bank is raised over it) and counts()
    reports it apart, for R1 and R2 alike (the rise a bank adds is not part of it)."""
    return np.asarray(level, np.float32) - np.asarray(land, np.float32) > DROP_MOST
## The bank rule (banks.py): the land within BANK_REACH of water stands at the lowest sheet beside it plus a rise growing from BANK_RISE_NEAR at the
## waterline to BANK_RISE_FAR at the reach; the raise falls to the land beyond it at BANK_SLOPE (45 degrees, rise over run), BEND_SLOPE (56) on the
## outside of a bend (where less than BEND_SHARE of the disc BEND_REACH points about the bank is water: the water curves away from it).
BANK_RISE_NEAR = 0.04
BANK_RISE_FAR = 0.3
BANK_SLOPE = 1.0
BEND_SLOPE = 1.5
BEND_SHARE = 0.33
BEND_REACH = 6
## The rest of the rules' numbers.
POINT_UNITS = 16.0 / FINE        # world units across a point of the fine grid (cell 16 units, FINE points)
ABOVE_MOST = 1.0                 # land this far over a deck's top is still "through the planks" (bake/bridges_under.ABOVE_MOST)
DECK_END = 2.0                   # the ramp at a deck's walked ends and rim (units): the land meets it WALK_CLEAR under its top there (_ramp())
STRAIGHT_RUN = 6                 # shore edges in a line along a cell line that make a grid-shaped outline
CELL_LINE_TOL = 1                # points: an edge this near a cell line lies on it
SHEET_BED = 0.3                  # the bed lies at least this far under the sheet (water_bake.BED_LEAST)
LEVEL_TOL = 0.02                 # R5: a room's floor and its reach's level agree within this (or a float16 step)
BAND = 256                       # rows per window

RULES = ("R1", "R2", "R3", "R4", "R5", "R6", "R7", "R8", "R9", "R10")
SIDES = ("north", "east", "south", "west")


# ---- reading a world folder -------------------------------------------------------------------------------------------------------------

def reach_levels(doc):
    """float32 array by reach id (index 0 unused, nan): each reach's level from water.json."""
    reaches = doc.get("reaches") or []
    top = max([int(r["id"]) for r in reaches] + [0])
    out = np.full(top + 1, np.nan, np.float32)
    for r in reaches:
        out[int(r["id"])] = r["level"]
    return out


def step_of(values):
    """The float16 step at each of `values` (never zero)."""
    v = np.abs(np.asarray(values, np.float32)).astype(np.float16)
    return np.maximum(np.spacing(v).astype(np.float32), np.float32(1e-4))


## R1, R2: the land under the sheet by no more than this many float16 steps is not under it: the sheet is a float32 level, the land a float16 held at
## a plate's middle (the water rooms' plate middles, a2 of the bank census of 2026-11-03: deficits of 3 steps, 0.0007 at 0.28). One place: the
## verdict and the bank pass (banks.py) both read short_of().
FLOAT_STEPS = 4


def short_of(level, land):
    """The tolerance (float32, per point) under `level` that `land` may stand: FLOAT_STEPS float16 steps of the larger of the two."""
    return FLOAT_STEPS * np.maximum(step_of(level), step_of(land))


from bake.deck_plates import _points_of, _rect, deck_mask, decks_of  # noqa: E402,F401  (split out: the tile's doors read them without the verdict)


# ---- R1, R2, R8: banks and beds, in bands ---------------------------------------------------------------------------------------------

def _shift_min(a, dy, dx, fill):
    """min over a of a shifted by (dy, dx): out[j, i] = a[j + dy, i + dx], `fill` beyond the edges (a is a copy-free view)."""
    out = np.full(a.shape, fill, a.dtype)
    rows, cols = a.shape
    js, je = max(-dy, 0), rows - max(dy, 0)
    is_, ie = max(-dx, 0), cols - max(dx, 0)
    if js < je and is_ < ie:
        out[js:je, is_:ie] = a[js + dy:je + dy, is_ + dx:ie + dx]
    return out


def _window_min(sheet, radius):
    """The lowest sheet in the square window of `radius` points about every point (inf where none): separable, 2 * (2r) minimums."""
    low = sheet.copy()
    for dx in range(1, radius + 1):
        np.minimum(low, _shift_min(sheet, 0, dx, np.inf), out=low)
        np.minimum(low, _shift_min(sheet, 0, -dx, np.inf), out=low)
    wide = low.copy()
    for dy in range(1, radius + 1):
        np.minimum(wide, _shift_min(low, dy, 0, np.inf), out=wide)
        np.minimum(wide, _shift_min(low, -dy, 0, np.inf), out=wide)
    return wide


def _bands(rows, margin):
    for r0 in range(0, rows, BAND):
        r1 = min(r0 + BAND, rows)
        yield r0, r1, max(r0 - margin, 0), min(r1 + margin, rows)


def _sheet_band(labels, levels):
    """float32 sheet of a window: the level of the reach at wet points, inf at dry ones."""
    sheet = np.full(labels.shape, np.inf, np.float32)
    wet = labels > 0
    sheet[wet] = levels[labels[wet]]
    return sheet


def bank_faults(land, labels, levels, reach=BANK_REACH, exempt=None, sheet=None):
    """R1: [(row, column, deficit)] the dry points within `reach` units of water that stand under the lowest sheet of the water within that
    reach by more than a float16 step. `exempt` (bool, the grid's shape) points are left to another rule. `sheet` (sheet_grid(): the sheet as
    shipped, sloping down a flume) replaces the reach's level where given."""
    radius = int(np.floor(reach / POINT_UNITS + 1e-6))
    out = []
    for r0, r1, w0, w1 in _bands(land.shape[0], radius):
        lab = labels[w0:w1]
        if not (lab > 0).any():
            continue
        sheet_w = _sheet_band(lab, levels) if sheet is None else np.where(np.isnan(sheet[w0:w1]), np.inf, sheet[w0:w1]).astype(np.float32)
        low = _window_min(sheet_w, radius)
        h = land[w0:w1].astype(np.float32)
        near = np.isfinite(low) & (lab == 0)
        under = near & (h < low - short_of(np.where(near, low, 0.0), h))
        under[:r0 - w0] = False
        under[r1 - w0:] = False
        if exempt is not None:
            under &= ~exempt[w0:w1]
        js, is_ = np.nonzero(under)
        for j, i in zip(js, is_):
            # the disc of `radius` points about the point (the window above was the square): the lowest sheet in it
            lowest = np.inf
            for dy in range(-radius, radius + 1):
                y = j + dy
                if y < 0 or y >= sheet_w.shape[0]:
                    continue
                span = int(np.floor(np.sqrt(max(radius * radius - dy * dy, 0))))
                row = sheet_w[y, max(i - span, 0):i + span + 1]
                if row.size:
                    lowest = min(lowest, float(row.min()))
            if np.isfinite(lowest) and h[j, i] < lowest - float(short_of(lowest, h[j, i])):
                out.append((int(j + w0), int(i), float(lowest - h[j, i])))
    return out


def shore_faults(land, labels, levels, exempt=None, sheet=None):
    """R2: [(row, column, deficit)] the shore ring (the dry points 8-adjacent to water) whose land is under the lowest sheet beside it by more
    than a float16 step: the quad's corner over the land beside the water."""
    out = []
    for r0, r1, w0, w1 in _bands(land.shape[0], 1):
        lab = labels[w0:w1]
        if not (lab > 0).any():
            continue
        sheet_w = _sheet_band(lab, levels) if sheet is None else np.where(np.isnan(sheet[w0:w1]), np.inf, sheet[w0:w1]).astype(np.float32)
        low = _window_min(sheet_w, 1)
        h = land[w0:w1].astype(np.float32)
        ring = np.isfinite(low) & (lab == 0)
        under = ring & (h < low - short_of(np.where(ring, low, 0.0), h))
        under[:r0 - w0] = False
        under[r1 - w0:] = False
        if exempt is not None:
            under &= ~exempt[w0:w1]
        js, is_ = np.nonzero(under)
        out.extend((int(j + w0), int(i), float(low[j, i] - h[j, i])) for j, i in zip(js, is_))
    return out


def bed_faults(land, labels, levels, least=SHEET_BED):
    """R8 (the bed half): [(row, column, excess)] the wet points whose bed is not `least` under the sheet, by more than a float16 step."""
    out = []
    for r0, r1, w0, w1 in _bands(land.shape[0], 0):
        lab = labels[r0:r1]
        wet = lab > 0
        if not wet.any():
            continue
        sheet = np.where(wet, levels[np.where(wet, lab, 0)], 0.0).astype(np.float32)
        h = land[r0:r1].astype(np.float32)
        bad = wet & (h > sheet - least + np.maximum(step_of(sheet), step_of(h)))
        js, is_ = np.nonzero(bad)
        out.extend((int(j + r0), int(i), float(h[j, i] - (sheet[j, i] - least))) for j, i in zip(js, is_))
    return out


# ---- R3: outlines -------------------------------------------------------------------------------------------------------------------

def _on_line(x):
    """Whether the point-grid line coordinate(s) `x` lie within CELL_LINE_TOL of a cell line."""
    r = np.asarray(x) % FINE
    return (r <= CELL_LINE_TOL) | (r >= FINE - CELL_LINE_TOL)


def _runs_2d(flags, least):
    """[(row, start, length)] of the runs of True of at least `least` along each row of a 2-d bool array, row by row, in order."""
    if not flags.size or not flags.any():
        return []
    padded = np.zeros((flags.shape[0], flags.shape[1] + 2), bool)
    padded[:, 1:-1] = flags
    r, c = np.nonzero(padded[:, 1:] != padded[:, :-1])
    return [(int(k), int(a), int(b - a)) for k, a, b in zip(r[0::2], c[0::2], c[1::2]) if b - a >= least]


def outline_faults(wet, exempt=None, run=STRAIGHT_RUN):
    """R3: ({"runs": [(axis, line, start, length)], "corners": [(row, column)]}). A run is `run` or more water edges in a row on one
    grid line within CELL_LINE_TOL of a cell line ("v": an edge between columns line-1 and line, rows start..; "h": between rows).
    A corner is a wet point at a square convex corner (its two outer neighbours and the diagonal dry, the 3x3 block inward wet) whose
    outer corner lies on a cell corner. `exempt` (bool) points are not counted (a hand's quays and built waterfronts)."""
    rows, cols = wet.shape
    exempt = None if exempt is None else np.asarray(exempt, bool)
    # (bake-speed 4c: the lines on a cell line at once, the runs by one diff, the corners tested only where their outer corner can lie on a
    # cell corner; the same runs in the same order, the same corners)
    xs = np.flatnonzero(_on_line(np.arange(1, cols))) + 1
    edge = (wet[:, xs - 1] != wet[:, xs]).T
    if exempt is not None:
        edge &= ~(exempt[:, xs - 1] & exempt[:, xs]).T
    runs = [("v", int(xs[k]), s, n) for k, s, n in _runs_2d(edge, run)]
    ys = np.flatnonzero(_on_line(np.arange(1, rows))) + 1
    edge = wet[ys - 1] != wet[ys]
    if exempt is not None:
        edge &= ~(exempt[ys - 1] & exempt[ys])
    runs += [("h", int(ys[k]), s, n) for k, s, n in _runs_2d(edge, run)]
    corners = []
    for flip_j in (False, True):
        for flip_i in (False, True):
            # the corner point p (unflipped, inward sj, si): wet with the 3x3 block inward of it, its outward neighbours and diagonal dry, its
            # outer corner (line coordinates jj + flip_j, ii + flip_i) on a cell corner
            sj, si = (-1 if flip_j else 1), (-1 if flip_i else 1)
            J = np.arange(2, rows - 1) if flip_j else np.arange(1, rows - 2)
            I = np.arange(2, cols - 1) if flip_i else np.arange(1, cols - 2)
            J, I = J[_on_line(J + flip_j)], I[_on_line(I + flip_i)]
            if not len(J) or not len(I):
                continue
            a_, b_ = np.nonzero(wet[np.ix_(J, I)] & ~wet[np.ix_(J - sj, I)] & ~wet[np.ix_(J, I - si)])
            j, i = J[a_], I[b_]                         # (the few shore points left: the rest of the test on them alone)
            p = ~wet[j - sj, i - si]
            for dj in range(3):
                for di in range(3):
                    p &= wet[j + sj * dj, i + si * di]
            if exempt is not None:
                p &= ~exempt[j, i]
            corners += [(int(y), int(x)) for y, x in zip(j[p], i[p])]
    return {"runs": runs, "corners": sorted(set(corners))}


# ---- R4: decks -----------------------------------------------------------------------------------------------------------------------

def _under_top(top, clear):
    """top - clear as a float16 never over it."""
    want = float(top) - clear
    v = np.float16(want)
    while float(v) > want:
        v = np.nextafter(v, np.float16(-np.inf))
    return float(v)


def deck_faults(land, wet, box, plates, clear=DECK_CLEAR, dock_levels=None):
    """R4: {"clear": {deck id: points}, "dry": {dock id: points}}. clear: the dry points of each deck's footprint (bridge and dock) standing
    over `top - clear`, up to top + ABOVE_MOST; the walked ends and rim of a bridge (the ramp, DECK_END units in) are left out. dry: the dry points
    of a dock's footprint whose land is under the dock's water (`dock_levels`, {room: level}): earth under a dock with water beside it, which
    should be water (the user at 709) and is not caught by the clearance, the earth being far under the planks."""
    out = {"clear": {}, "dry": {}}
    for pid, kind, top, p in decks_of(plates):
        j0, j1, i0, i1 = _points_of(_rect(p), box, land.shape)
        if j0 >= j1 or i0 >= i1:
            continue
        h = land[j0:j1, i0:i1].astype(np.float64)
        dry = ~wet[j0:j1, i0:i1]
        under = _under_top(top, clear)
        if kind == "dock":      # (a dock's end at the land: the ramp from its top to the clearance, DECK_END units in)
            away = _away_from_land(wet, j0, j1, i0, i1)
        else:                   # (a bridge's walked ends and rim, bridges_under._envelope())
            rows_, cols_ = np.indices(h.shape)
            away = np.minimum(np.minimum(rows_, h.shape[0] - 1 - rows_), np.minimum(cols_, h.shape[1] - 1 - cols_)) * POINT_UNITS
        near = dry & (h > np.maximum(_ramp(top, away, clear), under) + 1e-6) & (h <= top + ABOVE_MOST)
        if near.any():
            out["clear"][pid] = int(near.sum())
        if kind == "dock" and dock_levels and pid in dock_levels:
            below = dry & (h < dock_levels[pid] - step_of(dock_levels[pid]))
            if below.any():
                out["dry"][pid] = int(below.sum())
    return out


# ---- decks and docks: the last change to the land (water track S8) --------------------------------------------------------------------

def _ramp(top, distance, clear=DECK_CLEAR):
    """The land's highest under a deck's top `distance` units in from its walked end: WALK_CLEAR under it at the end, `clear` DECK_END in."""
    return top - WALK_CLEAR - (max(clear, WALK_CLEAR) - WALK_CLEAR) * np.minimum(np.asarray(distance, np.float64) / DECK_END, 1.0)


def _land_sides(wet, j0, j1, i0, i1):
    """The sides of a dock's footprint (rows j0..j1, columns i0..i1) whose outside is land: [(axis, reverse)] with the points outside the
    side's middle half mostly dry. An island pier has none; a side across the map's edge counts as water."""
    rows, columns = wet.shape
    h, w = j1 - j0, i1 - i0
    out = []
    for axis, reverse, strip in ((1, False, (slice(j0 + h // 4, j1 - h // 4), slice(max(i0 - 1, 0), i0))),
                                 (1, True, (slice(j0 + h // 4, j1 - h // 4), slice(i1, min(i1 + 1, columns)))),
                                 (0, False, (slice(max(j0 - 1, 0), j0), slice(i0 + w // 4, i1 - w // 4))),
                                 (0, True, (slice(j1, min(j1 + 1, rows)), slice(i0 + w // 4, i1 - w // 4)))):
        outside = wet[strip]
        if outside.size and float(outside.mean()) < 0.5:
            out.append((axis, reverse))
    return out


def _away_from_land(wet, j0, j1, i0, i1):
    """Distance in units, per point of a dock's footprint, from the nearest side that meets land (inf with none)."""
    away = np.full((j1 - j0, i1 - i0), np.inf)
    for axis, reverse in _land_sides(wet, j0, j1, i0, i1):
        k = np.arange(away.shape[axis], dtype=np.float64)
        k = (k[::-1] if reverse else k) * POINT_UNITS
        away = np.minimum(away, np.broadcast_to(k[:, None] if axis == 0 else k[None, :], away.shape))
    return away


def dock_decks(land, final, box, plates, doc):
    """A dock is a deck over water (the user at 709, "get rid of the earth below it - there is water"): in each dock's footprint (the plate's
    rect) the dry land lets down to the ramp under the deck's top, from the top at the side that meets land to DECK_CLEAR under it DECK_END
    units in, and every dry point the ramp leaves under its water becomes water of the dock's reach, its bed SHEET_BED under the level. So
    under the dock there is water, but the last DECK_END units at the land where the shore stands. `land` (float, rows north to south) and
    `final` (reach labels) are changed in place; returns {dock room: wet points made}. First the land to its room of water's middle is that
    water (dock_water.join()), so the side it faces is no land side."""
    made, keep, bank = {}, None, None
    for d in doc.get("docks") or []:
        rid = d["room"]
        plate = plates.get(rid)
        if plate is None:
            continue
        # the dock's water is its water room's reach as the tiles numbered it last (the surface stage's `reach` is stale: 8 docks were made wet at
        # another reach's level, 709's at 12.6 for 25.3)
        reach = d["reach"] = int((doc.get("rooms") or {}).get(d.get("water_room"), d["reach"]))
        top, level = float(d["floor"]), float(next((r["level"] for r in doc.get("reaches") or [] if r["id"] == reach), d["level"]))  # the reach's shipped level, not the dock's copy (R8)
        j0, j1, i0, i1 = _points_of(_rect(plate), box, land.shape)
        if j0 >= j1 or i0 >= i1:
            continue
        from bake import dock_root, dock_water
        keep = keep if keep is not None else dock_root.keep_mask(land.shape, box, plates)
        made[rid] = dock_water.join(land, final, box, keep, plate, plates.get(d.get("water_room")), reach, level - SHEET_BED)
        sub = land[j0:j1, i0:i1]
        lab = final[j0:j1, i0:i1]
        dry = lab == 0
        if bank is None:
            bank = dock_root.bank_heights(final, doc, plates, box)
        dock_root.wander(land, final > 0, box, j0, j1, i0, i1, top, keep, _land_sides, bank)
        cap = _ramp(top, _away_from_land(final > 0, j0, j1, i0, i1), max(DECK_CLEAR, top - level + SHEET_BED))   # SHEET_BED under its water (FIX.481)
        low = dry & (sub > cap)
        sub[low] = f16_down(cap)[low]
        wet_now = dry & (sub < level - step_of(level))
        if wet_now.any():
            lab[wet_now] = reach
            sub[wet_now] = np.minimum(sub[wet_now], f16_down(np.float32(level - SHEET_BED)))
            made[rid] += int(wet_now.sum())
    return {k: v for k, v in made.items() if v}


def decks(land, final, box, plates, doc):
    """The last change to the land and the water for the decks (design 2.5, R4): the docks' footprints (dock_decks()), then every dock's plate is
    a plate of kind "deck" whose `f` is the deck's top (the surface stage's `deck` field is gone) and the land under a bridge is let down by
    bridges_under.clear_under_decks() (the caller, with the same DECK_CLEAR). Returns {dock room: wet points made}."""
    made = dock_decks(land, final, box, plates, doc)
    for d in doc.get("docks") or []:
        plate = plates.get(d["room"])
        if plate is not None:
            plate.pop("deck", None)
            plate["kind"] = "deck"
            plate["f"] = round(float(d["floor"]), 4)
    return made


# ---- R5, R6, R7: the documents -----------------------------------------------------------------------------------------------------

def level_faults(heights, doc, levels):
    """R5: [(room, floor, level)] the rooms of water whose floor is not their reach's level; plus ("water", None, None) while heights.json
    holds a `water` field."""
    out = []
    rooms = heights.get("rooms") or {}
    for rid, reach in (doc.get("rooms") or {}).items():
        r = rooms.get(rid)
        if r is None or not (0 < int(reach) < len(levels)) or not np.isfinite(levels[int(reach)]):
            continue
        level = float(levels[int(reach)])
        if abs(float(r["floor"]) - level) > max(LEVEL_TOL, float(step_of(level))):
            out.append((rid, float(r["floor"]), level))
    for dock in doc.get("docks") or []:        # a dock's water is its water room's reach (the tiles number the reaches again)
        reach = int(dock["reach"])
        if not (0 < reach < len(levels)) or abs(float(levels[reach]) - float(dock["level"])) > LEVEL_TOL:
            out.append((dock["room"], float(dock["level"]), float(levels[reach]) if 0 < reach < len(levels) else None))
    if heights.get("water"):
        out.append(("water", None, None))
    return out


def levels(heights, doc, plates, level_array):
    """S4, one level per room of water, decided here once on the final reaches: a room's floor in heights.json (and its plate's `f`) is its
    reach's level (the sea's, or a river's: the sheet's, which slopes between rooms by the steps, never within a room), whatever the fine
    stage's stamp, its let-down under a bridge (the old second `water` field) or the plane solve's river steps left. Returns the number of
    rooms whose floor moved more than LEVEL_TOL; `heights` and `plates` are changed in place."""
    moved = 0
    rooms = heights.get("rooms") or {}
    for rid, reach in (doc.get("rooms") or {}).items():
        r = rooms.get(rid)
        if r is None or not (0 < int(reach) < len(level_array)) or not np.isfinite(level_array[int(reach)]):
            continue
        level = solver.grid_value(float(level_array[int(reach)]))      # a reach's level on the heights' grid (ADR 0260)
        if abs(float(r["floor"]) - level) > LEVEL_TOL:
            moved += 1
        r["floor"] = level
        if rid in plates:
            plates[rid]["f"] = level
    return moved


def plate_faults(land, box, plates, heights, tol=0.05):
    """R9 (water track 4b, plates are final): [(room, plate floor, land at its centre)] every plate of the land (not a bridge, a deck, a dock or
    a vessel afloat, a room of water, nor the smaller of two rooms sharing points) whose floor does not read at its centre on the land."""
    losers = {pair[1] for pair in heights.get("overlaps") or []}
    rows, columns = land.shape
    out = []
    for rid, p in plates.items():
        if p.get("kind") == "bridge" or rid in losers or "water" in p or is_deck(p) or p.get("afloat"):
            continue
        fx = (p["c"][0] - box["west"] + 0.5) * FINE - 0.5
        fy = (box["north"] + 0.5 - p["c"][1]) * FINE - 0.5
        i0, j0 = int(math.floor(fx)), int(math.floor(fy))
        i0, j0 = min(max(i0, 0), columns - 2), min(max(j0, 0), rows - 2)
        b = np.asarray(land[j0:j0 + 2, i0:i0 + 2], np.float64)
        tx, ty = fx - i0, fy - j0
        v = float((b[0, 0] * (1 - tx) + b[0, 1] * tx) * (1 - ty) + (b[1, 0] * (1 - tx) + b[1, 1] * tx) * ty)
        if abs(v - float(p["f"])) > tol:
            out.append((rid, float(p["f"]), round(v, 3)))
    return out


def listed_sides(doc):
    """[(room, side)] the closed sides the pack lists (water.json `closed_sides`: closed_sides() as the bank pass found them)."""
    return [(str(rid), side) for rid, side in doc.get("closed_sides") or []]


## Rooms of water this far apart (cells) along a side are one water; a bridge or dock this far off a side lies across it.
WATER_GAP = 0.25
BRIDGE_GAP = 0.5


def is_deck_room(room):
    """Whether `room` (a room record of the bake: surface_io's map entry, surface_plates.make_rooms()'s, a frame's facts) is drawn as a deck
    over water: the client's MapPresentation.waterfront_deck() (room.deck's one owner, FIX.807), shipped by bake_facts.gd as `deck_fronts` and
    put on the room as `deck_front` (fine.attach_deck_fronts(), frame_land.with_decks()). Never a name's words: a wharf the game draws as a
    stone quay is no deck, a landing indoors keeps its walls, and a room the reading calls a landing is one whatever its name."""
    return bool((room or {}).get("deck_front"))

LETTER_SIDE = vocab.names(4)        # the compass letter of a plate pair (planes_faces.shared_side) -> the side's name


def _faces(rect, side, other, gap):
    """Whether the rect `other` lies across `rect`'s `side` (at most `gap` cells off it, over a stretch of it)."""
    w, s, ww, hh = rect[:4]
    ow, os_, oww, ohh = other[:4]
    if side in ("west", "east"):
        edge = w if side == "west" else w + ww
        far = ow + oww if side == "west" else ow
        return abs(far - edge) <= gap + 1e-6 and min(s + hh, os_ + ohh) - max(s, os_) > 0.1
    edge = s if side == "south" else s + hh
    far = os_ + ohh if side == "south" else os_
    return abs(far - edge) <= gap + 1e-6 and min(w + ww, ow + oww) - max(w, ow) > 0.1


def shut_sides(rooms, open_sides):
    """[(room, side)] the open sides of the surface's inputs (`open_sides`: room -> side names, [] for every side without an exit), the sea's
    and the hand's: a side that is open is never closed."""
    from bake.side_plan import open_sides as OS
    out = []
    for rid, sides in (open_sides or {}).items():
        r = rooms.get(str(rid))
        if r is None:
            continue
        wanted = list(sides) if sides else [d for d in OS.SIDES if not any(e[0] == d and exit_rule.is_exit(e[2]) for e in r["exits"])]
        out.extend((str(rid), side) for side in wanted)
    return out


def closed_sides(water, sea, bridges, docks, shut, ends=None):
    """THE decider of a water room's closed side (water track S6): [{room, side, rect, join}] in the rooms' order for the rooms of water
    `water` ({id: room}; `sea`: the ids of the sea's water, which keeps what it has). A side is closed when its room
    has no exit that way (one flagged NO_EXIT is none), it is not in `shut` ({(room, side)}), and no room of water, bridge or dock lies
    across it. join: whether the side's low and high ends run on (the bank pass: an end beside a closed side of the room's own or of the room
    along on the same line has no taper). Run before the plane solve (room_planes: the land across stands CLOSED_BANK over the water) and
    after it (water_bake.closed_side_banks(): the bank itself): the same answer for the same rooms. `ends` (water_ends): the facts that tell an open river end, no closed side; None: none."""
    from bake.surface_plates import RectIndex
    from bake import water_ends
    from bake.side_plan import open_sides as OS
    shut = set(shut)
    index = RectIndex(water)
    others = [tuple(b["rect"]) for b in bridges.values()] + [tuple(d["rect"]) for d in docks.values()]
    out = []
    for rid in sorted(water, key=int):
        if rid in sea:
            continue
        r = water[rid]
        rect = tuple(r["rect"])
        ways = {d for d, targets, flags in r.get("exits") or () if targets and exit_rule.is_exit(flags)}
        near = [water[j]["rect"] for j in index.near(r["cx"], r["cy"], 2) if j != rid]
        for side in OS.SIDES:
            if side in ways or (rid, side) in shut:
                continue
            if any(_faces(rect, side, o, WATER_GAP) for o in near) or any(_faces(rect, side, o, BRIDGE_GAP) for o in others) or water_ends.open_river_end(rid, side, water, ends):
                continue
            out.append({"room": rid, "side": side, "rect": rect, "join": (False, False)})
    have = {(z["room"], z["side"]): z for z in out}
    for z in out:
        rid, side, rect = z["room"], z["side"], z["rect"]
        joins = []
        z["open"] = []
        for perp in (("south", "north") if side in ("west", "east") else ("west", "east")):
            opened = water_ends.open_river_end(rid, perp, water, ends)
            if opened:
                z["open"].append(perp)
            joined = (rid, perp) in have or opened     # (the bank runs full up to the corner of an open river end, no taper)
            if not joined:
                for j in index.near(water[rid]["cx"], water[rid]["cy"], 2):
                    z2 = have.get((j, side))
                    if z2 is None or j == rid or not _faces(rect, perp, z2["rect"], WATER_GAP):
                        continue
                    line = (0, 2) if side in ("west", "east") else (1, 3)
                    k = 0 if side in ("west", "south") else 1
                    if abs(rect[line[0]] + rect[line[1]] * k - z2["rect"][line[0]] - z2["rect"][line[1]] * k) < 0.05:
                        joined = True
                        break
            joins.append(joined)
        z["join"] = tuple(joins)
    return out


def ship_closed(heights, closed):
    """The verdict shipped on the per-room record (heights.json), from the one decider and nothing measured: a closed side of a room of water
    reads `C` in its `sides` and the room's `closed` lists its closed sides' letters in the order n, e, s, w. `closed`: [(room, side)]."""
    by_room = {}
    for rid, side in closed:
        by_room.setdefault(str(rid), set()).add(side)
    for rid, sides in by_room.items():
        room = (heights.get("rooms") or {}).get(rid)
        if room is None:
            continue
        for side in sides:
            side_record.set_letter(room, side[0], side_record.CLIFF_LETTER, default="FFFF")
        room["closed"] = "".join(side[0] for side in SIDES if side in sides)


def fall_faults(doc):
    """R7: {"flag": [step index], "entry": [step index]}: steps whose `fall` is not is_fall(step) (or is missing), and falls with no `falls`
    entry (a `falls` entry names its step: upper, lower)."""
    out = {"flag": [], "entry": []}
    have = {(f.get("upper"), f.get("lower")) for f in doc.get("falls") or [] if isinstance(f, dict)}
    for n, step in enumerate(doc.get("steps") or []):
        want = water_model.is_fall(step)
        if step.get("fall") != want:
            out["flag"].append(n)
        if want and (step.get("upper"), step.get("lower")) not in have:
            out["entry"].append(n)
    return out


## A bed short of SHEET_BED under its sheet by no more than this is a rounding left by the stage that set the level (the stage's
## float arithmetic against the reach's float16 level); a bed short by more is held there on purpose (a lip, a deck, a ford) and left to R8.
BED_HAIR = 0.05

# ---- the sheet, the beds under it and the falls (S2: decided here once, shipped as water_sheet.bin and water.json `fall`/`falls`) ---------

## Each water point at its reach's level, lowered where a lower reach it runs into (one group: reaches joined by a step that is no fall)
## lies near, SLOPE a unit; rounded over ROUND points, never over the level + RISE_MOST. The bed under it is let down to the sheet less
## SHEET_BED (fix10 round 2, the user, 2026-10-19 at 8197/8198: the rivers' ramps ran under the bed, "rivers dried out", and lifting the
## sheet onto the bed drew "stairs too edgy"): the sheet is a smooth slope down a flume and always over its bed. No stand is held at its
## level (the pyramid of water round 8197's stand, 2026-10-21): a figure in the water stands on the sheet (GroundHeight.swum_level()).
## The client reads the sheet from water_sheet.bin and draws it; it works out nothing of this.
SLOPE = 0.3
ROUND = 2
RISE_MOST = 0.1
TILE = 256
TILE_PAD = 12
SHEET_FILE = "water_sheet.bin"


class SheetModel:
    """The joins of a water.json: which reaches' water runs into one sheet (`group`, `big`) and which pairs a fall parts (`parted`)."""

    def __init__(self, doc):
        reaches = doc["reaches"]
        self.count = len(reaches) + 1
        self.level = np.full(self.count, np.nan, np.float32)
        for r in reaches:
            self.level[r["id"]] = r["level"]
        union = UnionFind()
        parted = set()
        for st in doc["steps"]:
            u, l = int(st["upper"]), int(st["lower"])
            if water_model.is_fall(st):
                parted.add(min(u, l) * self.count + max(u, l))
            else:
                union.join(u, l)
        self.shallow = np.zeros(self.count, bool)       # a ford's bed is held just under its water, to be waded: no rule deepens it
        for r in reaches:
            self.shallow[r["id"]] = r.get("kind") in ("shallow", "shallow_lake")
        self.group = np.array([union.find(a) for a in range(self.count)], np.int64)     # only equal labels and the sizes are read
        self.big = np.bincount(self.group, minlength=self.count)[self.group] > 1
        self.parted = np.array(sorted(parted), np.int64)
        self.parted_set = parted
        self.key_of = {int(r["id"]): r.get("key", str(r["id"])) for r in reaches}

    def joined_with(self, lab, q):
        """Where the water at `q` runs into the water at `lab` (same reach, or one group and no fall between)."""
        out = (q > 0) & (q == lab)
        other = (q > 0) & (q != lab)
        other[other] = self.group[lab[other]] == self.group[q[other]]
        if other.any():
            a, b = lab[other], q[other]
            out[other] = ~self.is_parted(np.minimum(a, b) * self.count + np.maximum(a, b))
        return out

    def is_parted(self, key):
        """np.isin(key, self.parted), by a search in the sorted pairs (the same booleans; isin took most of the sheet's time)."""
        if not len(self.parted):
            return np.zeros(np.shape(key), bool)
        at = np.minimum(np.searchsorted(self.parted, key), len(self.parted) - 1)
        return self.parted[at] == key


def _shifted(a, dy, dx, fill):
    """`a` moved by (dy, dx): out[y, x] = a[y + dy, x + dx], `fill` where that is off the window."""
    out = np.full_like(a, fill)
    out[max(-dy, 0):a.shape[0] - max(dy, 0), max(-dx, 0):a.shape[1] - max(dx, 0)] = \
        a[max(dy, 0):a.shape[0] - max(-dy, 0), max(dx, 0):a.shape[1] - max(-dx, 0)]
    return out


def sheet_window(lab, model):
    """The sheet over a window of reach labels (int64): (sheet, level, wet, free), float32, NaN where dry. `free`: the points that may be
    lowered (in a group of two reaches or more); the rest stand at their level. The chamfer runs to rest, then the rounding."""
    wet = lab > 0
    level = np.where(wet, model.level[lab], np.nan).astype(np.float32)
    free = wet & model.big[lab]
    low = level.copy()
    straight, diagonal = SLOPE * UNIT, SLOPE * UNIT * math.sqrt(2.0)
    nbrs = [(dy, dx, diagonal if dy and dx else straight, model.joined_with(lab, _shifted(lab, dy, dx, 0)))
            for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]
    # to rest: a fixed number of rounds took a ramp only 12 points up from its foot, so a ramp up a flume longer than that (8196 to 8198,
    # 20 points) left the bed over the water
    for _ in range(2 * (TILE + 2 * TILE_PAD)):
        before = low.copy()
        for dy, dx, cost, ok in nbrs:
            v = _shifted(low, dy, dx, np.inf)
            take = free & ok & (v + cost < low)
            low[take] = v[take] + cost
        if np.array_equal(np.nan_to_num(before), np.nan_to_num(low)):
            break
    total = np.zeros_like(low)
    weight = np.zeros_like(low)
    for dy in range(-ROUND, ROUND + 1):
        for dx in range(-ROUND, ROUND + 1):
            d2 = dy * dy + dx * dx
            if d2 > ROUND * ROUND:
                continue
            w = 1.0 - math.sqrt(d2) / (ROUND + 1)
            ok = model.joined_with(lab, _shifted(lab, dy, dx, 0))
            v = _shifted(np.nan_to_num(low), dy, dx, 0.0)
            total += np.where(ok, v * w, 0.0)
            weight += np.where(ok, w, 0.0)
    sheet = np.where(weight > 0, total / np.maximum(weight, 1e-9), level)
    sheet = np.minimum(sheet, level + RISE_MOST)
    sheet = np.where(free, sheet, level)
    return sheet.astype(np.float32), level, wet, free


def _tiles(shape):
    """(y0, x0, window rows, window columns, own rows and columns, offset of the own part in the window) over the grid."""
    rows, columns = shape
    for y0 in range(0, rows, TILE):
        for x0 in range(0, columns, TILE):
            a0, b0 = max(y0 - TILE_PAD, 0), max(x0 - TILE_PAD, 0)
            a1, b1 = min(y0 + TILE + TILE_PAD, rows), min(x0 + TILE + TILE_PAD, columns)
            yield y0, x0, (a0, a1), (b0, b1), (min(TILE, rows - y0), min(TILE, columns - x0)), (y0 - a0, x0 - b0)


def hash_reaches(d, lab, model):
    """Puts into the Hasher `d` all a window of reach labels reads of the water (sheet_window(), the beds): the labels as the reaches' keys
    (water.json `key`, so the same water hashes the same whatever its ids), and for those reaches their level, shallow and big flags,
    which of them one sheet joins and which pairs a fall parts."""
    m = model
    ids = np.unique(lab[lab > 0])
    keys = [m.key_of[int(i)] for i in ids]
    order = sorted(range(len(ids)), key=lambda n: keys[n])
    rank = np.zeros(m.count, np.int64)
    for r, n in enumerate(order):
        rank[ids[n]] = r + 1
    sid = ids[order]
    d.array(rank[lab])
    d.text(repr([keys[n] for n in order]))
    d.array(m.level[sid])
    d.array(m.shallow[sid])
    d.array(m.big[sid])
    first = {}
    d.array(np.array([first.setdefault(int(g), len(first)) for g in m.group[sid]], np.int64))
    parted = [(a, b) for a in range(len(sid)) for b in range(a + 1, len(sid))
              if min(sid[a], sid[b]) * m.count + max(sid[a], sid[b]) in m.parted_set]
    d.text(repr(parted))


class WindowSheets:
    """sheet_window()'s sheet of a window by the hash of all it reads (hash_reaches(): the labels as keys, those reaches' level, joins and
    parted pairs): worked out once a run however many callers ask (held_over_drops' two step sets, the water rules' bands; FEAT.517 R2 G),
    and with `pieces` (land_pieces.StepPieces) kept in the store, kind `<step>.window`, key the hash: a later run reads back every window
    whose water is unchanged. The sheet is NaN at every dry point, so a piece holds the wet points' values only."""

    def __init__(self, pieces=None):
        from bake.shared.surface_pieces import code_of
        self.pieces, self.memo = pieces, {}
        self.code = code_of("bake.water_verdict")
        self.kind = pieces.kind("window") if pieces is not None else None
        self.counts = {"asked": 0, "worked": 0, "read": 0}

    def sheet(self, lab, model):
        from bake.shared.surface_pieces import Hasher
        self.counts["asked"] += 1
        d = Hasher("water-window-1", self.code, lab.shape)
        hash_reaches(d, lab, model)
        key = d.hexdigest()
        got = self.memo.get(key)
        if got is not None:
            if self.pieces is not None:
                self.pieces.live_key(self.kind, key)
            return got
        wet = lab > 0
        raw = self.pieces.get(self.kind, key, key) if self.pieces is not None else None
        if raw is not None:
            sheet = np.full(lab.shape, np.nan, np.float32)
            sheet[wet] = np.frombuffer(raw, "<f4", int(wet.sum()))
            self.counts["read"] += 1
        else:
            sheet = sheet_window(lab, model)[0]
            self.counts["worked"] += 1
            if self.pieces is not None:
                self.pieces.put_result(self.kind, key, key, np.ascontiguousarray(sheet[wet], "<f4").tobytes())
        self.memo[key] = sheet
        return sheet

    def done(self, say=None, prune=True):
        if self.pieces is not None:
            self.pieces.done(say, prune)


def window_sheet(lab, model, sheets=None):
    """sheet_window()'s sheet, from `sheets` (WindowSheets) when given."""
    return sheets.sheet(lab, model) if sheets is not None else sheet_window(lab, model)[0]


def shore_ring(lab, sheet):
    """(reach, height) over a window: for each dry point 8-adjacent to water, the lowest sheet among the water points beside it and that
    point's reach (the shore ring); reach 0 and NaN elsewhere."""
    wet = lab > 0
    best = np.full(lab.shape, np.inf, np.float32)
    reach = np.zeros(lab.shape, np.int64)
    water = np.where(wet, sheet, np.inf).astype(np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if not (dy or dx):
                continue
            v = _shifted(water, dy, dx, np.inf)
            q = _shifted(lab, dy, dx, 0)
            take = v < best
            best = np.where(take, v, best)
            reach = np.where(take, q, reach)
    ring = ~wet & (best < np.inf)
    return np.where(ring, reach, 0), np.where(ring, best, np.nan).astype(np.float32)


def sheet_bands(final, doc, sheets=None):
    """The sheet over the whole grid, TILE rows at a time: yields (first row, reach, height) of each band, int32 and float32 arrays of
    TILE x columns: the reach of a water point (> 0) with the sheet there, of a dry point beside water (< 0, minus the reach whose sheet
    is the lowest beside it) with that sheet, 0 and NaN elsewhere."""
    model = SheetModel(doc)
    rows, columns = final.shape
    for y0 in range(0, rows, TILE):
        ty = min(TILE, rows - y0)
        reach = np.zeros((ty, columns), np.int32)
        height = np.full((ty, columns), np.nan, np.float32)
        for _y, x0, (a0, a1), (b0, b1), (_ty, tx), (oy, ox) in (t for t in _tiles(final.shape) if t[0] == y0):
            lab = final[a0:a1, b0:b1].astype(np.int64)
            if not (lab > 0).any():
                continue
            wet = lab > 0
            if model.big[lab[wet]].any():
                sheet = window_sheet(lab, model, sheets)
            else:
                sheet = np.where(wet, model.level[lab], np.nan).astype(np.float32)
            ring_reach, ring_height = shore_ring(lab, sheet)
            own = (slice(oy, oy + ty), slice(ox, ox + tx))
            there = (slice(0, ty), slice(x0, x0 + tx))
            reach[there] = np.where(wet[own], lab[own], -ring_reach[own]).astype(np.int32)
            height[there] = np.where(wet[own], sheet[own], ring_height[own])
        yield y0, reach, height


def sheet_grid(final, doc, sheets=None):
    """The sheet over the whole grid as float32: the water points' sheet, NaN at dry points (the shore ring of sheet_bands() is not included).
    `sheets`: a WindowSheets."""
    out = np.full(final.shape, np.nan, np.float32)
    for y0, reach, height in sheet_bands(final, doc, sheets):
        out[y0:y0 + reach.shape[0]] = np.where(reach > 0, height, np.nan)
    return out


def runs_of_band(reach, y0):
    """The runs [row, first column, length, reach] of a band of reach values (equal non-zero values side by side are one run)."""
    columns = reach.shape[1]
    flat = reach.ravel()
    before = np.zeros_like(flat)
    before[1:] = flat[:-1]
    before[::columns] = 0
    after = np.zeros_like(flat)
    after[:-1] = flat[1:]
    after[columns - 1::columns] = 0
    start = np.flatnonzero((flat != 0) & (flat != before))
    end = np.flatnonzero((flat != 0) & (flat != after))
    return np.stack([start // columns + y0, start % columns, end - start + 1, flat[start]], 1).astype(np.int32)


def sheet_arrays(final, doc):
    """(runs int32 (n, 4), heights float16 (m,)) of the sheet file: the runs over every water and shore point, the sheet at each in run order."""
    runs, heights = [], []
    for y0, reach, height in sheet_bands(final, doc):
        runs.append(runs_of_band(reach, y0))
        heights.append(height.ravel()[reach.ravel() != 0].astype("<f2"))
    return (np.concatenate(runs) if runs else np.zeros((0, 4), np.int32)), (np.concatenate(heights) if heights else np.zeros(0, "<f2"))


def encode_sheet(runs, heights):
    """water_sheet.bin's bytes before the deflate: the runs as little-endian int32, then the heights as little-endian float16."""
    return np.ascontiguousarray(runs.astype("<i4")).tobytes() + np.ascontiguousarray(heights.astype("<f2")).tobytes()


def decode_sheet(raw, run_count, point_count):
    """(runs int32 (n, 4), heights float16) from water_sheet.bin's inflated bytes."""
    cut = run_count * 16
    return np.frombuffer(raw[:cut], "<i4").reshape(-1, 4), np.frombuffer(raw[cut:cut + point_count * 2], "<f2")


def sheet_points(runs, heights, shape):
    """(reach int32, height float32) over a grid of `shape` from the file's arrays (reach 0 and NaN where the file holds no point)."""
    reach = np.zeros(shape, np.int32)
    height = np.full(shape, np.nan, np.float32)
    at = 0
    for row, first, length, r in runs:
        reach[row, first:first + length] = r
        height[row, first:first + length] = heights[at:at + length]
        at += length
    return reach, height


def sheet_beds(h, final, doc, origin=(0, 0), pieces=None):
    """Lowers the bed (h, in place) under the sheet where it ramps under the reach's level, and wherever it stands short of SHEET_BED under it; returns the points lowered. `origin`: the
    point (row, column) of the whole grid where h and final begin (a part of it, a multiple of TILE from its corner: the same blocks, and
    nothing changes outside the labels; planes_faces.write_world(), BAKE.10); the steps' points are the whole grid's."""
    model = SheetModel(doc)
    lowered = 0
    tiles = SheetPieces(pieces, doc, model, origin) if pieces is not None else None
    todo = []
    for tile in _tiles(final.shape):
        y0, x0, (a0, a1), (b0, b1), (ty, tx), _ = tile
        lab = final[a0:a1, b0:b1].astype(np.int64)
        if not (lab > 0).any():
            continue
        if tiles is not None:
            got = tiles.read(y0, x0, h[y0:y0 + ty, x0:x0 + tx], lab)
            if got is not None:
                lowered += got
                continue
        todo.append(tile)

    def bed(tile):
        y0, x0, (a0, a1), (b0, b1), (ty, tx), (oy, ox) = tile
        lab = final[a0:a1, b0:b1].astype(np.int64)
        wet = lab > 0
        own = (slice(oy, oy + ty), slice(ox, ox + tx))
        land = h[y0:y0 + ty, x0:x0 + tx].copy()
        if model.big[lab[wet]].any():
            sheet, level, wet, _free = sheet_window(lab, model)
            ramp = wet[own] & (sheet[own] < level[own] - 1e-3)
        else:
            level = np.where(wet, model.level[lab], np.nan).astype(np.float32)
            sheet, ramp = level, np.zeros(wet[own].shape, bool)
        want = (sheet[own] - SHEET_BED).astype(np.float32)
        gap = land - want
        short = wet[own] & ~model.shallow[lab[own]] & (gap > np.maximum(step_of(want), step_of(land))) & (gap <= BED_HAIR)
        cut = (ramp & (land > want)) | short
        land[cut] = f16_down(want[cut])
        return land, int(cut.sum())
    from bake.shared import piece_runner
    laid = piece_runner.compute("sheet_beds", todo, bed)
    for tile in todo:
        y0, x0, _, _, (ty, tx), _ = tile
        land, cut = laid[tile]
        h[y0:y0 + ty, x0:x0 + tx] = land
        lowered += cut
        if tiles is not None:
            tiles.put(y0, x0, land, cut)
    count = model.count
    return lowered + plunge_pools(h, final, doc, model.parted_set, count, origin) + lip_beds(h, final, doc, model.parted_set, count, origin)


from bake.fall_beds import LIP_REACH, LIP_UNDER, PLUNGE_LEAST, PLUNGE_MOST, PLUNGE_PER_DROP, PLUNGE_REACH, lip_beds, plunge_pools  # noqa: E402,F401  (split out)


class SheetPieces:
    """sheet_beds()'s tiles as pieces of the surface's store (FEAT.517 water; bake/shared/surface_pieces.py, kind water_sheet, key "y0/x0"): a tile is
    read back where the hash of what it reads equals its piece's: its own land, its padded labels as the reaches' keys (water.json `key`),
    and for those reaches their level, shallow and big flags, which of them one sheet joins and which pairs a fall parts. The tiles read
    no land but their own, so each is a part of its own. `pieces` the surface's (surface_pieces.Pieces, kind water_sheet) or another step's
    (land_pieces.StepPieces, kind `<step>.sheet`: the planes join's, a step of its own, FEAT.517 R2 G)."""
    KIND = "water_sheet"

    def __init__(self, pieces, doc, model, origin):
        from bake.shared.surface_pieces import code_of
        self.pieces, self.model, self.origin = pieces, model, tuple(origin)
        self.KIND = pieces.kind("sheet") if hasattr(pieces, "kind") else self.KIND
        self.kept = pieces.kept(self.KIND)
        self.code = code_of("bake.water_verdict")
        self.digests = {}

    def _digest(self, y0, x0, land, lab):
        from bake.shared.surface_pieces import Hasher
        d = Hasher("water-sheet-1", self.code, self.origin, (y0, x0))
        d.array(np.ascontiguousarray(land, np.float32))
        hash_reaches(d, lab, self.model)
        return d.hexdigest()

    def read(self, y0, x0, land, lab):
        """The tile's points lowered when its piece holds (its land put in place), else None (solve it, then put())."""
        from bake.shared.surface_pieces import unwrap
        digest = self.digests[(y0, x0)] = self._digest(y0, x0, land, lab)
        got = unwrap(self.kept.get("%d/%d" % (y0, x0)), digest)
        if got is None:
            return None
        n = int(np.frombuffer(got, "<i8", 1, 0)[0])
        land[...] = np.frombuffer(got, "<f4", land.size, 8).reshape(land.shape)
        self.pieces.live_key(self.KIND, "%d/%d" % (y0, x0))
        return n

    def put(self, y0, x0, land, lowered):
        from bake.shared.surface_pieces import wrap
        self.pieces.put(self.KIND, "%d/%d" % (y0, x0), wrap(self.digests.pop((y0, x0)), np.array([lowered], "<i8").tobytes()
                                                             + np.ascontiguousarray(land, "<f4").tobytes()))


def mark_falls(doc):
    """The one decision of which steps are falls (water_model.is_fall()), written into water.json: every step's `fall`, and `falls`, an
    entry for every curtain the client hangs (a step that is a fall) with its lip, foot points, top and bottom level, way and width.
    Returns the number of falls."""
    level = {int(r["id"]): float(r["level"]) for r in doc["reaches"]}
    falls = []
    for n, st in enumerate(doc["steps"]):
        st["fall"] = bool(water_model.is_fall(st))
        if not st["fall"]:
            continue
        falls.append({"kind": "step", "step": n, "upper": int(st["upper"]), "lower": int(st["lower"]), "drop": st["drop"],
                      "top": round(level[int(st["upper"])], 3), "bottom": round(level[int(st["lower"])], 3), "lip": st.get("lip", []),
                      "foot": st.get("foot", []), "way": st.get("way", []), "width": st.get("width", 0.0), "across": bool(st.get("across", True))})
    doc["falls"] = falls
    return len(falls)


def write(world, meta, final, doc, say=print):
    """The water's verdicts written, after the last change to the land: water.json with `fall` and `falls`, water_sheet.bin (the sheet over
    every water point and the ring of dry points beside it) and the entry for it in `meta` (world.json, a document the caller writes)."""
    falls = mark_falls(water_model.recount(doc, final))
    water_model.write_document(world, doc)
    runs, heights = sheet_arrays(final, doc)
    world.put_raster(SHEET_FILE, np.frombuffer(encode_sheet(runs, heights), np.uint8), 9)
    meta["surface"]["water_sheet"] = {"file": SHEET_FILE, "runs_count": int(len(runs)), "points": int(len(heights)), "falls": falls,
                                      **land_codecs.water_sheet_spec()}
    say("water verdicts: %d falls, sheet %d runs, %d points" % (falls, len(runs), len(heights)))
    return {"falls": falls, "runs": int(len(runs)), "points": int(len(heights))}


# ---- the census ---------------------------------------------------------------------------------------------------------------------

def load(folder):
    """The inputs of every rule from a world folder: dict of land (float16), labels (int32), box, plates, heights, doc, levels."""
    from bake.shared.world_io import WorldFolder
    world = WorldFolder(folder)
    with open(os.path.join(folder, "heights.json")) as handle:
        heights = json.load(handle)
    with open(os.path.join(folder, "water.json")) as handle:
        doc = json.load(handle)
    with open(os.path.join(folder, "surface.json")) as handle:
        surface = json.load(handle)
    with open(os.path.join(folder, "world.json")) as handle:
        door_list = (json.load(handle).get("doors") or {}).get("list") or []
    return {"doors": door_list, "land": world.fine, "labels": world.labels, "box": world.box, "plates": surface["plates"],
            "open_water": (surface.get("features") or {}).get("open_water") or [], "heights": heights, "doc": doc,
            "levels": reach_levels(doc)}


def faults(folder, sheets=None):
    """{rule: faults} for every rule on the world folder. R3's value is its dict; R4's {deck: points}; R6's and R7's their dicts. `sheets`: a
    WindowSheets (the sheet's windows shared with the verify's other checks, kept in the store)."""
    w = folder if isinstance(folder, dict) else load(folder)
    land, labels, box, plates = w["land"], w["labels"], w["box"], w["plates"]
    wet = labels > 0
    from bake import banks, dock_water, outlines
    # the points the bank rule leaves alone: the decks' footprints (R4) and the open-water sides' aprons (the water runs out over them)
    decks = deck_mask(plates, box, land.shape) | banks.open_side_mask(land.shape, box, plates, w.get("open_water") or [])
    # a door's threshold opens onto water on purpose (a cave mouth at sea level, a crack by a fall's pool): no bank fault, as a deck's footprint
    thresholds = banks.door_mask(land.shape, box, w.get("doors") or [], w["heights"]["rooms"]) if w.get("doors") else np.zeros(land.shape, bool)
    sheet = sheet_grid(labels, w["doc"], sheets)
    return {
        "R1": bank_faults(land, labels, w["levels"], exempt=decks | thresholds, sheet=sheet),
        "R2": shore_faults(land, labels, w["levels"], exempt=decks | thresholds, sheet=sheet),
        "R3": outline_faults(wet, exempt=decks | outlines.at_steps(labels, sheet) | outlines.thin_water(labels) | outlines.middles(plates, box, labels.shape) | outlines.ledges(land, labels, sheet)),
        "R4": dict(deck_faults(land, wet, box, plates, dock_levels={d["room"]: float(d["level"]) for d in w["doc"].get("docks") or []}), under=dock_water.under(w["heights"], w["doc"])),
        "R5": level_faults(w["heights"], w["doc"], w["levels"]),
        "R6": closed_faults(land, box, plates, w["heights"], w["doc"], w["levels"]),
        "R7": fall_faults(w["doc"]),
        "R8": bed_faults(land, labels, w["levels"]),
        "R9": plate_faults(land, box, plates, w["heights"]),
        "R10": channel_faults(wet, plates, box, marsh={str(r) for x in w["doc"].get("reaches") or [] if x.get("marsh") for r in x.get("rooms") or []}),
    }


def ledge_split(found):
    """(R1 ledge, R2 ledge): the faults of R1 and R2 over_drop() (a point whose R2 twin is a ledge is one in R1 too: the bank pass measures the
    shore ring's sheet there). The rest are the faults."""
    r2 = {(j, i) for j, i, d in found["R2"] if d > DROP_MOST}
    r1 = [f for f in found["R1"] if f[2] > DROP_MOST or (f[0], f[1]) in r2]
    return r1, [f for f in found["R2"] if f[2] > DROP_MOST]


def counts(found):
    """{rule or rule part: count} from faults(): the numbers the ratchet holds and the census prints."""
    ledge1, ledge2 = ledge_split(found)      # water on a ledge over a drop: no bank is built there (banks.py), reported apart
    out = {"R1": len(found["R1"]) - len(ledge1), "R1 ledge": len(ledge1), "R2": len(found["R2"]) - len(ledge2), "R2 ledge": len(ledge2),
           "R3 runs": len(found["R3"]["runs"]), "R3 corners": len(found["R3"]["corners"]),
           "R4 clear": len(found["R4"]["clear"]), "R4 dock dry": len(found["R4"]["dry"]), "R4 dock under": len(found["R4"].get("under", {})), "R5": len(found["R5"]), "R8": len(found["R8"]), "R9": len(found["R9"])}
    for part, rows in found["R6"].items():
        out["R6 " + part] = len(rows)
    for part, rows in found["R7"].items():
        out["R7 " + part] = len(rows)
    for part, rows in found["R10"].items():
        out["R10 " + part] = len(rows)
    return out


def rooms_at(plates, box, points, near=1.0):
    """{(row, column): [room ids]} whose plate rects hold the point (in cells, grown by `near` cells for the search)."""
    by_cell = {}
    for pid, p in plates.items():
        w, s, ww, hh = _rect(p)
        for cx in range(int(np.floor(w)), int(np.floor(w + ww)) + 1):
            for cy in range(int(np.floor(s)), int(np.floor(s + hh)) + 1):
                by_cell.setdefault((cx, cy), []).append((pid, (w, s, ww, hh)))
    out = {}
    for j, i in points:
        x, y = float(east_cells(box, i)), float(north_cells(box, j))
        out[(j, i)] = [pid for pid, (w, s, ww, hh) in by_cell.get((int(np.floor(x + 0.5)), int(np.floor(y + 0.5))), ())
                       if w - 1e-6 <= x <= w + ww + 1e-6 and s - 1e-6 <= y <= s + hh + 1e-6]
    return out


def worst(found, w, top=12):
    """{rule: [(score, [rooms], (row, column))]} the worst places (a cell's worth of points, summed deficit) of the point rules, the decks
    and sides by name: a report to read, not a threshold."""
    plates, box, out = w["plates"], w["box"], {}
    for rule in ("R1", "R2", "R8"):
        cells = {}
        for j, i, d in found[rule]:
            key = (j // FINE, i // FINE)
            cells[key] = cells.get(key, 0.0) + d
        ranked = sorted(cells.items(), key=lambda kv: -kv[1])[:top]
        where = rooms_at(plates, box, [(j * FINE + FINE // 2, i * FINE + FINE // 2) for (j, i), _ in ranked])
        out[rule] = [(round(score, 2), where[(j * FINE + FINE // 2, i * FINE + FINE // 2)], (j * FINE, i * FINE)) for (j, i), score in ranked]
    out["R4"] = sorted(found["R4"]["clear"].items(), key=lambda kv: -kv[1])[:top]
    out["R4 dry under docks"] = sorted(found["R4"]["dry"].items(), key=lambda kv: -kv[1])[:top]
    out["R6"] = [(r, s, round(h, 2)) for r, s, h in sorted(found["R6"]["bank"], key=lambda t: t[2])[:top]]
    out["R10"] = [(kind, pair) for kind in ("apart", "narrow") for pair in found["R10"][kind][:top]]
    return out


def census(folder, say=print):
    """Prints the per-rule counts and the worst places of the world folder; returns the counts."""
    w = load(folder)
    found = faults(w)
    c = counts(found)
    say("water rules on %s (S1: sheet = reach level; thresholds BANK_REACH %g, DECK_CLEAR %g, CLOSED_BANK %g):" % (folder, BANK_REACH, DECK_CLEAR, CLOSED_BANK))
    for key, n in c.items():
        say("  %-12s %d" % (key, n))
    for rule, rows in worst(found, w).items():
        say("worst %s:" % rule)
        for row in rows:
            say("  ", row)
    return c


from bake.water_ends import closed_faults  # noqa: E402,F401  (R6, split out)
from bake.water_channels import CHANNEL_LEAST, CHANNEL_MARGIN, channel_faults, link_fault, water_links  # noqa: E402,F401  (R10, split out)


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "census":
        census(sys.argv[2])
    else:
        print(__doc__)
        sys.exit(2)
