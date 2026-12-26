from __future__ import annotations

import argparse
import math
import os
import random
from itertools import pairwise

import numpy as np

from tools.house_lab.lorien_parts import Fine, pale
from tools.house_lab.ring_parts import BASE, FRAME, OUTER, TURNED, glb

FINISH = "woodsman"
EDGE, SIDE_SPAN, HUB = 8.0, 2.4, 1.1
WIDE = EDGE * math.tan(math.pi / 8)
MITRE = 1.0 / math.tan(math.pi / 8)
BOARDS, GAP, THICK = 12, 0.02, 0.09
CORNER_REACH, RAGGED = (9.05, 9.55), 0.25
UP = (0.0, 1.0, 0.0)


def sector(rng, turn):
    angle = turn * math.pi / 4
    along = np.array((math.cos(angle), math.sin(angle)))
    across = np.array((-along[1], along[0]))
    step = 2 * WIDE / BOARDS
    cuts = [-WIDE] + [-WIDE + step * i + rng.uniform(-0.22, 0.22) * step for i in range(1, BOARDS)] + [WIDE]
    slot = TURNED if abs(along[0]) >= abs(along[1]) - 1e-9 else BASE
    for low, high in pairwise(cuts):
        v0, v1 = low + GAP / 2, high - GAP / 2
        if turn % 2:
            reach = rng.uniform(*CORNER_REACH)
            outer = []
            for v in (v0, v1):
                held = EDGE * math.sqrt(2) - abs(v)
                outer.append(min(reach, held - rng.uniform(0.0, RAGGED)) if reach >= held else reach)
        else:
            end = EDGE if min(abs(v0), abs(v1)) < SIDE_SPAN else EDGE - rng.uniform(0.0, RAGGED)
            outer = [end, end]
        inner = [min(max(HUB, MITRE * abs(v)), out - 0.02) for v, out in zip((v0, v1), outer, strict=True)]
        ring = [(inner[1], v1), (outer[1], v1), (outer[0], v0), (inner[0], v0)]
        yield [tuple(along * u + across * v) for u, v in ring], rng.uniform(-0.006, 0.006), slot


def hub_boards(rng):
    wide = 2 * HUB / 5
    for i in range(5):
        z0, z1 = -HUB + wide * i + GAP / 2, -HUB + wide * (i + 1) - GAP / 2
        x0, x1 = (min(HUB, HUB * math.sqrt(2) - abs(z)) for z in (z0, z1))
        yield [(-x1, z1), (x1, z1), (x0, z0), (-x0, z0)], 0.008 + rng.uniform(-0.002, 0.002), TURNED


def layout(name):
    rng = random.Random(name)
    boards = [board for turn in range(8) for board in sector(rng, turn)] + list(hub_boards(rng))
    return [(ring, top, slot, pale(rng, 0.93, 0.13), rng.uniform(0, 9)) for ring, top, slot in boards]


def deck(name):
    made = Fine(name)
    for ring, top, slot, tone, seed in layout(name):
        low = [(x, top - THICK, z) for x, z in ring]
        made.hexa(low + [(x, top, z) for x, z in ring], tone, slot, seed, bevel=0.018)
    for turn in range(8):
        angle = math.pi / 8 + turn * math.pi / 4
        way = np.array((math.cos(angle), 0.0, math.sin(angle)))
        beside = np.array((-way[2], 0.0, way[0]))
        made.beam(way * 0.6 + (0, -0.2, 0), way * 8.2 + (0, -0.2, 0), beside, UP, 0.11, 0.1, pale(made.rng, 0.8), FRAME, made.rng.uniform(0, 9))
    return made


def far_deck(name):
    made = Fine(name + "-far")
    for ring, top, slot, tone, seed in layout(name):
        made.turned([made.vertex((x, top, z), UP, tone, slot, seed) for x, z in ring], np.array(UP))
        (ax, az), (bx, bz) = ring[1], ring[2]
        out = np.array((ax + bx, 0.0, az + bz))
        out /= np.linalg.norm(out)
        made.turned([made.vertex(at, out, tone, slot, seed) for at in ((ax, top - THICK, az), (bx, top - THICK, bz), (bx, top, bz), (ax, top, az))], out)
    return made


def rail(name):
    made = Fine(name)
    rng = made.rng
    heights = [0.9 + rng.uniform(-0.04, 0.04) for _ in range(3)]
    pole = [(-1.0, 0.9, 0.0), (-0.45, heights[0], 0.03), (0.1, heights[1], -0.03), (0.6, heights[2], 0.02), (1.0, 0.9, 0.0)]
    made.curve(pole, [0.055, 0.062, 0.05, 0.058, 0.052], pale(rng, 0.9), FRAME, rng.uniform(0, 9), sides=6)
    rope = [(-1.0, 0.56, 0.0), (-0.5, 0.47, 0.0), (0.0, 0.43, 0.0), (0.5, 0.47, 0.0), (1.0, 0.56, 0.0)]
    made.curve(rope, [0.022] * 5, pale(rng, 0.95), OUTER, rng.uniform(0, 9), sides=5)
    brace = [(-0.5, 0.0, 0.0), (-0.42, 0.35, 0.03), (-0.3, 0.62, -0.01), (-0.25, 0.88, 0.0)]
    made.curve(brace, [0.042, 0.038, 0.034, 0.028], pale(rng, 0.82), FRAME, rng.uniform(0, 9))
    return made


def post(name):
    made = Fine(name)
    rng = made.rng
    stem = [(0.0, -0.1, 0.0), (0.015, 0.35, -0.01), (-0.012, 0.75, 0.012), (0.0, 1.08, 0.0)]
    made.round([(np.array(p), r, [1.0] * 7) for p, r in zip(stem, (0.085, 0.08, 0.072, 0.065), strict=True)], pale(rng, 0.86), FRAME, rng.uniform(0, 9), sides=7,
               east=(1.0, 0.0, 0.0), capped=True)
    for high in (0.52, 0.89):
        for turn in range(3):
            y = high + (turn - 1) * 0.036
            made.round([(np.array((0.0, y - 0.019, 0.0)), 0.088, [1.0] * 8), (np.array((0.0, y, 0.0)), 0.106, [1.0] * 8), (np.array((0.0, y + 0.019, 0.0)), 0.088, [1.0] * 8)],
                       pale(rng, 0.95), OUTER, rng.uniform(0, 9), sides=8)
    return made


PARTS = {"rail": rail, "rail-post": post}
for outline in ("deck-a", "deck-b", "deck-c"):
    PARTS[outline] = deck
    PARTS[outline + "-far"] = lambda name: far_deck(name.removesuffix("-far"))


def main():
    parser = argparse.ArgumentParser(description="Models the rough deck and branch rail of a room up a tree (MAPEDIT.1536)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glb(name, FINISH, rows, order))
        print("woodsman_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 2).tolist(), np.round(rows[:, :3].max(0), 2).tolist()))


if __name__ == "__main__":
    main()
