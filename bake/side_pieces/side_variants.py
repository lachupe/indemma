"""Which model each side piece draws (ADR 0331, FIX.963; facts.json row side.variant): the bake chooses the variant, the index in its mesh's
family (data/props/side_families.json `families`), and writes it in side_pieces.bin's record; the game draws that variant and decides nothing.

A hand line's model wins for every family that holds it; a family's `short` names the family of its short pieces, whose `pairs` say which short piece goes with a hand line's long model (data, no code per model). A family's rule is `place` (a stable hash of the piece's edge and place) or `fence` (the edge's worst desolation,
else the people of its rooms, else its course kind, else the plain set; a stable hash of the edge key picks within the set, so one course
draws one model and the same room draws the same model after a rebake)."""
from __future__ import annotations

import json
import math
import os
import zlib

import numpy as np

from bake.shared import code_ran, keyed_table, side_key
from bake.side_pieces import side_fallen, side_rim

PATH = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "props", "side_families.json")
NOWHERE = {"desolation": {}, "people": {}, "hand": {}, "housed": {}}


class UnknownModel(ValueError):
    """A hand line names a model no side family draws."""


@code_ran.memo()
def table(path=PATH):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def families():
    return table()["families"]


def linear():
    return frozenset(mesh for mesh, row in families().items() if row["linear"])


def places_of(desolation, people, overlays_dir):
    """The places the rules read: the world's desolation record {room: (state, ...)}, the people of each room {MMapper id: people}
    (place.people) and the hand lines' models {(room, side): model} and the sides a house fills {(room, side): line name}. Raises UnknownModel on a hand model no family draws."""
    from bake.side_plan import side_hand
    drawn = {model for row in families().values() for model in row["models"]}
    hand = {}
    for (rid, side), (model, name) in side_hand.hand_models(overlays_dir).items():
        if model not in drawn:
            raise UnknownModel("sides_hand.json line %r: model %r is in no family of %s" % (name, model, os.path.basename(PATH)))
        hand[(str(rid), side)] = model
    return {"desolation": dict(desolation or {}), "people": {str(k): v for k, v in (people or {}).items()}, "hand": hand,
            "housed": {(str(rid), side): name for (rid, side), name in side_hand.held_sides(overlays_dir).items()}}


def _pick(models, text):
    return models[zlib.crc32(text.encode("utf-8")) % len(models)]


def hand_model(key, models, places):
    """The model a hand line names for a side of edge `key`, where `models` hold it; else None."""
    for face in side_key.sides_of(key):
        model = places["hand"].get(face)
        if model in models:
            return model
    return None


def fence_set(kind, key, places, rule_name="fence"):
    """(the models the rule `rule_name` leaves for a course of `kind` on edge `key` no hand line names, the reason)."""
    rule = table()["rules"][rule_name]
    state = side_fallen.desolation_of(places["desolation"], key)
    if state in rule["desolation"]:
        return rule["desolation"][state], "desolation " + state
    for rid, _ in side_key.sides_of(key):
        who = places["people"].get(rid, "")
        if who in rule["people"]:
            return rule["people"][who], "people " + who
    if kind in rule["kind"]:
        return rule["kind"][kind], "kind " + kind
    return rule["plain"], "plain"


def paired_model(key, row, places):
    """The short model a hand line gives a side of edge `key` in the short family `row`: the one its `pairs` set beside the long model the line names; else None."""
    for face in side_key.sides_of(key):
        short = row.get("pairs", {}).get(places["hand"].get(face))
        if short is not None:
            return short
    return None


def short_mesh(mesh, key, places=None):
    """The family of the short pieces of a course in family `mesh` on edge `key` (the family's `short`), "" where it has none or where a hand line names
    a long model that has no short of its own in that family's `pairs`: a wall of another model is never closed by this one's pieces."""
    short = families()[mesh].get("short", "")
    if not short:
        return ""
    hand = hand_model(key, families()[mesh]["models"], places or NOWHERE)
    return "" if hand is not None and hand not in families()[short].get("pairs", {}) else short


def candidates(mesh, key, places=None):
    """The models a course on edge `key` can draw in family `mesh` where the rule is `place`: its hand line's pair, else the models no line pairs."""
    return candidates_of(families()[mesh], key, places)


def candidates_of(row, key, places=None):
    paired = paired_model(key, row, places or NOWHERE)
    if paired is not None:
        return [paired]
    return [m for m in row.get("place_models", row["models"]) if m not in row.get("pairs", {}).values()]


def with_edge_styles(places, edges):
    styles = {}
    for edge in edges:
        found = []
        for face, across in (("runs_a", "b"), ("runs_b", "a")):
            runs = edge.get(face)
            if not runs:
                continue
            run = runs.get(str(edge.get(across) or ""), runs.get("*", {}))
            style = run.get("side", {}).get("style", {}).get("hedge", {}).get("kind")
            if style:
                found.append(style)
        if found:
            styles[edge["key"]] = tuple(found)
    return dict(places, hedge_styles=styles)


def with_streaks(places, rooms):
    return dict(places, streaked=frozenset((str(rid), side) for rid, room in rooms.items() for side in side_rim.streaked_sides(room.get("text"))))


def choose(mesh, kind, key, x, y, closes, places=None):
    """(variant, reason): the index in `mesh`'s family of the model the piece draws."""
    return choose_of(families().get(mesh), kind, key, x, y, closes, places)


def choose_of(row, kind, key, x, y, closes, places=None):
    if row is None or (len(row["models"]) < 2 and row["rule"] == "place"):
        return 0, "one model"
    models = row["models"]
    places = places or NOWHERE
    hand = hand_model(key, models, places)
    if hand is not None:
        return models.index(hand), "hand"
    paired = paired_model(key, row, places)
    if paired is not None:
        return models.index(paired), "hand"
    if "streaked" in row and places.get("streaked") and any(face in places["streaked"] for face in side_key.sides_of(key)):
        return row["streaked"], "streaked"
    if row["rule"] != "place":
        chosen, why = fence_set(kind, key, places, row["rule"])
        return models.index(_pick(chosen, str(key))), why
    if kind in row.get("kinds", {}):
        return models.index(_pick(row["kinds"][kind], "%s|%d|%d" % (key, math.floor(x * 4.0), math.floor(y * 4.0)))), "kind " + kind
    if closes and "closed" in row:
        profiles = row.get("closed_profiles", {}).get(kind)
        if profiles:
            styles = places.get("hedge_styles", {}).get(key, ())
            chosen = next((profiles[style] for style in styles if style in profiles), profiles.get("default"))
            if chosen:
                return models.index(_pick(chosen, str(key))), "closed " + kind
        return int(row["closed"]), "closes"
    return models.index(_pick(candidates_of(row, key, places), "%s|%d|%d" % (key, math.floor(x * 4.0), math.floor(y * 4.0)))), "place"


@code_ran.memo()
def pieces(path=None):
    return keyed_table.load(path or keyed_table.path_of(keyed_table.PIECES))["pieces"]


def extent(mesh, kind, key, places=None):
    """(model, width, depth, height) of the model a course of `kind` on edge `key` draws in family `mesh`: choose()'s variant and the model's own
    facts (data/props/imported_pieces.json), the one place a layout reads a model's size."""
    model = families()[mesh]["models"][choose(mesh, kind, key, 0.0, 0.0, False, places)[0]]
    row = pieces()[model]
    return model, float(row["width"]), float(row["depth"]), float(row["height"])


def column(ps, keys, closes, places=None):
    """The record's variant column: choose() of each piece `ps[i]` on edge `keys[i]`, closing its side where `closes[i]`."""
    rows = families()
    return np.array([choose_of(rows.get(p.mesh), p.kind, k, p.x, p.y, bool(c), places)[0] for p, k, c in zip(ps, keys, closes)], np.uint8)
