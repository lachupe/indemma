import argparse
import math
import os
import sys
import tempfile
from collections import defaultdict
from itertools import pairwise

import numpy as np
from mathutils import Vector

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import dwarven_gates as G  # noqa: E402

KIT = os.path.join(G.ROOT, "assets", "wallkits", "elven")
NAME, FROM = "gate-wide", "gate-open"
CLEAR, SPRING, CROWN, END, TOP, DEEP = 1.4, 1.4, 3.6, 2.2, 4.15, 0.7
STEPS = 12
RING = ((0.0, 0.55), (0.07, 0.6), (0.105, 0.6), (0.12, 0.575), (0.315, 0.575), (0.335, 0.655), (0.4, 0.655), (0.42, 0.6))
PLINTH = ((0.0, DEEP), (0.405, DEEP), (0.44, 0.665))
FIELD = ((0.44, 0.6), (3.26, 0.6), (3.275, 0.63), (3.33, 0.63), (3.345, 0.595), (3.87, 0.595), (3.89, 0.645), (3.93, 0.645), (3.945, 0.625), (TOP, 0.625))
WIDE, FOOT = RING[-1][0], PLINTH[-1][0]
CLOSE = 0.03
HEIGHTS = ((0.0, 0.44, 3.26, 3.335, 3.87, 3.94, TOP), (0.0, 0.44, 3.45, 3.535, 4.085, 4.175, 4.385))
STEM = 1.32
RIM = ((0.0, 0.04, 0.15, 0.32, 0.49, 0.66, 0.83, 0.92, 1.0), (1.0, 0.97, 0.94, 0.915, 0.9, 0.885, 0.885, 0.915, 0.985))
CARVED = {"inner": (0.862, 2.036, 3.613), "outer": (1.32, 2.036, 4.296)}
FINE, BAND, LONG = 240, 240, 1000
ASHLAR, BLOCK = (1.45, 0.7), 0.6


class Pointed:
    def __init__(self, half, spring, crown):
        high = crown - spring
        self.spring = spring
        self.radius = (high * high + half * half) / (2 * half)
        self.middle = half - self.radius

    def at(self, share, out=0.0):
        reach = self.radius + out
        most = math.acos(-self.middle / reach)
        x = 0.0 if share == 1.0 else self.middle + reach * math.cos(share * most)
        return x, self.spring + reach * math.sin(share * most)

    def share(self, y, out=0.0):
        reach = self.radius + out
        return math.asin((y - self.spring) / reach) / math.acos(-self.middle / reach)

    def length(self, out=0.0):
        reach = self.radius + out
        return reach * math.acos(-self.middle / reach)


ARCH = Pointed(CLEAR, SPRING, CROWN)
JAMB = (SPRING - FOOT) / (SPRING - FOOT + ARCH.length(WIDE / 2))


def along(share):
    return JAMB * (1.0 + share) if share < 0.0 else JAMB + (1.0 - JAMB) * share


def ringed(share, out, z):
    x, y = (CLEAR + out, FOOT) if share < 0.0 else ARCH.at(share, out)
    return (x, y, z), ("band", out / WIDE, along(share))


def faced(x, y, z):
    return (x, y, z), ("face", x, y)


def strip(left, right):
    faces, i, j = [], 0, 0
    while i + 1 < len(left) or j + 1 < len(right):
        if j + 1 == len(right) or (i + 1 < len(left) and left[i + 1][0] <= right[j + 1][0]):
            faces.append((left[i][1], right[j][1], left[i + 1][1]))
            i += 1
        else:
            faces.append((left[i][1], right[j][1], right[j + 1][1]))
            j += 1
    return faces


def outer_shares():
    lines = [ARCH.share(y, WIDE) for y, _ in FIELD[1:-1]]
    near = CLOSE / ARCH.length(WIDE)
    plain = [i / STEPS for i in range(STEPS + 1)]
    return [-1.0, *sorted(lines + [s for s in plain if s in (0.0, 1.0) or min(abs(s - line) for line in lines) > near])]


def ring():
    even, faces = [-1.0, *(i / STEPS for i in range(STEPS + 1))], []
    for a, b in pairwise(RING):
        shares = outer_shares() if b is RING[-1] else even
        faces += strip([(s, ringed(s, *a)) for s in even], [(s, ringed(s, *b)) for s in shares])
    return faces


def field():
    edge, faces = [ringed(s, WIDE, 0.0)[0][:2] for s in outer_shares()], []
    for (low, z0), (high, z1) in pairwise(FIELD):
        spots = [(x, y) for x, y in edge if low - 1e-6 < y < high + 1e-6]
        if high == TOP:
            spots.append((0.0, TOP))
        level = {y: z0 + (z1 - z0) * (y - low) / (high - low) for _, y in spots}
        faces += strip([(y, faced(x, y, level[y])) for x, y in spots], [(y, faced(END, y, level[y])) for _, y in spots])
    return faces


def plinth():
    faces = []
    for (low, z0), (high, z1) in pairwise(PLINTH):
        spots = [CLEAR + out for out, _ in RING] + [END] if high == FOOT else [CLEAR, END]
        faces += strip([(x, faced(x, high, z1)) for x in spots], [(x, faced(x, low, z0)) for x in (CLEAR, END)])
    return faces


def spot(point):
    return tuple(round(v, 5) + 0.0 for v in point)


def mirrored(faces, axis):
    turned = lambda corner: (tuple(-v if i == axis else v for i, v in enumerate(corner[0])), corner[1])
    return [tuple(turned(corner) for corner in face[::-1]) for face in faces]


def open_edges(faces):
    edges = {}
    for face in faces:
        for a, b in zip(face, face[1:] + face[:1], strict=True):
            edges[spot(a[0]), spot(b[0])] = (a, b)
    return {key: pair for key, pair in edges.items() if key[::-1] not in edges}


def inward(point):
    x, y = abs(point[0]), point[1]
    if y <= FOOT:
        return y
    return FOOT + (along(ARCH.share(y)) if y > SPRING else 0.0) * (SPRING - FOOT + ARCH.length(WIDE / 2)) if x < CLEAR else y


def hewn(point, across):
    x, y, z = abs(point[0]), point[1], point[2]
    length = y if across == "side" else 0.45 + BLOCK * (x if across == "level" else inward(point))
    return point, ("face", ASHLAR[0] + ASHLAR[1] * (z + DEEP) / (2 * DEEP), length)


def reveal(a, b):
    across = "side" if abs(a[0]) == abs(b[0]) == END else "level" if a[1] == b[1] and a[1] in (0.0, TOP) else "arch"
    return lambda point: hewn(point, across)


def sides(front, edge):
    levels, opened = defaultdict(set), open_edges(front)
    for face in front:
        for point, _ in face:
            x, y, z = spot(point)
            levels[x, y] |= {z, -z}
    by_line = {(a[:2], b[:2]): pair for (a, b), pair in opened.items()}
    steps, through = [], []
    for (a, b), (first, last) in opened.items():
        partner = by_line.get((b[:2], a[:2]))
        if partner and a > b:
            continue
        ends = (spot(partner[1][0])[2], spot(partner[0][0])[2]) if partner else (-a[2], -b[2])
        chains = []
        for corner, start, end in ((last, b[2], ends[1]), (first, a[2], ends[0])):
            here = spot(corner[0])[:2]
            held = sorted((z for z in levels[here] if min(start, end) <= z <= max(start, end)), reverse=start > end)
            if partner:
                made = [((*here, z), corner[1]) for z in held]
            else:
                made = [edge(a, b)((*here, z)) for z in held]
            chains.append([(abs(z - start) / max(abs(end - start), 1e-9), point) for z, point in zip(held, made, strict=True)])
        (steps if partner else through).extend(strip(*chains))
    return steps + mirrored(steps, 2) + through


def shell():
    half = ring() + field() + plinth()
    front = half + mirrored(half, 0)
    return front + mirrored(front, 2) + sides(front, reveal)


def taken(sheet, x, y):
    scale = G.PIXELS / G.SPAN
    column, row = (G.SPAN / 2 - x) * scale - 0.5, (G.SPAN / 2 + 2.2 - y) * scale - 0.5
    c, r = np.floor(column).astype(int), np.floor(row).astype(int)
    right, down = (column - c)[..., None], (row - r)[..., None]
    return (sheet[r, c] * (1 - right) + sheet[r, c + 1] * right) * (1 - down) + (sheet[r + 1, c] * (1 - right) + sheet[r + 1, c + 1] * right) * down


def carved_edge(name, share):
    half, spring, crown = CARVED[name]
    return (half, STEM + (1.0 + share) * (spring - STEM)) if share < 0.0 else Pointed(half, spring, crown).at(share)


def patches(gate):
    high, wide = round(TOP * FINE), round(END * FINE)
    y = np.interp(TOP - (np.arange(high) + 0.5) / FINE, *HEIGHTS)
    outer = Pointed(*CARVED["outer"])
    clear = [CARVED["outer"][0] if v < outer.spring else outer.at(min(outer.share(min(v, CARVED["outer"][2])), 1.0))[0] for v in y]
    x = np.maximum((np.arange(wide) + 0.5) / FINE * 0.99, np.array(clear)[:, None] + 0.06)
    face = taken(gate, np.minimum(x, END * 0.99), np.repeat(y[:, None], wide, 1))
    jamb = CARVED["inner"][1] - STEM
    turn = jamb / (jamb + (Pointed(*CARVED["inner"]).length() + outer.length()) / 2)
    shares = [v / turn - 1.0 if v < turn else (v - turn) / (1.0 - turn) for v in 1.0 - (np.arange(LONG) + 0.5) / LONG]
    inner, outside = (np.array([carved_edge(name, s) for s in shares])[:, None, :] for name in ("inner", "outer"))
    rim = np.interp([max(s, 0.0) for s in shares], *RIM)[:, None, None]
    across = ((np.arange(BAND) + 0.5) / BAND)[None, :, None] * rim
    spots = inner + (outside - inner) * across
    return face, taken(gate, spots[..., 0], spots[..., 1])


def sheet_of(folder):
    face, band = patches(G.picture(FROM, folder, KIT))
    sheet = G.Sheet()
    sheet.put("face", face)
    sheet.put("band", band)
    return sheet


def pictured(places, coords, size=(END, TOP)):
    kind, across, up = coords
    x, y, wide, high = places[kind][0]
    if kind == "face":
        across, up = across / size[0], up / size[1]
    return (x + across * wide) / G.SIDE, 1.0 - (y + (1.0 - up) * high) / G.SIDE


def meshed(faces, places, size=(END, TOP)):
    index, rings, uvs = {}, [], []
    for face in faces:
        rings.append([index.setdefault(spot(point), len(index)) for point, _ in face])
        uvs.append([pictured(places, coords, size) for _, coords in face])
    return list(index), rings, uvs


def gate(sheet):
    made = G.Gate(NAME, sheet, False)
    points, made.faces, made.uvs = meshed(shell(), sheet.places)
    made.verts = [Vector(point) for point in points]
    return made


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the elven kit's wide doorway in the stone of its own gate (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        made = G.write(NAME, sheet_of(folder), folder, args.out, gate)
    print("elven_gates: %s %d triangles" % (NAME, len(made.faces)))


if __name__ == "__main__":
    main()
