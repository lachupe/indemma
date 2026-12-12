"""What holds up a climbed way (WayRules.lean and its helpers): the column beneath, the opening a rope hangs from, the model of a
hand's way, the far frame's front, a face of rock or stone it leans on (moved against one if need be), the tree a room stands up in;
with nothing to hold it the climb becomes a free-standing stair or slope (stand_free)."""
from __future__ import annotations

from bake.room_rules.room_facts import presentation
from bake.room_rules.side_records import boundary
from bake.shared import grid, way_shape as ws
from bake.shared.way_shape import fposmod, snapped
from bake.ways import kinds, plate_fit, room_slots as rs, shell_ways, way_columns as columns, well_ways

CLIMBS = ("climb", "ladder", "rope", "rope_ladder")
HANGING = ("rope", "rope_ladder")
SUPPORT_REACH = 0.5
FACE_KINDS = ("rock", "stone")
SOUTH = 3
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


def _back(direction, anchor):
    back = ws.in_room(direction, anchor, (0.0, 0.0, float(ws.size_of(anchor)[1]) / 2.0))
    return back[0], -back[2]


def against(anchor, direction, side, depth):
    if abs(well_ways.wrapf(float(anchor.get("facing", 0.0)) - rs.facing_to(direction, side), -180.0, 180.0)) > 1.0:
        return False
    back = _back(direction, anchor)
    normal = rs.NORMALS[side]
    gap = HALF - float(back[0] * normal[0] + back[1] * normal[1])
    return depth - 0.1 <= gap <= depth + SUPPORT_REACH


def side_support(anchor, direction, side, kind, depth):
    back = _back(direction, anchor)
    normal = rs.NORMALS[side]
    push = HALF - depth - float(back[0] * normal[0] + back[1] * normal[1])
    spot = (back[0] + normal[0] * ws.F(push), back[1] + normal[1] * ws.F(push))
    return {"kind": kind, "side": presentation.SIDES[side], "at": [snapped(spot[0], 0.01), snapped(spot[1], 0.01)],
            "normal": [snapped(-normal[0], 0.01), snapped(-normal[1], 0.01)]}


def behind(anchor, direction, depths, faces):
    for side in range(4):
        if side == SOUTH and str(anchor.get("placed_by", "")) == "default":
            continue
        if faces[side] and against(anchor, direction, side, depths[side]):
            return side_support(anchor, direction, side, "face", depths[side])
    return {}


def depths_with(depths, side, depth):
    out = list(depths)
    out[side] = depth
    return out


def _clear_of(direction, rect, other):
    return not other or ws.arrow_only(other) or "ground_way" in other \
        or not ws.rect_intersects(ws.rect_grow(rect, rs.WAY_CLEARANCE), ws.stairwell_rect(other_of(direction), other))


def moved_against(anchor, direction, side, doorways, depths, other):
    placed = rs.place_against(str(anchor["way"]), direction, side, rs.corner_of(direction, side), doorways[side], depths)
    if not placed:
        return {}
    moved = dict(anchor)
    moved.update(placed)
    moved.pop("well", None)
    moved.pop("stepped", None)
    rect = ws.stairwell_rect(direction, moved)
    if not rs.fits(rect, depths) or not _clear_of(direction, rect, other):
        return {}
    return moved


def stand_free(ctx, rid, direction, anchor, depths, doorways, other):
    kind = "stairs" if kinds.worked(ctx.w, rid, direction) else "slope"
    free = dict(anchor)
    free["climbed"] = str(anchor["way"])
    free["way"] = kind
    free["way_material"] = kinds.material_for(kind, "", kinds.terrains_of(ctx.w, rid, direction))
    size = ws.size(kind)
    free["size"] = [float(size[0]), float(size[1])]

    def clear(placed):
        rect = ws.stairwell_rect(direction, placed)
        return rs.fits(rect, depths) and _clear_of(direction, rect, other)

    if not clear(free):
        for slot in rs.STEPS:
            candidate = dict(free)
            candidate.update(rs.place_in_slot(kind, direction, slot, depths, doorways))
            if clear(candidate):
                free = candidate
                break
    free["branch"] = "no support"
    free["support"] = {"kind": "none"}
    return free


def lean(ctx, rid, result, depths_of, doorways):
    laid, w = ctx.laid, ctx.w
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
            if "climbed" in column:
                free = dict(anchor)
                if direction == "down" and far != rid:
                    free.update(columns.column_under(laid, rid, far, rs.linked(column, str(column["way"]))))
                free["climbed"] = str(anchor["way"])
                free["way"] = str(column["way"])
                free["way_material"] = str(column.get("way_material", free.get("way_material", "")))
                free["size"] = column.get("size", free.get("size"))
                free["branch"] = "no support"
                free["support"] = {"kind": "none"}
                result[direction] = free
            else:
                shared = dict(column["support"])
                shared["column"] = True
                anchor["support"] = columns.support_under(laid, rid, far, shared, column, anchor) if direction == "down" and far != rid else shared
                if str(anchor.get("placed_by", "")) == "well":
                    for candidate in well_ways.well_places(str(anchor["way"]), direction, ws.size_of(anchor), column):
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
        if shell_ways.shelled(anchor):
            depths = shell_ways.shell_depths(doorways)
        faces = face_sides(ctx, rid, doorways)
        other = result.get(other_of(direction), {})
        support = {}
        if ctx.modelled(rid, direction) or ctx.hand_stairwell(rid, direction):
            support = {"kind": "model", "of": "the way's model"}
        elif str(anchor.get("placed_by", "")) == "hand":
            support = behind(anchor, direction, depths, faces) or {"kind": "hand"}
        else:
            front = columns.front_side(laid, rid, far)
            if front >= 0:
                if not against(anchor, direction, front, 0.0):
                    moved = moved_against(anchor, direction, front, doorways, depths_with(depths, front, rs.SIDE_GAP), other)
                    if moved:
                        anchor = moved
                if against(anchor, direction, front, rs.SIDE_GAP):
                    support = side_support(anchor, direction, front, "model", rs.SIDE_GAP)
                    support["of"] = "the far room's frame front"
            if not support:
                support = behind(anchor, direction, depths, faces)
            if not support:
                for side in face_order(laid, rid, far, faces, doorways):
                    moved = moved_against(anchor, direction, side, doorways, depths, other)
                    if moved and bool(moved.get("fit_plate", False)):
                        moved = ctx.plate_fitted(rid, moved)
                        if not against(moved, direction, side, depths[side]):
                            moved = {}
                    if not moved:
                        continue
                    anchor = moved
                    support = side_support(anchor, direction, side, "face", depths[side])
                    anchor["leaned"] = True
                    break
            if not support and (presentation.stands_aloft(w, rid)
                                or (far and far in w.catalogue.rooms and presentation.stands_aloft(w, far))):
                support = {"kind": "tree", "of": "the tree the room stands up in"}
        if not support:
            anchor = stand_free(ctx, rid, direction, anchor, depths, doorways, other)
            if direction == "down" and bool(anchor.get("fit_plate", False)):
                anchor = ctx.plate_fitted(rid, anchor)
        else:
            anchor["support"] = support
            refit = ctx.plate_fitted(rid, anchor) \
                if direction == "down" and bool(anchor.get("fit_plate", False)) and str(anchor.get("plate_fit", "")) != plate_fit.NOWHERE else anchor
            if list(refit["at"]) != list(anchor["at"]) or str(refit.get("way", "")) != str(anchor.get("way", "")):
                anchor["plate_fit"] = plate_fit.SUPPORTED
        result[direction] = anchor
