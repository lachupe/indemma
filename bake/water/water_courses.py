"""A hand course's water levels (water_bake.plan()): the lowest ground across a course and its flat stretches stepping down. A hand's course
reads the ground to BANK_REACH beyond its width (water_bake.plan() passes the half width grown by it): the bank rule's own reach, so the water
steps down to the lower land beside it where it would stand over it (a stream on a cliff top, RV.1 and RV.5, the user, 2026-11-03: "drop them to
the lower levels ... be natural") and the bank rule finds no ledge there."""
from __future__ import annotations

import numpy as np

from bake.shared.grid import UNIT
from bake.surface.surface_window import bilinear_pts
from bake.water import water_verdict
from bake.shared.common import f16

## A hand course's water over its bed, the least fall that starts a new stretch, the shortest stretch (points along the course).
COURSE_DEPTH = 0.35
STEP_Q = 0.5
REACH_MIN = 4
## The shortest stretch a course's drop over its ground makes (points along the course; three to a point of the grid).
DROP_SPAN = 3
## A stretch shorter than this (path samples, three to a point) between two others is a tread of a staircase, not a place the water rests: a hand's
## course takes the level below it from where the tread began, so a cliff is one fall (or a few) and not a flight of square flat steps.
TREAD_MIN = 6


def across_ground(h, path, half, samples=5, ends=False):
    """The lowest ground across a course's width at each of its points (x, y points): h sampled on the line's normal from -half to +half
    units. With `ends` (a hand's course) the water runs on a little past the line's ends, so the first and last point also take the ground
    of the line's two ends carried on (along the tangent, out to twice `half`: the water spreads past the line's end in a blob)."""
    path = np.asarray(path, np.float64)
    samples = max(samples, 2 * int(np.ceil(half / 2.0)) + 1)          # (a sample every 2 units across, wide swaths too)
    tangent = np.gradient(path, axis=0) if len(path) > 1 else np.array([[1.0, 0.0]])
    tangent = tangent / np.maximum(np.hypot(tangent[:, 0], tangent[:, 1]), 1e-9)[:, None]
    normal = np.stack([-tangent[:, 1], tangent[:, 0]], axis=1)

    def across(points, norm):
        return np.min([bilinear_pts(h, points + norm * (t / UNIT)) for t in np.linspace(-half, half, samples)], axis=0)

    out = across(path, normal)
    for end, way in ((0, -1.0), (len(path) - 1, 1.0)) if ends else ():
        beyond = np.array([path[end] + tangent[end] * way * (u / UNIT) for u in np.linspace(2.0, 2.0 * max(half, 2.0), 6)])
        low = float(across(beyond, np.repeat(normal[end][None], len(beyond), axis=0)).min())
        span = slice(max(end - DROP_SPAN + 1, 0), end + 1) if end else slice(0, DROP_SPAN)
        out[span] = np.minimum(out[span], low)              # (a stretch of DROP_SPAN samples at the end, a seed to hold its water)
    return out


def course_stretches(bed, ground, cap, floor_end=-np.inf, tread=0):
    """A course's water: (W, [(first, past, level)], rose). W is the running minimum of its bed plus COURSE_DEPTH and of `cap` (the room or
    lake it leaves), raised to `floor_end` (the room it ends in; `rose` how far). The water is flat stretches stepping down: a new one where
    W falls by STEP_Q after REACH_MIN * 3 points, and where the lowest ground across the course (`ground`) lies more than
    water_verdict.DROP_MOST under the stretch. A stretch stands at W at its first point, but never more than DROP_MOST less STEP_Q and the bank's rise (BANK_RISE_FAR: the
    bank pass wants the sheet plus that, and leaves a point it would raise by more than DROP_MOST) over the ground across its first DROP_SPAN points, nor over the stretch above: the water drops where it would overflow (its bed cut into the slope
    there), no stretch stands an aqueduct of banks over a falling slope (the user, 2026-11-03: "Rivers must be dropped, where they
    overflow"; RV.5 stood 24 over the ground beside it)."""
    ground = np.asarray(ground, np.float64)
    W = np.minimum.accumulate(np.minimum(np.asarray(bed, np.float64) + COURSE_DEPTH, cap))
    rose = float(max(floor_end - W[-1], 0.0))
    W = np.maximum(W, floor_end)

    def level_at(a, above):
        return max(float(f16(min(float(W[a]), float(ground[a:a + DROP_SPAN].min()) + water_verdict.DROP_MOST - STEP_Q - water_verdict.BANK_RISE_FAR, above))), floor_end)

    out = []
    a, level = 0, level_at(0, np.inf)
    for k in range(1, len(W)):
        if (W[k] < W[a] - STEP_Q and (k - a) >= REACH_MIN * 3) or ((k - a) >= DROP_SPAN and ground[k] + water_verdict.DROP_MOST - water_verdict.BANK_RISE_FAR < level):
            below = level_at(k, level)
            if below < level:
                out.append((a, k, level))
                a, level = k, below
    out.append((a, len(W), level))
    if tread:
        out = absorb_treads(out, tread)
    return W, out, rose


def absorb_treads(stretches, tread):
    """`stretches` ([(first, past, level)]) without the middle ones shorter than `tread` samples: each is taken by the stretch below it (the
    water falls from where the tread began; it never holds a flat step a point long, the staircase of a cliff)."""
    out, start = [], None
    for k, (a, b, level) in enumerate(stretches):
        if 0 < k < len(stretches) - 1 and b - a < tread:
            start = a if start is None else start
            continue
        out.append((a if start is None else start, b, level))
        start = None
    return out


def step_rivers(C, rooms, links, reach_of, reaches, river_set, bridge_links, falls, half):
    """The step between two bodies of water side by side whose levels stand more than DROP_MOST apart (a swamp at 15.65 beside a swamp at 8.79,
    Misty Swamp 112393 and 112224; the user, 2026-11-03: give the lower its water and a cascade or fall between): a course from the higher
    body's middle to the lower's, down which the water steps (course_stretches()), so the upper water no longer stands over the lower body's
    land. A rule of the levels, no room named: only two rooms of water (a lake or a pond against land stays as it is), never across a bridge
    (the deck's water is its own), never beside a river room (its line steps down already: plan()) nor at a hand's fall. The course reads
    no more ground than its own width (`reach` 0; a hand's course reads BANK_REACH beyond its width). Called by water_bake.plan()."""
    out, seen = [], set()
    for a, b in sorted(links, key=lambda ab: (str(ab[0]), str(ab[1]))):
        if a in river_set or b in river_set or (a, b) in bridge_links or (b, a) in bridge_links or (a, b) in falls or (b, a) in falls:
            continue
        ka, kb = reach_of[a], reach_of[b]
        if ka == kb or frozenset((a, b)) in seen:
            continue
        la, lb = reaches[ka]["level"], reaches[kb]["level"]
        if abs(la - lb) <= water_verdict.DROP_MOST:
            continue
        hi, lo = (a, b) if la > lb else (b, a)
        seen.add(frozenset((a, b)))
        p0 = np.array([C.plate_by_id[hi]["ci"], C.plate_by_id[hi]["cj"]], np.float64)
        p1 = np.array([C.plate_by_id[lo]["ci"], C.plate_by_id[lo]["cj"]], np.float64)
        n = max(int(np.hypot(*(p1 - p0)) * 3), 4)
        out.append({"id": "ST.%s-%s" % (hi, lo), "dense": p0 + (p1 - p0) * np.linspace(0.0, 1.0, n + 1)[:, None], "half": half, "reach": 0.0})
    return out
