#!/usr/bin/env python3
"""Space ids since FEAT.83's rekey (step 3, docs/tasks/archive/space-model/DESIGN.md 2.4 and 3.3), for the Python tools.

Every space has a `space:<slug>` id now; data/overlays/space_ids.json (written by FEAT.83's rekey, step 3) maps each id a
file wrote before the rekey to it. A layer of overlay schema 3 or older (pandora.json, the readings' layers, a user's
file) names its spaces by the old ids: read it through translate(), as the game does (SpaceSchema.translate_ids()). The
hand layer is data/overlays/layout_hand.json (spaces.json renamed), in schema 4: a room's place in its space is its
`local`, a space's main way its `front`.

    import space_ids
    space_ids.rekeyed("patch:mume:1399634")         # "space:moria"
    layer = space_ids.read_layer(path)              # a layer, its old ids read as the new
"""

import json
import os

import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import found_layer  # noqa: E402
ROOT = store_paths.ROOT
TABLE = os.path.join(ROOT, "data", "overlays", "space_ids.json")
HAND = "layout_hand.json"
SCHEMA = 4

_kept = {}


def table(path=TABLE):
    """{old id: new id}; {} where there is no table."""
    if path not in _kept:
        try:
            with open(path, encoding="utf-8") as handle:
                _kept[path] = json.load(handle).get("ids", {})
        except (OSError, ValueError):
            _kept[path] = {}
    return _kept[path]


def rekeyed(space, ids=None):
    """The id a space has now, for one a file wrote before the rekey; the id itself where the table has none."""
    ids = table() if ids is None else ids
    return ids.get(space, space)


def translate(layer, ids=None):
    """A layer of schema 3 or older, in place: every space id it names (a space's own, its `parent` and `taken_by`, the
    frame of a room's `position` and `size`, the space of its `local`) through the table. Returns the layer."""
    ids = table() if ids is None else ids
    if not ids or int(layer.get("schema", 0) or 0) >= SCHEMA or "found" in layer:
        return layer
    spaces = layer.get("spaces")
    if isinstance(spaces, dict):
        renamed = {}
        for space, entry in spaces.items():
            if isinstance(entry, dict):
                if isinstance(entry.get("parent"), str):
                    entry["parent"] = ids.get(entry["parent"], entry["parent"])
                if isinstance(entry.get("taken_by"), list):
                    entry["taken_by"] = [ids.get(other, other) if isinstance(other, str) else other for other in entry["taken_by"]]
            now = ids.get(space, space)
            if now in renamed and isinstance(renamed[now], dict) and isinstance(entry, dict):
                renamed[now].update(entry)
            else:
                renamed[now] = entry
        layer["spaces"] = renamed
    rooms = layer.get("rooms")
    if isinstance(rooms, dict):
        for entry in rooms.values():
            if not isinstance(entry, dict):
                continue
            for field in ("position", "size"):
                line = entry.get(field)
                if isinstance(line, dict) and isinstance(line.get("frame"), str):
                    line["frame"] = ids.get(line["frame"], line["frame"])
            local = entry.get("local")
            if isinstance(local, dict) and isinstance(local.get("space"), str):
                local["space"] = ids.get(local["space"], local["space"])
    return layer


def frame_of(entry):
    """The space a room's line places it in, schema 3 or 4: its `local`'s space, else its `position`'s frame; "" for the
    world."""
    local = entry.get("local") if isinstance(entry, dict) else None
    if isinstance(local, dict) and local.get("space"):
        return str(local["space"])
    position = entry.get("position") if isinstance(entry, dict) else None
    return str(position.get("frame", "")) if isinstance(position, dict) else ""


def anchor_of(entry, members=(), room=None, key=None, cell_of=None, targets_of=None):
    """A found space's way in as schema 3 said it, {room, side, to} by room keys, for an entry of schema 3 (its
    `anchor`) or 4 (its `front`, "<outside room> <direction>"): the room inside its `into`, else as the game takes it
    from the map (SpaceSchema.way_into()): of the rooms the way leads to (`targets_of(id, direction)`) among `members`
    (map ids, in their order), the one on the frame's base cell, else the member there, else the first. `room` maps a key
    to a map id, `key` an id to a key, `cell_of` an id to its MMapper cell; without them `to` is "". {} for none."""
    anchor = entry.get("anchor")
    if isinstance(anchor, dict):
        return anchor
    front = str(entry.get("front", ""))
    if not front:
        return {}
    outside, _, side = front.rpartition(" ")
    to = str(entry.get("into", ""))
    if not to and room and key and cell_of and targets_of:
        base = tuple((entry.get("frame") or {}).get("base") or ()) or None
        held = set(members)
        first = found = None
        for target in targets_of(room(outside), side) or ():
            if target in held:
                first = target if first is None else first
                if base and tuple(cell_of(target)) == base:
                    found = target
                    break
        if found is None and base:
            found = next((m for m in members if tuple(cell_of(m)) == base), None)
        if found is None:
            found = first
        to = key(found) if found is not None else ""
    return {"room": outside, "side": side, "to": to}


def read_layer(path, ids=None):
    """An overlay layer read, its old ids as the new (translate()); {} where it does not read."""
    try:
        if found_layer.is_found(path):
            layer = found_layer.load(path)
        else:
            with open(path, encoding="utf-8") as handle:
                layer = json.load(handle)
    except (OSError, ValueError):
        return {}
    return translate(layer, ids) if isinstance(layer, dict) else {}
