"""The size a built room's own words state, given to its rectangle where there is free ground (data/vocab/room_sizes.json)."""
from __future__ import annotations

import json
import os
import re

from bake.layout_py import map_layout as ml, rect_index, room_positions
from bake.layout_py import godot_math as gm
from bake.layout_py.godot_values import Vector2, Vector3i
from bake.shared import code_ran, vocab
from bake.shared.common import PROJECT

ORDER = ("huge", "large", "long", "small")


@code_ran.memo()
def table():
    return vocab.table("room_sizes")


@code_ran.memo()
def patterns(claim):
    data = table()
    way = claim == "long"
    fills = {"{size}": data["claims"][claim], "{noun}": data["nouns"]["way" if way else "room"], "{mod}": data["modifier"]}
    out = []
    for text in data["own"] + [data["name"]]:
        for mark, value in fills.items():
            text = text.replace(mark, "(?:%s)" % value)
        out.append(re.compile(text, re.I))
    return tuple(out[:-1]), out[-1]


@code_ran.memo()
def elsewhere(claim):
    data = table()
    text = data["elsewhere"].replace("{noun}", data["nouns"]["way" if claim == "long" else "room"]).replace("{size}", data["claims"][claim])
    return re.compile(text, re.I)


def claim_of(name, desc):
    """(claim, the words that say it) of a room's own name and description, or None: no claim, a claim its words take back or give to a part
    of a larger space, or two that disagree."""
    text = " ".join((desc or "").split())
    said = {}
    for claim in table()["claims"]:
        own, titled = patterns(claim)
        found = titled.search(name or "")
        for pattern in own:
            found = found or pattern.search(text)
        if found and not elsewhere(claim).search(text):
            said[claim] = found.group(0).strip(" .!?")
    if "small" in said and len(said) > 1:
        return None
    for claim in ORDER:
        if claim in said:
            return claim, said[claim]
    return None


def frames_of(layout, rid):
    """The frame a room is laid out in and every frame that one stands in."""
    found, frame = [], ml.frame_of(layout, rid)
    while frame not in found:
        found.append(frame)
        frame = layout.frames.spaces.get(frame, {}).get("parent", frame)
    return [str(name) for name in found]


def eligible(layout, rid):
    """A built room indoors that is not one of the places left out."""
    data = table()
    room = layout.rooms[rid]
    fields = room.get("fields", {})
    name, desc = str(room.get("name", "")), " ".join(str(line) for line in fields.get("description", []))
    terrain = ml.terrain_of(layout, rid)
    area = " ".join(str(word) for word in fields.get("area", []))
    frames = frames_of(layout, rid)
    if terrain in data["left_out"]["terrain"] or any(area == place or any(re.search(r"\b%s\b" % place, frame, re.I) for frame in frames)
                                                    for place in data["left_out"]["areas"]):
        return False
    if terrain != data["terrain"] and not (terrain == "CITY" and data["city_inside"] in fields.get("sundeath", [])):
        return False
    return not (re.search(data["not_a_room"], name, re.I) or re.search(data["in_rock"], desc, re.I))


@code_ran.memo()
def hand_kitted(project=PROJECT):
    """The rooms a hand-drawn roof, crown or flet is fitted to."""
    found = set()
    for path, key in table()["hand_kits"].items():
        with open(os.path.join(project, path), encoding="utf-8") as handle:
            for rid, row in json.load(handle)[key].items():
                found.update([rid], row.get("rooms", ()), row.get("beside", {}).values())
    return frozenset(str(room) for room in found)


def said_of(layout, rid):
    room = layout.rooms[rid]
    return claim_of(str(room.get("name", "")), " ".join(str(line) for line in room.get("fields", {}).get("description", [])))


def has_it(dims, claim):
    cells = table()["cells"][claim]
    if claim == "small":
        return max(dims) <= 1.0
    if claim == "long":
        return max(dims) >= cells["length"]
    return dims[0] * dims[1] >= cells["area"]


def spans(old_low, old_size, size, cell, even):
    """Where a side of `size` may start so that it still covers the old side and its centre stays in the room's cell, the most even first."""
    spare = size - old_size
    found = []
    for before in (spare / 2.0, 0.0, 0.5, spare, spare - 0.5):
        low = old_low - before
        centre = low + size / 2.0
        if 0.0 <= before <= spare and -0.5 < centre - cell <= 0.5 and low not in found and not (even and abs(before - spare / 2.0) > 1e-6):
            found.append(low)
    return found


def runs(layout, rid):
    """The axis a room's own exits run along (0 east-west, 1 north-south), or None when they say none or both."""
    found = {0 if direction in ("east", "west") else 1 for direction in ml.HORIZONTAL if ml.of_room(layout, rid, direction)}
    return found.pop() if len(found) == 1 else None


def shapes(layout, rid, claim, even):
    """The rectangles a claim may give a room, the best first. A room only grows about what it covers, so a wall it shares stays shared;
    a small one is brought back to one square."""
    rect = ml.rect_of(layout, rid)
    cell = ml.cell_of(layout, rid)
    at, dims = gm.rect_position(rect), gm.rect_size(rect)
    if claim == "small":
        yield gm.rect2(Vector2(cell[0] - 0.5, cell[1] - 0.5), gm.ONE2)
        return
    axis = runs(layout, rid) if claim == "long" else None
    for want in table()["cells"][claim]["want"]:
        if claim == "long" and (axis is None or want[axis] < max(want)):
            continue
        size = (max(want[0], dims[0]), max(want[1], dims[1]))
        if not has_it(size, claim):
            continue
        for x in spans(at[0], dims[0], size[0], cell[0], even):
            for y in spans(at[1], dims[1], size[1], cell[1], even):
                yield gm.rect2(Vector2(x, y), Vector2(*size))


def inside(rect, point):
    at, end = gm.rect_position(rect), gm.rect_end(rect)
    return at[0] < point[0] < end[0] and at[1] < point[1] < end[1]


def crosses(rect, one, two):
    steps = 4 * int(max(abs(two[0] - one[0]), abs(two[1] - one[1])) + 1)
    return any(inside(rect, (one[0] + (two[0] - one[0]) * k / steps, one[1] + (two[1] - one[1]) * k / steps)) for k in range(1, steps))


def ways(layout):
    """Every pair of rooms an exit joins in one frame and storey, and the side it leaves by."""
    found = []
    for rid in layout.rooms:
        for side, direction in enumerate(ml.HORIZONTAL):
            for target in ml.of_room(layout, rid, direction):
                if target in layout.rooms and target != rid:
                    found.append((rid, target, side))
    return found


def house_ground(layout, frame):
    """The cells before the door of each house inside a miniature space that the house may still come to stand on: spaces are placed
    after their rooms, and a room grown onto that ground would shrink the house."""
    found = set()
    if frame == ml.WORLD:
        return found
    for sid, record in layout.frames.spaces.items():
        if record.get("parent") != frame or "box" not in record:
            continue
        front = ml.front_way(layout, sid)
        side = ml.HORIZONTAL.index(front["dir"]) if front and front["dir"] in ml.HORIZONTAL else -1
        if side < 0 or str(front["room"]) not in layout.rooms:
            continue
        box = record["box"]
        span = max(box["high"][0] - box["low"][0], box["high"][1] - box["low"][1]) + 1
        at, out = ml.cell_of(layout, str(front["room"])), ml.OFFSETS[side]
        for deep in range(1, span + 1):
            for over in range(1 - span, span):
                found.add(Vector3i(at[0] + out[0] * deep + abs(out[1]) * over, at[1] + out[1] * deep + abs(out[0]) * over, at[2]))
    return found


def why_not(layout, rid, rect, mine, lines):
    """What a rectangle would break, or "" when it breaks nothing."""
    frame, storey = ml.frame_of(layout, rid), ml.storey_of(layout, rid)
    old = ml.rect_of(layout, rid)
    if not ml.is_free(layout, rect, frame, storey, except_=(rid,)):
        return "another room is there"
    held = ml.cells_under(layout, rid)
    for cell in rect_index.rect_cells(rect, storey):
        if cell in held:
            continue
        if not ml.in_miniature(layout, frame, cell):
            return "it would pass the outside of its house"
        if cell in layout.claimed.cells.get(frame, {}) or cell in layout.doors.side_cells.get(frame, {}):
            return "a house or a way in stands there"
        if cell in house_ground(layout, frame):
            return "a house or a way in stands there"
    for one, two in lines.get((frame, storey), ()):
        if rid not in (one, two):
            a, b = ml.centre_of(layout, one), ml.centre_of(layout, two)
            if crosses(rect, a, b) and not crosses(old, a, b):
                return "a way runs there"
    joined = [way for way in mine if rect_index.adjacent(layout, *way)]
    kept = layout.rects.sizes.get(rid), layout.rects.centres.get(rid)
    room_positions.take_rect(layout, rid, rect)
    shut = any(not rect_index.adjacent(layout, *way) for way in joined)
    restore(layout, rid, kept)
    return "an exit would no longer join its neighbour" if shut else ""


def own_index(layout, rid):
    frame = ml.frame_of(layout, rid)
    return ml.own_world_cells(layout) if frame == ml.WORLD else ml.index_of(layout, frame)


def resize(layout, rid, change):
    """Run `change` on a room's rectangle and move it in the index of its frame."""
    index = own_index(layout, rid)
    before = ml.cells_under(layout, rid)
    change()
    if index:
        rect_index.leave(index, rid, before)
        rect_index.enter(index, rid, ml.cells_under(layout, rid))


def take(layout, rid, rect):
    """Give a room a rectangle; returns the size and centre it held."""
    kept = layout.rects.sizes.get(rid), layout.rects.centres.get(rid)
    resize(layout, rid, lambda: room_positions.take_rect(layout, rid, rect))
    return kept


def restore(layout, rid, kept):
    for held, value in zip((layout.rects.sizes, layout.rects.centres), kept):
        held.pop(rid, None)
        if value is not None:
            held[rid] = value


def put_back(layout, rid, kept):
    resize(layout, rid, lambda: restore(layout, rid, kept))


def lies_over(layout, rid):
    """Whether a room as drawn covers ground of another of its frame."""
    index = own_index(layout, rid)
    rect = ml.rect_of(layout, rid)
    return any(other != rid and rect_index.rects_overlap(rect, ml.rect_of(layout, other))
               for cell in ml.cells_under(layout, rid) for other in index.get(cell, ()))


def keep_clear(layout, told):
    """A room of a miniature house is drawn into the frame around it, at the house's own scale: one that grew so as to lie over a room
    there is put back."""
    from bake.layout_py import layout_seat
    grown = [rid for rid, (_, _, reason, _) in told.items() if not reason]
    if not grown:
        return
    layout_seat.realise(layout)
    covering = [rid for rid in grown if ml.realised(layout, rid) and lies_over(layout, rid)]
    layout_seat.unrealise(layout)
    for rid in covering:
        claim, words, _, kept = told[rid]
        put_back(layout, rid, kept)
        told[rid] = (claim, words, "it would lie over another room", kept)


def apply(layout, world):
    """Give every room of the world frame (`world`), or else of the frames of the spaces before those are placed, the size its words state,
    where it breaks nothing. A hand's size wins. Returns {room: (claim, words, the reason it stays as it is or "", the size and centre it
    held)} for the rooms whose words state a size they do not have."""
    claims = {}
    for rid in layout.rooms:
        if (ml.frame_of(layout, rid) == ml.WORLD) == world and not ml.realised(layout, rid) and eligible(layout, rid):
            said = said_of(layout, rid)
            if said and not has_it(ml.dims_of(layout, rid), said[0]):
                claims[rid] = said
    if not claims:
        return {}
    every = ways(layout)
    mine, lines = {}, {}
    for origin, target, side in every:
        for rid in (origin, target):
            mine.setdefault(rid, []).append((origin, target, side))
        here = (ml.frame_of(layout, origin), ml.storey_of(layout, origin))
        if here == (ml.frame_of(layout, target), ml.storey_of(layout, target)):
            lines.setdefault(here, []).append((origin, target))
    told = {}
    for rid in sorted(claims, key=lambda room: (ORDER.index(claims[room][0]), str(room).zfill(12))):
        claim, words = claims[rid]
        reason = stays(layout, rid, claim, mine.get(rid, []))
        kept = None
        if not reason:
            placed = isinstance(layout.places.hand.get(rid), dict)
            reason = "no free shape keeps its cell"
            for rect in shapes(layout, rid, claim, placed):
                reason = why_not(layout, rid, rect, mine.get(rid, []), lines)
                if not reason:
                    kept = take(layout, rid, rect)
                    break
        told[rid] = (claim, words, reason, kept)
    return told


def stays(layout, rid, claim, mine):
    if room_positions.hand_size_line(layout, rid, ml.frame_of(layout, rid)):
        return "a hand row gives its size"
    if ml.undrawn(layout, rid):
        return "it is not drawn"
    if str(rid) in hand_kitted():
        return "a roof or flet drawn by hand fits its present size"
    if claim == "long" and runs(layout, rid) is None:
        return "its exits do not say which way it runs"
    name = str(layout.rooms[rid].get("name", ""))
    for origin, target, _ in mine:
        other = target if origin == rid else origin
        said = said_of(layout, other)
        if claim != "small" and said and said[0] == claim and str(layout.rooms[other].get("name", "")) == name:
            return "it is one of several rooms that make that hall"
    return ""
