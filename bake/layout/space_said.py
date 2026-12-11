"""What a space's entry says of its front portal and its other ways (SpaceSchema: front_said, said_display, says_display, said_fit,
said_nothing_outside, said_stands, said_ways, door_only, legend_house)."""
from __future__ import annotations

from bake.layout.space_ways import way_of
from bake.shared.grid import CELL_UNITS

MAIN_WAY = "front"
OFFSET = "offset"
LOOK_DOOR = "door"
LEGEND_HOME = "legendhome"
DISPLAYS = {"portal": "instance"}


def front_said(entry):
    portals = entry.get("portals")
    if not isinstance(portals, dict):
        return {}
    front = entry.get("front")
    said = portals.get(str(front)) if isinstance(front, str) and front else None
    main = portals.get(MAIN_WAY)
    if not isinstance(main, dict):
        return said if isinstance(said, dict) else {}
    if not isinstance(said, dict):
        return main
    return dict(said, **main)


def said_word(file_word):
    for layout_word, written in DISPLAYS.items():
        if written == file_word:
            return layout_word
    return file_word


def said_display(entry):
    if str(front_said(entry).get("look", "")) == LOOK_DOOR:
        return LEGEND_HOME
    return said_word(str(entry["display"])) if "display" in entry else ""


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
        fit["size"] = [float(portal["size"][0]) * CELL_UNITS, float(portal["size"][1]) * CELL_UNITS]
    if "facing" in portal:
        fit["facing"] = portal["facing"]
    if portal.get("own"):
        fit["own"] = True
    if portal.get("claim"):
        fit["claim"] = True
    return fit


def footprint_stated(entry):
    said = said_fit(entry)
    return "cell_at" in said or "size" in said or bool(said.get("own", False))


LOOK_NONE = "none"
LOOK_MODEL = "model"
WAY_FIELDS = (("icon", "icon"), ("model", "model"), ("evidence", "evidence"), ("sized", "size"), ("sized_front", "front"), ("sink", "sink"),
              ("at", "at"), ("facing", "facing"), ("stands", "stands"))


def said_nothing_outside(entry):
    return str(front_said(entry).get("look", "")) == LOOK_NONE


def said_stands(entry):
    return str(front_said(entry).get("stands", "")) == "room"


def said_ways(entry):
    portals = entry.get("portals")
    if not isinstance(portals, dict):
        return []
    front = str(entry["front"]) if isinstance(entry.get("front"), str) else ""
    ways = []
    for key in sorted(portals):
        portal = portals[key]
        if key in (front, MAIN_WAY) or not isinstance(portal, dict):
            continue
        way = way_of(key)
        said = {"room": way[0], "side": way[1]}
        drawn = "icon" in portal or "model" in portal
        look = str(portal.get("look", LOOK_MODEL if drawn else LOOK_NONE))
        if look == LOOK_MODEL and not drawn:
            said["display"] = "portal"
        elif look == LOOK_NONE and (drawn or (("at" in portal or "facing" in portal) and "look" in portal)):
            said["display"] = "plain"
        for given, kept in WAY_FIELDS:
            if given in portal:
                said[kept] = portal[given]
        ways.append(said)
    return ways


def door_only(record):
    return str(record.get("display", "")) == LEGEND_HOME or said_display(record.get("entry", {})) == LEGEND_HOME


def legend_house(record):
    return door_only(record) and bool(record.get("legend_house", False))
