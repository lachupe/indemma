from __future__ import annotations

import json
import os

from bake.ways.godot_json import reals

NAME = "front_stairs.json"
SCHEMA = 1


class NoStairs(ValueError):
    pass


def read(path):
    """{room: {direction: record}} of the edge step's front stairs file; none where the file is not one of SCHEMA."""
    if not os.path.isfile(path):
        raise NoStairs("no %s (the edge step's)" % path)
    with open(path, encoding="utf-8") as handle:
        return held(json.load(handle))


def held(doc):
    if not isinstance(doc, dict) or isinstance(doc.get("schema"), bool) or not isinstance(doc.get("schema"), (int, float)):
        return {}
    if int(doc["schema"]) != SCHEMA or not isinstance(doc.get("rooms"), dict):
        return {}
    return doc["rooms"]


def records_of(rooms, catalogue, rid):
    """The front stairs' records of a room, copied: its ends are theirs where the room is on the map and the records were made of a room
    of its name (the first record says whose)."""
    own = rooms.get(rid) or {}
    if rid not in catalogue.rooms or not own:
        return {}
    first = next(iter(own.values()))
    if str(first.get("room_name", "")) != catalogue.name(rid):
        return {}
    return reals(own)
