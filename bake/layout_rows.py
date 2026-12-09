from __future__ import annotations

import array
import struct

from bake import godot_variant as gv

FIELDS, GROUNDS, OBJECTS = "fields", "grounds", "objects"
GROUND_DEFAULTS = "ground"
REFERENCE = "@"
CLASS = "class"
VALUE = "value"
SECTIONS = ("catalogue", "layout", "meta")
GROUNDS_FIELD = "layout/grounds"
WORLD_CELLS_FIELD = "layout/_world_cells"
PACKED = ""
UNFINITE = {"nan": float("nan"), "inf": float("inf"), "-inf": float("-inf")}


def f32(number):
    return struct.unpack("<f", struct.pack("<f", number))[0]


NO_COLOUR = gv.Colour(f32(0x73 / 255.0), f32(0x79 / 255.0), f32(0x6c / 255.0), 1.0)
NO_FLOATS = array.array("f")
GROUND = {
    "w": False, "h": False, "x": False, "q": False, "st": False, "wg": False, "lo": False, "H": False, "O": False, "S": False,
    "g": 0.0, "f": 0.0, "e": 0.0, "s": 1.0, "mh": 0.0, "gt": 0, "tk": 0, "ts": 0, "dk": "",
    "gc": NO_COLOUR, "tt": NO_COLOUR, "tw": gv.Colour(0.0, 0.0, 0.0, 0.0),
    "rl": NO_FLOATS, "ed": NO_FLOATS, "ct": NO_FLOATS, "rf": None,
    "ac": [], "ab": [], "pc": [], "rg": [], "bg": [], "ls": [], "sp": [[], [], [], []], "gw": {}, "gr": {}, "rs": {},
    "cg": gv.Colours(), "cr": gv.Strings(), "ro": b"", "rc": None,
}
DEFAULTS = {GROUND_DEFAULTS: GROUND}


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
    return gv.Transform(v[0], v[3], v[6], v[1], v[4], v[7], v[2], v[5], v[8], v[9], v[10], v[11])


TAGGED = {
    "i": lambda v, single: int(v),
    "n": lambda v, single: gv.Name(v),
    "f": lambda v, single: _number(v),
    "v2": lambda v, single: gv.Vec2(*v),
    "v2i": lambda v, single: gv.Vec2i(*(int(n) for n in v)),
    "v3": lambda v, single: gv.Vec3(*v),
    "v3i": lambda v, single: gv.Vec3i(*(int(n) for n in v)),
    "v4": lambda v, single: gv.Vec4(*v),
    "c": lambda v, single: gv.Colour(*v),
    "r2": lambda v, single: gv.Rect(*v),
    "t3": lambda v, single: _transform(v),
    "pb": lambda v, single: bytes(int(n) for n in v),
    "pc": lambda v, single: gv.Colours(v),
    "pv2": lambda v, single: gv.Vec2s(v),
    "pv3": lambda v, single: gv.Vec3s(v),
    "ps": lambda v, single: gv.Strings(v),
    "pi": lambda v, single: array.array("q", (int(n) for n in v)),
    "pf": _floats,
}


def _key(key):
    if isinstance(key, bool) or not isinstance(key, (str, int, gv.Fixed)):
        raise NotNative("a dictionary key of kind %s" % type(key).__name__)
    return gv.Int(key) if isinstance(key, int) else key


def native(node, objects, single=False):
    if isinstance(node, list):
        return [native(item, objects, single) for item in node]
    if not isinstance(node, dict):
        return node
    tag = node.get("#")
    if tag is None:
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
    return {"cells": cells, "starts": starts, "rooms": gv.Strings(rooms)}


def document(state):
    objects = {}
    fields = {}
    grounds = {}
    cells = world_cells({"#": "d", "k": [], "v": []})
    for section in SECTIONS:
        for name, value in state[section].items():
            field = "%s/%s" % (section, name)
            if field == GROUNDS_FIELD:
                grounds = {room: native(record, objects, single=True) for room, record in value.items()}
            elif field == WORLD_CELLS_FIELD:
                cells = world_cells(value)
            else:
                fields[field] = {VALUE: native(value, objects)}
    head = {"rooms": int(state["rooms"]), "room_ids": gv.Strings(str(room) for room in state["room_ids"]), "world_cells": cells}
    return head, DEFAULTS, {
        FIELDS: _table(fields),
        GROUNDS: dict(_table(grounds), defaults=GROUND_DEFAULTS, packed=PACKED),
        OBJECTS: _table({str(number): row for number, row in objects.items()}),
    }


def _table(records):
    keys = sorted(records)
    return {"rows": [records[key] for key in keys], "keys": {key: at for at, key in enumerate(keys)}, "defaults": "", "nested": {}}


def file_of(state):
    return gv.rows_file(*document(state))
