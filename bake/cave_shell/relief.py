"""The faces of rock cut by tools: which rooms have them and how deep (strength(), depth_at()), how much of them an opening leaves (calm()),
and the blocks whose faces they are (Blocks). The walls (blocks.py) and the roof (roofs.py) both read them here."""
from __future__ import annotations

from typing import NamedTuple

import numpy as np

from bake.cave_shell import field as fields
from bake.cave_shell import isles, mouths, openings, pits, tone
from bake.shared.noise import cell_hash, value_noise

BARE = ("", "hewn", *tone.ROCKS.values())
SIZES = (np.array([3.4, 3.4, 2.6]), np.array([1.9, 1.9, 1.4]))   # units from one large block to the next, and from one small one, along and up
STANDS = (1.0, 0.55)      # share of the places of each size where a block stands
OUT = ((0.0, 0.8), (0.3, 1.0))   # how far a block of each size stands out of the deepest rock, least and most, a share of the depth
HALF = ((0.42, 0.72), (0.34, 0.58))   # a block's half size as a share of SIZES, least and most
JITTER = 0.7
FRACTURE = np.array([7.5, 7.5, 5.5])   # units from one group of blocks that broke along the same planes to the next
ACROSS, TURNED = 0.35, 0.4   # share of a group's blocks that broke along its other plane, which leans the opposite way, and how far one is turned, radians
SIDE = 0.4                # units over which a block's side falls the whole depth
OPENING_NEAR, OPENING_OVER = 1.0, 1.0
OWN_OVER = 1.5            # units past the middle between a room with faces and one without over which they reach their depth
NEIGHBOURS = np.array(list(np.ndindex(3, 3, 3))) - 1


def turned(yaw, pitch):
    c, s, u, w = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch)
    return np.array([[c, -s, 0.0], [s, c, 0.0], [0.0, 0.0, 1.0]]) @ np.array([[1.0, 0.0, 0.0], [0.0, u, -w], [0.0, w, u]])


LATTICE = turned(0.61, 0.13)


def strength(room):
    """How deep the faces of a room's rock are cut: its finish's Finish.block, none where its walls are no bare rock (tone.surface_of())
    or its words make them smooth (tone.mark_of_text())."""
    if tone.surface_of(room) not in BARE or tone.mark_of_text(room.name, room.desc) == "smooth":
        return 0.0
    return fields.FINISHES[room.form].block


def roof_strength(room):
    """How much of its climb a room's roof makes (roofs.rise()): its finish's Finish.climb, none where its walls are no bare rock or words of
    its ceiling make that smooth (tone.smooth_ceiling()); smooth walls alone tell nothing of it."""
    return 0.0 if tone.surface_of(room) not in BARE or tone.smooth_ceiling(room.desc) else fields.FINISHES[room.form].climb


def off_openings(f, px, py):
    """Units from plan points to the nearest opening, way's end, shaft or pit, whose edges other pieces meet."""
    lines = [*getattr(f, "openings", []), *getattr(f, "unwalled", []), *getattr(f, "way_ends", [])]
    lines += [side for side, _windows, _half in getattr(f, "necks", [])]
    lines += [side for _step, side, _built, _ways in fields.closing_rows(f.place, f.storey)] + mouths.lines(f)
    near = np.minimum(np.abs(f.shaft(px, py)), np.abs(pits.off(f, px, py)))
    return np.minimum(near, f.near_lines(px, py, lines)) if lines else near


def calm(f, px, py, over=OPENING_OVER):
    """How much of the faces' depth is kept at plan points, 0 to 1: none by an opening (off_openings()), the whole `over` units farther out."""
    return np.clip((off_openings(f, px, py) - OPENING_NEAR) / over, 0.0, 1.0) * openings.calm(isles.of(f), px, py)


def depth_at(f, px, py, deep=None, over=OWN_OVER):
    """How deep faces may be cut at plan points: the nearest rooms' strength(), blended over a few units, and none where a room without faces
    lies as near as one with them, coming in `over` units from there. `deep`: other depths, a number a room."""
    deep = np.array([strength(r) for r in f.members]) if deep is None else deep
    if not (deep > 0.0).any():
        return np.zeros(np.shape(px))

    def share(x, y):
        apart = f.apart(x, y)
        weights = 1.0 / (apart ** 4 + 1.0)
        cut = np.min(apart[deep > 0.0], axis=0)
        plain = np.min(apart[deep == 0.0], axis=0) if (deep == 0.0).any() else np.full(len(x), np.inf)
        return (weights * deep[:, None]).sum(axis=0) / weights.sum(axis=0) * np.clip((plain - cut) / over, 0.0, 1.0)
    return fields.in_blocks(share, px, py)


class Lean(NamedTuple):
    """How the blocks' faces lean: the degrees of most and of the few steep ones (least, most), the share of steep ones, how much of the lean is
    up and down (least, most, of 1), the depth in units the degrees are meant for, and the share of it a face may take from edge to edge."""
    most: tuple
    steep: tuple
    rare: float
    upright: tuple
    depth: float
    budget: float
    middle: float


WALL_LEAN = Lean((8.0, 14.0), (15.0, 19.0), 0.1, (0.55, 0.9), 0.6, 1.6, 0.35)


MINERAL, MINERAL_RARE, RARE = 0.06, 0.1, 0.08   # how much lighter or darker a face's stone is at most, the same of the few that differ more, and their share
OWN = 0.4                 # share of that which is the face's own; the rest it has with the blocks it broke with


def minerals(middle, pick):
    """How much lighter (over 0) or darker each block's stone is, a share of its light: near that of its whole group (FRACTURE)."""
    group = np.floor(middle / FRACTURE).astype(np.int64)
    shared = cell_hash(group[:, 0], group[:, 1], group[:, 2] * 32 + 7919 + 2)
    both = np.clip(2.6 * ((1.0 - OWN) * shared + OWN * pick[:, 0] - 0.5), -1.0, 1.0)
    return np.where(pick[:, 1] < RARE, MINERAL_RARE * np.sign(both), MINERAL * both)


def leans(middle, half, pick, lean):
    """(how the blocks' faces lean, a share of the depth a unit along each axis, how far each rises from its middle to its corner): the blocks of a
    group lean along its one plane or the opposite one, and a wide face less than its degrees, so that it keeps within its share of the depth."""
    group = np.floor(middle / FRACTURE).astype(np.int64)
    bearing, up = (cell_hash(group[:, 0], group[:, 1], group[:, 2] * 32 + 7919 + n) for n in range(2))
    opposite = np.where(pick[:, 0] < ACROSS, -1.0, 1.0)
    bearing = 2.0 * np.pi * bearing + TURNED * 2.0 * (pick[:, 1] - 0.5)
    rise = lean.upright[0] + (lean.upright[1] - lean.upright[0]) * pick[:, 2]
    level = np.sqrt(1.0 - rise ** 2) * opposite
    way = np.stack([np.cos(bearing) * level, np.sin(bearing) * level, rise * np.where(up < 0.5, -opposite, opposite)], axis=1)
    steep = pick[:, 3] < lean.rare
    share = np.where(steep, pick[:, 3] / lean.rare, (pick[:, 3] - lean.rare) / (1.0 - lean.rare))
    low, high = (np.where(steep, lean.steep[n], lean.most[n]) for n in range(2))
    way *= (np.tan(np.radians(low + (high - low) * share)) / lean.depth)[:, None]
    corner = (np.abs(way) * half).sum(axis=1)
    fits = np.minimum(1.0, lean.budget / 2.0 / np.maximum(corner, 1e-9))
    return way * fits[:, None], corner * fits


class Faced:
    """A surface of faces, read at points (x, y, height) by faces(): (the face each lies on, how deep it lies there, 0 to 1)."""

    def between(self, _p, _q):
        """The face that points `at` lie on, each a share `mid` of the way from one of `p` to one of `q`: asked for as (at, mid)."""
        return lambda at, _mid: self.faces(at)[0]

    def crossing(self, p, q, own):
        """Units from `p` toward `q` at which the face `own` of `p` ends."""
        lo, hi = np.zeros(len(p)), np.ones(len(p))
        lies = self.between(p, q)
        for _ in range(6):
            mid = (lo + hi) / 2.0
            still = lies(p + (q - p) * mid[:, None], mid) == own
            lo, hi = np.where(still, mid, lo), np.where(still, hi, mid)
        return (lo + hi) / 2.0 * np.linalg.norm(q - p, axis=1)


class Blocks(Faced):
    """The blocks standing in the rock round the points `at` (x, y, height): a jittered lattice of large ones and one of small ones, each a
    box with a leaning face and falling sides. The rock's surface is the one that stands out farthest."""

    def __init__(self, at, sizes=SIZES, stands=STANDS, lean=WALL_LEAN):
        self.rows = []
        q = at @ LATTICE
        for k, size in enumerate(sizes):
            low = np.floor(q.min(axis=0) / size).astype(np.int64) - 3
            span = np.floor(q.max(axis=0) / size).astype(np.int64) + 4 - low
            cell = np.stack(np.unravel_index(np.arange(span.prod()), span), axis=1) + low
            pick = np.stack([cell_hash(cell[:, 0], cell[:, 1], cell[:, 2] * 32 + k * 16 + n) for n in range(14)], axis=1)
            out = OUT[k][0] + (OUT[k][1] - OUT[k][0]) * pick[:, 0]
            half = (HALF[k][0] + (HALF[k][1] - HALF[k][0]) * pick[:, 1:4]) * size
            middle = (cell + 0.5 + JITTER * (pick[:, 5:8] - 0.5)) * size
            way, corner = leans(middle, half, pick[:, 8:12], lean)
            off = np.minimum(corner, lean.middle)
            out = off + (1.0 - 2.0 * off) * out
            self.rows.append((size, low, span, np.where(pick[:, 4] < stands[k], out, -9.0), middle, half, way, minerals(middle, pick[:, 12:14])))

    def faces(self, at):
        """(the face each of the points lies on, how deep it lies there: 0 the farthest out, 1 the deepest)."""
        q = at @ LATTICE
        q = q + 0.7 * (np.stack([value_noise(q[:, 1] / 5.3 + 4.1, q[:, 2] / 4.1), value_noise(q[:, 2] / 4.3 - 8.2, q[:, 0] / 5.1),
                                 value_noise(q[:, 0] / 4.7, q[:, 1] / 5.9 + 2.7)], axis=1) - 0.5)
        best, face = np.full(len(q), -np.inf), np.zeros(len(q), np.int64)
        for k, (size, low, span, out, middle, half, lean, _tone) in enumerate(self.rows):
            base = np.floor(q / size).astype(np.int64) - low
            for step in NEIGHBOURS:
                i, j, h = (base + step).T
                of = (i * span[1] + j) * span[2] + h
                off = q - middle[of]
                past = np.abs(off) - half[of]
                axis = np.argmax(past, axis=1)
                over = past[np.arange(len(q)), axis]
                stands = out[of] + (off * lean[of]).sum(axis=1) - np.maximum(over, 0.0) / SIDE
                side = np.where(over > 0.0, 1 + 2 * axis + (off[np.arange(len(q)), axis] > 0.0), 0)
                closer = stands > best
                best = np.where(closer, stands, best)
                face = np.where(closer, (of * 7 + side) * 2 + k, face)
        return face, 1.0 - np.clip(best, 0.0, 1.0)

    def tones(self, at):
        """How much lighter or darker the stone is at each of the points (minerals()): one tone over a whole block, its sides too."""
        face = self.faces(at)[0]
        size, block = face % 2, face // 14
        return np.where(size == 0, self.rows[0][-1][np.where(size == 0, block, 0)], self.rows[1][-1][np.where(size == 1, block, 0)])
