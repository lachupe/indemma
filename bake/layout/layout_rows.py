from __future__ import annotations

import array
import struct

from bake.shared import game_file

FIELDS, GROUNDS, OBJECTS = "fields", "grounds", "objects"
REFERENCE = "@"
CLASS = "class"
VALUE = "value"
SECTIONS = ("catalogue", "layout", "meta")
GROUNDS_FIELD = "layout/grounds"
WORLD_CELLS_FIELD = "layout/_world_cells"
NEIGHBOURS_FIELD = "layout/neighbours"
STORY_FIELD = "layout/story"
PACKED = ""
UNFINITE = {"nan": float("nan"), "inf": float("inf"), "-inf": float("-inf")}


def f32(number):
    try:
        return struct.unpack("<f", struct.pack("<f", number))[0]
    except OverflowError:
        return float("nan")


class NotNative(ValueError):
    pass


def _number(item):
    return UNFINITE[item] if isinstance(item, str) else float(item)


def _floats(items, single):
    numbers = [_number(item) for item in items]
    if single and all(number != number or f32(number) == number for number in numbers):
        return array.array("f", numbers)
    return array.array("d", numbers)


def _transform(v):
    return game_file.Transform(v[0], v[3], v[6], v[1], v[4], v[7], v[2], v[5], v[8], v[9], v[10], v[11])


TAGGED = {
    "i": lambda v, single: int(v),
    "n": lambda v, single: game_file.Name(v),
    "f": lambda v, single: _number(v),
    "v2": lambda v, single: game_file.Vec2(*v),
    "v2i": lambda v, single: game_file.Vec2i(*(int(n) for n in v)),
    "v3": lambda v, single: game_file.Vec3(*v),
    "v3i": lambda v, single: game_file.Vec3i(*(int(n) for n in v)),
    "v4": lambda v, single: game_file.Vec4(*v),
    "c": lambda v, single: game_file.Colour(*v),
    "r2": lambda v, single: game_file.Rect(*v),
    "t3": lambda v, single: _transform(v),
    "pb": lambda v, single: bytes(int(n) for n in v),
    "pc": lambda v, single: game_file.Colours(v),
    "pv2": lambda v, single: game_file.Vec2s(v),
    "pv3": lambda v, single: game_file.Vec3s(v),
    "ps": lambda v, single: game_file.Strings(v),
    "pi": lambda v, single: array.array("q", (int(n) for n in v)),
    "pf": _floats,
}


def _key(key):
    if isinstance(key, bool) or not isinstance(key, (str, int, game_file.Fixed)):
        raise NotNative("a dictionary key of kind %s" % type(key).__name__)
    return game_file.Int(key) if isinstance(key, int) else key


def native(node, objects, single=False):
    if isinstance(node, list):
        return [native(item, objects, single) for item in node]
    if not isinstance(node, dict):
        return node
    tag = node.get("#")
    if tag is None:
        if set(node) == {REFERENCE}:
            raise NotNative("a dictionary whose one key is %s, the form of an object's reference" % REFERENCE)
        return {key: native(item, objects, single) for key, item in node.items()}
    if tag == "d":
        return {_key(native(key, objects)): native(item, objects, single) for key, item in zip(node["k"], node["v"])}
    if tag == "o":
        number = int(node["id"])
        if number not in objects:
            row = objects[number] = {CLASS: node["c"]}
            for name, item in node["v"].items():
                if name in (CLASS,):
                    raise NotNative("an object's field named %s" % name)
                row[name] = native(item, objects)
        return {REFERENCE: number}
    if tag not in TAGGED:
        raise NotNative("a value tagged %s" % tag)
    return TAGGED[tag](node["v"], single)


def world_cells(tagged):
    if not isinstance(tagged, dict) or tagged.get("#") != "d":
        raise NotNative("the world's cells are no dictionary keyed by cell")
    cells, starts, rooms = array.array("i"), array.array("i", [0]), []
    for key, held in zip(tagged["k"], tagged["v"]):
        if not isinstance(key, dict) or key.get("#") != "v3i" or not all(isinstance(room, str) for room in held):
            raise NotNative("a world cell that is no Vector3i with its rooms' ids")
        cells.extend(int(n) for n in key["v"])
        rooms.extend(held)
        starts.append(len(rooms))
    return {"cells": cells, "starts": starts, "rooms": game_file.Strings(rooms)}


def neighbour_columns(state):
    section = state["room_rows"]
    rows = section["rooms"]
    sides = state["layout"].get("neighbours")
    count = int(state["rooms"])
    if native(section.get("rank_count"), {}) != count or len(rows) != count or len(state["room_ids"]) != count:
        raise NotNative("the room ranks and the layout disagree on the number of rooms")
    if not isinstance(sides, dict) or rows.keys() != sides.keys() or set(state["room_ids"]) != rows.keys():
        raise NotNative("the layout needs ordered neighbours and a room row for every room")
    ids = [""] * count
    numbers = {}
    for rid, record in rows.items():
        rank = native(record.get("k"), {})
        if type(rank) is not int or rank < 0 or rank >= count or ids[rank]:
            raise NotNative("room %s has missing, duplicated or invalid rank %r" % (rid, rank))
        ids[rank] = rid
        numbers[rid] = rank
    starts = array.array("i", [0])
    neighbours = array.array("i")
    for rid in ids:
        lists = sides[rid]
        if not isinstance(lists, list) or len(lists) != 4 or not all(isinstance(side, list) for side in lists):
            raise NotNative("room %s needs four ordered neighbour lists" % rid)
        for side in lists:
            for other in side:
                if not isinstance(other, str) or other not in numbers:
                    raise NotNative("room %s has an unknown neighbour %s" % (rid, other))
                neighbours.append(numbers[other])
            starts.append(len(neighbours))
    return {"room_ids": game_file.Strings(ids), "neighbour_starts": starts, "neighbours": neighbours}


def document(state):
    objects = {}
    fields = {}
    grounds = {}
    cells = world_cells({"#": "d", "k": [], "v": []})
    for section in SECTIONS:
        for name, value in state[section].items():
            field = "%s/%s" % (section, name)
            if field == NEIGHBOURS_FIELD:
                continue
            if field == STORY_FIELD:
                raise NotNative("the layout holds the story, heights.json a second time: the game reads heights.json itself (HeightStory.read)")
            if field == GROUNDS_FIELD:
                grounds = {room: native(record, objects, single=True) for room, record in value.items()}
            elif field == WORLD_CELLS_FIELD:
                cells = world_cells(value)
            else:
                fields[field] = {VALUE: native(value, objects)}
    head = {"rooms": int(state["rooms"]), "world_cells": cells, **neighbour_columns(state)}
    return head, {}, {
        FIELDS: _table(fields),
        GROUNDS: dict(_table(grounds), packed=PACKED),
        OBJECTS: _table({str(number): row for number, row in objects.items()}),
    }


def _table(records):
    keys = sorted(records)
    return {"rows": [records[key] for key in keys], "keys": {key: at for at, key in enumerate(keys)}, "defaults": "", "nested": {}}


def file_of(state):
    return game_file.rows_file(*document(state))
