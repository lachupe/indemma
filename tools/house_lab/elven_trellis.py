from __future__ import annotations

import argparse
import io
import math
import os

import numpy as np
from PIL import Image, ImageDraw

from tools.house_lab import stone_skin
from tools.house_lab.rivendell_interiors import IVY, STEM, ivy_leaf
from tools.house_lab.rivendell_landmarks import WatertightMesh

HALF_LONG, HALF_DEEP, HIGH = 2.0, 0.15, 1.05
BAY, POST = 1.0, 0.045
FOOT, HEAD = 0.12, 0.96
BAR = 0.019
STONE_TONE, UNDER_TONE = np.ones(3), np.full(3, 0.87)
SWATCHES = ("22452e", "315c36", "486c3d", "6b834b", "635444", "f1ede2", "dcbcc4", "d9bd6a")
STEM_SWATCH, WHITE, PINK, HEART = 4, 5, 6, 7
SWATCH_TOP, SWATCH_WIDE = 760, 96
# (post the vine climbs from, how high, which side, which way it trails along the rail)
VINES = ((-1.0, 0.98, 1, -1), (0.0, 0.66, -1, 1), (1.0, 0.98, 1, 1), (-1.0, 0.56, -1, -1), (1.0, 0.98, -1, -1), (0.0, 0.8, 1, 1))


class Trellis:
    def __init__(self):
        self.mesh = WatertightMesh()
        self.paint = []

    def take(self, swatch=None):
        """Gives every triangle added since the last call its place on the picture: stone, or one swatch."""
        self.paint += [swatch] * (len(self.mesh.indices) // 3 - len(self.paint))

    def box(self, x0, x1, y0, y1, deep):
        self.mesh.add_box(x0, y0, -deep, x1, y1, deep, STONE_TONE, bottom_col=UNDER_TONE)
        self.take()

    def bar(self, points, radius, sides=5):
        self.mesh.add_tube(points, [radius] * len(points), sides, lambda _l, _s: STONE_TONE)
        self.take()


def curve(start, first, second, end, z, steps=9):
    t = np.linspace(0.0, 1.0, steps)[:, None]
    held = np.array((start, first, second, end))
    points = (1 - t) ** 3 * held[0] + 3 * (1 - t) ** 2 * t * held[1] + 3 * (1 - t) * t ** 2 * held[2] + t ** 3 * held[3]
    return [np.array((x, y, z)) for x, y in points]


def ring(made, x, y, wide, high, radius):
    turns = np.linspace(0.0, 2.0 * math.pi, 13)
    made.bar([np.array((x + wide * math.sin(a), y + high * math.cos(a), 0.0)) for a in turns], radius, 5)


def lattice(made, left):
    """One bay: a pointed arch rising from the posts, crossed by one hanging from the rail, round an almond."""
    centre, rise = left + BAY / 2, HEAD - FOOT
    for side in (-1, 1):
        post = centre + side * (BAY / 2 - POST / 2)
        made.bar(curve((post, FOOT), (post, FOOT + rise * 0.62), (centre + side * 0.04, FOOT + rise * 0.55), (centre, HEAD), 0.007), BAR)
        made.bar(curve((post, HEAD), (post, HEAD - rise * 0.62), (centre + side * 0.04, HEAD - rise * 0.55), (centre, FOOT), -0.007), BAR)
        curl = centre + side * (BAY / 2 - 0.05)
        made.bar(curve((curl, 0.54), (curl - side * 0.2, 0.55), (curl - side * 0.23, 0.72), (curl - side * 0.12, 0.69), 0.0, 7), BAR * 0.7, 4)
        made.bar(curve((curl, 0.54), (curl - side * 0.2, 0.53), (curl - side * 0.23, 0.36), (curl - side * 0.12, 0.39), 0.0, 7), BAR * 0.7, 4)
    ring(made, centre, 0.54, 0.055, 0.105, 0.014)


def frame(made):
    made.box(-HALF_LONG, HALF_LONG, 0.0, 0.07, 0.11)
    made.box(-HALF_LONG, HALF_LONG, 0.065, FOOT, 0.065)
    made.box(-HALF_LONG, HALF_LONG, HEAD - 0.01, 0.995, 0.07)
    made.box(-HALF_LONG, HALF_LONG, 0.99, HIGH, HALF_DEEP)
    for k in range(5):
        x = -HALF_LONG + k * BAY
        made.box(max(-HALF_LONG, x - POST), min(HALF_LONG, x + POST), 0.07, HEAD, 0.055)
        for low, high, wide, deep in ((FOOT, 0.17, 0.062, 0.075), (0.885, 0.91, 0.056, 0.068), (0.91, 0.955, 0.07, 0.085)):
            made.box(max(-HALF_LONG, x - wide), min(HALF_LONG, x + wide), low, high, deep)
    for k in range(4):
        lattice(made, -HALF_LONG + k * BAY)


def leaf(made, x, y, angle, size, tone, depth):
    ivy_leaf(made.mesh, x, y, angle, size, tone, depth)
    made.take(tone % len(IVY))


def blossom(made, x, y, side, size, swatch):
    z = side * 0.1
    for k in range(5):
        a = k * 2.0 * math.pi / 5 + x * 7.0
        along, across = np.array((math.cos(a), math.sin(a))), np.array((-math.sin(a), math.cos(a)))
        outline = [tuple(np.array((x, y)) + size * (u * along + v * across)) for u, v in ((0.08, 0.0), (0.7, -0.42), (1.0, 0.0), (0.7, 0.42))]
        made.mesh.add_extruded_xy(outline, z - 0.005 + k * 0.0006, z + 0.005 + k * 0.0006, STONE_TONE)
    made.take(swatch)
    made.mesh.add_tube([np.array((x, y, z - 0.008)), np.array((x, y, z + side * 0.016))], [size * 0.24, size * 0.16], 4, lambda _l, _s: STEM)
    made.take(HEART)


def vine(made, number, post, top, side, way):
    """A stem winding up one post's side of the lattice and, where it reaches the rail, running along under it."""
    climb = [np.array((post + way * (0.05 + 0.16 * (y / HIGH)) + 0.075 * math.sin(y * 9.0 + number), y, side * (0.05 + 0.012 * math.sin(y * 13.0))))
             for y in np.linspace(0.07, top - 0.04, 10)]
    if top > 0.9:
        x, y, z = climb[-1]
        climb += [np.array((x + way * 0.1 * k, y + 0.045 * math.sin(k * 0.7) - 0.004 * k, side * (0.085 + 0.008 * math.sin(k)))) for k in range(1, 6)]
    made.mesh.add_tube(climb, list(np.linspace(0.014, 0.005, len(climb))), 4, lambda _l, _s: STEM)
    made.take(STEM_SWATCH)
    for k, point in enumerate(climb[2:], 2):
        lean = (-1) ** (k + number)
        angle = math.pi / 2 + lean * (0.9 + 0.5 * math.sin(k * 2.3 + number))
        size = 0.072 + 0.028 * ((k * 3 + number) % 4) / 3
        x, y = float(point[0]), min(float(point[1]), HIGH - size - 0.005)
        leaf(made, x, y, angle, size, k + number, side * (0.075 + 0.02 * math.sin(k * 1.9 + number)))
        if k % 5 == 0:
            leaf(made, x, y, angle - lean * 2.4, size * 0.85, k + number + 2, side * 0.092)
    for n, k in enumerate(range(len(climb) - 2, 6, -5)):
        x, y, _ = climb[k]
        blossom(made, float(x) + 0.03 * way, min(float(y) - 0.02, HIGH - 0.075), side, 0.045 - 0.006 * n, WHITE if (number + n) % 3 else PINK)


def trellis():
    made = Trellis()
    frame(made)
    for number, (post, top, side, way) in enumerate(VINES):
        vine(made, number, post, top, side, way)
    return made


def pictures():
    """The balustrade's relief and white stone; the leaves' and blossoms' colours go on the stone's unused part."""
    held = dict(stone_skin.pictures())
    picture = Image.open(io.BytesIO(held["stone"])).convert("RGB")
    draw = ImageDraw.Draw(picture)
    for k, colour in enumerate(SWATCHES):
        draw.rectangle((k * SWATCH_WIDE, SWATCH_TOP, (k + 1) * SWATCH_WIDE - 1, SWATCH_TOP + SWATCH_WIDE - 1), fill="#" + colour)
    out = io.BytesIO()
    picture.save(out, "JPEG", quality=92, subsampling=0)
    held["stone"] = out.getvalue()
    return list(held.items())


def glb(name, made):
    mesh = made.mesh
    spots = np.array(mesh.verts)
    rows, found = [], {}
    order = []
    for face, swatch in zip(np.array(mesh.indices).reshape(-1, 3), made.paint, strict=True):
        points = spots[face]
        if swatch is None:
            coords = stone_skin.pictured(points, float(np.mean([mesh.cols[i][:3] for i in face])))
        else:
            middle = np.array(((swatch + 0.5) * SWATCH_WIDE, SWATCH_TOP + SWATCH_WIDE / 2)) / stone_skin.SIDE
            coords = middle + np.array(((0.0, 0.0), (0.01, 0.0), (0.0, 0.01)))
        ids = []
        for i, point, at in zip(face, points, coords, strict=True):
            row = tuple(np.round((*point, *mesh.norms[i], *at), 5))
            if row not in found:
                found[row] = len(rows)
                rows.append(row)
            ids.append(found[row])
        order.append(ids)
    return stone_skin.written(name, np.array(rows, "<f4"), np.array(order, "<u4"), pictures())


def main():
    parser = argparse.ArgumentParser(description="Models the Elves' carved trellis with its climbing plants (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    data, triangles, low, high = glb("trellis", trellis())
    path = os.path.join(args.out, "trellis.glb")
    with open(path + ".new", "wb") as handle:
        handle.write(data)
    os.replace(path + ".new", path)
    print("elven_trellis: trellis %d triangles %s %s" % (triangles, np.round(low, 3).tolist(), np.round(high, 3).tolist()))


if __name__ == "__main__":
    main()
