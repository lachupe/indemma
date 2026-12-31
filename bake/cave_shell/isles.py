"""A hall with rooms standing free inside it (cave_shell_pilot.json `isles`: name -> {rooms, isles, bows, outline}): `rooms` are cave rooms,
`isles` the built rooms inside their rectangle that the hollow runs round and under. `outline` is the hall's plan: corners [east, north, radius]
in units from the rectangle's south west corner, each rounded to its radius. `bows` widen the rectangle past one side of a room for the outline
to run into: {room, side, out, past}. `upper` {reach, over, every} lets the hall's walls drift that far in and out of their foot's line from
`over` units above the floor, a bend every `every` units, so the upper rock does not follow the plan. `roof` {rise}
lets the ceiling of a hall with a told height climb up to `rise` units over that height from its walls to its crown (rise_of(), crowned()).
`openings` are holes through the wall toward a side of
the rectangle (openings.py). cave_shell_pilot.json `only` (frame -> rooms) names the rooms of a frame the shell draws where it draws no others of it."""
from __future__ import annotations

import functools
import math
from dataclasses import replace
from typing import NamedTuple

import numpy as np

from bake.cave_shell import openings, space
from bake.shared.grid import CELL_UNITS as CELL
from bake.shared.grid import LEVEL_HEIGHT
from bake.shared.keys import room_key
from bake.shared.noise import cell_hash, value_noise

LEVEL_WAYS = ("north", "east", "south", "west")
ON_EDGE = 1e-3
PAST_DARK = 2.0
SIDE_KEPT = 1.0
ARC_STEP = 1.0
REACH_MOST = 4.0
OVER_LEAST = 6.0
EVERY_LEAST = 8.0
UPPER_RISE = 5.0
UPPER_NEAR, UPPER_FAR = 3.0, 6.0
RISE_MOST = 8.0
CUT_APART = 5.2
CUT_JITTER = 0.85
CUT_SIZES = 9.0
CUT_FALL = 0.22
CUT_LEAN = 0.13
CROWN_FULL = 0.65
CROWN_FROM = 1.6
PEAK_OFF = 0.12


class Isles(NamedTuple):
    name: str
    storey: int
    boxes: tuple
    isles: tuple
    rooms: tuple
    outline: tuple
    upper: tuple
    openings: tuple = ()
    rise: float = 0.0


def withheld(frame, rooms, pilot):
    """`rooms` as the shell draws them: in a frame of `only`, every cave room it does not name is left as built."""
    named = pilot.get("only", {}).get(frame)
    if named is not None:
        for key, room in rooms.items():
            if room.shell and key not in named:
                rooms[key] = replace(room, owner="built")
    return rooms


def overhead(room):
    """Units over a hall room's floor its rock ends: its told ceiling where it is seen, else where the dark of its roof begins."""
    return room.ceiling if room.ceiling > 0.0 and not room.unseen else space.dark_over(room)


def rect(room):
    return (room.west * CELL, room.south * CELL, (room.west + room.width) * CELL, (room.south + room.height) * CELL)


def overlaps(a, b):
    return min(a[2], b[2]) - max(a[0], b[0]) > ON_EDGE and min(a[3], b[3]) - max(a[1], b[1]) > ON_EDGE


def bow_box(name, row, room, box):
    x0, y0, x1, y1 = rect(room)
    side, out = row["side"], float(row["out"])
    before, after = (float(v) for v in row["past"])
    if side in ("north", "south"):
        at = y1 if side == "north" else y0
        if abs(at - box[3 if side == "north" else 1]) > ON_EDGE:
            raise ValueError("isles %s: the bow past %s is not on the hall's outer side" % (name, row["room"]))
        return (x0 - before, at - out, x1 + after, at + out)
    at = x1 if side == "east" else x0
    if abs(at - box[2 if side == "east" else 0]) > ON_EDGE:
        raise ValueError("isles %s: the bow past %s is not on the hall's outer side" % (name, row["room"]))
    return (at - out, y0 - before, at + out, y1 + after)


def rounded_outline(name, corners, boxes):
    """The closed line [(x, y)] round `corners` [(x, y, radius)], each corner an arc of its radius; it stays inside `boxes`."""
    held = []
    for i, (x, y, radius) in enumerate(corners):
        here = np.array((x, y))
        back, on = np.array(corners[i - 1][:2]) - here, np.array(corners[(i + 1) % len(corners)][:2]) - here
        u, v = back / np.hypot(*back), on / np.hypot(*on)
        half = float(np.arccos(np.clip(u @ v, -1.0, 1.0))) / 2.0
        tangent = radius / np.tan(half)
        middle = here + (u + v) / np.linalg.norm(u + v) * (radius / np.sin(half))
        held.append((here, u, v, float(tangent), middle, radius))
    line = []
    for i, (here, u, v, tangent, middle, radius) in enumerate(held):
        after = held[(i + 1) % len(held)]
        if tangent + after[3] > np.hypot(*(after[0] - here)) + ON_EDGE:
            raise ValueError("isles %s: the corners %d and %d of its outline are rounded past each other" % (name, i, (i + 1) % len(held)))
        a, b = here + u * tangent - middle, here + v * tangent - middle
        start = np.arctan2(a[1], a[0])
        turn = (np.arctan2(b[1], b[0]) - start + np.pi) % (2.0 * np.pi) - np.pi
        for angle in start + turn * np.linspace(0.0, 1.0, max(2, int(np.ceil(abs(turn) * radius / ARC_STEP)) + 1)):
            line.append((float(middle[0] + radius * np.cos(angle)), float(middle[1] + radius * np.sin(angle))))
    for x, y in line:
        if not any(b[0] - ON_EDGE <= x <= b[2] + ON_EDGE and b[1] - ON_EDGE <= y <= b[3] + ON_EDGE for b in boxes):
            raise ValueError("isles %s: its outline leaves its rectangle and bows at %.1f %.1f" % (name, x, y))
    return tuple(line)


def upper_of(name, row):
    """(reach, over, every) of a hall's `upper`; no reach where the row has none."""
    if "upper" not in row:
        return (0.0, OVER_LEAST, EVERY_LEAST)
    try:
        reach, over, every = (float(row["upper"][key]) for key in ("reach", "over", "every"))
    except (KeyError, TypeError, ValueError) as error:
        raise ValueError("isles %s: its upper wants reach, over and every" % name) from error
    if not (0.0 < reach <= REACH_MOST and over >= OVER_LEAST and every >= EVERY_LEAST):
        raise ValueError("isles %s: its upper reaches %.1f over %.1f every %.1f: it would fold or come down on the ways" % (name, reach, over, every))
    return (reach, over, every)


def rise_of(name, row, held):
    """Units the ceiling of a hall climbs at most over its told height, by its `roof`; 0 where the row has none."""
    if "roof" not in row:
        return 0.0
    rise = float(row["roof"]["rise"])
    if not 0.0 < rise <= RISE_MOST:
        raise ValueError("isles %s: its roof rises %.1f" % (name, rise))
    if any(overhead(r) != r.ceiling for r in held):
        raise ValueError("isles %s: its roof rises and is lost in the dark" % name)
    return rise


def check_exits(name, key, exits, members, rooms, box, top):
    for direction, targets, _flags in exits:
        for target in (str(t) for t in targets):
            if direction in LEVEL_WAYS:
                if target not in members:
                    raise ValueError("isles %s: the way %s out of %s leads to %s, not a room of the hall" % (name, direction, key, target))
                continue
            if direction != "up":
                raise ValueError("isles %s: %s has a way %s" % (name, key, direction))
            if target in members or target == key:
                raise ValueError("isles %s: the way up out of %s stays in the hall" % (name, key))
            other = rooms.get(target)
            if other is not None and overlaps(rect(other), box) and other.storey * LEVEL_HEIGHT + other.floor < top:
                raise ValueError("isles %s: the way up out of %s ends inside the hall, in %s" % (name, key, target))


def isles_of(rooms, names, links, told, hill=None):
    """The halls of `told` of the frame's `rooms`: every room and isle of one, or none, fill one rectangle on one storey and floor; every level
    way out of an isle goes to a room of the hall; a way up out of one leaves the hall; nothing is built above inside the rectangle below the
    halls' dark."""
    out = []
    for name, row in sorted(told.items()):
        wanted, isle_ids = [str(k) for k in row["rooms"]], [str(k) for k in row["isles"]]
        held = [rooms[k] for k in wanted if k in rooms]
        isles = [rooms[k] for k in isle_ids if k in rooms]
        if not held and not isles:
            continue
        if len(held) != len(wanted) or len(isles) != len(isle_ids) or set(wanted) & set(isle_ids):
            raise ValueError("isles %s: not every room and isle of it is here once" % name)
        if not all(r.shell for r in held) or any(r.shell for r in isles):
            raise ValueError("isles %s: its rooms are cave rooms and its isles are not" % name)
        every = held + isles
        if len({(r.storey, r.floor) for r in every}) != 1:
            raise ValueError("isles %s: not on one storey and floor" % name)
        rects = [rect(r) for r in every]
        box = (min(r[0] for r in rects), min(r[1] for r in rects), max(r[2] for r in rects), max(r[3] for r in rects))
        filled = sum((r[2] - r[0]) * (r[3] - r[1]) for r in rects)
        if abs(filled - (box[2] - box[0]) * (box[3] - box[1])) > ON_EDGE or any(overlaps(a, b) for i, a in enumerate(rects) for b in rects[i + 1:]):
            raise ValueError("isles %s: its rooms and isles fill no rectangle" % name)
        if not space.joined(held, links):
            raise ValueError("isles %s: two of its rooms side by side have no way between them" % name)
        storey = held[0].storey
        over_floor, rise = min(overhead(r) for r in held), rise_of(name, row, held)
        top = storey * LEVEL_HEIGHT + held[0].floor + over_floor + rise
        for room in isles:
            check_exits(name, room.id, names.get(room.id, {}).get("exits", ()), set(wanted), rooms, box, top)
        boxes = [box]
        for bow in row.get("bows", ()):
            at = str(bow["room"])
            if at not in wanted and at not in isle_ids:
                raise ValueError("isles %s: the bow past %s is past no room of it" % (name, at))
            made = bow_box(name, bow, rooms[at], box)
            if any(o.storey == storey and o.id not in wanted and o.id not in isle_ids and overlaps(rect(o), made) for o in rooms.values()):
                raise ValueError("isles %s: the bow past %s runs into a room" % (name, at))
            boxes.append(made)
        over = sorted(o.id for o in rooms.values() if o.storey > storey and o.storey * LEVEL_HEIGHT + o.floor < top and any(overlaps(rect(o), b) for b in boxes))
        if over:
            raise ValueError("isles %s: %s is built above it" % (name, ", ".join(over)))
        corners = [(box[0] + float(east), box[1] + float(north), float(radius)) for east, north, radius in row["outline"]]
        line = rounded_outline(name, corners, boxes)
        holes = openings.of_rows(name, row.get("openings", ()), box, line, over_floor, street_floor(rooms, names, held[0], hill))
        out.append(Isles(name, storey, tuple(boxes), tuple(isle_ids), tuple(wanted), line, upper_of(name, row), holes, rise))
    return out


def on_line(line, room):
    """Whether `room` lies beyond the side line `line` (start, along, out) with its edge on it."""
    (px, py), _, (ox, oy) = line
    x0, y0, x1, y1 = rect(room)
    beyond = (x0 - px) * ox + (y0 - py) * oy, (x1 - px) * ox + (y1 - py) * oy
    return abs(min(beyond)) <= ON_EDGE < max(beyond)


def street_floor(rooms, names, hall_room, hill=None):
    """street(line, x, y) of openings.of_rows(): the floor over the hall's of the street a storey up at the points (x, y) of the side line `line`,
    that of the room across the line there or nearest along it, the hillside's (`hill`, hillside_spec.Hillside) where the room stands on one;
    nan where no room of that storey is across the line."""
    above = [r for r in rooms.values() if r.storey == hall_room.storey + 1]
    under = hall_room.storey * LEVEL_HEIGHT + hall_room.floor

    def street(line, x, y):
        across = [r for r in above if on_line(line, r)]
        (ax, ay), out = line[1], []
        for px, py in zip(x, y, strict=True):
            if not across:
                out.append(math.nan)
                continue
            s = px * ax + py * ay
            room = min(across, key=lambda r: max(rect(r)[0] * ax + rect(r)[1] * ay - s, s - rect(r)[2] * ax - rect(r)[3] * ay, 0.0))
            key = room_key(room.id, names.get(room.id, {}).get("server"))
            stood = hill is not None and hill.holds(key)
            top = hill.storey * LEVEL_HEIGHT + float(hill.floor(key, px / CELL, py / CELL)) if stood else room.storey * LEVEL_HEIGHT + room.floor
            out.append(top - under)
        return out

    return street


def over_rooms(rooms, pilot):
    """Each hall of `pilot` whose rooms `rooms` holds, as (its rooms with its isles, its openings as [(the side as told, the Opening)])."""
    for name, row in sorted(pilot.get("isles", {}).items()):
        wanted = [str(k) for k in row["rooms"]] + [str(k) for k in row["isles"]]
        held = [rooms[k] for k in wanted if k in rooms]
        if len(held) != len(wanted):
            continue
        rects = [rect(r) for r in held]
        box = (min(r[0] for r in rects), min(r[1] for r in rects), max(r[2] for r in rects), max(r[3] for r in rects))
        street = street_floor(rooms, {}, held[0])
        yield held, [(told["side"], openings.of_row(name, told, box, math.inf, street)) for told in row.get("openings", ())]


def spans(o, room):
    """The stretch of `room` along the side the opening `o` stands in and its stretch outward from that side, as (low, high) each."""
    x0, y0, x1, y1 = rect(room)
    s, d = openings.placed(o, np.array((x0, x1)), np.array((y0, y1)))[:2]
    return (float(s.min()), float(s.max())), (float(d.min()), float(d.max()))


def opened(rooms, pilot):
    """The faces "room:side" of the rooms of `rooms`, a storey over a hall of `pilot`, whose side on the hall's line an opening that shows the
    hall to that storey (openings.onto()) runs along: the shell's rock and its openings are that side."""
    out = set()
    for held, told in over_rooms(rooms, pilot):
        above = [r for r in rooms.values() if r.storey == held[0].storey + 1]
        for side, o in told:
            if not openings.onto(o):
                continue
            for room in above:
                along = spans(o, room)[0]
                if on_line((o.start, o.along, o.out), room) and min(along[1], o.at + o.width / 2.0) - max(along[0], o.at - o.width / 2.0) > ON_EDGE:
                    out.add("%s:%s" % (room.id, openings.FACING[side]))
    return sorted(out)


def under_open(rooms, pilot):
    """The rooms of `rooms` beside a hall of `pilot`, on its storey, that stand in the recess of an opening whose rock is open above: the
    recess is their ceiling."""
    out = set()
    for held, told in over_rooms(rooms, pilot):
        own = {r.id for r in held}
        beside = [r for r in rooms.values() if r.storey == held[0].storey and r.id not in own]
        for _side, o in told:
            if not o.open_end:
                continue
            for room in beside:
                along, outward = spans(o, room)
                if min(along[1], o.at + o.width / 2.0) - max(along[0], o.at - o.width / 2.0) > ON_EDGE \
                        and min(outward[1], o.recess) - max(outward[0], 0.0) > ON_EDGE:
                    out.add(room.id)
    return sorted(out)


def stand_in(place):
    """Takes the isles out of the rooms the shell draws round, and the ways into them out of the shell's ways."""
    gone = {k for hall in place.isles for k in hall.isles}
    if not gone:
        return
    for key in gone:
        del place.rooms[key]
    place.stubs = [s for s in place.stubs if s[0] not in gone and str(s[3]) not in gone]
    place.closings = [c for c in place.closings if c[0] not in gone]
    place.drawn = {(k, step) for k, step in place.drawn if k not in gone}


def unframed(place):
    """Takes the frames the way records stand on sides toward an isle out of the place: nothing stands on those sides."""
    gone = {k for hall in place.isles for k in hall.isles}
    if not gone:
        return
    place.windows = [w for w in place.windows if str(w[3]) not in gone]
    place.framed = [f for f in place.framed if str(f[3].get("room", "")) not in gone]


def of(f):
    """The halls of the storey field `f`."""
    return [hall for hall in f.place.isles if hall.storey == f.storey]


def smooth(f, room):
    """Whether nothing grows in `room`: a hall of isles has its floor smoothed."""
    return any(room.id in hall.rooms for hall in of(f))


def boxes(f):
    return [box for hall in of(f) for box in hall.boxes]


def floor_of(f):
    """The floor the halls of the storey field `f` stand on, one to a storey."""
    floors = {f.place.rooms[k].floor for hall in of(f) for k in hall.rooms}
    if len(floors) > 1:
        raise ValueError("isles: two halls of one storey on two floors")
    return floors.pop() if floors else 0.0


def outlines(f):
    """The sides [(x0, y0, x1, y1)] of each hall's plan."""
    return [[(*a, *b) for a, b in zip(hall.outline, hall.outline[1:] + hall.outline[:1], strict=True)] for hall in of(f)]


def upper(f, x, y, rise):
    """How far the rock of a hall's wall stands into the hall past its foot's line at plan points `rise` units over the floor, negative behind it."""
    out = np.zeros(len(x))
    for hall, sides in zip(of(f), outlines(f), strict=True):
        reach, over, every = hall.upper
        if not reach:
            continue
        x0, y0, x1, y1 = np.array(sides).T
        dx, dy = x1 - x0, y1 - y0
        sq = np.maximum(dx * dx + dy * dy, ON_EDGE * ON_EDGE)
        px, py = x[:, None] - x0, y[:, None] - y0
        along = np.clip((px * dx + py * dy) / sq, 0.0, 1.0)
        near = np.hypot(px - along * dx, py - along * dy).min(axis=1)
        share = np.clip((rise - over) / UPPER_RISE, 0.0, 1.0)
        share = share * share * (3.0 - 2.0 * share) * np.clip((UPPER_FAR - near) / (UPPER_FAR - UPPER_NEAR), 0.0, 1.0)
        drift = value_noise(x / every + rise / (1.5 * every), y / every - rise / (1.5 * every) + 3.1)
        out += reach * share * np.clip(2.4 * (drift - 0.5), -1.0, 1.0)
    return out


def within(line, x, y):
    """Units each of the plan points lies inside the closed line `line` [(x, y)], negative outside it."""
    a, b = np.array(line).T[:, :, None], np.roll(np.array(line), -1, axis=0).T[:, :, None]
    p, way = np.array((x, y))[:, None, :], b - a
    along = np.clip(((p - a) * way).sum(axis=0) / np.maximum((way * way).sum(axis=0), ON_EDGE * ON_EDGE), 0.0, 1.0)
    off = np.sqrt((((p - a) - along * way) ** 2).sum(axis=0)).min(axis=0)
    spans = (a[1] > p[1]) != (b[1] > p[1])
    crossed = spans & (p[0] < a[0] + (p[1] - a[1]) * way[0] / np.where(way[1] == 0.0, 1.0, way[1]))
    return np.where(crossed.sum(axis=0) % 2 == 1, off, -off)


@functools.lru_cache(maxsize=16)
def cuts_of(line, rise):
    """The cuts [(x, y, size, height, lean east, lean north)] of the crown over the outline `line`: broad planes of unlike size and lean that
    climb to a peak off the hall's middle."""
    low, high = np.min(line, axis=0), np.max(line, axis=0)
    seed = np.rint(low).astype(np.int64)
    peak = (low + high) / 2.0 + PEAK_OFF * (high - low) * [1.0 if cell_hash(seed[:1], seed[1:], np.array([n]))[0] > 0.5 else -1.0 for n in (6, 7)]
    span = [np.arange(np.floor(a / CUT_APART) - 1, np.ceil(b / CUT_APART) + 1) for a, b in zip(low, high, strict=True)]
    i, j = (v.ravel().astype(np.int64) for v in np.meshgrid(*span))
    pick = np.stack([cell_hash(i, j, np.full(len(i), n)) for n in range(6)], axis=1)
    x, y = (i + 0.5 + CUT_JITTER * (pick[:, 0] - 0.5)) * CUT_APART, (j + 0.5 + CUT_JITTER * (pick[:, 1] - 0.5)) * CUT_APART

    def climbs(x, y):
        deep = np.maximum(within(line, x, y), 0.0)
        return rise * (deep / np.maximum(deep + np.hypot(x - peak[0], y - peak[1]), ON_EDGE)) ** CROWN_FULL

    lean = [(climbs(x + a, y + b) - climbs(x - a, y - b)) / 2.0 + CUT_LEAN * (2.0 * pick[:, k] - 1.0) for a, b, k in ((1.0, 0.0, 4), (0.0, 1.0, 5))]
    return np.stack([x, y, CUT_SIZES * pick[:, 2], climbs(x, y) - rise * CUT_FALL * pick[:, 3], *lean], axis=1)


def crowned(f, x, y, away, base, roof):
    """The ceiling `roof` at plan points `away` units in from their walls, over `base`, with that of each hall that rises (Isles.rise) in its
    place: one surface of the hall's cuts, each point in the nearest cut's plane, from nothing at the wall. Nothing outside the hall's outline
    moves, and a hall's crown is never added to another roof."""
    px, py, out = np.ravel(x), np.ravel(y), roof
    for hall in of(f):
        if not hall.rise:
            continue
        near = np.flatnonzero(np.any([(px >= b[0]) & (px <= b[2]) & (py >= b[1]) & (py <= b[3]) for b in hall.boxes], axis=0))
        deep = np.minimum(within(hall.outline, px[near], py[near]), np.ravel(away)[near])
        near, deep = near[deep > 0.0], deep[deep > 0.0]
        cuts = cuts_of(hall.outline, hall.rise)
        east, north = px[near] - cuts[:, None, 0], py[near] - cuts[:, None, 1]
        cut, at = np.argmin(east ** 2 + north ** 2 - cuts[:, None, 2], axis=0), np.arange(len(near))
        height = np.clip(cuts[cut, 3] + cuts[cut, 4] * east[cut, at] + cuts[cut, 5] * north[cut, at], 0.0, hall.rise)
        share = np.clip(deep / CROWN_FROM, 0.0, 1.0)
        flat = np.array(out, float).ravel()
        flat[near] = flat[near] * (1.0 - share) + (np.broadcast_to(base, np.shape(x)).ravel()[near] + height) * share
        out = flat.reshape(np.shape(x))
    return out


def shaped(f, members):
    """Those of `members` that are shaped as rooms: a hall's rooms have the hall's outline for their shape."""
    held = {k for hall in of(f) for k in hall.rooms}
    return [r for r in members if r.id not in held]


def crest(f, side):
    """How high the rock stands on `side` (x0, y0, x1, y1) toward a built room where that side is a hall's: past its dark, over the way too,
    so nothing shows out of the hall above it. None for any other side, and for a hall whose ceiling is seen: it closes over itself."""
    x0, y0, x1, y1 = side
    for hall in of(f):
        if any(x0 <= b[2] + ON_EDGE and x1 >= b[0] - ON_EDGE and y0 <= b[3] + ON_EDGE and y1 >= b[1] - ON_EDGE for b in hall.boxes):
            held = [f.place.rooms[k] for k in hall.rooms]
            if all(overhead(r) == r.ceiling for r in held):
                return None
            return min(r.floor + space.dark_over(r) for r in held) + PAST_DARK
    return None


def stood(shell_rooms, pilot):
    """{frame: its isle rooms' ids} of the pilot's halls the shell draws (`shell_rooms` {id: {"frame"}}): rooms the shell stands round, whose
    floor and sides it takes and draws no field for."""
    out = {}
    for row in pilot.get("isles", {}).values():
        first = str(row["rooms"][0])
        if first in shell_rooms:
            out.setdefault(shell_rooms[first]["frame"], []).extend(sorted(str(k) for k in row["isles"]))
    return out
