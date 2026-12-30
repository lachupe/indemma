from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import ring_parts as R
from tools.house_lab.dwarven_parts import BRONZE, FINISH, IRON, STONE, face, join, lid

FRAME, LEAF = "great-gate", "great-gate-leaf"
CLEAR_HALF, CLEAR_HEAD = 1.95, 4.1
GREAT_HALF, GREAT_HEAD = 2.5, 6.2
LEAF_DEEP, LEAF_FACE = 0.15, -0.07
HALL, WALK = -0.5, 0.15
HALL_CORE, WALK_CORE = -0.42, 0.06
CROWN_HALL, CROWN_WALK = -0.16, 0.02
BORDER = 0.18
LINE = 0.045
HIGH = 11.2

GOLD, COPPER = (0.9, 0.9, 0.74), (0.74, 0.6, 0.56)
BLUE, DEEP_BLUE, GREEN, RED = (0.44, 0.54, 0.68), (0.27, 0.34, 0.47), (0.44, 0.56, 0.5), (0.6, 0.42, 0.37)
IRON_BODY, STEEL, FIELD = (0.74, 0.87, 1.0), (0.48, 0.56, 0.68), (0.95, 0.95, 0.95)


def toned(made, corners, tone, slot):
    before = len(made.rows)
    face(made, corners, 1.0, slot)
    if isinstance(tone, (int, float)):
        tone = (tone,) * 3
    for i in range(before, len(made.rows)):
        made.rows[i] = (*made.rows[i][:6], *tone, *made.rows[i][9:])


def cap(made, ring, tone, slot):
    if len(ring) == 4:
        toned(made, ring, tone, slot)
        return
    mid = np.mean(ring, axis=0)
    for a, b in pairwise([*ring, ring[0]]):
        toned(made, (mid, a, b), tone, slot)


def shaded(tone, by):
    return tuple(min(1.0, c * by) for c in ((tone,) * 3 if isinstance(tone, (int, float)) else tone))


def area(outline):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in pairwise([*outline, outline[0]]))


def prism(made, outline, back, front, tone, slot=STONE, chamfer=0.0):
    outline = list(outline) if area(outline) > 0 else list(outline)[::-1]
    sign = 1.0 if front > back else -1.0
    levels = [(back, outline)]
    if chamfer:
        xs, ys = sorted({p[0] for p in outline}), sorted({p[1] for p in outline})
        if len(outline) != 4 or len(xs) != 2 or len(ys) != 2:
            raise ValueError("only a rectangle is chamfered")
        inset = [(x + (chamfer if x == xs[0] else -chamfer), y + (chamfer if y == ys[0] else -chamfer)) for x, y in outline]
        levels += [(front - sign * chamfer, outline), (front, inset)]
    else:
        levels.append((front, outline))
    rings = [[(x, y, z) for x, y in ring] for z, ring in sorted(levels, key=lambda level: level[0])]
    for low, high in pairwise(rings):
        for i in range(len(low)):
            corners = (low[i - 1], low[i], high[i], high[i - 1])
            toned(made, corners, shaded(tone, 0.84), slot)
    cap(made, rings[0][::-1], tone, slot)
    cap(made, rings[-1], tone, slot)


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def block(made, x0, y0, x1, y1, back, front, tone, slot=STONE, chamfer=0.0):
    prism(made, rect(x0, y0, x1, y1), back, front, tone, slot, chamfer)


def pair(made, x0, y0, x1, y1, back, front, tone, slot=STONE, chamfer=0.0):
    block(made, x0, y0, x1, y1, back, front, tone, slot, chamfer)
    block(made, -x1, y0, -x0, y1, back, front, tone, slot, chamfer)


def facet(made, x, y, wide, tall, back, foot, tip, tone, slot=BRONZE):
    ring = [(x, y - tall), (x + wide, y), (x, y + tall), (x - wide, y)]
    if foot != back:
        prism(made, ring, back, foot, tone, slot)
    low = [(px, py, foot) for px, py in ring]
    front = tip > foot
    cap(made, low[::-1] if front else low, tone, slot)
    for a, b in pairwise([*low, low[0]]):
        toned(made, (a, b, (x, y, tip)) if front else (b, a, (x, y, tip)), tone, slot)


def lozenge(made, x, y, wide, tall, back, front, tone, slot=BRONZE):
    prism(made, [(x, y - tall), (x + wide, y), (x, y + tall), (x - wide, y)], back, front, tone, slot)


def bar(made, start, end, thick, back, front, tone, slot=BRONZE):
    a, b = np.array(start, float), np.array(end, float)
    along = (b - a) / np.linalg.norm(b - a)
    side = np.array((-along[1], along[0])) * thick / 2
    prism(made, [tuple(a - side), tuple(b - side), tuple(b + side), tuple(a + side)], back, front, tone, slot)


def rune(made, x, y, tall, number, back, front, tone, slot=BRONZE):
    stem = tall * 0.11
    block(made, x - stem / 2, y - tall / 2, x + stem / 2, y + tall / 2, back, front, tone, slot)
    twigs = (((0.05, 1),), ((-0.2, 1),), ((0.25, -1),), ((0.05, 1), (-0.3, 1)), ((0.2, -1), (-0.15, 1)), ((0.3, 1), (0.0, -1)))[number % 6]
    hand = -1.0 if number % 5 in (2, 3) else 1.0
    lift = math.copysign(0.0015, front - back)
    for i, (height, rise) in enumerate(twigs):
        foot = (x + hand * stem * 0.2, y + height * tall)
        bar(made, foot, (x + hand * tall * 0.3, foot[1] + rise * tall * 0.2), stem * 0.85, back, front - lift * (i + 1), tone, slot)


def steps():
    return ((CLEAR_HEAD - 0.36, CLEAR_HALF), (CLEAR_HEAD - 0.18, CLEAR_HALF - 0.12), (CLEAR_HEAD, CLEAR_HALF - 0.24))


def step_half(y):
    return next((half for top, half in steps() if y < top), 0.0)


def band(made, inner, outer, back, front, tone, slot):
    def reach(y, out):
        return next((half + out for top, half in steps() if y < top + out), 0.0)

    cuts = sorted({0.0, *(top + inner for top, _ in steps()), *(top + outer for top, _ in steps())})
    for low, high in pairwise(cuts):
        into, out = reach((low + high) / 2, inner), reach((low + high) / 2, outer)
        for x0, x1 in ([(-out, out)] if into == 0.0 else [(-out, -into), (into, out)]):
            block(made, x0, low, x1, high, back, front, tone, slot)


def core(made):
    low = 0.0
    for top, half in steps():
        if half < GREAT_HALF:
            pair(made, half, low, GREAT_HALF, top, LEAF_FACE, -0.02, IRON_BODY, IRON)
            pair(made, half, low, GREAT_HALF, top, -0.02, WALK_CORE, 0.8)
        low = top
    if CLEAR_HEAD < GREAT_HEAD:
        block(made, -GREAT_HALF, CLEAR_HEAD, GREAT_HALF, GREAT_HEAD, LEAF_FACE, -0.02, IRON_BODY, IRON)
        block(made, -GREAT_HALF, CLEAR_HEAD, GREAT_HALF, GREAT_HEAD, -0.02, WALK_CORE, 0.8)
    pair(made, GREAT_HALF, 0.0, 3.0, GREAT_HEAD, HALL_CORE, WALK_CORE, 0.8)
    block(made, -3.4, GREAT_HEAD, 3.4, 7.26, HALL_CORE, WALK_CORE, 0.84)
    block(made, -2.9, 7.26, 2.9, 9.96, CROWN_HALL, CROWN_WALK, 0.66)
    block(made, -1.8, 9.96, 1.8, HIGH, CROWN_HALL, CROWN_WALK, 0.66)


def threshold(made):
    pair(made, 0.42, 0.0, 0.47, 0.009, -0.485, 0.135, BLUE)
    pair(made, 1.3, 0.0, 1.35, 0.009, -0.485, 0.135, BLUE)
    for z, number in ((-0.36, 0), (0.0, 1)):
        block(made, -1.92, 0.0, 1.92, 0.0075 + number * 0.0005, z, z + 0.03, GOLD, BRONZE)


def depths(core_at, limit):
    def at(share):
        return core_at + (limit - core_at) * share

    return at


def cornice(made, low, half, back, front, tone=1.0):
    near = front + (back - front) * 0.06
    block(made, -half + 0.1, low, half - 0.1, low + 0.11, back, (back + near) / 2, tone * 0.82, STONE, 0.02)
    block(made, -half, low + 0.11, half, low + 0.3, back, near, tone, STONE, 0.035)
    block(made, -half + 0.08, low + 0.185, half - 0.08, low + 0.23, back, front, GOLD, BRONZE)


def crown(made, hall):
    core_at, limit, lower = (CROWN_HALL, HALL, depths(HALL_CORE, HALL)) if hall else (CROWN_WALK, WALK, depths(WALK_CORE, WALK))
    back, at = core_at, depths(core_at, limit)
    ground = HALL_CORE if hall else WALK_CORE
    cornice(made, GREAT_HEAD - 0.04, 3.5, ground, lower(0.98))
    block(made, -3.16, 6.36, 3.16, 6.9, ground, lower(0.14), 0.5, IRON if hall else STONE, 0.012)
    for i in range(22):
        rune(made, -2.73 + i * 0.26, 6.63, 0.37, i * 5 + i // 4 + (not hall) * 2, ground, lower(0.5), GOLD)
    for y in (6.29, 6.92):
        block(made, -3.3, y, 3.3, y + 0.045, ground, lower(0.62), GOLD, BRONZE)
    for sign in (-1, 1):
        lozenge(made, sign * 3.04, 6.63, 0.1, 0.19, ground, lower(0.7), COPPER)
    cornice(made, 6.96, 3.5, back, limit)
    for low, high, half in ((7.26, 9.66, 2.9), (9.96, 10.9, 1.8)):
        pair(made, half - 0.46, low, half - 0.06, high, back, at(0.86), 0.9, STONE, 0.05)
        pair(made, half - 0.68, low, half - 0.46, high, back, at(0.45), 0.8, STONE, 0.03)
        pair(made, half - 0.29, low + 0.18, half - 0.23, high - 0.18, back, at(0.94), GOLD, BRONZE)
        block(made, -half + 0.68, high - 0.16, half - 0.68, high, back, at(0.45), 0.8, STONE, 0.03)
        block(made, -half + 0.68, low, half - 0.68, low + 0.12, back, at(0.45), 0.8, STONE, 0.03)
    cornice(made, 9.66, 3.05, back, limit)
    cornice(made, 10.9, 1.95, back, limit)
    y = 8.46
    for i, (wide, tone, slot) in enumerate(((1.32, 0.98, STONE), (1.14, GOLD, BRONZE), (0.96, 0.46, IRON), (0.76, COPPER, BRONZE), (0.57, 0.9, STONE))):
        lozenge(made, 0.0, y, wide, wide * 0.8, back, at(0.2 + i * 0.13), tone, slot)
    facet(made, 0.0, y, 0.38, 0.32, back, at(0.8), at(1.0), BLUE, STONE)
    for sign in (-1, 1):
        for dy, start, reach in ((0.0, 1.46, 2.08), (0.42, 1.0, 1.9), (-0.42, 1.0, 1.9)):
            x0, x1 = sorted((sign * start, sign * reach))
            block(made, x0, y + dy - 0.065, x1, y + dy + 0.065, back, at(0.4), GOLD, BRONZE)
            a, b = sorted((sign * (reach - 0.14), sign * reach))
            block(made, a, y + dy + 0.065, b, y + dy + 0.27, back, at(0.4), GOLD, BRONZE)
        lozenge(made, sign * 1.78, y, 0.14, 0.14, back, at(0.6), BLUE, STONE)
    for i, (wide, tone, slot) in enumerate(((0.36, GOLD, BRONZE), (0.24, 0.5, IRON), (0.13, BLUE, STONE))):
        lozenge(made, 0.0, 10.43, wide, wide * 0.95, back, at(0.35 + i * 0.22), tone, slot)
    for sign in (-1, 1):
        for x, high in ((0.56, 0.34), (0.74, 0.22), (0.92, 0.12)):
            a, b = sorted((sign * x, sign * (x + 0.11)))
            block(made, a, 10.43 - high, b, 10.43 + high, back, at(0.4), GOLD, BRONZE)


def pilasters(made, hall):
    ground, at = (HALL_CORE, depths(HALL_CORE, HALL)) if hall else (WALK_CORE, depths(WALK_CORE, WALK))
    for x0, x1, y0, y1, share, tone in ((2.5, 3.4, 0.0, 0.34, 1.0, 0.82), (2.56, 3.34, 0.34, 0.62, 0.9, 0.94), (2.62, 3.28, 0.62, 5.5, 0.72, 0.9),
                                        (2.56, 3.34, 5.5, 5.72, 0.86, 0.96), (2.5, 3.42, 5.72, 5.96, 0.92, 1.0), (2.46, 3.5, 5.96, 6.16, 0.97, 0.94)):
        pair(made, x0, y0, x1, y1, ground, at(share), tone, STONE, 0.022)
    pair(made, 2.53, 3.84, 3.37, 4.3, ground, at(0.995), 0.96, STONE, 0.03)
    pair(made, 2.6, 4.05, 3.3, 4.1, ground, at(1.0), GOLD, BRONZE)
    for sign in (-1, 1):
        x = sign * 2.95
        block(made, x - 0.19, 0.82, x + 0.19, 3.7, ground, at(0.8), 0.46, IRON)
        block(made, x - 0.19, 4.44, x + 0.19, 5.3, ground, at(0.8), 0.46, IRON)
        for y in (1.3, 2.26, 3.22, 4.87):
            i = round(y)
            lozenge(made, x, y, 0.15, 0.36, ground, at(0.86), GOLD)
            facet(made, x, y, 0.085, 0.21, ground, at(0.89), at(0.99), BLUE if i % 2 else COPPER, STONE if i % 2 else BRONZE)
        for offset in (-0.27, 0.235):
            block(made, x + offset, 0.72, x + offset + 0.035, 3.76, ground, at(0.83), GOLD, BRONZE)
            block(made, x + offset, 4.38, x + offset + 0.035, 5.4, ground, at(0.83), GOLD, BRONZE)


def rivet(made, x, y, back, front, size=0.055):
    facet(made, x, y, size, size, back - 0.001, back, front, GOLD, BRONZE)


def strap(made, x0, x1, y0, y1, rivets, back=LEAF_FACE):
    block(made, x0, y0, x1, y1, back, -0.135, STEEL, STONE, 0.02)
    for x in rivets:
        rivet(made, x, (y0 + y1) / 2, -0.135, -0.15)


def strap_rows():
    return ((0.05, 0.33), (1.16, 1.36), (CLEAR_HEAD - 0.86, CLEAR_HEAD - 0.66))


def iron_head(made):
    if CLEAR_HEAD >= GREAT_HEAD:
        return
    inner, outer = CLEAR_HALF + 0.04, GREAT_HALF - 0.02
    for y0, y1 in strap_rows():
        for sign in (-1, 1):
            a, b = sorted((sign * inner, sign * outer))
            strap(made, a, b, y0, y1, (sign * (inner + outer) / 2,))
    strap(made, -outer, outer, CLEAR_HEAD + 0.02, CLEAR_HEAD + 0.24, [i * 0.46 for i in range(-5, 6)])
    strap(made, -outer, outer, GREAT_HEAD - 0.3, GREAT_HEAD - 0.08, [i * 0.46 for i in range(-5, 6)])
    for sign in (-1, 1):
        a, b = sorted((sign * 0.03, sign * 0.2))
        strap(made, a, b, CLEAR_HEAD + 0.24, GREAT_HEAD - 0.3, ())
        for x in (0.46, 0.8, 1.14, 1.48, 1.82):
            rune(made, sign * x, CLEAR_HEAD + 0.62, 0.46, int(x * 9) + (sign > 0) * 2, LEAF_FACE, -0.12, GOLD)
        a, b = sorted((sign * 0.3, sign * 2.1))
        strap(made, a, b, CLEAR_HEAD + 0.96, CLEAR_HEAD + 1.06, ())
        bar(made, (sign * 0.36, CLEAR_HEAD + 1.16), (sign * 1.2, GREAT_HEAD - 0.42), 0.1, LEAF_FACE, -0.125, STEEL, STONE)
        bar(made, (sign * 1.2, GREAT_HEAD - 0.42), (sign * 2.04, CLEAR_HEAD + 1.16), 0.1, LEAF_FACE, -0.122, STEEL, STONE)
        facet(made, sign * 1.2, CLEAR_HEAD + 1.34, 0.17, 0.22, LEAF_FACE, -0.11, -0.148, BLUE, STONE)
        a, b = sorted((sign * (GREAT_HALF - 0.3), sign * (GREAT_HALF - 0.17)))
        strap(made, a, b, CLEAR_HEAD + 0.24, GREAT_HEAD - 0.3, ())


def hall_face(made):
    band(made, 0.0, 0.07, LEAF_FACE, -0.145, GOLD, BRONZE)
    iron_head(made)
    pair(made, GREAT_HALF - 0.005, 0.0, GREAT_HALF + 0.07, GREAT_HEAD - 0.04, HALL_CORE, -0.455, GOLD, BRONZE)
    pilasters(made, True)
    crown(made, True)


def walk_face(made):
    band(made, 0.0, 0.04, WALK_CORE, 0.149, GOLD, BRONZE)
    band(made, 0.04, 0.26, WALK_CORE, 0.14, DEEP_BLUE, STONE)
    band(made, 0.26, 0.31, WALK_CORE, 0.146, GOLD, BRONZE)
    for sign in (-1, 1):
        for i in range(7):
            lozenge(made, sign * (CLEAR_HALF + 0.15), 0.4 + i * 0.5, 0.075, 0.13, WALK_CORE, 0.145, GOLD)
    for x in (-1.5, -1.0, -0.5, 0.0, 0.5, 1.0, 1.5):
        lozenge(made, x, CLEAR_HEAD + 0.15, 0.13, 0.075, WALK_CORE, 0.145, GOLD)
    top = GREAT_HEAD - 0.2
    low = max(CLEAR_HEAD + 0.5, top - 1.15)
    if low < top - 0.4:
        block(made, -2.3, low, 2.3, top, WALK_CORE, 0.085, 0.6, STONE, 0.012)
        middle = (low + top) / 2
        for y in (low + 0.08, top - 0.12):
            block(made, -2.2, y, 2.2, y + 0.04, WALK_CORE, 0.11, GOLD, BRONZE)
        for i, (tone, slot) in enumerate(((BLUE, STONE), (COPPER, BRONZE), (GREEN, STONE), (RED, STONE), (GOLD, BRONZE))):
            for x in {-i * 0.46, i * 0.46}:
                lozenge(made, x, middle, 0.18, 0.27, WALK_CORE, 0.11, 0.55, IRON)
                facet(made, x, middle, 0.11, 0.18, WALK_CORE, 0.115, 0.145, tone, slot)
    pilasters(made, False)
    block(made, -3.45, 0.0, -3.4, 0.2, WALK_CORE, WALK, 0.8)
    crown(made, False)


def frame(made):
    core(made)
    threshold(made)
    hall_face(made)
    walk_face(made)


def cells():
    wide = CLEAR_HALF
    marks = sorted({0.0, *(round(top, 3) for top, _ in steps()), *(round(top - BORDER, 3) for top, _ in steps())})
    for low, high in pairwise(marks):
        middle = (low + high) / 2
        edge = step_half(middle) - wide / 2
        inner = -wide / 2 if middle > CLEAR_HEAD - BORDER else min(step_half(middle), step_half(middle + BORDER)) - BORDER - wide / 2
        yield low, high, inner, edge


def leaf_outline():
    half = CLEAR_HALF / 2
    outline = [(-half, 0.0), (half, 0.0)]
    for (top, wide), (_, narrow) in pairwise(steps()):
        outline += [(wide - half, top), (narrow - half, top)]
    return [*outline, (steps()[-1][1] - half, CLEAR_HEAD), (-half, CLEAR_HEAD)]


def leaf(made):
    wide, half = CLEAR_HALF, CLEAR_HALF / 2
    outline = leaf_outline()
    hall = [(x, y, LEAF_FACE) for x, y in outline]
    walk = [(x, y, 0.13) for x, y in outline]
    join(made, hall, walk, 0.8, IRON)
    lid(made, hall[::-1], IRON_BODY[0], IRON)
    lid(made, walk, 0.8, STONE)
    for low, high, inner, edge in cells():
        if inner > -half:
            block(made, -half, low, inner, high, 0.13, LEAF_DEEP, FIELD, STONE)
        if inner > -half:
            block(made, inner, low, inner + LINE, high, 0.13, LEAF_DEEP, GOLD, BRONZE)
            block(made, inner + LINE, low, edge, high, 0.13, LEAF_DEEP, DEEP_BLUE, STONE)
        else:
            block(made, inner, low, edge, low + LINE, 0.13, LEAF_DEEP, GOLD, BRONZE)
            block(made, inner, low + LINE, edge, high, 0.13, LEAF_DEEP, DEEP_BLUE, STONE)
    for y0, y1 in strap_rows():
        strap(made, -half, min(half, step_half(y1) - half) - 0.02, y0, y1, [half - 0.3 - i * (wide - 0.55) / 2 for i in range(3)])
    for x in (-half + 0.03, half - 0.2):
        for (_, low), (high, _) in pairwise([*strap_rows(), (CLEAR_HEAD - 0.4, 0.0)]):
            block(made, x, low, x + 0.14, high, LEAF_FACE, -0.125, STEEL, STONE)
    low, high = strap_rows()[1][1], strap_rows()[2][0]
    centre, tall = (low + high) / 2, (high - low) / 2 - 0.02
    for i, (out, tone, slot) in enumerate(((0.8, STEEL, STONE), (0.66, GOLD, BRONZE), (0.52, IRON_BODY, IRON), (0.34, COPPER, BRONZE))):
        prism(made, [(-half, centre - tall * out / 0.8), (-half + out * wide / 1.95, centre), (-half, centre + tall * out / 0.8)], LEAF_FACE, -0.09 - i * 0.015, tone, slot)
    facet(made, -half + 0.18, centre, 0.16, 0.3, -0.14, -0.14, -0.149, BLUE, STONE)
    low, high = strap_rows()[0][1], strap_rows()[1][0]
    for y in (low + 0.1, low + 0.34):
        bar(made, (-half + 0.06, y + 0.28), (half - 0.28, y), 0.09, LEAF_FACE, -0.12, STEEL, STONE)
    top = strap_rows()[2][1]
    for y, lift in ((top + 0.06, 0.0), (top + 0.2, 0.003)):
        bar(made, (-half + 0.04, y + 0.22), (half - 0.3, y), 0.07, LEAF_FACE, -0.128 - lift, GOLD)


PARTS = {FRAME: frame, LEAF: leaf}


def part(name):
    made = R.Part(name)
    PARTS[name](made)
    return made


def model(name):
    return R.glb(name, FINISH, *part(name).arrays())


def main():
    parser = argparse.ArgumentParser(description="Carve the great inner gate of the dwarven halls: its two-faced frame and one leaf of its pair")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    args.out.mkdir(exist_ok=True, parents=True)
    for name in PARTS:
        (args.out / (name + ".glb")).write_bytes(model(name))


if __name__ == "__main__":
    main()
