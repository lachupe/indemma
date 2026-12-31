"""How high each drawn way up or down stands and how far it reaches (WayHeights.row_of, the fact way.height): its foot on its own
room's drawn floor at its spot (floor_rise, foot_by), its top the far end's foot when both rooms share a frame line (reach,
reach_by), one number per pair. Read over the encoded records and the layout the records were placed on (LandLayout)."""
from __future__ import annotations

import math

from bake.layout.land_layout import UP, transform_point
from bake.shared import grid, way_shape as ws
from bake.shared import vec32 as v32
from bake.shared.way_shape import snapped
from bake.ways import way_encode

REACH_BY = "reach_by"
BY_PAIR = "pair"
BY_STOREY = "storey"
BY_SHELL = "shell"
BY_LAND = "land"
BY_PLANE = "plane"
BY_SPOT = "spot"
BY_HAND = "hand"
SEATED_BY = "seated_by"
FIELDS = (ws.FLOOR_RISE, ws.REACH, ws.FOOT_BY, REACH_BY)
SAMPLES = 5
LAND_KINDS = ("hole", "trapdoor", "ladder", "rope", "rope_ladder", "stairs", "winding")
UP_LAND_KINDS = (*LAND_KINDS, "slope", "climb", "tree")
LEAST = 0.3
MOST_STOREYS = 2.0


def drawn(anchor):
    return bool(anchor) and "way" in anchor and not ws.arrow_only(anchor) and "ground_way" not in anchor


def reach(direction):
    return grid.LEVEL_HEIGHT - ws.number("top_gap") if direction == "up" else grid.LEVEL_HEIGHT


def anchor_of(ends, rid, direction):
    record = (ends.get(rid) or {}).get(direction)
    if not isinstance(record, dict):
        return {}
    anchor = way_encode.decode(record, direction)
    anchor[SEATED_BY] = str(record.get(SEATED_BY, ""))
    if REACH_BY in record:
        anchor[REACH_BY] = str(record[REACH_BY])
    return anchor


def of_records(laid, rooms, far_of, ends):
    out = {}
    for rid in sorted(ends, key=lambda key: int(key) if key.lstrip("-").isdigit() else math.inf):
        if rid not in rooms:
            continue
        for direction in ends[rid]:
            row = row_of(laid, rooms, far_of, rid, direction, lambda room, way: anchor_of(ends, room, way))
            if row:
                out.setdefault(rid, {})[direction] = row
    return out


def put(ends, heights):
    for rid, rows in heights.items():
        for direction, row in rows.items():
            record = ends[rid][direction]
            for field in FIELDS:
                record.pop(field, None)
            record.update(row)


def related(laid, a, b):
    return a == b or laid.seated_in(a, b) or laid.seated_in(b, a)


def row_of(laid, rooms, far_of, rid, direction, anchors):
    anchor = anchors(rid, direction)
    if not drawn(anchor):
        return {}
    frame = laid.frame_of(rid)
    near = foot(laid, rid, direction, anchor, frame)
    row = {ws.FOOT_BY: near["by"]}
    if near["by"] != BY_SPOT:
        row[ws.FLOOR_RISE] = snapped(near["rise"], 0.01)
    far = far_of(rid, direction)
    length = math.nan
    if far in rooms and related(laid, frame, laid.frame_of(far)):
        back = "down" if direction == "up" else "up"
        partner = anchors(far, back)
        there = foot(laid, far, back, partner, frame)
        climb = there["y"] - near["y"]
        length = climb if direction == "up" else -climb
        upper, lower = (partner, rid) if direction == "up" else (anchor, far)
        if upper.get("column") == lower and math.isfinite(length) and length > grid.LEVEL_HEIGHT * MOST_STOREYS:
            length = snapped(length, 0.01)
    if str(anchor.get("placed_by", "")) == BY_HAND and ws.REACH in anchor and str(anchor.get(REACH_BY, BY_HAND)) == BY_HAND:
        row[ws.REACH] = snapped(float(anchor[ws.REACH]), 0.01)
        row[REACH_BY] = BY_HAND
    elif math.isfinite(length) and LEAST <= length <= grid.LEVEL_HEIGHT * MOST_STOREYS:
        row[ws.REACH] = snapped(length, 0.01)
        row[REACH_BY] = BY_PAIR
    else:
        row[ws.REACH] = snapped(reach(direction), 0.01)
        row[REACH_BY] = BY_STOREY
    return row


def foot(laid, rid, direction, anchor, frame):
    own = laid.frame_of(rid)
    local = laid.room_transform(rid, own)
    point = ws.point(anchor)
    spot = v32.v3(point[0], 0.0, point[2]) if "at" in anchor else (0.0, 0.0, 0.0)
    rise, by = 0.0, BY_PLANE
    at = anchor.get("at") or []
    if len(at) > 2:
        rise, by = float(at[2]), BY_SPOT
    elif ws.FLOOR_RISE in anchor and str(anchor.get(SEATED_BY, "")) == BY_SHELL:
        rise, by = float(anchor[ws.FLOOR_RISE]), BY_SHELL
    elif on_land(direction, anchor):
        low = lowest_ground(laid, rid, direction, anchor)
        if math.isfinite(low):
            rise, by = low - float(point[1]), BY_LAND
    placed = transform_point(laid.frame_in(own, frame), transform_point(local, v32.add(spot, v32.mul(UP, rise))))
    return {"y": placed[1], "rise": rise, "by": by}


def on_land(direction, anchor):
    kinds = UP_LAND_KINDS if direction == "up" else LAND_KINDS
    stands = str(anchor.get("way", "")) in kinds or (direction == "down" and anchor.get("small_kind") == "slope")
    return stands and not ws.arrow_only(anchor)


def lowest_ground(laid, rid, direction, anchor):
    if not laid.relief(rid):
        return math.inf
    low = math.inf
    for point in samples(direction, anchor):
        y = laid.drawn_floor(rid, point)
        if math.isnan(y):
            return math.inf
        low = min(low, y)
    return low


def samples(direction, anchor):
    cut = ws.hole(anchor) if direction == "down" else ws.footprint(anchor)
    points = []
    for i in range(SAMPLES):
        for j in range(SAMPLES):
            points.append(tuple(float(v) for v in ws.in_room(direction, anchor, (
                float(cut[0]) + float(cut[2]) * i / (SAMPLES - 1.0), 0.0, float(cut[1]) + float(cut[3]) * j / (SAMPLES - 1.0)))))
    return points
