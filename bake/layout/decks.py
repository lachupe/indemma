"""The decks and bridges of a map (LayoutLand's bridges_among, bank_pairs, decks_among): the first stage of the layout, read off the
catalogue and the props alone."""
from __future__ import annotations

from bake.shared import vocab
from bake.room_rules.room_facts.world import is_span, kind_of

SIDES = ("west", "north", "east", "south")
BRIDGE = "bridge"
HAND_LISTS = ("add", "props", "hand")


def terrain_of(catalogue, rid):
    return catalogue.field(rid, "terrain", "FIELD")


def water(catalogue, rid):
    return terrain_of(catalogue, rid) in vocab.terrain("water")


def _named_span(value):
    named = str(value.get("prop", "")) if isinstance(value, dict) else str(value)
    return is_span(kind_of(named))


def _may_bridge(catalogue, w, rid):
    if BRIDGE in catalogue.name(rid).lower() or BRIDGE in catalogue.field(rid, "description").lower():
        return True
    stated = w.overlay.rooms().get(rid)
    if not isinstance(stated, dict):
        return False
    return any(_named_span(value) for name in HAND_LISTS if isinstance(stated.get(name), list) for value in stated[name])


def has_span(w, rid):
    return any(is_span(kind_of(prop)) for prop in w.room_props(rid))


def bridges_among(catalogue, w):
    return [rid for rid in catalogue.rooms if _may_bridge(catalogue, w, rid) and has_span(w, rid)]


def land_across(catalogue, rid, direction):
    for other in catalogue.targets(rid, direction):
        if other != rid and not water(catalogue, other) and not catalogue.deathtrap(other):
            return other
    return ""


def bank_pairs(catalogue):
    result = {}
    for rid in catalogue.rooms:
        if not water(catalogue, rid) or catalogue.deathtrap(rid):
            continue
        pairs = []
        for side in (0, 1):
            ways = (SIDES[side], SIDES[side + 2])
            one, other = land_across(catalogue, rid, ways[0]), land_across(catalogue, rid, ways[1])
            if not one or not other:
                continue
            exits = catalogue.rooms[rid]["exits"]
            roads = sum(1 for d in ways if "ROAD" in (exits.get(d) or {}).get("flags", ()))
            pairs.append([one, other, roads])
        if pairs:
            result[rid] = pairs
    return result


def decks_among(w, banks):
    return {rid: pairs for rid, pairs in banks.items() if has_span(w, rid)}


def decks(catalogue, w):
    return decks_among(w, bank_pairs(catalogue))
