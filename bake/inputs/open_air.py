from __future__ import annotations

import json
import os
import re
from collections.abc import Callable
from typing import NamedTuple

from bake.inputs import folk, ring_course, side_words, town_ring
from bake.shared import meet
from bake.shared.common import PROJECT
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT, RING_OUT

SIDES = ("north", "east", "south", "west")
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
REACH = 3.0
WINDOW_UP = 1.9
GROUND_STEP = 2.0
LOOK_STEP = 0.5
DEEP = 1000.0
RING_TALL = {town_ring.STONE: 6.0, town_ring.PALISADE: 2.4}
ROOM, EARTH, ROCK, WALL, FRONT = "room", "earth", "rock", "town wall", "lane front"
LANES = os.path.join(PROJECT, "data", "house_kit", "street_widths.json")
FRONT_HALF = 4.8
BURIED = (EARTH, ROCK)
AIRY = re.compile(r"\b(?:gallery|galleries|balcony|balconies|porch|veranda|terrace|colonnade|cloisters?|loggia|arcade|portico|patio)\b", re.I)
WINDOW = re.compile(r"\bwindows?\b")


class Stand(NamedTuple):
    kind: str
    gap: float
    low: float
    high: float
    foot: float
    top: float


def edge_of(row: list, side: str) -> float:
    axis = 0 if side in ("east", "west") else 1
    return row[axis] + (row[axis + 2] if side in ("east", "north") else 0)


def along(rect: list, other: list, side: str) -> tuple[float, float]:
    axis = 1 if side in ("east", "west") else 0
    return max(r[axis] for r in (rect, other)), min(r[axis] + r[axis + 2] for r in (rect, other))


def beside(rect: list, other: list, side: str) -> float | None:
    low, high = along(rect, other, side)
    if high - low < meet.MEET_WITHIN:
        return None
    ahead = (edge_of(other, OPPOSITE[side]) - edge_of(rect, side)) * (1 if side in ("east", "north") else -1)
    if ahead < -meet.MEET_WITHIN:
        return None
    return ahead * CELL_UNITS if ahead > meet.MEET_WITHIN else 0.0


def floor_of(row: list) -> float:
    return round(float(row[4]) * LEVEL_HEIGHT + float(row[5]), 2)


def house_top(storeys: int) -> float:
    return float(folk.size_of("")["storey"]) + (storeys - 1) * LEVEL_HEIGHT


def sky_of(row: list) -> str:
    return str(row[8]) if len(row) > 8 else "open"


def roofed(row: list) -> bool:
    return sky_of(row) == "roofed"


def _over(row: list, other: list) -> bool:
    return all(min(row[i] + row[i + 2], other[i] + other[i + 2]) - max(row[i], other[i]) > meet.MEET_WITHIN for i in (0, 1))


def _bottom(rows: dict, room: str) -> bool:
    row = rows[room]
    return not any(other != room and _over(row, one) and floor_of(one) < floor_of(row) and sky_of(one) != "underground" for other, one in rows.items())


def _sunk(rows: dict, room: str, side: str) -> list[Stand]:
    row = rows[room]
    level = float(row[4]) * LEVEL_HEIGHT
    if floor_of(row) + WINDOW_UP >= level or not roofed(row):
        return []
    if any(other != room and beside(row, one, side) == 0.0 and sky_of(one) != "underground" and floor_of(one) + WINDOW_UP < level for other, one in rows.items()):
        return []
    low, high = (at * CELL_UNITS for at in along(row, row, side))
    return [Stand(EARTH, 0.0, low, high, -DEEP, level)]


def _stand(rows: dict, room: str, other: str, side: str, gap: float, tall: float) -> Stand | None:
    row, own = rows[other], floor_of(rows[room])
    low, high = (at * CELL_UNITS for at in along(rows[room], row, side))
    floor, sky = floor_of(row), sky_of(row)
    if sky == "underground":
        return Stand(ROCK, gap, low, high, floor, floor + LEVEL_HEIGHT)
    if floor > own + WINDOW_UP and "a" not in str(row[7]) and _bottom(rows, other):
        return Stand(EARTH, gap, low, high, -DEEP, floor + (tall if sky == "roofed" else 0.0))
    return Stand(ROOM, gap, low, high, floor, floor + tall) if sky == "roofed" else None


def airy(facts: dict, room: str, other: str, side: str) -> bool:
    here, there = facts.get(room) or {}, facts.get(other) or {}
    return any(AIRY.search(str(fact.get("name") or "")) for fact in (here, there)) \
        or bool(WINDOW.search(side_words.side_sentences(here.get("text"), side)) or WINDOW.search(side_words.side_sentences(there.get("text"), OPPOSITE[side])))


def before(rows: dict, room: str, side: str, facts: dict | None = None, walls: dict | None = None, members: tuple | list = (),
           tops: dict | None = None) -> list[Stand]:
    tall = house_top(1)
    found = [*(walls or {}).get((room, side), ()), *_sunk(rows, room, side)]
    for other, row in rows.items():
        gap = None if other == room or other in members else beside(rows[room], row, side)
        if gap is None or gap > REACH or (gap == 0.0 and sky_of(row) != "underground" and airy(facts or {}, room, other, side)):
            continue
        stand = _stand(rows, room, other, side, gap, (tops or {}).get(other, tall))
        if stand and (stand.kind != ROOM or roofed(rows[room])):
            found.append(stand)
    return found


def lookers(rows: dict, faces: list) -> list:
    here = [(room, side) for room, side in faces if room in rows]
    return [(room, side) for room, side in here if sky_of(rows[room]) != "open"] or here


def shut(stands: list[Stand], at: float, up: float) -> bool:
    return any(stand.low <= at <= stand.high and stand.foot <= up < stand.top for stand in stands)


def _ring_stand(row: list, side: str, kind: str) -> Stand:
    low, high = (at * CELL_UNITS for at in along(row, row, side))
    floor = floor_of(row)
    return Stand(WALL, RING_OUT, low - RING_OUT, high + RING_OUT, floor, floor + RING_TALL[kind])


def shut_spans(stands: list[Stand], start: float, end: float, up: float) -> list[list[float]]:
    low, high = min(start, end), max(start, end)
    return [[round((max(stand.low, low) - low) / (high - low), 4), round((min(stand.high, high) - low) / (high - low), 4)]
            for stand in stands if stand.foot <= up < stand.top and min(stand.high, high) > max(stand.low, low)]


def _ground_stand(ground_at: Callable, at: float, line: float, ahead: int, level: bool, up: float) -> tuple[str, float, float] | None:
    met = []
    for step in range(1, round(REACH / LOOK_STEP) + 1):
        out = line + ahead * step * LOOK_STEP / CELL_UNITS
        rock, height = ground_at(*((at, out) if level else (out, at)))
        if rock:
            return ROCK, met[0][0] if met else step * LOOK_STEP, DEEP
        met += [(step * LOOK_STEP, height)] if height > up else []
    return (EARTH, met[0][0], max(height for _gap, height in met)) if met else None


def grounds(rows: dict, ground_at: Callable) -> dict:
    found = {}
    for room, row in rows.items():
        up = floor_of(row) + WINDOW_UP
        for side in SIDES:
            line, (low, high) = edge_of(row, side), along(row, row, side)
            ahead = 1 if side in ("east", "north") else -1
            count = max(1, round((high - low) * CELL_UNITS / GROUND_STEP))
            for i in range(count):
                at = low + (high - low) * (i + 0.5) / count
                stand = _ground_stand(ground_at, at, line, ahead, side in ("north", "south"), up)
                if stand:
                    half = (high - low) * CELL_UNITS / count / 2
                    kind, gap, top = stand
                    found.setdefault((room, side), []).append(Stand(kind, gap, at * CELL_UNITS - half, at * CELL_UNITS + half, -DEEP, top))
    return found


def ring_walls(ring: dict, table: dict, facts: dict, courses: dict, hand: dict, edges: list | None = None) -> dict:
    kinds, town = ring["kind"], ring["town"]
    rows = {rid: row for frame in (table.get("frames") or {}).values() for rid, row in frame["rooms"].items()}
    found, outside = {}, {}
    for rid in kinds:
        for side in SIDES if town[rid] in courses and rid in rows else ():
            for segment in ring_course.walls_at(courses[town[rid]], rows[rid], side):
                found.setdefault((rid, side), []).append(_ring_stand(rows[rid], side, segment["kind"]))
    for e in table.get("edges") or () if edges is None else edges:
        way = e.get("dir_a")
        if way not in SIDES:
            continue
        for here, there, side, closure in ((e.get("a"), e.get("b") or e.get("across"), way, e.get("closure_a")),
                                           (e.get("b"), e.get("a"), e.get("dir_b") or OPPOSITE[way], e.get("closure_b"))):
            if here not in kinds or here not in rows or kinds[here] not in RING_TALL or town[here] in courses or side not in SIDES:
                continue
            row, place = rows[here], (town[here], int(rows[here][4]))
            if place not in outside:
                outside[place] = {town[here]: town_ring.Outside([(r[0], r[1], r[0] + r[2], r[1] + r[3]) for rid, r in rows.items()
                                                                if town.get(rid) == place[0] and int(r[4]) == place[1]])}
            near = rows.get(there)
            low, high = along(row, near, side) if near is not None and beside(row, near, side) == 0.0 else along(row, row, side)
            line = edge_of(row, side)
            stretch = ((low, line), (high, line)) if side in ("north", "south") else ((line, low), (line, high))
            if town_ring.outlined(ring, outside[place], e, here, there, side, stretch) \
                    and not town_ring.why_none(e, here, there, side, closure, facts.get(here) or {}, facts.get(there or ""), hand):
                found.setdefault((here, side), []).append(_ring_stand(row, side, kinds[here]))
    return found


def lane_fronts(rows: dict) -> dict:
    with open(LANES, encoding="utf-8") as handle:
        lanes = json.load(handle)
    tall, found = house_top(1), {}
    for lane, front in ((lane, side) for lane, told in lanes.items() if lane in rows for side in told.get("fronts") or ()):
        row, axis = rows[lane], 1 if front in ("east", "west") else 0
        middle, floor = (row[axis] + row[axis + 2] / 2) * CELL_UNITS, floor_of(row)
        for room, other in rows.items():
            if room != lane and beside(row, other, front) == 0.0:
                found.setdefault((room, OPPOSITE[front]), []).append(Stand(FRONT, 0.0, middle - FRONT_HALF, middle + FRONT_HALF, floor, floor + tall))
    return found


def town(table: dict, facts: dict, town_edge: tuple | None, courses: dict, hand: dict, edges: list | None = None) -> tuple[dict, dict]:
    ring = town_ring.towns(table, facts, town_edge)
    found = ring_walls(ring, table, facts, courses, hand, edges)
    for frame in (table.get("frames") or {}).values():
        for face, stands in lane_fronts(frame["rooms"]).items():
            found.setdefault(face, []).extend(stands)
    return ring, found
