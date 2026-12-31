"""A way between a deck and the room under it (RoomWays.deck_mode, LayoutLand.bank_side, WayRules.deck_choice, deck_drop,
GroundWays.beside_ends, deck_ladder; ADR 0228): through a hatch, a flight down beside the deck to a bank, or a ladder hung beside
the deck. A deck is a bridge (the land layout's span over the room under it) or a waterfront's deck over its water (a pier, a dock:
kinds.deck_over_water); a bridge's ladder hangs over its side near the bank, a waterfront deck's over the end it runs out to."""
from __future__ import annotations

import json
import math

from bake.room_rules.room_facts import presentation, words as room_words
from bake.shared import keyed_table, vocab
from bake.shared import way_shape as ws
from bake.ways import kinds
from bake.shared import vec32 as v
from bake.ways.ground_ends import CELL, rect

OFFSETS = ((-1, 0), (0, 1), (1, 0), (0, -1))
HORIZONTAL = ("west", "north", "east", "south")
RUNS = ("stairs", "slope")
BRIDGES = "data/props/bridges.json"
BESIDE_IN = 1.6
BESIDE_GRADE = 0.9
LADDER_LEAST = 1.0
LADDER_OUT = 0.3
LADDER_HALF = 0.35
LADDER_FOOT_OUT = 0.2
LADDER_FOOT_IN = 0.15
BANK_ABOVE = 1.5
BANK_SLOPE_MOST = 1.2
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
    ends = [side for side in range(4) if w.catalogue.targets(bridge, HORIZONTAL[side])]
    descriptions = [w.catalogue.field(room, "description", "") if room in w.catalogue.rooms else "" for room in (rid, bridge)]
    return room_words.bank_named(laid.cell_of(finish)[0] - laid.cell_of(start)[0], ends, descriptions)


def deck_choice(bank, point):
    along = OFFSETS[bank]
    side = bank if point[0] * along[0] + point[1] * along[1] >= 0.0 else (bank + 2) % 4
    along = OFFSETS[side]
    return side, 1 if point[0] * along[1] + point[1] * -along[0] >= 0.0 else -1


def deck_drop(laid, rid, far, direction):
    if not (laid.is_fixed(rid) or laid.is_fixed(far)) or laid.is_aloft(rid) or laid.is_aloft(far):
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


def model_edge(deck):
    with open(keyed_table.path_of(BRIDGES), encoding="utf-8") as handle:
        rooms = json.load(handle)["rooms"]
    room = next((row for row in rooms.values() if str(row.get("map_id")) == deck and row.get("role") == "span" and row.get("model")), None)
    walk = keyed_table.load(keyed_table.path_of(keyed_table.PIECES))["pieces"].get(room["model"], {}).get("walk") if room else None
    if not walk:
        return ws.number("deck_width") * 0.5, 0.0
    return float(walk["outer"]) * float(room.get("model_scale", 1.0)) * 0.5, math.radians(float(room.get("model_yaw", 0.0)))


def outer_edge(deck, along, out, u):
    """how far from the deck's middle line the outer face of the drawn deck stands at its walk's height on `out`'s side, `u` along the span from the middle"""
    half, yaw = model_edge(deck)
    east, south = math.cos(yaw), math.sin(yaw)
    turned = (along[0] * east + along[2] * south, 0.0, along[2] * east - along[0] * south)
    return (u * (turned[0] * out[0] + turned[2] * out[2]) + half) / east


def beside_ends(laid, deck, under, side):
    centre, along = _frame(laid, deck, side)
    across = (-along[2], 0.0, along[0])
    u = CELL * 0.5 - BESIDE_IN
    out = max(outer_edge(deck, along, across, u), outer_edge(deck, along, across, 0.0)) + ws.number("width") * 0.5
    head = v.add(v.add(centre, v.mul(along, u)), v.mul(across, out))
    head = v.with_y(head, laid.stand_height(deck))
    run = abs(head[1] - _low(laid, under, head)) / BESIDE_GRADE
    run = min(max(run, ws.number("width")), CELL * 0.5 - BESIDE_IN)
    foot = v.sub(head, v.mul(along, run))
    return [head, v.with_y(foot, _low(laid, under, foot))]


def spans(laid, deck, under):
    return bool(deck) and laid.under_bridge(under) == deck


def bridged(laid, rid, far):
    if laid is None or not far:
        return ""
    return rid if spans(laid, rid, far) else far if spans(laid, far, rid) else ""


def deck_of(w, laid, rid, far, direction):
    return bridged(laid, rid, far) or kinds.deck_over_water(w, rid, direction)


def run_out(w, deck, point=None):
    water = [HORIZONTAL.index(side) for side in presentation.waterfront(w, deck).get("water_sides", ()) if side in HORIZONTAL]
    if not water:
        return -1
    if point is not None:
        return max(water, key=lambda side: point[0] * OFFSETS[side][0] + point[1] * OFFSETS[side][1])
    for side in range(4):
        if side not in water and (side + 2) % 4 in water:
            return (side + 2) % 4
    return water[0]


def _water(laid, w, under):
    return laid.reach_level(under) if w.catalogue.field(under, "terrain", "FIELD") in vocab.terrain("water") else NAN


def _hung(laid, under, water, head, out, across):
    heights = []
    for reach_out in (-LADDER_FOOT_IN, 0.0, LADDER_FOOT_OUT):
        base = v.add(head, v.mul(out, reach_out))
        for shift in (-LADDER_HALF, 0.0, LADDER_HALF):
            heights.append(_low(laid, under, v.add(base, v.mul(across, shift))))
    high = max(heights)
    low = min(heights)
    bank = math.isnan(water) or high >= water - 0.05
    foot = v.v3(head[0], high if bank else water, head[2])
    return foot, bank, high, high - low


def _ladder(deck, head, out, foot, bank, bed):
    drop = head[1] - foot[1]
    if drop <= 0.0 or (bank and drop < LADDER_LEAST):
        return {}
    found = {"head": head, "foot": foot, "pier": not bank, "out": out, "deck": deck}
    if drop < LADDER_LEAST:
        found["base"] = v.with_y(foot, max(bed, head[1] - LADDER_LEAST))
    return found


def deck_ladder(laid, w, deck, under, side, aside=0.0):
    if not spans(laid, deck, under):
        return end_ladder(laid, w, deck, under, side)
    centre, along = _frame(laid, deck, side)
    top = laid.stand_height(deck)
    water = _water(laid, w, under)
    under_floor = water if not math.isnan(water) else laid.stand_height(under)
    on_pier = {}
    high_bank = {}
    span = CELL - 2.0 * BESIDE_IN
    for sign in ([aside] if aside != 0.0 else [1.0, -1.0]):
        out = v.mul((-along[2], 0.0, along[0]), sign)
        t = 0.0
        while t <= span:
            u = CELL * 0.5 - BESIDE_IN - t
            head = v.add(v.add(centre, v.mul(along, u)), v.mul(out, outer_edge(deck, along, out, u) + LADDER_OUT))
            head = v.with_y(head, top)
            foot, bank, bed, spread = _hung(laid, under, water, head, out, along)
            found = _ladder(deck, head, out, foot, bank, bed)
            if found:
                if bank and foot[1] <= under_floor + BANK_ABOVE and spread <= BANK_SLOPE_MOST:
                    return found
                if not bank and not on_pier:
                    on_pier = found
                if bank and (not high_bank or foot[1] < high_bank["foot"][1]):
                    high_bank = found
            t += SAMPLE
    return on_pier or high_bank


def end_ladder(laid, w, deck, under, side):
    if side < 0:
        return {}
    centre, out = _frame(laid, deck, side)
    size = rect(laid, deck)
    reach = (size[2] if OFFSETS[side][0] else size[3]) * CELL * 0.5
    top = laid.stand_height(deck)
    head = v.with_y(v.add(centre, v.mul(out, reach + LADDER_OUT)), top)
    foot, bank, bed, _ = _hung(laid, under, _water(laid, w, under), head, out, (-out[2], 0.0, out[0]))
    return _ladder(deck, head, out, foot, bank, bed)
