from __future__ import annotations

import math

from bake.layout_py.godot_values import PackedStringArray, Vector3i
from bake.shared import keys

POSITION_STOREYS = 64.0
REJECTED = "rejected"


def is_rejected(entry):
    return isinstance(entry, dict) and str(entry.get("state", "")) == REJECTED


def way_of(key):
    cut = key.rfind(" ")
    if cut <= 0:
        return PackedStringArray(["", ""])
    return PackedStringArray([key[:cut], key[cut + 1:]])


def way_into(targets, members, ordered, base, cell_of):
    first = ""
    for target in targets:
        if str(target) not in members:
            continue
        if not first:
            first = str(target)
        if isinstance(base, Vector3i) and cell_of(str(target)) == base:
            return str(target)
    at_base = member_at(ordered, base, cell_of)
    return at_base if at_base else first


def member_at(ordered, base, cell_of):
    if not isinstance(base, Vector3i):
        return ""
    for room in ordered:
        if cell_of(str(room)) == base:
            return str(room)
    return ""


def base_of(frame):
    if isinstance(frame, dict) and valid_frame(frame):
        base = frame["base"]
        return Vector3i(int(base[0]), int(base[1]), int(base[2]))
    return None


def room_inside(entry, targets, cell_of):
    members = entry.get("members", [])
    first = str(members[0]) if members else ""
    if isinstance(entry.get("into"), str) and entry["into"]:
        return str(entry["into"])
    base = base_of(entry.get("frame"))
    front = str(entry["front"]) if isinstance(entry.get("front"), str) else ""
    if not front:
        at_base = member_at(members, base, cell_of)
        return at_base if at_base else first
    held = {str(room): True for room in members}
    way = way_of(front)
    found = way_into(targets(way[0], way[1]), held, members, base, cell_of)
    return found if found else first


def _number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def _whole(axis):
    return _number(axis) and math.isfinite(float(axis)) and float(axis) == math.floor(float(axis))


def valid_frame(value):
    if not isinstance(value, dict) or "base" not in value:
        return False
    if any(str(key) not in ("base", "toward") for key in value):
        return False
    base = value["base"]
    if not isinstance(base, list) or len(base) != 3 or not all(_whole(axis) for axis in base) or abs(float(base[2])) > POSITION_STOREYS:
        return False
    if "toward" not in value:
        return True
    toward = value["toward"]
    return isinstance(toward, list) and len(toward) == 3 and all(_whole(axis) for axis in toward) \
        and abs(int(toward[0])) + abs(int(toward[1])) == 1 and int(toward[2]) == 0


def stored_key(key):
    return ":" in key and not key.startswith(keys.SERVER_PREFIX)


def bound_key(key, catalogue):
    if catalogue is None or not stored_key(key):
        return key
    return catalogue.room_of_key(key) or key


def map_space_id(space, translate):
    cut = space.find(":")
    if cut <= 0:
        return space
    rest, suffix = space[cut + 1:], ""
    mark = rest.rfind("#")
    if mark >= 0 and _valid_int(rest[mark + 1:]):
        rest, suffix = rest[:mark], rest[mark:]
    return space[:cut + 1] + ">".join(translate(part) for part in rest.split(">")) + suffix


def _valid_int(text):
    body = text[1:] if text[:1] in ("+", "-") else text
    return body.isdigit() and body.isascii()


def bound_space_id(space, catalogue):
    return map_space_id(space, lambda part: bound_key(part, catalogue))


def way_key(room, direction):
    return "%s %s" % (room, direction)
