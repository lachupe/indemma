import argparse
import math
import os
import sys
from itertools import pairwise

import bmesh
from mathutils import Vector

sys.path[:0] = [os.path.dirname(os.path.abspath(__file__))]
import house_parts as H  # noqa: E402


def swept(path, wide, deep, sides=0, closed=False):
    bm = bmesh.new()
    count = len(path)
    rings = []
    for i, (x, y, z) in enumerate(path):
        ahead = path[(i + 1) % count] if closed or i + 1 < count else path[i]
        back = path[i - 1] if closed or i else path[i]
        way = Vector((ahead[0] - back[0], ahead[1] - back[1], 0.0)).normalized()
        side = Vector((-way.y, way.x, 0.0))
        w, d = (wide[i], deep[i]) if isinstance(wide, list) else (wide, deep)
        if sides:
            spots = [(math.cos(math.tau * (k + 0.5) / sides) * w / 2, math.sin(math.tau * (k + 0.5) / sides) * d / 2) for k in range(sides)]
        else:
            spots = [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)]
        rings.append([bm.verts.new(Vector((x, y, z)) + side * a + Vector((0.0, 0.0, b))) for a, b in spots])
    around = len(rings[0])
    for a, b in [*pairwise(rings), *([(rings[-1], rings[0])] if closed else [])]:
        for k in range(around):
            j = (k + 1) % around
            bm.faces.new((a[k], a[j], b[j], b[k]))
    if not closed:
        bm.faces.new(rings[0])
        bm.faces.new(rings[-1])
    return bm


def curve(points, count):
    out = []
    for i in range(count):
        t = i / (count - 1)
        u = 1.0 - t
        share = (u ** 3, 3 * u * u * t, 3 * u * t * t, t ** 3)
        out.append((sum(s * p[0] for s, p in zip(share, points, strict=True)), sum(s * p[1] for s, p in zip(share, points, strict=True)), 0.0))
    return out


def tapered(path, start, end, deep=None):
    last = len(path) - 1
    wide = [start + (end - start) * i / last for i in range(len(path))]
    return wide, [w * (deep or 1.0) for w in wide]


def leaf(foot, heading, length, wide, thick=0.03, bend=0.25, z=0.0):
    ahead, across = Vector((math.cos(heading), math.sin(heading), 0.0)), Vector((-math.sin(heading), math.cos(heading), 0.0))
    at = lambda along, aside, out: Vector((foot[0], foot[1], z + out)) + ahead * along * length + across * (aside * wide + bend * length * along * along)
    bm = bmesh.new()
    rim = [at(0.0, 0.0, 0.0), at(0.45, 0.5, 0.0), at(1.0, 0.0, 0.0), at(0.45, -0.5, 0.0)]
    front, back = bm.verts.new(at(0.42, 0.0, thick)), bm.verts.new(at(0.42, 0.0, -thick))
    loop = [bm.verts.new(p) for p in rim]
    for i in range(4):
        bm.faces.new((loop[i], loop[(i + 1) % 4], front))
        bm.faces.new((loop[(i + 1) % 4], loop[i], back))
    return bm


def petal(centre, turn, foot, tip, wide, thick=0.022):
    out, across = Vector((math.cos(turn), 0.0, math.sin(turn))), Vector((-math.sin(turn), 0.0, math.cos(turn)))
    at = lambda reach, up, aside, lift: Vector((centre[0], up, centre[1])) + out * (reach + lift) + across * aside
    middle = ((foot[0] + tip[0]) * 0.42, foot[1] + (tip[1] - foot[1]) * 0.55)
    bm = bmesh.new()
    loop = [bm.verts.new(p) for p in (at(*foot, 0.0, 0.0), at(*middle, wide / 2, 0.0), at(*tip, 0.0, 0.0), at(*middle, -wide / 2, 0.0))]
    front, back = bm.verts.new(at(*middle, 0.0, thick)), bm.verts.new(at(*middle, 0.0, -thick))
    for i in range(4):
        bm.faces.new((loop[i], loop[(i + 1) % 4], front))
        bm.faces.new((loop[(i + 1) % 4], loop[i], back))
    return bm


def bud(centre, foot, high, radius, sides=5):
    return H.lathe([(radius * 0.4, foot), (radius, foot + high * 0.4), (radius * 0.12, foot + high)], sides, centre)


def lancet(half, spring, apex, count):
    rise = apex - spring
    radius = (half * half + rise * rise) / (2.0 * half)
    turn = math.asin(min(1.0, rise / radius))
    left = [(radius - half - radius * math.cos(turn * i / count), spring + radius * math.sin(turn * i / count), 0.0) for i in range(count + 1)]
    return left + [(-x, y, z) for x, y, z in reversed(left[:-1])]


def moved(points, x=0.0, y=0.0, z=0.0):
    return [(a + x, b + y, c + z) for a, b, c in points]


def crest(name, kind):
    part = H.Part(name)
    low = -0.45
    part.add(swept([(-1.5, low + 0.11, 0.0), (1.5, low + 0.11, 0.0)], 0.22, 0.34), "body", grain="x", tone=0.95)
    for at in range(5):
        x, tall = -1.2 + 0.6 * at, 0.68 if at % 2 == 0 else 0.5
        if kind == "bud":
            part.add(leaf((x, low + 0.2), math.pi / 2, tall, 0.26, 0.07, 0.0), "body")
            for hand in (-1, 1):
                part.add(leaf((x + hand * 0.06, low + 0.2), math.pi / 2 - hand * 1.0, 0.32, 0.12, bend=hand * 0.5), "body", fine=True)
        else:
            part.add(leaf((x - 0.02, low + 0.2), math.pi / 2, tall, 0.26, 0.07, 0.32), "body")
            sweep = moved(curve([(-0.24, 0.0), (0.0, 0.02), (0.22, 0.3), (0.0, 0.3)], 4), x + 0.1, low + 0.19)
            part.add(swept(sweep, *tapered(sweep, 0.09, 0.03, 0.8), sides=3), "body", fine=True)
    return part


def finial(name, kind):
    part = H.Part(name)
    foot = -1.0
    grown = lambda co: co * 1.4
    if kind == "bud":
        part.add(H.lathe([(0.17, foot), (0.1, foot + 0.16), (0.055, foot + 0.5), (0.15, foot + 1.05), (0.11, foot + 1.3), (0.01, foot + 2.0)], 5, (0.0, 0.0)), "body", move=grown)
        for k in range(5):
            part.add(petal((0.0, 0.0), math.tau * k / 5, (0.04, foot + 0.62), (0.25, foot + 0.98), 0.12), "body", move=grown, fine=True)
        for k in range(5):
            part.add(petal((0.0, 0.0), math.tau * (k + 0.5) / 5, (0.06, foot + 0.08), (0.24, foot + 0.32), 0.12), "body", move=grown, fine=True)
    else:
        part.add(H.lathe([(0.17, foot), (0.1, foot + 0.16), (0.045, foot + 0.7)], 5, (0.0, 0.0)), "body", move=grown)
        for hand in (-1, 1):
            loop = moved(curve([(0.0, 0.0), (hand * 0.42, 0.35), (hand * 0.3, 0.8), (0.0, 0.92)], 5), 0.0, foot + 0.62)
            part.add(swept(loop, *tapered(loop, 0.09, 0.06, 0.9), sides=3), "body", move=grown)
            part.add(leaf((hand * 0.16, foot + 0.95), math.pi / 2 + hand * 0.4, 0.3, 0.1, bend=hand * 0.2), "body", move=grown, fine=True)
            part.add(leaf((0.0, foot + 0.72), math.pi / 2 - hand * 0.3, 0.45, 0.12, bend=hand * 0.2), "body", move=grown, fine=True)
        part.add(H.lathe([(0.03, foot + 1.48), (0.075, foot + 1.62), (0.005, foot + 2.0)], 5, (0.0, 0.0)), "body", move=grown)
        for k in range(5):
            part.add(petal((0.0, 0.0), math.tau * k / 5, (0.06, foot + 0.08), (0.23, foot + 0.34), 0.12), "body", move=grown, fine=True)
    return part


def strut():
    part = H.Part("strut")
    out = lambda co: Vector((co.z, co.y, co.x))
    main = curve([(-0.85, -0.8), (-0.78, 0.25), (-0.1, 0.35), (0.86, 0.8)], 5)
    part.add(swept(main, *tapered(main, 0.15, 0.09, 0.9)), "body", grain="y", move=out)
    part.add(swept([(-0.84, -0.85, 0.0), (-0.84, 0.8, 0.0)], 0.07, 0.12), "body", grain="y", tone=0.9, move=out)
    inner = curve([(-0.8, 0.72), (-0.5, 0.7), (-0.35, 0.5), (-0.42, 0.12)], 6)
    part.add(swept(inner, *tapered(inner, 0.07, 0.035)), "body", grain="y", move=out, fine=True)
    for foot, heading, bend in (((-0.6, 0.02), 1.0, 0.3), ((-0.3, 0.26), 2.3, -0.3), ((0.15, 0.4), 1.2, 0.3)):
        part.add(leaf(foot, heading, 0.32, 0.13, bend=bend), "body", move=out, fine=True)
    part.add(bud((0.0, 0.0), 0.0, 0.2, 0.08), "body", move=lambda co: Vector((co.x, -0.7 - co.y * 0.75, co.z - 0.78)), fine=True)
    part.rewind_reflection(0)
    return part


def rail():
    part = H.Part("gable-rail")
    low, high = -0.5, 0.5
    part.add(swept([(-1.0, high - 0.045, 0.0), (1.0, high - 0.045, 0.0)], 0.09, 0.15), "body")
    part.add(swept([(-1.0, low + 0.12, 0.0), (1.0, low + 0.12, 0.0)], 0.06, 0.09), "body")
    for x in (-0.985, 0.985):
        part.add(swept([(x, low, 0.0), (x, high - 0.02, 0.0)], 0.03, 0.09), "body", grain="y", fine=True)
    for hand in (-1, 1):
        for x in (-0.5, 0.5):
            spots = (0.0, 0.16, 0.48, 0.8, 0.96) if hand < 0 else (0.0, 0.16, 0.32, 0.48, 0.64, 0.8, 0.96)
            branch = [(x - 0.48 + at, hand * 0.29 * math.cos(math.pi * at / 0.48) - 0.02, 0.02 * hand) for at in spots]
            part.add(swept(branch, 0.05, 0.05, 3), "body", fine=hand > 0)
    for x in (-0.76, -0.24, 0.24, 0.76):
        up = 1 if x in (-0.76, 0.24) else -1
        part.add(leaf((x, -0.02), up * math.pi / 2 + 0.3, 0.2, 0.09, bend=0.3), "body", fine=True)
        part.add(leaf((x, -0.02), up * math.pi / 2 - 0.7, 0.16, 0.07, bend=-0.3), "body", fine=True)
    return part


def slim_post():
    part = H.Part("gable-post")
    part.add(H.lathe([(0.13, -1.8), (0.075, -1.55), (0.06, 1.2), (0.14, 1.72), (0.14, 1.8)], 5, (0.0, 0.0)), "body", grain="y")
    for k in range(5):
        turn = math.tau * (k + 0.25) / 5
        part.add(petal((0.0, 0.0), turn, (0.05, 1.15), (0.25, 1.62), 0.16), "body", grain="y", fine=True)
        part.add(petal((0.0, 0.0), turn + 0.6, (0.07, -1.6), (0.15, -1.32), 0.1), "body", grain="y", fine=True)
    return part


def slim_arch():
    part = H.Part("gable-arch")
    part.add(swept(lancet(1.56, -0.75, 0.69, 4), 0.09, 0.12), "body")
    part.add(swept(moved(lancet(0.72, -0.42, 0.36, 4), 0.0, 0.05), 0.05, 0.06), "body", fine=True)
    for hand in (-1, 1):
        scroll = curve([(hand * 1.5, -0.6), (hand * 1.0, -0.5), (hand * 0.62, -0.1), (hand * 0.98, 0.0)], 6)
        part.add(swept(scroll, *tapered(scroll, 0.06, 0.035)), "body", fine=True)
        part.add(leaf((hand * 0.95, -0.02), math.pi / 2 - hand * 0.5, 0.24, 0.1, bend=hand * 0.3), "body", fine=True)
        part.add(swept([(hand * 1.56, 0.7, 0.0), (hand * 0.1, 0.68, 0.0)], 0.05, 0.07), "body")
    return part


def tracery(name, kind):
    part = H.Part(name)
    low, high, half = -2.0, 2.0, 4.0
    part.add(swept([(-half, low + 0.06, 0.0), (half, low + 0.06, 0.0)], 0.12, 0.12), "body")
    for hand in (-1, 1):
        part.add(swept([(hand * (half - 0.06), low + 0.06, 0.0), (hand * half * 0.5, -0.1, 0.0), (hand * 0.04, high - 0.05, 0.0)], 0.1, 0.12), "body")
    if kind == "tree":
        part.add(swept([(0.0, low + 0.1, 0.0), (0.0, high - 0.1, 0.0)], [0.16, 0.06], [0.12, 0.08]), "body", grain="y")
        for hand in (-1, 1):
            for foot, reach, top, first in ((low + 0.35, 2.75, -0.95, False), (low + 1.0, 1.75, 0.05, True), (low + 1.8, 0.95, 0.9, True)):
                branch = curve([(0.0, foot), (hand * reach * 0.45, foot + 0.05), (hand * reach, top - 0.75), (hand * reach * 0.92, top)], 8)
                part.add(swept(branch, *tapered(branch, 0.08, 0.04)), "body", fine=first)
                for share, turn in ((4, 1.0), (6, 0.4)):
                    part.add(leaf(branch[share][:2], math.pi / 2 - hand * turn, 0.34, 0.13, bend=hand * 0.25), "body", fine=True)
    elif kind == "star":
        ring = [(0.78 * math.cos(math.tau * i / 14), -0.35 + 0.78 * math.sin(math.tau * i / 14), 0.0) for i in range(14)]
        part.add(swept(ring, 0.08, 0.1, closed=True), "body")
        for k in range(6):
            turn = math.tau * k / 6 + math.pi / 6
            part.add(leaf((0.0, -0.35), turn, 0.72, 0.22, 0.04, 0.0), "body", fine=True)
        for hand in (-1, 1):
            sweep = curve([(hand * 3.4, low + 0.1), (hand * 2.7, -0.6), (hand * 1.6, -1.3), (hand * 0.82, -0.6)], 9)
            part.add(swept(sweep, *tapered(sweep, 0.08, 0.05)), "body")
            under = curve([(hand * 0.1, low + 0.1), (hand * 0.9, low + 0.3), (hand * 1.6, -0.9), (hand * 2.1, -0.85)], 8)
            part.add(swept(under, *tapered(under, 0.07, 0.04)), "body", fine=True)
            for at, turn in ((3, 0.7), (6, -0.2)):
                part.add(leaf(sweep[at][:2], math.pi / 2 + hand * turn, 0.36, 0.14, bend=hand * 0.25), "body", fine=True)
        part.add(swept([(0.0, 0.42, 0.0), (0.0, high - 0.1, 0.0)], 0.07, 0.08), "body", grain="y")
    else:
        for x, top in ((-2.4, -0.9), (0.0, 1.1), (2.4, -0.9)):
            wide = 1.05 if x == 0.0 else 0.85
            part.add(swept(moved(lancet(wide, low + 0.9 if x == 0.0 else low + 0.12, top, 6), x), 0.08, 0.1), "body")
            if x == 0.0:
                for hand in (-1, 1):
                    part.add(swept([(hand * wide, low + 0.1, 0.0), (hand * wide, low + 0.92, 0.0)], 0.08, 0.1), "body", grain="y")
        for hand in (-1, 1):
            vine = curve([(hand * 0.06, low + 0.12), (hand * 1.0, -1.2), (hand * -0.9, -0.5), (hand * 0.04, 0.8)], 9)
            part.add(swept(vine, *tapered(vine, 0.06, 0.035)), "body", fine=True)
            for at, turn in ((3, 0.9), (6, -0.9)):
                part.add(leaf(vine[at][:2], math.pi / 2 - hand * turn, 0.3, 0.12, bend=hand * 0.25), "body", fine=True)
            part.add(leaf((hand * 2.4, low + 0.3), math.pi / 2, 0.75, 0.24, 0.04, 0.0), "body", fine=True)
            part.add(leaf((hand * 1.3, -0.3), math.pi / 2 - hand * 0.5, 0.6, 0.2, 0.04, hand * 0.2), "body", fine=True)
    return part


def leaf_column():
    part = H.Part("leaf-column")
    foot, top = -2.3, 2.3
    part.add(H.lathe([(0.24, foot), (0.24, foot + 0.6), (0.135, foot + 0.85), (0.115, 0.6), (0.22, 1.15), (0.22, 1.25)], 6, (0.0, 0.0)), "body", grain="y")
    part.add(swept([(0.0, 1.2, 0.0), (0.0, top, 0.0)], 0.2, 0.2), "body", grain="y")
    for k in range(6):
        turn = math.tau * k / 6 + 0.26
        part.add(petal((0.0, 0.0), turn, (0.1, 0.62), (0.33, 1.12), 0.2, 0.03), "body", grain="y", fine=True)
    return part


def pointed(half, spring, apex):
    return [(x * 1.5, y, z) for x, y, z in lancet(half / 1.5, spring, apex, 5)]


def front_arch():
    part = H.Part("front-arch")
    part.add(swept(pointed(1.7, -0.95, 0.85), 0.16, 0.22), "body")
    part.add(swept(moved(pointed(1.56, -0.95, 0.66), 0.0, 0.0, 0.03), 0.05, 0.22), "body", tone=0.92, fine=True)
    for hand in (-1, 1):
        part.add(leaf((hand * 1.28, 0.2), math.pi / 2 - hand * 0.15, 0.55, 0.2, 0.05, hand * 0.25, 0.03), "body", fine=True)
        part.add(leaf((hand * 1.36, 0.05), math.pi / 2 - hand * 1.0, 0.34, 0.14, 0.04, hand * 0.3, 0.03), "body", fine=True)
    part.add(leaf((0.0, 0.72), math.pi / 2, 0.24, 0.16, 0.06, 0.0, 0.05), "body", fine=True)
    return part


EAVE = [(-0.2, 0.0), (0.3, 0.0), (0.345, 0.08), (0.57, 0.24), (1.15, 0.285), (1.3, 0.265), (1.36, 0.405), (1.26, 0.475), (1.225, 0.36), (-0.2, 0.4)]


def across(profile, x0, x1):
    bm = bmesh.new()
    rings = [[bm.verts.new(Vector((x, y, z))) for z, y in profile] for x in (x0, x1)]
    for k in range(len(profile)):
        j = (k + 1) % len(profile)
        bm.faces.new((rings[0][k], rings[0][j], rings[1][j], rings[1][k]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[1])
    return bm


def look_eave():
    part = H.Part("look-eave")
    seated = lambda profile: [(z - 0.58, y - 0.25) for z, y in profile]
    shade = lambda co, normal: 0.7 if normal.y < -0.5 else 1.0
    part.add(across(seated(EAVE), -1.0, 1.0), "body", shade=shade)
    rib = [(0.33, 0.02), (0.56, 0.19), (1.15, 0.235), (1.15, 0.29), (0.55, 0.245), (0.33, 0.1)]
    for x in (-0.75, -0.25, 0.25, 0.75):
        part.add(across(seated(rib), x - 0.04, x + 0.04), "body", tone=0.95, shade=shade, fine=True)
    return part


def look_window():
    part = H.Part("look-window")
    frame = [(-0.63, -1.1, 0.0), *lancet(0.63, 0.1, 1.02, 3), (0.63, -1.1, 0.0)]
    part.add(swept(frame, 0.14, 0.3), "body", grain="y")
    pane = [(-0.6, -1.04, 0.0), *lancet(0.6, 0.1, 0.99, 2), (0.6, -1.04, 0.0)]
    bm = bmesh.new()
    near, back = ([bm.verts.new(Vector((x, y, z))) for x, y, _ in pane] for z in (-0.04, -0.15))
    for k in range(len(pane)):
        j = (k + 1) % len(pane)
        bm.faces.new((near[k], near[j], back[j], back[k]))
    bm.faces.new(near)
    bm.faces.new(back)
    part.add(bm, "accent", grain="y")
    part.add(H.block((-0.78, -1.1, -0.15), (0.78, -0.99, 0.2)), "body", shade=lambda co, normal: 0.7 if normal.y < -0.5 else 1.0)
    part.add(swept([(0.0, -1.0, 0.0), (0.0, 0.2, 0.0)], 0.05, 0.08), "body", grain="y", fine=True)
    for hand in (-1, 1):
        branch = curve([(0.0, 0.1), (hand * 0.02, 0.45), (hand * 0.3, 0.4), (hand * 0.42, 0.62)], 4)
        part.add(swept(branch, 0.045, 0.07), "body", fine=True)
        part.add(leaf((0.0, -0.15), math.pi / 2 - hand * 0.7, 0.34, 0.12, bend=hand * 0.25), "body", fine=True)
        part.add(leaf((hand * 0.66, 0.15), math.pi / 2 - hand * 0.05, 0.42, 0.16, 0.05, hand * 0.2, 0.14), "body", fine=True)
    return part


def lantern():
    part = H.Part("gable-lantern")
    part.add(swept([(0.0, 0.6, 0.0), (0.0, 0.05, 0.0)], 0.025, 0.025), "body", grain="y")
    part.add(H.lathe([(0.02, 0.1), (0.06, 0.0), (0.17, -0.12), (0.17, -0.16)], 6, (0.0, 0.0)), "body")
    part.add(H.lathe([(0.15, -0.5), (0.15, -0.46)], 6, (0.0, 0.0)), "body")
    part.add(H.lathe([(0.02, -0.6), (0.07, -0.54), (0.05, -0.49)], 6, (0.0, 0.0)), "body", fine=True)
    for k in range(6):
        turn = math.tau * k / 6
        spot = (0.14 * math.cos(turn), 0.14 * math.sin(turn))
        part.add(swept([(spot[0], -0.47, spot[1]), (spot[0], -0.15, spot[1])], 0.02, 0.02), "body", grain="y", fine=True)
        part.add(petal((0.0, 0.0), turn, (0.12, -0.13), (0.24, -0.05), 0.09, 0.015), "body", fine=True)
    return part


PARTS = {
    "crest-bud": lambda: crest("crest-bud", "bud"),
    "crest-wave": lambda: crest("crest-wave", "wave"),
    "finial-bud": lambda: finial("finial-bud", "bud"),
    "finial-knot": lambda: finial("finial-knot", "knot"),
    "strut": strut,
    "gable-rail": rail,
    "gable-post": slim_post,
    "gable-arch": slim_arch,
    "gable-tracery-tree": lambda: tracery("gable-tracery-tree", "tree"),
    "gable-tracery-star": lambda: tracery("gable-tracery-star", "star"),
    "gable-tracery-lancet": lambda: tracery("gable-tracery-lancet", "lancet"),
    "leaf-column": leaf_column,
    "front-arch": front_arch,
    "gable-lantern": lantern,
    "look-eave": look_eave,
    "look-window": look_window,
}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the parts of Rivendell's own house look (docs/current/house-parts.md) and writes one GLB each")
    parser.add_argument("--out", required=True)
    parser.add_argument("--part", action="append", choices=sorted(PARTS))
    args = parser.parse_args(argv)
    H.write(args.out, args.part or list(PARTS), PARTS)


if __name__ == "__main__":
    main()
