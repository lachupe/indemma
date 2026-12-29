from __future__ import annotations

import json
import os

from bake.shared import code_ran, keyed_table
from bake.shared.paths import ROOT

DATA = os.path.join(ROOT, "data", "props", "aloft_tree.json")
FRAMES = os.path.join(ROOT, "data", "house_kit", "mallorn_frames.json")
FLET = "flet"
BESIDE = ((1, 0), (-1, 0), (0, 1), (0, -1))


def settings(path=DATA):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def installed_model(path=DATA, pieces=None):
    name = str(settings(path).get("model") or "")
    rows = keyed_table.load(keyed_table.path_of(keyed_table.PIECES))["pieces"] if pieces is None else pieces
    return name if name and rows.get(name) else ""


@code_ran.memo()
def kit_flets(path=FRAMES):
    """The rooms the client draws as flets of the city's own kit (MallornFlet): deck, arms and rail, no canopy of the bake."""
    with open(path, encoding="utf-8") as handle:
        return frozenset(json.load(handle)["flets"])


@code_ran.memo()
def laid_rooms(path=FRAMES):
    """The rooms whose floor and walls the client draws as parts of a dressed city (MallornFrames.laid()): no piece of the bake on their sides."""
    with open(path, encoding="utf-8") as handle:
        return frozenset(json.load(handle)["laid"])


@code_ran.memo()
def walled_rooms(path=DATA):
    """The ground rooms whose standing parts are their own wall (`replaces` names fence_run): no piece of the bake on their sides."""
    rows = settings(path).get("ground_stands", {}).values()
    return frozenset(str(row["room"]) for row in rows if "fence_run" in row.get("replaces", ()))


@code_ran.memo()
def walled_rings(path=DATA):
    """{walled room: the radius of its clearing's paved ring}: nothing of a closed side stands inside it."""
    rows = settings(path).get("ground_stands", {}).values()
    return {str(row["room"]): float(row["clearing"]["ring"]) for row in rows if "fence_run" in row.get("replaces", ()) and "ring" in row.get("clearing", {})}


def self_walled():
    return laid_rooms() | walled_rooms()


@code_ran.memo()
def screened_flets(path=FRAMES):
    """The flets the client closes with the city's own screens, a gap left at each way (MallornFlet): the screen is the wall a door hangs in."""
    with open(path, encoding="utf-8") as handle:
        return frozenset(rid for rid, row in json.load(handle)["flets"].items() if row.get("rail") == "screen")


@code_ran.memo()
def screen_opening(path=FRAMES):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)["screen_opening"]


def found_aloft(path=None):
    from bake.shared import found_layer
    return _found_at(path or found_layer.PATH)


@code_ran.memo()
def _found_at(path):
    from bake.inputs.spaces import found_part
    return frozenset(str(r) for r in found_part(path)["bake"].get("aloft") or ())


def lone(rid, aloft, cell_of):
    if rid not in aloft:
        return False
    here = cell_of(rid)
    if here is None:
        return False
    taken = {tuple(int(v) for v in at) for at in (cell_of(other) for other in aloft if other != rid) if at is not None}
    x, y, z = (int(v) for v in here)
    near = [(x + dx, y + dy, z) for dx, dy in BESIDE] + [(x, y, z - 1), (x, y, z + 1)]
    return not any(at in taken for at in near)


@code_ran.memo()
def model_now(path=DATA):
    return installed_model(path)


@code_ran.memo()
def kept_areas(path=DATA):
    return frozenset(str(area) for area in settings(path).get("kept_areas") or ())


def tree_model(rid, aloft, cell_of, area_of, model=None, kept=None):
    name = model_now() if model is None else model
    kept = kept_areas() if kept is None else kept
    if not name or str(area_of(rid) or "") in kept:
        return ""
    return name if lone(str(rid), aloft, cell_of) else ""


def platform_of(model, path=DATA):
    return float(settings(path).get("platform") or 0.0) if model else 0.0
