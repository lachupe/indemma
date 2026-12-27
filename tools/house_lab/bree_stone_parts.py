from __future__ import annotations

import argparse
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import old_stone_parts as O
from tools.house_lab import ring_parts as R

HALF, HIGH, DEEP = 2.0, 4.15, 0.6
CORE = DEEP - 0.055
PLATE, SILL, POST = 0.22, 0.2, 0.2
HEAD = HIGH - PLATE
FOOTING = 1.52
ROWS = (0.46, 0.4, 0.36, 0.42, 0.34, 0.38, 0.36, 0.32, 0.34, 0.3, 0.25)
STONE, STONE_PROUD, BEVEL = 0.66, 0.05, 0.026
WINDOW = (-0.42, 0.42, 2.5, 3.2)
CLEAR_HALF, CLEAR_TOP, GATE_HALF, GATE_DEEP, LINTEL = 1.0, 2.7, 2.1, 0.64, 0.24
PIER = 0.64
OAK, LIME, BRICK, DARK = (0.92, 0.88, 0.84), (1.0, 0.98, 0.94), (0.95, 0.93, 0.92), (0.1, 0.11, 0.13)
FINISHES = {"stone": ("bree_stone", HIGH), "footed": ("bree_stone", FOOTING), "brick": ("bree_brick", 0.0)}


class Build:
    def __init__(self, name: str, kind: str) -> None:
        self.kind, self.top = kind, FINISHES[kind][1]
        self.made = R.Part(name)
        foul = R.masonry_dirt(HIGH)
        self.made.dirt = lambda p: foul(p) * 0.6

    def seed(self) -> float:
        return self.made.rng.uniform(0.0, 8.0)

    def slab(self, low, high, skip=("under",), tone=None, slot=R.BASE) -> None:
        start = len(self.made.rows)
        O.flat_box(self.made, low, high, skip=skip, soil=0.05)
        shade = tone or R.MORTAR
        self.made.rows[start:] = [(*row[:6], *shade, row[9], slot, *row[11:]) for row in self.made.rows[start:]]

    def core(self, low, high, skip=("under",)) -> None:
        (x0, y0, z0), (x1, y1, z1) = low, high
        for bottom, top, tone, slot in self.layers():
            a, b = max(y0, bottom), min(y1, top)
            if b - a > 0.01:
                self.slab((x0, a, z0), (x1, b, z1), skip, tone, slot)

    def layers(self):
        if self.kind == "brick":
            return ((0.0, HIGH - 0.005, BRICK, R.BASE),)
        return ((0.0, min(self.top, HIGH - 0.005), R.MORTAR, R.BASE), (self.top, HIGH - 0.005, LIME, R.OUTER))

    def stones(self, put, low, high, hole=None) -> None:
        if self.kind == "brick":
            for a, b in pairwise(R.seams(self.made.rng, low, high, 0, 0.9, 0.06)):
                for x0, x1, y0, y1 in O.cut_round((a, b, 0.0, 0.5), hole):
                    self.stone(put, x0, x1, y0, y1, R.OUTER, 0.055)
            return
        y0 = 0.0
        for i, tall in enumerate(ROWS):
            y1 = min(y0 + tall, self.top, HEAD)
            if y1 - y0 < 0.12:
                break
            y1 = min(self.top, HEAD) if min(self.top, HEAD) - y1 < 0.14 else y1
            for a, b in pairwise(R.seams(self.made.rng, low, high, i, STONE, 0.3)):
                for x0, x1, v0, v1 in O.cut_round((a, b, y0, y1), hole):
                    self.stone(put, x0, x1, v0, v1, R.BASE, STONE_PROUD - self.made.rng.uniform(0.0, 0.018))
            y0 = y1

    def stone(self, put, x0, x1, y0, y1, slot, proud) -> None:
        if x1 - x0 > 0.06 and y1 - y0 > 0.06:
            tone = R.muted(self.made.rng, 0.84, 0.09, 0.05)
            self.made.stone(R.rect(x0 + R.JOINT, y0 + R.JOINT, x1 - R.JOINT, y1 - R.JOINT), put, tone, self.seed(), bevel=BEVEL, proud=proud, slot=slot, rough=0.012)

    def oak(self, low, high, soil=0.0) -> None:
        tone = tuple(c * self.made.rng.uniform(0.9, 1.05) for c in OAK)
        self.made.box(low, high, tone, R.FRAME, self.seed(), 0.012, soil)

    def framing(self, half, posts) -> None:
        def across(x0, x1, y0, y1, out=DEEP):
            self.oak((x0, y0, -out), (x1, y1, -CORE + 0.03))

        across(-half, half, HEAD, HIGH)
        if self.kind == "footed":
            across(-half, half, FOOTING, FOOTING + SILL)
            for x in posts:
                across(max(-half, x - POST / 2), min(half, x + POST / 2), FOOTING + SILL, HEAD, DEEP - 0.004)

    def window_frame(self) -> None:
        x0, x1, y0, y1 = WINDOW
        edge, out = 0.008, -DEEP - 0.01
        self.oak((x0 - 0.13, y0 - 0.13, out - 0.03), (x1 + 0.13, y0 + edge, -CORE + 0.05), 0.1)
        self.oak((x0 - 0.13, y1 - edge, out), (x1 + 0.13, y1 + 0.13, -CORE + 0.05))
        for way in (-1, 1):
            a, b = sorted((way * (x1 - edge), way * (x1 + 0.13)))
            self.oak((a, y0 + edge + 0.004, out + 0.005), (b, y1 - edge - 0.004, -CORE + 0.05))
        self.made.box((x0 - 0.01, y0, -0.3), (x1 + 0.01, y1, -0.27), DARK, R.FRAME, 0.0, 0.004)
        self.oak((-0.025, y0, -0.36), (0.025, y1, -0.3))
        self.oak((x0, (y0 + y1) / 2 - 0.02, -0.355), (x1, (y0 + y1) / 2 + 0.02, -0.305))

    def rows(self):
        return self.made.arrays()


def wall(name: str, kind: str, half: float = HALF) -> Build:
    build = Build(name, kind)
    build.core((-half, 0.0, -CORE), (half, HIGH, 0.0))
    build.stones(R.front(CORE, -1), -half, half)
    build.framing(half, (-half, 0.0, half) if half == HALF else (-half, half))
    return build


def half_wall(name: str, kind: str) -> Build:
    return wall(name, kind, HALF / 2)


def window(name: str, kind: str) -> Build:
    build = Build(name, kind)
    x0, x1, y0, y1 = WINDOW
    for low, high in (((-HALF, 0.0), (x0, HIGH)), ((x1, 0.0), (HALF, HIGH)), ((x0, 0.0), (x1, y0)), ((x0, y1), (x1, HIGH))):
        build.core((*low, -CORE), (*high, 0.0), skip=("under", "west", "east") if low[0] == x0 and low[1] == 0.0 else ("west", "east") if low[0] == x0 else ("under",))
    build.stones(R.front(CORE, -1), -HALF, HALF, hole=(x0 - 0.12, x1 + 0.12, y0 - 0.12, y1 + 0.12))
    build.framing(HALF, (-HALF, -0.64, 0.64, HALF))
    build.window_frame()
    return build


def corner(name: str, kind: str) -> Build:
    build = Build(name, kind)
    out = PIER - 0.02
    build.core((-out, 0.0, -out), (out, HIGH, out))
    for way in (-1, 1):
        build.stones(R.front(out, way), -out, out)
        build.stones(R.flank(out, way), -out, out)
    edge = PIER + 0.05
    build.oak((-edge, HEAD, -edge), (edge, HIGH + 0.012, edge))
    if kind == "footed":
        build.oak((-edge, FOOTING, -edge), (edge, FOOTING + SILL, edge))
        for x in (-1, 1):
            for z in (-1, 1):
                a, b = sorted((x * (edge - POST), x * (edge - 0.004)))
                c, d = sorted((z * (edge - POST), z * (edge - 0.004)))
                build.oak((a, FOOTING + SILL, c), (b, HEAD, d))
    return build


def gate(name: str, kind: str) -> Build:
    build = Build(name, kind)
    deep, jamb = GATE_DEEP - 0.055, CLEAR_HALF + POST
    for low, high in (((-GATE_HALF, 0.0), (-CLEAR_HALF - 0.05, HIGH)), ((CLEAR_HALF + 0.05, 0.0), (GATE_HALF, HIGH)), ((-CLEAR_HALF - 0.05, CLEAR_TOP + 0.05), (CLEAR_HALF + 0.05, HIGH))):
        build.core((*low, -deep), (*high, deep), skip=("under",) if low[1] == 0.0 else ("west", "east"))
    for way in (-1, 1):
        build.stones(R.front(deep, way), -GATE_HALF, GATE_HALF, hole=(-jamb, jamb, 0.0, CLEAR_TOP + LINTEL))
        z0, z1 = sorted((way * (deep - 0.03), way * GATE_DEEP))
        build.oak((-GATE_HALF, HEAD, z0), (GATE_HALF, HIGH, z1))
        if kind == "footed":
            for a, b in ((-GATE_HALF, -jamb), (jamb, GATE_HALF)):
                build.oak((a, FOOTING, z0), (b, FOOTING + SILL, z1))
    for side in (-1, 1):
        a, b = sorted((side * CLEAR_HALF, side * jamb))
        build.oak((a, 0.0, -GATE_DEEP), (b, CLEAR_TOP + 0.004, GATE_DEEP), 0.1)
    build.oak((-jamb - 0.1, CLEAR_TOP, -GATE_DEEP), (jamb + 0.1, CLEAR_TOP + LINTEL, GATE_DEEP))
    return build


PARTS = {"wall": wall, "wall-half": half_wall, "wall-window": window, "corner": corner, "gate": gate}


def main() -> None:
    parser = argparse.ArgumentParser(description="Models the stone, stone-footed and brick walls inside Bree's buildings (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for kind, (finish, _) in FINISHES.items():
        for name, make in PARTS.items():
            if (kind, name) == ("footed", "wall-window"):
                continue
            full = "%s-%s" % (kind, name)
            rows, order = make(full, kind).rows()
            with open(os.path.join(args.out, full + ".glb"), "wb") as handle:
                handle.write(R.glb(full, finish, rows, order))
            print("bree_stone_parts: %s %d triangles %s %s" % (full, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
