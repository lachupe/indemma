"""The hand's places of rooms (OverlayPositions.room_positions): each room's position, local place, size, scale, built floor and the
spots its exits stand at, as the overlay states them."""
from __future__ import annotations

import copy
import math

from bake.layout.map_state import HORIZONTAL


def finite_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)


def one(entry):
    found = {}
    if isinstance(entry.get("position"), dict):
        found = copy.deepcopy(entry["position"])
    for field in ("local", "size"):
        if isinstance(entry.get(field), dict):
            found[field] = copy.deepcopy(entry[field])
    if finite_number(entry.get("scale")):
        found["scale"] = float(entry["scale"])
    built = entry.get("built_floor")
    if isinstance(built, dict) or built is True:
        found["built_floor"] = True
    places = entry.get("place")
    if isinstance(places, dict):
        for side in HORIZONTAL:
            placed = places.get("exit:" + side)
            if isinstance(placed, dict) and isinstance(placed.get("at"), list) and len(placed["at"]) == 2:
                found.setdefault("exits_at", {})[side] = (float(placed["at"][0]), float(placed["at"][1]))
    return found


def room_positions(rooms):
    result = {}
    for rid, entry in rooms.items():
        if not isinstance(entry, dict):
            continue
        found = one(entry)
        if found or isinstance(entry.get("position"), dict):
            result[str(rid)] = found
    return result
