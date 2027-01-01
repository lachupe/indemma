from __future__ import annotations

import argparse
import math
import os
from itertools import pairwise

import numpy as np

from tools.house_lab.ring_parts import Part, glb, unit

LONG, OVER = 4.0, 0.25
SKIN = ((0.95, 0.95), (1.5, 1.26), (2.2, 1.44), (3.0, 1.5), (3.8, 1.42), (4.4, 1.2), (4.78, 0.8), (4.92, 0.35))
ROWS, SPRAYS, ENDS = 17, 330, 54
WIDE, TOP, FOOT = 1.95, 5.27, -0.9
SHARED = ((1, 1.3, 0.4, 0.11), (2, 0.8, 2.1, 0.07))
SKIN_TONE, HEART_TONE = 0.42, 0.2
PICTURE, NORMAL = "green.png", "green_normal.png"


class Hedge(Part):
    skin_line, count, sprays_count, most, leaf_size = SKIN, ROWS, SPRAYS, (WIDE, TOP), (0.5, 0.82)
    lean, proud = (0.25, 0.85), 0.13

    def __init__(self, name):
        super().__init__(name)
        rng = self.rng
        self.waves = [(rng.uniform(0.7, 2.3), rng.uniform(0.6, 1.9), rng.uniform(0, math.tau), rng.uniform(0.05, 0.1)) for _ in range(5)]
        self.tones = [(rng.uniform(0.6, 1.9), rng.uniform(0.5, 1.4), rng.uniform(0, math.tau)) for _ in range(4)]
        self.skin()
        self.sprays()
        self.ends()
        self.skirt()
        self.twigs()
        self.heart()
        self.stems()

    def leaf(self, points, uvs, tone, normals):
        ids = [self.vertex(p, n, tone, *uv) for p, uv, n in zip(points, uvs, normals, strict=True)]
        self.fan(ids)

    def held(self, x):
        return min(1.0, max(0.0, (LONG / 2 - abs(x)) / 1.0)) ** 0.8

    def swell(self, x, y, side):
        own = sum(a * math.sin(f * x + g * y + p + side * 1.7) for f, g, p, a in self.waves)
        return sum(a * math.sin(math.tau * n * x / LONG + g * y + p) for n, g, p, a in SHARED) + self.held(x) * own

    def tone(self, at):
        x, y, z = at
        wave = sum(math.sin(f * x + g * y + p + 0.8 * z) for f, g, p in self.tones) / 4
        yellow = self.held(x) * math.sin(self.tones[0][0] * x * 0.7 + self.tones[1][2] + y * 0.6)
        light = 0.84 + 0.13 * self.held(x) * wave + 0.05 * (y - 2.5) / 2.5
        return np.array((light * (1 + 0.09 * yellow), light, light * (1 - 0.12 * yellow)))

    def at(self, x, y, across):
        side, half = (1 if across > 0 else -1), abs(across)
        out = half + self.swell(x, y, side) * min(1.0, half / 1.2)
        ragged = 0.22 * math.sin(math.tau * 2 * x / LONG + 0.7) + self.held(x) * 0.2 * math.sin(3.1 * x + self.waves[0][2] + side)
        lift = 0.07 * math.sin(math.tau * x / LONG + 1.1) * max(0.0, (y - 3.0) / 2.0)
        return np.array((x, y + lift + ragged * max(0.0, (1.6 - y) / 0.65), side * out))

    def skin(self):
        half = LONG / 2 + 0.12
        xs = np.linspace(-half, half, 10)
        outline = [*self.skin_line, *((y, -h) for y, h in reversed(self.skin_line))]
        far = np.cumsum([0.0, *(math.dist(a, b) for a, b in pairwise(outline))])
        spots = np.linspace(0.0, far[-1], self.count)
        points = np.array([[self.at(x, float(np.interp(f, far, [p[0] for p in outline])), float(np.interp(f, far, [p[1] for p in outline]))) for x in xs] for f in spots])
        across, down = np.gradient(points, axis=1), np.gradient(points, axis=0)
        bent = np.cross(across, down)
        bent = bent / np.linalg.norm(bent, axis=2)[..., None]
        bent = -bent if bent[2][4][2] < 0 else bent
        self.points, self.bent = points, bent
        tile = [0.505 + 0.49 * abs((i / 2 + 1.0) % 2.0 - 1.0) for i in range(self.count)]
        for i in range(self.count - 1):
            for k in range(len(xs) - 1):
                corner = ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))
                self.leaf([points[a][b] for a, b in corner], [(xs[b] / 2.0, 1.0 - tile[a]) for a, b in corner], self.tone(points[i][k]) * SKIN_TONE, [bent[a][b] for a, b in corner])
        for k, way in ((0, -1.0), (len(xs) - 1, 1.0)):
            ring = [points[i][k] for i in range(self.count)]
            last = self.count - 1
            for i in range(last // 2):
                strip = [ring[i], ring[last - i], ring[last - i - 1], ring[i + 1]]
                uvs = [(p[2] / 2.0, 1.0 - tile[j]) for p, j in zip(strip, (i, i, i + 1, i + 1), strict=True)]
                tone = self.tone(sum(strip) / 4) * SKIN_TONE
                ids = [self.vertex(p, (way, 0.1, 0.0), tone, *uv) for p, uv in zip(strip, uvs, strict=True)]
                self.fan(ids if way > 0 else [ids[0], *reversed(ids[1:])])

    def spray(self, root, aim, out, size, tone, cell=None):
        aim, out = unit(aim), unit(out)
        side = np.cross(aim, out)
        side = unit(side) if np.linalg.norm(side) > 1e-6 else np.array((1.0, 0.0, 0.0))
        cell = self.rng.randrange(4) if cell is None else cell
        base = root - aim * size * 0.15
        corners = [base - side * size / 2, base + side * size / 2, base + side * size / 2 + aim * size, base - side * size / 2 + aim * size]
        corners = [np.array((c[0], min(c[1], self.most[1]), min(self.most[0], max(-self.most[0], c[2])))) for c in corners]
        if any(abs(c[0]) > LONG / 2 + OVER for c in corners):
            return
        soft = unit(out * 0.75 + np.array((0.0, 0.3, 0.0)))
        u, v = cell / 4, 0.5
        uvs = [(u + 0.004, v + 0.246), (u + 0.246, v + 0.246), (u + 0.246, v + 0.004), (u + 0.004, v + 0.004)]
        ids = [self.vertex(p, soft + side * d, np.asarray(tone) * share, *uv) for p, uv, d, share in zip(corners, uvs, (-0.3, 0.3, 0.3, -0.3), (0.62, 0.62, 1.0, 1.0), strict=True)]
        self.fan(ids)

    def spot(self, r, c):
        y, x, s, t = int(r), int(c), r - int(r), c - int(c)
        mix = lambda f: (f[y][x] * (1 - t) + f[y][x + 1] * t) * (1 - s) + (f[y + 1][x] * (1 - t) + f[y + 1][x + 1] * t) * s
        return mix(self.points), unit(mix(self.bent))

    def sprays(self):
        rng, (rows, columns) = self.rng, self.points.shape[:2]
        for i in range(self.sprays_count):
            root, out = self.spot((i + rng.random()) / self.sprays_count * (rows - 1.001), rng.uniform(0.0, columns - 1.001))
            flat = abs(out[1]) > 0.8
            fall = np.array((rng.uniform(-0.8, 0.8), rng.uniform(-0.3, 0.3) if flat else rng.uniform(-0.9, 0.5), rng.uniform(-0.6, 0.6) if flat else 0.0))
            fall -= out * (fall @ out)
            proud = rng.random() ** 1.5
            aim = unit(fall if np.linalg.norm(fall) > 0.05 else np.array((0.0, -1.0, 0.0))) + out * rng.uniform(*self.lean)
            self.spray(root + out * (0.02 + self.proud * proud), aim, out, rng.uniform(*self.leaf_size), self.tone(root) * (0.74 + 0.36 * proud))

    def ends(self):
        rng = self.rng
        for way in (-1.0, 1.0):
            for i in range(ENDS):
                y = 0.95 + 4.0 * (i + rng.random()) / ENDS
                half = float(np.interp(y, [p[0] for p in SKIN], [p[1] for p in SKIN]))
                root = np.array((way * (LONG / 2 + rng.uniform(0.12, 0.17)), y, rng.uniform(-0.98, 0.98) * half))
                aim = unit((0.0, rng.uniform(-0.9, 0.6), rng.uniform(-0.8, 0.8)))
                self.spray(root, aim + np.array((way * 0.08, 0.0, 0.0)), (way, 0.0, 0.0), rng.uniform(0.5, 0.82), self.tone(root) * rng.uniform(0.8, 1.1))

    def skirt(self):
        rng = self.rng
        for side in (-1, 1):
            for i in range(13):
                x = -LONG / 2 + (i + rng.random()) * LONG / 13
                size = rng.uniform(0.55, 0.9)
                root = self.at(x, 1.15, side * 1.05) + np.array((0.0, rng.uniform(-0.1, 0.15), 0.0))
                self.spray(root, (rng.uniform(-0.4, 0.4), -1.0, side * rng.uniform(-0.1, 0.25)), (0.0, 0.1, side), size, self.tone(root) * 0.72)
            for i in range(9):
                x = -LONG / 2 + (i + rng.random()) * LONG / 9
                self.spray(np.array((x, rng.uniform(-0.12, 0.02), side * rng.uniform(0.8, 1.3))), (rng.uniform(-0.5, 0.5), 1.0, side * rng.uniform(0.0, 0.5)), (0.0, 0.3, side), rng.uniform(0.3, 0.55), self.tone((x, 0.0, 0.0)) * 0.7)

    def tube(self, path, radii, tone, sides=7, flute=0.0):
        rows = []
        for i, (point, reach) in enumerate(zip(path, radii, strict=True)):
            ahead = unit(np.array(path[min(i + 1, len(path) - 1)]) - np.array(path[max(i - 1, 0)]))
            east = unit(np.cross(ahead, (0.0, 0.0, 1.0)))
            north = np.cross(east, ahead)
            row = []
            for k in range(sides + 1):
                turn = math.tau * k / sides
                out = east * math.cos(turn) + north * math.sin(turn)
                bulge = 1.0 + flute * math.sin(3 * turn + path[0][0] * 5) * (1.0 if i == 0 else 0.5)
                uv = (0.02 + 0.46 * k / sides, 0.99 - 0.23 * i / max(1, len(path) - 1))
                row.append(self.vertex(np.array(point) + out * reach * bulge, out, tone, *uv))
            rows.append(row)
        for low, high in pairwise(rows):
            for k in range(sides):
                heart = np.array(self.rows[low[k]][3:6])
                self.turned([low[k], low[k + 1], high[k + 1], high[k]], heart)

    def twigs(self):
        rng, (rows, columns) = self.rng, self.points.shape[:2]
        for _ in range(16):
            root, out = self.spot(rng.uniform(1.0, rows - 2.0), rng.uniform(0.6, columns - 1.7))
            aim = unit(out + np.array((rng.uniform(-0.7, 0.7), rng.uniform(0.0, 0.8), 0.0)))
            tip = root + aim * rng.uniform(0.25, 0.42)
            tip[1], tip[2] = min(self.most[1], tip[1]), min(self.most[0], max(-self.most[0], tip[2]))
            self.tube([root - aim * 0.1, tip], (0.011, 0.004), (0.8, 0.72, 0.6), 3)

    def heart(self):
        half, low, high = LONG / 2 + 0.03, FOOT, 1.5
        plan = ((-half, 0.12), (-1.2, 0.42), (1.2, 0.42), (half, 0.12))
        around = [*plan, *((x, -z) for x, z in reversed(plan))]
        for i, (x, z) in enumerate(around):
            to = around[(i + 1) % len(around)]
            out = unit((-(to[1] - z) * -1, 0.0, -(to[0] - x)))
            out = out if out @ np.array(((x + to[0]) / 2, 0.0, (z + to[1]) / 2)) > 0 else -out
            wide = min(0.48, math.dist((x, z), to) / 5.0)
            self.leaf([(x, low, z), (to[0], low, to[1]), (to[0], high, to[1]), (x, high, z)], [(0.51, 0.98), (0.51 + wide, 0.98), (0.51 + wide, 0.77), (0.51, 0.77)], [HEART_TONE] * 3, [out] * 4)

    def stems(self):
        rng = self.rng
        for side in (-1, 1):
            count = rng.choice((4, 5, 5))
            for i in range(count):
                x = max(-1.75, min(1.75, -LONG / 2 + (i + rng.uniform(0.2, 0.8)) * LONG / count))
                z, reach = side * rng.uniform(0.52, 1.0), rng.uniform(0.055, 0.15)
                bow, tone = rng.uniform(-0.18, 0.18), np.array((0.92, 0.88, 0.8)) * rng.uniform(0.55, 0.95)
                fork = np.array((x + bow, rng.uniform(0.35, 0.95), z + side * rng.uniform(-0.12, 0.05)))
                self.tube([(x - bow * 0.4, FOOT + 0.02, z), (x, -0.02, z), (x + bow * 0.2, 0.17, z), fork], (reach * 1.8, reach * 1.75, reach * 1.12, reach * 0.92), tone, 7, 0.16)
                for hand in rng.sample((-1.0, -0.35, 0.4, 1.0), rng.choice((2, 3))):
                    end = fork + np.array((hand * rng.uniform(0.3, 0.55), rng.uniform(0.6, 0.95), side * rng.uniform(-0.25, 0.15)))
                    end[0] = max(-LONG / 2, min(LONG / 2, end[0]))
                    self.tube([fork - (0.0, 0.06, 0.0), (fork + end) / 2 + np.array((hand * 0.09, -0.06, 0.0)), end], (reach * 0.78, reach * 0.55, reach * 0.3), tone * 0.85, 5)


class LowHedge(Hedge):
    """Two metres of a garden's hedge, waist high: the great hedge's leaves on a lower, clipped body, modelled at twice its size."""
    share = 0.5
    skin_line = ((-0.1, 0.5), (0.45, 0.62), (1.0, 0.64), (1.5, 0.58), (1.86, 0.44), (2.0, 0.16))
    count, sprays_count, ends_count, most, leaf_size = 11, 250, 14, (0.98, 2.62), (0.34, 0.6)
    ends_high = 1.75

    def at(self, x, y, across):
        side, half = (1 if across > 0 else -1), abs(across)
        out = half + 0.8 * self.swell(x, y, side) * min(1.0, half / 0.4)
        ragged = 0.09 * math.sin(math.tau * 2 * x / LONG + 0.7) + self.held(x) * (0.11 * math.sin(2.7 * x + self.waves[0][2]) + 0.07 * math.sin(6.3 * x + self.waves[1][2] + side))
        return np.array((x, y + ragged * max(0.0, (y - 1.0) / 1.0), side * out))

    def tone(self, at):
        return super().tone((at[0], at[1] * 2.2, at[2]))

    def ends(self):
        rng = self.rng
        for way in (-1.0, 1.0):
            for i in range(self.ends_count):
                y = 0.15 + self.ends_high * (i + rng.random()) / self.ends_count
                half = float(np.interp(y, [p[0] for p in self.skin_line], [p[1] for p in self.skin_line]))
                root = np.array((way * (LONG / 2 + rng.uniform(0.06, 0.12)), y, rng.uniform(-0.9, 0.9) * half))
                aim = unit((0.0, rng.uniform(-0.7, 0.9), rng.uniform(-0.8, 0.8)))
                self.spray(root, aim + np.array((way * 0.08, 0.0, 0.0)), (way, 0.0, 0.0), rng.uniform(*self.leaf_size), self.tone(root) * rng.uniform(0.8, 1.1))

    def skirt(self):
        rng = self.rng
        for side in (-1, 1):
            for i in range(12):
                x = -LONG / 2 + (i + rng.random()) * LONG / 12
                self.spray(np.array((x, rng.uniform(-0.08, 0.05), side * rng.uniform(0.4, 0.62))), (rng.uniform(-0.5, 0.5), 1.0, side * rng.uniform(0.1, 0.5)), (0.0, 0.3, side), rng.uniform(*self.leaf_size), self.tone((x, 0.2, 0.0)) * 0.75)
        for _ in range(16):
            root, out = self.spot((self.count - 1) / 2 + rng.uniform(-1.6, 1.6), rng.uniform(0.3, self.points.shape[1] - 1.4))
            self.spray(root, (rng.uniform(-0.5, 0.5), 1.0, rng.uniform(-0.3, 0.3)), (rng.uniform(-0.4, 0.4), 0.2, rng.choice((-1.0, 1.0))), rng.uniform(*self.leaf_size), self.tone(root) * rng.uniform(1.0, 1.15))

    def heart(self):
        pass

    def stems(self):
        pass

    def arrays(self):
        rows, order = super().arrays()
        rows[:, :3] *= self.share
        return rows, order


class GardenHedge(LowHedge):
    """Two metres of a kept garden's hedge, over a man's height: upright clipped faces and a level top, close-leaved, its ends the same on every length."""
    skin_line = ((0.0, 0.86), (0.35, 0.9), (1.2, 0.92), (2.2, 0.92), (3.3, 0.9), (4.1, 0.86), (4.26, 0.74), (4.3, 0.34))
    count, sprays_count, ends_count, most, leaf_size = 19, 620, 30, (1.0, 4.42), (0.3, 0.46)
    lean, proud, ends_high = (0.08, 0.3), 0.06, 3.9

    def at(self, x, y, across):
        side, half = (1 if across > 0 else -1), abs(across)
        return np.array((x, y, side * (half + 0.22 * self.swell(x, y, side))))

    def tone(self, at):
        return Hedge.tone(self, (at[0], at[1] * 1.1, at[2]))

    def skirt(self):
        rng = self.rng
        for side in (-1, 1):
            for i in range(16):
                x = -LONG / 2 + (i + rng.random()) * LONG / 16
                self.spray(np.array((x, rng.uniform(-0.08, 0.05), side * rng.uniform(0.74, 0.88))), (rng.uniform(-0.5, 0.5), 1.0, side * rng.uniform(0.0, 0.12)), (0.0, 0.3, side), rng.uniform(*self.leaf_size), self.tone((x, 0.2, 0.0)) * 0.8)

    def arrays(self):
        rows, order = super().arrays()
        rows[:, 1] = np.maximum(rows[:, 1], 0.0)
        a, b, c = (rows[order[:, i], :3] for i in range(3))
        faces = np.cross(b - a, c - a)
        said = rows[order, 3:6].sum(1)
        return rows, order[(faces * said).sum(1) > 1e-7]


def main():
    parser = argparse.ArgumentParser(description="Models the lengths of Bree's great hedge and of the gardens' low and kept ones (docs/current/house-parts.md); its leaves are drawn by tools/blender/bree_line.py")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    for name, made in (*(("hedge-" + letter, Hedge) for letter in "abcd"), *(("low-hedge-" + letter, LowHedge) for letter in "ab"), *(("garden-hedge-" + letter, GardenHedge) for letter in "ab")):
        rows, order = made(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glb(name, "leaves", rows, order, (PICTURE, NORMAL)))
        print("hedge_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
