"""Resolve the layout icon and kind from authored choices, settlement readings, found rules and room names."""
from __future__ import annotations

from bake.shared import vocab

KINDS = "space_kinds"
NAMED_OVER = ("house", "hut")
FOREST_OVER = ("house", "hut", "cave", "door", "gate")
FOREST_KEEPS = ("barrow", "mine", "path")
LEGEND_DOOR = "legend_home"


def _table(key):
    value = vocab.table(KINDS).get(key, {})
    return value if isinstance(value, dict) else {}


def named_icon(name):
    from bake.room_rules.room_facts import words
    said = name.lower()
    if words.rx("space_kind.VILLAGE_NAMES").search(said) is not None:
        return "village"
    if words.rx("space_kind.TOWN_NAMES").search(said) is not None:
        return "town"
    return ""


def named_over(name, icon):
    named = named_icon(name) if icon in NAMED_OVER else ""
    return icon if named == "" else named


def _below(hand, found, name, guess):
    if "icon" in hand:
        return {"icon": str(hand["icon"]), "by": "hand", "rung": "hand"}
    family = str(hand.get("family", ""))
    settlements = _table("settlement_families")
    if family in settlements:
        return {"icon": str(settlements[family]), "by": "hand", "rung": "family"}
    if "icon" in found:
        return {"icon": str(found["icon"]), "by": "rule", "rung": "rule"}
    return {"icon": named_over(name, guess), "by": "rooms", "rung": "rooms"}


def wood_takes(kind_of):
    return (kind_of["by"] != "hand" and kind_of.get("rung") != "reading"
            and kind_of["icon"] in FOREST_OVER and kind_of["kind"] not in FOREST_KEEPS)


def of(hand, found, name, guess, place=None):
    place = {} if place is None else place
    base = _below(hand, found, name, guess)
    said = str(place.get("said", ""))
    kind = said if said != "" else str(base["icon"])
    out = dict(base)
    out.update({"kind": kind, "under": ""})
    if base["by"] != "hand" and base["icon"] in NAMED_OVER and "model" not in hand and "kind" not in hand:
        settlement = _table("settlement_readings").get(place.get("site_type", ""))
        if settlement:
            out.update(settlement, by="rule", rung="reading")
    if bool(place.get("path", False)):
        out.update({"icon": "path", "by": "rule", "rung": "path", "kind": "path"})
    elif bool(place.get("forest", False)) and wood_takes(out) and str(place.get("display", "")) in ("", "portal"):
        out.update({"icon": "thicket", "rung": "forest", "under": str(base["icon"])})
    if bool(place.get("legend", False)):
        out.update({"icon": LEGEND_DOOR, "by": "rule", "rung": "legend", "under": ""})
    return out
