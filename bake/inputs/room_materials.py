"""The materials row of each room, as the overlay lays it: the one reader of a room's floor, state and culture words for every bake step that
takes them from the layer files (the desolation record, the roads, the room floors and the materials census, the road looks census).

resolve() reads every layer of overlay_defaults.DEFAULTS but the found layer in that order, lowest first, and a layer's `materials` of a room
replaces the lower layer's whole, as the merge does (room_facts/overlay.py layer(); the game's OverlayMerge.merge_layer): a hand layer's one
`state` is the room's state and its floor the room's floor, while a hand row with no floor leaves the room none. A layer's file that is missing
is refused, never read as no materials: what a step keeps by its inputs is not the record when a layer is gone.

The layers are read as keyed_table reads them, so a step that calls resolve() is keyed by the `materials` of each room of each layer it read
and by no other part of those files.
"""
from __future__ import annotations

from bake.shared import keyed_table, overlay_defaults

LAYERS = tuple(rel for rel in overlay_defaults.DEFAULTS if rel != overlay_defaults.FOUND)


def resolve(paths=None):
    """{overlay key: its materials row} of the rooms any layer gives one: the highest layer's, whole. `paths`: the layer files, lowest first
    (default LAYERS in the project)."""
    out = {}
    for path in paths if paths is not None else [keyed_table.path_of(rel) for rel in LAYERS]:
        try:
            rooms = keyed_table.load(path)["rooms"]
        except FileNotFoundError as error:
            raise FileNotFoundError("the materials layer is missing: %s" % path) from error
        for key, row in keyed_table.column(rooms, "materials").items():
            if isinstance(row, dict):
                out[key] = row
    return out
