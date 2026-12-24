from __future__ import annotations

import math

from bake.edges.frames import ALOFT
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from bake.shared.meet import MEET_WITHIN, on_one_line

SIDES = ("north", "east", "south", "west")
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
STREETS = frozenset(("CITY", "ROAD"))
WALL_FACE = 0.46
EDGES = 7
JETTY = 0.3


def concealed(faces: list[dict]) -> bool:
    return any(face.get("secret") and face.get("covered", True) for face in faces)


def _along(rect: list, other: list, side: str) -> tuple[float, float]:
    along = 1 if side in ("east", "west") else 0
    return max(r[along] for r in (rect, other)), min(r[along] + r[along + 2] for r in (rect, other))


def _beside(rect: list, other: list, side: str) -> float | None:
    low, high = _along(rect, other, side)
    if high - low < MEET_WITHIN:
        return None
    ahead = (_edge(other, OPPOSITE[side]) - _edge(rect, side)) * (1 if side in ("east", "north") else -1)
    if ahead < -MEET_WITHIN:
        return None
    return ahead * CELL_UNITS if ahead > MEET_WITHIN else 0.0


def _edge(row: list, side: str) -> float:
    axis = 0 if side in ("east", "west") else 1
    return row[axis] + (row[axis + 2] if side in ("east", "north") else 0)


def _fronts(rows: dict, members: list[str], side: str) -> list[str]:
    edges = {room: _edge(rows[room], side) for room in members}
    outer = (max if side in ("east", "north") else min)(edges.values())
    return [room for room, edge in edges.items() if on_one_line(edge, outer)]


def held_by(rect: list, other: list, side: str) -> tuple[float, float]:
    low, high = _along(rect, other, side)
    if side in ("north", "south"):
        return (low - rect[0]) * CELL_UNITS, (high - rect[0]) * CELL_UNITS
    top = rect[1] + rect[3]
    return (top - high) * CELL_UNITS, (top - low) * CELL_UNITS


def _meets_at_a_corner(rect: list, other: list, side: str) -> bool:
    low, high = _along(rect, other, side)
    return on_one_line(high, low) and on_one_line(_edge(other, OPPOSITE[side]), _edge(rect, side))


def surroundings(rows: dict, members: list[str]) -> dict[str, dict]:
    others = [row for room, row in rows.items() if room not in members and row[4] == rows[members[0]][4]]
    found = {}
    for side in SIDES:
        fronts = _fronts(rows, members, side)
        near = [(gap, row) for room in fronts for row in others if (gap := _beside(rows[room], row, side)) is not None]
        roofed = min((gap for gap, row in near if row[8] != "open"), default=math.inf)
        found[side] = {"free": roofed, "out": roofed > 1e-3, "street": any(gap < 1e-3 and row[8] == "open" and row[9] in STREETS for gap, row in near),
                       "held": [held_by(rows[room], row, side) for room in fronts for row in others if row[8] != "open" and _beside(rows[room], row, side) == 0.0],
                       "corners": [held_by(rows[room], row, side)[0] for room in fronts for row in others if row[8] != "open" and _meets_at_a_corner(rows[room], row, side)]}
    return found


def _spread(rows: dict, members: list[str], room: str, around: dict[str, dict]) -> dict[str, float]:
    step = (WALL_FACE + JETTY) / CELL_UNITS
    return {side: _edge(rows[room], side) + (step if side in ("east", "north") else -step) * (around[side]["out"] and room in _fronts(rows, members, side))
            for side in SIDES}


def _met(a: dict, b: dict) -> bool:
    return all(min(a[high], b[high]) - max(a[low], b[low]) > MEET_WITHIN for low, high in (("west", "east"), ("south", "north")))


def standing(rows: dict, houses: list[list[str]]) -> dict[str, dict[str, dict]]:
    found = {house[0]: surroundings(rows, house) for house in houses}
    held = {room for house in houses for room in house}
    fixed = [[room] for room, row in rows.items() if row[8] != "open" and room not in held]
    kept = {side: {"out": False, "street": False} for side in SIDES}
    groups = [(house, found[house[0]]) for house in houses] + [(house, kept) for house in fixed]
    while True:
        choices = []
        for at, (mine, here) in enumerate(groups[:len(houses)]):
            for theirs, there in groups[at + 1:]:
                for a, b in ((a, b) for a in mine for b in theirs if rows[a][4] == rows[b][4]):
                    if not _met(_spread(rows, mine, a, here), _spread(rows, theirs, b, there)):
                        continue
                    for low, high in (("west", "east"), ("south", "north")):
                        for first, second in ((low, high), (high, low)):
                            sign = 1 if first == high else -1
                            if sign * (_edge(rows[b], second) - _edge(rows[a], first)) < -MEET_WITHIN:
                                continue
                            drops = [around[side] for around, side in ((here, first), (there, second)) if around[side]["out"]]
                            choices.append(((sum(side["street"] for side in drops), len(drops), a, b, first), drops))
        if not choices:
            return found
        for side in min(choices, key=lambda choice: choice[0])[1]:
            side["out"] = False


def open_walls(rows: dict, members: list[str]) -> list[tuple[str, str]]:
    found = {True: [], False: []}
    for room in members:
        rect, closed = rows[room], closed_sides(rows, room, members)
        inner = {side for side in SIDES if any(_beside(rect, rows[other], side) == 0.0 for other in members if other != room)}
        for side in (side for side in SIDES if side not in closed | inner):
            along = 0 if side in ("north", "south") else 1
            middle = rect[along] + rect[along + 2] / 2
            before = [row for other, row in rows.items() if other not in members and row[4] == rect[4] and row[8] == "open" and _beside(rect, row, side) == 0.0
                      and _along(rect, row, side)[0] <= middle <= _along(rect, row, side)[1]]
            if before:
                found[any(row[9] in STREETS for row in before)].append((room, side))
    return found[True] or found[False]


def closed_sides(rows: dict, room: str, members: list[str]) -> set[str]:
    others = [row for other, row in rows.items() if other not in members and row[4] == rows[room][4] and row[8] != "open"]
    return {side for side in SIDES if any(_beside(rows[room], row, side) == 0.0 for row in others)}


def floor_of(row: list) -> float:
    return round(float(row[4]) * LEVEL_HEIGHT + float(row[5]), 2)


def _stands_over(row: list, own: list) -> bool:
    return all(min(row[i] + row[i + 2], own[i] + own[i + 2]) - max(row[i], own[i]) > MEET_WITHIN for i in (0, 1))


def higher_sides(rows: dict, members: list[str], wall_top: float, own_rooms: set[str] | None = None) -> dict[str, tuple[float, ...]]:
    own = rows[members[0]]
    floor = floor_of(own)
    x0, y0 = min(rows[m][0] for m in members), min(rows[m][1] for m in members)
    x1, y1 = max(rows[m][0] + rows[m][2] for m in members), max(rows[m][1] + rows[m][3] for m in members)
    home = [x0, y0, x1 - x0, y1 - y0]
    found: dict[str, set[float]] = {}
    held = set(members) | set(own_rooms or ())
    for other, row in rows.items():
        if not row or other in held or ALOFT in row[EDGES] or any(_stands_over(row, rows[m]) for m in members):
            continue
        rise = round(floor_of(row) - floor, 2)
        if rise <= wall_top:
            continue
        sides = [side for side in SIDES if ((gap := _beside(home, row, side)) is not None and gap <= MEET_WITHIN) or _meets_at_a_corner(home, row, side)]
        touching = [side for side in sides if (gap := _beside(home, row, side)) is not None and gap <= MEET_WITHIN]
        chosen = touching or sides[:1]
        for side in chosen:
            found.setdefault(side, set()).add(rise)
    return {side: tuple(sorted(found[side])) for side in SIDES if side in found}
