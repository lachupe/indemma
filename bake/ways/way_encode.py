from __future__ import annotations

import math

from bake.shared import way_shape as ws
from bake.shared.way_shape import F, snapped
from bake.ways.way_records import SEATED_BY, Packed, Strings, native

ARRIVE_OFF = "arrive_off"
ARRIVE_STEP = 3.5
ARRIVE_MOST = 4.0
ARRIVE_CLEAR = 0.5
ARRIVE_RING = 0.5
DECK_MOUTH_IN = 0.8
DECK_ARRIVE_IN = 1.5
DECIMALS = 14
FLAGS = ("fit_plate", "shell_linked", "shell_rule", "spiral")


def number_text(value):
    value = float(value)
    if math.isnan(value) or math.isinf(value):
        return "%.15g" % value
    decimals = DECIMALS
    if abs(value) > 10.0:
        decimals -= math.floor(math.log10(abs(value)))
    text = "%.*f" % (max(decimals, 0), value)
    if "." in text:
        text = text.rstrip("0")
    return text + "0" if text.endswith(".") else text if "." in text else text + ".0"


def gd_float(value):
    return float(number_text(value))


def gd_native(value):
    if isinstance(value, bool) or value is None:
        return value
    if isinstance(value, int):
        return "i:%d" % value
    if isinstance(value, (float, F)):
        return "f:" + number_text(value)
    if isinstance(value, str):
        return "s:" + value
    if isinstance(value, dict):
        args = []
        for key, item in value.items():
            args.append(gd_native(key))
            args.append(gd_native(item))
        return {"type": "Dictionary", "args": args}
    if isinstance(value, Strings):
        return {"type": "Array", "elem_type": "String", "args": [gd_native(item) for item in value]}
    if isinstance(value, Packed):
        step = len(value[0]) if value else 3
        flat = [gd_float(v) for p in value for v in p]
        return {"type": "PackedVector3Array" if step == 3 else "PackedVector2Array", "args": flat}
    if isinstance(value, tuple):
        return {"type": "Vector3" if len(value) == 3 else "Vector2", "args": [gd_float(v) for v in value]}
    return [gd_native(item) for item in value]


def offsets(rect, here):
    ex, ey = ws.rect_end(rect)
    return [snapped(float(rect[0]) - float(here[0]), 0.01), snapped(-float(ey) - float(here[1]), 0.01),
            snapped(float(ex) - float(here[0]), 0.01), snapped(-float(rect[1]) - float(here[1]), 0.01)]


def kept_of(ends):
    kept = []
    for direction, place in ends.items():
        if ws.drawn_room_end(place):
            kept.append(ws.rect_grow(ws.stairwell_rect(direction, place), ARRIVE_CLEAR))
        if direction == "down" and ws.has_down_opening(place):
            kept.append(ws.rect_grow(ws.hole_rect(place), ARRIVE_CLEAR))
    return kept


def _length(v):
    return F(math.sqrt(F(v[0] * v[0] + v[1] * v[1])))


def _distance(a, b):
    return _length((a[0] - b[0], a[1] - b[1]))


def arrive_spot(direction, place, kept):
    here = ws.point(place)
    mouth = ws.in_room(direction, place, ws.mouth(place))
    start = (mouth[0], mouth[2])
    inward = (-start[0], -start[1])
    if float(_length(inward)) < 0.01:
        inward = (start[0] - here[0], start[1] - here[2])
    size = _length(inward)
    if float(size) >= 0.01:
        unit = (inward[0] / size, inward[1] / size)
        step = F(min(ARRIVE_STEP, float(size)))
        wanted = (start[0] + unit[0] * step, start[1] + unit[1] * step)
    else:
        wanted = start
    reach = ws.GRID_SIZE * 0.5 - ARRIVE_CLEAR
    for ring in range(0, int(ARRIVE_MOST * 2.0 / ARRIVE_RING) + 1):
        best = None
        for bearing in range(16 if ring > 0 else 1):
            angle = F(math.tau * bearing / 16.0)
            step = (F(math.cos(angle)), F(math.sin(angle)))
            step = (step[0] * F(ring) * F(ARRIVE_RING), step[1] * F(ring) * F(ARRIVE_RING))
            at = (wanted[0] + step[0], wanted[1] + step[1])
            if max(abs(float(at[0])), abs(float(at[1]))) > reach or float(_distance(at, start)) > ARRIVE_MOST:
                continue
            if any(ws.rect_has_point(box, at) for box in kept):
                continue
            if best is None or _distance(at, start) < _distance(best, start):
                best = at
        if best is not None:
            return best
    return None


def arrive_off(direction, place, kept=()):
    at = place.get("at") or (0.0, 0.0)
    arrive = arrive_spot(direction, place, list(kept) if kept else kept_of({direction: place}))
    if arrive is None:
        return None
    return [snapped(float(arrive[0]) - float(F(at[0])), 0.01), snapped(-float(arrive[1]) - float(F(at[1])), 0.01)]


def encode(direction, place, kept=()):
    at = place.get("at") or (0.0, 0.0)
    row = {"place": gd_native(place)}
    plain_at = [snapped(at[0], 0.01), snapped(at[1], 0.01)]
    if len(at) > 2:
        plain_at.append(snapped(at[2], 0.01))
    row["at"] = plain_at
    row["facing"] = snapped(ws.fposmod(float(place.get("facing", ws.exit_place(direction)["facing"])), 360.0), 0.01)
    size = ws.size_of(place)
    row["size"] = [snapped(size[0], 0.01), snapped(size[1], 0.01)]
    row["way"] = str(place.get("way", ""))
    row["placed_by"] = str(place.get("placed_by", ""))
    for flag in FLAGS:
        if place.get(flag, False):
            row[flag] = True
    if "plate_fit" in place:
        row["plate_fit"] = str(place["plate_fit"])
    if "small_kind" in place:
        row["small_kind"] = str(place["small_kind"])
    if "in_passage" in place:
        row["in_passage"] = str(place["in_passage"])
    row["branch"] = str(place.get("branch", place.get("placed_by", "")))
    if "passage" in place:
        row["passage"] = place["passage"]
    if place.get("landing", False):
        row["landing"] = True
    if place.get("support"):
        row["support"] = place["support"]
    if "climbed" in place:
        row["climbed"] = str(place["climbed"])
    if "column" in place:
        row["column"] = str(place["column"])
    row["ground"] = "ground_way" in place
    row["arrow"] = ws.arrow_only(place)
    row["hand"] = bool(place.get("by_hand", False))
    if ws.drawn_room_end(place):
        here = (F(at[0]), F(at[1]))
        print_rect = ws.stairwell_rect(direction, place)
        row["footprint_off"] = offsets(print_rect, here)
        opening = ws.hole_rect(place) if direction == "down" else print_rect
        row["opening_off"] = offsets(ws.rect_grow(opening, ws.opening_margin()), here)
        mouth = ws.in_room(direction, place, ws.mouth(place))
        row["arrow_off"] = [snapped(float(mouth[0]) - float(here[0]), 0.01), snapped(-float(mouth[2]) - float(here[1]), 0.01)]
        arrive = arrive_off(direction, place, kept)
        if arrive is not None:
            row[ARRIVE_OFF] = arrive
    elif direction == "down" and place.get("beside_deck"):
        support = place.get("support") or {}
        normal = support.get("normal") or ()
        if support.get("kind") == "deck" and len(normal) == 2 and (float(normal[0]) != 0.0 or float(normal[1]) != 0.0):
            nx, ny = float(normal[0]), float(normal[1])
            row["arrow_off"] = [snapped(-nx * DECK_MOUTH_IN, 0.01), snapped(-ny * DECK_MOUTH_IN, 0.01)]
            row[ARRIVE_OFF] = [snapped(-nx * DECK_ARRIVE_IN, 0.01), snapped(-ny * DECK_ARRIVE_IN, 0.01)]
    elif direction == "down" and ws.has_down_opening(place):
        here = (F(at[0]), F(at[1]))
        row["opening_off"] = offsets(ws.rect_grow(ws.hole_rect(place), ws.opening_margin()), here)
        mouth = ws.in_room(direction, place, ws.mouth(place))
        row["arrow_off"] = [snapped(float(mouth[0]) - float(here[0]), 0.01), snapped(-float(mouth[2]) - float(here[1]), 0.01)]
        arrive = arrive_off(direction, place, kept)
        if arrive is not None:
            row[ARRIVE_OFF] = arrive
    return row



PLAIN = ("at", "facing", "size", "way", "placed_by")


def decode(record, direction):
    place = dict(native(record.get("place") or {}))
    for field in PLAIN:
        if field in record:
            place[field] = record[field]
    place["at"] = [float(value) for value in place.get("at") or ()]
    if "size" in place:
        place["size"] = [float(place["size"][0]), float(place["size"][1])]
    place["facing"] = float(place.get("facing", 0.0))
    if record.get("shell_cut", False):
        place["shell_cut"] = True
    if "panel" in record:
        place["panel"] = dict(record["panel"])
    for field in (ws.FLOOR_RISE, ws.REACH):
        if field in record:
            place[field] = float(record[field])
    if ws.FOOT_BY in record:
        place[ws.FOOT_BY] = str(record[ws.FOOT_BY])
    for off_field, field in (("arrow_off", ws.MOUTH_AT), (ARRIVE_OFF, ws.ARRIVE_AT)):
        off = record.get(off_field)
        if isinstance(off, (list, tuple)) and len(off) == 2 and "way" in place:
            local = ws.turned(-ws.exit_turn(direction, place), (float(off[0]), 0.0, -float(off[1])))
            place[field] = [float(local[0]), float(local[2])]
    return place


def set_shell_arrivals(doc):
    for room in doc["ends"].values():
        seated = [d for d, end in room.items() if end.get(SEATED_BY) == "shell" and end.get("arrow_off") is not None]
        if not seated:
            continue
        places = {d: decode(end, d) for d, end in room.items()}
        kept = kept_of(places)
        for d in seated:
            room[d].pop(ARRIVE_OFF, None)
            spot = arrive_off(d, places[d], kept)
            if spot is not None:
                room[d][ARRIVE_OFF] = spot
