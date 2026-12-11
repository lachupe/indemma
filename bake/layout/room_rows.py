from __future__ import annotations

import os

from bake.layout import baked_layout, layout_rows
from bake.shared import game_file

OUT = "room_rows.bin"
SECTION = "room_rows"
ROOMS, FEET, PATHS = "rooms", "feet", "paths"
HEAD = ("rank_count", "paths_drawn")


def _table(records):
    keys = sorted(records)
    return {"rows": [records[key] for key in keys], "keys": {key: at for at, key in enumerate(keys)}, "defaults": "", "nested": {},
            "packed": game_file.DEFLATE}


def document(section):
    objects = {}
    native = {name: layout_rows.native(section.get(name) or {}, objects, single=True) for name in (ROOMS, FEET, PATHS)}
    if objects:
        raise layout_rows.NotNative("room rows hold no objects")
    head = {name: layout_rows.native(section.get(name, 0 if name == "rank_count" else False), objects) for name in HEAD}
    return head, {}, {name: _table(native[name]) for name in (ROOMS, FEET, PATHS)}


def file_of(state):
    return game_file.rows_file(*document(state.get(SECTION) or {}))


def read(tx):
    return {SECTION: baked_layout.read_section(tx, SECTION, (ROOMS, FEET, PATHS) + HEAD)}


def write(state, world):
    out = os.path.join(world, OUT)
    data = file_of(state)
    game_file.write_file(out, data)
    return out, data
