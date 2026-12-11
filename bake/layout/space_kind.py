"""A space's kind and its icon (SpaceKind.of, wood_takes, named_over): the hand's icon, a settlement family's, the found rule's, else the
rooms' guess named over by a village or town name; a path, a thicket where the wood takes the way in, a legend's door over all."""
from __future__ import annotations

from bake.room_rules.room_facts import words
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
    said = name.lower()
    if words.rx("space_kind.VILLAGE_NAMES").search(said):
        return "village"
    if words.rx("space_kind.TOWN_NAMES").search(said):
        return "town"
    return ""


def named_over(name, icon):
    named = named_icon(name) if icon in NAMED_OVER else ""
    return named or icon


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
    return kind_of["by"] != "hand" and kind_of["icon"] in FOREST_OVER and kind_of["kind"] not in FOREST_KEEPS


def kind_of(hand, found, name, guess, legend=False, path=False, forest=False, display="", said=""):
    base = _below(hand, found, name, guess)
    out = dict(base, kind=said or base["icon"], under="")
    if path:
        out.update(icon="path", by="rule", rung="path", kind="path")
    elif forest and wood_takes(out) and display in ("", "portal"):
        out.update(icon="thicket", rung="forest", under=base["icon"])
    if legend:
        out.update(icon=LEGEND_DOOR, by="rule", rung="legend", under="")
    return out
