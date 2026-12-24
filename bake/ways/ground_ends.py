"""Where a ground way leaves each of its two rooms (GroundWays.end_of, meet_floor, model_ends, model_axis, plate_head, aside_of,
aside_of_mouth, shifted_end, wide_enough, on_land): the room's edge toward the other kept inside its rect, walked in to where the land
meets its floor; a laid model's foot run out from its head; both ends moved aside from a fall or a mouth."""
from __future__ import annotations

import math

from bake.layout.land_layout import EDGE_INSET, OFFSETS, RIM_INSET
from bake.shared import grid, meet, plate_rim
from bake.shared import vec32 as v
from bake.ways.ground_faces import CLIMB_RISE_LEAST, FLAT, SAMPLE
from bake.shared.ground_reach import side_toward

CELL = grid.CELL_UNITS
EDGE_KEEP = 1.6
MODEL_GRADE = 0.6
MODEL_INSET = 0.5
FALL_ASIDE = CELL
MOUTH_ASIDE = 5.0
LEDGE_ROOM = 0.75
SIDES = ("west", "north", "east", "south")
WORLD = ""


def rect(laid, rid):
    return v.rect(laid.rect_of(rid))


def bounds(laid, rid, inset):
    left, top, wide, deep = rect(laid, rid)
    right, bottom = v.end((left, top, wide, deep))
    return left * CELL + inset, right * CELL - inset, -bottom * CELL + inset, -top * CELL - inset


def clampf(value, low, high):
    return low if value < low else high if value > high else value


def on_land(laid, a, b):
    return laid.has_land() and laid.frame_of(a) == WORLD and laid.land_holds(a) and laid.land_holds(b)


def meet_floor(laid, rid, end):
    if not laid.has_land() or not laid.land_holds(rid):
        return end
    stand = laid.stand_height(rid)
    if abs(end[1] - stand) <= FLAT:
        return end
    middle = v.center(rect(laid, rid))
    centre = v.v3(middle[0] * CELL, stand, -middle[1] * CELL)
    run = v.length(v.v2(centre[0] - end[0], centre[2] - end[2]))
    for i in range(1, int(run // SAMPLE) + 1):
        p = v.lerp(end, centre, i * SAMPLE / run)
        p = v.with_y(p, laid.at(p[0], p[2]))
        if abs(p[1] - stand) <= FLAT:
            return p
    return v.with_y(centre, laid.at(centre[0], centre[2]))


def way_end(laid, rid, far):
    side = side_toward(laid, rid, far)
    if far not in laid.rooms:
        return v.v3(*laid.edge_point(rid, side))
    left, top, w, h = rect(laid, rid)
    mx, my = left + w * 0.5, top + h * 0.5
    tx, ty = laid.centre_of(far)
    toward = (tx - mx, ty - my)
    if math.hypot(*toward) < 0.0001:
        offset = OFFSETS[side] if 0 <= side < 4 else (0, 0)
        toward = offset if offset != (0, 0) else (1.0, 0.0)
    length = math.hypot(*toward)
    hx, hy = toward[0] / length, toward[1] / length
    reach = math.inf
    if abs(hx) > 0.0001:
        reach = min(reach, w * 0.5 / abs(hx))
    if abs(hy) > 0.0001:
        reach = min(reach, h * 0.5 / abs(hy))
    reach *= CELL
    on_land = laid.land_holds(rid)
    fx, fy = mx * CELL, my * CELL
    rim = laid.plate_rim(rid) if on_land else None
    if rim:
        reach = rim_reach_along(rim[1], rim[0], (fx, fy), (hx, hy), reach)
    else:
        reach -= EDGE_INSET
    x, z = fx + hx * max(reach, 0.0), -(fy + hy * max(reach, 0.0))
    return v.v3(x, laid.at(x, z) if on_land else laid.stand_height(rid), z)


def rim_reach_along(radii, centre, start, heading, limit):
    def inside(distance):
        ox = start[0] + heading[0] * distance - centre[0]
        oy = start[1] + heading[1] * distance - centre[1]
        return math.hypot(ox, oy) <= plate_rim.radius_toward(radii, math.atan2(oy, ox)) - RIM_INSET
    wanted = max(limit - RIM_INSET, 0.0)
    if not inside(0.0):
        return 0.0
    if inside(wanted):
        return wanted
    low, high = 0.0, wanted
    for _ in range(24):
        mid = (low + high) * 0.5
        if inside(mid):
            low = mid
        else:
            high = mid
    return low


def end_of(laid, rid, far):
    end = meet_floor(laid, rid, way_end(laid, rid, far))
    west, east, north, south = bounds(laid, rid, EDGE_KEEP)
    if west < east and north < south:
        kept = v.v3(clampf(end[0], west, east), end[1], clampf(end[2], north, south))
        if v.distance(kept, end) > 0.001:
            end = kept
            if laid.has_land() and laid.land_holds(rid):
                end = v.with_y(end, laid.at(end[0], end[2]))
    return end


def model_axis(laid, high, low):
    return {0: (-1.0, 0.0), 1: (0.0, -1.0), 2: (1.0, 0.0)}.get(side_toward(laid, high, low), (0.0, 1.0))


def plate_head(laid, high, low, head):
    if not laid.built(high) or laid.land_holds(high):
        return head
    side = side_toward(laid, high, low)
    plate, other = rect(laid, high), rect(laid, low)
    plate_end, other_end = v.end(plate), v.end(other)
    if side == 0:
        if not meet.on_one_line(plate[0], other_end[0]):
            return head
        line = plate[0] * CELL
    elif side == 2:
        if not meet.on_one_line(plate_end[0], other[0]):
            return head
        line = plate_end[0] * CELL
    elif side == 1:
        if not meet.on_one_line(plate_end[1], other[1]):
            return head
        line = -plate_end[1] * CELL
    else:
        if not meet.on_one_line(plate[1], other_end[1]):
            return head
        line = -plate[1] * CELL
    at = (line, head[1], head[2]) if side in (0, 2) else (head[0], head[1], line)
    return v.v3(at[0], laid.stand_height(high), at[2])


def model_ends(laid, lo, hi, a, b):
    low_id = lo if a[1] <= b[1] else hi
    low = a if low_id == lo else b
    high = b if low_id == lo else a
    high_id = hi if low_id == lo else lo
    high = plate_head(laid, high_id, low_id, high)
    away = model_axis(laid, high_id, low_id)
    wanted = max(abs(high[1] - low[1]) / MODEL_GRADE, max(v.dot(v.v2(low[0] - high[0], low[2] - high[2]), away), 0.0))
    west, east, north, south = bounds(laid, low_id, MODEL_INSET)
    reach = wanted
    for axis in range(2):
        step = away[axis]
        start = high[0] if axis == 0 else high[2]
        lo_edge, hi_edge = (west, east) if axis == 0 else (north, south)
        if step > 0.0001:
            reach = min(reach, (hi_edge - start) / step)
        elif step < -0.0001:
            reach = min(reach, (lo_edge - start) / step)
    reach = max(reach, 0.0)
    foot = v.v3(high[0] + away[0] * reach, 0.0, high[2] + away[1] * reach)
    held = laid.has_land() and laid.frame_of(low_id) == WORLD and laid.land_holds(low_id)
    foot = v.with_y(foot, laid.at(foot[0], foot[2]) if held else laid.stand_height(low_id))
    return [foot, high] if low_id == lo else [high, foot]


def aside_of_mouth(laid, lo, hi):
    for here, there in ((lo, hi), (hi, lo)):
        side = side_toward(laid, here, there)
        for portal in laid.portals_from(here):
            if str(portal.get("look", "")) == "model" and str(portal.get("dir", "")) == SIDES[side]:
                return (MOUTH_ASIDE, 0.0, 0.0) if side in (1, 3) else (0.0, 0.0, -MOUTH_ASIDE)
    return 0.0, 0.0, 0.0


def aside_of(laid, lo, hi, fall_aside=0.0):
    if fall_aside == 0.0:
        return aside_of_mouth(laid, lo, hi)
    sign = 1.0 if fall_aside > 0.0 else -1.0
    side = side_toward(laid, lo, hi)
    return (FALL_ASIDE * sign, 0.0, 0.0) if side in (1, 3) else (0.0, 0.0, -FALL_ASIDE * sign)


def shifted_end(laid, rid, end, aside):
    left, top, wide, deep = rect(laid, rid)
    right, bottom = v.end((left, top, wide, deep))
    moved = v.add(end, aside)
    x = clampf(moved[0], left * CELL + EDGE_KEEP, max(right * CELL - EDGE_KEEP, left * CELL + EDGE_KEEP))
    z = clampf(moved[2], -bottom * CELL + EDGE_KEEP, max(-top * CELL - EDGE_KEEP, -bottom * CELL + EDGE_KEEP))
    moved = v.v3(x, moved[1], z)
    if laid.has_land() and laid.land_holds(rid):
        moved = meet_floor(laid, rid, v.with_y(moved, laid.at(moved[0], moved[2])))
    return moved


def within(laid, rid, point):
    west, east, near, far = bounds(laid, rid, 0.0)
    return west <= point[0] <= east and near <= point[2] <= far


def over_the_water(laid, lo, hi, a, b):
    if not (laid.reach_of(lo) > 0 and laid.reach_of(hi) > 0 and laid.reach_of(lo) != laid.reach_of(hi)):
        return a, b
    stands = (laid.stand_height(lo), laid.stand_height(hi))
    if abs(stands[0] - stands[1]) < CLIMB_RISE_LEAST:
        return a, b
    low, high = (a, b) if stands[0] < stands[1] else (b, a)
    bottom, top = min(stands), max(stands)
    run = v.length(v.v2(high[0] - low[0], high[2] - low[2]))
    count = int(run // SAMPLE)
    if count < 2:
        return a, b
    points = [v.lerp(low, high, i * SAMPLE / run) for i in range(count + 1)]
    ground = [laid.at(p[0], p[2]) for p in points]
    first = 0
    while first < count and ground[first + 1] <= bottom + FLAT:
        first += 1
    last = count
    while last > first + 1 and ground[last - 1] >= top - FLAT:
        last -= 1
    below, above = (lo, hi) if stands[0] < stands[1] else (hi, lo)
    while first > 0 and not within(laid, below, points[first]):
        first -= 1
    while last < count and not within(laid, above, points[last]):
        last += 1
    low = v.with_y(points[first], max(ground[first], bottom))
    high = v.with_y(points[last], max(ground[last], top))
    return (low, high) if stands[0] < stands[1] else (high, low)


def wide_enough(laid, lo, hi):
    apart = v.sub(v.center(rect(laid, hi)), v.center(rect(laid, lo)))
    across = v.normalized((abs(apart[1]), abs(apart[0]))) if v.length(apart) > 0.001 else (1.0, 0.0)
    for rid in (lo, hi):
        size = rect(laid, rid)[2:]
        if abs(size[0] * across[0]) + abs(size[1] * across[1]) < LEDGE_ROOM - 0.001:
            return False
    return True
