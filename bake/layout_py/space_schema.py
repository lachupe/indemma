from __future__ import annotations

import copy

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
