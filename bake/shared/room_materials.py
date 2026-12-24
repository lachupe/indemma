from __future__ import annotations

import os

from bake.shared import keyed_table, overlay_defaults
from bake.shared.common import PROJECT

OVERLAYS = os.path.join(PROJECT, "data", "overlays")
READINGS = "data/overlays/readings_materials.json"
HANDS = overlay_defaults.HAND_LAYERS
SPREAD = "data/overlays/place_culture.json"
LAYERS = tuple(rel for rel in overlay_defaults.DEFAULTS if rel == READINGS or rel in HANDS)


def said(fields=None, folder=OVERLAYS):
    merged = {}
    for rel in LAYERS:
        path = os.path.join(folder, os.path.basename(rel))
        try:
            rows = keyed_table.load(path)["rooms"]
        except FileNotFoundError as error:
            raise FileNotFoundError("a materials layer is missing: %s" % path) from error
        if fields is not None and rel == READINGS:
            taken = keyed_table.columns(rows, *(("materials",) + field for field in fields))
            merged.update({key: row["materials"] for key, row in taken.items()})
        else:
            held = keyed_table.column(rows, "materials")
            merged.update(_only({key: overlay_defaults.lay_materials(merged.get(key), value) for key, value in held.items()}, fields))
    return merged


def _only(materials, fields):
    if fields is None:
        return materials
    out = {}
    for key, value in materials.items():
        out[key] = {}
        for *outer, field in fields:
            held, into = value, out[key]
            for name in outer:
                held = held.get(name) or {}
            if field not in held:
                continue
            for name in outer:
                into = into.setdefault(name, {})
            into[field] = held[field]
    return out
