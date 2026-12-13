from __future__ import annotations

import copy

from bake.layout_py import overlay_schema, space_ids
from bake.room_rules.room_facts import overlay as room_overlay

UNITS = 16.0
MAIN_WAY = "front"
OFFSET = "offset"
LOOK_DOOR = "door"
LOOK_NONE = "none"
LOOK_MODEL = "model"
INSTANCE = "instance"
LEGEND_HOME = "legendhome"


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


def translate_ids(candidate, table):
    if not table:
        return
    spaces = candidate.get("spaces", {})
    if isinstance(spaces, dict):
        renamed = {}
        for space, entry in spaces.items():
            if isinstance(entry, dict):
                parent = entry.get("parent")
                if isinstance(parent, str) and parent in table:
                    entry["parent"] = table[parent]
                if isinstance(entry.get("taken_by"), list):
                    entry["taken_by"] = [table.get(other, other) if isinstance(other, str) else other for other in entry["taken_by"]]
            now = str(table.get(str(space), str(space)))
            if isinstance(renamed.get(now), dict) and isinstance(entry, dict):
                renamed[now].update(entry)
            else:
                renamed[now] = entry
        candidate["spaces"] = renamed
    rooms = candidate.get("rooms", {})
    if isinstance(rooms, dict):
        for entry in rooms.values():
            if not isinstance(entry, dict):
                continue
            for field in ("position", "size"):
                line = entry.get(field)
                if isinstance(line, dict) and isinstance(line.get("frame"), str) and line["frame"] in table:
                    line["frame"] = table[line["frame"]]
            local = entry.get("local")
            if isinstance(local, dict) and isinstance(local.get("space"), str) and local["space"] in table:
                local["space"] = table[local["space"]]


def space_to_v4(record, front):
    out = {}
    portals = copy.deepcopy(record["portals"]) if isinstance(record.get("portals"), dict) else {}
    front_portal = copy.deepcopy(portals[front]) if isinstance(portals.get(front), dict) else {}
    for field, value in record.items():
        if field in ("anchor", "entrances", "footprint", "outside", "stands", "portals"):
            continue
        if field == "display":
            display = str(value)
            if display == "portal":
                out["display"] = INSTANCE
            elif display == LEGEND_HOME:
                out["display"] = INSTANCE
                front_portal["look"] = LOOK_DOOR
            else:
                out["display"] = value
        else:
            out[field] = copy.deepcopy(value)
    footprint = record["footprint"] if isinstance(record.get("footprint"), dict) else {}
    if "at" in footprint:
        front_portal[OFFSET] = list(footprint["at"])
    if "size" in footprint:
        front_portal["size"] = [float(footprint["size"][0]) / UNITS, float(footprint["size"][1]) / UNITS]
    if "facing" in footprint:
        front_portal["facing"] = footprint["facing"]
    if bool(footprint.get("own", False)):
        front_portal["own"] = True
    if str(record.get("outside", "")) == "none":
        front_portal["look"] = LOOK_NONE
    if str(record.get("stands", "")) == "anchor":
        front_portal["stands"] = "room"
    for entrance in record.get("entrances", []):
        if not isinstance(entrance, dict):
            continue
        display = overlay_schema.entrance_display(entrance)
        portal = {} if display == "rule" else {"look": LOOK_MODEL if display == "portal" else LOOK_NONE}
        for said, held in (("icon", "icon"), ("model", "model"), ("evidence", "evidence"), ("size", "sized"), ("front", "sized_front"),
                           ("sink", "sink"), ("at", "at"), ("facing", "facing")):
            if said in entrance:
                portal[held] = entrance[said]
        portals[space_ids.way_key(str(entrance.get("room", "")), str(entrance.get("side", "")))] = portal
    if front and front != MAIN_WAY:
        out["front"] = front
    if front_portal:
        portals[front] = front_portal
    if portals:
        out["portals"] = portals
    return out


def spaces_from_v3(candidate, warnings):
    spaces = candidate.get("spaces", {})
    if not isinstance(spaces, dict):
        return
    for space in list(spaces):
        if not isinstance(spaces[space], dict):
            continue
        record = copy.deepcopy(spaces[space])
        if "outsides" in record:
            ways = record["entrances"] if isinstance(record.get("entrances"), list) else []
            if isinstance(record["outsides"], list):
                ways.extend(record["outsides"])
            record["entrances"] = ways
            del record["outsides"]
        anchor = record["anchor"] if isinstance(record.get("anchor"), dict) else {}
        front = ""
        if anchor:
            if not str(anchor.get("room", "")) or not str(anchor.get("side", "")):
                warnings.append("Space %s: its anchor %s names no room or no side, left out" % (space, anchor))
            else:
                front = space_ids.way_key(str(anchor["room"]), str(anchor["side"]))
        for entrance in record.get("entrances", []):
            if isinstance(entrance, dict) and "footprint" in entrance:
                warnings.append("Space %s: the footprint of its way in at %s %s is left out" % (space, entrance.get("room", ""), entrance.get("side", "")))
                del entrance["footprint"]
        out = space_to_v4(record, front or MAIN_WAY)
        if isinstance(anchor.get("to"), str) and front:
            out["into"] = anchor["to"]
        spaces[space] = out


def rooms_from_v3(candidate):
    rooms = candidate.get("rooms", {})
    if not isinstance(rooms, dict):
        return
    for key in list(rooms):
        if isinstance(rooms[key], dict):
            rooms[key] = room_overlay.room_from_v3(rooms[key])
