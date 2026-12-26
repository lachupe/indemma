"""A pit in a cave room's floor: one hand row a room (data/cave_shell_pilot.json `pits`: at, units east and north of the room's middle, radius
and depth) and all the shell makes of it. The hollow opens over the pit and the walk round it, the floor falls to the pit's own over steep
broken sides, and nothing grows in it or on its rim. What stands in the room reads the drawn floor, so it follows the pit by itself."""
from __future__ import annotations

from typing import NamedTuple

import numpy as np

from bake.cave_shell.space import PLAN_MOST, WALK_CLEAR
from bake.shared.noise import value_noise

ROUGH = 0.45
SIDE_RUN = 0.8
SLACK = 1e-6


class Pit(NamedTuple):
    """One pit: its room, its middle in plan units, its radius, the floor it is sunk in and how far down its own lies."""
    room: str
    storey: int
    x: float
    y: float
    radius: float
    floor: float
    depth: float

    def off(self, x, y):
        """The distance to the pit's rim, negative over the pit."""
        return np.hypot(x - self.x, y - self.y) - self.radius


def line_off(pit, line):
    (ax, ay), (bx, by) = line
    vx, vy = bx - ax, by - ay
    along = min(max(((pit.x - ax) * vx + (pit.y - ay) * vy) / max(vx * vx + vy * vy, SLACK), 0.0), 1.0)
    return float(pit.off(ax + vx * along, ay + vy * along))


def pits_of(rooms, lines, climbs, told):
    """The pits of the frame's `rooms` as `told` (room -> {at, radius, depth}). A pit and the walk round it lie inside its room's hollow and off
    every walking line (`lines`: room -> its straight pieces), in a cave room without a way up or down (`climbs`)."""
    out = []
    for key, row in sorted(told.items()):
        room = rooms.get(key)
        if room is None:
            continue
        if not room.shell or room.wet or key in climbs:
            raise ValueError("pit in %s: it wants a dry cave room without a way up or down" % key)
        (east, north), radius, depth = row["at"], float(row["radius"]), float(row["depth"])
        if radius <= SIDE_RUN + ROUGH or depth <= 0.0:
            raise ValueError("pit in %s: radius %.2f, depth %.2f leave no floor in it" % (key, radius, depth))
        reach = radius + WALK_CLEAR
        if any(abs(at) + reach > half * PLAN_MOST + SLACK for at, half in zip((east, north), room.half, strict=True)):
            raise ValueError("pit in %s: with the walk round it, it leaves the room" % key)
        pit = Pit(key, room.storey, room.centre[0] + east, room.centre[1] + north, radius, room.floor, depth)
        if any(line_off(pit, line) < WALK_CLEAR - SLACK for line in lines.get(key, ())):
            raise ValueError("pit in %s: it cuts the walk to a way" % key)
        out.append(pit)
    return out


def on(f):
    """The pits of the storey field `f`."""
    return [pit for pit in f.place.pits if pit.storey == f.storey]


def hollows(f):
    """(x, y, radius) of the hollow over each pit: the pit and the walk round it."""
    return [(pit.x, pit.y, pit.radius + WALK_CLEAR) for pit in on(f)]


def boxes(f):
    """The rectangles the floor's mesh is cut finer in, one a pit."""
    return [(pit.x - pit.radius, pit.y - pit.radius, pit.x + pit.radius, pit.y + pit.radius) for pit in on(f)]


def off(f, x, y):
    """The distance to the nearest pit's rim, negative over a pit."""
    return np.minimum.reduce([np.full(np.shape(x), np.inf), *(pit.off(x, y) for pit in on(f))])


def sunk(f, x, y, ground):
    """`ground` with the storey's pits sunk in it: whole outside each rim, the pit's own floor at the foot of its sides, SIDE_RUN in from the
    rim. The rock is broken by up to ROUGH: the rim back into the pit (the walk round it keeps its whole width), the sides and the floor up
    and down."""
    for pit in on(f):
        into = -pit.off(x, y) - ROUGH * value_noise(x / 1.8 + pit.x, y / 1.8 + pit.y)
        share = np.clip(into / SIDE_RUN, 0.0, 1.0)
        broken = 2.0 * ROUGH * (value_noise(x / 1.4 - pit.y, y / 1.4 + pit.x) - 0.5) * 4.0 * share * (1.0 - share)
        rolling = ROUGH * (value_noise(x / 1.6 + pit.y, y / 1.6 - pit.x) - 0.5) * share
        ground = np.minimum(ground, ground + (pit.floor - pit.depth - ground) * share + broken + rolling)
    return ground
