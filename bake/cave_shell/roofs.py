"""The roof of rock cut by tools: it climbs from the walls in broad planes, here steep and there slow, to an uneven crown of flat faces, large
and small. The mesh's roof_field() adds rise() to the plain roof, so all that hangs from it or closes under it stands at the same height, and
blocks.cut() lays the edges of the ceiling along the same faces (Roof). It climbs over the plain roof; where a room above leaves it no
rock to climb into (by DOWN at most), and under a height the words give, it comes down toward the walls instead. Rock that is natural, a ceiling smooth by its
words, a vault and the roof by an opening stay as they were."""
from __future__ import annotations

import numpy as np

from bake.cave_shell import field as fields
from bake.cave_shell import isles, relief
from bake.shared.grid import LEVEL_HEIGHT
from bake.shared.noise import value_noise

CLIMB = 1.1               # units a roof climbs from its walls to its crown
SHOULDER = (0.9, 3.6)     # units in from the wall over which it does, the steepest place and the slowest
SHOULDER_SIZE = 5.5       # units from a steep place to a slow one
FACE = 0.7                # units between the deepest face of a roof and the farthest out
HEAD, HEAD_IN = 0.15, 2.8  # the share of FACE at the walls' heads, and units in from them over which it grows to the whole
DOWN = 0.9                # units a roof with no rock over it comes down at most
TOLD_DOWN = 0.25          # share of a told height (told_at()) its roof comes down at most
CLEAR = 3.0               # units it leaves over the floor, where there were so many
SWELL, SWELL_SIZE = 0.6, 11.0   # units the crown of a wide hall wanders, and from one swell to the next
SWELL_IN = (3.0, 7.0)     # units in from the walls where the swell begins, and where it is whole
SIZES = (np.array([4.6, 4.6, 4.6]), np.array([2.3, 2.3, 2.3]))   # as relief.SIZES
STANDS = (1.0, 0.3)       # as relief.STANDS
OPENING_OVER, OWN_OVER = 3.0, 5.0   # as relief.OPENING_OVER and OWN_OVER: the roof comes down slowly to a plain one
ARCH_NEAR, ARCH_OVER = 1.0, 2.0   # units off an arch over a way or a vault (by_arches()) the roof stays plain, and over which it then climbs whole
LOW, LEAST = (2.6, 3.5), 0.12   # units from floor to roof under which a room is a low place, the lowest and a plain passage's; what it keeps
PAST = 2.0                # units past the hollow the roof is read at


def climbs(f):
    """How much of their climb the roofs of the storey's rooms make, a number a room: as its words tell (relief.roof_strength()), less in a room lower
    than LOW, which keeps its LEAST share so that it stays the low place it is."""
    def make():
        from bake.cave_shell import mesh
        tall = np.array([mesh.room_height(f.place, r) for r in f.members])
        return np.array([relief.roof_strength(r) for r in f.members]) * np.clip((tall - LOW[0]) / (LOW[1] - LOW[0]), LEAST, 1.0)

    return f.kept("roof_climbs", make)


def shares(f, x, y, depth):
    """How much of its climb the roof keeps at plan points `depth` units in from the walls, 0 to 1."""
    out = np.zeros(len(x))
    if f.place.plain_walls or not any(relief.roof_strength(r) for r in f.members):
        return out
    near = np.flatnonzero(depth > -PAST)
    if len(near):
        out[near] = np.clip(relief.depth_at(f, x[near], y[near], climbs(f), OWN_OVER), 0.0, 1.0)
        near = near[out[near] > 0.0]
    if len(near):
        out[near] *= relief.calm(f, x[near], y[near], OPENING_OVER) * by_arches(f, x[near], y[near])
    return out


def by_arches(f, x, y):
    """0 where the walls themselves close to an arch over a way from room to room (fields.throats()): a roof climbing there
    stood as a slit over the arch; and under a vault or a hall's one crown, each a roof of its own (space.Dome, isles.crowned()). It begins ARCH_NEAR units off them."""
    boxes = [box for _across, box in f.kept("throats", lambda: fields.throats(f.place, f.storey))]
    hall = [np.maximum(-isles.within(held.outline, x, y), 0.0) for held in isles.of(f) if held.rise]
    boxes += [dome.box for dome in f.place.domes if dome.storey == f.storey]
    off = np.min([np.full(len(x), np.inf), *hall, *(fields.outline_rect(x, y, *box) for box in boxes)], axis=0)
    return np.clip((off - ARCH_NEAR) / ARCH_OVER, 0.0, 1.0)


def told_at(f, x, y):
    """1 where a room's words or a hand give the height of its ceiling (Room.ceiling), 0 elsewhere, blended where two such rooms meet: that is
    the height of the crown, and the roof comes down from it toward the walls."""
    return np.clip(relief.depth_at(f, x, y, np.array([1.0 if r.ceiling > 0.0 and not r.unseen else 0.0 for r in f.members]), OWN_OVER), 0.0, 1.0)


def climbed(x, y, depth):
    """(units the smooth part of the roof stands over its walls' heads at plan points `depth` in from them, whether on the shoulder)."""
    spot = np.clip(value_noise(x / SHOULDER_SIZE + 17.3, y / SHOULDER_SIZE - 4.1) * 1.6 - 0.3, 0.0, 1.0)
    over = SHOULDER[0] + (SHOULDER[1] - SHOULDER[0]) * spot
    swell = np.clip((depth - SWELL_IN[0]) / (SWELL_IN[1] - SWELL_IN[0]), 0.0, 1.0) * value_noise(x / SWELL_SIZE - 9.2, y / SWELL_SIZE + 3.3)
    return CLIMB * np.clip(depth / over, 0.0, 1.0) + SWELL * swell, depth < over


class Roof(relief.Faced):
    """The faces of the storey's roof over the plan points `x`, `y` and all between them: the third number of a point is the plain roof's."""

    def __init__(self, f, x, y):
        self.f, self.level = f, f.storey * LEVEL_HEIGHT
        self.blocks = relief.Blocks(self.flat(x, y), SIZES, STANDS) if len(x) else None

    def flat(self, x, y):
        return np.stack([x, y, np.full(len(x), self.level)], axis=1)

    def read(self, x, y, depth, share=None):
        """(the face each plan point `depth` units in from the walls lies on, units its roof climbs over the plain one with rock enough there)."""
        share = shares(self.f, x, y, depth) if share is None else share
        face, up = np.full(len(x), -1, np.int64), np.zeros(len(x))
        on = np.flatnonzero(share > 0.0)
        if len(on):
            own, deep = self.blocks.faces(self.flat(x[on], y[on]))
            smooth, shoulder = climbed(x[on], y[on], depth[on])
            face[on] = own * 2 + shoulder
            up[on] = share[on] * (smooth + FACE * deep * (HEAD + (1.0 - HEAD) * np.clip(depth[on] / HEAD_IN, 0.0, 1.0)))
        return face, up

    def faces(self, at):
        face, up = self.read(at[:, 0], at[:, 1], -self.f(at[:, 0], at[:, 1]))
        return face, up / FACE

    def between(self, p, q):
        """As Faced.between(); how far in from the walls a point lies is read at the two ends alone, along so short an edge it runs even."""
        start, end = (-self.f(row[:, 0], row[:, 1]) for row in (p, q))
        ends = np.maximum(shares(self.f, p[:, 0], p[:, 1], start), shares(self.f, q[:, 0], q[:, 1], end))
        return lambda at, mid: self.read(at[:, 0], at[:, 1], start + (end - start) * mid, ends)[0]


def fitted(up, share, room, down):
    """The climbs `up` of a roof that keeps `share` of its own under `room` units of rock: flatter where they are fewer, and come down as far
    as they lack, by `down` at most."""
    most, rock = np.maximum(share * (CLIMB + SWELL + FACE), 1e-9), np.maximum(room, 0.0)
    less = np.minimum((rock + down) / most, 1.0)
    return up * less - np.maximum(most * less - rock, 0.0)


def rise(f, px, py, F, roof, limit, floor=None):
    """Units the roof stands over the plain one, `roof`, at plan points of any shape, `F` the hollow there (negative inside), `limit` the
    height the rock over it ends at (mesh.roof_limit()), `floor` the ground's there, if it is known."""
    from bake.cave_shell import mesh
    px, py, F, roof, limit = np.broadcast_arrays(*(np.asarray(row, float) for row in (px, py, F, roof, limit)))
    x, y, depth, out = px.ravel(), py.ravel(), -F.ravel(), np.zeros(px.size)
    share = shares(f, x, y, depth)
    on = np.flatnonzero(share > 0.0)
    if len(on):
        x, y, share, plain = x[on], y[on], share[on], roof.ravel()[on]
        most, told = share * (CLIMB + SWELL + FACE), told_at(f, x, y)
        room = np.minimum(limit.ravel()[on] - plain, most) * (1.0 - told)
        down = DOWN * share + np.maximum(most - DOWN * share, 0.0) * told
        tight = np.flatnonzero(room < most)
        if len(tight):
            ground = mesh.heights(f, x[tight], y[tight])[0] if floor is None else np.broadcast_to(floor, px.shape).ravel()[on][tight]
            over = plain[tight] - ground
            down[tight] = np.clip(over - CLEAR, 0.0, np.minimum(down[tight], np.maximum(over * TOLD_DOWN, DOWN * share[tight])))
        out[on] = fitted(Roof(f, x, y).read(x, y, depth[on], share)[1], share, room, down)
    return out.reshape(px.shape)
