"""How a space's entry names its way in and its frame (SpaceIds: way_of, way_into, member_at, base_of, valid_frame, room_inside)."""
from __future__ import annotations

import math

POSITION_STOREYS = 64.0
REJECTED = "rejected"
AUTO = "auto"
AUTO_FIELDS = ("display", "icon", "scale")


def way_of(key):
    cut = key.rfind(" ")
    return (key[:cut], key[cut + 1:]) if cut > 0 else ("", "")


def is_rejected(entry):
    return isinstance(entry, dict) and str(entry.get("state", "")) == REJECTED


def hand_picks_rooms(entry):
    return isinstance(entry, dict) and ("rule" in entry or "rooms" in entry)


def without_auto(entry):
    return {k: v for k, v in entry.items() if not (k in AUTO_FIELDS and v == AUTO)}


def _whole(axis):
    if isinstance(axis, bool) or not isinstance(axis, (int, float)) or not math.isfinite(axis):
        return False
    return float(axis) == math.floor(axis)


def valid_frame(value):
    if not isinstance(value, dict) or "base" not in value or any(str(k) not in ("base", "toward") for k in value):
        return False
    base = value["base"]
    if not isinstance(base, list) or len(base) != 3 or not all(_whole(a) for a in base) or abs(float(base[2])) > POSITION_STOREYS:
        return False
    if "toward" not in value:
        return True
    toward = value["toward"]
    return isinstance(toward, list) and len(toward) == 3 and all(_whole(a) for a in toward) \
        and abs(int(toward[0])) + abs(int(toward[1])) == 1 and int(toward[2]) == 0


def base_of(frame):
    if isinstance(frame, dict) and valid_frame(frame):
        return tuple(int(a) for a in frame["base"])
    return None


def member_at(ordered, base, cell_of):
    if base is None:
        return ""
    for room in ordered:
        if cell_of(str(room)) == base:
            return str(room)
    return ""


def way_into(targets, members, ordered, base, cell_of):
    first = ""
    for target in targets:
        if str(target) not in members:
            continue
        if not first:
            first = str(target)
        if base is not None and cell_of(str(target)) == base:
            return str(target)
    return member_at(ordered, base, cell_of) or first


def room_inside(entry, targets, cell_of):
    members = entry.get("members", [])
    first = str(members[0]) if members else ""
    if isinstance(entry.get("into"), str) and entry["into"]:
        return entry["into"]
    base = base_of(entry.get("frame"))
    front = entry["front"] if isinstance(entry.get("front"), str) else ""
    if not front:
        return member_at(members, base, cell_of) or first
    held = {str(room) for room in members}
    room, side = way_of(front)
    return way_into(targets(room, side), held, members, base, cell_of) or first
