"""Water spikes: where the water's sheet (bake/water/water_verdict.py, the bake's one sheet; shipped as water_sheet.bin) breaks into a
step inside one quad, and where it stands over its banks.

The sheet runs the reaches the water runs between without a real fall down as ramps (water_verdict.SLOPE a unit). No stand is held at
its level (the pyramid of water round 8197's stand, 2026-10-21: "the water spikes are still there"): a figure stands on the sheet
(GroundHeight.swum_level()). This tool works the sheet out with the bake's own function (never a copy of it) and counts:

  spikes      two joined water points side by side whose sheet differs by SPIKE_LEAST or more (drawn as a tilted sheet);
  overflowed  (--banks, reads the fine grid) dry points beside the water whose land lies OVER_LEAST or more under the sheet
              beside them: the water stands over its bank as a slab;
  beds over   (--banks) water points whose bed stands BED_OVER or more over the sheet: the water drawn under its own bed.

    python3 -m bake.tools.water_spikes [--folder data/world] [--banks] [--top 20] [--json]

Exit status 0; the counts are the result.
"""
from __future__ import annotations

import collections
import json
import os

import numpy as np

from bake.water import water_verdict  # noqa: E402
from bake.water.water_model import FALL_CURTAIN, FALL_LEAST, is_fall  # noqa: E402,F401  (the bake's numbers and rule, bake/water/water_model.py)

CHUNK = 64           # the window sheet_points() works a point's neighbourhood in
MARGIN = 48          # points round it: a ramp reaches that far up from a step
## A step of the sheet between two joined points side by side from this height on is a spike: well over the ramp's own steps (SLOPE
## * UNIT * sqrt 2, 0.85, a point), the pyramid at 8197 stood 7 over the water beside it.
SPIKE_LEAST = 2.5
## A bank point this far or more under the sheet beside it is overflowed: the water stands over it as a slab.
OVER_LEAST = 1.0
## A water point whose bed stands this far or more over the sheet there is dry: the water drawn under its bed (the bake lets the bed
## down under the sheet, water_verdict.sheet_beds(); the client hides what is under the land).
BED_OVER = 0.05


def load(folder):
    from bake.shared.world_io import WorldFolder, read_runs, runs_labels
    doc = json.load(open(os.path.join(folder, "water.json")))
    try:
        return doc, WorldFolder(folder).labels
    except KeyError:             # a folder without the fine grid (a made-up one): the grid the runs span
        runs = read_runs(folder)
        return doc, runs_labels(runs, (int((runs[:, 0]).max()) + 1, int((runs[:, 1] + runs[:, 2]).max())))


def sheet_of(labels, model, sheets=None):
    """The sheet (float32, NaN dry) over a window of labels: the bake's, or the reach's level where no reach there is in a group. `sheets`:
    a water_verdict.WindowSheets (a window worked out once, kept in the store)."""
    lab = labels.astype(np.int64)
    if (lab > 0).any() and model.big[lab[lab > 0]].any():
        return water_verdict.window_sheet(lab, model, sheets)
    return np.where(lab > 0, model.level[lab], np.nan).astype(np.float32)


def sheet_points(folder, points, steps=None, sheets=None):
    """The sheet at fine points [(i, j)]: {(i, j): its height, None where the point is dry}, each worked out in a window of its own
    CHUNK (MARGIN points round it). `steps`, where given, stand for water.json's (the same water with other steps parted). `sheets`: a
    water_verdict.WindowSheets shared by the calls (a window whose water the other steps leave alone is worked out once)."""
    doc, labels = load(folder)
    if steps is not None:
        doc["steps"] = steps
    model = water_verdict.SheetModel(doc)
    wanted = collections.defaultdict(list)
    for i, j in points:
        wanted[(int(i) // CHUNK, int(j) // CHUNK)].append((int(i), int(j)))
    out = {}
    for key in sorted(wanted):
        j0, i0 = max(key[1] * CHUNK - MARGIN, 0), max(key[0] * CHUNK - MARGIN, 0)
        window = labels[j0:(key[1] + 1) * CHUNK + MARGIN, i0:(key[0] + 1) * CHUNK + MARGIN]
        sheet = sheet_of(window, model, sheets)
        for i, j in wanted[key]:
            out[(i, j)] = float(sheet[j - j0, i - i0]) if window[j - j0, i - i0] > 0 else None
    return out


def spikes(folder, window=None, land=None):
    """The spikes of the sheet: [(i, j, rise, reach, its neighbour's reach)], one per point standing SPIKE_LEAST or more over a joined
    water point beside it. `window` (i0, j0, i1, j1) limits the work to that part of the grid (MARGIN points more for the ramps). With
    `land` (the fine grid, rows by columns), doc["_overflow"] lists the dry points beside the water whose land lies OVER_LEAST or more
    under the sheet beside them, [(i, j, how far, reach)]: the water standing over its bank as a slab; doc["_beds_over"] the water points
    under their own bed."""
    doc, labels = load(folder)
    model = water_verdict.SheetModel(doc)
    j0 = i0 = 0
    if window is not None:
        i0, j0 = max(window[0] - MARGIN, 0), max(window[1] - MARGIN, 0)
        labels = labels[j0:window[3] + MARGIN + 1, i0:window[2] + MARGIN + 1]
        if land is not None:
            land = land[j0:window[3] + MARGIN + 1, i0:window[2] + MARGIN + 1]
    lab = labels.astype(np.int64)
    sheet = np.full(lab.shape, np.nan, np.float32)
    for y0, reach, height in water_verdict.sheet_bands(labels, doc):
        sheet[y0:y0 + reach.shape[0]] = np.where(reach > 0, height, np.nan)
    found = {}
    for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
        q = water_verdict._shifted(lab, dy, dx, 0)
        v = water_verdict._shifted(sheet, dy, dx, np.nan)
        ok = (lab > 0) & model.joined_with(lab, q)
        rise = np.where(ok, np.abs(sheet - v), 0.0)
        for j, i in zip(*np.nonzero(rise >= SPIKE_LEAST)):
            up = (j, i) if sheet[j, i] >= v[j, i] else (j + dy, i + dx)
            gi, gj = int(up[1] + i0), int(up[0] + j0)
            other = int(q[j, i]) if up == (j, i) else int(lab[j, i])
            if (gi, gj) not in found or found[(gi, gj)][2] < rise[j, i]:
                found[(gi, gj)] = (gi, gj, float(rise[j, i]), int(lab[up]), other)
    if land is not None:
        over = {}
        for j, i in zip(*np.nonzero((lab > 0) & (land - sheet >= BED_OVER))):
            over[(int(i + i0), int(j + j0))] = (int(i + i0), int(j + j0), float(land[j, i] - sheet[j, i]), int(lab[j, i]))
        beside = {}
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if not (dy or dx):
                    continue
                q = water_verdict._shifted(lab, dy, dx, 0)
                v = water_verdict._shifted(sheet, dy, dx, np.nan)
                how = np.where((lab == 0) & (q > 0), v - land, -np.inf)
                for j, i in zip(*np.nonzero(how >= OVER_LEAST)):
                    gi, gj = int(i + i0), int(j + j0)
                    if (gi, gj) not in beside or beside[(gi, gj)][2] < how[j, i]:
                        beside[(gi, gj)] = (gi, gj, float(how[j, i]), int(q[j, i]))
        doc["_overflow"] = sorted(beside.values(), key=lambda s: -s[2])
        doc["_beds_over"] = sorted(over.values(), key=lambda s: -s[2])
    return sorted(found.values(), key=lambda s: -s[2]), doc
