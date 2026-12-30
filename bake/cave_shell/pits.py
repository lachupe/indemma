"""A hollow sunk in a cave's floor, and all the shell makes of it: a pit in one room (one hand row a room, data/cave_shell_pilot.json `pits`: at,
units east and north of the room's middle, radius or an oval's two half-axes and its turn, depth, and where the text says the ground
runs down to it, a bank) or a chasm beside several
(chasms.py). The hollow opens over it, the floor falls to its own over steep broken sides, and nothing grows in it or on its rim. What
stands in the room reads the drawn floor, so it follows a pit by itself."""
from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from bake.cave_shell.space import PLAN_MOST, WALK_CLEAR
from bake.cave_shell.untangle import areas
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
ON_AXIS = 1e-6
NEWTON_MOST, NEWTON_LEAST = 60, 1e-10
BANK_STEEPEST = 0.15
BANK_ROUGHEST = 0.12
BANK_GRAIN = 1.3
FLAT_EASE = 1.0
WATER_POINTS = 48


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
class Bank:
    """Ground that runs down to a pit over `wide` units, `fall` lower at its rim, broken `rough` up and down, but for one flat place of
    radius `flat` at the rim, toward `toward` radians from east to north."""
    wide: float
    fall: float
    rough: float
    toward: float
    flat: float


@dataclass(frozen=True)
class Pit(Sunk):
    """One pit in a room's floor: an oval of two half-axes, the first turned `turn` radians from east to north; round where they are equal."""
    room: str
    radii: tuple
    turn: float = 0.0
    bank: Bank | None = None
    half: tuple = ()
    mid: tuple = ()
    water: float = 0.0

    @property
    def flat_middle(self):
        """The plan point of the bank's flat place: against the rim."""
        east, north = np.cos(self.bank.toward - self.turn), np.sin(self.bank.toward - self.turn)
        out = 1.0 / np.hypot(east / self.radii[0], north / self.radii[1]) + self.bank.flat
        return self.x + out * np.cos(self.bank.toward), self.y + out * np.sin(self.bank.toward)

    def banked(self, f, x, y, ground, over):
        """`ground` run down to the rim: level on the walking lines, within its own room and on the flat place."""
        inside = np.maximum(np.abs(x - self.mid[0]) - self.half[0], np.abs(y - self.mid[1]) - self.half[1])
        share = np.clip(1.0 - self.off(x, y) / self.bank.wide, 0.0, 1.0)
        share = share * share * (3.0 - 2.0 * share) * f.clearance(x, y) * np.clip(-inside / FLAT_EASE, 0.0, 1.0)
        level = self.floor + over
        rough = 2.0 * self.bank.rough * (value_noise(x / BANK_GRAIN + self.x, y / BANK_GRAIN - self.y) - 0.5)
        ground = ground + (level - self.bank.fall * share + rough - ground) * np.clip(2.0 * share, 0.0, 1.0)
        at = self.flat_middle
        flat = np.clip((self.bank.flat + FLAT_EASE - np.hypot(x - at[0], y - at[1])) / FLAT_EASE, 0.0, 1.0)
        return ground + (level - self.bank.fall - ground) * flat

    @property
    def round(self):
        return self.radii[0] == self.radii[1]

    @property
    def reach(self):
        """How far it reaches east and north of its middle."""
        if self.round:
            return self.radii
        (a, b), east, north = self.radii, np.cos(self.turn), np.sin(self.turn)
        return float(np.hypot(a * east, b * north)), float(np.hypot(a * north, b * east))

    def off(self, x, y):
        """The distance to the pit's rim, negative over the pit."""
        dx, dy = x - self.x, y - self.y
        if self.round:
            return np.hypot(dx, dy) - self.radii[0]
        east, north = np.cos(self.turn), np.sin(self.turn)
        return oval_off(dx * east + dy * north, dy * east - dx * north, *self.radii)

    def hollow(self, x, y):
        """The field of the hollow over it: the pit and the walk round it."""
        return self.off(x, y) - WALK_CLEAR


def oval_off(along, across, a, b):
    """The distance from points to an oval with half-axes `a` along and `b` across, negative inside it. The nearest point of the oval is
    (r * u / (t + r - 1), v / t) for the root t of a falling, hollow curve (r: the axes' squared ratio), found by Newton's steps from below."""
    u, v = np.broadcast_arrays(np.abs(np.asarray(along, float)), np.abs(np.asarray(across, float)))
    if a < b:
        u, v, a, b = v, u, b, a
    shape = u.shape
    u, v = u.ravel(), np.maximum(v.ravel(), ON_AXIS)
    ratio = (a / b) ** 2
    p, q = ratio * u / a, v / b
    t = np.maximum(q, p - ratio + 1.0)
    todo = np.arange(len(t))
    for _ in range(NEWTON_MOST):
        far, near = p[todo] / (t[todo] + ratio - 1.0), q[todo] / t[todo]
        step = (far * far + near * near - 1.0) / (2.0 * (far * far / (t[todo] + ratio - 1.0) + near * near / t[todo]))
        t[todo] += step
        todo = todo[step > NEWTON_LEAST * t[todo]]
        if not len(todo):
            break
    away = np.hypot(ratio * u / (t + ratio - 1.0) - u, v / t - v)
    return np.where((u / a) ** 2 + (v / b) ** 2 < 1.0, -away, away).reshape(shape)


def bank_of(key, row):
    """The bank a pit's row tells: {wide, fall, rough, flat: {toward (degrees from east to north), radius}}."""
    try:
        wide, fall, rough = (float(row[name]) for name in ("wide", "fall", "rough"))
        toward, flat = float(row["flat"]["toward"]), float(row["flat"]["radius"])
    except (KeyError, TypeError, ValueError) as error:
        raise ValueError("pit in %s: its bank wants wide, fall, rough and flat {toward, radius}" % key) from error
    if wide <= 0.0 or not 0.0 < fall <= wide * BANK_STEEPEST or not 0.0 <= rough <= BANK_ROUGHEST:
        raise ValueError("pit in %s: its bank falls %.2f over %.2f, %.2f rough: too steep or too rough to walk" % (key, fall, wide, rough))
    if not 0.0 < 2.0 * flat <= wide:
        raise ValueError("pit in %s: the flat place of radius %.2f does not fit its bank" % (key, flat))
    return Bank(wide, fall, rough, float(np.radians(toward)), flat)


def pits_of(rooms, lines, climbs, told):
    """The pits of the frame's `rooms` as `told` (room -> {at, radius, turn, depth, bank}: `radius` one number, or an oval's two half-axes
    and its `turn` in degrees; `bank` as bank_of() reads it). A pit and the walk round it lie inside its room's hollow and off every walking line
    (`lines`: room -> its straight pieces), in a cave room without a way up or down (`climbs`) and with no room under it."""
    out = []
    for key, row in sorted(told.items()):
        room = rooms.get(key)
        if room is None:
            continue
        if not room.shell or room.wet or key in climbs:
            raise ValueError("pit in %s: it wants a dry cave room without a way up or down" % key)
        (east, north), depth = row["at"], float(row["depth"])
        radii = tuple(float(size) for size in np.broadcast_to(row["radius"], 2))
        bank = bank_of(key, row["bank"]) if "bank" in row else None
        pit = Pit(room.storey, room.centre[0] + east, room.centre[1] + north, room.floor, depth, key, radii, float(np.radians(row.get("turn", 0.0))),
                  bank, tuple(room.half), tuple(room.centre), float(row.get("water", 0.0)))
        if depth <= 0.0 or min(radii) <= pit.run + pit.rough:
            raise ValueError("pit in %s: radius %.2f, depth %.2f leave no floor in it" % (key, min(radii), depth))
        if any(abs(at) + reach + WALK_CLEAR > half * PLAN_MOST + SLACK for at, reach, half in zip((east, north), pit.reach, room.half, strict=True)):
            raise ValueError("pit in %s: with the walk round it, it leaves the room" % key)
        if any(pit.line_off(line) < WALK_CLEAR - SLACK for line in lines.get(key, ())):
            raise ValueError("pit in %s: it cuts the walk to a way" % key)
        for other in rooms.values():
            near = all(abs(at - to) < reach + half - SLACK for at, to, reach, half in zip((pit.x, pit.y), other.centre, pit.reach, other.half, strict=True))
            if near and -depth - pit.rough - LEVEL_HEIGHT < (other.storey - room.storey) * LEVEL_HEIGHT < 0.0:
                raise ValueError("pit in %s: room %s lies under it" % (key, other.id))
        rim = bank.fall + bank.rough if bank else 0.0
        if "water" in row and not rim < pit.water < depth:
            raise ValueError("pit in %s: its water, %.2f down, wants to lie under its rim (%.2f) and over its floor (%.2f)" % (key, pit.water, rim, depth))
        out.append(pit)
    return out


def on(f):
    """The pits and chasms of the storey field `f`."""
    return [pit for pit in f.place.pits if pit.storey == f.storey]


def rings(f):
    """(x, y, radius) of the hollow over each round pit: the pit and the walk round it."""
    return [(pit.x, pit.y, pit.radii[0] + WALK_CLEAR) for pit in on(f) if isinstance(pit, Pit) and pit.round]


def ovals(f):
    """The fields of the hollow over each pit that is not round."""
    return [pit.hollow for pit in on(f) if isinstance(pit, Pit) and not pit.round]


def waters(f, over):
    """[[[x, height, z]]] the face of each pit's water on the storey, `water` under its own room's floor (`over` it): the pit's oval, whose edge the
    ground round the hollow hides."""
    out = []
    at = np.linspace(0.0, 2.0 * np.pi, WATER_POINTS, endpoint=False)
    for pit in on(f):
        if isinstance(pit, Pit) and pit.water:
            along, across = pit.radii[0] * np.cos(at), pit.radii[1] * np.sin(at)
            x = pit.x + along * np.cos(pit.turn) - across * np.sin(pit.turn)
            y = pit.y + along * np.sin(pit.turn) + across * np.cos(pit.turn)
            out.append([[round(float(a), 3), round(float(pit.floor + over - pit.water), 3), round(float(-b), 3)] for a, b in zip(x, y, strict=True)])
    return out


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


def edged(f, tri, x, y, free):
    """The floor's points with those next to one of those lines drawn onto it: a steep side cut across by the mesh's own grid stood up
    as a row of teeth. Of each edge of `tri` that crosses a line only the end nearer to it moves, so that a cell keeps a corner off the line,
    and only the `free` points do: the rest are the walls'."""
    for pit in on(f):
        for line in pit.drawn:
            into = pit.into(x, y) - line
            east = (pit.into(x + SLOPE, y) - pit.into(x - SLOPE, y)) / (2.0 * SLOPE)
            north = (pit.into(x, y + SLOPE) - pit.into(x, y - SLOPE)) / (2.0 * SLOPE)
            size = np.maximum(east * east + north * north, SLACK)
            away = np.abs(into) / np.sqrt(size)
            moved = free & nearer_ends(tri, into) & (away < EDGED)
            x, y = upright(tri, (x, y), (x - into * east / size, y - into * north / size), moved, away)
    return x, y


def nearer_ends(tri, into):
    """Whether each point is the end nearer the line of an edge of `tri` that crosses it (`into`: how far past the line each point lies)."""
    ends = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
    ends = ends[into[ends[:, 0]] * into[ends[:, 1]] < 0.0]
    out = np.zeros(len(into), bool)
    out[ends[np.arange(len(ends)), np.abs(into[ends]).argmin(axis=1)]] = True
    return out


def upright(tri, start, goal, moved, away):
    """(x, y): the points of `start`, the `moved` ones at `goal`, but for those that would turn a cell of `tri` over or flatten it: of each
    such cell the moved corner that came from farthest off (`away`) goes back, until none is left. A cell already turned at `start` is not asked."""
    (x, y), moved = start, moved.copy()
    was = areas(x[tri], y[tri]) > 0.0
    while True:
        to_x, to_y = np.where(moved, goal[0], x), np.where(moved, goal[1], y)
        cells = tri[was & (areas(to_x[tri], to_y[tri]) <= 0.0)]
        if not len(cells):
            return to_x, to_y
        farthest = np.where(moved[cells], away[cells], -1.0).argmax(axis=1)
        moved[cells[np.arange(len(cells)), farthest]] = False


def sunk(f, x, y, ground, over):
    """`ground` with the storey's pits and chasms sunk in it: worn down to its own room's floor (`over` it) at each rim, so no hump hides the drop, whole from
    the walk's width off it; the hollow's own floor at the foot of its sides, the rock of both broken up and down."""
    for pit in on(f):
        if isinstance(pit, Pit) and pit.bank:
            ground = pit.banked(f, x, y, ground, over)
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
