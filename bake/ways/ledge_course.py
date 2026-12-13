"""A ledge's course up a face (GroundLedges.ledge_course on the land: zigzag, tread, shelf_along, ledge_band) and a shipped course
seated on the land (seated, seated_whole, ledge_whole): world units, x east, y up, z south; the foot, the lanes zigzagging up the face
inside the band the face holds, the top."""
from __future__ import annotations

import math

from bake.room_rules.model_pool import godot_hash
from bake.shared import vec32 as v

NAN = float("nan")
LANE_GRADE = 0.5
LANE_LONG = 8.0
FACE_OFF = 2.3
STEP = 0.4
OVER = 0.12
STRETCH_MOST = 0.8
BAND_MOST = 6.0
BAND_STEP = 0.5
BAND_LEAST = 1.0
BAND_MARGIN = 0.3
LANES_MOST = 8
SHELF_IN = 0.5
HOLD = 0.15
END_IN = 0.3
BACK = 6.0
REAL_DECIMALS = 6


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


def ledge_course(height_at, way):
    section = way["profile"]
    if not way.get("faces") or len(section) < 2:
        return []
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
    return zigzag(height_at, foot, top, up_line, aside)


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


def tread(height_at, foot, top, up_line, aside, span, across, h):
    found = clampf(h, foot[1] + END_IN, top[1] - END_IN)
    along = shelf_along(height_at, foot, up_line, aside, span, across, found)
    if math.isnan(along):
        return None
    start = _from(foot, aside, across)
    u = along + SHELF_IN
    while u <= along + FACE_OFF:
        at = v.add(start, v.mul(up_line, u))
        if float(height_at(at[0], at[1])) >= found - HOLD:
            return v.v3(at[0], h, at[1])
        u += 0.25
    return None


def ledge_band(height_at, foot, top, up_line, aside, span):
    heights = (foot[1] + END_IN, (foot[1] + top[1]) * 0.5, top[1] - END_IN)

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


def zigzag(height_at, foot, top, up_line, aside):
    rise = top[1] - foot[1]
    span = v.length(v.v2(top[0] - foot[0], top[2] - foot[2]))
    if rise <= 0.0 or span < 0.01:
        return []
    low_band, high_band = ledge_band(height_at, foot, top, up_line, aside, span)
    half = (high_band - low_band) * 0.5 - BAND_MARGIN
    if half < BAND_LEAST:
        return []
    centre = (low_band + high_band) * 0.5
    lane_long = min(half * 2.0, LANE_LONG)
    lanes = int(math.ceil(rise / (lane_long * LANE_GRADE) - 0.0001))
    if lanes > LANES_MOST:
        return []
    lanes = max(lanes, 1)
    lane_rise = rise / lanes
    half_lane = lane_rise / LANE_GRADE * 0.5
    pieces = max(int(math.ceil(half_lane * 2.0 / STEP)), 2)
    course = [foot]
    first = tread(height_at, foot, top, up_line, aside, span, centre + half_lane, foot[1])
    if first is None:
        return []
    course.append(first)
    side = 1.0
    for lane in range(lanes):
        low = foot[1] + lane_rise * lane
        for k in range(1, pieces + 1):
            t = float(k) / pieces
            a, b = half_lane * side, -half_lane * side
            p = tread(height_at, foot, top, up_line, aside, span, centre + (a + (b - a) * t), low + lane_rise * t)
            if p is None:
                return []
            course.append(p)
        side = -side
    course.append(top)
    return course


def ledge_whole(course):
    for k in range(1, len(course) - 2):
        a, b = course[k], course[k + 1]
        if abs(b[1] - a[1]) > STRETCH_MOST * max(math.sqrt((b[0] - a[0]) ** 2 + (b[2] - a[2]) ** 2), 0.05):
            return False
    return len(course) >= 4


def seated_whole(course):
    if not ledge_whole(course):
        return False
    for k in (0, len(course) - 2):
        a, b = course[k], course[k + 1]
        if abs(b[1] - a[1]) > STRETCH_MOST * max(v.length(v.v2(b[0] - a[0], b[2] - a[2])), 0.05):
            return False
    return True


def seated(course, height_at):
    last = len(course) - 1
    return [v.v3(p[0], float(height_at(p[0], p[2])) + (0.0 if i in (0, last) else OVER), p[2]) for i, p in enumerate(course)]
