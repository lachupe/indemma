from __future__ import annotations

import argparse
import math
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import ring_parts as R

FINISH = "hewn_rock"
TOP, BACK = 4.15, -2.1
LEDGES = (1.45, 2.85)
RECESS = (0.17, 0.25, 0.34)
EDGE = 0.45
GATE_HALF, GATE_DEPTH, CLEAR, SPRING, CROWN = 2.2, 0.7, 1.375, 2.46, 3.41
BOW = (1.0, 0.99, 0.97, 0.93, 0.85, 0.72, 0.55, 0.35, 0.18)
PIER = 0.66


def noise(x, y, seed):
    def at(i, j):
        return math.sin(i * 127.1 + j * 311.7 + seed * 74.7) * 43758.5453 % 1.0

    i, j = math.floor(x), math.floor(y)
    s, t = (v * v * (3.0 - 2.0 * v) for v in (x - i, y - j))
    low = at(i, j) * (1.0 - s) + at(i + 1, j) * s
    high = at(i, j + 1) * (1.0 - s) + at(i + 1, j + 1) * s
    return (low * (1.0 - t) + high * t) * 2.0 - 1.0


def cleft(x, y, seed, wide=0.95, high=0.8):
    planes = []
    i, j = math.floor(x / wide), math.floor(y / high)
    for a in range(i - 1, i + 2):
        for b in range(j - 1, j + 2):
            cx = (a + 0.5 + 0.42 * noise(a * 1.7, b * 2.3, seed + 1)) * wide
            cy = (b + 0.5 + 0.42 * noise(a * 2.9, b * 1.3, seed + 2)) * high
            tilt = noise(a * 3.1, b * 4.7, seed + 3) * (x - cx) * 0.16 + noise(a * 5.3, b * 2.1, seed + 4) * (y - cy) * 0.14
            planes.append(((x - cx) ** 2 + (y - cy) ** 2, noise(a * 1.1, b * 6.7, seed + 5) * 0.08 + tilt))
    near = min(d for d, _ in planes)
    weights = [(math.exp(-(d - near) * 26.0), v) for d, v in planes]
    return sum(w * v for w, v in weights) / sum(w for w, _ in weights)


def bench(x, y):
    return sum(y > ledge + 0.05 * noise(x * 1.9, ledge, 9) for ledge in LEDGES)


def rows_of(low, high, step=0.17):
    marks = [low] + [m for ledge in LEDGES for m in (ledge - 0.07, ledge + 0.07) if low < m < high] + [high]
    out = [low]
    for a, b in pairwise(marks):
        count = max(1, math.ceil((b - a) / step))
        out += [a + (b - a) * k / count for k in range(1, count + 1)]
    return out


def relief(x, y, seed, half):
    lip = y - 0.05 * noise(x * 1.9, bench(x, y) * 1.3, 9)
    base = RECESS[bench(x, y)] - 0.05 * math.exp(-min(abs(lip - ledge - 0.08) for ledge in LEDGES) * 14.0) * (bench(x, y) > 0)
    foot = -0.09 * math.exp(-y / 0.35)
    edge = base + foot + 0.035 * noise(0.3, y * 2.3, 4)
    own = base + foot + cleft(x, y, seed) + 0.03 * noise(x * 3.3, y * 3.1, seed) + 0.012 * noise(x * 8.0, y * 7.0, seed + 6)
    window = min(1.0, max(0.0, (half - abs(x)) / EDGE)) if half else 1.0
    window = window * window * (3.0 - 2.0 * window)
    return min(0.52, max(0.02, edge + (own - edge) * window))


def grid(made, points, out, tones, seed, slot=R.BASE):
    points = np.asarray(points, float)
    rows, cols = points.shape[:2]
    ids = []
    for j in range(rows):
        line = []
        for i in range(cols):
            across = points[j, min(i + 1, cols - 1)] - points[j, max(i - 1, 0)]
            up = points[min(j + 1, rows - 1), i] - points[max(j - 1, 0), i]
            normal = np.cross(across, up)
            way = np.asarray(out(j, i) if callable(out) else out, float)
            if np.linalg.norm(normal) < 1e-9:
                normal = way
            line.append(made.vertex(points[j, i], normal if normal @ way > 0 else -normal, tones(j, i), slot, seed))
        ids.append(line)
    for j in range(rows - 1):
        for i in range(cols - 1):
            way = np.asarray(out(j, i) if callable(out) else out, float)
            made.turned([ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i]], way)


def stone_tone(x, y, depth):
    light = 0.99 - 0.55 * max(0.0, depth - 0.2) + 0.06 * noise(x * 1.4, y * 1.7, 21) + 0.035 * noise(x * 5.0, y * 4.0, 22)
    warm = 0.04 * noise(x * 0.8, y * 2.6, 23)
    return (light * (1.0 + warm), light, light * (1.0 - warm * 1.4))


def face(made, points, out, tone, seed, normals=None):
    p = [np.asarray(q, float) for q in points]
    flat = np.cross(p[1] - p[0], p[2] - p[0]) + np.cross(p[2] - p[0], p[-1] - p[0])
    flat = flat if flat @ out > 0 else -flat
    ids = [made.vertex(q, flat if normals is None else normals[i], tone, R.BASE, seed) for i, q in enumerate(p)]
    made.turned(ids, np.asarray(out, float))


def mark(made, spine, wide, put, out, tone, seed, tangent=(1.0, 0.0, 0.0)):
    points = [np.asarray(p, float) for p in spine]
    across = R.unit(np.cross(points[-1] - points[0], (0.0, 0.0, 1.0))) * wide
    lean = np.asarray(tangent, float) * across[0] + np.array((0.0, across[1], 0.0))
    middle = points[len(points) // 2]
    for side, shade in ((1.0, 1.1), (-1.0, 0.66)):
        lip = put(middle + across * side, 0.006)
        a, b, c = put(points[0], 0.004), put(points[-1], 0.004), put(middle, 0.02)
        for trio in ((a, lip, c), (c, lip, b)):
            way = R.unit(np.asarray(out, float) + lean * side * 9.0)
            face(made, trio, out, [t * shade for t in tone], seed, [way] * 3)


def strokes(made, lows, highs, depth, place, out, count, seed, skip=lambda u, v: False):
    rng = made.rng

    def put(p, lift):
        u, v = p[0], p[1]
        return place(u, v, depth(u, v) - lift)

    laid = 0
    for _ in range(count * 4):
        if laid >= count:
            break
        u, v = rng.uniform(lows[0], highs[0]), rng.uniform(lows[1], highs[1])
        slant = (math.radians(62), math.radians(112), math.radians(74))[bench(u, v)] + rng.uniform(-0.1, 0.1)
        step = np.array((math.cos(slant), math.sin(slant), 0.0))
        run = int(rng.randrange(2, 5))
        length = rng.uniform(0.2, 0.36)
        for k in range(run):
            at = np.array((u + k * 0.085, v + rng.uniform(-0.03, 0.03), 0.0))
            ends = [at - step * length / 2, at, at + step * length / 2]
            if any(not (lows[0] <= p[0] <= highs[0] and lows[1] <= p[1] <= highs[1]) or skip(p[0], p[1]) for p in ends):
                continue
            if any(abs(p[1] - ledge) < 0.11 for p in ends for ledge in LEDGES):
                continue
            mark(made, [(p[0], p[1], 0.0) for p in ends], 0.017, put, out, stone_tone(at[0], at[1], depth(at[0], at[1])), seed)
            laid += 1


def wedge_slots(made, x0, x1, y, place, depth, seed):
    for k in range(max(2, int((x1 - x0) / 0.24))):
        x = x0 + 0.24 * k
        high = y + 0.008 * noise(k, y, 31)
        ring = [(x - 0.035, high), (x + 0.035, high), (x + 0.026, high - 0.13), (x - 0.026, high - 0.13)]
        out = np.asarray(place(x, high, 0.0), float) - np.asarray(place(x, high, 1.0), float)
        face(made, [place(u, v, depth(u, v) - 0.022) for u, v in ring], out, (0.42, 0.4, 0.37), seed)
        lip = [ring[2], ring[3], (x - 0.04, high - 0.165), (x + 0.04, high - 0.165)]
        face(made, [place(u, v, depth(u, v) - 0.03) for u, v in lip], out, (1.12, 1.1, 1.04), seed)


def lump(made, at, size, tone, seed, slot=R.BASE, squash=0.66):
    x, y, z = at
    rng = made.rng
    rings = []
    for rise, wide in ((-0.6, 0.55), (-0.25, 0.95), (0.2, 1.0), (0.55, 0.68), (0.72, 0.0)):
        rings.append(((x, y + rise * size * squash, z), size * wide, [rng.uniform(0.78, 1.18) for _ in range(8)]))
    made.round(rings, tone, slot, seed, sides=8, turn=rng.uniform(0.0, math.tau))


def cap(made, xs, front, back, seed, top=TOP):
    rows = []
    for j, t in enumerate((0.0, 0.08, 0.45, 1.0)):
        line = []
        for x in xs:
            z = front(x) * (1.0 - t) + back * t
            drop = 0.0 if j in (0, 3) else 0.055 * abs(noise(x * 2.7, j * 3.1, seed))
            line.append((x, top - drop, z))
        rows.append(line)
    grid(made, rows, (0.0, 1.0, 0.0), lambda j, i: stone_tone(xs[i], j * 0.7, 0.3 + 0.05 * j), seed)


def side(made, x, way, ys, front, back, seed):
    rows = [[(x, y, front(y)), (x, y, (front(y) + back) / 2), (x, y, back)] for y in ys]
    grid(made, rows, (way, 0.0, 0.0), lambda j, i: stone_tone(i * 0.9, ys[j], 0.3), seed)


def wall(name, half, detail=False):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.55, 0.05, 0.6)
    seed = 3 + int(half * 2) + 4 * detail

    def depth(x, y):
        out = relief(x, y, seed, half)
        if detail:
            out += 0.17 * math.exp(-(((x + 0.15 * (y - 2.0)) / 0.09) ** 2)) * (0.4 < y < 3.3)
        return min(0.55, out)

    def place(x, y, d):
        return (x, y, -d)

    xs = [-half + 2 * half * i / round(2 * half / 0.16) for i in range(round(2 * half / 0.16) + 1)]
    ys = rows_of(0.0, TOP)
    grid(made, [[place(x, y, depth(x, y)) for x in xs] for y in ys], (0.0, 0.0, 1.0), lambda j, i: stone_tone(xs[i], ys[j], depth(xs[i], ys[j])), seed / 17)
    strokes(made, (-half + 0.12, 0.3), (half - 0.12, TOP - 0.1), depth, place, (0.0, 0.0, 1.0), int(62 * half), seed / 17,
            lambda x, y: detail and abs(x + 0.15 * (y - 2.0)) < 0.24 and 0.3 < y < 3.4)
    wedge_slots(made, -half * 0.55, half * (0.1 if detail else 0.45), 2.74 if half > 1.5 else 1.34, place, depth, seed / 17)
    for _ in range(int(5 * half) + (6 if detail else 0)):
        x, size = made.rng.uniform(-half + 0.2, half - 0.2), made.rng.uniform(0.05, 0.11)
        lump(made, (x, size * 0.35, -depth(x, 0.1) + size * 0.2 - 0.03 * (x > 0)), size, stone_tone(x, 0.1, 0.22), seed / 17)
    cap(made, xs, lambda x: -depth(x, TOP), BACK, seed / 17)
    for x, way in ((-half, -1.0), (half, 1.0)):
        side(made, x, way, ys, lambda y, x=x: -depth(x, y), BACK, seed / 17)
    grid(made, [[(x, y, BACK) for x in (-half, 0.0, half)] for y in (0.0, TOP)], (0.0, 0.0, -1.0), lambda j, i: stone_tone(i, j, 0.35), seed / 17)
    return made


def head(x):
    share = min(1.0, abs(x) / CLEAR)
    return SPRING + (CROWN - SPRING) * math.sqrt(1.0 - 0.985 * share * share)


def gate(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.55, 0.05, 0.6)
    seed = 0.61
    crown = sorted({way * CLEAR * share for share in (*BOW, 0.0) for way in (-1.0, 1.0)} | {-0.73, -0.25, 0.25, 0.73})
    spring = head(CLEAR)
    jamb = [y for y in rows_of(0.0, TOP) if y < spring - 0.05]
    ys = jamb + [spring + (TOP - spring) * k / 7 for k in range(8)]
    outline = [(-CLEAR, y) for y in jamb] + [(x, head(x)) for x in crown] + [(CLEAR, y) for y in reversed(jamb)]
    cols = sorted({-GATE_HALF, -2.02, -1.84, -1.68, -1.52, GATE_HALF, 2.02, 1.84, 1.68, 1.52, *crown})
    for way in (1.0, -1.0):
        def depth(x, y, way=way):
            chamfer = 0.0
            if abs(x) <= CLEAR + 0.25 and y <= head(min(CLEAR, abs(x))) + 0.25:
                chamfer = max(0.0, 1.0 - max(abs(x) - CLEAR, y - head(min(CLEAR, abs(x)))) / 0.25) * 0.1
            return relief(x, y, 41 + int(way), GATE_HALF) * 0.62 + chamfer

        def place(x, y, d, way=way):
            return (x, y, way * (GATE_DEPTH - d))

        for part in ([x for x in cols if x <= -CLEAR], [x for x in cols if -CLEAR <= x <= CLEAR], [x for x in cols if x >= CLEAR]):
            middle = part[0] >= -CLEAR and part[-1] <= CLEAR
            heights = [[head(x) + (TOP - head(x)) * k / 7 for k in range(8)] if middle else ys for x in part]
            points = [[place(x, heights[i][j], depth(x, heights[i][j])) for i, x in enumerate(part)] for j in range(len(heights[0]))]
            grid(made, points, (0.0, 0.0, way), lambda j, i, part=part, heights=heights: stone_tone(part[i], heights[i][j], depth(part[i], heights[i][j])), seed)
        strokes(made, (-GATE_HALF + 0.1, 0.3), (GATE_HALF - 0.1, TOP - 0.1), depth, place, (0.0, 0.0, way), 46, seed,
                lambda x, y: abs(x) < CLEAR + 0.12 and y < head(min(CLEAR, abs(x))) + 0.12)
        wedge_slots(made, -0.7, 0.7, 3.95, place, depth, seed)
        cap(made, cols, lambda x, depth=depth, way=way: way * (GATE_DEPTH - depth(x, TOP)), 0.0, seed)
        for x, out in ((-GATE_HALF, -1.0), (GATE_HALF, 1.0)):
            side(made, x, out, ys, lambda y, x=x, depth=depth, way=way: way * (GATE_DEPTH - depth(x, y)), 0.0, seed)
        for x, y in ((-1.85, 0.0), (1.8, 0.0), (-1.6, 0.0)):
            size = made.rng.uniform(0.07, 0.11)
            lump(made, (x, size * 0.35, way * (GATE_DEPTH - 0.1)), size, stone_tone(x, y + 0.1, 0.22), seed)
        lips = [place(x, y, depth(x, y)) for x, y in outline]
        inner = [(x, y, way * 0.24) for x, y in outline]
        for k in range(len(outline) - 1):
            (ax, ay), (bx, by) = outline[k], outline[k + 1]
            mid = np.array(((ax + bx) / 2, (ay + by) / 2, 0.0))
            out = R.unit(np.array((0.0, min(mid[1], 2.0), 0.0)) - mid)
            tone = stone_tone(mid[0], mid[1], 0.14)
            face(made, [lips[k], lips[k + 1], inner[k + 1], inner[k]], out, tone, seed, [out + (0.0, 0.0, way * 0.4)] * 2 + [out] * 2)
    for (ax, ay), (bx, by) in pairwise(outline):
        mid = np.array(((ax + bx) / 2, (ay + by) / 2, 0.0))
        out = R.unit(np.array((0.0, min(mid[1], 2.0), 0.0)) - mid)
        face(made, [(ax, ay, 0.24), (bx, by, 0.24), (bx, by, -0.24), (ax, ay, -0.24)], out, stone_tone(mid[0], mid[1], 0.3), seed, [out] * 4)
    return made


def corner(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.55, 0.05, 0.6)
    seed = 0.83
    ys = rows_of(0.0, TOP, 0.2)
    count = 32

    def reach(angle, y):
        c, s = math.cos(angle), math.sin(angle)
        square = PIER / (abs(c) ** 5 + abs(s) ** 5) ** 0.2
        around = (angle % math.tau) / math.tau * 4.4
        wrap = min(1.0, (4.4 - around) / 0.6)
        rough = cleft(around, y, 57) * wrap + cleft(around - 4.4, y, 57) * (1.0 - wrap)
        lip = sum(0.045 * math.exp(-abs(y - ledge - 0.08) * 14.0) for ledge in LEDGES)
        return square - (relief(0.0, y, 57, 0) - RECESS[0]) * 0.45 - 0.1 - rough * 0.8 + lip

    def put(angle, y, lift=0.0):
        r = reach(angle, y) + lift
        return (r * math.cos(angle), y, r * math.sin(angle))

    angles = [math.tau * k / count for k in range(count + 1)]
    grid(made, [[put(a, y) for a in angles] for y in ys], lambda j, i: (math.cos(angles[min(i, count)]), 0.0, math.sin(angles[min(i, count)])),
         lambda j, i: stone_tone(angles[i] % math.tau, ys[j], 0.2 + 1.2 * (0.6 - reach(angles[i], ys[j]))), seed)
    for side_at in range(4):
        middle = side_at * math.pi / 2
        for _ in range(13):
            angle, y = middle + made.rng.uniform(-0.45, 0.45), made.rng.uniform(0.35, TOP - 0.25)
            if min(abs(y - ledge) for ledge in LEDGES) < 0.25:
                continue
            tone = stone_tone(angle, y, 0.2)
            for k in range(3):
                at = angle + k * 0.12
                outward = np.array((math.cos(at), 0.0, math.sin(at)))
                mark(made, [(-0.05, y - 0.12, 0.0), (0.0, y, 0.0), (0.05, y + 0.12, 0.0)], 0.017, lambda p, lift, at=at: put(at - p[0] / PIER, p[1], lift),
                     outward, tone, seed, (math.sin(at), 0.0, -math.cos(at)))
    ring = [[put(a, TOP) for a in angles], [(0.55 * put(a, TOP)[0], TOP - 0.03, 0.55 * put(a, TOP)[2]) for a in angles], [(0.0, TOP, 0.0) for _ in angles]]
    grid(made, ring, (0.0, 1.0, 0.0), lambda j, i: stone_tone(angles[i], j, 0.3), seed)
    for k in range(7):
        angle = k * 0.93
        size = made.rng.uniform(0.06, 0.1)
        x, _, z = put(angle, 0.12)
        lump(made, (x * 0.98, size * 0.35, z * 0.98), size, stone_tone(angle, 0.1, 0.22), seed)
    return made


def faced_about(rows, depth):
    rows = rows.copy()
    rows[:, 0] = -rows[:, 0]
    rows[:, 2] = -depth - rows[:, 2]
    rows[:, 3] = -rows[:, 3]
    rows[:, 5] = -rows[:, 5]
    return rows


PARTS = {
    "wall": lambda: wall("wall", 2.0),
    "wall-half": lambda: wall("wall-half", 1.0),
    "wall-seam": lambda: wall("wall-seam", 2.0, True),
    "gate": lambda: gate("gate"),
    "corner": lambda: corner("corner"),
}


def main():
    parser = argparse.ArgumentParser(description="Models the walls of hewn rock (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make().arrays()
        if name.startswith("wall"):
            rows = faced_about(rows, -BACK)
        with open(os.path.join(args.out, "%s.glb" % name), "wb") as out:
            out.write(R.glb(name, FINISH, rows, order))
        print(name, len(order), np.round(rows[:, 0:3].min(0), 3).tolist(), np.round(rows[:, 0:3].max(0), 3).tolist())


if __name__ == "__main__":
    main()
