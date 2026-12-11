"""A room's place as the hand states it (MapLayout.hand_position, hand_local; RoomPositions.hand_size, hand_scale, hand_shift,
take_hand_rect): the cell and exact point it is put at, the cell it was on when put there, its size, scale and growth to the north-east,
and the rectangle it then takes in its frame."""
from __future__ import annotations

import math

from bake.room_rules.side_records.geometry import F, RECT_EPSILON, is_equal_approx

ROOM_SIZE_MIN = 0.25
ROOM_SIZE_MAX = 6.0
ONE = (F(1.0), F(1.0))


def roundi(value):
    return int(math.copysign(math.floor(abs(value) + 0.5), value))


def centre_cell(centre, storey):
    return (math.ceil(float(centre[0]) - 0.5 - float(RECT_EPSILON)), math.ceil(float(centre[1]) - 0.5 - float(RECT_EPSILON)), storey)


def _point(values, z):
    return (F(float(values[0])), F(float(values[1])), F(float(values[2])) if len(values) > 2 else F(float(z)))


def _was(entry, base):
    was = entry.get("was")
    if isinstance(was, list) and len(was) >= 2:
        return (roundi(float(was[0])), roundi(float(was[1])), roundi(float(was[2])) if len(was) > 2 else base[2])
    return None


def hand_position(state, rid):
    entry = state.hand.get(rid)
    if not isinstance(entry, dict):
        return {}
    keep = bool(entry.get("keep", False))
    base = state.cell(rid) if rid in state.rooms else (0, 0, 0)
    result = {"at": (0, 0, 0), "exact": (F(0.0), F(0.0), F(0.0)), "frame": "", "was": None, "keep": keep}
    at = entry.get("at")
    if isinstance(at, list) and len(at) >= 2:
        exact = _point(at, base[2])
        result["exact"] = exact
        result["at"] = centre_cell(exact, roundi(float(exact[2])))
    elif not keep:
        return {}
    result["was"] = _was(entry, base)
    return result


def hand_local(state, rid):
    entry = state.hand.get(rid)
    local = entry.get("local") if isinstance(entry, dict) else None
    if not isinstance(local, dict) or not isinstance(local.get("at"), list) or len(local["at"]) < 2:
        return {}
    base = state.cell(rid) if rid in state.rooms else (0, 0, 0)
    exact = _point(local["at"], base[2])
    return {"at": centre_cell(exact, roundi(float(exact[2]))), "exact": exact, "frame": str(local.get("space", "")),
            "was": _was(local, base), "keep": False, "field": "local"}


def size_frame(entry):
    size = entry.get("size")
    if not isinstance(size, dict) or str(size.get("in", "")) != "local":
        return ""
    local = entry.get("local")
    return str(local.get("space", "")) if isinstance(local, dict) else ""


def size_line(state, rid, frame):
    entry = state.hand.get(rid)
    size = entry.get("size") if isinstance(entry, dict) else None
    if not isinstance(size, dict) or not isinstance(size.get("cells"), list) or len(size["cells"]) != 2:
        return {}
    if size_frame(entry) != frame:
        return {}
    return size


def hand_size(state, rid, frame):
    size = size_line(state, rid, frame)
    if not size:
        return ONE
    cells = size["cells"]
    return tuple(F(min(max(float(value), ROOM_SIZE_MIN), ROOM_SIZE_MAX)) for value in cells)


def hand_scale(state, rid):
    entry = state.hand.get(rid)
    scale = entry.get("scale") if isinstance(entry, dict) else None
    if isinstance(scale, (int, float)) and not isinstance(scale, bool) and 0.0 < float(scale) <= 1.0:
        return float(scale)
    return None


def hand_shift(state, rid, frame):
    size = size_line(state, rid, frame)
    if not size or str(size.get("grow", "")) != "ne":
        return (F(0.0), F(0.0))
    width, height = hand_size(state, rid, frame)
    return ((width - F(1.0)) * F(0.5), (height - F(1.0)) * F(0.5))


def take_hand_rect(state, rid, frame, cell, exact):
    size = hand_size(state, rid, frame)
    if size != ONE:
        state.sizes[rid] = size
    scale = hand_scale(state, rid)
    if scale is not None:
        state.scales[rid] = scale
    shift = hand_shift(state, rid, frame)
    x, y = (exact[0], exact[1]) if exact is not None else (F(cell[0]), F(cell[1]))
    centre = (F(x + shift[0]), F(y + shift[1]))
    at = centre_cell(centre, cell[2])
    if is_equal_approx(float(centre[0]), float(at[0])) and is_equal_approx(float(centre[1]), float(at[1])):
        state.centres.pop(rid, None)
    else:
        state.centres[rid] = centre
    return at
