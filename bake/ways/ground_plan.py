"""The plan of a ground way between two rooms (GroundWays.plan, drawer, leads; SideWays.mark, side_joined, mapped_door, floor_step): its two
ends (a laid model's, a deck's beside flight or ladder, or the rooms' edges moved aside), the way between them, the arrow a side
exit or a shared reach of water leaves instead, its look and which room draws it."""
from __future__ import annotations

import math

from bake.room_rules.room_facts import words as room_words
from bake.room_rules.side_records import boundary
from bake.ways import deck_ends, ground_between, ground_ends, ground_look, hill_lane
from bake.layout.land_layout import OFFSETS
from bake.shared import grid, relief_height
from bake.shared import vec32 as v
from bake.ways.ground_faces import CLIMB_RISE_LEAST, FLAT, SAMPLE
from bake.shared.ground_reach import applies, side_toward

SIDES = ("west", "north", "east", "south")
OPEN_STEP = 1.5


def leads(w, start, to):
    return any(to in w.catalogue.targets(start, direction) for direction in ("up", "down"))


def drawer(w, low, high):
    return low if leads(w, low, high) or not leads(w, high, low) else high


def builder_of(w, lo, hi, a, b):
    """The room that draws the way of `lo` and `hi`, whose ends lie at `a` and `b`: asked from the end that lies lower."""
    return drawer(w, lo, hi) if a[1] <= b[1] else drawer(w, hi, lo)


def side_joined(w, laid, a, b):
    return any(there in w.catalogue.targets(here, SIDES[side_toward(laid, here, there)]) for here, there in ((a, b), (b, a)))


def mapped_ways(w, a, b):
    entries = []
    for here, there in ((a, b), (b, a)):
        for direction in ("up", "down"):
            entry = (w.catalogue.rooms[here].get("exits") or {}).get(direction) or {}
            if there in (entry.get("outgoing") or ()):
                entries.append(entry)
    return entries


def mapped_door(w, a, b):
    return any("DOOR" in (entry.get("flags") or ()) or str(entry.get("door_name", "")) for entry in mapped_ways(w, a, b))


def mapped_path(w, a, b):
    return any(room_words.rx("ground_ways.PATH_NAMES").search(str(entry.get("door_name", ""))) for entry in mapped_ways(w, a, b))


def mapped_climb(w, a, b):
    return any("CLIMB" in (entry.get("flags") or ()) for entry in mapped_ways(w, a, b))


def floor_step(w, laid, way):
    lo, hi = str(way["lo"]), str(way["hi"])
    if str(way["piece"]) not in ("steps", "path") or "beside" in way or abs(laid.stand_height(hi) - laid.stand_height(lo)) <= FLAT:
        return False
    return leads(w, lo, hi) and leads(w, hi, lo) and not mapped_door(w, lo, hi) and not mapped_climb(w, lo, hi)


def mark(way, w, laid, lo, hi, hand):
    if not hand and not mapped_door(w, lo, hi) and side_joined(w, laid, lo, hi):
        ground_between.as_piece(way, "arrow", "side")


def floors_meet(laid, low, high, side):
    heights = []
    for rid, facing in ((low, side), (high, (side + 2) % 4)):
        relief = laid.relief(rid)
        lift = relief_height.side_lift(relief, relief_height.LIFT_AT, facing, 0.0) if len(relief) > relief_height.LIFT_AT else 0.0
        heights.append(laid.stand_height(rid) + lift)
    return abs(heights[0] - heights[1]) <= FLAT


def behind_side(ways, way, text):
    if str(way.get("piece", "")) not in ("steps", "path"):
        return
    w, laid = ways.w, ways.laid
    lo, hi, a, b = str(way["lo"]), str(way["hi"]), way["a"], way["b"]
    if abs(b[1] - a[1]) <= FLAT:
        return
    low_id, high_id = (lo, hi) if a[1] < b[1] else (hi, lo)
    side = boundary.flight_side(w, low_id, high_id)
    if side < 0 or (not mapped_door(w, lo, hi) and floors_meet(laid, low_id, high_id, side)):
        return
    low, high = (a, b) if a[1] < b[1] else (b, a)
    along, across = (0, 2) if side in (0, 2) else (2, 0)
    inward = -1.0 if side in (0, 1) else 1.0
    plane = ground_ends.bounds(laid, low_id, 0.0)[(0, 2, 1, 3)[side]]
    keep = ground_ends.bounds(laid, high_id, ground_ends.EDGE_KEEP)
    own = ground_ends.bounds(laid, low_id, ground_ends.EDGE_KEEP)
    run = max(float(way["run"]), abs(high[1] - low[1]) / ground_ends.MODEL_GRADE)
    foot, head = [0.0, low[1], 0.0], [0.0, high[1], 0.0]
    foot[along] = plane
    head[along] = ground_ends.clampf(plane + inward * run, keep[along], keep[along + 1])
    foot[across] = head[across] = ground_ends.clampf(ground_ends.clampf(high[across], own[across], own[across + 1]),
                                                     keep[across], keep[across + 1])
    ends = v.v3(*foot), v.v3(*head)
    laid_way = ground_between.between(laid, *(ends if a[1] < b[1] else ends[::-1]), False, "stairs", laid_model=True)
    way.update({key: laid_way[key] for key in ("a", "b", "profile", "rise", "run")})
    ground_between.as_piece(way, "steps", "flight")
    ground_look.look_of(way, "", text, "|".join(sorted((lo, hi))))


def _model_way(w, laid, lo, hi, a, b, hand, model):
    ends = ground_ends.model_ends(laid, lo, hi, a, b)
    way = ground_between.between(laid, ends[0], ends[1], ground_ends.on_land(laid, lo, hi), hand, False, True)
    way["model"] = model
    way["lo"] = lo
    way["hi"] = hi
    way["builder"] = builder_of(w, lo, hi, *ends)
    return way


def _open_way(w, laid, lo, hi):
    """The way of two rooms that meet on their town's hillside: the ground itself, from floor to floor over the line they share, or along the lane a hand laid."""
    lane = hill_lane.way_of(w, laid, lo, hi)
    if lane:
        lane["lo"], lane["hi"], lane["builder"] = lo, hi, builder_of(w, lo, hi, lane["a"], lane["b"])
        return lane
    side = side_toward(laid, lo, hi)
    (west, south, wide, deep), theirs = laid.rect_of(lo), laid.rect_of(hi)
    if side in (0, 2):
        x, y = west if side == 0 else west + wide, (max(south, theirs[1]) + min(south + deep, theirs[1] + theirs[3])) * 0.5
    else:
        x, y = (max(west, theirs[0]) + min(west + wide, theirs[0] + theirs[2])) * 0.5, south + deep if side == 1 else south
    step = OPEN_STEP / grid.CELL_UNITS
    ends = []
    for rid, toward in ((lo, -step), (hi, step)):
        px, py = x + OFFSETS[side][0] * toward, y + OFFSETS[side][1] * toward
        ends.append(v.v3(px * grid.CELL_UNITS, laid.floor_at(rid, px, py), -py * grid.CELL_UNITS))
    way = ground_between.between(laid, ends[0], ends[1], False)
    ground_between.as_piece(way, "arrow", "hillside")
    way["lo"], way["hi"], way["builder"] = lo, hi, builder_of(w, lo, hi, *ends)
    return way


def _decked(laid, lo, hi):
    return not math.isnan(deck_ends.deck_drop(laid, lo, hi, "up")) or not math.isnan(deck_ends.deck_drop(laid, lo, hi, "down"))


def aloft_climb(laid, lo, hi, a, b):
    up_a_tree = laid.is_aloft(lo) or laid.is_aloft(hi)
    return "ladder" if up_a_tree and abs(b[1] - a[1]) >= CLIMB_RISE_LEAST else ""


def plan(ways, rid, far, hand="", model="", beside=-1, said="", text="", fall_aside=0.0, deck="", deck_edge=0.0, deck_room=""):
    w, laid = ways.w, ways.laid
    if not applies(laid, rid, far, bool(model), deck_room):
        return {}
    lo, hi = (rid, far) if rid < far else (far, rid)
    if not model and laid.side_on_slope(rid, far) >= 0:
        return _open_way(w, laid, lo, hi)
    a = ground_ends.end_of(laid, lo, hi)
    b = ground_ends.end_of(laid, hi, lo)
    if model:
        return _model_way(w, laid, lo, hi, a, b, hand, model)
    ladder = {}
    deck_id = deck_room or (lo if laid.is_fixed(lo) else hi if laid.is_fixed(hi) else "")
    if deck_id and v.intersects(ground_ends.rect(laid, lo), ground_ends.rect(laid, hi)):
        under = hi if deck_id == lo else lo
        edge = ground_ends.way_end(laid, deck_id, under)
        foot = v.with_y(edge, laid.at(edge[0], edge[2]) if laid.land_holds(under) else laid.stand_height(under))
        if beside >= 0 and deck == "ladder":
            ladder = deck_ends.deck_ladder(laid, w, deck_id, under, beside, deck_edge)
            if not ladder:
                return {}
            edge, foot = ladder["head"], ladder["foot"]
        elif beside >= 0:
            edge, foot = deck_ends.beside_ends(laid, deck_id, under, beside)
            hand = "stairs"
        a, b = (edge, foot) if deck_id == lo else (foot, edge)
    else:
        aside = ground_ends.aside_of(laid, lo, hi, fall_aside)
        if aside != (0.0, 0.0, 0.0):
            a = ground_ends.shifted_end(laid, lo, a, aside)
            b = ground_ends.shifted_end(laid, hi, b, aside)
        a, b = ground_ends.over_the_water(laid, lo, hi, a, b)
    key = "|".join(sorted((lo, hi)))
    decked = bool(ladder) or (beside < 0 and _decked(laid, lo, hi))
    climb = "" if hand else aloft_climb(laid, lo, hi, a, b)
    result = ground_between.between(laid, a, b, ground_ends.on_land(laid, lo, hi), hand or climb, decked, False,
                                    laid.has_land() and laid.land_holds(lo), laid.has_land() and laid.land_holds(hi), said,
                                    ground_ends.wide_enough(laid, lo, hi), mapped_path(w, lo, hi))
    if climb:
        result["chosen_by"] = "aloft"
    if beside >= 0:
        result["beside"] = beside
    if ladder:
        result["deck_ladder"] = ladder
    elif beside >= 0 and deck != "ladder":
        result["deck_flight"] = True
    if not result["land"] and not hand and result["piece"] == "arrow" and float(result["run"]) >= SAMPLE:
        return {}
    if not hand and laid.reach_of(lo) > 0 and laid.reach_of(lo) == laid.reach_of(hi):
        ground_between.as_piece(result, "arrow", "water")
    mark(result, w, laid, lo, hi, hand)
    result["lo"] = lo
    result["hi"] = hi
    ground_look.look_of(result, hand, text, key)
    result["builder"] = builder_of(w, lo, hi, a, b)
    if "stages" in result:
        result["stages"] = ground_between.land_stages(laid, result, max(laid.stand_height(lo), laid.stand_height(hi)))
    return result
