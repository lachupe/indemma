import argparse
import math
import os
import sys
from itertools import pairwise

import bmesh
from mathutils import Vector

sys.path[:0] = [os.path.dirname(os.path.abspath(__file__)), os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")]
import house_parts as H  # noqa: E402

from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
OUT, UP = 0.58, 0.25
COVE = [(0.36, 0.1), (0.385, 0.16), (0.45, 0.205), (0.57, 0.24), (0.76, 0.265), (1.0, 0.28), (1.15, 0.285)]
EAVE = [(-0.2, 0.0), (0.3, 0.0), (0.345, 0.025), (0.345, 0.07)] + COVE + [(1.16, 0.25), (1.23, 0.235), (1.3, 0.265), (1.352, 0.335), (1.36, 0.405),
        (1.325, 0.46), (1.26, 0.475), (1.225, 0.36), (-0.2, 0.4)]


def under(co, normal):
    return 0.7 if normal.y < -0.5 else 1.0


def swept(loops):
    bm = bmesh.new()
    rings = [[bm.verts.new(Vector(p)) for p in loop] for loop in loops]
    count = len(loops[0])
    for a, b in pairwise(rings):
        for i in range(count):
            j = (i + 1) % count
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5)
    return bm


def along(profile, x0, x1):
    return swept([[(x, y, z) for z, y in profile] for x in (x0, x1)])


def seated(profile):
    return [(zo - OUT, y - UP) for zo, y in profile]


def rib(wide):
    low = [(zo + 0.012, y - 0.05) for zo, y in COVE]
    return [(zo, y + 0.004) for zo, y in COVE] + low[::-1], wide / 2


def eave_run():
    part = H.Part("eave-run")
    part.add(along(seated(EAVE), -1.0, 1.0), "body", shade=under)
    profile, half = rib(0.07)
    for x in (-0.75, -0.25, 0.25, 0.75):
        part.add(along(seated(profile), x - half, x + half), "body", tone=0.95, shade=under, fine=abs(x) < 0.5)
    return part


def eave_corner():
    part = H.Part("eave-corner")
    seat = OUT
    first = [(-0.2 - seat, y - UP, zo - seat) for zo, y in EAVE]
    mitre = [(zo - seat, y - UP, zo - seat) for zo, y in EAVE]
    last = [(zo - seat, y - UP, -0.2 - seat) for zo, y in EAVE]
    part.add(swept([first, mitre, last]), "body", shade=under)
    profile, half = rib(0.09)
    turn = lambda co: Vector(((co.z + co.x) * math.sqrt(0.5), co.y, (co.z - co.x) * math.sqrt(0.5)))
    long = [((zo - seat) * math.sqrt(2.0), y - UP) for zo, y in profile]
    part.add(along(long, -half, half), "body", tone=0.95, shade=under, move=turn, fine=True)
    tip = 1.3 - seat
    part.add(H.lathe([(0.06, 0.2), (0.075, 0.25), (0.03, 0.29), (0.055, 0.36), (0.045, 0.43), (0.008, 0.56)], 6, (tip, tip)), "body", fine=True)
    return part


def leaf(x, foot, high, wide, deep):
    outline = [(-0.32, 0.0), (0.32, 0.0), (0.5, 0.34), (0.3, 0.68), (0.0, 1.0), (-0.3, 0.68), (-0.5, 0.34)]
    return swept([[(x + u * wide, foot + v * high, z) for u, v in outline] for z in (-deep / 2, deep / 2)])


def ridge_run():
    part = H.Part("ridge-run")
    half = [(0.2, -0.15), (0.2, -0.105), (0.13, -0.05), (0.095, 0.01), (0.06, 0.035), (0.032, 0.045), (0.028, 0.1), (0.0, 0.112)]
    part.add(along(half + [(-z, y) for z, y in half[-2::-1]], -1.0, 1.0), "body", shade=lambda co, n: 0.8 if co.y < -0.08 else 1.0)
    for x in (-0.5, 0.5):
        part.add(leaf(x, 0.085, 0.16, 0.15, 0.035), "body", fine=True)
    return part


def hip_run():
    part = H.Part("hip-run")
    half = [(0.2, -0.11), (0.2, -0.07), (0.13, -0.01), (0.075, 0.06), (0.03, 0.1), (0.0, 0.11)]
    part.add(along(half + [(-z, y) for z, y in half[-2::-1]], -1.0, 1.0), "body", shade=lambda co, n: 0.8 if co.y < -0.05 else 1.0)
    return part


def valley_run():
    part = H.Part("valley-run")
    half = [(0.0, -0.005), (0.05, 0.0), (0.235, 0.05), (0.28, 0.07), (0.28, -0.07)]
    part.add(along(half + [(-z, y) for z, y in half[:0:-1]], -1.0, 1.0), "body", shade=lambda co, n: 0.62 if abs(co.z) < 0.1 else 0.9)
    return part


def verge_run():
    part = H.Part("verge-run")
    low = []
    half = 0.7
    for arch in range(3):
        for step in range(6):
            v = step / 6
            low.append((-half + (arch + v) * 2 * half / 3, -0.25 + 0.13 * (1.0 - abs(2.0 * v - 1.0) ** 1.5)))
    outline = low + [(half, -0.25), (half, 0.18), (-half, 0.18)]
    part.add(swept([[(x, y, z) for x, y in outline] for z in (-0.04, 0.04)]), "body", shade=lambda co, n: 0.85 if co.y < -0.1 else 1.0)
    cap = [(-0.08, 0.16), (0.055, 0.16), (0.08, 0.185), (0.08, 0.22), (0.05, 0.25), (-0.08, 0.25)]
    part.add(along(cap, -half, half), "body")
    bead = [(0.035, 0.0), (0.062, 0.012), (0.062, 0.038), (0.035, 0.05)]
    part.add(along(bead, -half, half), "body")
    return part


def verge_foot(hand):
    part = H.Part("verge-foot-%s" % ("left" if hand < 0 else "right"))
    low = [(-0.65, -0.25), (-0.56, -0.15), (-0.45, -0.12), (-0.34, -0.14), (-0.25, -0.18), (-0.12, -0.09), (0.05, -0.02), (0.25, 0.02), (0.45, 0.03), (0.6, 0.06),
           (0.72, 0.13), (0.79, 0.235), (0.8, 0.33), (0.75, 0.36), (0.71, 0.29), (0.64, 0.22), (0.55, 0.18)]
    outline = [(hand * x, y) for x, y in low + [(-0.65, 0.18)]]
    part.add(swept([[(x, y, z) for x, y in outline] for z in (-0.04, 0.04)]), "body", shade=lambda co, n: 0.85 if co.y < -0.1 else 1.0)
    cap = [(-0.08, 0.16), (0.055, 0.16), (0.08, 0.185), (0.08, 0.22), (0.05, 0.25), (-0.08, 0.25)]
    part.add(along(cap, *sorted((-0.65 * hand, 0.6 * hand))), "body")
    bead = [(0.035, 0.05), (0.06, 0.062), (0.06, 0.085), (0.035, 0.095)]
    part.add(along(bead, *sorted((-0.65 * hand, 0.5 * hand))), "body")
    return part


def spire():
    part = H.Part("spire")
    rings = [(0.17, -0.85), (0.21, -0.78), (0.21, -0.7), (0.11, -0.62), (0.085, -0.48), (0.15, -0.36), (0.165, -0.27), (0.1, -0.15), (0.06, 0.0), (0.045, 0.35), (0.01, 0.85)]
    part.add(H.lathe(rings, 8, (0.0, 0.0)), "body", "y", shade=lambda co, n: 0.75 if n.y < -0.4 else 1.0)
    return part


def ogive(half, spring, top, steps=5):
    out = []
    radius = (half * half + (top - spring) ** 2) / (2.0 * half)
    end = math.atan2(top - spring, radius - half)
    for i in range(steps + 1):
        angle = end * i / steps
        out.append((half - radius + radius * math.cos(angle), spring + radius * math.sin(angle)))
    return [(half, None)] + out


def gable_light():
    part = H.Part("gable-light")

    def shape(half, foot, spring, top):
        right = [(half, foot)] + ogive(half, spring, top)[1:]
        return right + [(-x, y) for x, y in right[-2::-1]]

    def ring(outer, inner, z0, z1, surface, tone=1.0, fine=False):
        for i in range(len(outer)):
            j = (i + 1) % len(outer)
            bm = bmesh.new()
            quad = [outer[i], outer[j], inner[j], inner[i]]
            near = [bm.verts.new(Vector((x, y, z1))) for x, y in quad]
            back = [bm.verts.new(Vector((x, y, z0))) for x, y in quad]
            bm.faces.new(near)
            bm.faces.new(back)
            for k in range(4):
                bm.faces.new((near[k], near[(k + 1) % 4], back[(k + 1) % 4], back[k]))
            part.add(bm, surface, "y", tone, fine=fine)

    ring(shape(0.7, -1.1, 0.2, 1.1), shape(0.56, -0.96, 0.2, 0.93), -0.15, 0.15, "body")
    ring(shape(0.565, -0.965, 0.2, 0.935), shape(0.49, -0.89, 0.2, 0.85), -0.12, 0.07, "body", 0.8, True)
    pane = shape(0.5, -0.9, 0.2, 0.86)
    part.add(swept([[(x, y, z) for x, y in pane] for z in (-0.15, -0.04)]), "accent", "y")
    part.add(H.block((-0.028, -0.9, -0.05), (0.028, 0.35, 0.03)), "body", "y", fine=True)
    for side in (-1, 1):
        line = [(0.0, 0.3), (side * 0.12, 0.45), (side * 0.27, 0.56), (side * 0.36, 0.6)]
        for (x0, y0), (x1, y1) in pairwise(line):
            dx, dy = x1 - x0, y1 - y0
            n = Vector((-dy, dx)).normalized() * 0.024
            quad = [(x0 + n.x, y0 + n.y), (x1 + n.x, y1 + n.y), (x1 - n.x, y1 - n.y), (x0 - n.x, y0 - n.y)]
            part.add(swept([[(x, y, z) for x, y in quad] for z in (-0.05, 0.03)]), "body", "y", fine=True)
    part.add(H.block((-0.78, -1.1, -0.15), (0.78, -0.99, 0.2), 0.02, "front"), "body", shade=under)
    return part


PARTS = {"eave-run": eave_run, "eave-corner": eave_corner, "ridge-run": ridge_run, "hip-run": hip_run, "valley-run": valley_run, "verge-run": verge_run,
         "verge-foot-left": lambda: verge_foot(-1), "verge-foot-right": lambda: verge_foot(1),
         "spire": spire, "gable-light": gable_light}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the elven roof's parts (docs/current/house-parts.md) and writes one GLB each")
    parser.add_argument("--out", required=True)
    parser.add_argument("--part", action="append", choices=sorted(PARTS))
    args = parser.parse_args(argv)
    H.write(args.out, args.part or list(PARTS), PARTS)


if __name__ == "__main__":
    main()
