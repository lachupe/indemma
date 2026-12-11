"""What a space's entry says of its front portal (SpaceSchema: front_said, said_display, says_display, said_fit)."""
from __future__ import annotations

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
