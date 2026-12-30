"""A chasm beside cave rooms: one hand row (data/cave_shell_pilot.json `chasms`: the rooms' sides that fall away, how many cells wide it lies out
from each, how deep) names the room-less cells it takes. The rock over them is hollow and joined to the rooms, the floor falls away at the
rooms' own edge by the pits' one rule (pits.py), and its bed is black. The drop is no way: no walking line comes near it."""
from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from bake.cave_shell.pits import SLACK, Sunk
from bake.cave_shell.space import PLAN_MOST, WALK_CLEAR
from bake.shared.grid import LEVEL_HEIGHT

SIDES = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
FAR = 1e9


@dataclass(frozen=True)
class Chasm(Sunk):
    """One chasm: its cells, the straight edges round them all (`lips` where a room lies beyond, `walls` where rock does), and the rectangles that
    join the rooms to it."""
    cells: tuple
    lips: tuple
    walls: tuple
    joins: tuple
    wall: float

    black = True

    def over(self, x, y):
        """Whether each plan point lies over its cells."""
        inside = np.zeros(np.shape(x), bool)
        for x0, y0, x1, y1 in self.cells:
            inside |= (x >= x0) & (x <= x1) & (y >= y0) & (y <= y1)
        return inside

    def off(self, x, y):
        """The distance to the edge round all its cells, negative over them."""
        x, y = np.asarray(x, float), np.asarray(y, float)
        away = nearest(self.lips + self.walls, x, y)
        return np.where(self.over(x, y), -away, away)

    def into(self, x, y):
        """As a pit's from its lips; its rock walls drop sheer from their foot, broken forward out of the rock, with no ledge
        under them, though they wander a little past the cells."""
        x, y = np.asarray(x, float), np.asarray(y, float)
        lip, wall, broken = nearest(self.lips, x, y), nearest(self.walls, x, y), self.broken(x, y, 0.0)
        inside = np.minimum(lip - broken, wall + self.rough - broken)
        out = np.maximum(wall - self.rough, 0.0)
        beside = np.where(wall < lip, np.minimum(lip - broken, self.rough - broken - out), -lip - broken)
        return np.where(self.over(x, y), inside, beside)

    def hollow(self, x, y):
        """The field of the hollow over it: its cells, as far short of their edge as a room's hollow is of its sides."""
        return self.off(x, y) + self.wall


def nearest(edges, x, y):
    """The distance from each plan point to the nearest of straight `edges` (x0, y0, x1, y1)."""
    away = np.full(np.shape(x), FAR)
    for x0, y0, x1, y1 in edges:
        away = np.minimum(away, np.hypot(x - np.clip(x, x0, x1), y - np.clip(y, y0, y1)))
    return away


def bounds(at, half):
    return at[0] - half, at[1] - half, at[0] + half, at[1] + half


def beyond(cell, step, half, rooms):
    """The `rooms` that hold the point just past the middle of a cell's side `step`."""
    at = [middle + (half + SLACK) * way for middle, way in zip(cell, step, strict=True)]
    return [r for r in rooms if all(abs(a - to) < size for a, to, size in zip(at, r.centre, r.half, strict=True))]


def edges_of(cells, half, rooms):
    """The straight edges round all the cells (their middles), each cell's sides with no cell beyond: those with one of `rooms` beyond (beyond()), and
    those with rock."""
    lips, walls = [], []
    for x, y in sorted(cells):
        for dx, dy in SIDES.values():
            if (x + 2 * half * dx, y + 2 * half * dy) in cells:
                continue
            side = (x + half * (dx - abs(dy)), y + half * (dy - abs(dx)), x + half * (dx + abs(dy)), y + half * (dy + abs(dx)))
            (lips if beyond((x, y), (dx, dy), half, rooms) else walls).append(side)
    return tuple(lips), tuple(walls)


def join(room, side, half):
    """The rectangle that opens a room to the chasm on its `side`: from the room's middle to the middle of the first cell, as wide as a room's
    hollow."""
    (x, y), (dx, dy) = room.centre, SIDES[side]
    wide = half * PLAN_MOST
    return (min(x, x + 2 * half * dx) - wide * abs(dy), min(y, y + 2 * half * dy) - wide * abs(dx),
            max(x, x + 2 * half * dx) + wide * abs(dy), max(y, y + 2 * half * dy) + wide * abs(dx))


def chasms_of(rooms, lines, told):
    """The chasms of the frame's `rooms` as `told` ([{sides: {room: [side]}, wide, depth}]); `lines`: room -> the straight pieces of its walking
    lines. A frame without the rooms has none."""
    return [chasm_of(rooms, lines, row) for row in told if any(key in rooms for key in row["sides"])]


def chasm_of(rooms, lines, row):
    name = "chasm beside %s" % ", ".join(sorted(row["sides"]))
    missing = sorted(key for key in row["sides"] if key not in rooms)
    if missing:
        raise ValueError("%s: no room %s here" % (name, ", ".join(missing)))
    beside = {key: rooms[key] for key in sorted(row["sides"])}
    first, wide, depth = next(iter(beside.values())), int(row["wide"]), float(row["depth"])
    half = first.half[0]
    for key, room in beside.items():
        if not room.shell or room.wet or (room.storey, room.floor, *room.half) != (first.storey, first.floor, half, half):
            raise ValueError("%s: %s is no dry square cave room at the others' floor" % (name, key))
    if wide < 1 or depth <= 0.0:
        raise ValueError("%s: %d cells wide, %.2f deep is none" % (name, wide, depth))
    cells = {(room.centre[0] + 2 * half * n * SIDES[side][0], room.centre[1] + 2 * half * n * SIDES[side][1])
             for key, room in beside.items() for side in row["sides"][key] for n in range(1, wide + 1)}
    for x, y in sorted(cells):
        for key, room in rooms.items():
            over = all(abs(at - to) < half + size - SLACK for at, to, size in zip((x, y), room.centre, room.half, strict=True))
            if over and -depth - LEVEL_HEIGHT < (room.storey - first.storey) * LEVEL_HEIGHT < 2 * LEVEL_HEIGHT:
                raise ValueError("%s: room %s lies in it" % (name, key))
    level = [r for r in rooms.values() if r.storey == first.storey]
    unnamed = sorted({r.id for cell in cells for step in SIDES.values() for r in beyond(cell, step, half, level)} - set(beside))
    if unnamed:
        raise ValueError("%s: it borders %s too, which the row leaves out" % (name, ", ".join(unnamed)))
    made = Chasm(first.storey, float(np.mean([x for x, _y in cells])), float(np.mean([y for _x, y in cells])), first.floor, depth,
                 tuple(bounds(at, half) for at in sorted(cells)), *edges_of(cells, half, level),
                 tuple(join(room, side, half) for key, room in beside.items() for side in row["sides"][key]), half * (1.0 - PLAN_MOST))
    if made.run + made.rough >= half:
        raise ValueError("%s: %.2f deep leaves no bed in it" % (name, depth))
    if any(made.line_off(line) < WALK_CLEAR for key in beside for line in lines.get(key, ())):
        raise ValueError("%s: a way crosses its edge" % name)
    return made


def on(f):
    """The chasms of the storey field `f`."""
    return [pit for pit in f.place.pits if isinstance(pit, Chasm) and pit.storey == f.storey]


def cells(f):
    """The rectangles (x0, y0, x1, y1) of the storey's chasms' cells."""
    return [cell for chasm in on(f) for cell in chasm.cells]


def joins(f):
    """The rectangles that join the storey's rooms to its chasms."""
    return [box for chasm in on(f) for box in chasm.joins]
