"""A way between a deck (a bridge) and the river room under it (RoomWays.deck_mode, LayoutLand.bank_side, WayRules.deck_choice,
deck_drop, GroundWays.beside_ends, deck_ladder): through a hatch, a flight down beside the deck to a bank, or a ladder over its side
to the bank or a pier in the water."""
from __future__ import annotations

import math

from bake.room_rules.room_facts import words as room_words
from bake.shared import vocab
from bake.shared import way_shape as ws
from bake.ways import kinds
from bake.shared import vec32 as v
from bake.ways.ground_ends import CELL, rect

OFFSETS = ((-1, 0), (0, 1), (1, 0), (0, -1))
HORIZONTAL = ("west", "north", "east", "south")
RUNS = ("stairs", "slope")
BESIDE_IN = 1.6
BESIDE_GRADE = 0.9
LADDER_LEAST = 1.0
LADDER_OUT = 0.3
LADDER_HALF = 0.35
LADDER_FOOT_OUT = 0.2
SAMPLE = 0.5
NAN = float("nan")


def deck_mode(w, river, bridge):
    named = []
    for rid, direction in ((river, "up"), (bridge, "down")):
        if rid not in w.catalogue.rooms:
            continue
        way = kinds.way_of(w, rid, direction)
        said = (str(kinds.derive(w, rid, direction).get("sentence", "")) + " " + str(way.get("evidence", ""))).lower()
        if room_words.rx("room_ways.HATCH_WORDS").search(said):
            return "through"
        if str(way.get("origin", "")) in ("words", "hand"):
            named.append(str(way["kind"]))
    return "flight" if any(kind in RUNS or kind == "winding" for kind in named) else "ladder"


def bank_side(w, laid, rid):
    bridge, start, finish = (str(part) for part in laid.under(rid)[:3])
    run_x = laid.cell_of(finish)[0] - laid.cell_of(start)[0]
    candidates = [0, 2] if run_x == 0 else [1, 3]
    ends = [side for side in range(4) if w.catalogue.targets(bridge, HORIZONTAL[side])]
    if not ends:
        return candidates[0]
    sides = [side for side in ends if side in candidates] or ends
    bank_words, way_words = room_words.settings_rx("bank_words"), room_words.settings_rx("way_words")
    for room in (rid, bridge):
        said = w.catalogue.field(room, "description", "") if room in w.catalogue.rooms else ""
        for sentence in room_words.way_sentences(said):
            lowered = room_words.normalize(sentence)
            if not way_words.search(lowered):
                continue
            for found in bank_words.finditer(lowered):
                named = HORIZONTAL.index(found.group(1).lower()) if found.group(1).lower() in HORIZONTAL else -1
                if named in sides:
                    return named
    return sides[0]


def deck_choice(bank, point):
    along = OFFSETS[bank]
    side = bank if point[0] * along[0] + point[1] * along[1] >= 0.0 else (bank + 2) % 4
    along = OFFSETS[side]
    return side, 1 if point[0] * along[1] + point[1] * -along[0] >= 0.0 else -1


def deck_drop(laid, rid, far, direction):
    if not (laid.is_fixed(rid) or laid.is_fixed(far)):
        return NAN
    mine, theirs = laid.baked_floor(rid), laid.baked_floor(far)
    if math.isnan(mine) or math.isnan(theirs):
        return NAN
    drop = (mine - theirs) if direction == "down" else (theirs - mine)
    return drop if drop > 0.0 else NAN


def _frame(laid, deck, side):
    middle = v.center(rect(laid, deck))
    centre = v.v3(middle[0] * CELL, 0.0, -middle[1] * CELL)
    along = (float(OFFSETS[side][0]), 0.0, float(-OFFSETS[side][1]))
    return centre, along


def _low(laid, under, point):
    return laid.at(point[0], point[2]) if laid.land_holds(under) else laid.stand_height(under)


def beside_ends(laid, deck, under, side):
    centre, along = _frame(laid, deck, side)
    across = (-along[2], 0.0, along[0])
    out = ws.number("deck_width") * 0.5 + ws.number("width") * 0.5
    head = v.add(v.add(centre, v.mul(along, CELL * 0.5 - BESIDE_IN)), v.mul(across, out))
    head = v.with_y(head, laid.stand_height(deck))
    run = abs(head[1] - _low(laid, under, head)) / BESIDE_GRADE
    run = min(max(run, ws.number("width")), CELL * 0.5 - BESIDE_IN)
    foot = v.sub(head, v.mul(along, run))
    return [head, v.with_y(foot, _low(laid, under, foot))]


def deck_ladder(laid, w, deck, under, side, aside=0.0):
    centre, along = _frame(laid, deck, side)
    top = laid.stand_height(deck)
    water = laid.reach_level(under) if w.catalogue.field(under, "terrain", "FIELD") in vocab.terrain("water") else NAN
    on_pier = {}
    for sign in ([aside] if aside != 0.0 else [1.0, -1.0]):
        out = v.mul((-along[2], 0.0, along[0]), sign)
        t = 0.0
        while t <= CELL * 0.5 - BESIDE_IN:
            head = v.add(v.add(centre, v.mul(along, CELL * 0.5 - BESIDE_IN - t)), v.mul(out, ws.number("deck_width") * 0.5 + LADDER_OUT))
            head = v.with_y(head, top)
            foot_out = v.add(head, v.mul(out, LADDER_FOOT_OUT))
            points = (v.add(head, v.mul(along, LADDER_HALF)), v.sub(head, v.mul(along, LADDER_HALF)), foot_out,
                      v.add(foot_out, v.mul(along, LADDER_HALF)), v.sub(foot_out, v.mul(along, LADDER_HALF)))
            low = max(_low(laid, under, p) for p in points)
            bank = math.isnan(water) or low >= water - 0.05
            foot = v.v3(head[0], low if bank else water, head[2])
            if top - foot[1] >= LADDER_LEAST:
                found = {"head": head, "foot": foot, "pier": not bank, "out": out, "deck": deck}
                if bank:
                    return found
                if not on_pier:
                    on_pier = found
            t += SAMPLE
    return on_pier

