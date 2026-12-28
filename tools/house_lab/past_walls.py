from __future__ import annotations

from collections.abc import Callable
from typing import NamedTuple

from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from tools.house_lab import hull as H

NEAR = 0.01


class Higher(NamedTuple):
    west: float
    east: float
    north: float
    south: float
    floor: float

    def along(self, side: str) -> tuple[float, float]:
        return {"east": (self.west, self.east), "west": (-self.east, -self.west), "south": (self.north, self.south), "north": (-self.south, -self.north)}[side]


def level_of(row: list) -> float:
    return round(float(row[4]) * LEVEL_HEIGHT + float(row[5]), 3)


def in_units_of(rows: dict, room: str) -> dict[str, list]:
    own = rows[room]
    unit, level = float(own[6]), level_of(own)
    x, y = own[0] + own[2] / 2, own[1] + own[3] / 2
    out = {}
    for other, row in rows.items():
        if row:
            lift = level + (level_of(row) - level) / unit - float(row[4]) * LEVEL_HEIGHT
            out[other] = [x + (row[0] - x) / unit, y + (row[1] - y) / unit, row[2] / unit, row[3] / unit, row[4], lift, float(row[6]) / unit, *row[7:]]
    return out


def stands_over(row: list, own: list) -> bool:
    return all(min(row[i] + row[i + 2], own[i] + own[i + 2]) - max(row[i], own[i]) > NEAR for i in (0, 1))


def higher_rooms(rows: dict, room: str, members: list[str], wall_top: float, at: tuple[float, float] = (0.0, 0.0)) -> tuple[Higher, ...]:
    own = rows[room]
    x, y = own[0] + own[2] / 2, own[1] + own[3] / 2
    found = []
    for other, row in rows.items():
        rise = level_of(row) - level_of(own) if row and other not in members else 0.0
        if rise > wall_top and not any(stands_over(row, rows[member]) for member in members):
            west, north = at[0] + (row[0] - x) * CELL_UNITS, at[1] + (y - row[1] - row[3]) * CELL_UNITS
            found.append(Higher(west, west + row[2] * CELL_UNITS, north, north + row[3] * CELL_UNITS, rise))
    return tuple(found)


def enters(higher: Higher, low: float, high: float, wall_top: float) -> bool:
    return high > higher.floor and low < higher.floor + wall_top


def kept_parts(poly: list, higher: tuple[Higher, ...], heights: Callable[[float, float], tuple[float, float]], wall_top: float) -> list[list]:
    parts = [poly]
    for room in higher:
        left = []
        for part in parts:
            inside, outside = part, []
            for a, b, c in ((-1.0, 0.0, room.west), (1.0, 0.0, -room.east), (0.0, -1.0, room.north), (0.0, 1.0, -room.south)):
                beyond = H.clip(inside, -a, -b, -c)
                outside += [beyond] if len(beyond) > 2 and abs(H.area(beyond)) > NEAR * NEAR else []
                inside = H.clip(inside, a, b, c)
            spans = [heights(*point) for point in inside] if len(inside) > 2 and abs(H.area(inside)) > NEAR * NEAR else []
            met = bool(spans) and enters(room, min(low for low, _ in spans), max(high for _, high in spans), wall_top)
            left += outside if met else [part]
        parts = left
    return parts


def higher_beside(bounds: tuple[float, float, float, float], sides: dict[str, tuple[float, ...]]) -> tuple[Higher, ...]:
    west, north, east, south = bounds
    far = CELL_UNITS * 4
    out = []
    for side, floors in sides.items():
        rect = {
            "west": (west - far, west, north - far, south + far),
            "east": (east, east + far, north - far, south + far),
            "north": (west - far, east + far, north - far, north),
            "south": (west - far, east + far, south, south + far),
        }[side]
        out += [Higher(*rect, floor=float(floor)) for floor in floors]
    return tuple(out)
