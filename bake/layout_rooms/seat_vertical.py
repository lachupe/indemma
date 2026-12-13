"""The vertical seat of the layout (LayoutSeat.seat_vertical, layer 9 of 3l): the spaces whose front way goes up or down, and the
spots of their ways where the way rules place them (Storeys.vertical_seating, resolve_vertical, vertical_ways over
RoomLayout.resolve): the way up or down of the front room (outside) and the way back of the entrance (inside), decided by the one
owner of the way rules, bake/ways/placed_ways.py Ways, over the layout state read through LandLayout.of_state."""
from __future__ import annotations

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
    result = {"outside": ways.placed_ways(front_room, (way,)).get(way, {})}
    back = opposite(way)
    if entrance in rooms and ways.leads_back(entrance, back, front_room):
        result["inside"] = ways.placed_ways(entrance, (back,)).get(back, {})
    return result


def resolve_vertical(ways, seating):
    return {sid: vertical_ways(ways, sid) for sid in seating}
