import argparse
import math
import os
import sys
from itertools import pairwise

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import flat_relief as R  # noqa: E402
import house_parts as H  # noqa: E402

HALF, TOP = 2.0, 4.15
STONE, OAK, PANE = "body", "trim", "accent"
CRISP = 20.0

DEEP, FACE = 0.6, -0.06
LINES = (0.35, 0.98, 1.77, 2.56, 3.36, 3.85)
JOINTS = ((-2 / 3, 2 / 3), (-4 / 3, 0.0, 4 / 3))
GROOVE = (0.012, 0.008)
FOOT = ((0.0, -0.025), (0.02, 0.0), (0.29, 0.0), (0.315, -0.02), (0.335, -0.02), (0.35, FACE - GROOVE[1]))
HEAD = ((3.85, FACE - GROOVE[1]), (3.865, -0.035), (3.9, -0.035), (3.925, -0.015), (TOP, -0.015))

CLEAR, SILL, SPRING, RIM = 0.9, 1.1, 2.2, 0.12
ROUND = 16

LINING = 0.15
BOARD = -0.022
SKIRT = ((0.0, 0.0), (0.2, 0.0), (0.225, BOARD))
RAIL = ((0.86, BOARD), (0.872, -0.004), (0.9, 0.0), (0.955, 0.0), (0.98, BOARD))
CROWN = ((3.72, BOARD), (3.74, -0.012), (3.86, -0.012), (3.9, 0.0), (TOP, 0.0))
PITCH, STILE = 1.0, 0.22

ARCH, RISE, SPAN = 1.4, 2.2, 1.7
RING = ((0.2, 0.271), (0.19, 0.296), (0.1, 0.296), (0.085, 0.276), (0.025, 0.276), (0.0, 0.25))
BEND = 20
RUN_LEAVES = ((-0.86, 0.75, 0.3), (-0.7, -0.7, 0.24), (-0.62, 0.95, 0.27), (-0.44, -0.85, 0.27), (-0.36, 0.6, 0.29), (-0.2, -1.0, 0.33),
              (0.0, -0.75, 0.33), (0.2, -0.65, 0.31), (0.3, 0.75, 0.24), (0.42, -0.95, 0.27), (0.56, 0.85, 0.27), (0.68, -0.6, 0.26))
SHAFT = 0.225
CORBEL = ((1.8, 0.015, 0.262), (1.87, 0.03, 0.268), (1.95, 0.07, 0.276), (2.02, 0.13, 0.284), (2.075, 0.215, 0.29), (2.09, 0.27, 0.292),
          (2.11, 0.3, 0.3), (RISE, 0.3, 0.3))


def about(depth):
    return lambda point: (-point[0], point[1], -depth - point[2])


def arched(half, foot, turns, legs=(), base=()):
    head = [(half * math.cos(t), SPRING + half * math.sin(t)) for t in turns]
    return [(-half, foot), *((x, foot) for x in base), (half, foot), *((half, y) for y in legs), *head, *((-half, y) for y in legs[::-1])]


def bends(half, lines=(), joints=(), count=ROUND):
    even = [math.pi * i / count for i in range(count + 1)]
    kept = [math.asin((y - SPRING) / half) for y in lines if 0.0 < y - SPRING < half]
    kept += [math.pi - t for t in kept] + [math.acos(x / half) for x in joints]
    return sorted(kept + [t for t in even if min((abs(t - own) for own in kept), default=1.0) > 0.35 * math.pi / count])


def inset(ring, by):
    out = []
    for i, corner in enumerate(ring):
        before, after = ring[i - 1], ring[(i + 1) % len(ring)]
        ends = []
        for a, b, wide in ((before, corner, by[i - 1]), (corner, after, by[i])):
            long = math.dist(a, b)
            ends.append(((a[1] - b[1]) / long, (b[0] - a[0]) / long, wide))
        (ax, ay, aw), (bx, by_, bw) = ends
        turn = ax * by_ - ay * bx
        out.append((corner[0] + ax * aw, corner[1] + ay * aw) if abs(turn) < 1e-6 else (corner[0] + (aw * by_ - bw * ay) / turn, corner[1] + (ax * bw - bx * aw) / turn))
    return out


def beside_window(low, high, start, end, loop):
    foot, wide = min(p[1] for p in loop), max(p[0] for p in loop)
    right = sorted((p for p in loop if p[0] > 1e-9 and (p[1] > foot or p[0] == wide)), key=lambda p: (p[1], -p[0]))
    edge = [p for p in right if low - 1e-9 <= p[1] <= high + 1e-9]
    if start < 1e-9 and high > edge[-1][1] + 1e-9:
        edge.append((0.0, max(p[1] for p in loop)))
        return [*edge, (0.0, high), (end, high), (end, low)][::-1]
    return [*edge, (end, high), (end, low)][::-1]


def stones(window):
    rings = []
    for course, (low, high) in enumerate(pairwise(LINES)):
        cuts = [-HALF, *JOINTS[course % 2], HALF]
        for start, end in pairwise(cuts):
            if window and course in (1, 2, 3) and start < 1.02 - 1e-9 and end > -1.02 + 1e-9:
                if end > 1.02:
                    ring = beside_window(low, high, start, end, window)
                    rings += [ring, [(-x, y) for x, y in ring[::-1]]]
                continue
            rings.append([(start, low), (end, low), (end, high), (start, high)])
    return rings


def ashlar(solid, window=None):
    rings = [ring if R.area(ring) > 0 else ring[::-1] for ring in stones(window)]
    known = {(round(x, 6), round(y, 6)) for ring in rings for x, y in ring} | {(round(x, 6), round(y, 6)) for x, y in window or ()}
    for ring in rings:
        crossing = [abs(a[0]) == HALF == abs(b[0]) for a, b in pairwise([*ring, ring[0]])]
        course = max(i for i, y in enumerate(LINES) if y <= min(p[1] for p in ring) + 1e-9)
        wide = [0.0 if through and course % 2 == 1 else GROOVE[0] for through in crossing]
        top = inset(ring, wide)
        for i, (a, b) in enumerate(pairwise([*ring, ring[0]])):
            long = math.dist(a, b)
            share = lambda p, a=a, b=b, long=long: ((p[0] - a[0]) * (b[0] - a[0]) + (p[1] - a[1]) * (b[1] - a[1])) / long ** 2
            along = [p for p in known if 1e-6 < share(p) < 1 - 1e-6 and abs(R.cross(a, b, p)) / long < 1e-5]
            low = [(0.0, a), *sorted((share(p), p) for p in along), (1.0, b)]
            base = [(t, (x, y, FACE - GROOVE[1])) for t, (x, y) in low]
            high = [(0.0, (*top[i], FACE)), (1.0, (*top[(i + 1) % len(top)], FACE))]
            solid.band(base, high, (0.8, 1.0))
        solid.fill(top, lambda x, y: (x, y, FACE))
    return known


def strips(solid, profile, known, tones=None, grain="x"):
    for i, ((low, z0), (high, z1)) in enumerate(pairwise(profile)):
        rows = [[(x, (x, y, z)) for x in sorted({-HALF, HALF} | {x for x, own in known if abs(own - y) < 1e-6})] for y, z in ((low, z0), (high, z1))]
        solid.band(*rows, tones[i:i + 2] if tones else (1.0, 1.0), grain)


def ends(solid, profile, depth):
    ring = [*((z, y) for y, z in profile), (-depth, TOP), (-depth, 0.0)]
    for x in (-HALF, HALF):
        solid.fill(ring, lambda z, y, x=x: (x, y, z))
    for y, z in (profile[0], profile[-1]):
        solid.band([(0, (-HALF, y, z)), (1, (HALF, y, z))], [(0, (-HALF, y, -depth)), (1, (HALF, y, -depth))])


def back(solid, depth, hole=None):
    ring = [(-HALF, 0.0), (HALF, 0.0), (HALF, TOP), (-HALF, TOP)]
    solid.fill(ring, lambda x, y: (x, y, -depth), [hole] if hole else [])


def masonry(window=None, hole=None):
    solid = R.Solid(STONE, "x")
    known = ashlar(solid, window)
    strips(solid, FOOT, known, (0.9, 1.0, 1.0, 0.95, 0.9, 0.8))
    strips(solid, HEAD, known, (0.8, 0.95, 1.0, 1.0, 1.0))
    middle = [(y, FACE - GROOVE[1]) for y in LINES[1:-1]]
    ends(solid, [*FOOT, *middle, *HEAD], DEEP)
    back(solid, DEEP, hole)
    return solid


def bay_plain():
    part = H.Part("bay-plain")
    R.laid(part, masonry(), about(DEEP))
    return part


def bay_window():
    part = H.Part("bay-window")
    turns = bends(CLEAR + RIM, LINES, (0.0,))
    legs = LINES[2:3]
    ring = lambda half, foot, z: [(x, y, z) for x, y in arched(half, foot, turns, legs, JOINTS[0])]
    wall = masonry(arched(CLEAR + RIM, SILL - RIM, turns, legs, JOINTS[0]), arched(CLEAR, SILL, turns, legs, JOINTS[0]))
    wall.loops([ring(CLEAR + RIM, SILL - RIM, FACE - GROOVE[1]), ring(CLEAR + RIM, SILL - RIM, -0.032), ring(CLEAR + 0.03, SILL - 0.03, -0.032), ring(CLEAR, SILL, -0.06),
                ring(CLEAR, SILL, -DEEP)], (0.8, 1.0, 1.0, 0.95, 0.8))
    slope = lambda p: (p[0], p[1] - 0.025 * (p[2] > -0.01), p[2])
    sill = R.box((-1.08, SILL - 0.1, -0.05), (1.08, SILL + 0.012, 0.0), STONE, "x", taper=slope)
    oak = R.Solid(OAK, "y")
    frame = lambda half, foot, z: [(x, y, z) for x, y in arched(half, foot, bends(CLEAR))]
    oak.loops([frame(CLEAR + 0.004, SILL - 0.004, -0.33), frame(CLEAR + 0.004, SILL - 0.004, -0.2), frame(0.85, SILL + 0.05, -0.2), frame(0.825, SILL + 0.075, -0.225),
               frame(0.825, SILL + 0.075, -0.33), frame(CLEAR + 0.004, SILL - 0.004, -0.33)], (0.7, 0.9, 1.0, 0.95, 0.75, 0.7))
    crown = SPRING + math.sqrt(0.84 ** 2 - 0.3 ** 2)
    pane = R.Solid(PANE, "y")
    glass = [frame(0.84, SILL + 0.06, z) for z in (-0.29, -0.272)]
    pane.loops(glass, (1.0, 1.0))
    for z in (-0.29, -0.272):
        pane.fill(arched(0.84, SILL + 0.06, bends(CLEAR)), lambda x, y, z=z: (x, y, z))
    for solid in (wall, sill, oak, pane):
        R.laid(part, solid, about(DEEP))
    bars = [((x - 0.026, SILL + 0.06, -0.32), (x + 0.026, crown, -0.226), "y", False) for x in (-0.29, 0.29)]
    bars.append(((-0.84, SPRING - 0.028, -0.315), (0.84, SPRING + 0.028, -0.231), "x", False))
    bars += [((-0.84, y - 0.011, -0.3), (0.84, y + 0.011, -0.255), "x", True) for y in (1.52, 1.86)]
    bars += [((x - 0.011, SILL + 0.06, -0.3), (x + 0.011, SPRING + tall, -0.257), "y", True) for x, tall in ((-0.56, 0.62), (0.0, 0.835), (0.56, 0.62))]
    for low, high, grain, fine in bars:
        R.laid(part, R.box(low, high, OAK, grain, fine), about(DEEP))
    return part


def climbing(foot, tall, sway, turns=1.5):
    return lambda t: (sway * math.sin(math.tau * turns * t) * min(1.0, 6.0 * t), foot + tall * t)


def squared(levels, carved_at):
    solid = R.Solid(STONE, "y")
    corners = lambda half, y: [(-half, y, -half), (half, y, -half), (half, y, half), (-half, y, half)]
    for i, ((low, y0, t0), (high, y1, t1)) in enumerate(pairwise(levels)):
        if i == carved_at:
            continue
        solid.loops([corners(low, y0), corners(high, y1)], (t0, t1))
    for half, y, _ in (levels[0], levels[-1]):
        a, b, c, d = corners(half, y)
        solid.face((a, b, c), (1.0,) * 3)
        solid.face((a, c, d), (1.0,) * 3)
    return solid


def sprigged(solid, half, low, high, vine):
    for turn in range(4):
        c, s = ((1, 0), (0, 1), (-1, 0), (0, -1))[turn]
        place = lambda u, v, h, c=c, s=s: (c * u + s * (half + h), v, c * (half + h) - s * u)
        R.carved(solid, [(-half, low), (half, low), (half, high), (-half, high)], [vine], place)


def pier():
    part = H.Part("pier")
    levels = [(0.3, 0.0, 0.92), (0.3, 0.25, 1.0), (0.275, 0.28, 0.95), (0.275, 0.33, 0.95), (SHAFT, 0.38, 0.9), (SHAFT, 1.62, 0.95), (0.255, 1.65, 0.95), (0.255, 1.7, 1.0),
              (0.3, 1.77, 1.0), (0.3, TOP, 1.0)]
    solid = squared(levels, 4)
    leaves = [(0.12, 1, 1.0, 0.22, 0.12), (0.2, -1, 0.85, 0.2, 0.11), (0.37, 1, 0.85, 0.18, 0.11), (0.45, -1, 1.0, 0.235, 0.125), (0.6, 1, 0.85, 0.18, 0.105),
              (0.69, -1, 0.85, 0.18, 0.11), (0.79, 1, 1.0, 0.215, 0.12), (0.9, -1, 0.8, 0.14, 0.085)]
    sprigged(solid, SHAFT, 0.38, 1.62, R.Vine(climbing(0.43, 1.12, 0.05), 0.034, 0.026, leaves, 7))
    R.laid(part, solid)
    return part


def spandrel(side):
    path = lambda t: (side * (1.62 - 0.62 * t ** 1.5 - 0.02 * math.sin(math.tau * t)), 2.62 + 1.36 * t ** 0.75)
    leaves = [(0.2, side, 0.9, 0.2, 0.1), (0.4, side, 0.95, 0.27, 0.13), (0.34, -side, 0.55, 0.26, 0.11), (0.6, side, 0.95, 0.28, 0.14), (0.58, -side, 0.7, 0.32, 0.15),
              (0.8, side, 0.8, 0.26, 0.13), (0.8, -side, 0.75, 0.24, 0.13)]
    return R.Vine(path, 0.036, 0.022, leaves)


def arch():
    part = H.Part("arch")
    solid = R.Solid(STONE, "x")
    turns = [math.pi * i / BEND for i in range(BEND + 1)]
    rim = [((ARCH + RING[0][0]) * math.cos(t), RISE + (ARCH + RING[0][0]) * math.sin(t)) for t in turns]
    outer = [(-SPAN, RISE), *rim[::-1], (SPAN, RISE), (SPAN, TOP), (-SPAN, TOP)]
    for hand in (-1, 1):
        R.carved(solid, outer, [spandrel(-1), spandrel(1)], lambda x, y, h, hand=hand: (x, y, hand * (RING[0][1] + h)), 1.0)
        rows = [[(t, ((ARCH + out) * math.cos(t), RISE + (ARCH + out) * math.sin(t), hand * z)) for t in turns] for out, z in RING]
        for pair, tones in zip(pairwise(rows), pairwise((0.85, 1.0, 1.0, 0.88, 0.95, 1.0)), strict=True):
            solid.band(*pair, tones)
    inner = [[(t, (ARCH * math.cos(t), RISE + ARCH * math.sin(t), hand * RING[-1][1])) for t in turns] for hand in (-1, 1)]
    solid.band(*inner, (0.9, 0.9))
    half = [(SPAN, RING[0][1]), *((ARCH + out, z) for out, z in RING)]
    foot = [*half, *((x, -z) for x, z in half[::-1])]
    for side in (-1, 1):
        solid.fill([(side * x, z) for x, z in foot], lambda x, z: (x, RISE, z))
        deep = RING[0][1]
        solid.band([(0, (side * SPAN, RISE, -deep)), (1, (side * SPAN, TOP, -deep))], [(0, (side * SPAN, RISE, deep)), (1, (side * SPAN, TOP, deep))])
    solid.band([(0, (-SPAN, TOP, -deep)), (1, (SPAN, TOP, -deep))], [(0, (-SPAN, TOP, deep)), (1, (SPAN, TOP, deep))])
    R.laid(part, solid)
    for side in (-1, 1):
        capital = R.Solid(STONE, "x")
        rings = [[(side * SPAN, y, -z), (side * (SPAN - out), y, -z), (side * (SPAN - out), y, z), (side * SPAN, y, z)] for y, out, z in CORBEL]
        capital.loops(rings, [0.82 + 0.18 * i / (len(rings) - 1) for i in range(len(rings))])
        for a, b, c, d in (rings[0], rings[-1]):
            capital.face((a, b, c), (1.0,) * 3)
            capital.face((a, c, d), (1.0,) * 3)
        R.laid(part, capital)
    return part


def rail(profile):
    solid = R.Solid(STONE, "x")
    rings = [[(x, y, z) for z, y in profile] for x in (-1.0, 1.0)]
    solid.loops(rings, (1.0, 1.0))
    for x in (-1.0, 1.0):
        solid.fill(profile, lambda z, y, x=x: (x, y, z))
    return solid


def balustrade_run():
    part = H.Part("balustrade-run")
    R.laid(part, rail([(-0.13, 0.0), (0.13, 0.0), (0.13, 0.1), (0.085, 0.14), (-0.085, 0.14), (-0.13, 0.1)]))
    R.laid(part, rail([(-0.09, 0.85), (0.09, 0.85), (0.15, 0.89), (0.15, 0.96), (0.11, 1.0), (-0.11, 1.0), (-0.15, 0.96), (-0.15, 0.89)]))
    middle, sway = 0.495, 0.33
    wave = lambda x, hand: (hand * x, middle + hand * sway * math.cos(math.pi * x), hand * 0.03 * math.cos(math.pi * (x - 0.5)))
    for hand in (-1, 1):
        R.laid(part, R.tube(sorted(wave(-1.0 + i / 6, hand) for i in range(13)), 0.034))
        for x, turn, length in RUN_LEAVES:
            spot, ahead = wave(x, hand), wave(x + 0.01, hand)
            heading = math.atan2(ahead[1] - spot[1], ahead[0] - spot[0])
            R.laid(part, R.blade(spot, heading + turn, length, 0.48 * length, 0.075, hand * 0.03))
    return part


def balustrade_post():
    part = H.Part("balustrade-post")
    levels = [(0.2, 0.0, 0.92), (0.2, 0.12, 1.0), (0.165, 0.15, 0.9), (0.165, 0.93, 0.92), (0.185, 0.96, 0.95), (0.2, 0.985, 1.0), (0.2, 1.06, 1.0), (0.05, 1.15, 1.0)]
    solid = squared(levels, 2)
    leaves = [(0.17, 1, 1.0, 0.18, 0.1), (0.3, -1, 0.85, 0.16, 0.09), (0.46, 1, 0.8, 0.17, 0.095), (0.64, -1, 0.95, 0.2, 0.1), (0.82, 1, 0.8, 0.14, 0.08)]
    sprigged(solid, 0.165, 0.15, 0.93, R.Vine(climbing(0.2, 0.66, 0.035, 1.0), 0.03, 0.02, leaves, 5))
    R.laid(part, solid)
    return part


def panelled(solid, low, high, round_head, notch=()):
    pitch = PITCH if round_head else 2 * PITCH
    wide = pitch - STILE
    rims, sinks = [], []
    for i in range(round(2 * HALF / pitch)):
        x = -HALF + pitch * (i + 0.5)
        if notch and round_head and abs(x) < 1.0:
            continue
        turns = [math.pi * k / 8 for k in range(9)] if round_head else []

        def shape(by, x=x, turns=turns):
            half = wide / 2 - by
            head = [(x + half * math.cos(t), high - wide / 2 + half * math.sin(t)) for t in turns] or [(x + half, high - by), (x - half, high - by)]
            return [(x - half, low + by), (x + half, low + by), *head]

        rims.append(shape(0.0))
        sinks.append([shape(by) for by in (0.0, 0.03, 0.12)])
    field = lambda x, y, z: (x, y, BOARD + z)
    for a, b, c in sinks:
        solid.loops([[field(*p, z) for p in ring] for ring, z in ((a, 0.0), (b, -0.03), (c, -0.012))], (0.95, 0.72, 1.0))
        solid.fill(c, lambda x, y: field(x, y, -0.012))
    return rims


def panelling(window):
    part = H.Part("panel-window" if window else "panel")
    solid = R.Solid(STONE, "y")
    turns = bends(CLEAR + RIM, count=10)
    seat = arched(CLEAR + RIM, RAIL[-1][0], turns) if window else []
    known = {(x, y) for x, y in seat if abs(y - RAIL[-1][0]) < 1e-9}
    strips(solid, SKIRT, known)
    strips(solid, RAIL, known)
    strips(solid, CROWN, known)
    flat = lambda x, y: (x, y, BOARD)
    low = panelled(solid, SKIRT[-1][0] + 0.09, RAIL[0][0] - 0.09, False)
    solid.fill([(-HALF, SKIRT[-1][0]), (HALF, SKIRT[-1][0]), (HALF, RAIL[0][0]), (-HALF, RAIL[0][0])], flat, low, 0.96)
    tall = panelled(solid, RAIL[-1][0] + 0.12, CROWN[0][0] - 0.12, True, seat)
    notch = [seat[0], *seat[:1:-1], seat[1]] if window else []
    solid.fill([(-HALF, RAIL[-1][0]), *notch, (HALF, RAIL[-1][0]), (HALF, CROWN[0][0]), (-HALF, CROWN[0][0])], flat, tall, 0.96)
    if window:
        ring = lambda half, foot, z: [(x, y, z) for x, y in arched(half, foot, turns)]
        solid.loops([ring(CLEAR + RIM, SILL - RIM, BOARD), ring(CLEAR + RIM, SILL - RIM, 0.0), ring(CLEAR + 0.02, SILL - 0.02, 0.0), ring(CLEAR, SILL, -0.02), ring(CLEAR, SILL, -LINING)],
                    (0.8, 1.0, 1.0, 0.95, 0.85))
    ends(solid, [*SKIRT, *RAIL, *CROWN], LINING)
    back(solid, LINING, arched(CLEAR, SILL, turns) if window else None)
    R.laid(part, solid, about(LINING))
    return part


PARTS = {"bay-plain": bay_plain, "bay-window": bay_window, "pier": pier, "arch": arch, "balustrade-run": balustrade_run, "balustrade-post": balustrade_post,
         "panel": lambda: panelling(False), "panel-window": lambda: panelling(True)}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the wall parts of Rivendell's great house (docs/current/house-parts.md) and writes one GLB each")
    parser.add_argument("--out", required=True)
    parser.add_argument("--part", action="append", choices=sorted(PARTS))
    args = parser.parse_args(argv)
    H.write(args.out, args.part or list(PARTS), PARTS, CRISP)


if __name__ == "__main__":
    main()
