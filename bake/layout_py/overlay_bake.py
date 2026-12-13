"""OverlayBake (bake/layout/overlay_bake.gd): the game's merged overlay of a laid-out map, overlay.var (OverlayCompiled.FILE), the state
FileAccess.store_var() writes of it in Godot's compressed file, byte for byte as Godot writes it (4 KiB blocks)."""
from __future__ import annotations

import array
import os

from bake.layout_py import godot_values as gv
from bake.shared import game_file, godot_bytes

VERSION = 4
FILE = "overlay.var"
PROPS_PATH = "res://data/overlays/props.json.gz"


class NotNative(TypeError):
    pass


def stable_path(path, props_path=""):
    return PROPS_PATH if props_path and path == props_path else path


def state_of(overlay, catalogue, props_path=""):
    held = overlay.props
    ids = game_file.Typed(sorted(str(rid) for rid in catalogue.props["rooms"]), godot_bytes.STRING)
    return {"version": VERSION, "room_ids": ids, "data": held["data"], "sources": [stable_path(path, props_path) for path in held["sources"]],
            "found": held["found"], "found_land": held["found_land"], "unplaced": held["unplaced"], "warnings": list(held["warnings"]),
            "provenance_index": held["provenance_index"], "provenance_paths": [stable_path(path, props_path) for path in held["provenance_paths"]]}


def native(value):
    if value is None or isinstance(value, (bool, int, float, str)):
        return value
    if isinstance(value, game_file.Typed):
        return game_file.Typed((native(item) for item in value), value.kind)
    if isinstance(value, gv.PackedInt32Array):
        return array.array("i", value)
    if isinstance(value, dict):
        return {key: native(item) for key, item in value.items()}
    if isinstance(value, list) and type(value) is list:
        return [native(item) for item in value]
    raise NotNative("overlay.var holds no %s" % type(value).__name__)


def file_bytes(overlay, catalogue, props_path=""):
    encoded = game_file.encode(native(state_of(overlay, catalogue, props_path)), native=True)
    return godot_bytes.godot_stored(encoded)


def write(overlay, catalogue, folder, props_path=""):
    return godot_bytes.write_file(os.path.join(folder, FILE), file_bytes(overlay, catalogue, props_path))
