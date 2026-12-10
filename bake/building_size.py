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

import functools
import json
import os

from bake.inputs import folk
from bake.shared.grid import CELL_UNITS as CELL
from bake.shared.paths import ROOT

NEAR_SHARE = 0.8                       # the user's "about 0.8 of the room in every direction"
TALLEST = NEAR_SHARE * CELL            # 12.8 units: "in every direction", upward too
PLOT = (CELL, CELL)                    # a whole cell: the side line's length, the depth beyond it
STOREY_RATIOS = (3.3, 5.5)             # a model this many times as tall as its door has 2, then 3 storeys (one storey with its roof
                                       # stands 2.0-3.1 doors tall: cabins, huts, barns, hobbit houses; two 3.35-4.7: Village_Timber,
                                       # Timbered_House, Old_Mill, Tudor_Cottage, House_Ruined, Dark_Chapel, the tall elven house;
                                       # the elven cottage, 4.08 doors under its tall roof, is the elven house's 1-storey piece by hand,
                                       # FIX.797: test_entrance_fronts HAND_READ)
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


@functools.lru_cache(maxsize=None)
def _records(path=PIECES):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle).get("pieces") or {}


@functools.lru_cache(maxsize=None)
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
