from __future__ import annotations

import math

from bake.shared import way_shape as ws
from bake.shared.way_shape import F, fposmod, snapped
from bake.ways import room_slots as rs

WELL_GAP = 0.2
WELL_LANE = 3.0
WELL_APPROACH = 3.5
CMP_EPSILON = 0.00001
RISE_SLACK = 0.001


def wrapf(value, low, high):
    span = high - low
    if abs(span) < CMP_EPSILON:
        return low
    out = value - span * math.floor((value - low) / span)
    return low if rs.is_equal_approx(out, high) else out


def placed_rank(by):
    return rs.PLACED_BY.index(by) if by in rs.PLACED_BY else -1


def merged(base, over):
    out = dict(base)
    out.update(over)
    return out


def length(v):
    return F(math.sqrt(F(v[0] * v[0] + v[1] * v[1])))


def normalized(v):
    size = length(v)
    return (v[0] / size, v[1] / size) if size != 0.0 else v


def well_places(kind, direction, size, anchor, frame=rs.UNIT):
    out = []
    other = "up" if direction == "down" else "down"
    turn = ws.exit_turn(other, anchor)
    exit_facing = float(ws.exit_place(direction)["facing"])
    anchor_kind = str(anchor.get("way", ""))
    for column in rs.COLUMNS:
        if kind in column and anchor_kind in column and "border" not in anchor:
            post = ws.size(kind)
            at = anchor.get("at") or (0.0, 0.0)
            facing = fposmod(exit_facing - math.degrees(turn), 360.0)
            out.append({"at": [float(at[0]), float(at[1])], "size": [float(post[0]), float(post[1])],
                        "facing": fposmod(snapped(facing, 90.0), 360.0) if direction == "down" else snapped(facing, 0.01), "joined": "post"})
    own = ws.size_of(anchor)
    pivot = ws.point(ws.in_shape(anchor, frame))
    lateral = ws.turned(turn, (1.0, 0.0, 0.0))
    inward = 1.0 if lateral[0] * -pivot[0] + lateral[1] * -pivot[1] + lateral[2] * -pivot[2] >= 0.0 else -1.0
    lengths = [float(size[1])]
    if kind in rs.RUNS and float(size[1]) > rs.SHORTEST_RUN + 0.01:
        lengths.append(rs.SHORTEST_RUN)
    mouth_end = -float(own[1]) / 2.0
    half_own = float(own[0]) / 2.0
    for family in ("beside", "turned", "end for end"):
        for sx in (inward, -inward):
            for run in lengths:
                wide = float(size[0])
                offsets = []
                if family == "beside":
                    offsets.append(((sx * (half_own + WELL_GAP + wide / 2.0), mouth_end + run / 2.0), 0.0))
                elif family == "turned":
                    for into in (rs.LANDING, 0.0):
                        offsets.append(((sx * (half_own + WELL_GAP + run / 2.0), mouth_end - into + wide / 2.0), sx * math.pi / 2.0))
                else:
                    offsets.append(((sx * (half_own + WELL_GAP + wide / 2.0), -mouth_end - run / 2.0), math.pi))
                for (ox, oz), extra in offsets:
                    centre = ws.plus(pivot, ws.turned(turn, (F(ox), F(0.0), F(oz))))
                    facing = fposmod(exit_facing - math.degrees(turn + extra), 360.0)
                    if direction == "down" and abs(wrapf(facing - snapped(facing, 90.0), -180.0, 180.0)) >= CMP_EPSILON:
                        continue
                    if direction == "down":
                        facing = fposmod(snapped(facing, 90.0), 360.0)
                    at = frame.from_shape((centre[0], -centre[2]))
                    out.append({"at": [snapped(at[0], 0.01), snapped(at[1], 0.01)], "size": [snapped(wide, 0.01), snapped(run, 0.01)],
                                "facing": snapped(facing, 0.01), "joined": family})
    return out


def in_approach(direction, anchor, rect, frame=rs.UNIT):
    mouth = ws.in_room(direction, anchor, ws.mouth(anchor), frame=frame)
    start = (mouth[0], mouth[2])
    inward = (-start[0], -start[1])
    reach = min(WELL_APPROACH, float(length(inward)))
    towards = normalized(inward) if float(length(inward)) > 0.01 else (F(0.0), F(0.0))
    for i in range(0, 21):
        step = ((towards[0] * F(reach)) * F(i) / F(20.0), (towards[1] * F(reach)) * F(i) / F(20.0))
        if ws.rect_has_point(rect, (start[0] + step[0], start[1] + step[1])):
            return True
    person = F(rs.PERSON)
    far = (start[0] + towards[0] * F(reach), start[1] + towards[1] * F(reach))
    return ws.rect_intersects(ws.rect_grow((far[0] - person, far[1] - person, person * F(2.0), person * F(2.0)), 0.02), rect)


def well_joiner(up, down):
    if down.get("beneath", False) or up.get("beneath", False):
        return ""
    up_free = str(up["placed_by"]) not in ("hand", "ground")
    down_free = str(down["placed_by"]) not in ("hand", "ground", "linked")
    if up_free and (not down_free or placed_rank(str(up["placed_by"])) >= placed_rank(str(down["placed_by"]))):
        return "up"
    return "down" if down_free else ""


def lanes(depths, doorways, frame, half_width):
    half = ws.GRID_SIZE / 2.0
    for side in range(4):
        if not doorways[side]:
            continue
        normal = rs.NORMALS[side]
        deep = (depths[side] + WELL_LANE) / 2.0
        across = F(frame.along(0, deep)) if normal[0] != 0.0 else half_width
        along = F(frame.along(1, deep)) if normal[1] != 0.0 else half_width
        middle = (normal[0] * F(frame.along(0, half - deep)), -normal[1] * F(frame.along(1, half - deep)))
        yield ws.rect_grow_individual((middle[0], middle[1], F(0.0), F(0.0)), across, along, across, along)


def well_clear(direction, placed, other_direction, other, depths, doorways, frame=rs.UNIT):
    rect = ws.stairwell_rect(direction, placed, frame=frame)
    other_rect = ws.stairwell_rect(other_direction, other, frame=frame)
    if ws.rect_intersects(ws.rect_grow(rect, WELL_GAP / 2.0), other_rect) or not rs.fits(rect, depths, frame):
        return False
    if any(ws.rect_intersects(rect, seam) for seam in rs.seams(depths, frame)):
        return False
    if any(ws.rect_intersects(rect, lane) for lane in lanes(depths, doorways, frame, rs.SIDE_CLEAR)):
        return False
    return not in_approach(direction, placed, other_rect, frame) and not in_approach(other_direction, other, rect, frame)


def slid_south(direction, moving, corner, other_rect, depths, doorways, frame=rs.UNIT):
    if doorways[rs.SLOTS[corner][0]]:
        return {}
    result = merged(moving, rs.place_in_slot(str(moving["way"]), direction, corner, depths, doorways, frame))
    rect = ws.stairwell_rect(direction, result, frame=frame)
    if not ws.rect_intersects(rect, other_rect):
        return {}
    shift = math.ceil((float(other_rect[1] + other_rect[3]) - float(rect[1])) * 100.0) / 100.0 + 0.01
    result["at"] = [float(result["at"][0]), snapped(float(result["at"][1]) - frame.from_shape((0.0, shift))[1], 0.01)]
    rect = ws.stairwell_rect(direction, result, frame=frame)
    if ws.rect_intersects(rect, other_rect) or ws.rect_center(rect)[1] > 0.0 or not rs.fits(rect, depths, frame):
        return {}
    return result


def climbing(direction, candidate, rise, other_direction, other, depths, free, frame=rs.UNIT):
    if not rise or not candidate.get("shell_rule") or str(candidate["way"]) not in rs.RUNS or rise(direction, candidate) > -RISE_SLACK:
        return candidate
    turned = dict(candidate, facing=fposmod(float(candidate["facing"]) + 180.0, 360.0))
    room = ws.rect_grow(rs.inner(depths, frame), 0.05)
    for end in (direction, "down" if direction == "up" else "up"):
        mouth = ws.in_room(end, turned, ws.mouth(turned), frame=frame)
        if not ws.rect_has_point(room, (mouth[0], mouth[2])):
            return candidate
    if in_approach(direction, turned, ws.stairwell_rect(other_direction, other, frame=frame), frame) or not free(direction, turned):
        return candidate
    return turned


def arrange(ways, depths_of, doorways, free, keep=None, frame=rs.UNIT, rise=None):
    up, down = ways["up"], ways["down"]
    if ws.arrow_only(up) or ws.arrow_only(down) or "ground_way" in up or "ground_way" in down:
        return
    joining = well_joiner(up, down)
    if joining:
        moving = ways[joining]
        staying = "down" if joining == "up" else "up"
        anchor = ways[staying]
        room = rs.inner(depths_of[joining], frame)
        for candidate in well_places(str(moving["way"]), joining, ws.size_of(moving), anchor, frame):
            placed = merged(moving, candidate)
            if str(candidate["joined"]) != "post" and not well_clear(joining, placed, staying, anchor, depths_of[joining], doorways, frame):
                continue
            spot = ws.point(ws.in_shape(placed, frame))
            end = ws.rect_end(room)
            if spot[0] < room[0] or spot[0] > end[0] or spot[2] < room[1] or spot[2] > end[1] or not free(joining, placed):
                continue
            moving.update(placed)
            moving["placed_by"] = "well"
            moving["well"] = True
            anchor["well"] = True
            return
    if not ws.rect_intersects(ws.rect_grow(ws.stairwell_rect("up", up, frame=frame), rs.WAY_CLEARANCE),
                             ws.stairwell_rect("down", down, frame=frame)):
        return
    direction = "up" if placed_rank(str(up["placed_by"])) >= placed_rank(str(down["placed_by"])) else "down"
    moving = ways[direction]
    other_direction = "down" if direction == "up" else "up"
    other = ways[other_direction]
    if moving["placed_by"] in ("hand", "linked"):
        return
    other_rect = ws.rect_grow(ws.stairwell_rect(other_direction, other, frame=frame), rs.WAY_CLEARANCE)
    depths = depths_of[direction]
    for slot in rs.STEPS:
        if slot == rs.STEPS_SOUTH:
            for corner in rs.STEPS_SLID:
                slid = slid_south(direction, moving, corner, other_rect, depths, doorways, frame)
                if not slid or in_approach(other_direction, other, ws.stairwell_rect(direction, slid, frame=frame), frame) or not free(direction, slid):
                    continue
                moving.update(climbing(direction, slid, rise, other_direction, other, depths, free, frame))
                moving["stepped"] = corner + " slid"
                return
        candidate = merged(moving, rs.place_in_slot(str(moving["way"]), direction, slot, depths, doorways, frame))
        if keep is not None:
            at = candidate["at"]
            candidate["at"] = [min(max(float(at[0]), -keep), keep), min(max(float(at[1]), -keep), keep)]
        rect = ws.stairwell_rect(direction, candidate, frame=frame)
        if ws.rect_intersects(rect, other_rect) or not rs.fits(rect, depths, frame) or not free(direction, candidate):
            continue
        moving.update(climbing(direction, candidate, rise, other_direction, other, depths, free, frame))
        moving["stepped"] = slot
        return
