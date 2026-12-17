"""How big a building front's model is drawn near (FIX.797 slice 2, ADR 0215 section 1; the user: "take about 0.8 of the room in every
direction when we get up close", "visibly obvious that you cannot pass there", "it is very important to improve the looks when zoomed in").

One pure function, near_size(): the model's own made bounds, uniform scale, the least of
    s_plot = 0.8 of its plot both ways (NEAR_SHARE; a whole cell 16 x 16, a room the layout made smaller its plate's part),
    s_tall = its storeys' height for its folk (storeys x storey + rise), never over 0.8 of a room upward (TALLEST),
    s_door = its folk's tallest door over the model's own measured door (only where a door is measured).
A small building still reads small: its door is big against its body, so the door stops it early. The ratio between kinds comes
out of the models, with no table by kind. The land still has its say after (building_fronts.seat() SHRINK, slide, inside).

The model's facts come from its catalogue row (data/props/imported_pieces.json, by piece or by its file): made `width`, `depth`,
`height`, its door (`gem.doors`, measured once from the front elevation) and its `folk`; its storeys are measured from the same
row (storeys_over_door(): how tall the model stands over its door). The folk's numbers are data/folk_sizes.json's (bake/inputs/folk.py).
Owner of facts.json building.size; building_fronts.fit_models() and entrance_fronts.fit_fronts() / extra_fronts() call it."""
from __future__ import annotations

import json
import math
import os

import numpy as np

from bake.inputs import folk
from bake.shared.grid import CELL_UNITS as CELL
from bake.shared.paths import ROOT
from bake.shared import code_ran, glb

NEAR_SHARE = 0.8
TALLEST = NEAR_SHARE * CELL
PLOT = (CELL, CELL)
STOREY_RATIOS = (3.3, 5.5)
PIECES = os.path.join(ROOT, "data", "props", "imported_pieces.json")


def storeys_over_door(height, door_height):
    """How many storeys a model `height` tall over a door `door_height` tall stands (STOREY_RATIOS), 1 with no door. Pure."""
    if not door_height or door_height <= 0:
        return 1
    ratio = float(height) / float(door_height)
    return 1 + sum(1 for r in STOREY_RATIOS if ratio >= r)


def near_size(made, door_height=None, storeys=1, folk_word="", plot=PLOT):
    """(width, depth, tall) units of a model made `made` (x across, y tall, z deep) drawn near: uniform scale, the least of 0.8 of the
    plot both ways, its storeys' height for `folk_word` (and TALLEST), its folk's tallest door over `door_height` (its own measured door
    at made size; None: no door rule). Never stretched; never larger than the rule, and nothing enlarges a model past it. Pure."""
    w, h, d = (max(float(v), 0.001) for v in made)
    size = folk.size_of(folk_word)
    s_plot = min(NEAR_SHARE * float(plot[0]) / w, NEAR_SHARE * float(plot[1]) / d)
    s_tall = min(TALLEST, max(int(storeys), 1) * size["storey"] + size["rise"]) / h
    s_door = size["door_tall"][1] / float(door_height) if door_height else float("inf")
    s = min(s_plot, s_tall, s_door)
    return round(w * s, 2), round(d * s, 2), round(h * s, 2)


def plot_of(front, plates):
    """(along, beyond) units of the plot a front stands on: its door room's side line (the plate's `part` across that side, a whole cell
    where the layout made it none) and a cell beyond it. Pure."""
    part = ((plates or {}).get(str(front.get("room"))) or {}).get("part") or (CELL, CELL)
    along = float(part[0]) if front.get("side") in ("n", "s") else float(part[1])
    return along, CELL


@code_ran.memo()
def _records(path=PIECES):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle).get("pieces") or {}


@code_ran.memo()
def _by_path(path=PIECES):
    return {str(r.get("path")): name for name, r in _records(path).items() if r.get("path")}


def facts_of(piece="", model_path="", recs=None):
    """{made: (w, h, d), door: its door's height at made size or None, storeys, folk} of a catalogue row, named by `piece` or by its file
    `model_path`; {} where none is catalogued (the caller keeps its own fit). Pure but for reading the catalogue."""
    recs = _records() if recs is None else recs
    name = piece or (_by_path().get(str(model_path), "") if recs is None or recs is _records() else
                     next((n for n, r in recs.items() if r.get("path") == model_path), ""))
    rec = recs.get(name) or {}
    if not all(float(rec.get(k) or 0.0) > 0.0 for k in ("width", "depth", "height")):
        return {}
    doors = (rec.get("gem") or {}).get("doors") or ()
    door = float(doors[0]["height"]) if doors and float(doors[0].get("height") or 0.0) > 0.0 else None
    made = (float(rec["width"]), float(rec["height"]), float(rec["depth"]))
    return {"made": made, "door": door, "storeys": storeys_over_door(made[1], door), "folk": str(rec.get("folk") or "")}


def near_of(facts, folk_word, plot, measured=None):
    """near_size() of a catalogued model (`facts`, facts_of()) for the site's people `folk_word` (else the model's own folk), on `plot`.
    `measured`: the file's own bounds (x, y, z) where they differ from the catalogue's made size; its door scales with it. Pure."""
    made = facts["made"]
    door = facts["door"]
    if measured:
        k = float(measured[1]) / made[1] if made[1] > 0 else 1.0
        made, door = tuple(float(v) for v in measured), (door * k if door else None)
    return near_size(made, door, facts["storeys"], folk.folk_of(folk_word) or facts["folk"], plot)


WALL_OUT = 0.9
HOUSE_TALLEST = folk.size_of("")["one_storey"]


def named_fit(across, deep, size):
    """The one scale a named house model of `size` (x, y, z) stands at over a drawn box `across` by `deep` (its front's way): alike every
    way, inside the box, no taller than HOUSE_TALLEST (ADR 0425; SmialModel.named_fit())."""
    sx, sy, sz = size
    return min(across / sx, deep / sz, HOUSE_TALLEST / sy if sy > 0 else math.inf)


def drawn_box(rects):
    """(west, south, east, north) in room units of the union of `rects` (in cells): the box a named house model fits (named_fit())."""
    return (min(r[0] for r in rects) * CELL, min(r[1] for r in rects) * CELL, max(r[2] for r in rects) * CELL, max(r[3] for r in rects) * CELL)
BOUNDS = {}
READ = None


def model_size(path):
    """Transformed (x, y, z) size of a GLB scene, or None for a scene without geometry."""
    if READ is not None:
        READ.add(("size", path))
    return glb.measure(os.path.join(ROOT, str(path).removeprefix("res://")), path, BOUNDS, _scene_size)


def _scene_size(doc):
    lo, hi = np.full(3, np.inf), np.full(3, -np.inf)
    scene = doc["scenes"][doc.get("scene", 0)]
    stack = [(i, np.eye(4)) for i in scene.get("nodes", ())]
    while stack:
        i, parent = stack.pop()
        n = doc["nodes"][i]
        m = parent @ node_matrix(n)
        for prim in doc["meshes"][n["mesh"]]["primitives"] if "mesh" in n else ():
            acc = doc["accessors"][prim["attributes"]["POSITION"]]
            for c in np.array(np.meshgrid(*zip(acc["min"], acc["max"]))).T.reshape(-1, 3):
                q = m @ np.append(c, 1.0)
                lo, hi = np.minimum(lo, q[:3]), np.maximum(hi, q[:3])
        stack.extend((c, m) for c in n.get("children", ()))
    if (lo == np.inf).all():
        return None
    if not (hi > lo).all():
        raise ValueError("building model has no three-dimensional bounds")
    return tuple(float(v) for v in hi - lo)


def node_matrix(n):
    """The glTF node `n`'s local matrix (its `matrix`, else translation, rotation and scale)."""
    if "matrix" in n:
        return np.array(n["matrix"], float).reshape(4, 4).T
    x, y, z, w = n.get("rotation", (0.0, 0.0, 0.0, 1.0))
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m = np.eye(4)
    m[:3, :3] = r * np.array(n.get("scale", (1.0, 1.0, 1.0)), float)
    m[:3, 3] = n.get("translation", (0.0, 0.0, 0.0))
    return m
