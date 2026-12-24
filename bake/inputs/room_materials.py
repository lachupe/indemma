"""The materials row of each room, as the overlay lays it: the one reader of a room's floor, state and culture words for every bake step that
takes them from the layer files (the desolation record, the roads, the room floors and the materials census, the road looks census).

resolve() reads every layer of overlay_defaults.DEFAULTS but the found layer in that order, lowest first, and a layer's `materials` of a room
replaces the lower layer's whole, as the game's merge does (room_facts/overlay.py layer(); merge_patch in src/shared/map/map_overlay.gd): a hand layer's one `state` is the room's state and its floor the room's floor, while a hand row with no floor
leaves the room none. A layer's file that is missing is refused, never read as no materials: what a step keeps by its inputs is not the
record when a layer is gone.

The layers are read as keyed_table reads them. resolve() takes the fields the bake steps use (READ) and which rooms a layer gives a materials
row at all, so a step is keyed by those and by no other part of the files: an edit of a wall wakes none, a layer's row that gains or loses its
materials wakes every step, since it replaces the row below. whole() hands the rows as the layers hold them, for the record of a room.
"""
from __future__ import annotations

from bake.shared import keyed_table, overlay_defaults

LAYERS = tuple(rel for rel in overlay_defaults.DEFAULTS if rel != overlay_defaults.FOUND)
READ = (("state",), ("culture",), ("floor",), ("how", "floor"))


def _layers(paths):
    for path in paths if paths is not None else [keyed_table.path_of(rel) for rel in LAYERS]:
        try:
            yield keyed_table.load(path)["rooms"]
        except FileNotFoundError as error:
            raise FileNotFoundError("the materials layer is missing: %s" % path) from error


def resolve(paths=None):
    """{overlay key: its materials row, the fields READ} of the rooms any layer gives one: the highest layer's, whole. `paths`: the layer files,
    lowest first (default LAYERS in the project)."""
    out = {}
    for rooms in _layers(paths):
        taken = keyed_table.columns(rooms, *(("materials", *field) for field in READ))
        for key in keyed_table.having(rooms, "materials"):
            out[key] = taken.get(key, {}).get("materials", {})
    return out


def whole(paths=None):
    """{overlay key: its materials row} as resolve() lays it, every field of the row."""
    out = {}
    for rooms in _layers(paths):
        out.update({key: row for key, row in keyed_table.column(rooms, "materials").items() if isinstance(row, dict)})
    return out
