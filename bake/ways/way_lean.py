"""What holds up a climbed way (WayRules.lean and its helpers): the column beneath, the opening a rope hangs from, the model of a
hand's way, the far frame's front, a face of rock or stone it leans on (moved against one if need be), the tree a room stands up in;
with nothing to hold it the climb stands free as its own kind at its spot (stand_free, ADR 0408)."""
from __future__ import annotations

from bake.room_rules.room_facts import presentation
from bake.room_rules.side_records import boundary
from bake.shared import grid, way_shape as ws
from bake.shared.way_shape import fposmod, snapped
from bake.ways import plate_fit, room_slots as rs, shell_ways, way_columns as columns, well_ways

CLIMBS = ("climb", "ladder", "rope", "rope_ladder")
HANGING = ("rope", "rope_ladder")
SUPPORT_REACH = 0.5
FACE_KINDS = ("rock", "stone")
SOUTH = 3
FREE = "free"
NO_SUPPORT = "none"
HALF = grid.CELL_UNITS / 2.0


def other_of(direction):
    return "down" if direction == "up" else "up"


def face_sides(ctx, rid, doorways):
    faces = []
    rock = shell_ways.shell_owns(ctx, rid)
    for side in range(4):
        if side < len(doorways) and doorways[side]:
            faces.append(False)
            continue
        kind = str(boundary.boundary(ctx.w, rid, side, ctx.land)["kind"])
        faces.append(kind in FACE_KINDS or (rock and kind != "none"))
    return faces


def face_order(laid, rid, far, faces, doorways):
    order = []
    toward = columns.toward_side(laid, rid, far)
    if toward >= 0 and faces[toward]:
        order.append(toward)
    for side in (1, 0, 2):
        if faces[side] and side not in order and not doorways[side]:
            order.append(side)
    return order


def _back(direction, anchor, frame):
    back = ws.in_room(direction, anchor, (0.0, 0.0, float(ws.size_of(anchor)[1]) / 2.0), frame=frame)
    return back[0], -back[2]


def against(anchor, direction, side, depth, frame=rs.UNIT):
    if abs(well_ways.wrapf(float(anchor.get("facing", 0.0)) - rs.facing_to(direction, side), -180.0, 180.0)) > 1.0:
        return False
    back = _back(direction, anchor, frame)
    normal = rs.NORMALS[side]
    gap = frame.along(side % 2, HALF) - float(back[0] * normal[0] + back[1] * normal[1])
    reach = frame.along(side % 2, depth)
    return reach - 0.1 <= gap <= reach + SUPPORT_REACH


def side_support(anchor, direction, side, kind, depth, frame=rs.UNIT):
    back = _back(direction, anchor, frame)
    normal = rs.NORMALS[side]
    push = rs.reach(frame, side, depth) - float(back[0] * normal[0] + back[1] * normal[1])
    spot = frame.from_shape((back[0] + normal[0] * ws.F(push), back[1] + normal[1] * ws.F(push)))
    return {"kind": kind, "side": presentation.SIDES[side], "at": [snapped(spot[0], 0.01), snapped(spot[1], 0.01)],
            "normal": [snapped(-normal[0], 0.01), snapped(-normal[1], 0.01)]}


def behind(anchor, direction, depths, faces, frame=rs.UNIT):
    for side in range(4):
        if side == SOUTH and str(anchor.get("placed_by", "")) == "default":
            continue
        if faces[side] and against(anchor, direction, side, depths[side], frame):
            return side_support(anchor, direction, side, "face", depths[side], frame)
    return {}


def depths_with(depths, side, depth):
    out = list(depths)
    out[side] = depth
    return out


def _clear_of(direction, rect, other, frame):
    return not other or ws.arrow_only(other) or "ground_way" in other \
        or not ws.rect_intersects(ws.rect_grow(rect, rs.WAY_CLEARANCE), ws.stairwell_rect(other_of(direction), other, frame=frame))


def moved_against(anchor, direction, side, doorways, depths, other, frame=rs.UNIT):
    placed = rs.place_against(str(anchor["way"]), direction, side, rs.corner_of(direction, side), doorways[side], depths, frame)
    if not placed:
        return {}
    moved = dict(anchor)
    moved.update(placed)
    moved.pop("well", None)
    moved.pop("stepped", None)
    rect = ws.stairwell_rect(direction, moved, frame=frame)
    if not rs.fits(rect, depths, frame) or not _clear_of(direction, rect, other, frame):
        return {}
    return moved


def beyond_above(ctx, rid, direction, far):
    if direction != "up" or not shell_ways.shell_stacked(ctx.laid, rid, far, direction):
        return [0.0] * 4
    return [max(depth, 0.0) for depth in columns.under(ctx.laid, rid, far, [0.0] * 4)]


def toward_words(ctx, rid, direction, far, anchor, doorways, depths, above, other, frame):
    name = str(ctx.told(rid, direction).way.get("side", ""))
    if name not in presentation.SIDES or above[presentation.SIDES.index(name)] <= 0.0:
        return anchor
    walls = columns.under(ctx.laid, rid, far, shell_ways.shell_depths(shell_ways.doorways_of(ctx.w, far)))
    limits = [max(depth, wall) for depth, wall in zip(depths, walls, strict=True)]
    moved = moved_against(anchor, direction, presentation.SIDES.index(name), doorways, limits, other, frame)
    return moved if moved and not ctx.in_passage(rid, direction, moved) else anchor


def stand_free(anchor):
    free = dict(anchor)
    free["branch"] = FREE
    free["support"] = {"kind": NO_SUPPORT}
    return free


def lean(ctx, rid, result, depths_of, doorways):
    laid, w, frame = ctx.laid, ctx.w, ctx.frame(rid)
    order = [d for d in result if str(result[d].get("placed_by", "")) != "well"]
    order += [d for d in result if d not in order]
    for direction in order:
        anchor = result[direction]
        if "ground_way" in anchor or ws.arrow_only(anchor) or "support" in anchor or str(anchor.get("way", "")) not in CLIMBS:
            continue
        far = ctx.far(rid, direction)
        column = {}
        if direction == "down" and (str(anchor.get("placed_by", "")) == "linked" or bool(anchor.get("shell_linked", False))):
            column = ctx.way_up_of(rid, far)
        elif str(anchor.get("placed_by", "")) == "well" and str(anchor.get("joined", "")) == "post":
            column = result.get(other_of(direction), {})
        if column and "support" in column:
            shared = dict(column["support"])
            shared["column"] = True
            anchor["support"] = columns.support_under(laid, rid, far, shared, column, anchor) if direction == "down" and far != rid else shared
            if str(anchor.get("placed_by", "")) == "well":
                for candidate in well_ways.well_places(str(anchor["way"]), direction, ws.size_of(anchor), column, frame):
                    if str(candidate["joined"]) == "post":
                        anchor.update(candidate)
                        break
            continue
        if column and direction == "down" and str(column.get("way", "")) not in CLIMBS and str(anchor["way"]) not in HANGING:
            anchor["climbed"] = str(anchor["way"])
            anchor["way"] = str(column.get("way", anchor["way"]))
            continue
        if str(anchor["way"]) in HANGING:
            anchor["support"] = {"kind": "hang", "of": "the opening it hangs from"}
            result[direction] = anchor
            continue
        depths = depths_of[direction] if direction in depths_of else ctx.depths(rid)
        above = [0.0] * 4
        if shell_ways.shelled(anchor):
            depths = shell_ways.shell_depths(doorways)
            above = beyond_above(ctx, rid, direction, far)

        def beneath(placed, above=above, direction=direction):
            return not any(above) or rs.stands_in(ws.stairwell_rect(direction, placed, frame=frame), above, frame)

        faces = face_sides(ctx, rid, doorways)
        other = result.get(other_of(direction), {})
        standing = anchor
        support = {}
        if ctx.modelled(rid, direction) or ctx.hand_stairwell(rid, direction):
            support = {"kind": "model", "of": "the way's model"}
        elif str(anchor.get("placed_by", "")) == "hand":
            support = behind(anchor, direction, depths, faces, frame) or {"kind": "hand"}
        else:
            front = columns.front_side(laid, rid, far)
            if front >= 0:
                if not against(anchor, direction, front, 0.0, frame):
                    moved = moved_against(anchor, direction, front, doorways, depths_with(depths, front, rs.SIDE_GAP), other, frame)
                    if moved and not ctx.in_passage(rid, direction, moved):
                        anchor = moved
                if against(anchor, direction, front, rs.SIDE_GAP, frame):
                    support = side_support(anchor, direction, front, "model", rs.SIDE_GAP, frame)
                    support["of"] = "the far room's frame front"
            if not support and beneath(anchor):
                support = behind(anchor, direction, depths, faces, frame)
            if not support:
                for side in face_order(laid, rid, far, faces, doorways):
                    moved = moved_against(anchor, direction, side, doorways, depths, other, frame)
                    if moved and bool(moved.get("fit_plate", False)):
                        moved = ctx.plate_fitted(rid, moved)
                        if not against(moved, direction, side, depths[side], frame):
                            moved = {}
                    if not moved or not beneath(moved) or ctx.in_passage(rid, direction, moved):
                        continue
                    anchor = moved
                    support = side_support(anchor, direction, side, "face", depths[side], frame)
                    anchor["leaned"] = True
                    break
            if not support and (presentation.stands_aloft(w, rid)
                                or (far and far in w.catalogue.rooms and presentation.stands_aloft(w, far))):
                support = {"kind": "tree", "of": "the tree the room stands up in"}
        if not support:
            if any(above):
                standing = toward_words(ctx, rid, direction, far, standing, doorways, depths, above, other, frame)
            anchor = stand_free(standing)
        else:
            anchor["support"] = support
            refit = ctx.plate_fitted(rid, anchor) \
                if direction == "down" and bool(anchor.get("fit_plate", False)) and str(anchor.get("plate_fit", "")) != plate_fit.NOWHERE else anchor
            if list(refit["at"]) != list(anchor["at"]) or str(refit.get("way", "")) != str(anchor.get("way", "")):
                anchor["plate_fit"] = plate_fit.SUPPORTED
        result[direction] = anchor
