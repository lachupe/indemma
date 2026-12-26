"""The front stairs of the layout (front_stairs.made): the placed way up or down of every vertically entered
space's front room and of its entrance's way back, as the way rules place them over the laid-out map (bake/ways/placed_ways.py Ways
over `laid_of`: LandLayout.of_state with the layout's own ground, GroundChoice's records), encoded as the way records
(way_encode.encode) and kept inside the room's block."""
from __future__ import annotations

import copy
import math

from bake.layout import land_layout
from bake.layout_py import ground_records
from bake.layout_py import map_layout as ml
from bake.layout_rooms import seat_vertical
from bake.shared import exit_rule, piece_runner
from bake.shared import vec32 as v32
from bake.ways import kinds, way_encode, way_heights, way_records
from bake.shared import grid

SCHEMA = 1


def laid_of(reads, layout, land, positions):
    return land_layout.LandLayout.of_state(layout, land, positions, ground_records.Records(reads, layout))


def asked_of(laid, layout):
    asked = {}
    rooms = layout.rooms
    for sid in seat_vertical.vertical_seating(laid):
        front = laid.front_way(sid)
        room, way = str(front.get("room", "")), str(front.get("dir", ""))
        if room not in rooms or not exit_rule.exit_of(rooms[room].get("exits", {}).get(way, {})):
            continue
        ask(asked, room, way)
        entrance = str(front.get("to", ""))
        back = "down" if way == "up" else "up"
        if entrance in rooms and room in exit_rule.of_room(rooms, entrance, back):
            ask(asked, entrance, back)
    return asked


def ask(asked, room, way):
    held = asked.setdefault(room, [])
    if way not in held:
        held.append(way)


def made(ways, layout, margin):
    asked = asked_of(ways.laid, layout)
    by_room = {
        room: own
        for _, chunk in piece_runner.parts(
            "layout_rooms", list(asked),
            lambda part: [(room, room_records(ways, layout, room, asked[room], margin)) for room in part],
        )
        for room, own in chunk
        if own
    }
    rooms = {room: by_room[room] for room in asked if room in by_room}
    return {"schema": SCHEMA, "rooms": rooms}


def placed_ways(ways, rid, asked=()):
    result = dict(ways.placed_ways(rid, asked))

    def anchors(room, direction):
        return result.get(direction, {}) if room == rid else ways.placed_ways(room, (direction,)).get(direction, {})

    for direction in list(result):
        row = way_heights.row_of(ways.laid, ways.rooms(), ways.far, rid, direction, anchors)
        if row:
            held = dict(result[direction])
            held.update(row)
            result[direction] = held
    return result


def room_records(ways, layout, rid, fronts, margin):
    shown = placed_ways(ways, rid)
    own = {}
    for direction in ("up", "down"):
        if direction not in fronts:
            continue
        anchor = shown.get(direction, {})
        if not anchor:
            anchor = placed_ways(ways, rid, (direction,)).get(direction, {})
        if not anchor:
            continue
        record = way_encode.encode(direction, anchor)
        record["room_name"] = str(layout.rooms[rid].get("name", ""))
        record["far"] = kinds.far_end(ways.w, rid, direction)
        record["keep_spot"] = True
        rect = ml.rect_of(layout, rid)
        own[direction] = inside_block(record, direction, (rect[2], rect[3]), min(ml.scale_of(layout, rid), 1.0), margin)
    return own


def shift_of(low, high, half):
    if high - low > 2.0 * half:
        return -(low + high) * 0.5
    if low < -half:
        return -half - low
    if high > half:
        return half - high
    return 0.0


def inward(value, shift):
    if shift > 0.0:
        return math.ceil(value * 100.0 - 0.0001) / 100.0
    if shift < 0.0:
        return math.floor(value * 100.0 + 0.0001) / 100.0
    return value


def inside_block(record, direction, dims, scale, margin):
    box = way_records.stand_box(record, direction, dims, scale)
    if box is None or (box[2] == 0.0 and box[3] == 0.0) or bool(record.get("hand", False)) or way_records.at_a_face(record):
        return record
    half = v32.mul(v32.mul(dims, grid.CELL_UNITS), 0.5)
    end = v32.add((box[0], box[1]), (box[2], box[3]))
    shift = v32.v2(shift_of(box[0] - margin, end[0] + margin, half[0]), shift_of(box[1] - margin, end[1] + margin, half[1]))
    if shift == (0.0, 0.0):
        return record
    at = record["at"]
    result = copy.deepcopy(record)
    result["at"] = [inward(float(at[0]) + shift[0] / dims[0], shift[0]), inward(float(at[1]) + shift[1] / dims[1], shift[1])] + list(at[2:])
    return result
