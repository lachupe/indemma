"""Doorways cut in worked stone (worked.py): the outline of an opening's head, and the reveals cut round it.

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
CLIP_FROM = 0.24
LINTEL = 0.02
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
        """Whether points of an opening's sides and head, read on its face, are its stone: behind the face its head rises with the floor under it."""
        off = np.abs(x - self.at)
        under = self.top - dropped(self.head, self.half, off)
        return ((np.abs(off - self.half) < ROUND) & (h < self.spring + ROUND)) | ((off < self.half + ROUND) & (h > under - ROUND))

    def cut(self, x, h):
        """How deep the reveals stand in the stone at points of the face."""
        deep = np.interp(np.maximum(self.out(x, h), 0.0), *np.array(REVEAL).T)
        return deep if self.round else deep * np.clip((self.spring - h) / LINTEL, 0.0, 1.0)
