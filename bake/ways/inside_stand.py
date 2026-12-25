"""Where a way inside a room on the land stands (WayRules.inside_stand, shorter_walk): near the middle of its plate, against the
side its words or its far room name, at the middle of a feature room (a well, a pit); a hand's stairwell model keeps its own spot."""
from __future__ import annotations

import math

from bake.room_rules.room_facts import words
from bake.shared import grid, way_shape as ws
from bake.shared.way_shape import F, snapped
from bake.ways import room_slots as rs

STAND_LEAN = 4.0
STAND_NEAR = 2.0
STAND_EDGE = 2.5


def feature_way(w, rid):
    return rid in w.catalogue.rooms and words.rx("room_layout.FEATURE_WORDS").search(w.catalogue.name(rid).lower()) is not None


def hand_stairwell(w, laid, rid, direction):
    if laid is None or rid not in w.catalogue.rooms:
        return False
    for target in (w.catalogue.exits_of(rid).get(direction) or {}).get("outgoing", ()):
        space = laid.space_of(str(target))
        front = laid.front_way(space)
        if str(laid.space(space).get("stairwell_model", "")) and str(front.get("room", "")) == rid and str(front.get("dir", "")) == direction:
            return True
    return False


def _clamp(value, low, high):
    return max(low, min(high, value))


def inside_stand(ctx, rid, direction, placed, side):
    if not placed or "at" not in placed or not ctx.laid.land_holds(rid):
        return placed
    frame = ctx.frame(rid)
    result = dict(placed)
    at = placed["at"]
    spot = (F(at[0]), F(at[1]))
    feature = feature_way(ctx.w, rid)
    if feature:
        spot = (F(0.0), F(0.0))
    elif 0 <= side < 4:
        spot = rs.scaled(rs.NORMALS[side], STAND_LEAN)
    else:
        size = F(math.sqrt(F(spot[0] * spot[0] + spot[1] * spot[1])))
        if size > STAND_NEAR:
            spot = (spot[0] / size * F(STAND_NEAR), spot[1] / size * F(STAND_NEAR))
    keep = grid.CELL_UNITS * 0.5 - STAND_EDGE
    spot = (_clamp(float(spot[0]), -keep, keep), _clamp(float(spot[1]), -keep, keep))
    result["at"] = [snapped(spot[0], 0.01), snapped(spot[1], 0.01)]
    if not feature and not rs.clear_of_people(ws.stairwell_rect(direction, result, frame=frame), frame):
        return placed
    return result


def walk_ends(doorways, placed):
    ends = []
    for side in range(min(len(doorways), 4)):
        if doorways[side]:
            ends.append(rs.scaled(rs.NORMALS[side], grid.CELL_UNITS * 0.5))
    for other in placed.values():
        at = other.get("at") or ()
        if len(at) >= 2:
            ends.append((F(at[0]), F(at[1])))
    return ends


def shorter_walk(slots, ends):
    best, best_walk = slots[0], math.inf
    for slot in slots:
        at = slot.get("at") or ()
        if len(at) < 2:
            continue
        spot = (F(at[0]), F(at[1]))
        walk = 0.0
        for end in ends:
            walk += float(F(math.sqrt(F((spot[0] - end[0]) ** 2 + (spot[1] - end[1]) ** 2))))
        if walk < best_walk - 0.01:
            best, best_walk = slot, walk
    return best
