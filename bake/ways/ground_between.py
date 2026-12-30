"""The ground way between two ends (GroundWays.between, land_stages): the profile sampled over the land (or the two rooms' floors),
its piece, a ledge's course and its two legs planned on the land it is given (none that stands: a ladder, chosen by "no course"; as_piece() is how a way becomes another piece, and only a ledge keeps course and legs), and a ladder's stages up each face of the land."""
from __future__ import annotations

import math

from bake.ways import ground_piece, ledge_course
from bake.shared import vec32 as v
from bake.ways.ground_faces import FLAT, SAMPLE
from bake.ways.way_records import Packed

STAGE_STEP = 0.1
STAGE_CLEAR = 0.12
STAGE_LEAN = 0.6
STAGE_MOST = 6.0
NO_COURSE = "no course"


def clampf(value, low, high):
    return low if value < low else high if value > high else value


def as_piece(way, piece, by):
    way["piece"] = piece
    way["chosen_by"] = by
    if piece != "ledge":
        way.pop("course", None)
        way.pop("legs", None)


def between(laid, a, b, land, hand="", decked=False, laid_model=False, land_a=False, land_b=False, said="", wide=True, path=False):
    run = v.length(v.v2(b[0] - a[0], b[2] - a[2]))
    count = max(int(math.ceil(run / SAMPLE)), 1)
    points = [v.lerp(a, b, float(i) / count) for i in range(count + 1)]
    sampled = [] if laid_model else [i for i in range(1, count) if land or (land_a if float(i) / count < 0.5 else land_b)]
    for i, y in zip(sampled, laid.at_many([points[i][0] for i in sampled], [points[i][2] for i in sampled]) if sampled else ()):
        points[i] = v.with_y(points[i], y)
    if not laid_model and not land:
        held = set(sampled)
        for i in range(count + 1):
            if i not in held:
                points[i] = v.with_y(points[i], a[1] if float(i) / count < 0.5 else b[1])
    section = Packed(points)
    result = {"a": a, "b": b, "profile": section, "rise": b[1] - a[1], "run": run, "face": [], "land": land}
    result["piece"] = "model" if laid_model else "rope" if decked else ground_piece.choose(result, hand, said, wide, path)
    if result["piece"] == "ledge":
        result["faces"] = [result["face"]]
        course, legs = ledge_course.planned(laid.at, result)
        if course:
            result["course"] = Packed(course)
            result["legs"] = [Packed(leg) for leg in legs]
        else:
            as_piece(result, "ladder", NO_COURSE)
    if result["piece"] == "ladder" and land:
        result["stages"] = land_stages(laid, result)
    return result


def _along(laid, low, way, t):
    return laid.at(low[0] + way[0] * t, low[2] + way[1] * t)


def land_stages(laid, way, upper=float("nan")):
    section = way["profile"]
    top_index = len(section) - 1
    stages = []
    for face in way.get("faces") or []:
        first = int(clampf(int(face[0]), 0, top_index))
        last = int(clampf(int(face[1]), first, top_index))
        if last <= first:
            continue
        low = section[first] if section[first][1] <= section[last][1] else section[last]
        high = section[last] if low == section[first] else section[first]
        span = v.v2(high[0] - low[0], high[2] - low[2])
        run = v.length(span)
        heading = v.div(span, run) if run > 0.01 else (0.0, 1.0)
        half = (low[1] + high[1]) * 0.5
        face_t = run * 0.5
        t = 0.0
        while t <= run:
            if _along(laid, low, heading, t) >= half:
                face_t = t
                break
            t += STAGE_STEP
        rim_t = run
        wanted = (high[1] if math.isnan(upper) else max(upper, high[1])) - FLAT * 0.5
        t = face_t
        while t <= run:
            if _along(laid, low, heading, t) >= wanted:
                rim_t = min(t + STAGE_STEP, run)
                break
            t += STAGE_STEP
        lean = clampf((high[1] - low[1]) * 0.1, STAGE_CLEAR, STAGE_LEAN)
        foot_t = max(face_t - lean, 0.0)
        foot = v.v3(low[0] + heading[0] * foot_t, 0.0, low[2] + heading[1] * foot_t)
        foot = v.with_y(foot, laid.at(foot[0], foot[2]))
        top = v.v3(low[0] + heading[0] * rim_t, 0.0, low[2] + heading[1] * rim_t)
        top = v.with_y(top, laid.at(top[0], top[2]))
        against_t = max(face_t - STAGE_CLEAR, 0.0)
        count = max(int(math.ceil((top[1] - foot[1]) / STAGE_MOST)), 1)
        start = foot
        for k in range(1, count):
            weight = float(k) / count
            joint = v.v3(low[0] + heading[0] * against_t, foot[1] + (top[1] - foot[1]) * weight, low[2] + heading[1] * against_t)
            stages.append([start, joint])
            start = joint
        stages.append([start, top])
    return stages
