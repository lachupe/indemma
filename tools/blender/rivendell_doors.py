import math
import os
import sys
from itertools import pairwise, starmap

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import closed_solids as C  # noqa: E402
import dwarven_gates as G  # noqa: E402
import elven_gates as E  # noqa: E402
import rivendell_parts as R  # noqa: E402

CLEAR, SPRING, CROWN, END, DEEP = 0.85, 2.04, 3.6, 2.2, 0.7
ARCH = E.Pointed(CLEAR, SPRING, CROWN)
RING = ((0.0, 0.6), (0.054, 0.62), (0.072, 0.7), (0.104, 0.7), (0.118, 0.65), (0.282, 0.65), (0.3, 0.7), (0.335, 0.7))
CHANNEL, WIDE = 4, 0.36
STEPS, NEAR = 14, 0.02
BEHIND = 0.004
FRONT = tuple((y, DEEP - BEHIND + z * 2 * DEEP / R.DEEP) for y, z in (*R.FOOT, *R.HEAD))
TONES = ((1.0, 1.0), (0.86, 1.0), (1.0, 1.0), (1.0, 1.0), (1.0, 0.8), (0.8, 0.8), (0.8, 1.0), (1.0, 1.0))
FOOT, FRIEZE = len(R.FOOT) - 1, len(R.FOOT) + R.HEAD_FIELD
BOW_LONG = 760

LEAF, THICK = 0.82, 0.06
STILE, SUNK, BEVEL = 0.11, 0.034, 0.022
LOWER, UPPER = (0.24, 0.98), 1.12
CARVED, LEAF_FINE = 0.5, 240

POST = ((0.632, 0.0, 0.94), (0.65, 0.02, 1.0), (0.65, 0.27, 1.0), (0.628, 0.3, 0.92), (0.628, 0.325, 0.95), (0.58, 0.345, 0.88), (0.56, 0.6, 1.0), (0.535, 0.62, 0.86),
        (0.5, 0.65, 0.95), (0.5, 3.79, 0.86), (0.538, 3.805, 1.0), (0.55, 3.835, 1.0), (0.55, 3.85, 1.0), (0.52, 3.866, 0.8), (0.52, 4.054, 0.8), (0.55, 4.07, 1.0),
        (0.6, 4.09, 1.0), (0.6, 4.15, 1.0))
POST_SHAFT, POST_FRIEZE, POST_TIP, POST_AT = 8, 13, 4.15, -0.5
NICHE = (0.26, 0.86, 2.5, 3.5)

ROUND = 20
SLAB = (0.882, 0.8605, 0.18)
FOOT_ROUND = ((0.7, 0.18, 0.8), (0.72, 0.21, 0.95), (0.72, 0.3, 1.0), (0.69, 0.345, 0.9), (0.55, 0.37, 0.78), (0.53, 0.4, 0.82), (0.565, 0.43, 0.95), (0.588, 0.49, 1.0),
              (0.565, 0.56, 0.95), (0.42, 0.6, 0.82), (0.362, 0.66, 0.92), (0.362, 0.75, 1.0))
SHAFT = ((0.362, 0.0, 1.0), (0.362, 2.0, 1.0))
HEAD_ROUND = ((0.362, 0.0, 1.0), (0.362, 0.1, 0.9), (0.44, 0.115, 0.95), (0.478, 0.16, 1.0), (0.44, 0.205, 0.9), (0.375, 0.22, 0.8), (0.4, 0.4, 0.9), (0.48, 0.56, 0.96), (0.6, 0.69, 1.0), (0.6, 0.73, 0.86))
BELL = (5, 8)
ROOTS = (4, 9)
STEM = (0, 1)
MOTIFS = ("spray", "star", "lancet")
ABACUS = ((0.61, 0.73, 0.86), (0.655, 0.765, 1.0), (0.655, 0.86, 1.0), (0.62, 0.9, 1.0))


def shaded(kind, along, tone):
    return kind + "-shade", (along + C.WIDE / 2) / (C.WIDE + C.HIGH), tone


def tile(x):
    return abs((x + R.TILE) % (2 * R.TILE) - R.TILE)


def depth_at(y):
    return float(np.interp(y, *zip(*FRONT, strict=True)))


def outer_shares():
    lines = [ARCH.share(y, WIDE) for y, _ in FRONT if SPRING < y < ARCH.at(1.0, WIDE)[1]]
    plain = [i / STEPS for i in range(STEPS + 1)]
    return sorted(lines + [s for s in plain if s in (0.0, 1.0) or min((abs(s - line) for line in lines), default=1.0) > NEAR])


def ringed(share, out):
    return (CLEAR + out, FRONT[FOOT][0]) if share < 0.0 else ARCH.at(share, out)


def ring(solid):
    even = [-1.0, *(i / STEPS for i in range(STEPS + 1))]
    rows = [[(s, (*ringed(s, out), z)) for s in even] for out, z in RING]
    rows.append([(s, (x, y, depth_at(y))) for s in (-1.0, *outer_shares()) for x, y in (ringed(s, WIDE),)])
    tones = (0.95, 0.9, 1.0, 1.0, 0.82, 0.82, 1.0, 1.0, 0.88)
    for i, (left, right) in enumerate(pairwise(rows)):
        if i != CHANNEL:
            solid.band(left, right, tones[i:i + 2])
            continue
        for kind, low, high in (("vine", -1.0, 0.0), ("bow", 0.0, 1.0)):
            solid.pictured(*([(s, (point, (kind, across, s - low))) for s, point in row if low <= s <= high] for across, row in ((1.0, left), (0.0, right))))


def faceted(solid, outline, peak, z):
    for i, (a, b) in enumerate(pairwise([*outline, outline[0]])):
        shade = 0.68 if i % 2 else 0.85
        solid.face(((*a, z), (*b, z), peak), (shade, shade, 1.0))


def leaf_spray(solid, z):
    def point(angle, length, across=0):
        dx, dy = math.sin(math.radians(angle)), math.cos(math.radians(angle))
        return 1.53 + length * dx + across * dy, 2.93 + length * dy - across * dx

    outline = []
    leaves = ((-70, 0.54, 0.07), (-35, 0.61, 0.083), (0, 0.69, 0.098), (35, 0.61, 0.083), (70, 0.54, 0.07), (180, 0.29, 0.06))
    for (angle, length, half), valley in zip(leaves, (-125, -52.5, -17.5, 17.5, 52.5, 125), strict=True):
        ridge = length * 0.58
        outline.extend((point(valley, 0.085), point(angle, ridge, -half), point(angle, length), point(angle, ridge, half)))
    for i, (angle, length, half) in enumerate(leaves):
        leaf = [(1.53, 2.93), *outline[4 * i:4 * i + 4], outline[(4 * i + 4) % len(outline)]]
        faceted(solid, leaf, (*point(angle, length * 0.58), z + half), z)
    return [outline]


def field(solid, relief):
    edge = [ringed(s, WIDE) for s in (-1.0, *outer_shares())]
    apex = edge[-1][1]
    marks = [float(x) for x in range(1, math.ceil(END))]
    lined = {FRONT[FRIEZE][0], FRONT[FRIEZE + 1][0]}
    for i, ((low, z0), (high, z1)) in enumerate(pairwise(FRONT)):
        if i < FOOT:
            continue
        inner = [(x, y) for x, y in edge if low - 1e-6 < y < high + 1e-6]
        if high > apex:
            inner = ([] if low < apex else [(0.0, low)]) + inner + [(0.0, high)]
        place = lambda x, y, z0=z0, z1=z1, low=low, high=high: (x, y, z0 + (z1 - z0) * (y - low) / (high - low))
        cuts = marks if i == FRIEZE else []
        lefts = [inner, *([(x, low), (x, high)] for x in cuts)]
        rights = [*([(x, low), (x, high)] for x in cuts), [(END, low), (END, high)]]
        first, last = (0.86, 0.8) if i == FRIEZE else TONES[i - FOOT]
        for left, right in zip(lefts, rights, strict=True):
            if i == FRIEZE:
                paint = lambda x, y, low=low, high=high: ("frieze", (y - low) / (high - low), tile(x))
            elif min(first, last) < C.PLAIN:
                paint = lambda x, y, low=low, high=high, first=first, last=last: shaded("stone", x, first + (last - first) * (y - low) / (high - low))
            else:
                paint = None
            below, above = ([(x, y) for x in marks] if y in lined and not cuts else [] for y in (low, high))
            holes = relief(solid, z0) if i == FOOT and relief else ()
            solid.fill([*below, *right, *above[::-1], *left[::-1]], place, holes, paint=paint)


def doorway(relief):
    face, back = C.Solid(wide=2 * END), C.Solid(wide=2 * END)
    ring(face)
    field(face, relief)
    corners = [CLEAR, CLEAR + WIDE, END]
    for i, ((low, z0), (high, z1)) in enumerate(pairwise(FRONT[:FOOT + 1])):
        tops = corners if i == FOOT - 1 else [CLEAR, END]
        face.band([(x, (x, low, z0)) for x in (CLEAR, END)], [(x, (x, high, z1)) for x in tops], ((0.94, 1.0, 1.0, 0.92, 0.95, 0.88)[i:i + 2]))
    foot, level = FRONT[FOOT]
    face.fill([(CLEAR, level), *((CLEAR + out, z) for out, z in RING), (CLEAR + WIDE, level)], lambda x, z: (x, foot, z))
    for turn in (1.0, -1.0):
        for hand in (1.0, -1.0):
            back.faces += [(tuple((hand * x, y, turn * z) for x, y, z in points), coords) for points, coords in face.faces]
    inner, top = RING[0][1], FRONT[-1][1]
    for hand in (1.0, -1.0):
        ends = [(z, y) for y, z in FRONT]
        back.fill([*ends, *((-z, y) for z, y in ends[::-1])], lambda z, y, hand=hand: (hand * END, y, z))
        low = ends[:FOOT + 1]
        back.fill([*low, *((-z, y) for z, y in low[::-1])], lambda z, y, hand=hand: (hand * CLEAR, y, z))
        back.fill([(inner, foot), (inner, SPRING), (-inner, SPRING), (-inner, foot), (-level, foot), (level, foot)], lambda z, y, hand=hand: (hand * CLEAR, y, z), tone=0.95)
        rows = [[(s, (hand * x, y, z)) for s in (i / STEPS for i in range(STEPS + 1)) for x, y in (ARCH.at(s),)] for z in (inner, -inner)]
        back.band(*rows, (0.95, 0.95))
        back.band([(0, (hand * CLEAR, 0.0, FRONT[0][1])), (1, (hand * CLEAR, 0.0, -FRONT[0][1]))], [(0, (hand * END, 0.0, FRONT[0][1])), (1, (hand * END, 0.0, -FRONT[0][1]))])
        back.band([(0, (0.0, C.HIGH, top)), (1, (0.0, C.HIGH, -top))], [(0, (hand * END, C.HIGH, top)), (1, (hand * END, C.HIGH, -top))])
    return back


def bow(finish, repeats):
    wide = round((RING[CHANNEL + 1][0] - RING[CHANNEL][0]) * 540)
    if finish.waves:
        return R.waves(finish, wide, BOW_LONG, 1, 17, False)
    y, x = np.mgrid[:BOW_LONG, :wide]
    across = np.abs(2 * (x + 0.5) / wide - 1)
    along = np.abs(2 * ((y + 0.5) * repeats / BOW_LONG % 1) - 1)
    arch = np.abs(across - 0.78 * (1 - along ** 2))
    lancet = np.interp(arch, (0, 0.09, 0.17, 0.24), (1.05, 0.91, 0.55, 0.68))
    leaf = np.interp(across + along * 0.62, (0, 0.31, 0.42), (1.05, 0.84, 0.55))
    return np.maximum(lancet, leaf)[..., None] * finish.white


def stone_sheet(gate, finish, carved, fine=150, repeats=6):
    sheet = G.Sheet()
    for kind in carved:
        sheet.put(kind, bow(finish, repeats) if kind == "bow" else R.carving(gate, finish, kind), R.CUT)
    sheet.put("stone", R.stone(gate, finish, round(C.WIDE * fine), round(C.HIGH * fine)), R.ROUGH)
    sheet.put("stone-shade", R.shade(finish.white))
    return sheet


def gate_sheet(gate, finish, repeats=6):
    sheet = stone_sheet(gate, finish, ("vine", "bow", "frieze"), repeats=repeats)
    sheet.waves = finish.waves
    return sheet


def gate_frame(part):
    C.laid(part, doorway(None if part.sheet.waves else leaf_spray))


def bent(inset, low, steps=STEPS):
    reach, far = ARCH.radius - inset, LEAF - inset
    xs = np.linspace(far, inset, steps + 1)
    return [(inset, low), (far, low), *((float(x), SPRING + math.sqrt(reach ** 2 - (x - ARCH.middle) ** 2)) for x in xs)]


def leaf_solids():
    solid = C.Solid("oak", 2 * LEAF)
    outline = bent(0.0, 0.0)
    boxed = lambda by: [(STILE + by, LOWER[0] + by), (LEAF - STILE - by, LOWER[0] + by), (LEAF - STILE - by, LOWER[1] - by), (STILE + by, LOWER[1] - by)]
    arched = lambda by: bent(STILE + by, UPPER + by)
    for hand in (1.0, -1.0):
        place = lambda z, hand=hand: lambda x, y: (x - LEAF / 2, y, hand * z)
        solid.fill(outline, place(THICK), [boxed(0.0), arched(0.0)])
        for shape, kind in ((boxed, "low"), (arched, "tall")):
            rings = [list(starmap(place(z), shape(by))) for by, z in ((0.0, THICK), (0.012, THICK - 0.004), (BEVEL, SUNK))]
            solid.loops(rings, (0.9, 0.96, 0.62))
            flat = shape(BEVEL)
            (x0, y0), (x1, y1) = np.min(flat, 0), np.max(flat, 0)
            solid.fill(flat, place(SUNK), paint=lambda x, y, kind=kind, x0=x0, x1=x1, y0=y0, y1=y1: (kind, (x - x0) / (x1 - x0), (y - y0) / (y1 - y0)))
    solid.loops([[(x - LEAF / 2, y, z) for x, y in outline] for z in (-THICK, THICK)], (0.8, 0.8))
    return solid


def inlaid(colour, cut, wide, high, seed):
    board = R.wood(colour, wide, high, 26, seed)
    tone = cut.mean(2) / np.percentile(cut, 85)
    rows, columns = cut.shape[:2]
    top, left = (high - rows) // 2, (wide - columns) // 2
    y, x = np.mgrid[0:rows, 0:columns]
    edge = np.clip(np.minimum.reduce([x, columns - 1 - x, y, rows - 1 - y]) / 6.0, 0.0, 1.0)
    board[top:top + rows, left:left + columns] *= (1.0 + (tone - 1.0) * CARVED * 1.4 * edge)[..., None]
    return np.clip(board, 0.0, 1.0)


def resized(picture, wide, high):
    rows, columns = picture.shape[:2]
    return picture[np.ix_(((np.arange(high) + 0.5) / high * rows).astype(int), ((np.arange(wide) + 0.5) / wide * columns).astype(int))]


def leaf_sheet(gate, finish):
    sheet = G.Sheet()
    wide, low, tall = (round(v * LEAF_FINE) for v in (LEAF - 2 * (STILE + BEVEL), LOWER[1] - LOWER[0] - 2 * BEVEL, bent(STILE + BEVEL, 0.0)[-1][1] - UPPER - BEVEL))
    vine = R.carving(gate, finish, "vine")
    palm = R.waves(finish, 90, 122, 1, 3, False) if finish.waves else R.carving(gate, finish, "palm")
    sheet.put("oak", R.wood(finish.frame, 240, 1000, 34, 11), R.GRAIN)
    sheet.put("oak-shade", R.shade(finish.frame))
    sheet.put("tall", inlaid(finish.frame, resized(vine, 62, 430), wide, tall, 12), R.GRAIN)
    sheet.put("low", inlaid(finish.frame, resized(palm, 90, 122), wide, low, 13), R.GRAIN)
    return sheet


def square(half, y, deep=None):
    deep = deep or half
    return [(-half, y, -deep), (half, y, -deep), (half, y, deep), (-half, y, deep)]


def capped(solid, *rings):
    for points in rings:
        solid.fill([(x, z) for x, _, z in points], lambda x, z, y=points[0][1]: (x, y, z))


def corner(part):
    solid = C.Solid()
    half, spring, crown = NICHE[0], *NICHE[2:]
    arch = E.Pointed(half, spring, crown)
    for i, ((below, y0, t0), (above, y1, t1)) in enumerate(pairwise(POST)):
        rings = square(below, y0), square(above, y1)
        if i == POST_FRIEZE:
            for k in range(4):
                solid.pictured(*([(u, (points[(k + u) % 4], ("frieze", float(up), float(u)))) for u in (0, 1)] for up, points in enumerate(rings)))
        elif i != POST_SHAFT:
            solid.loops(rings, (t0, t1))
            continue
        else:
            for c, s in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                place = lambda u, v, h, c=c, s=s, below=below: (c * u + s * (below + h), v, c * (below + h) - s * u)

                def shape(by):
                    right = [arch.at(t / 8, -by) for t in range(9)]
                    return [(-half + by, NICHE[1] + by), (half - by, NICHE[1] + by), *right, *((-x, y) for x, y in right[-2::-1])]

                solid.fill([(-below, y0), (below, y0), (below, y1), (-below, y1)], lambda u, v, place=place: place(u, v, 0.0), [shape(0.0)])
                solid.loops([[place(u, v, h) for u, v in shape(by)] for by, h in ((0.0, 0.0), (0.02, -0.03), (0.05, -0.03))], (0.95, 0.76, 0.9))
                solid.fill(shape(0.05), lambda u, v, place=place: place(u, v, -0.03))
    top, tip = square(*POST[-1][:2]), (0.0, POST_TIP, 0.0)
    for a, b in pairwise([*top, top[0]]):
        solid.face((a, b, tip))
    capped(solid, square(*POST[0][:2]))
    C.laid(part, solid, lambda point: (point[0] + POST_AT, point[1], point[2] + POST_AT))


def turned(half, y):
    return [(half * math.cos(math.tau * i / ROUND), y, half * math.sin(math.tau * i / ROUND)) for i in range(ROUND)]


def relief(wide, high, motif, shaft):
    row, col = np.mgrid[0:high, 0:wide]
    y = 1.0 - (row + 0.5) / high
    x = (col + 0.5) / wide - 0.5
    stretch = high / wide
    if shaft:
        x -= 0.095 * np.sin(math.tau * y)
    carving = np.zeros_like(y)

    def ridge(distance, half):
        np.maximum(carving, np.maximum(0.0, 1.0 - np.abs(distance) / half) ** 0.65, out=carving)

    def leaf(cx, cy, tilt, length, breadth):
        dx, dy = x - cx, (y - cy) * stretch
        along = dx * math.sin(tilt) + dy * math.cos(tilt)
        across = dx * math.cos(tilt) - dy * math.sin(tilt)
        ridge(np.abs(along) / length + np.abs(across) / breadth, 1.0)

    curve = np.sin(math.pi * y)
    ridge(np.abs(x) - 0.36 * curve ** 0.75, 0.028)
    if shaft:
        stems = 0.255 * np.abs(np.sin(math.tau * y))
        ridge(np.abs(x) - stems, 0.022)
        if motif == "star":
            carving[np.hypot(x, (y - 0.5) * stretch) < 0.25] = 0.0
        elif motif == "lancet":
            carving[np.abs(y - 0.5) * stretch < 0.29] = 0.0
        else:
            carving[np.abs(y - 0.5) * stretch < 0.15] = 0.0
        for side in (-1, 1):
            for height, angle in ((0.19, 0.52), (0.32, -0.5), (0.68, 0.5), (0.81, -0.52)):
                leaf(side * 0.18, height, side * angle, 0.16, 0.043)
    centre = 0.5 if shaft else 0.55
    size = 0.25 if shaft else 0.22
    if motif == "star":
        ridge(np.hypot(x, (y - centre) * stretch) - size, 0.019)
        for ray in range(8):
            angle = ray * math.pi / 4
            reach = size * (0.48 if ray % 2 == 0 else 0.36)
            leaf(reach * math.sin(angle), centre + reach * math.cos(angle) / stretch, angle, reach, 0.045)
    elif motif == "spray":
        for ray in range(-2, 3):
            angle = ray * 0.61
            reach = size * (0.84 - 0.15 * abs(ray))
            leaf(reach * math.sin(angle), centre + (reach * math.cos(angle) - size * 0.67) / stretch, angle, reach, 0.05)
    else:
        ridge(np.abs(x) - 0.155 * (1.0 - ((y - centre) * stretch / (size * 1.36)) ** 2), 0.021)
        leaf(0.0, centre, 0.0, size, 0.074)
    return carving * np.minimum(1.0, curve * 10)


def pillar_sheet(gate, finish, zone):
    if finish.waves:
        return head_sheet(gate, finish) if zone == BELL else stone_sheet(gate, finish, ())
    shaft = zone == STEM
    wide, high = 188, {STEM: 780, BELL: 208, ROOTS: 128}[zone]
    sheet = stone_sheet(gate, finish, (), 72)
    field = R.stone(gate, finish, wide, high)
    for motif in MOTIFS:
        cut = relief(wide, high, motif, shaft)
        tone = 0.81 + 0.32 * cut - 0.15 * np.exp(-((cut - 0.14) / 0.13) ** 2)
        sheet.put(motif, np.minimum(1.0, field * tone[..., None]), R.CUT)
    return sheet


def fluted(levels, zone, rings):
    start, end = zone
    for i in range(start + 1, end):
        rise = (levels[i][1] - levels[start][1]) / (levels[end][1] - levels[start][1])
        depth = math.sin(math.pi * rise) * (0.11 if zone == BELL else 0.065)
        for k, (x, y, z) in enumerate(rings[i]):
            scale = 1.0 + depth * (1 if k % 2 else -0.6)
            rings[i][k] = (x * scale, y, z * scale)


def carved_band(solid, a, b, low, high, facets):
    sequence = ("spray", "star", "lancet", "spray", "lancet")
    for k in range(ROUND):
        panel, offset = divmod(k, facets)
        kind = sequence[panel % len(sequence)]
        solid.pictured(*([(u, (points[(k + u) % ROUND], (kind, (offset + u) / facets, up))) for u in (0, 1)] for points, up in ((a, low), (b, high))))


def lathe(part, levels, zone):
    solid = C.Solid()
    rings = [turned(half, y) for half, y, _ in levels]
    carved = "spray" in part.sheet.places
    if carved:
        fluted(levels, zone, rings)
    elif zone != BELL:
        zone = None
    for i, (a, b) in enumerate(pairwise(rings)):
        if zone and zone[0] <= i < zone[1]:
            low, high = ((levels[k][1] - levels[zone[0]][1]) / (levels[zone[1]][1] - levels[zone[0]][1]) for k in (i, i + 1))
            if carved:
                carved_band(solid, a, b, low, high, 4 if zone == STEM else 2)
                continue
            each = ROUND // 5
            for k in range(ROUND):
                spots = [(abs((k + u) / each * 2 % 2 - 1.0)) for u in (0, 1)]
                solid.pictured(*([(u, (points[(k + u) % ROUND], ("palm", spots[u], up))) for u in (0, 1)] for points, up in ((a, low), (b, high))))
        else:
            solid.loops([a, b], (levels[i][2], levels[i + 1][2]))
    capped(solid, rings[0], rings[-1])
    return solid


def pillar_foot(part):
    slab = C.Solid()
    wide, deep, high = SLAB
    rings = [square(wide - by, y, deep - by) for by, y in ((0.0, 0.0), (0.0, high - 0.025), (0.025, high))]
    slab.loops(rings, (0.96, 1.0, 1.0))
    capped(slab, rings[0], rings[-1])
    C.laid(part, slab)
    C.laid(part, lathe(part, FOOT_ROUND, ROOTS))


def pillar_shaft(part):
    C.laid(part, lathe(part, SHAFT, STEM))


def pillar_head(part):
    C.laid(part, lathe(part, HEAD_ROUND, BELL))
    slab = C.Solid()
    rings = [square(half, y) for half, y, _ in ABACUS]
    slab.loops(rings, [tone for _, _, tone in ABACUS])
    capped(slab, rings[0], rings[-1])
    C.laid(part, slab)


def head_sheet(gate, finish):
    sheet = stone_sheet(gate, finish, (), 150)
    sheet.put("palm", R.waves(finish, 160, 200, 1, 3, False) if finish.waves else R.carving(gate, finish, "palm"), R.CUT)
    return sheet


PARTS = {"corner": (corner, lambda gate, finish: stone_sheet(gate, finish, ("frieze",))),
         "gate": (gate_frame, gate_sheet),
         "door-leaf": (lambda part: C.laid(part, leaf_solids()), leaf_sheet),
         "pillar-foot": (pillar_foot, lambda gate, finish: pillar_sheet(gate, finish, ROOTS)),
         "pillar-shaft": (pillar_shaft, lambda gate, finish: pillar_sheet(gate, finish, STEM)),
         "pillar-head": (pillar_head, lambda gate, finish: pillar_sheet(gate, finish, BELL))}


if __name__ == "__main__":
    R.run(PARTS, {finish: tuple(PARTS) for finish in R.FINISHES}, "Models the doorway, leaf, corner post and pillar of Rivendell's and the Grey Havens' houses (docs/current/house-parts.md)")
