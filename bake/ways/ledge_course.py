"""A ledge up a face (GroundLedges on the land: planned, starts, zigzag, tread, shelf_along, ledge_band, ledge_whole, even, against_face, leg_of,
leg_walks, holds): world units, x east, y up, z south. The course is the face's foot, the lanes zigzagging up it inside the band it holds, the face's top. The
lanes are a rock shelf built out from the face: each tread keeps its planned height and stands LEDGE_OFF out from where the face reaches
that height, farther where a lane turns (ledge_shelf.stand_out). Its two legs are the walk from each room's end of the way to the first and the last tread: they follow the land, leaving
the way's own line clear of the shelf's rock, no steeper than ground that is no face. The rock is cut clear of the whole walk (ledge_shelf.room);
a leg it can not be cut clear of comes in from beside the lane's end, or is refused. A course stands only with both (holds()); where the
first start has none, planned() starts the lanes elsewhere: the other side first, the middle moved along the band, more and shorter lanes.
On a face taller than a ladder climbs (way_shape.ladder_most()) where none stands so, the lanes start and end at the land's own height
beside the way's line (tilted: face_ends(), lane_levels()), for a foot or a rim that slopes along the face."""
from __future__ import annotations

import itertools
import math

from bake.room_rules.model_pool import godot_hash
from bake.shared import vec32 as v
from bake.shared import way_shape
from bake.ways import ledge_shelf
from bake.ways.ground_faces import FACE_GRADE, SAMPLE
from bake.ways.ledge_shelf import LANE_GRADE

NAN = float("nan")
LANE_LONG = 8.0
LEDGE_OFF = 0.75
BEHIND = (0.75, 1.2, 1.55, 1.9)
BURIED_MOST = 0.45
HANGING_MOST = 0.35
BACK_TOP = 0.9
JUT_MOST = 3.0
STEP = 0.4
STRETCH_MOST = 0.8
BAND_MOST = 6.0
BAND_STEP = 0.5
BAND_LEAST = 1.0
BAND_MARGIN = 0.3
LANES_MOST = 8
END_IN = 0.3
BACK = 6.0
REAL_DECIMALS = 6
LANES_MORE = 2
SHELF_OUT = 1.25
BESIDE = 1.25
ON_LAND = 0.01
NEAR = 0.0001
FACE_STEP = 0.25
LEVEL_ROUNDS = 4


def clampf(value, low, high):
    return low if value < low else high if value > high else value


def real_text(value):
    if value == float(int(value)):
        return "%d.0" % int(value)
    decimals = REAL_DECIMALS
    if abs(value) > 10.0:
        decimals -= math.floor(math.log10(abs(value)))
    text = "%.*f" % (max(decimals, 0), value)
    if "." in text:
        text = text.rstrip("0").rstrip(".")
    return text


def vector_text(p):
    return "(" + ", ".join(real_text(c) for c in p) + ")"


def flipped(section):
    return abs(godot_hash("%s|%s" % (vector_text(section[0]), vector_text(section[-1])))) % 2 == 1


def _frame(way):
    section = way["profile"]
    first, last = int(way["face"][0]), int(way["face"][1])
    foot = section[first] if section[first][1] <= section[last][1] else section[last]
    top = section[last] if foot == section[first] else section[first]
    level = v.v2(top[0] - foot[0], top[2] - foot[2])
    if v.length(level) < 0.01:
        level = v.v2(section[-1][0] - section[0][0], section[-1][2] - section[0][2])
    up_line = v.normalized(level) if v.length(level) > 0.001 else (1.0, 0.0)
    aside = (-up_line[1], up_line[0])
    if flipped(section):
        aside = (-aside[0], -aside[1])
    below, above = list(section[:first + 1]), list(reversed(section[last:]))
    return (foot, top, up_line, aside) + ((below, above) if foot == section[first] else (above, below))


def planned(height_at, way):
    if not way.get("faces") or len(way["profile"]) < 2:
        return [], []
    foot, top, up_line, aside, below, above = _frame(way)
    for tilted in (False, True) if top[1] - foot[1] > way_shape.ladder_most() else (False,):
        for side, centre, lanes in starts(height_at, foot, top, up_line, aside, tilted):
            course = lanes_up(height_at, foot, top, up_line, side, centre, lanes, tilted)
            if not ledge_whole(course) or not even(course) or not against_face(height_at, course):
                continue
            legs = [leg_of(height_at, course, below, up_line, -1.0), leg_of(height_at, course, above, up_line, 1.0)]
            if all(legs):
                return course, legs
    return [], []


def _from(foot, aside, across):
    return v.add((foot[0], foot[2]), v.mul(aside, across))


def shelf_along(height_at, foot, up_line, aside, span, across, h):
    start = _from(foot, aside, across)
    u = -BACK
    at = v.add(start, v.mul(up_line, u))
    below = float(height_at(at[0], at[1]))
    under = below < h
    while u < span + BACK:
        step = u + 0.25
        at = v.add(start, v.mul(up_line, step))
        height = float(height_at(at[0], at[1]))
        if under and height >= h:
            return u + 0.25 * clampf((h - below) / max(height - below, 0.001), 0.0, 1.0)
        under = under or height < h
        below = height
        u = step
    return NAN


def face_ends(height_at, foot, top, up_line, aside, span, across):
    middle = shelf_along(height_at, foot, up_line, aside, span, across, (foot[1] + top[1]) * 0.5)
    if math.isnan(middle):
        return None
    start = _from(foot, aside, across)
    ends = []
    for way in (-FACE_STEP, FACE_STEP):
        u = middle + way
        at = v.add(start, v.mul(up_line, u))
        height = float(height_at(at[0], at[1]))
        while -BACK <= u <= span + BACK:
            u += way
            at = v.add(start, v.mul(up_line, u))
            beyond = float(height_at(at[0], at[1]))
            if (beyond - height) / way <= FACE_GRADE:
                break
            height = beyond
        ends.append(height)
    return tuple(ends)


def tread(height_at, foot, top, up_line, aside, span, across, h, out=0.0, tilted=False):
    ends = face_ends(height_at, foot, top, up_line, aside, span, across) if tilted else (foot[1], top[1])
    if ends is None:
        return None
    found = clampf(h, ends[0] + END_IN, ends[1] - END_IN)
    along = shelf_along(height_at, foot, up_line, aside, span, across, found)
    if math.isnan(along):
        return None
    at = v.add(_from(foot, aside, across), v.mul(up_line, along - LEDGE_OFF - out))
    return v.v3(at[0], h, at[1])


def ledge_band(height_at, foot, top, up_line, aside, span, tilted=False):
    middle = (foot[1] + top[1]) * 0.5
    heights = (middle,) if tilted else (foot[1] + END_IN, middle, top[1] - END_IN)

    def whole(across):
        return all(not math.isnan(shelf_along(height_at, foot, up_line, aside, span, across, h)) for h in heights)

    if not whole(0.0):
        return 0.0, 0.0
    band = [0.0, 0.0]
    for way in (-1.0, 1.0):
        at = BAND_STEP
        while at <= BAND_MOST and whole(at * way):
            at += BAND_STEP
        if way < 0.0:
            band[0] = v.r(-(at - BAND_STEP))
        else:
            band[1] = v.r(at - BAND_STEP)
    return band[0], band[1]


def starts(height_at, foot, top, up_line, aside, tilted=False):
    rise = top[1] - foot[1]
    span = v.length(v.v2(top[0] - foot[0], top[2] - foot[2]))
    if rise <= 0.0 or span < 0.01:
        return
    low_band, high_band = ledge_band(height_at, foot, top, up_line, aside, span, tilted)
    half = (high_band - low_band) * 0.5 - BAND_MARGIN
    if half < BAND_LEAST:
        return
    middle = (low_band + high_band) * 0.5
    least = max(int(math.ceil(rise / (min(half * 2.0, LANE_LONG) * LANE_GRADE) - 0.0001)), 1)
    for lanes in range(least, min(least + LANES_MORE, LANES_MOST) + 1):
        slack = half - rise / lanes / LANE_GRADE * 0.5
        for k in range(int(math.floor(max(slack, 0.0) / BAND_STEP + 0.0001)) + 1):
            for moved in ((0.0,) if k == 0 else (k * BAND_STEP, -k * BAND_STEP)):
                yield aside, middle + moved, lanes
                yield (-aside[0], -aside[1]), -(middle + moved), lanes


def lane_levels(height_at, foot, top, up_line, aside, span, centre, lanes):
    low, high = foot[1], top[1]
    last = -1.0 if lanes % 2 else 1.0
    for _ in range(LEVEL_ROUNDS):
        half_lane = (high - low) / lanes / LANE_GRADE * 0.5
        ends = [face_ends(height_at, foot, top, up_line, aside, span, centre + half_lane * side) for side in (1.0, last)]
        if None in ends or ends[1][1] - ends[0][0] <= 0.0:
            return None
        low, high = ends[0][0], ends[1][1]
    return low, high


def lanes_up(height_at, foot, top, up_line, aside, centre, lanes, tilted=False):
    span = v.length(v.v2(top[0] - foot[0], top[2] - foot[2]))
    levels = lane_levels(height_at, foot, top, up_line, aside, span, centre, lanes) if tilted else (foot[1], top[1])
    if levels is None:
        return []
    lowest, highest = levels
    lane_rise = (highest - lowest) / lanes
    half_lane = lane_rise / LANE_GRADE * 0.5
    pieces = max(int(math.ceil(half_lane * 2.0 / STEP)), 2)
    course = [foot]
    first = tread(height_at, foot, top, up_line, aside, span, centre + half_lane, lowest,
                  ledge_shelf.stand_out(0, lanes, 0.0, half_lane * 2.0), tilted)
    if first is None:
        return []
    course.append(first)
    side = 1.0
    for lane in range(lanes):
        low = lowest + lane_rise * lane
        for k in range(1, pieces + 1):
            t = float(k) / pieces
            a, b = half_lane * side, -half_lane * side
            p = tread(height_at, foot, top, up_line, aside, span, centre + (a + (b - a) * t), low + lane_rise * t,
                      ledge_shelf.stand_out(lane, lanes, half_lane * 2.0 * t, half_lane * 2.0 * (1.0 - t)), tilted)
            if p is None:
                return []
            course.append(p)
        side = -side
    course.append(top)
    return course


def zigzag(height_at, foot, top, up_line, aside):
    for side, centre, lanes in starts(height_at, foot, top, up_line, aside):
        return lanes_up(height_at, foot, top, up_line, side, centre, lanes)
    return []


def ledge_whole(course):
    for k in range(1, len(course) - 2):
        a, b = course[k], course[k + 1]
        if abs(b[1] - a[1]) > STRETCH_MOST * max(_apart(a, b), 0.05):
            return False
    return len(course) >= 4


def even(course):
    return all(_apart(a, b) <= JUT_MOST for a, b in itertools.pairwise(course[1:-1]))


def walked_shelf(course):
    outs = ledge_shelf.outs(course)
    points = [(course[1], outs[0])] if outs else []
    for a, b, near, far in zip(course[1:-2], course[2:-1], outs[:-1], outs[1:], strict=True):
        count = max(int(math.ceil(_apart(a, b) / SAMPLE - NEAR)), 1)
        points += [(v.lerp(a, b, k / count), near + (far - near) * k / count) for k in range(1, count)] + [(b, far)]
    return points


def contact(height_at, course):
    foot, top = course[0], course[-1]
    up_line = v.normalized(v.v2(top[0] - foot[0], top[2] - foot[2]))
    buried = hanging = -math.inf
    for p, out in walked_shelf(course):
        at = (p[0], p[2])
        buried = max(buried, float(height_at(*at)) - p[1])
        held = [float(height_at(*v.add(at, v.mul(up_line, u + out)))) for u in BEHIND]
        hanging = max(hanging, p[1] - max(held), p[1] - BACK_TOP - held[-1])
    return buried, hanging


def against_face(height_at, course, slack=0.0):
    buried, hanging = contact(height_at, course)
    return buried <= BURIED_MOST + slack and hanging <= HANGING_MOST + slack


def _apart(a, b):
    return math.sqrt((b[0] - a[0]) ** 2 + (b[2] - a[2]) ** 2)


def _line(a, b):
    count = int(math.ceil(_apart(a, b) / SAMPLE - NEAR))
    return [v.v3(a[0] + (b[0] - a[0]) * k / count, 0.0, a[2] + (b[2] - a[2]) * k / count) for k in range(1, count + 1)]


def leg_of(height_at, course, side, up_line, out):
    end, inner = (course[1], course[2]) if out < 0.0 else (course[-2], course[-3])
    along = (end[0] - inner[0]) * -up_line[1] + (end[2] - inner[2]) * up_line[0]
    lane = (-up_line[1], up_line[0]) if along > 0.0 else (up_line[1], -up_line[0])
    for k in range(len(side) - 1, -1, -1):
        left = side[k]
        clear = ((left[0] - end[0]) * up_line[0] + (left[2] - end[2]) * up_line[1]) * out
        if clear < SHELF_OUT and k > 0:
            continue
        clear = max(clear, 0.0) * out
        for aside in (0.0, BESIDE):
            by = v.v3(end[0] + lane[0] * aside, 0.0, end[2] + lane[1] * aside)
            turn = v.v3(by[0] + up_line[0] * clear, 0.0, by[2] + up_line[1] * clear)
            beside = [p for p in _line(left, turn) + _line(turn, by) + _line(by, end) if _apart(p, end) >= LEDGE_OFF - NEAR]
            leg = side[:k + 1] + [v.with_y(p, height_at(p[0], p[2])) for p in beside]
            if leg_walks(height_at, course, leg, end):
                return leg
    return []


def leg_walks(height_at, course, leg, end, slack=0.0):
    if not leg:
        return False
    for a, b in itertools.pairwise(leg):
        level = _apart(a, b)
        if level > SAMPLE + ON_LAND or abs(b[1] - a[1]) > FACE_GRADE * max(level, 0.05) + slack:
            return False
    if any(abs(float(height_at(p[0], p[2])) - p[1]) > ON_LAND + slack for p in leg[1:]):
        return False
    last = leg[-1]
    level = _apart(last, end)
    if level > LEDGE_OFF + SAMPLE + ON_LAND or abs(end[1] - last[1]) > STRETCH_MOST * max(level, 0.05) + slack:
        return False
    for t in (0.25, 0.5, 0.75):
        p = v.lerp(last, end, t)
        if float(height_at(p[0], p[2])) - p[1] > BURIED_MOST + slack:
            return False
    return ledge_shelf.clear(course, leg, end, slack)


def holds(height_at, course, legs, slack=0.0):
    return len(legs) == 2 and ledge_whole(course) and even(course) and against_face(height_at, course, slack) and \
        leg_walks(height_at, course, legs[0], course[1], slack) and leg_walks(height_at, course, legs[1], course[-2], slack)
