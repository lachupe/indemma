"""The open floors the hand states (FEAT.924): the outline a body's centre may reach in a room whose floor is narrower than the room.

The rows are data/overlays/play_zones_hand.json `open_floors` (read through bake/inputs/hand_layers.py), one per place:
    {"id", "place", "body", "rooms": {portable key: {"zone": {"polygon": [[x, z], ...]}, "note"?}}, "reason", "author", "made"}
`zone` is in the room's own units as bake/play_zones.py's: x east, z south of the middle, 16 across the drawn room on each axis whatever
its size, so clearance is judged in map units. It is the line a body's centre reaches, not the edge of the stone; `body` is the radius in
map units it was drawn for. Step 8p (bake/people_floor.py) writes {"zone", "open": true} to people_floors.json. A row names no stand
point, because that record has none: the game takes the hand's player spot, else the middle, and that point must lie on the floor.

hand_records() checks what a row says alone (the preflight runs it: tools/input_guards.py), check() what it says against the placed rooms.
Either stops the bake with the row, the room and the reason. An exit between two open floors passes where the edges the game takes as
their openings (src/runtime/rooms/floor_route.gd gates()) share a stretch of the side in map units. Only rooms the layout names beside each
other on that side are compared (its `neighbours`, the list the game's walk asks too): between rooms that lie apart the game walks from
door to door, and rooms in different frames have no common map units.

BODY is the largest body the game stands on a floor: PropSlots.BODY_CLEARANCE, in map units, of a figure at full size. AT_SIDE and SAME
are FloorRoute's, in room units: how near the side an edge counts as an opening, and the length it must exceed.
"""
from __future__ import annotations

import collections
import math

from bake.inputs import hand_layers
from bake.play_zones import HALF, edge_distance, inside, outline, outline_fault, refuse_unknown
from bake.shared import grid

BODY = 0.6
AT_SIDE = 0.05
SAME = 0.01
TOUCH = 1e-6
ROOM_ACROSS = 2 * HALF
SIDES = ("west", "north", "east", "south")
ROW_KEYS = ("id", "place", "body", "rooms", "reason", "author", "made")
ROOM_KEYS = ("zone", "note")
ZONE_KEYS = ("polygon",)

OpenRoom = collections.namedtuple("OpenRoom", "id row zone stand frame centre size sides beside bridge")
Meeting = collections.namedtuple("Meeting", "shared apart slack least")


def _refuse(ident, why):
    raise hand_layers.HandLayerError("open floor %s: %s" % (ident, why))


def _number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)


def _point(value):
    return isinstance(value, (list, tuple)) and len(value) == 2 and all(map(_number, value))


def touches(points):
    """Whether a corner of an outline lies on an edge it is no end of."""
    count = len(points)
    return any(edge_distance([points[k], points[(k + 1) % count]], at) <= TOUCH
               for k in range(count) for n, at in enumerate(points) if n not in (k, (k + 1) % count))


def _zone(own):
    """(the outline, "") of a room's entry, or (None, why it cannot stand)."""
    polygon = (own.get("zone") or {}).get("polygon")
    if not isinstance(polygon, list) or not polygon:
        return None, "no zone polygon"
    if not all(map(_point, polygon)):
        return None, "the polygon is not a list of [x, z] numbers"
    points = [(round(x, 4), round(z, 4)) for x, z in outline({"polygon": polygon}, 1.0)[0]]
    why = outline_fault(points, (HALF, HALF))
    return points, why or ("the zone's outline touches itself" if touches(points) else "")


def hand_records(rows):
    """{portable room key: {"row", "zone"}} of the hand's `open_floors`; a row that cannot stand stops the bake."""
    out = {}
    for row in rows:
        ident = row["id"]
        refuse_unknown("open floor %s" % ident, row, ROW_KEYS)
        if not hand_layers.provenance_ok(row):
            _refuse(ident, "no reason, author or made")
        if not _number(row.get("body")):
            _refuse(ident, "no body radius in map units")
        if row["body"] < BODY:
            _refuse(ident, "drawn for a body of %g map units, the largest the game stands there is %g" % (row["body"], BODY))
        rooms = hand_layers.room_rows(ident, row.get("rooms") or {})
        if not rooms:
            _refuse(ident, "names no room")
        for room, own in rooms.items():
            own = own or {}
            where = "open floor %s: room %s" % (ident, room)
            refuse_unknown(where, own, ROOM_KEYS)
            if not isinstance(own.get("zone") or {}, dict):
                _refuse(ident, "room %s: the zone is no {\"polygon\": [...]}" % room)
            refuse_unknown(where + ": zone", own.get("zone") or {}, ZONE_KEYS)
            zone, why = _zone(own)
            if why:
                _refuse(ident, "room %s: %s" % (room, why))
            if room in out:
                _refuse(ident, "room %s is in row %s too" % (room, out[room]["row"]))
            out[room] = {"row": ident, "zone": zone}
    return out


def openings(zone, side):
    """The stretches of the outline on a side of the room, as (from, to) along it in room units: what FloorRoute.gates() takes."""
    across, out = side % 2, -1 if side < 2 else 1
    found = []
    for a, b in zip(zone, zone[1:] + zone[:1], strict=True):
        if min(a[across] * out, b[across] * out) >= HALF - AT_SIDE and math.dist(a, b) > SAME:
            found.append(tuple(sorted((a[1 - across], b[1 - across]))))
    return found


def meeting(a, side, b):
    """How the openings of two rooms of one frame meet at the exit by `side` of `a`, in map units; None where one has no opening there."""
    across, out = side % 2, -1 if side < 2 else 1
    middles = [(room.centre[0] * grid.CELL_UNITS, -room.centre[1] * grid.CELL_UNITS) for room in (a, b)]
    units = [(room.size[0] / ROOM_ACROSS, room.size[1] / ROOM_ACROSS) for room in (a, b)]
    along = 1 - across
    ours, theirs = ([tuple(middle[along] + at * unit[along] for at in stretch) for stretch in openings(room.zone, towards)]
                    for room, towards, middle, unit in zip((a, b), (side, (side + 2) % 4), middles, units, strict=True))
    if not ours or not theirs:
        return None
    apart = abs(middles[1][across] - middles[0][across] - out * HALF * (units[0][across] + units[1][across]))
    shared = max(min(p[1], q[1]) - max(p[0], q[0]) for p in ours for q in theirs)
    return Meeting(shared, apart, AT_SIDE * (units[0][across] + units[1][across]) + TOUCH, SAME * max(unit[along] for unit in units))


def joins(rooms):
    """(room, side, room) of every exit between two of the open floors that the layout names beside each other there, each once."""
    by_id = {room.id: room for room in rooms}
    found = {}
    for room in rooms:
        for side, target in sorted(room.sides):
            other = by_id.get(target)
            if other is None or other is room or other.frame != room.frame or target not in room.beside[side]:
                continue
            a, towards, b = (room, side, other) if side >= 2 else (other, side + 2, room)
            found[(a.id, towards, b.id)] = (a, towards, b)
    return [found[key] for key in sorted(found)]


def join_fault(a, side, b):
    met = meeting(a, side, b)
    if met is None:
        bare = [(room, towards) for room, towards in ((a, side), (b, (side + 2) % 4)) if not openings(room.zone, towards)]
        return "no opening on " + " nor on ".join("the %s side of room %s" % (SIDES[towards], room.id) for room, towards in bare)
    if met.apart > met.slack:
        return "the openings do not meet: the sides are %.2f map units apart" % met.apart
    if met.shared <= 0:
        return "the openings do not meet: %.2f map units apart along the side" % -met.shared
    if met.shared <= met.least:
        return "the opening is too narrow for a body: its centre has %.3f map units" % met.shared
    return ""


def faults(rooms, zoned):
    """Why the open floors `rooms` (OpenRoom) cannot stand where they are placed; `zoned`: the ids of the rooms with a play zone."""
    out = []
    for room in rooms:
        where = "open floor %s: room %s: " % (room.row, room.id)
        if room.id in zoned:
            out.append(where + "it has a play zone too, which would win over the floor in the game")
        if room.bridge:
            out.append(where + "a bridge or a deck stands in it, which would win over the floor in the game")
        if not inside(room.zone, room.stand):
            out.append(where + "the stand point [%g, %g] (the hand's player spot, else the middle) is outside the zone" % tuple(room.stand))
    for a, side, b in joins(rooms):
        why = join_fault(a, side, b)
        if why:
            out.append("open floor %s: room %s, %s to room %s (%s): %s" % (a.row, a.id, SIDES[side], b.id, b.row, why))
    return out


def check(rooms, zoned):
    found = faults(rooms, zoned)
    if found:
        raise hand_layers.HandLayerError("\n".join(found))


def bound(named, held):
    """{room id: portable key} of hand_records()'s keys; `held` is hand_receipts.rooms_of()'s answer for them."""
    out = {}
    for key, row in named.items():
        if key not in held:
            _refuse(row["row"], "room %s: no room of this map has that key" % key)
        rid = str(held[key][1]["id"])
        if rid in out:
            _refuse(row["row"], "room %s is in row %s too, as %s" % (key, named[out[rid]]["row"], out[rid]))
        out[rid] = key
    return out
