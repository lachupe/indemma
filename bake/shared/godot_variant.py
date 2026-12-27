"""The world pack's one writer of Godot-binary twins (FEAT.519, ADR 0262): a JSON bake output's value in Godot's binary
Variant encoding, so the game reads it with FileAccess.get_var() instead of parsing JSON.

The files of a bake folder are written and checked by bake/shared/game_rows.py (python3 -m bake.shared.game_rows twin | check): it knows which of
them are tables of records (row files, written by bake/shared/game_file.py) and writes a twin here for every other. This module never holds
the row file's encoder, so a step that writes only twins does not move with it.

Only the kinds JSON gives are written: null, bool, number, string, array, dictionary. Every number is a FLOAT, as Godot's
JSON.parse() gives every number, so the value read is the one the JSON parse gave and the readers' code is unchanged. The bytes and
the compressed file are bake/shared/godot_bytes.py's; inside the file, store_var()'s layout: the encoded length, then the encoding.

The twin of NAME.json or NAME.json.gz is NAME.var in the same folder (twin_name()). src/shared/map/world_pack.gd is its one
reader; tests/test_world_pack_twins.py forbids parsing these files' JSON in src/.
"""
from __future__ import annotations

import gzip
import json
import math
import os

from bake.shared import godot_bytes

SUFFIX = ".var"

TWINNED = (
    "world.json", "heights.json", "massifs.json", "sea_mask.json", "surface.json", "water.json",
    "edges.json.gz", "ways.json.gz", "people.json", "play_zones.json", "people_floors.json", "room_floors.json", "mouth_seats.json", "front_stairs.json",
    "rooms.json.gz", "side_banks.json",
)


def twin_name(name: str) -> str:
    """NAME.json / NAME.json.gz -> NAME.var: a trailing .gz, then a trailing .json, taken off (WorldPack.twin_of())."""
    base = os.path.basename(name)
    base = base[:-3] if base.endswith(".gz") else base
    base = base[:-5] if base.endswith(".json") else base
    return base + SUFFIX


def twin_path(path: str) -> str:
    return os.path.join(os.path.dirname(path), twin_name(path))


def whole_numbers(value):
    """JsonFile.whole_numbers(): a copy with every exactly whole finite float below 9e15 an int."""
    if isinstance(value, float):
        return int(value) if math.isfinite(value) and value == round(value) and abs(value) < 9.0e15 else value
    if isinstance(value, dict):
        return {key: whole_numbers(item) for key, item in value.items()}
    if isinstance(value, list):
        return [whole_numbers(item) for item in value]
    return value


def encode(value) -> bytes:
    out: list = []
    godot_bytes.walk(value, out)
    return b"".join(out)


def file_bytes(value) -> bytes:
    """A twin's bytes: FileAccess.store_var(value) in a compressed file."""
    return godot_bytes.stored(encode(value))


def json_value(path: str):
    """The value of the JSON file at `path`; a .gz one is unpacked (the plain one through bake/shared/paths.py read_json, the one reader)."""
    if path.endswith(".gz"):
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            return json.load(handle)
    from bake.shared import paths
    return paths.read_json(path)


def write_twin(path: str, value=None, into=None) -> str:
    """Writes the twin of the JSON file `path` (its value `value` when the caller has it, else read from `path`), beside it (or in the
    folder `into`) and renamed into place. Returns the twin's path."""
    if value is None:
        value = json_value(path)
    return godot_bytes.write_file(os.path.join(into, twin_name(path)) if into else twin_path(path), file_bytes(value))


def twin_all(folder: str, skip=(), into=None) -> list:
    """The twin of every TWINNED file `folder` holds whose name is not in `skip` (bake/shared/game_rows.py passes its row files, which it
    writes itself), beside it or in the folder `into`; the twins written."""
    return [write_twin(os.path.join(folder, name), into=into) for name in TWINNED
            if name not in skip and os.path.exists(os.path.join(folder, name))]


def twin_holds(path: str) -> bool:
    target = twin_path(path)
    if not os.path.exists(target):
        return False
    with open(target, "rb") as handle:
        return handle.read() == file_bytes(json_value(path))
