"""A hollow sunk in a cave's floor, and all the shell makes of it: a pit in one room (one hand row a room, data/cave_shell_pilot.json `pits`: at,
units east and north of the room's middle, radius and depth) or a chasm beside several (chasms.py). The hollow opens over it, the floor
falls to its own over steep broken sides, and nothing grows in it or on its rim. What stands in the room reads the drawn floor, so it
follows a pit by itself."""
from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from bake.cave_shell.space import PLAN_MOST, WALK_CLEAR
from bake.shared.grid import LEVEL_HEIGHT
from bake.shared.noise import value_noise

STEEP = 0.27
ROUGH = 0.55
WAVE = 1.4
LEAST = 0.8
EDGED = 0.2
EDGE_NEAR = 0.6
SLOPE = 0.05
SLACK = 1e-6


@dataclass(frozen=True)
class Sunk:
    """What pits and chasms share: the storey, the middle in plan units, the floor it is sunk in and how far down its own lies."""
    storey: int
    x: float
    y: float
    floor: float
    depth: float

    black = False

    @property
    def run(self):
        """How far in from the rim the foot of the side stands."""
        return self.depth * STEEP

    @property
    def rough(self):
        """The most the rock is broken by."""
        return ROUGH * sum(self.sizes())

    @property
    def drawn(self):
        """How far in from the rim the lines lie the floor's mesh is cut along: the rim and, where it can be seen, the foot of the side."""
        return (0.0,) if self.black else (0.0, self.run)

    def sizes(self):
        """The sizes of the breaks in its rock: its side's own, and smaller ones down to what the mesh can show."""
        out = [self.run]
        while out[-1] / 4.0 >= LEAST:
            out.append(out[-1] / 4.0)
        return out

    def broken(self, x, y, turn):
        """0 to `rough`: how far the rock is broken at plan points, another pattern each `turn`."""
        return ROUGH * sum(size * value_noise(x / (WAVE * size) + self.x + turn, y / (WAVE * size) + self.y - turn) for size in self.sizes())

    def into(self, x, y):
        """How far in from the broken rim each point lies: 0 on it, `run` at the foot of the side. The rim is broken back into the hollow, so the
        ground round it keeps its whole width."""
        return -self.off(x, y) - self.broken(x, y, 0.0)

    def line_off(self, line):
        """How near a straight piece ((x, y), (x, y)) comes to the rim."""
        (ax, ay), (bx, by) = line
        along = np.linspace(0.0, 1.0, int(np.hypot(bx - ax, by - ay) / SLOPE) + 2)
        return float(self.off(ax + along * (bx - ax), ay + along * (by - ay)).min())


@dataclass(frozen=True)
class Pit(Sunk):
    """One round pit in a room's floor."""
    room: str
    radius: float

    def off(self, x, y):
        """The distance to the pit's rim, negative over the pit."""
        return np.hypot(x - self.x, y - self.y) - self.radius


def pits_of(rooms, lines, climbs, told):
    """The pits of the frame's `rooms` as `told` (room -> {at, radius, depth}). A pit and the walk round it lie inside its room's hollow and off
    every walking line (`lines`: room -> its straight pieces), in a cave room without a way up or down (`climbs`) and with no room under it."""
    out = []
    for key, row in sorted(told.items()):
        room = rooms.get(key)
        if room is None:
            continue
        if not room.shell or room.wet or key in climbs:
            raise ValueError("pit in %s: it wants a dry cave room without a way up or down" % key)
        (east, north), radius, depth = row["at"], float(row["radius"]), float(row["depth"])
        pit = Pit(room.storey, room.centre[0] + east, room.centre[1] + north, room.floor, depth, key, radius)
        if depth <= 0.0 or radius <= pit.run + pit.rough:
            raise ValueError("pit in %s: radius %.2f, depth %.2f leave no floor in it" % (key, radius, depth))
        reach = radius + WALK_CLEAR
        if any(abs(at) + reach > half * PLAN_MOST + SLACK for at, half in zip((east, north), room.half, strict=True)):
            raise ValueError("pit in %s: with the walk round it, it leaves the room" % key)
        if any(pit.line_off(line) < WALK_CLEAR - SLACK for line in lines.get(key, ())):
            raise ValueError("pit in %s: it cuts the walk to a way" % key)
        for other in rooms.values():
            near = all(abs(at - to) < radius + half - SLACK for at, to, half in zip((pit.x, pit.y), other.centre, other.half, strict=True))
            if near and -depth - pit.rough - LEVEL_HEIGHT < (other.storey - room.storey) * LEVEL_HEIGHT < 0.0:
                raise ValueError("pit in %s: room %s lies under it" % (key, other.id))
        out.append(pit)
    return out


def on(f):
    """The pits and chasms of the storey field `f`."""
    return [pit for pit in f.place.pits if pit.storey == f.storey]


def rings(f):
    """(x, y, radius) of the hollow over each round pit: the pit and the walk round it."""
    return [(pit.x, pit.y, pit.radius + WALK_CLEAR) for pit in on(f) if isinstance(pit, Pit)]


def off(f, x, y):
    """The distance to the nearest rim, negative over a pit or a chasm."""
    return np.minimum.reduce([np.full(np.shape(x), np.inf), *(pit.off(x, y) for pit in on(f))])


def edges(f, x, y):
    """Whether each plan point lies along one of a pit's `drawn` lines, where the floor's mesh is cut finer."""
    near = np.zeros(np.shape(x), bool)
    for pit in on(f):
        into = pit.into(x, y)
        for line in pit.drawn:
            near |= np.abs(into - line) < EDGE_NEAR
    return near


def edged(f, x, y):
    """The floor's points with those next to one of those lines drawn onto it: a steep side cut across by the mesh's own grid stood up
    as a row of teeth."""
    for pit in on(f):
        for line in pit.drawn:
            into = pit.into(x, y) - line
            east = (pit.into(x + SLOPE, y) - pit.into(x - SLOPE, y)) / (2.0 * SLOPE)
            north = (pit.into(x, y + SLOPE) - pit.into(x, y - SLOPE)) / (2.0 * SLOPE)
            size = np.maximum(east * east + north * north, SLACK)
            near = np.abs(into) < EDGED * np.sqrt(size)
            x, y = np.where(near, x - into * east / size, x), np.where(near, y - into * north / size, y)
    return x, y


def sunk(f, x, y, ground, over):
    """`ground` with the storey's pits and chasms sunk in it: worn down to its own room's floor (`over` it) at each rim, so no hump hides the drop, whole from
    the walk's width off it; the hollow's own floor at the foot of its sides, the rock of both broken up and down."""
    for pit in on(f):
        near = np.clip(1.0 - pit.off(x, y) / WALK_CLEAR, 0.0, 1.0)
        ground = np.where(near > 0.0, ground + (np.minimum(ground, pit.floor + over) - ground) * near, ground)
        share = np.clip(pit.into(x, y) / pit.run, 0.0, 1.0)
        broken = (2.0 * pit.broken(x, y, 5.3) - pit.rough) * 4.0 * share * (1.0 - share)
        rolling = (pit.broken(x, y, 9.7) - pit.rough / 2.0) * share
        ground = np.minimum(ground, ground + (pit.floor - pit.depth - ground) * share + broken + rolling)
    return ground


def under(f, x, y, CF, ground):
    """(where the bed under the rock goes down, `ground` for it): in the hollow (`CF` the field there) over a pit or a chasm, and wherever its broken
    sides have begun to fall, as low as its own floor ever comes. Under the solid rock beside it the bed stands at the ground's own height."""
    deep = np.zeros(np.shape(x), bool)
    for pit in on(f):
        fallen = (CF <= 0.0) & ((pit.off(x, y) <= 0.0) | (pit.into(x, y) > 0.0))
        ground = np.where(fallen, np.minimum(ground, pit.floor - pit.depth - pit.rough), ground)
        deep |= fallen
    return deep, ground


def in_black(f, v, tri):
    """Which triangles of the floor lie on the bed of a chasm: nothing is seen down there."""
    out = np.zeros(len(tri), bool)
    for pit in on(f):
        if pit.black:
            out |= ((pit.off(v[:, 0], -v[:, 2]) < pit.rough) & (v[:, 1] < pit.floor - pit.depth + pit.rough))[tri].all(axis=1)
    return out


def lit(f, x, y, h):
    """The share of its own colour the rock keeps at plan points at height `h`: whole at a chasm's lip and gone where its black bed begins (in_black()),
    so no edge shows between the two."""
    out = np.ones(np.shape(x))
    for pit in on(f):
        if pit.black:
            share = np.clip(1.0 - (pit.floor - h) / (pit.depth - pit.rough), 0.0, 1.0)
            out = np.where(pit.off(x, y) < pit.rough, np.minimum(out, share), out)
    return out
