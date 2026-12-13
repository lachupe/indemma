from __future__ import annotations

import copy

from bake.layout_py import godot_math as gm
from bake.layout_py import space_ids
from bake.layout_py.godot_values import Vector2

UNITS = 16.0
MAIN_WAY = "front"
OFFSET = "offset"
LOOK_DOOR = "door"


def hand_picks_rooms(entry):
    return isinstance(entry, dict) and ("rule" in entry or "rooms" in entry)


def front_room(record):
    return str(record.get("front", {}).get("room", ""))


def front_into(record):
    return str(record.get("front", {}).get("to", ""))


def front_said(entry):
    if not isinstance(entry.get("portals"), dict):
        return {}
    portals = entry["portals"]
    said = portals.get(str(entry["front"])) if isinstance(entry.get("front"), str) and entry["front"] else None
    main = portals.get(MAIN_WAY)
    if not isinstance(main, dict):
        return said if isinstance(said, dict) else {}
    if not isinstance(said, dict):
        return main
    both = dict(said)
    both.update(main)
    return both


def says_display(entry):
    return "display" in entry or str(front_said(entry).get("look", "")) == LOOK_DOOR


def said_fit(entry):
    portal = front_said(entry)
    fit = {}
    if isinstance(portal.get("at"), list):
        fit["cell_at"] = list(portal["at"])
    if isinstance(portal.get(OFFSET), list):
        fit["at"] = list(portal[OFFSET])
    if isinstance(portal.get("size"), list):
        fit["size"] = [float(portal["size"][0]) * UNITS, float(portal["size"][1]) * UNITS]
    if "facing" in portal:
        fit["facing"] = portal["facing"]
    if bool(portal.get("own", False)):
        fit["own"] = True
    if bool(portal.get("claim", False)):
        fit["claim"] = True
    return fit


def size_frame(entry):
    size = entry.get("size")
    if not isinstance(size, dict) or str(size.get("in", "")) != "local":
        return ""
    local = entry.get("local")
    return str(local.get("space", "")) if isinstance(local, dict) else ""


def place_in(entry, frame):
    if not frame:
        return copy.deepcopy(entry["position"]) if isinstance(entry.get("position"), dict) else {}
    local = entry.get("local")
    if not isinstance(local, dict) or str(local.get("space", "")) != frame or "at" not in local:
        return {}
    line = copy.deepcopy(local)
    line.pop("space", None)
    return line


def repoint_room(entry, origin, to):
    local = entry.get("local")
    if not origin or not isinstance(local, dict) or str(local.get("space", "")) != origin:
        return False
    if not to:
        place = place_in(entry, origin)
        size = entry.get("size")
        sized = isinstance(size, dict) and str(size.get("in", "")) == "local"
        entry.pop("local", None)
        if place:
            entry["position"] = place
        if sized:
            entry["size"].pop("in", None)
    else:
        local["space"] = to
    return True

DISPLAYS = {"portal": "instance", "miniature": "miniature", "hidden": "hidden", "group": "group", "legendhome": "instance"}
LOOK_NONE = "none"
LOOK_MODEL = "model"
LEGEND_HOME = "legendhome"
LEGEND_DOOR = "legend_home"
WATER_GROUNDS = ("WATER", "RAPIDS")
HORIZONTAL = ("west", "north", "east", "south")
VERTICAL = ("up", "down")


def said_word(file_word):
    for layout_word, written in DISPLAYS.items():
        if written == file_word:
            return layout_word
    return file_word


def said_display(entry):
    if str(front_said(entry).get("look", "")) == LOOK_DOOR:
        return LEGEND_HOME
    if "display" not in entry:
        return ""
    return said_word(str(entry["display"]))


def said_nothing_outside(entry):
    return str(front_said(entry).get("look", "")) == LOOK_NONE


def said_stands(entry):
    return str(front_said(entry).get("stands", "")) == "room"




def said_ways(entry):
    ways = []
    portals = entry.get("portals")
    if not isinstance(portals, dict):
        return ways
    front = str(entry["front"]) if isinstance(entry.get("front"), str) else ""
    for key in sorted(portals.keys()):
        if str(key) == front or str(key) == MAIN_WAY or not isinstance(portals[key], dict):
            continue
        portal = portals[key]
        way = space_ids.way_of(str(key))
        said = {"room": way[0], "side": way[1]}
        drawn = "icon" in portal or "model" in portal
        look = str(portal.get("look", LOOK_MODEL if drawn else LOOK_NONE))
        placed = "at" in portal or "facing" in portal
        if look == LOOK_MODEL and not drawn:
            said["display"] = "portal"
        elif look == LOOK_NONE and (drawn or (placed and "look" in portal)):
            said["display"] = "plain"
        for source, target in (("icon", "icon"), ("model", "model"), ("evidence", "evidence"), ("sized", "size"), ("sized_front", "front"),
                               ("sink", "sink"), ("at", "at"), ("facing", "facing"), ("stands", "stands")):
            if source in portal:
                said[target] = portal[source]
        ways.append(said)
    return ways


def number_of(layout, id):
    from bake.layout_py import map_layout
    said = map_layout.space(layout, id).get("entry", {}).get("number")
    return int(said) if isinstance(said, (int, float)) and not isinstance(said, bool) else -1


def precedes(layout, a, b):
    first = number_of(layout, a)
    second = number_of(layout, b)
    if first >= 0 and second >= 0:
        return first < second
    return a < b


def fit_units(record, missing):
    fit = record.get("front_fit")
    return gm.mul2(fit["size"], UNITS) if isinstance(fit, dict) and "size" in fit else missing


def fit_facing(record):
    fit = record.get("front_fit")
    return float(fit.get("facing", 0.0)) if isinstance(fit, dict) else 0.0


def door_only(record):
    return str(record.get("display", "")) == LEGEND_HOME or said_display(record.get("entry", {})) == LEGEND_HOME


def legend_house(record):
    return door_only(record) and bool(record.get("legend_house", False))


def front_side(record):
    direction = str(record.get("front", {}).get("dir", ""))
    return HORIZONTAL.index(direction) if direction in HORIZONTAL else -1


def front_stair(record):
    direction = str(record.get("front", {}).get("dir", ""))
    return direction if direction in VERTICAL else ""


def vector(values):
    return Vector2(gm.r(float(values[0])), gm.r(float(values[1])))
