import argparse
import math
import os
import shutil
import sys
import tempfile
from collections import namedtuple
from itertools import pairwise

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import closed_solids as C  # noqa: E402
import dwarven_gates as G  # noqa: E402
import elven_gates as E  # noqa: E402

HALF, TOP = C.WIDE / 2, C.HIGH

DEEP, FACE, BAND = 0.6, -0.05, 3.85
FOOT = ((0.0, -0.02), (0.02, 0.0), (0.27, 0.0), (0.3, -0.022), (0.325, -0.022), (0.34, FACE))
HEAD = ((3.79, FACE), (3.805, -0.012), (3.835, 0.0), (BAND, 0.0), (3.866, -0.03), (4.054, -0.03), (4.07, 0.0), (TOP, 0.0))
HEAD_FIELD = 4

CLEAR, SILL, SPRING, RIM = 0.9, 1.1, 2.2, 0.12
ROUND = 20

LINING, BOARD = 0.15, -0.022
SKIRT = ((0.0, 0.0), (0.2, 0.0), (0.225, BOARD))
RAIL = ((0.86, BOARD), (0.872, -0.004), (0.9, 0.0), (0.955, 0.0), (0.98, BOARD))
CROWN = ((3.72, BOARD), (3.74, -0.012), (3.86, -0.012), (3.9, 0.0), (TOP, 0.0))
PITCH, STILE = 1.0, 0.22
QUARTER = HALF / 2
LEDGE = ((0.0, 0.0), (0.0, 0.03), (0.018, 0.05), (0.034, 0.05), (0.046, 0.026), (0.234, 0.026), (0.246, 0.055), (0.262, 0.08), (0.3, 0.08), (0.3, 0.0))
FIELD = 4
STRUT = ((0.045, -1.3), (0.06, -1.05), (0.1, -0.8), (0.17, -0.555), (0.27, -0.33), (0.4, -0.135), (0.55, 0.02), (0.71, 0.14), (0.86, 0.225))

ARCH, RISE, WIDE = 1.4, 2.2, 0.3
SHRINK = WIDE / E.WIDE
RING = tuple((out * SHRINK, 0.3 + (z - 0.655)) for out, z in E.RING)
BEND = 24
CORBEL = (*((1.83 + 0.29 * math.sin(t), 0.012 + 0.27 * (1.0 - math.cos(t)), 0.257 + 0.035 * (1.0 - math.cos(t))) for t in (math.pi / 12 * k for k in range(7))),
          (2.135, 0.3, 0.3), (RISE, 0.3, 0.3))
PIER = ((0.3, 0.0, 0.94), (0.3, 0.2, 1.0), (0.27, 0.225, 0.9), (0.27, 0.26, 0.95), (0.21, 0.32, 0.86), (0.21, 1.74, 0.92), (0.23, 1.76, 0.96), (0.23, 1.785, 0.88),
        (0.262, 1.83, 0.93), (0.262, 2.115, 0.97), (0.3, 2.135, 1.0), (0.3, RISE, 1.0), (0.24, RISE, 1.0), (0.24, TOP, 1.0))
POST = ((0.2, 0.0, 0.94), (0.2, 0.12, 1.0), (0.165, 0.155, 0.88), (0.165, 0.93, 0.9), (0.185, 0.955, 0.95), (0.2, 0.985, 1.0), (0.2, 1.06, 1.0), (0.05, 1.15, 0.97))

JAMB = (-1.222, 0.224, 0.44, 1.55)
PALM = (-0.14, 0.28, 3.725, 0.38)
LEAF = ((0.0, 0.0), (0.05, 0.085), (0.098, 0.13), (0.127, 0.225), (0.06, 0.183), (0.037, 0.14), (0.043, 0.23), (0.022, 0.315), (0.0, 0.365))
LIGHT, CARVED = 0.765, 0.62
FRIEZE = (-1.222, 0.224, 0.44, 1.176)
TILE = 1.0
TUCK = (0.06, 0.04)
CUT, ROUGH, GRAIN = 4.0, 6.0, 8.0
Finish = namedtuple("Finish", "white mottle grain frame waves")
POST_WOOD = (0.88, 0.815, 0.69)
FINISHES = {
    "rivendell": Finish((0.93, 0.885, 0.775), 0.035, 0.22, POST_WOOD, False),
    "havens": Finish((0.835, 0.862, 0.872), 0.075, 0.42, (0.62, 0.635, 0.615), True),
}
RAILING = (0.9, 0.89, 0.868)
DARK_RAILING = (0.315, 0.335, 0.32)
PALE, PANE = (0.77, 0.655, 0.49), (0.71, 0.75, 0.71)
STAINED = (0.335, 0.24, 0.165)


def railing(finish):
    return finish if finish.waves else finish._replace(white=RAILING)


def about(depth):
    return lambda point: (-point[0], point[1], -depth - point[2])


def clouds(wide, high, spans, seed):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:high, 0:wide]
    out = np.zeros((high, wide))
    for waves, share in spans:
        for _ in range(7):
            across, up = rng.integers(0, waves + 1), rng.uniform(-waves, waves)
            out += share * np.cos(math.tau * across * x / wide + rng.uniform(0, math.tau)) * np.cos(math.tau * up * y / high + rng.uniform(0, math.tau))
    return out / 7


def whitened(patch, finish):
    grey = patch.mean(2, keepdims=True) / LIGHT
    return np.clip(np.array(finish.white) * (1.0 - (1.0 - grey) * CARVED), 0.0, 1.0)


def stone(gate, finish, wide, high):
    metres = C.WIDE / wide
    x, y = np.meshgrid(np.arange(wide) * metres, np.arange(high) * metres)
    left, low, span, rise = 1.7, 2.97, 0.45, 0.42
    there_and_back = lambda v, length: length - np.abs(v % (2 * length) - length)
    grain = E.taken(gate, left + there_and_back(x, span), low + there_and_back(y, rise)).mean(2)
    tone = 1.0 + finish.mottle * clouds(wide, high, ((3, 1.0), (9, 0.7), (26, 0.45)), 407) + finish.grain * (grain - grain.mean())
    return np.clip(np.array(finish.white) * tone[..., None], 0.0, 1.0)


def wood(colour, wide, high, streaks, seed, sideways=False):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:high, 0:wide] / (wide if sideways else high)
    if sideways:
        x, y, streaks = y, x, max(2, streaks * high // wide)
    out = np.zeros(x.shape)
    for _ in range(24):
        waves = rng.uniform(2, streaks)
        sway = rng.uniform(0.0, 0.012) * np.sin(math.tau * (rng.integers(1, 4) * y + rng.uniform()))
        out += np.sin(math.tau * (waves * (x + sway) + rng.uniform()))
    return np.clip(np.array(colour) * (1.0 + 0.0075 * out[..., None]), 0.0, 1.0)


def halved(picture):
    middle = picture.shape[1] // 2
    share = np.linspace(0.0, 1.0, middle)
    share = (share * share * (3.0 - 2.0 * share))[:, None]
    return picture[:, :middle] * (1.0 - share) + picture[:, -middle:] * share


def shade(colour, wide=128, high=64):
    tone = (1.0 - (np.arange(high) + 0.5) / high)[:, None, None]
    return np.clip(np.array(colour) * np.repeat(tone, wide, 1), 0.0, 1.0)


def waves(finish, across, along, count, rows, turned=True):
    high, wide = (across, along) if turned else (along, across)
    y, x = np.mgrid[0:high, 0:wide]
    run, up = (x + 0.5) / wide * count, (y + 0.5) / high * rows
    line = np.zeros(run.shape)
    for row in range(-1, rows + 1):
        crest = 1.0 - np.abs(np.sin(math.pi * (run + 0.5 * (row % 2)))) ** 0.65
        line = np.maximum(line, np.exp(-(((up - row - 0.2 - 0.55 * crest) / 0.16) ** 2)))
    lit = np.clip(-np.gradient(line, axis=0) * high / rows / 40.0, -0.12, 0.12)
    picture = np.clip(np.array(finish.white) * (0.8 + 0.2 * line + lit)[..., None], 0.0, 1.0)
    return picture.transpose(1, 0, 2) if turned else picture


def region(gate, finish, place, fine):
    left, wide, low, high = place
    columns, rows = round(wide * fine), round(high * fine)
    x = left + wide * (1.0 - (np.arange(columns) + 0.5) / columns)
    y = low + high * (1.0 - (np.arange(rows) + 0.5) / rows)
    around = [E.taken(gate, *np.meshgrid(x + dx, y + dy)) for dx in (-0.003, 0.003) for dy in (-0.003, 0.003)]
    return whitened(np.mean(around, 0), finish)


def ribbon(vine, finish):
    rim = round(vine.shape[1] * 0.17)
    out = np.pad(vine, ((0, 0), (rim, rim), (0, 0)), "edge")
    edge = np.minimum(np.arange(out.shape[1]), np.arange(out.shape[1])[::-1]) / rim
    tone = np.interp(edge, (0.0, 0.15, 0.7, 0.86, 1.0), (0.9, 1.03, 1.0, 0.86, 0.74))
    out[:, edge < 1.0] = (np.array(finish.white) * tone[:, None])[edge < 1.0]
    return np.clip(out, 0.0, 1.0)


def carving(gate, finish, kind):
    if kind == "arch":
        return whitened(E.patches(gate)[1], finish)
    if kind == "palm":
        return region(gate, finish, PALM, 430)
    if finish.waves:
        return {"frieze": lambda: waves(finish, 96, 506, 4, 2), "vine": lambda: waves(finish, 96, 667, 1, 14, False), "ribbon": lambda: ribbon(waves(finish, 96, 667, 5, 1), finish)}[kind]()
    return {"frieze": lambda: region(gate, finish, FRIEZE, 430), "vine": lambda: region(gate, finish, JAMB, 430), "ribbon": lambda: ribbon(region(gate, finish, JAMB, 430), finish)}[kind]()


def valley_relief(plain, half, window):
    high, wide = plain.shape[:2]
    x = np.abs((np.arange(wide) + 0.5) / wide - 0.5)[None, :] * (2 * half)
    y = (1.0 - (np.arange(high) + 0.5) / high)[:, None] * TOP
    cut = np.zeros((high, wide))
    ribs = np.full_like(cut, np.inf)

    def bevel(distance, width):
        np.maximum(cut, np.interp(distance / width, (-0.65, 0.0, 0.52, 1.0), (0.0, 1.0, 0.78, 0.0)), out=cut)

    def shoot(root, tip, bow, width, leaves=()):
        a, b = root
        dx, dy = tip[0] - a, tip[1] - b
        span = math.hypot(dx, dy)
        along = ((x - a) * dx + (y - b) * dy) / span ** 2
        across = ((y - b) * dx - (x - a) * dy) / span
        t = np.clip(along, 0.0, 1.0)
        distance = np.hypot(across - 4 * bow * t * (1 - t), (along - t) * span)
        np.minimum(ribs, distance - width, out=ribs)
        for u, side, size in leaves:
            lean = 4 * bow * (1 - 2 * u)
            angle = math.atan2(lean, span) + side * 0.67
            p, q = (along - u) * span, across - 4 * bow * u * (1 - u)
            length = (p * math.cos(angle) + q * math.sin(angle)) / size
            vein = q * math.cos(angle) - p * math.sin(angle)
            blade = size * length * (1 - length)
            bevel(np.abs(vein - side * blade * 0.38) - blade * 0.76, 0.024)
            bevel(np.abs(vein - side * blade * 0.38) - blade * 0.08, 0.012)

    def halo(at, reach):
        distance = np.hypot(x, y - at)
        np.minimum(ribs, np.abs(distance - reach - 0.032) - 0.032, out=ribs)

    sprig = ((0.23, 1, 0.24), (0.44, -1, 0.27), (0.65, 1, 0.23))
    if window:
        shoot((1.24, 0.66), (1.24, 2.26), -0.19, 0.031, sprig)
        shoot((1.24, 2.26), (0.0, 3.64), -0.27, 0.032, sprig)
        shoot((1.24, 2.26), (1.66, 3.32), -0.14, 0.023, sprig)
        shoot((0.0, 0.63), (1.24, 0.66), -0.09, 0.027, ((0.16, 1, 0.29), (0.47, 1, 0.23)))
        for angle in np.arange(4) * math.pi / 4:
            p, q = x * math.cos(angle), (y - 0.68) * math.sin(angle)
            bevel(np.abs(x * math.sin(angle) - (y - 0.68) * math.cos(angle)) + 0.24 * np.abs(p + q), 0.054)
    elif half == HALF:
        halo(2.62, 0.49)
        shoot((0.0, 0.62), (0.0, 2.06), -0.29, 0.035, sprig)
        shoot((0.0, 0.62), (1.58, 2.26), -0.42, 0.034, sprig)
        shoot((0.55, 2.62), (1.58, 2.26), -0.23, 0.031, sprig)
        shoot((0.0, 3.62), (1.58, 2.26), 0.24, 0.047)
        shoot((1.58, 2.26), (1.61, 0.68), -0.10, 0.036)
        shoot((1.61, 0.68), (0.0, 0.62), 0.075, 0.026)
    else:
        shoot((0.0, 0.59), (0.0, 3.6), -0.56, 0.034)
        shoot((0.0, 0.59), (0.0, 2.14), -0.24, 0.029, sprig)
        shoot((0.0, 2.14), (0.0, 3.6), -0.26, 0.026)
        shoot((0.0, 0.59), (0.64, 1.45), 0.09, 0.022, ((0.52, -1, 0.22),))
    bevel(np.abs(ribs), 0.024)
    tone = np.interp(cut, (0.0, 0.44, 0.82, 1.0), (1.0, 0.94, 0.76, 0.55))
    return plain * tone[..., None]


def stone_sheet(gate, finish, carved=(), fine=150, half=False, bay=False, window=False):
    sheet = G.Sheet()
    for kind in carved:
        if not (kind == "palm" and finish.waves):
            sheet.put(kind, carving(gate, finish, kind), CUT)
    plain = stone(gate, finish, round(C.WIDE * fine), round(C.HIGH * fine))
    field = halved(plain) if half else plain
    if bay and not finish.waves:
        sheet.put("valley", valley_relief(field, QUARTER if half else HALF, window), CUT)
        field = field[::5, ::5]
    sheet.put("stone", field, ROUGH)
    sheet.put("stone-shade", shade(finish.white))
    return sheet


def window_sheet(gate, finish):
    sheet = stone_sheet(gate, finish, ("frieze",), bay=True, window=True)
    sheet.put("oak", wood(finish.frame, 256, 256, 60, 1), GRAIN)
    sheet.put("oak-shade", shade(finish.frame))
    y = np.linspace(1.03, 0.95, 128)[:, None, None]
    sheet.put("pane", np.array(PANE) * np.repeat(y, 128, 1))
    sheet.put("pane-shade", shade(PANE, 64))
    return sheet


def panel_sheet(_gate, _finish, half=False):
    sheet, boards = G.Sheet(), wood(PALE, 880, 913, 260, 3)
    sheet.put("board", boards[:, :440] if half else boards, GRAIN)
    sheet.put("board-shade", shade(PALE))
    sheet.put("rail", wood(PALE, 640, 64, 30, 4, True), GRAIN)
    return sheet


def strut_sheet(_gate, _finish):
    sheet = G.Sheet()
    sheet.put("stained", wood(STAINED, 256, 512, 40, 5), GRAIN)
    sheet.put("stained-shade", shade(STAINED))
    return sheet


def arched(half, foot, turns):
    return [(-half, foot), (half, foot), *((half * math.cos(t), SPRING + half * math.sin(t)) for t in turns)]


def bends(count):
    return [math.pi * i / count for i in range(count + 1)]


def strips(solid, profile, known=(), tones=None, kind="", half=HALF):
    for i, ((low, z0), (high, z1)) in enumerate(pairwise(profile)):
        rows = [[(x, (x, y, z)) for x in sorted({-half, half} | {x for x, own in known if abs(own - y) < 1e-6})] for y, z in ((low, z0), (high, z1))]
        if kind and min(tones[i:i + 2]) >= C.PLAIN:
            solid.pictured(*([(x, (point, (kind, x / (2 * half) + 0.5, float(up)))) for x, point in row] for up, row in enumerate(rows)))
        else:
            solid.band(*rows, tones[i:i + 2] if tones else (1.0, 1.0))


def ends(solid, profile, depth, half=HALF):
    across, behind = TUCK
    inner = half - across
    ring = [*((z - behind, y) for y, z in profile), (-depth, TOP), (-depth, 0.0)]
    for side in (-1, 1):
        solid.band([(y, (side * half, y, z)) for y, z in profile], [(y, (side * inner, y, z - behind)) for y, z in profile])
        solid.fill(ring, lambda z, y, x=side * inner: (x, y, z))
    for y, z in (profile[0], profile[-1]):
        rows = [[(0, (-reach, y, at)), (1, (reach, y, at))] for reach, at in ((half, z), (inner, z - behind), (inner, -depth))]
        for a, b in pairwise(rows):
            solid.band(a, b)


def back(solid, depth, hole=None, half=HALF):
    inner = half - TUCK[0]
    solid.fill([(-inner, 0.0), (inner, 0.0), (inner, TOP), (-inner, TOP)], lambda x, y: (x, y, -depth), [hole] if hole else [])


def tiles(half):
    return [-half + TILE * i for i in range(round(2 * half / TILE) + 1)]


def friezed(solid, pair, half=HALF):
    for i, (left, right) in enumerate(pairwise(tiles(half))):
        solid.pictured(*([(x, ((x, y, z), ("frieze", across, float((x == right) ^ (i % 2 == 1))))) for x in (left, right)] for across, (y, z) in enumerate(pair)))


def masonry(part, seat=None, hole=None, half=HALF):
    solid = C.Solid(wide=2 * half)
    strips(solid, FOOT, (), (0.94, 1.0, 1.0, 0.92, 0.95, 0.88), half=half)
    known = [(x, y) for x in tiles(half) for y, _ in HEAD[HEAD_FIELD:HEAD_FIELD + 2]]
    strips(solid, HEAD[:HEAD_FIELD + 1], known, (0.86, 1.0, 1.0, 1.0, 0.8), half=half)
    friezed(solid, HEAD[HEAD_FIELD:HEAD_FIELD + 2], half)
    strips(solid, HEAD[HEAD_FIELD + 1:], known, (0.8, 1.0, 1.0), half=half)
    paint = None
    openings = [seat] if seat else []
    if "valley" in part.sheet.places:
        paint = lambda x, y: ("valley", x / (2 * half) + 0.5, y / TOP)
        if not seat:
            rays, centre, reach = (8, 2.62, 0.44) if half == HALF else (4, 2.82, 0.215)
            star = []
            for i in range(2 * rays):
                angle = math.pi * i / rays
                radius = reach * (0.28 if i % 2 else 0.78 if i % 4 else 1.0)
                star.append((radius * math.cos(angle), centre + radius * math.sin(angle)))
            openings.append(star)
            for i, (a, b) in enumerate(pairwise([*star, star[0]])):
                solid.face(((*a, FACE), (*b, FACE), (0.0, centre, -0.006)), (0.72, 0.72, 0.93 if i % 2 else 1.0))
    solid.fill([(-half, FOOT[-1][0]), (half, FOOT[-1][0]), (half, HEAD[0][0]), (-half, HEAD[0][0])], lambda x, y: (x, y, FACE), openings, paint=paint)
    ends(solid, [*FOOT, *HEAD], DEEP, half)
    back(solid, DEEP, hole, half)
    return solid


def bay_plain(part):
    C.laid(part, masonry(part), about(DEEP))


def bay_half(part):
    C.laid(part, masonry(part, half=QUARTER), about(DEEP))


BAR_BACK, BAR_FRONT, BAR_WIDE = -0.272, -0.232, 0.055
LANCET_FOOT, LANCET_SPAN, LANCET_REACH, RING_AT, RING_SIZE = 1.9, 1.07, 0.832, 0.17, 10


def arc(centre, reach, first, last, steps):
    return [(centre[0] + reach * math.cos(t), centre[1] + reach * math.sin(t)) for t in (math.radians(first + (last - first) * i / steps) for i in range(steps + 1))]


def bar(points, closed=False):
    count, rings = len(points), []
    for i, (x, y) in enumerate(points):
        before = points[i - 1] if closed or i else points[i]
        after = points[(i + 1) % count] if closed or i < count - 1 else points[i]
        run = math.hypot(after[0] - before[0], after[1] - before[1])
        nx, ny = -(after[1] - before[1]) / run, (after[0] - before[0]) / run
        rings.append([(x + nx * BAR_WIDE / 2, y + ny * BAR_WIDE / 2, BAR_BACK), (x - nx * BAR_WIDE / 2, y - ny * BAR_WIDE / 2, BAR_BACK), (x, y, BAR_FRONT)])
    solid = C.Solid("oak")
    solid.loops([*rings, rings[0]] if closed else rings, (1.0,) * (count + (1 if closed else 0)))
    if not closed:
        for end in (rings[0], rings[-1]):
            solid.face(tuple(end))
    return solid


def tracery():
    outer, inner = -LANCET_REACH, -LANCET_REACH + LANCET_SPAN
    bars = []
    for hand in (-1, 1):
        mirrored = lambda points, hand=hand: [(-hand * x, y) for x, y in points]
        bars.append(bar(mirrored(arc((inner, LANCET_FOOT), LANCET_SPAN, 180.0, 120.0, 6))))
        bars.append(bar(mirrored(arc((outer, LANCET_FOOT), LANCET_SPAN, 60.0, 0.0, 6))))
        bars.append(bar(mirrored([(inner, SILL + 0.05), (inner, LANCET_FOOT)])))
    top = LANCET_FOOT + math.sqrt(LANCET_SPAN ** 2 - outer ** 2)
    bars.append(bar([(0.0, top + 0.227), (0.065, top + 0.312), (0.0, top + 0.397), (-0.065, top + 0.312)], True))
    bars.append(bar([(RING_AT * math.cos(t), top + RING_AT * math.sin(t)) for t in (math.tau * i / RING_SIZE for i in range(RING_SIZE))], True))
    return bars


def bay_window(part, grid=False):
    turns = bends(ROUND)
    ring = lambda half, foot, z: [(x, y, z) for x, y in arched(half, foot, turns)]
    wall = masonry(part, arched(CLEAR + RIM, SILL - RIM, turns), arched(CLEAR, SILL, turns))
    wall.loops([ring(CLEAR + RIM, SILL - RIM, FACE), ring(CLEAR + RIM - 0.03, SILL - RIM + 0.03, -0.036), ring(CLEAR + 0.035, SILL - 0.035, -0.036), ring(CLEAR, SILL, -0.055),
                ring(CLEAR, SILL, -DEEP)], (0.95, 1.0, 1.0, 0.93, 0.8))
    slope = lambda p: (p[0], p[1] - 0.02 * (p[2] > -0.01), p[2])
    sill = C.box((-1.08, SILL - 0.09, -0.04), (1.08, SILL + 0.012, 0.0), taper=slope)
    oak = C.Solid("oak")
    if grid:
        oak.loops([ring(CLEAR + 0.004, SILL - 0.004, -0.33), ring(CLEAR + 0.004, SILL - 0.004, -0.2), ring(0.852, SILL + 0.048, -0.2), ring(0.832, SILL + 0.068, -0.222),
                   ring(0.832, SILL + 0.068, -0.33), ring(CLEAR + 0.004, SILL - 0.004, -0.33)], (0.7, 0.9, 1.0, 0.8, 0.7, 0.7))
    else:
        oak.loops([ring(CLEAR + 0.004, SILL - 0.004, -0.33), ring(CLEAR + 0.004, SILL - 0.004, -0.2), ring(0.832, SILL + 0.068, -0.2),
                   ring(0.832, SILL + 0.068, -0.33), ring(CLEAR + 0.004, SILL - 0.004, -0.33)], (0.7, 0.9, 1.0, 0.7, 0.7))
    pane = C.Solid("pane")
    pane.loops([ring(0.845, SILL + 0.055, z) for z in (-0.29, -0.272)], (1.0, 1.0))
    for z in (-0.29, -0.272):
        pane.fill(arched(0.845, SILL + 0.055, turns), lambda x, y, z=z: (x, y, z), paint=lambda x, y: ("pane", x / 2 + 0.5, (y - 1.0) / 2.2))
    solids = [wall, sill, oak, pane]
    if grid:
        crown = SPRING + math.sqrt(0.845 ** 2 - 0.3 ** 2)
        solids += [C.box((x - 0.024, SILL + 0.055, -0.32), (x + 0.024, crown, -0.222), "oak") for x in (-0.285, 0.285)]
        solids.append(C.box((-0.84, SPRING - 0.014, -0.3), (0.84, SPRING + 0.014, -0.24), "oak"))
        solids += [C.box((-0.84, y - 0.007, -0.298), (0.84, y + 0.007, -0.258), "oak") for y in (1.56, 1.88)]
    else:
        solids += tracery()
    for solid in solids:
        C.laid(part, solid, about(DEEP))


def squared(levels, carved_at, sunk, low, high):
    solid = C.Solid()
    corners = lambda half, y: [(-half, y, -half), (half, y, -half), (half, y, half), (-half, y, half)]
    for i, ((below, y0, t0), (above, y1, t1)) in enumerate(pairwise(levels)):
        if i != carved_at:
            solid.loops([corners(below, y0), corners(above, y1)], (t0, t1))
    for half, y, _ in (levels[0], levels[-1]):
        a, b, c, d = corners(half, y)
        solid.face((a, b, c))
        solid.face((a, c, d))
    half, foot = levels[carved_at][:2]
    top = levels[carved_at + 1][1]
    wide, bevel, deep = sunk
    share = min(1.0, (high - low - 2 * bevel) / (2 * (wide - bevel)) * JAMB[1] / JAMB[3])
    for c, s in ((1, 0), (0, 1), (-1, 0), (0, -1)):
        place = lambda u, v, h, c=c, s=s: (c * u + s * (half + h), v, c * (half + h) - s * u)
        ring = lambda by, h, place=place: [place(u, v, h) for u, v in ((-wide + by, low + by), (wide - by, low + by), (wide - by, high - by), (-wide + by, high - by))]
        solid.fill([(-half, foot), (half, foot), (half, top), (-half, top)], lambda u, v, place=place: place(u, v, 0.0), [[(-wide, low), (wide, low), (wide, high), (-wide, high)]])
        solid.loops([ring(0.0, 0.0), ring(bevel, -deep)], (0.95, 0.74))
        a, b, up, over = ring(bevel, -deep)
        spots = [("vine", x, y) for x, y in ((0.0, 0.0), (1.0, 0.0), (1.0, share), (0.0, share))]
        solid.face((a, b, up), coords=spots[:3])
        solid.face((a, up, over), coords=[spots[0], *spots[2:]])
    return solid


def pier(part):
    C.laid(part, squared(PIER, 4, (0.155, 0.014, 0.016), 0.4, 1.66))


def balustrade_post(part):
    C.laid(part, squared(POST, 2, (0.115, 0.01, 0.012), 0.2, 0.885))


def arch(part):
    solid = C.Solid()
    turns = bends(BEND)
    around = lambda out, z: [(t, ((ARCH + out) * math.cos(t), RISE + (ARCH + out) * math.sin(t), z)) for t in turns]
    outer = [(-HALF, RISE), *((x, y) for _, (x, y, _) in around(WIDE, 0.0)[::-1]), (HALF, RISE), (HALF, TOP), (-HALF, TOP)]
    share = lambda t: E.along(1.0 - abs(1.0 - 2.0 * t / math.pi)) if 0.0 < t < math.pi else E.along(0.0)
    deep = RING[-1][1]
    for hand in (-1, 1):
        solid.fill(outer, lambda x, y, hand=hand: (x, y, hand * deep))
        rows = [[(t, (point, ("arch", out / WIDE, share(t)))) for t, point in around(out, hand * z)] for out, z in RING]
        for pair in pairwise(rows):
            solid.pictured(*pair)
    solid.band(around(0.0, -RING[0][1]), around(0.0, RING[0][1]), (0.93, 0.93))
    half = [(HALF, deep), *((ARCH + out, z) for out, z in RING[::-1])]
    foot = [*half, *((x, -z) for x, z in half[::-1])]
    for side in (-1, 1):
        solid.fill([(side * x, z) for x, z in foot], lambda x, z: (x, RISE, z))
        solid.band([(0, (side * HALF, RISE, -deep)), (1, (side * HALF, TOP, -deep))], [(0, (side * HALF, RISE, deep)), (1, (side * HALF, TOP, deep))])
    solid.band([(0, (-HALF, TOP, -deep)), (1, (HALF, TOP, -deep))], [(0, (-HALF, TOP, deep)), (1, (HALF, TOP, deep))])
    C.laid(part, solid)
    for side in (-1, 1):
        capital, end = C.Solid(), side * (HALF - 0.3)
        root = end + side * 0.06
        rings = [[(root, y, -z), (end - side * out, y, -z), (end - side * out, y, z), (root, y, z)] for y, out, z in CORBEL]
        capital.loops(rings, (0.86, 0.86, 0.87, 0.88, 0.9, 0.92, 0.94, 1.0, 1.0))
        for a, b, c, d in (rings[0], rings[-1]):
            capital.face((a, b, c))
            capital.face((a, c, d))
        C.laid(part, capital)


def rail(profile):
    solid = C.Solid()
    solid.loops([[(x, y, z) for z, y in profile] for x in (-1.0, 1.0)], (1.0, 1.0))
    for x in (-1.0, 1.0):
        solid.fill(profile, lambda z, y, x=x: (x, y, z))
    return solid


def woven(hand, middle=0.495, sway=0.275, half=0.095, thick=0.042, steps=16):
    solid, rows = C.Solid(), []
    for i in range(steps + 1):
        x = -1.0 + 2.0 * i / steps
        slope = -hand * sway * math.pi * math.sin(math.pi * x)
        long = math.hypot(1.0, slope)
        y, z = middle + hand * sway * math.cos(math.pi * x), hand * 0.02 * math.sin(math.pi * x)
        across = (0.0, half * long) if abs(x) == 1.0 else (-slope / long * half, half / long)
        rows.append([(x + side * across[0], y + side * across[1], z + front * thick) for side, front in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    share = [abs(2.0 * i / steps - 1.0) for i in range(steps + 1)]
    for k in range(4):
        chains = [[(i, row[j]) for i, row in enumerate(rows)] for j in (k, (k + 1) % 4)]
        if k % 2:
            solid.band(*chains, (0.86, 0.86))
        else:
            solid.pictured(*([(i, (point, ("ribbon", float((side > 0) == (k == 0)), share[i]))) for i, point in chain] for chain, side in zip(chains, (-1, 1), strict=True)))
    for a, b, c, d in (rows[0], rows[-1]):
        solid.face((a, b, c))
        solid.face((a, c, d))
    return solid


def palmette(root, turn, size, thick=0.03):
    outline = [*LEAF, *((-x, y) for x, y in LEAF[-2:0:-1])]
    c, s = math.cos(turn) * size, math.sin(turn) * size
    place = lambda u, v, z: (root[0] + c * u - s * v, root[1] + s * u + c * v, z)
    solid = C.Solid()
    for z in (-thick, thick):
        solid.fill(outline, lambda u, v, z=z: place(u, v, z), paint=lambda u, v: ("palm", 0.5 - u / PALM[1], (v + 0.01) / PALM[3]))
    solid.loops([[place(u, v, z) for u, v in outline] for z in (-thick, thick)], (0.86, 0.86))
    return solid


def balustrade_run(part):
    C.laid(part, rail([(-0.13, 0.0), (0.13, 0.0), (0.13, 0.1), (0.085, 0.14), (-0.085, 0.14), (-0.13, 0.1)]))
    C.laid(part, rail([(-0.09, 0.85), (0.09, 0.85), (0.15, 0.89), (0.15, 0.96), (0.11, 1.0), (-0.11, 1.0), (-0.15, 0.96), (-0.15, 0.89)]))
    for hand in (-1, 1):
        C.laid(part, woven(hand))
    if "palm" not in part.sheet.places:
        return
    for root, turn, size in (((-0.12, 0.3), 0.0, 0.95), ((0.12, 0.69), math.pi, 0.95), ((-0.5, 0.56), 0.0, 0.75), ((0.5, 0.43), math.pi, 0.75)):
        C.laid(part, palmette(root, turn, size))


def panelled(solid, low, high, round_head, notch=False, half=HALF):
    pitch = PITCH if round_head else 2 * PITCH
    wide = pitch - STILE
    rims = []
    for i in range(round(2 * half / pitch)):
        x = -half + pitch * (i + 0.5)
        if notch and abs(x) < 1.0:
            continue

        def shape(by, x=x):
            reach = wide / 2 - by
            head = [(x + reach * math.cos(t), high - wide / 2 + reach * math.sin(t)) for t in bends(8)] if round_head else [(x + reach, high - by), (x - reach, high - by)]
            return [(x - reach, low + by), (x + reach, low + by), *head]

        rims.append(shape(0.0))
        rings = [[(*p, BOARD + z) for p in shape(by)] for by, z in ((0.0, 0.0), (0.03, -0.03), (0.12, -0.012))]
        solid.loops(rings, (0.95, 0.74, 0.97))
        solid.fill(shape(0.12), lambda x, y: (x, y, BOARD - 0.012))
    return rims


def panelling(part, window, half=HALF):
    solid = C.Solid("board", 2 * half)
    turns = bends(ROUND)
    seat = arched(CLEAR + RIM, RAIL[-1][0], turns) if window else []
    known = seat[:2]
    for profile in (SKIRT, RAIL, CROWN):
        strips(solid, profile, known, tuple(0.88 if z == BOARD else 1.0 for _, z in profile), "rail", half)
    flat = lambda x, y: (x, y, BOARD)
    low = panelled(solid, SKIRT[-1][0] + 0.09, RAIL[0][0] - 0.09, False, half=half)
    solid.fill([(-half, SKIRT[-1][0]), (half, SKIRT[-1][0]), (half, RAIL[0][0]), (-half, RAIL[0][0])], flat, low)
    tall = panelled(solid, RAIL[-1][0] + 0.12, CROWN[0][0] - 0.12, True, window, half)
    notch = [seat[0], *seat[:1:-1], seat[1]] if window else []
    solid.fill([(-half, RAIL[-1][0]), *notch, (half, RAIL[-1][0]), (half, CROWN[0][0]), (-half, CROWN[0][0])], flat, tall)
    if window:
        ring = lambda reach, foot, z: [(x, y, z) for x, y in arched(reach, foot, turns)]
        solid.loops([ring(CLEAR + RIM, SILL - RIM, BOARD), ring(CLEAR, SILL, 0.0), ring(CLEAR, SILL, -LINING)], (0.84, 1.0, 0.85))
    ends(solid, [*SKIRT, *RAIL, *CROWN], LINING, half)
    back(solid, LINING, arched(CLEAR, SILL, turns) if window else None, half)
    C.laid(part, solid, about(LINING))


def ledge_tones(at):
    return tuple(0.8 if z == LEDGE[FIELD][1] else 1.0 for _, z in LEDGE[at:at + 2])


def band(part):
    solid = C.Solid()
    marks = tiles(HALF)
    for at, pair in enumerate(pairwise(LEDGE)):
        if at == FIELD:
            friezed(solid, pair)
        else:
            solid.band(*([(x, (x, y, z)) for x in marks] for y, z in pair), ledge_tones(at))
    solid.band(*([(x, (x, y, 0.0)) for x in marks] for y in (0.0, LEDGE[-1][0])))
    for x in (-HALF, HALF):
        solid.fill([(z, y) for y, z in LEDGE], lambda z, y, x=x: (x, y, z))
    C.laid(part, solid, about(0.0))


def band_corner(part):
    solid = C.Solid()
    for at, ((y0, z0), (y1, z1)) in enumerate(pairwise(LEDGE)):
        for turn in (lambda along, y, out: (along, y, out), lambda along, y, out: (out, y, along)):
            solid.band([(0, turn(0.0, y0, z0)), (1, (z0, y0, z0))], [(0, turn(0.0, y1, z1)), (1, (z1, y1, z1))], ledge_tones(at))
    for turn in (lambda z, y: (0.0, y, z), lambda z, y: (z, y, 0.0)):
        solid.fill([(z, y) for y, z in LEDGE], turn)
    C.laid(part, solid, about(0.0))


def eave_strut(part, half=0.06, lift=1.5):
    solid, rows = C.Solid("stained"), []
    last = len(STRUT) - 1
    for i, (out, y) in enumerate(STRUT):
        before, after = STRUT[max(i - 1, 0)], STRUT[min(i + 1, last)]
        thick = 0.11 - 0.035 * math.sin(math.pi * i / last)
        across = ((after[1] - before[1]) / math.dist(before, after) * thick / 2, -(after[0] - before[0]) / math.dist(before, after) * thick / 2)
        across = (thick / 2, 0.0) if i == 0 else (0.0, -thick / 2) if i == last else across
        rows.append([(side * half * (1.0 - 0.2 * i / last), y + turn * across[1] + lift, out + turn * across[0]) for side, turn in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    solid.loops(rows, [1.0] * len(rows))
    for a, b, c, d in (rows[0], rows[-1]):
        solid.face((a, b, c))
        solid.face((a, c, d))
    narrow = lambda p: (p[0] * (0.5 if p[1] < 0.05 else 1.0), p[1], p[2] * (0.3 if p[1] < 0.05 and p[2] > 0 else 1.0))
    post = C.box((-0.07, lift - 1.36, -0.02), (0.07, lift + 0.05, 0.1), "stained")
    foot = C.box((-0.055, lift - 1.47, -0.02), (0.055, lift - 1.36, 0.08), "stained", taper=narrow)
    pad = C.box((-0.065, lift + 0.2, 0.66), (0.065, lift + 0.25, 0.88), "stained")
    down = about(0.0)
    for each in (solid, post, foot, pad):
        C.laid(part, each, lambda point: down((point[0], point[1] - lift, point[2])))


PARTS = {"bay-plain": (bay_plain, lambda gate, finish: stone_sheet(gate, finish, carved=("frieze",), fine=200, bay=True)), "bay-window": (bay_window, window_sheet),
         "pier": (pier, lambda gate, finish: stone_sheet(gate, finish, ("vine",))), "arch": (arch, lambda gate, finish: stone_sheet(gate, finish, ("arch",))),
         "balustrade-run": (balustrade_run, lambda gate, finish: stone_sheet(gate, railing(finish), ("ribbon", "palm"))),
         "balustrade-dark": (balustrade_run, lambda gate, finish: stone_sheet(gate, finish._replace(white=DARK_RAILING), ("ribbon", "palm"))), "balustrade-post": (balustrade_post, lambda gate, finish: stone_sheet(gate, railing(finish), ("vine",))),
         "panel": (lambda part: panelling(part, False), panel_sheet), "panel-window": (lambda part: panelling(part, True), panel_sheet),
         "bay-half": (bay_half, lambda gate, finish: stone_sheet(gate, finish, carved=("frieze",), fine=200, half=True, bay=True)), "panel-half": (lambda part: panelling(part, False, QUARTER), lambda gate, finish: panel_sheet(gate, finish, True)),
         "band": (band, lambda gate, finish: stone_sheet(gate, finish, ("frieze",))), "band-corner": (band_corner, lambda gate, finish: stone_sheet(gate, finish, fine=60)), "eave-strut": (eave_strut, strut_sheet)}
OVERRIDES = {"havens": {"bay-window": (lambda part: bay_window(part, True), window_sheet)}}
FINISHED = {"rivendell": tuple(PARTS), "havens": ("bay-plain", "bay-window", "bay-half", "balustrade-run", "balustrade-post")}


def run(parts, finished, about):
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=about)
    parser.add_argument("--finish", choices=sorted(finished), default="rivendell")
    parser.add_argument("--out", required=True)
    parser.add_argument("--part", action="append", choices=sorted(parts))
    args = parser.parse_args(argv)
    source = os.path.join(E.KIT, E.FROM + ".glb")
    if not os.path.isfile(source):
        raise SystemExit("rivendell_parts: %s is missing, nothing written (tools/store.sh pull)" % source)
    parts = {**parts, **OVERRIDES.get(args.finish, {})}
    names = args.part or list(finished[args.finish])
    finish = FINISHES[args.finish]

    def modelled(name, sheet):
        part = G.Gate(name, sheet, False)
        parts[name][0](part)
        return part

    with tempfile.TemporaryDirectory() as folder:
        gate = G.picture(E.FROM, folder, E.KIT)
        made = {name: G.write(name, parts[name][1](gate, finish), folder, folder, lambda sheet, name=name: modelled(name, sheet)) for name in names}
        os.makedirs(args.out, exist_ok=True)
        for name in names:
            shutil.copyfile(os.path.join(folder, name + ".glb"), os.path.join(args.out, name + ".glb"))
    for name, part in made.items():
        print("rivendell_parts: %s %d triangles" % (name, len(part.faces)))


if __name__ == "__main__":
    run(PARTS, FINISHED, "Models the elven wall parts of Rivendell and of the Grey Havens (docs/current/house-parts.md) and writes one GLB each")
