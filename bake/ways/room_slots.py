from __future__ import annotations

from bake.shared import way_shape as ws
from bake.shared.way_shape import F, fposmod, snapped
from bake.ways.way_records import RoomFrame

UNIT = RoomFrame((0.0, 0.0))

SHORTEST_RUN = 3.4
SIDE_GAP = 0.05
SIDE_CLEAR = 1.6
PLACED_BY = ("hand", "ground", "linked", "well", "described", "toward", "default")
NORMALS = ((F(-1.0), F(0.0)), (F(0.0), F(1.0)), (F(1.0), F(0.0)), (F(0.0), F(-1.0)))
BACK_TURNS = (-90.0, 180.0, 90.0, 0.0)
SLOTS = {"nw": (0, 1), "ne": (2, 1), "n": (1, -1), "sw": (0, 3), "se": (2, 3)}
STEPS = ("nw", "ne", "n", "sw", "se")
STEPS_SOUTH = "sw"
STEPS_SLID = ("nw", "ne")
WAY_CLEARANCE = 0.5
COLUMNS = (("winding",), ("ladder", "rope_ladder"), ("rope",), ("tree",), ("water",))
RUNS = ("stairs", "slope")
LANDING = 1.0
PEOPLE = ((0.0, 0.0), (3.0, 0.0), (-3.0, 0.0), (0.0, 3.0), (0.0, -3.0))
PERSON = 0.45
CMP_EPSILON = 0.00001


def is_equal_approx(a, b):
    if a == b:
        return True
    tolerance = max(CMP_EPSILON * abs(a), CMP_EPSILON)
    return abs(a - b) < tolerance


def scaled(normal, by):
    return (normal[0] * F(by), normal[1] * F(by))


def added(a, b):
    return (a[0] + b[0], a[1] + b[1])


def facing_to(direction, side):
    return fposmod(float(ws.exit_place(direction)["facing"]) - BACK_TURNS[side], 360.0)


def reach(frame, side, depth):
    return frame.along(side % 2, ws.GRID_SIZE / 2.0 - depth)


def place_in_corner(kind, direction, back, beside, depths, frame=UNIT):
    size = list(ws.size(kind))
    side_depth = depths[beside]
    back_depth = depths[back]
    landing = LANDING if kind in RUNS else 0.0
    kit = ws.number("wall_kit")
    seam = ws.number("seam_at") + ws.number("seam_half")
    seam_side, seam_back = frame.along(beside % 2, seam), frame.along(back % 2, seam)
    for _attempt in range(2):
        if kind in RUNS:
            size[1] = F(min(max(reach(frame, back, back_depth) - landing - SIDE_CLEAR, SHORTEST_RUN), float(ws.size(kind)[1])))
        if is_equal_approx(back_depth, kit) and reach(frame, beside, side_depth) - float(size[0]) < seam_side:
            back_depth = ws.number("seam_depth")
        if is_equal_approx(side_depth, kit) and reach(frame, back, back_depth) - landing - float(size[1]) < seam_back:
            side_depth = ws.number("seam_depth")
    at = added(scaled(NORMALS[back], reach(frame, back, back_depth) - landing - float(size[1]) / 2.0),
               scaled(NORMALS[beside], reach(frame, beside, side_depth) - float(size[0]) / 2.0))
    at = frame.from_shape(at)
    return {"at": [snapped(at[0], 0.01), snapped(at[1], 0.01)], "size": [snapped(size[0], 0.01), snapped(size[1], 0.01)],
            "facing": facing_to(direction, back)}


def place_against(kind, direction, side, toward, doorway, depths, frame=UNIT):
    if kind in RUNS or kind == "winding":
        return place_in_corner(kind, direction, side, toward, depths, frame)
    size = ws.size(kind)
    result = {}
    for along in (0.0, reach(frame, toward, depths[toward]) - float(size[0]) / 2.0):
        if doorway and along == 0.0:
            continue
        at = added(scaled(NORMALS[side], reach(frame, side, depths[side]) - float(size[1]) / 2.0), scaled(NORMALS[toward], along))
        at = frame.from_shape(at)
        result = {"at": [snapped(at[0], 0.01), snapped(at[1], 0.01)], "size": [snapped(size[0], 0.01), snapped(size[1], 0.01)],
                  "facing": facing_to(direction, side)}
        placed = dict(result)
        placed["way"] = kind
        if fits(ws.stairwell_rect(direction, placed, frame=frame), depths, frame):
            break
    return result


def corner_of(direction, side):
    if side in (0, 2):
        return 1
    return 2 if direction == "up" else 0


def place_in_slot(kind, direction, slot, depths, doorways, frame=UNIT):
    first, second = SLOTS[slot]
    if second >= 0:
        return place_in_corner(kind, direction, first, second, depths, frame)
    return place_against(kind, direction, first, corner_of(direction, first), doorways[first], depths, frame)


def linked(partner, kind):
    at = partner.get("at") or (0.0, 0.0)
    size = ws.size_of(partner)
    facing = float(partner.get("facing", ws.exit_place("up")["facing"]))
    if kind not in RUNS:
        facing += 180.0
    return {"at": [float(at[0]), float(at[1])], "size": [snapped(size[0], 0.01), snapped(size[1], 0.01)],
            "facing": fposmod(snapped(facing, 90.0), 360.0)}


def stretched(frame, pair):
    return (F(frame.along(0, pair[0])), F(frame.along(1, pair[1])))


def seams(depths, frame=UNIT):
    out = []
    half = ws.GRID_SIZE / 2.0
    depth, at, along_half = ws.number("seam_depth"), ws.number("seam_at"), ws.number("seam_half")
    for side in range(4):
        if not is_equal_approx(depths[side], ws.number("wall_kit")):
            continue
        normal = (NORMALS[side][0], -NORMALS[side][1])
        along = (-normal[1], normal[0])
        for sign in (-1.0, 1.0):
            middle = added(scaled(normal, half - depth / 2.0), scaled(scaled(along, sign), at))
            deep = scaled(scaled(normal, depth), 0.5)
            extent = added((abs(deep[0]), abs(deep[1])), tuple(abs(v) for v in scaled(along, along_half)))
            middle, extent = stretched(frame, middle), stretched(frame, extent)
            out.append((middle[0] - extent[0], middle[1] - extent[1], extent[0] * F(2.0), extent[1] * F(2.0)))
    return out


def inner(depths, frame=UNIT):
    west, north, east, south = (reach(frame, side, depths[side]) for side in range(4))
    return (F(-west), F(-north), F(west + east), F(north + south))


def encloses(outer, rect):
    return (rect[0] >= outer[0] and rect[1] >= outer[1] and rect[0] + rect[2] <= outer[0] + outer[2]
            and rect[1] + rect[3] <= outer[1] + outer[3])


def stands_in(rect, depths, frame=UNIT):
    room = inner(depths, frame)
    return room[2] > 0.0 and room[3] > 0.0 and encloses(ws.rect_grow(room, 0.05), rect)


def fits(rect, depths, frame=UNIT):
    return stands_in(rect, depths, frame) and clear_of_people(rect, frame)


def clear_of_people(rect, frame=UNIT):
    for x, y in PEOPLE:
        at = frame.to_shape((x, -y))
        person = (F(at[0]) - F(PERSON), F(at[1]) - F(PERSON), F(PERSON) * F(2.0), F(PERSON) * F(2.0))
        if ws.rect_intersects(rect, person):
            return False
    return True
