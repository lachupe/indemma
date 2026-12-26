"""Where a way of a room of the cave shell stands (WayRules.shell_placed and its helpers): against the side its far room lies on,
in the column of the way up beneath, the shell's own wall depths, in the first corner no side passage climbs through
(Ways.in_passage()); rooms of a hand-made space keep their own rules."""
from __future__ import annotations

import itertools
import math

from bake.layout import land_layout
from bake.room_rules.room_facts import presentation
from bake.shared import way_shape as ws
from bake.shared.way_shape import fposmod
from bake.ways import ground_plan, room_slots as rs, way_columns as columns

SHELL_REACH = 2.5
RISE_SLACK = 0.001
SIDES = presentation.SIDES


def shelled(anchor):
    return bool(anchor.get("shell_rule", False))


def shell_owns(ctx, rid):
    return rid in ctx.shell


def hand_space(laid, rid):
    frame = laid.frame_of(rid)
    return frame != land_layout.WORLD and str(laid.space(frame).get("origin", "")) == "hand"


def into_hand_space(laid, rid, far):
    if laid is None or rid not in laid.rooms or far not in laid.rooms or laid.frame_of(far) == laid.frame_of(rid):
        return False
    return hand_space(laid, rid) or hand_space(laid, far)


def centred(rect):
    x = fposmod(rect[0] + rect[2] * 0.5, 1.0)
    y = fposmod(rect[1] + rect[3] * 0.5, 1.0)
    return min(x, 1.0 - x) < 1e-4 and min(y, 1.0 - y) < 1e-4


def _middle(rect):
    return math.floor(rect[0] + rect[2] * 0.5 + 0.5), math.floor(rect[1] + rect[3] * 0.5 + 0.5)


def _holds(rect, point):
    return rect[0] <= point[0] <= rect[0] + rect[2] and rect[1] <= point[1] <= rect[1] + rect[3]


def shell_stacked(laid, rid, far, direction):
    if not far or far not in laid.rooms or laid.frame_of(far) != laid.frame_of(rid) \
            or laid.storey_of(far) - laid.storey_of(rid) != (1 if direction == "up" else -1):
        return False
    near, other = laid.rect_of(rid), laid.rect_of(far)
    a, b = _middle(near), _middle(other)
    if a == b:
        return True
    if centred(near) and not centred(other):
        return _holds(other, a)
    if centred(other) and not centred(near):
        return _holds(near, b)
    return False


def shell_depths(doorways):
    return [float(ws.wall_open()) if side < len(doorways) and doorways[side] else float(ws.wall_natural()) for side in range(4)]


def doorways_of(w, rid):
    exits = w.catalogue.exits_of(rid) if rid in w.catalogue.rooms else {}
    return [presentation.visible_exit(exits.get(side, {})) for side in SIDES]


def _shell_pair(ctx, planned):
    laid, rid, far = ctx.laid, str(planned["lo"]), str(planned["hi"])
    return laid.frame_of(rid) == laid.frame_of(far) and shell_owns(ctx, rid) and shell_owns(ctx, far)


def side_passage(ctx, planned):
    laid, rid, far = ctx.laid, str(planned["lo"]), str(planned["hi"])
    if not _shell_pair(ctx, planned):
        return False
    if laid.storey_of(rid) == laid.storey_of(far):
        return ground_plan.floor_step(ctx.w, laid, planned)
    return not shell_stacked(laid, rid, far, "up" if laid.storey_of(far) > laid.storey_of(rid) else "down")


def closed_step(ctx, planned):
    laid, rid, far = ctx.laid, str(planned["lo"]), str(planned["hi"])
    if not _shell_pair(ctx, planned) or laid.storey_of(rid) != laid.storey_of(far) or "beside" in planned:
        return False
    if abs(laid.stand_height(far) - laid.stand_height(rid)) <= ground_plan.FLAT:
        return False
    return not ground_plan.floor_step(ctx.w, laid, planned)


def _spots(direction, kind, side, depths, doorways, frame):
    if side >= 0:
        corner = rs.corner_of(direction, side)
        for toward in (corner, (corner + 2) % 4):
            yield rs.place_against(kind, direction, side, toward, doorways[side], depths, frame)
    first = "nw" if direction == "down" else "ne"
    for slot in (first, *(slot for slot in rs.STEPS if slot != first)):
        yield rs.place_in_slot(kind, direction, slot, depths, doorways, frame)


def _spot(ctx, rid, direction, kind, side, depths, doorways):
    own, clear, frame = {}, {}, ctx.frame(rid)
    for placed in _spots(direction, kind, side, depths, doorways, frame):
        stood = dict(placed, way=kind)
        if own and not rs.fits(ws.stairwell_rect(direction, stood, frame=frame), depths, frame):
            continue
        if not ctx.in_passage(rid, direction, stood):
            if not ctx.on_doorway(rid, direction, stood):
                return placed
            clear = clear or placed
        own = own or placed
    return clear or own


def off_doorway(ctx, rid, direction, kind, side, depths, doorways, placed, said):
    if not ctx.on_doorway(rid, direction, dict(placed, way=kind)):
        return placed
    frame = ctx.frame(rid)

    def fits(spot):
        return rs.fits(ws.stairwell_rect(direction, dict(spot, way=kind), frame=frame), depths, frame)

    tight = not fits(placed)
    spots = _spots(direction, kind, side, depths, doorways, frame)
    for spot in itertools.islice(spots, 2) if said else spots:
        stood = dict(spot, way=kind)
        if (tight or fits(spot)) and not ctx.in_passage(rid, direction, stood) and not ctx.on_doorway(rid, direction, stood):
            return spot
    return placed


def clear_of_doorways(ctx, rid, direction, kind, choices):
    return [spot for spot in choices if not ctx.on_doorway(rid, direction, dict(spot, way=kind))] or choices


def shell_placed(ctx, rid, direction, far, kind, over, doorways):
    laid = ctx.laid
    if not shell_owns(ctx, rid) or laid is None:
        return {}
    if into_hand_space(laid, rid, far):
        return {}
    over = over or shell_stacked(laid, rid, far, direction)
    if direction == "down" and over:
        if not shell_owns(ctx, far):
            return {}
        partner = ctx.way_up_of(rid, far)
        if partner and shelled(partner):
            joined = columns.column_under(laid, rid, far, rs.linked(partner, kind))
            joined["shell_linked"] = True
            joined["shell_rule"] = True
            return joined
    depths = shell_depths(doorways)
    if direction == "up" and over:
        above = columns.under(laid, rid, far, shell_depths(doorways_of(ctx.w, far)))
        depths = [max(depths[side], above[side]) for side in range(4)]
    toward = (0, 0)
    beside = bool(far) and far in laid.rooms and laid.frame_of(far) == laid.frame_of(rid)
    if beside:
        a, b = _middle(laid.rect_of(rid)), _middle(laid.rect_of(far))
        toward = (b[0] - a[0], b[1] - a[1])
    side = -1
    if beside and abs(toward[0]) != abs(toward[1]) and max(abs(toward[0]), abs(toward[1])) <= 3:
        side = (2 if toward[0] > 0 else 0) if abs(toward[0]) > abs(toward[1]) else (1 if toward[1] > 0 else 3)
    placed = _spot(ctx, rid, direction, kind, side, depths, doorways)
    near = beside and toward == (0, 0) and kind in rs.RUNS
    if near:
        a, b = laid.rect_of(rid), laid.rect_of(far)
        toward = (float(b[0] + b[2] * 0.5) - float(a[0] + a[2] * 0.5), float(b[1] + b[3] * 0.5) - float(a[1] + a[3] * 0.5))
    if beside and toward != (0, 0) and max(abs(toward[0]), abs(toward[1])) <= SHELL_REACH:
        turn = math.radians(float(ws.exit_place(direction)["facing"]) - float(placed["facing"]))
        if math.sin(turn) * toward[0] - math.cos(turn) * toward[1] < (-RISE_SLACK if near else 0.0):
            placed["facing"] = fposmod(float(placed["facing"]) + 180.0, 360.0)
    placed["shell_rule"] = True
    return placed
