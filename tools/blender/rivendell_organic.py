import argparse
import math
import os
import sys

import bmesh
import bpy

STOREY_TOP = 4.15
SIDES = 10
DECK = 4.38
WALL_FACE, WALL_BACK = 2.4, 2.9
ROOF_UNDER = 0.16
ROOF_TOP = ((0.0, 12.205), (1.44, 10.765), (2.88, 9.42), (4.24, 8.24), (5.44, 7.28), (6.4, 6.58), (7.2, 6.03), (8.0, 5.53))
STONE = (0.9, 0.9, 0.88)
PATINA = (0.05, 0.063, 0.045)


def blend(point):
    return (point[0], -point[2], point[1])


class Part:
    def __init__(self, name, colour):
        self.name, self.colour = name, colour
        self.verts, self.faces = [], []
        self.leaf_faces = 0
        self.cuts, self.after = [], None

    def vert(self, point):
        self.verts.append(blend(point))
        return len(self.verts) - 1

    def face(self, *ids):
        self.faces.append(tuple(ids))

    def quad(self, a, b, c, d, both=False):
        ids = [self.vert(p) for p in (a, b, c, d)]
        self.face(*ids)
        if both:
            self.face(*reversed(ids))

    def tube(self, path, radii, sides=SIDES, closed_ends=True):
        if max(radii) < 0.035:
            sides = 4
        rings = []
        for i, point in enumerate(path):
            ahead = path[min(i + 1, len(path) - 1)]
            back = path[max(i - 1, 0)]
            tangent = normal_of(sub(ahead, back))
            side = normal_of(cross(tangent, (0.0, 0.0, 1.0)) if abs(tangent[2]) < 0.9 else cross(tangent, (1.0, 0.0, 0.0)))
            up = cross(tangent, side)
            ring = []
            for k in range(sides):
                angle = 2 * math.pi * k / sides
                offset = tuple(radii[i] * (math.cos(angle) * side[j] + math.sin(angle) * up[j]) for j in range(3))
                ring.append(self.vert(tuple(point[j] + offset[j] for j in range(3))))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            for k in range(sides):
                self.face(a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k])
        if closed_ends:
            self.face(*reversed(rings[0]))
            self.face(*rings[-1])

    def lathe(self, profile, sides=SIDES, centre=(0.0, 0.0)):
        rings = []
        for radius, height in profile:
            rings.append([self.vert((centre[0] + radius * math.cos(2 * math.pi * k / sides), height, centre[1] + radius * math.sin(2 * math.pi * k / sides))) for k in range(sides)])
        for a, b in zip(rings, rings[1:]):
            for k in range(sides):
                self.face(a[(k + 1) % sides], a[k], b[k], b[(k + 1) % sides])
        self.face(*rings[0])
        self.face(*reversed(rings[-1]))

    def blade(self, base, heading, length, width, rise, curl=0.5, steps=5):
        axis = (math.cos(heading), 0.0, math.sin(heading))
        across = (-axis[2], 0.0, axis[0])
        left, right = [], []
        for i in range(steps + 1):
            t = i / steps
            lift = rise * (t ** 1.4) + curl * length * 0.5 * (t ** 3) * -1.0
            centre = tuple(base[j] + axis[j] * length * t for j in range(3))
            centre = (centre[0], centre[1] + lift, centre[2])
            half = width * 0.5 * math.sin(math.pi * min(1.0, t * 0.92 + 0.04)) ** 0.8
            left.append(self.vert(tuple(centre[j] + across[j] * half for j in range(3))))
            right.append(self.vert(tuple(centre[j] - across[j] * half for j in range(3))))
        self.leaf_faces += 2 * steps
        for i in range(steps):
            self.face(left[i], right[i], right[i + 1], left[i + 1])
            self.face(left[i + 1], right[i + 1], right[i], left[i])

    def prism(self, polygon, z0, z1):
        front = [self.vert((x, y, z0)) for x, y in polygon]
        back = [self.vert((x, y, z1)) for x, y in polygon]
        for tri in earclip(polygon):
            self.face(front[tri[2]], front[tri[1]], front[tri[0]])
            self.face(back[tri[0]], back[tri[1]], back[tri[2]])
        count = len(polygon)
        for i in range(count):
            j = (i + 1) % count
            self.face(front[i], front[j], back[j], back[i])

    def box(self, lo, hi):
        x0, y0, z0 = lo
        x1, y1, z1 = hi
        self.prism([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1)


def sub(a, b):
    return tuple(a[i] - b[i] for i in range(3))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def normal_of(a):
    length = math.sqrt(sum(v * v for v in a)) or 1.0
    return tuple(v / length for v in a)


def area2(poly):
    return sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))


def earclip(poly):
    index = list(range(len(poly)))
    if area2(poly) < 0:
        index.reverse()
    out = []

    def inside(p, a, b, c):
        def side(u, v, w):
            return (u[0] - w[0]) * (v[1] - w[1]) - (v[0] - w[0]) * (u[1] - w[1])
        d1, d2, d3 = side(p, a, b), side(p, b, c), side(p, c, a)
        return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))

    guard = 0
    while len(index) > 3 and guard < 10000:
        guard += 1
        for k in range(len(index)):
            a, b, c = index[k - 1], index[k], index[(k + 1) % len(index)]
            pa, pb, pc = poly[a], poly[b], poly[c]
            if (pb[0] - pa[0]) * (pc[1] - pa[1]) - (pb[1] - pa[1]) * (pc[0] - pa[0]) <= 1e-9:
                continue
            if any(inside(poly[o], pa, pb, pc) for o in index if o not in (a, b, c)):
                continue
            out.append((a, b, c))
            index.pop(k)
            break
        else:
            break
    out.append(tuple(index))
    return out


def arc(centre, radius, a0, a1, count):
    return [(centre[0] + radius * math.cos(a0 + (a1 - a0) * i / count), centre[1] + radius * math.sin(a0 + (a1 - a0) * i / count)) for i in range(count + 1)]




def bezier(points, count):
    out = []
    for i in range(count):
        t = i / (count - 1)
        u = 1 - t
        x = u ** 3 * points[0][0] + 3 * u * u * t * points[1][0] + 3 * u * t * t * points[2][0] + t ** 3 * points[3][0]
        y = u ** 3 * points[0][1] + 3 * u * u * t * points[1][1] + 3 * u * t * t * points[2][1] + t ** 3 * points[3][1]
        out.append((x, y))
    return out


def bud(part, centre, height, radius, sides=6):
    part.lathe([(0.0, centre[1]), (radius * 0.9, centre[1] + height * 0.25), (radius, centre[1] + height * 0.45), (radius * 0.6, centre[1] + height * 0.75), (0.0, centre[1] + height)], sides=sides, centre=(centre[0], centre[2]))


def leaf_blade_vertical(part, x, y, heading, length, z=0.0, wide=0.045):
    steps = 4
    left, right = [], []
    for i in range(steps + 1):
        t = i / steps
        cx, cy = x + math.cos(heading) * length * t, y + math.sin(heading) * length * t
        half = wide * math.sin(math.pi * min(1.0, t * 0.9 + 0.05))
        nx, ny = -math.sin(heading), math.cos(heading)
        left.append(part.vert((cx + nx * half, cy + ny * half, z)))
        right.append(part.vert((cx - nx * half, cy - ny * half, z)))
    part.leaf_faces += 2 * steps
    for i in range(steps):
        part.face(left[i], right[i], right[i + 1], left[i + 1])
        part.face(left[i + 1], right[i + 1], right[i], left[i])


def under(lateral):
    z = abs(lateral)
    for (z0, y0), (z1, y1) in zip(ROOF_TOP, ROOF_TOP[1:]):
        if z <= z1:
            return y0 + (y1 - y0) * (z - z0) / (z1 - z0) - ROOF_UNDER
    return ROOF_TOP[-1][1] - ROOF_UNDER


def lancet(half, spring, radius, count=14):
    cx = radius - half
    apex = math.sqrt(radius * radius - cx * cx)
    a1 = math.atan2(apex, -cx)
    left = [(cx + radius * math.cos(math.pi + (a1 - math.pi) * i / count), spring + radius * math.sin(math.pi + (a1 - math.pi) * i / count)) for i in range(count + 1)]
    right = [(-x, y) for x, y in reversed(left[:-1])]
    return left + right


def disc(centre, radius, count=20):
    return [(centre[0] + radius * math.cos(2 * math.pi * i / count), centre[1] + radius * math.sin(2 * math.pi * i / count)) for i in range(count)]


def ring_path(points, z, close=False):
    path = [(x, y, z) for x, y in points]
    if close:
        path.append(path[0])
    return path


def column():
    part = Part("column", STONE)
    part.lathe([(0.0, 0.0), (0.21, 0.0), (0.21, 0.09), (0.17, 0.13), (0.17, 0.2), (0.135, 0.24), (0.13, 0.6), (0.122, 2.0), (0.112, 3.45), (0.135, 3.5), (0.135, 3.56), (0.11, 3.6), (0.0, 3.6)], sides=12)
    for k in range(8):
        heading = 2 * math.pi * k / 8
        part.blade((0.1 * math.cos(heading), 3.58, 0.1 * math.sin(heading)), heading, 0.4, 0.24, 0.3, 0.8)
        mid = heading + math.pi / 8
        part.blade((0.11 * math.cos(mid), 3.6, 0.11 * math.sin(mid)), mid, 0.22, 0.13, 0.24, 0.6)
    part.lathe([(0.0, 3.93), (0.27, 3.93), (0.3, 3.99), (0.3, 4.1), (0.27, STOREY_TOP), (0.0, STOREY_TOP)], sides=12)
    return part


ARCH_HALF, ARCH_SPRING, ARCH_RADIUS = 1.85, 1.45, 2.6


def arch_point():
    part = Part("arch-point", STONE)
    curve = lancet(ARCH_HALF, ARCH_SPRING, ARCH_RADIUS, 16)
    outline = [(-2.0, ARCH_SPRING)] + curve + [(2.0, ARCH_SPRING), (2.0, STOREY_TOP), (-2.0, STOREY_TOP)]
    part.prism(outline, -0.09, 0.09)
    return part


def arch_bead():
    part = Part("arch-bead", STONE)
    curve = lancet(ARCH_HALF, ARCH_SPRING, ARCH_RADIUS, 16)
    part.tube(ring_path(curve, -0.11), [0.055] * len(curve), sides=6)
    outer = lancet(ARCH_HALF + 0.12, ARCH_SPRING, ARCH_RADIUS + 0.13, 16)
    part.tube(ring_path(outer, -0.1), [0.03] * len(outer), sides=6)
    half = len(curve) // 2
    for sign in (-1, 1):
        for k in range(4):
            index = 3 + k * 2 if sign < 0 else len(curve) - 4 - k * 2
            x, y = curve[index]
            heading = math.atan2(0.45, -sign * 0.55) if k % 2 == 0 else math.atan2(0.9, sign * -0.2)
            leaf_blade_vertical(part, x, y, heading, 0.3 - 0.02 * k, -0.12, 0.07)
    bud_up = lancet(ARCH_HALF, ARCH_SPRING, ARCH_RADIUS, 16)[half]
    part.lathe([(0.0, bud_up[1]), (0.05, bud_up[1] + 0.05), (0.06, bud_up[1] + 0.12), (0.0, bud_up[1] + 0.3)], sides=6, centre=(bud_up[0], -0.11))
    return part


def strut():
    part = Part("strut", PATINA)
    main = bezier([(0.0, -1.15), (0.1, 0.6), (1.0, 0.1), (1.75, 0.5)], 16)
    part.tube([(0.0, y, -r) for r, y in main], [0.1 - 0.05 * i / 15 for i in range(16)], sides=7)
    brace = bezier([(0.0, -0.1), (0.6, -0.05), (1.0, 0.3), (1.2, 0.5)], 10)
    part.tube([(0.0, y, -r) for r, y in brace], [0.055 - 0.02 * i / 9 for i in range(10)], sides=6)
    part.lathe([(0.0, -1.34), (0.08, -1.3), (0.12, -1.2), (0.11, -1.1), (0.0, -1.05)], sides=7)
    for k in range(3):
        part.blade((0.0, -0.9 + 0.5 * k, -0.02 - 0.28 * k), math.pi * 0.5, 0.34, 0.17, 0.14, 0.3, 4)
        part.blade((0.0, -0.9 + 0.5 * k, -0.02 - 0.28 * k), -math.pi * 0.5, 0.34, 0.17, 0.14, 0.3, 4)
    return part


def crest():
    part = Part("crest", PATINA)
    path = [(-1.0 + 2.0 * i / 8, 0.0, 0.0) for i in range(9)]
    part.tube(path, [0.06] * 9, sides=6)
    for x in (-0.75, -0.25, 0.25, 0.75):
        bud(part, (x, 0.02, 0.0), 0.28, 0.075)
    for x in (-0.5, 0.0, 0.5, 1.0, -1.0):
        part.blade((x, 0.02, 0.0), math.pi * 0.5, 0.1, 0.06, 0.08, 0.2, 3)
    return part


def finial():
    part = Part("finial", PATINA)
    part.lathe([(0.0, 0.0), (0.11, 0.0), (0.075, 0.1), (0.04, 0.3), (0.045, 0.7), (0.12, 0.82), (0.14, 0.95), (0.06, 1.15), (0.02, 1.5), (0.0, 1.9)], sides=8)
    for k in range(6):
        heading = 2 * math.pi * k / 6
        part.blade((0.03 * math.cos(heading), 0.55, 0.03 * math.sin(heading)), heading, 0.26, 0.11, 0.22, 0.9, 4)
    return part


DOOR = dict(half=0.95, sill=DECK, spring=6.0, radius=1.9)
WINDOW = dict(half=0.45, sill=5.3, spring=6.5, radius=0.9)
WINDOW_AT = 3.0
ROUND_AT, ROUND_Y, ROUND_R = 5.3, 5.8, 0.5
ROSE_Y, ROSE_R = 9.85, 0.75
WALL_HALF = 7.4
DECK_HALF = 7.9


def lancet_opening(at, spec):
    curve = lancet(spec["half"], spec["spring"], spec["radius"], 12)
    return [(at - spec["half"], spec["sill"])] + [(at + x, y) for x, y in curve] + [(at + spec["half"], spec["sill"])]


def openings():
    shapes = [lancet_opening(0.0, DOOR)]
    for at in (-WINDOW_AT, WINDOW_AT):
        shapes.append(lancet_opening(at, WINDOW))
    for at in (-ROUND_AT, ROUND_AT):
        shapes.append(disc((at, ROUND_Y), ROUND_R))
    shapes.append(disc((0.0, ROSE_Y), ROSE_R, 28))
    return shapes


def front_wall():
    part = Part("front-wall", STONE)
    zs = [WALL_HALF - 0.4 * i for i in range(int(2 * WALL_HALF / 0.4) + 1)]
    top = [(z, under(z) - 0.02) for z in zs]
    outline = [(-WALL_HALF, STOREY_TOP), (WALL_HALF, STOREY_TOP)] + top
    part.prism(outline, WALL_FACE, WALL_BACK)
    for shape in openings():
        cutter = Part("cut", STONE)
        cutter.prism(shape, WALL_FACE - 0.2, WALL_BACK - 0.2)
        part.cuts.append(cutter)
    deck = Part("deck", STONE)
    deck.box((-DECK_HALF, STOREY_TOP, -0.2), (DECK_HALF, DECK, WALL_FACE))
    deck.box((-DECK_HALF, STOREY_TOP - 0.12, -0.28), (DECK_HALF, STOREY_TOP, 0.0))
    part.after = deck
    return part


def front_frame():
    part = Part("front-frame", STONE)
    mouth, bars = WALL_FACE - 0.04, WALL_FACE + 0.22
    for at, spec in ((0.0, DOOR), (-WINDOW_AT, WINDOW), (WINDOW_AT, WINDOW)):
        outline = lancet_opening(at, spec)
        part.tube(ring_path(outline, mouth), [0.05] * len(outline), sides=6)
        curve = lancet(spec["half"], spec["spring"], spec["radius"], 12)
        apex = curve[len(curve) // 2][1]
        part.tube([(at, spec["sill"] + 0.02, bars), (at, apex - 0.04, bars)], [0.022, 0.022], sides=5)
        for fraction in (0.4,) if spec is WINDOW else (0.3, 0.62):
            y = spec["sill"] + (spec["spring"] - spec["sill"]) * fraction
            part.tube([(at - spec["half"] + 0.03, y, bars), (at + spec["half"] - 0.03, y, bars)], [0.022, 0.022], sides=5)
        part.tube([(at - spec["half"], spec["sill"], mouth), (at + spec["half"], spec["sill"], mouth)], [0.06, 0.06], sides=6)
        for sign in (-1, 1):
            leaf_blade_vertical(part, at + sign * (spec["half"] + 0.06), spec["spring"] - 0.1, math.pi * 0.5 + sign * 0.5, 0.35, mouth - 0.02, 0.08)
    for at in (-ROUND_AT, ROUND_AT):
        round_frame(part, at, ROUND_Y, ROUND_R, mouth, bars)
    return part


def round_frame(part, x, y, radius, mouth, bars):
    ring = [(x + (radius + 0.02) * math.cos(2 * math.pi * i / 20), y + (radius + 0.02) * math.sin(2 * math.pi * i / 20), mouth) for i in range(21)]
    part.tube(ring, [0.05] * 21, sides=6)
    for k in range(6):
        angle = math.pi * k / 6
        part.tube([(x + radius * math.cos(angle), y + radius * math.sin(angle), bars), (x - radius * math.cos(angle), y - radius * math.sin(angle), bars)], [0.02, 0.02], sides=5)
    inner = [(x + radius * 0.5 * math.cos(2 * math.pi * i / 14), y + radius * 0.5 * math.sin(2 * math.pi * i / 14), bars) for i in range(15)]
    part.tube(inner, [0.02] * 15, sides=5)


TIE_Y0, TIE_Y1, TIE_HALF = 8.38, 8.6, 3.25


def front_tracery():
    part = Part("front-tracery", STONE)
    part.box((-TIE_HALF, TIE_Y0, -0.1), (TIE_HALF, TIE_Y1, 0.1))
    zs = [-TIE_HALF + 0.2 * i for i in range(int(2 * TIE_HALF / 0.2) + 1)]
    rafter = [(z, under(z) - 0.04, 0.0) for z in zs]
    part.tube(rafter, [0.05] * len(rafter), sides=6)
    apex = under(0.0) - 0.06
    part.tube([(0.0, TIE_Y1, 0.0), (0.0, apex, 0.0)], [0.045, 0.03], sides=6)
    centre = (0.0, 9.85)
    ring = [(centre[0] + 0.98 * math.cos(2 * math.pi * i / 24), centre[1] + 0.98 * math.sin(2 * math.pi * i / 24), 0.0) for i in range(25)]
    part.tube(ring, [0.04] * 25, sides=6)
    for k in range(6):
        angle = 2 * math.pi * k / 6 + math.pi / 6
        petal = bezier([(0.0, 0.0), (0.45 * math.cos(angle - 0.5), 0.45 * math.sin(angle - 0.5)), (0.7 * math.cos(angle + 0.5), 0.7 * math.sin(angle + 0.5)), (0.96 * math.cos(angle), 0.96 * math.sin(angle))], 9)
        part.tube([(centre[0] + px, centre[1] + py, 0.0) for px, py in petal], [0.026] * 9, sides=5)
    for sign in (-1, 1):
        for rise in (0.0, 1):
            curve = bezier([(sign * 0.05, TIE_Y1 + 0.02), (sign * 1.1, TIE_Y1 + 0.5 + rise * 0.3), (sign * 1.9, TIE_Y1 + 1.3), (sign * 2.55 - sign * 0.3 * rise, TIE_Y1 + 0.1 + rise * 0.7)], 14)
            part.tube([(x, y, 0.0) for x, y in curve], [0.03] * 14, sides=5)
        for k, (x, y, heading, length) in enumerate(((1.1, 9.3, 0.6, 0.38), (1.9, 9.65, 1.1, 0.34), (2.55, 8.95, 1.4, 0.3), (0.45, 11.0, 1.3, 0.3))):
            leaf_blade_vertical(part, sign * x, y, math.pi * 0.5 - sign * (math.pi * 0.5 - heading), length, 0.0, 0.09)
        bud(part, (sign * 2.9, TIE_Y1, 0.0), 0.3, 0.07)
    for k in range(5):
        leaf_blade_vertical(part, 0.0, apex - 0.1, math.pi * 0.5 + (k - 2) * 0.5, 0.35, 0.0, 0.08)
    return part


def post(name, lateral, count_braces=True):
    part = Part(name, STONE)
    top = under(lateral) - 0.28
    height = top - DECK
    part.lathe([(0.0, 0.0), (0.16, 0.0), (0.16, 0.08), (0.12, 0.12), (0.1, 0.2), (0.085, 0.3), (0.075, height - 0.3), (0.085, height - 0.2), (0.11, height - 0.12), (0.12, height - 0.06), (0.12, height), (0.0, height)], sides=10)
    for k in range(6):
        heading = 2 * math.pi * k / 6
        part.blade((0.08 * math.cos(heading), height - 0.35, 0.08 * math.sin(heading)), heading, 0.3, 0.17, 0.22, 0.8, 4)
    for sign in (-1, 1):
        reach = lateral + sign * 1.0
        end_y = under(reach) - 0.1 - DECK
        curve = bezier([(0.0, height - 1.25), (0.0, height - 0.45), (sign * 0.45, end_y - 0.3), (sign * 1.0, end_y)], 12)
        part.tube([(x, y, 0.0) for x, y in curve], [0.065 - 0.02 * i / 11 for i in range(12)], sides=6)
    return part


def post_3():
    return post("post-3", 3.2)


def post_6():
    return post("post-6", 6.0)


def branch_rail():
    part = Part("branch-rail", PATINA)
    low, high = 0.12, 0.98
    part.tube([(-1.0, low, 0.0), (1.0, low, 0.0)], [0.04, 0.04], sides=6)
    part.tube([(-1.0, high, 0.0), (1.0, high, 0.0)], [0.055, 0.055], sides=6)
    for x, height in ((-0.97, 1.14), (0.97, 1.14), (0.0, 1.06)):
        part.tube([(x, 0.0, 0.0), (x, height, 0.0)], [0.06, 0.05], sides=6)
        bud(part, (x, height, 0.0), 0.2, 0.07)
    for phase in (0.0, math.pi):
        path = [(-0.9 + 1.8 * i / 24, 0.55 + 0.3 * math.sin(2 * math.pi * 1.5 * i / 24 + phase), 0.0) for i in range(25)]
        part.tube(path, [0.025] * 25, sides=5)
    for x in (-0.6, -0.3, 0.3, 0.6):
        leaf_blade_vertical(part, x, 0.8, math.pi * 0.5 + (0.6 if x > 0 else -0.6), 0.2, 0.0, 0.06)
    for x in (-0.45, 0.45):
        leaf_blade_vertical(part, x, 0.3, math.pi * 0.5 - (0.5 if x > 0 else -0.5), 0.2, 0.0, 0.06)
    return part


def lamp_post():
    part = Part("lamp-post", PATINA)
    part.lathe([(0.0, 0.0), (0.12, 0.0), (0.12, 0.1), (0.07, 0.2), (0.045, 0.4), (0.04, 2.0), (0.05, 2.12), (0.0, 2.15)], sides=8)
    arm = bezier([(0.0, 2.1), (0.0, 2.6), (0.3, 2.75), (0.34, 2.45)], 12)
    part.tube([(x, y, 0.0) for x, y in arm], [0.035 - 0.01 * i / 11 for i in range(12)], sides=6)
    cx, cy = 0.34, 2.45
    for k in range(6):
        angle = 2 * math.pi * k / 6
        x, z = cx + 0.11 * math.cos(angle), 0.11 * math.sin(angle)
        part.tube([(x, cy - 0.34, z), (x, cy - 0.04, z)], [0.014, 0.014], sides=4)
    part.lathe([(0.0, cy - 0.38), (0.12, cy - 0.38), (0.12, cy - 0.34), (0.0, cy - 0.34)], sides=6, centre=(cx, 0.0))
    part.lathe([(0.0, cy), (0.14, cy), (0.13, cy + 0.04), (0.04, cy + 0.12), (0.0, cy + 0.2)], sides=6, centre=(cx, 0.0))
    return part


PARTS = (column, arch_point, arch_bead, strut, crest, finial, front_wall, front_frame, front_tracery, post_3, post_6, branch_rail, lamp_post)


def mesh_object(part, name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(part.verts, [], [list(face) for face in part.faces])
    mesh.update()
    shaped = bmesh.new()
    shaped.from_mesh(mesh)
    bmesh.ops.remove_doubles(shaped, verts=shaped.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(shaped, edges=shaped.edges, dist=1e-6)
    if part.cuts or name.startswith("cut"):
        bmesh.ops.recalc_face_normals(shaped, faces=shaped.faces)
    shaped.to_mesh(mesh)
    shaped.free()
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    return thing


def carve(part):
    main = mesh_object(part, part.name)
    for index, cutter in enumerate(part.cuts):
        tool = mesh_object(cutter, "cut%d" % index)
        modifier = main.modifiers.new("cut%d" % index, "BOOLEAN")
        modifier.operation = "DIFFERENCE"
        modifier.solver = "EXACT"
        modifier.object = tool
        bpy.context.view_layer.objects.active = main
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        bpy.data.objects.remove(tool)
    if part.after:
        extra = mesh_object(part.after, "extra")
        bpy.ops.object.select_all(action="DESELECT")
        main.select_set(True)
        extra.select_set(True)
        bpy.context.view_layer.objects.active = main
        bpy.ops.object.join()
    return main


def write(part, folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    thing = carve(part) if part.cuts else mesh_object(part, part.name)
    mesh = thing.data
    mesh.validate(clean_customdata=True)
    for polygon in mesh.polygons:
        polygon.use_smooth = False
    made = bpy.data.materials.new("organic")
    made.use_nodes = True
    node = made.node_tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = (*part.colour, 1.0)
    node.inputs["Roughness"].default_value = 0.8
    mesh.materials.append(made)
    path = os.path.join(folder, part.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True, export_animations=False)
    tris = sum(len(polygon.vertices) - 2 for polygon in mesh.polygons)
    return tris, part.leaf_faces * 1


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the organic parts of Rivendell's own look: leaf-capital columns, pointed arches, curved struts, a bud crest, finials, an open gable front with set-back wall, tie beam tracery, slim posts, a branch rail and a lamp post")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    for build in PARTS:
        part = build()
        tris, leaves = write(part, args.out)
        print("organic %s %d triangles %d leaf" % (part.name, tris, leaves))


main()
