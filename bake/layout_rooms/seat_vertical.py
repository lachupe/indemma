"""The vertical seat of the layout (LayoutPipeline.commit up to LayoutSeat.seat_vertical, layer 9 of 3l): the spaces whose front way
goes up or down (Storeys.vertical_seating), the spots of their ways where the way rules place them (resolve_vertical, vertical_ways
over RoomLayout.resolve: the way up or down of the front room, outside, and the way back of the entrance, inside, as
bake/ways/placed_ways.py Ways.room_ways gives them, none where the front room has no such exit, as the way records hold none: the way rules over the layout state read through LandLayout.of_state with the land
step's front stairs laid over them, or the way records of a step that reads them), then each space
seated over its front room (Storeys.place_vertical, LayoutPlacement.stand), the frames chained again, its portals listed and the
miniatures drawn again (LayoutSeat.realise)."""
from __future__ import annotations

import time

from bake.layout_py import godot_math as gm
from bake.layout_py import layout_placement, layout_seat, overlay_load, space_doors, storeys
from bake.layout_py import map_layout as ml
from bake.shared import piece_runner

VERTICAL = ("up", "down")


def opposite(direction):
    return "down" if direction == "up" else "up"


def vertical_seating(laid):
    seating = []
    for sid in laid.fields["frames"]["order"]:
        front = laid.front_way(sid)
        if str(front.get("dir", "")) in VERTICAL and str(front.get("room", "")) in laid.rooms:
            seating.append(sid)
    return seating


def vertical_ways(ways, sid):
    front = ways.laid.front_way(sid)
    way, front_room, entrance = str(front.get("dir", "")), str(front.get("room", "")), str(front.get("to", ""))
    rooms = ways.rooms()
    if way not in VERTICAL or front_room not in rooms:
        return {}
    result = {}
    if way in ways.exits_of(front_room):
        result["outside"] = ways.room_ways(front_room, (way,)).get(way, {})
    back = opposite(way)
    if entrance in rooms and ways.leads_back(entrance, back, front_room):
        result["inside"] = ways.room_ways(entrance, (back,)).get(back, {})
    return result


def resolve_vertical(ways, seating):
    by_sid = {
        sid: val
        for _, chunk in piece_runner.parts("layout_rooms", seating, lambda part: [(sid, vertical_ways(ways, sid)) for sid in part])
        for sid, val in chunk
    }
    return {sid: by_sid[sid] for sid in seating}


def seat_vertical(layout, ways):
    seating = vertical_seating(ways.laid)
    if not seating:
        return 0
    started = time.perf_counter()
    resolved = resolve_vertical(ways, seating)
    ml.put(layout, "seat_took_prepared", False)
    drawn = ml.realised_any(layout)
    if drawn:
        layout_seat.unrealise(layout)
    layout.claimed.vertical.clear()
    met = 0
    spaces = layout.frames.spaces
    for sid in seating:
        record = spaces[sid]
        storeys.place_vertical(layout, record, resolved[sid])
        layout_placement.stand(layout, record)
        if bool(record["ways_meet"]):
            met += 1
    chain = layout.frames.chain
    chain.clear()
    chain[ml.WORLD] = gm.IDENTITY
    for sid in layout.frames.order:
        chain[sid] = gm.transform_mul(ml.chain_of(layout, spaces[sid]["parent"]), spaces[sid]["transform"])
    space_doors.list_portals(layout, seating)
    if drawn:
        layout_seat.realise(layout)
    ml.put(layout, "version", layout.version + 1)
    ml.put(layout, "seat_ms", (time.perf_counter() - started) * 1000.0)
    return met


def commit_seat(layout, overlay, ways):
    overlay_load.claim(overlay)
    overlay_load.forget_resolved(overlay)
    return seat_vertical(layout, ways)
