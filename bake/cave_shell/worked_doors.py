"""Doorways cut in worked stone (worked.py): the outline of an opening's head, the reveals cut round it, and whether a leaf hung in it turns free of
the rock.

HEADS are the outlines the openings' records name (the window's `head`, way_records.framed_windows()), REVEAL and CLIP the cut stone round them. An
opening's plan is read in its own frame: x along the wall from its middle, z through the wall from the middle of its band."""
from __future__ import annotations

import itertools
from typing import NamedTuple

import numpy as np

ARCH_RISE = 0.655
ARCH_PARTS = 6
HEADS = {"square": ((0.0, 0.0), (1.0, 0.0)),
         "stepped": ((0.0, 0.0), (0.74, 0.0), (0.83, 0.275), (0.871, 0.29), (0.943, 0.55), (0.98, 0.575), (1.0, 0.58))}
REVEAL = ((0.0, 0.24), (0.12, 0.24), (0.20, 0.12), (0.36, 0.12), (0.44, 0.0))
REVEAL_OUT = 0.56
CLIP_FROM = 0.20
LINTEL = 0.02
LEAF_FREE = 0.08
LEAF_SHORT = 0.03
TURNS = 91
ROUND = 0.005


def outline(head, half):
    """[(x, how far under the crown)] of the right half of an opening's head, `half` its width to one side, from its middle to its jamb."""
    if head == "arch":
        out = np.sin(np.linspace(0.0, np.pi / 2.0, ARCH_PARTS + 1))
        return np.stack([out * half, ARCH_RISE * half * (1.0 - np.sqrt(np.maximum(1.0 - out * out, 0.0)))], axis=1)
    return np.array([(share * half, down) for share, down in HEADS[head]])


def head_of(window):
    return "square" if window.get("upright") else window.get("head", "arch")


def dropped(head, half, off):
    """How far under its crown an opening's head stands `off` its middle."""
    x, down = outline(head, half).T
    return np.interp(np.abs(off), x, down)


def hulled(points):
    """The corners of the right half of a head's `outline()` that nothing of it stands out past: the reveals run round these."""
    out = []
    for x, down in points.tolist():
        while len(out) > 1 and (out[-1][0] - out[-2][0]) * (down - out[-2][1]) <= (out[-1][1] - out[-2][1]) * (x - out[-2][0]):
            out.pop()
        out.append((x, down))
    return np.array(out)


class Doorway(NamedTuple):
    """An opening in a wall's face: its middle along the face, half its width, its crown over the floor, its head (HEADS) and the wall's height there."""
    at: float
    half: float
    top: float
    head: str
    tall: float

    @property
    def spring(self):
        return self.top - float(outline(self.head, self.half)[-1, 1])

    @property
    def round(self):
        """Whether the reveals go round the head: else the wall over it is too low for them and they end under a plain lintel."""
        return self.top + REVEAL_OUT <= self.tall + ROUND

    def planes(self):
        """[(a, b, c)] the lines round the opening, a * x + b * h + c units outside each, the widest at any point telling how far out it lies: the
        jambs, the head's own lines and, round a square head, the outer corners' (CLIP_FROM)."""
        sides = [(1.0, 0.0, -self.half), (-1.0, 0.0, -self.half)]
        if not self.round:
            return sides
        over = []
        right = hulled(outline(self.head, self.half))
        for (x0, d0), (x1, d1) in itertools.pairwise(right):
            long = np.hypot(x1 - x0, d1 - d0)
            if long < 1e-9 or x1 - x0 < 1e-6 * long:
                continue
            a, b = (d1 - d0) / long, (x1 - x0) / long
            c = -(a * x0 + b * (self.top - d0))
            over += [(a, b, c)] if a < 1e-9 else [(a, b, c), (-a, b, c)]
        if self.head == "square":
            over += [(side, 1.0, -(self.half + self.top) - CLIP_FROM) for side in (1.0, -1.0)]
        return sides + over

    def out(self, x, h):
        """How far points of the face lie outside the opening."""
        return np.maximum.reduce([a * (x - self.at) + b * h + c for a, b, c in self.planes()])

    def rim(self, x, h):
        """Whether points of the face lie on the opening's own line."""
        off = np.abs(x - self.at)
        under = self.top - dropped(self.head, self.half, off)
        return ((np.abs(off - self.half) < ROUND) & (h < self.spring + ROUND)) | ((off < self.half + ROUND) & (np.abs(h - under) < ROUND))

    def cut(self, x, h):
        """How deep the reveals stand in the stone at points of the face."""
        deep = np.interp(np.maximum(self.out(x, h), 0.0), *np.array(REVEAL).T)
        return deep if self.round else deep * np.clip((self.spring - h) / LINTEL, 0.0, 1.0)


class Leaf(NamedTuple):
    """A leaf shut in its opening: half its width, its two faces, its height, and the point it turns a quarter about, toward -z."""
    half: float
    near: float
    far: float
    tall: float
    hinge: tuple
    turn: float = np.pi / 2.0

    def at(self, angle, x, z):
        c, s = np.cos(angle), np.sin(angle)
        x, z = x - self.hinge[0], z - self.hinge[1]
        return self.hinge[0] + x * c - z * s, self.hinge[1] + x * s + z * c

    def mirrored(self):
        """The same leaf seen from the room across: it turns the other way about the jamb on its other hand."""
        return self._replace(near=-self.far, far=-self.near, hinge=(self.hinge[0], self.near + self.far - self.hinge[1]))


def timber(width, height, near, thick):
    """A hung leaf (way_lid.gd hang_own_leaf()): hinged at its room face, turning into the opening."""
    return Leaf(width / 2.0, -near, thick - near, height, (width / 2.0, -near), np.radians(80.0))


def slab(width, height, thick, on=0.0):
    """A moving slab (way_looks.gd hang_slab()): hinged at its far face, `on` the plane of its middle."""
    half = width / 2.0 - LEAF_SHORT
    return Leaf(half, on - thick / 2.0, on + thick / 2.0, height - LEAF_SHORT, (half, on + thick / 2.0))


def rebated(width, height, thick, face):
    """A moving slab hung before the face of its throat (at -`face`), turning about its edge there: nothing of it stands in the opening."""
    half = width / 2.0 - LEAF_SHORT
    return Leaf(half, -face - thick, -face, height - 2.0 * LEAF_SHORT, (half, -face))


def unfit(leaf, half, top, head, band, revealed=True):
    """{what: (units, at which turn in degrees)} where `leaf` does not fit an opening `half` wide to either side under a `top` high `head` in rock
    `band` deep either way of its middle: how deep it turns into the `jamb` or the `head`, and how much of the way it still stands in open (`way`)."""
    along, through = np.meshgrid(np.linspace(-leaf.half, leaf.half, 121), np.linspace(leaf.near, leaf.far, 13))
    out = {}
    for angle in np.linspace(0.0, leaf.turn, TURNS):
        x, z = leaf.at(angle, along, through)
        beside = np.abs(x) - half
        deep = band - (np.interp(np.maximum(beside, 0.0), *np.array(REVEAL).T) if revealed else 0.0) - np.abs(z)
        found = {"jamb": np.max(np.minimum(beside, deep)),
                 "head": np.max(np.where((beside <= 0.0) & (np.abs(z) < band), leaf.tall - top + dropped(head, half, x), 0.0))}
        for what, units in found.items():
            if units > ROUND and units > out.get(what, (0.0, 0.0))[0]:
                out[what] = (float(units), float(np.degrees(angle)))
    x, z = leaf.at(leaf.turn, along, through)
    stands = (np.abs(z) < band) & (np.abs(x) < half - ROUND)
    if stands.any():
        out["way"] = (float(half - x[stands].min()), float(np.degrees(leaf.turn)))
    return out


def reach(leaf):
    """How far from its hinge a turning leaf sweeps, LEAF_FREE past its corners: what a wall's relief and a room's things keep off."""
    corners = [(x, z) for x in (-leaf.half, leaf.half) for z in (leaf.near, leaf.far)]
    return max(float(np.hypot(x - leaf.hinge[0], z - leaf.hinge[1])) for x, z in corners) + LEAF_FREE
