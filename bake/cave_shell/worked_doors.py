"""Doorways cut in worked stone (worked.py): the outline of an opening's head, and the reveals cut round it.

OUTLINES are the heads of the frames' models as measured, (units from the middle, units under the crown) at the model's own width; HEADS the plain ones an
opening's record names (the window's `head`, way_records.framed_windows()), ARCH_RISE the round head nothing tells more of, REVEAL and CLIP the cut stone. An
opening's plan is read in its own frame: x along the wall from its middle, z through the wall from the middle of its band."""
from __future__ import annotations

import itertools
from typing import NamedTuple

import numpy as np

ARCH_RISE = 0.655
ARCH_PARTS = 6
HEADS = {"square": ((0.0, 0.0), (1.0, 0.0)),
         "stepped": ((0.0, 0.0), (0.74, 0.0), (0.83, 0.275), (0.871, 0.29), (0.943, 0.55), (0.98, 0.575), (1.0, 0.58))}
OUTLINES = {
    "house_parts/hewn/gate":
    ((0.0, 0.0), (0.26, 0.018), (0.49, 0.062), (0.755, 0.152), (0.96, 0.268), (1.215, 0.498), (1.285, 0.593), (1.375, 0.803)),
    "house_parts/dwarven/gate-cave":
    ((0.0, 0.0), (0.24, 0.0), (0.585, 0.107), (0.995, 0.368), (1.27, 0.763), (1.35, 1.118)),
    "house_parts/dwarven/gate-hewn":
    ((0.0, 0.0), (0.24, 0.0), (0.585, 0.107), (0.995, 0.368), (1.27, 0.763), (1.35, 1.118)),
    "house_parts/dwarven/gate-cave-rock":
    ((0.0, 0.0), (0.175, 0.0), (0.435, 0.107), (0.745, 0.378), (0.94, 0.758), (1.0, 1.103)),
    "house_parts/old_stone/gate":
    ((0.0, 0.0), (0.33, 0.027), (0.615, 0.107), (0.875, 0.238), (1.07, 0.393), (1.255, 0.618), (1.365, 0.858), (1.4, 1.053)),
    "house_parts/elven/gate-wide":
    ((0.0, 0.0), (0.276, 0.153), (0.562, 0.363), (0.928, 0.758), (1.139, 1.093), (1.234, 1.303), (1.325, 1.583), (1.4, 1.963)),
    "house_parts/rivendell/gate":
    ((0.0, 0.0), (0.255, 0.198), (0.555, 0.553), (0.735, 0.913), (0.85, 1.403)),
    "house_parts/dwarven/gate":
    ((0.0, 0.0), (0.36, 0.0), (0.445, 0.152), (0.56, 0.212), (0.58, 0.288), (0.75, 0.348)),
    "house_parts/dwarven/gate-ruined":
    ((0.0, 0.0), (0.335, 0.0), (0.43, 0.113), (0.535, 0.163), (0.555, 0.238), (0.725, 0.298)),
    "house_parts/dwarven/gate-wide":
    ((0.0, 0.0), (1.035, 0.0), (1.145, 0.268), (1.21, 0.283), (1.325, 0.563), (1.4, 0.578)),
    "house_parts/dwarven/gate-wide-ruined":
    ((0.0, 0.0), (1.085, 0.012), (1.172, 0.223), (1.212, 0.248), (1.323, 0.518), (1.4, 0.538)),
}
REVEAL = ((0.0, 0.24), (0.12, 0.24), (0.20, 0.12), (0.36, 0.12), (0.44, 0.0))
SEAT, LAP = 0.14, 0.06
SEATED = ((0.0, 0.0), (SEAT, 0.0), (SEAT + 0.02, 0.24), (SEAT + 0.12, 0.24), *((SEAT + off, deep) for off, deep in REVEAL[2:]))
REVEAL_MORE = 0.12
CLIP_FROM = 0.24
LINTEL = 0.02
THIN_HEAD = 0.10
ROUND = 0.005


def outline(head, half):
    """[(x, how far under the crown)] of the right half of an opening's head, `half` its width to one side, from its middle to its jamb."""
    if head in OUTLINES:
        points = np.array(OUTLINES[head])
        return points * half / points[-1, 0]
    if head == "arch":
        out = np.sin(np.linspace(0.0, np.pi / 2.0, ARCH_PARTS + 1))
        return np.stack([out * half, ARCH_RISE * half * (1.0 - np.sqrt(np.maximum(1.0 - out * out, 0.0)))], axis=1)
    return np.array([(share * half, down) for share, down in HEADS[head]])


def head_of(window):
    """What the head of an opening is cut to: square, its frame's own outline (OUTLINES) where that is known, else the shape it is told."""
    head = "square" if window.get("upright") else window.get("head", "arch")
    return window["frame"] if head != "square" and window.get("frame") in OUTLINES else head


def guessed(window):
    """Whether an opening has a frame or a leaf with an arched head whose outline nothing tells: ARCH_RISE stands in for it."""
    return head_of(window) == "arch"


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
    """An opening in a wall's face: its middle along the face, half its width, its crown over the floor, its head (outline()), the wall's height there and
    whether a moving slab shuts it from the face: then the wall lies flat SEAT round it, LAP of that under the slab, before its reveals begin."""
    at: float
    half: float
    top: float
    head: str
    tall: float
    seated: bool = False

    @property
    def reveal(self):
        return SEATED if self.seated else REVEAL

    @property
    def spring(self):
        return self.top - float(outline(self.head, self.half)[-1, 1])

    @property
    def round(self):
        """Whether the reveals go round the head: else the wall over it is too low for them and they end under a plain lintel."""
        return self.top + self.reveal[-1][0] + REVEAL_MORE <= self.tall + ROUND

    @property
    def thin(self):
        """Whether no more than THIN_HEAD of stone is left over the head: reveals cut beside it would leave a strip of it standing over nothing."""
        return self.tall - self.top <= THIN_HEAD + ROUND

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
        deep = np.interp(np.maximum(self.out(x, h), 0.0), *np.array(self.reveal).T)
        return deep if self.round else deep * np.clip((self.spring - h) / LINTEL, 0.0, 1.0)
