from __future__ import annotations

import copy

LAYOUT_NAMED = "named"
SCHEMA = 4
SCHEMA_V3 = 3
GROUPS = ("terrain", "regions", "areas", "rooms", "spaces")
LAYOUT_OVER = "over"
AUTO = "auto"
AUTO_FIELDS = ("display", "icon", "scale")


def without_auto(entry):
    result = entry
    for field in AUTO_FIELDS:
        value = entry.get(field)
        if isinstance(value, str) and value == AUTO:
            if result is entry:
                result = copy.deepcopy(entry)
            result.pop(field, None)
    return result


def entrance_display(entrance):
    if "display" in entrance:
        return str(entrance["display"])
    if "icon" in entrance or "model" in entrance:
        return "portal"
    return "rule" if "at" in entrance or "facing" in entrance else "plain"


def empty():
    return {"schema": SCHEMA, "world": "mume", "terrain": {}, "regions": {}, "areas": {}, "rooms": {}, "spaces": {}}


def is_found(candidate):
    return isinstance(candidate.get("found"), dict)
