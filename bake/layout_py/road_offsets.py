"""RoadOffsets (src/shared/map/road_offsets.gd) for the bake: where a room's road meets each of its sides, one byte a side
(OFFSET_ZERO the middle, OFFSET_STEP to a unit), from a room's road snapshot (RoadFacts.snapshot, bake/layout_py/ground_model.py).
A crossing not asked is None. The game keeps the GDScript; tests/test_ground_model.py holds the two equal on the same snapshots."""
from __future__ import annotations

from bake.layout_py import godot_math as gm
from bake.layout_py.godot_values import Vector2, Vector3
from bake.shared import grid

OFFSET_STEP = 16.0
OFFSET_ZERO = 128
ALONG_EPSILON = 0.0001
SIDES = ("west", "north", "east", "south")
BACK_LEADS = 1
BACK_SECRET = 2


def zero():
    return bytes((OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO))


def offsets(facts, enabled=False, secrets=None):
    secrets = {} if secrets is None else secrets
    values = bytearray(zero())
    rid, rect, dims, sides = facts["id"], facts["rect"], facts["dims"], facts["sides"]
    for side in range(4):
        here = sides[side]
        across = partner(here, rid, side, enabled, secrets)
        span = side_span(rect, side)
        along = (span[0] + span[1]) * 0.5
        if across >= 0:
            at = here["crossing"][across]
            if at is not None:
                along = gm.clampf(at[1] if (side & 1) == 0 else at[0], span[0], span[1])
        toward = toward_at(rect, side, along)
        offset = toward[2] * dims[1] if (side & 1) == 0 else toward[0] * dims[0]
        values[side] = gm.clampi(gm.roundi(offset * OFFSET_STEP) + OFFSET_ZERO, 0, 255)
    return bytes(values)


def partner(here, rid, side, enabled, secrets):
    following, back = here["next"], here["back"]
    if not unknown(enabled, secrets, rid, SIDES[side], bool(here["secret"])):
        for target in here["targets"]:
            if target in following:
                return list(following).index(target)
    back_way = SIDES[(side + 2) & 3]
    for k in range(len(following)):
        if back[k] & BACK_LEADS and not unknown(enabled, secrets, following[k], back_way, bool(back[k] & BACK_SECRET)):
            return k
    return -1


def unknown(enabled, secrets, rid, direction, secret):
    return enabled and secret and direction not in secrets.get(rid, {})


def side_span(rect, side):
    end = gm.rect_end(rect)
    return Vector2(rect[1], end[1]) if (side & 1) == 0 else Vector2(rect[0], end[0])


def toward_at(rect, side, at):
    span = side_span(rect, side)
    along = ((at - span[0]) / gm.maxf(span[1] - span[0], ALONG_EPSILON) - 0.5) * grid.CELL_UNITS
    if abs(along) < gm.CMP_EPSILON:
        return gm.ZERO3
    return Vector3(0.0, 0.0, gm.r(-along)) if (side & 1) == 0 else Vector3(gm.r(along), 0.0, 0.0)
