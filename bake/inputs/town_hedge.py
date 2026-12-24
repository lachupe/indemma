"""A town's own great hedge: the `hedge` of a space's `earthworks` (data/overlays/layout_hand.json), its one reader. Its `lines` are cells of the
space's frame, x east and y north, a cell's middle at its number: the first runs round the town and closes over the stated wall between its
two ends, every other is an arm of it. The hedge walks each line as a soft curve that wanders a little; `gap` metres stay open where a way crosses
it. `height` and `width` are its size, `bank` the turf it stands on, `pieces` the installed models it is laid of (data/props/imported_pieces.json)."""
from __future__ import annotations

import math
import os
from itertools import pairwise

import numpy as np

from bake.inputs import earthworks_spec
from bake.shared import grid, hand_layer_files, keyed_table
from bake.shared.noise import value_noise

CELL = grid.CELL_UNITS
KEYS = ("height", "width", "bank", "gap", "pieces", "lines")
SIZES = {"height": (1.0, 9.0), "width": (0.5, 9.0), "bank": (0.0, 2.0), "gap": (2.0, CELL)}
ASSETS, MODEL = "res://assets/", ".glb"
STEP = 0.5
WANDER, WANDER_LENGTH, WANDER_END = 0.9, 17.0, 4.0


def read(overlays_dir=hand_layer_files.OVERLAYS):
    """{space: its hedge} of the hand's layout, each piece as its file under assets/."""
    out = {}
    pieces = None
    for space, works in earthworks_spec.read(overlays_dir).items():
        if "hedge" not in works:
            continue
        why = fault(works["hedge"])
        if why:
            raise ValueError("%s: %s" % (space, why))
        pieces = pieces if pieces is not None else keyed_table.load(keyed_table.path_of(keyed_table.PIECES))["pieces"]
        out[space] = dict(works["hedge"], pieces=[_file(space, name, pieces) for name in works["hedge"]["pieces"]])
    return out


def files(overlays_dir=hand_layer_files.OVERLAYS):
    return sorted({os.path.normpath(file) for hedge in read(overlays_dir).values() for file in hedge["pieces"]})


def _file(space, name, pieces):
    path = str((pieces.get(name) or {}).get("path") or "")
    if not path.startswith(ASSETS) or not path.endswith(MODEL):
        raise ValueError("%s: its hedge names %r, no installed piece" % (space, name))
    return path[len(ASSETS):-len(MODEL)]


def _number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(float(value))


def fault(hedge):
    """Why a stated hedge is refused ("" when sound)."""
    if not isinstance(hedge, dict) or set(hedge) != set(KEYS):
        return "hedge is not {%s}" % ", ".join(KEYS)
    for key, (least, most) in SIZES.items():
        if not _number(hedge[key]) or not least <= float(hedge[key]) <= most:
            return "hedge %s is not a length from %g to %g" % (key, least, most)
    if not isinstance(hedge["pieces"], list) or not hedge["pieces"] or not all(isinstance(name, str) and name for name in hedge["pieces"]):
        return "hedge pieces names no piece"
    lines = hedge["lines"]
    if not isinstance(lines, list) or not lines:
        return "hedge lines is not a list of lines"
    for line in lines:
        if not isinstance(line, list) or len(line) < 2 or any(not isinstance(p, list) or len(p) != 2 or not all(map(_number, p)) for p in line):
            return "a hedge line is not a list of [x, y] pairs"
        if any(math.dist(a, b) * CELL < STEP for a, b in pairwise(line)):
            return "a hedge line stands still"
    return ""


def curve(line):
    """The walk of one stated line in lattice cells, a point about every STEP metres: through its points without corners, wandering up to half of WANDER
    metres to either side but at its ends."""
    p = np.array([(float(x) + 0.5, float(y) + 0.5) for x, y in line])
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        t0, t1 = 0.0, math.dist(a, b) ** 0.5
        t2 = t1 + math.dist(b, c) ** 0.5
        t3 = t2 + math.dist(c, d) ** 0.5
        t = np.linspace(t1, t2, max(2, math.ceil(math.dist(b, c) * CELL / STEP) + 1))[:, None]
        ab, bc, cd = ((t1 - t) * a + (t - t0) * b) / (t1 - t0), ((t2 - t) * b + (t - t1) * c) / (t2 - t1), ((t3 - t) * c + (t - t2) * d) / (t3 - t2)
        abc, bcd = ((t2 - t) * ab + (t - t0) * bc) / (t2 - t0), ((t3 - t) * bc + (t - t1) * cd) / (t3 - t1)
        at = ((t2 - t) * abc + (t - t1) * bcd) / (t2 - t1)
        out.append(at if i == len(p) - 3 else at[:-1])
    at = np.vstack(out)
    far = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(at, axis=0).T))]) * CELL
    ahead = np.gradient(at, axis=0)
    ahead /= np.hypot(*ahead.T)[:, None]
    held = np.clip(np.minimum(far, far[-1] - far) / WANDER_END, 0.0, 1.0)
    aside = (value_noise(at[:, 0] * CELL / WANDER_LENGTH, at[:, 1] * CELL / WANDER_LENGTH) - 0.5) * WANDER * held / CELL
    return at + np.stack([-ahead[:, 1], ahead[:, 0]], axis=1) * aside[:, None]


def curves(hedge):
    return [curve(line) for line in hedge["lines"]]

