import argparse
import math
import os
import random
import sys
from itertools import pairwise

import bmesh
import bpy
from mathutils import Matrix, Vector

LONG = {"x": 0, "y": 1, "z": 2}


class Part:
    def __init__(self, name, seed=1):
        self.name = name
        self.rng = random.Random("%s|%d" % (name, seed))
        self.verts, self.faces, self.slots, self.uvs, self.tones, self.fine = [], [], [], [], [], []
        self.names = []

    def slot(self, name):
        if name not in self.names:
            self.names.append(name)
        return self.names.index(name)

    def add(self, bm, surface, grain="x", tone=1.0, shade=None, move=None, fine=False):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        shift = (self.rng.uniform(0, 3), self.rng.uniform(0, 3))
        tone *= self.rng.uniform(0.87, 1.0)
        slot, along = self.slot(surface), LONG[grain]
        bm.verts.index_update()
        start = len(self.verts)
        plain = [v.co.copy() for v in bm.verts]
        placed = [move(co.copy()) if move else co.copy() for co in plain]
        self.verts += placed
        for face in bm.faces:
            normal = face.normal
            flat = max(range(3), key=lambda axis: abs(normal[axis]))
            axes = [axis for axis in range(3) if axis != flat]
            if along in axes:
                axes = [along] + [axis for axis in axes if axis != along]
            self.faces.append([start + v.index for v in face.verts])
            self.slots.append(slot)
            self.fine.append(fine)
            self.uvs.append([(plain[v.index][axes[0]] + shift[0], plain[v.index][axes[1]] + shift[1]) for v in face.verts])
            self.tones.append([min(1.0, tone * (shade(placed[v.index], normal) if shade else 1.0)) for v in face.verts])
        bm.free()

    def rewind_reflection(self, first_face):
        for rows in (self.faces, self.uvs, self.tones):
            for row in rows[first_face:]:
                row[1:] = row[:0:-1]

    def triangles(self):
        return sum(len(face) - 2 for face in self.faces)


def block(low, high, chamfer=0.0, edges="long", grain="x", taper=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    size, mid = [b - a for a, b in zip(low, high, strict=False)], [(a + b) / 2 for a, b in zip(low, high, strict=False)]
    for v in bm.verts:
        v.co = Vector([v.co[i] * size[i] + mid[i] for i in range(3)])
    if chamfer:
        along = LONG[grain]
        picked = []
        for edge in bm.edges:
            a, b = (v.co for v in edge.verts)
            axis = max(range(3), key=lambda i: abs(a[i] - b[i]))
            front = min(a.z, b.z) > mid[2]
            if edges == "all" or (edges == "long" and axis == along) or (edges == "front" and front) \
                    or (edges == "face" and front and axis == along) or (edges == "stood" and axis == 1):
                picked.append(edge)
        bmesh.ops.bevel(bm, geom=picked, offset=chamfer, segments=1, affect="EDGES", profile=0.5, clamp_overlap=True)
    if taper:
        for v in bm.verts:
            v.co = taper(v.co)
    return bm


def cut_across(bm, places):
    for x in places:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(x, 0, 0), plane_no=(1, 0, 0))


def lathe(rings, sides, centre):
    bm = bmesh.new()
    loops = []
    for radius, y in rings:
        loops.append([bm.verts.new(Vector((centre[0] + radius * math.cos(math.tau * i / sides), y,
                                           centre[1] + radius * math.sin(math.tau * i / sides)))) for i in range(sides)])
    for below, above in pairwise(loops):
        for i in range(sides):
            bm.faces.new((below[i], below[(i + 1) % sides], above[(i + 1) % sides], above[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    return bm


def peg(centre, radius, front):
    bm = lathe([(radius * 1.1, front - 0.03), (radius, front)], 6, (0.0, 0.0))
    for v in bm.verts:
        v.co = Vector((centre[0] + v.co.x, centre[1] + v.co.z, v.co.y))
    return bm


def bar(name, seed, length=2.0, high=0.18, deep=0.1):
    part = Part(name, seed)
    rng = part.rng
    rings = [-1.0, rng.uniform(-0.25, 0.25), 1.0]
    bm = bmesh.new()
    loops = []
    for i, at in enumerate(rings):
        free = 0.0 if i in (0, len(rings) - 1) else 1.0
        cut = 0.014 + 0.01 * rng.random()
        up, down, out = (free * rng.uniform(0.002, 0.009) for _ in range(3))
        h = high / 2
        outline = [(-h + down, 0.0), (h - up, 0.0), (h - up, deep - out - cut), (h - up - cut, deep - out),
                   (-h + down + cut, deep - out), (-h + down, deep - out - cut)]
        loops.append([bm.verts.new(Vector((at * length / 2, y, z - deep / 2))) for y, z in outline])
    for a, b in pairwise(loops):
        for i in range(6):
            j = (i + 1) % 6
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    part.add(bm, "body", shade=lambda co, n: 0.72 if n.y < -0.7 else 1.0 if n.z > 0.3 else 0.9)
    return part


def post():
    part = Part("post")
    rng = part.rng
    bm = bmesh.new()
    loops = []
    for y, free in ((-2.075, 0.0), (-0.55, 1.0), (0.8, 1.0), (2.075, 0.0)):
        half, cut = 0.25, 0.026
        loop = []
        for sx, sz in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
            x, z = sx * (half - free * rng.uniform(0.001, 0.008)), sz * (half - free * rng.uniform(0.001, 0.008))
            pair = [(x, z - sz * cut), (x - sx * cut, z)]
            loop += pair if sx * sz > 0 else pair[::-1]
        loops.append([bm.verts.new(Vector((x, y, z))) for x, z in loop])
    for a, b in pairwise(loops):
        for i in range(8):
            j = (i + 1) % 8
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    part.add(bm, "body", "y")
    return part


def recess(co, normal):
    deep = max(0.0, min(1.0, (co.z + 0.2) / 0.22))
    return (0.42 + 0.58 * deep) * (0.78 if normal.y < -0.7 else 1.0)


def window():
    part = Part("window")
    w, h = 0.8, 0.9
    for side in (-1, 1):
        inner = sorted((side * w, side * (w + 0.14)))
        outer = sorted((side * (w + 0.14), side * (w + 0.3)))
        part.add(block((inner[0], -h, -0.2), (inner[1], h, 0.055), 0.013, "face", "y"), "body", "y", shade=recess)
        part.add(block((outer[0], -h - 0.3, -0.27), (outer[1], h, 0.03), 0.012, "face", "y"), "body", "y", 0.95, recess)

    def camber(co):
        if co.y < h + 0.1:
            co.y += 0.028 * max(0.0, 1.0 - (co.x / 0.8) ** 2)
        return co

    lintel = block((-w - 0.3, h, -0.27), (w + 0.3, h + 0.3, 0.075), 0.02, "face")
    cut_across(lintel, (-0.45, 0.0, 0.45))
    part.add(lintel, "body", shade=recess, move=camber)
    part.add(block((-w - 0.14, -h - 0.3, -0.27), (w + 0.14, -h - 0.08, 0.022)), "body", shade=recess)
    for x in (-0.98, 0.98):
        for y in (h + 0.09, h + 0.21):
            part.add(peg((x, y), 0.017, 0.087), "body", tone=0.7, fine=True)

    def slope(co):
        if co.y > -h - 0.05:
            co.y -= 0.035 * max(0.0, (co.z + 0.12) / 0.28)
        return co

    part.add(block((-0.975, -h - 0.1, -0.2), (0.975, -h, 0.16), 0.014, "front", taper=slope), "trim",
             shade=lambda co, n: 0.6 if n.y < -0.7 else recess(co, n))
    part.add(block((-1.16, h + 0.27, -0.02), (1.16, h + 0.335, 0.125), 0.012, "front",
                   taper=lambda co: co - Vector((0, 0.02 * max(0.0, co.z / 0.12), 0)) if co.y > h + 0.3 else co), "trim",
             shade=lambda co, n: 0.6 if n.y < -0.7 else 1.0)
    for side in (-1, 1):
        near, far = side * 0.004, side * (w - 0.002)
        for a, b in ((near, side * 0.062), (side * (w - 0.07), far)):
            low, high = sorted((a, b))
            part.add(block((low, -h + 0.002, -0.185), (high, h + 0.02, -0.105), 0.01, "face", "y"), "accent", "y", 0.8)
        low, high = sorted((side * 0.06, side * (w - 0.068)))
        for y0, y1 in ((-h + 0.002, -h + 0.085), (h - 0.07, h + 0.02), (-0.02, 0.02)):
            part.add(block((low, y0, -0.18), (high, y1, -0.112), 0.008, "face"), "accent", tone=0.78, fine=True)
        x = side * 0.09
        part.add(block((x - 0.009, -0.09, -0.108), (x + 0.009, 0.07, -0.088)), "accent", "y", 0.2, fine=True)
    return part


def shutter(hinge):
    part = Part("shutter-%s" % ("left" if hinge > 0 else "right"))
    rng = part.rng
    w, h = 0.38, 0.88

    def leaning(co):
        lean = math.radians(4.0)
        reach = w - co.x * hinge
        co.z += 0.037 + reach * math.sin(lean)
        return co

    edges = [-w, -0.2, 0.005, 0.18, w]
    for a, b in pairwise(edges):
        drop = rng.uniform(0.0, 0.007)
        part.add(block((a + 0.0025, -h + drop, 0.0), (b - 0.0025, h - rng.uniform(0.0, 0.007), 0.027 - rng.uniform(0, 0.004)), 0.007, "face", "y"),
                 "body", "y", rng.uniform(0.86, 1.0), move=leaning)
    for y in (-0.6, 0.6):
        part.add(block((-w + 0.05, y - 0.055, 0.02), (w - 0.05, y + 0.055, 0.047), 0.007, "face"), "body", tone=0.92, move=leaning)
    slant = Matrix.Rotation(-hinge * math.atan2(1.09, 0.58), 4, "Z")
    part.add(block((-0.61, -0.045, 0.02), (0.61, 0.045, 0.043), 0.006, "face"), "body", tone=0.88,
             move=lambda co: leaning(slant @ co), fine=True)
    for y in (-0.6, 0.6):
        tip, root = -hinge * 0.24, hinge * (w + 0.012)

        def strap(co, tip=tip, root=root, y=y):
            t = abs(co.x - tip) / abs(root - tip)
            co.y = y + (co.y - y) * (0.45 + 0.55 * t)
            return leaning(co)

        low, high = sorted((tip, root))
        part.add(block((low, y - 0.024, 0.045), (high, y + 0.024, 0.053)), "body", tone=0.17, move=strap, fine=True)
    return part


def door_frame():
    part = Part("door-frame")
    w, h = 1.0, 1.5
    dark = lambda co, n: (0.5 + 0.5 * max(0.0, min(1.0, (co.z + 0.28) / 0.3))) * (0.75 if n.y < -0.7 else 1.0)
    for side in (-1, 1):
        inner = sorted((side * w, side * (w + 0.22)))
        outer = sorted((side * (w + 0.22), side * (w + 0.3)))
        part.add(block((inner[0], -h, -0.3), (inner[1], h, 0.1), 0.022, "face", "y"), "body", "y", shade=dark)
        part.add(block((outer[0], -h, -0.28), (outer[1], h, 0.035), 0.01, "face", "y"), "body", "y", 0.92, dark)

    def camber(co):
        if co.y < h + 0.12:
            co.y += 0.03 * max(0.0, 1.0 - (co.x / w) ** 2)
        else:
            co.y += 0.02 * max(0.0, 1.0 - (co.x / (w + 0.3)) ** 2)
        return co

    lintel = block((-w - 0.3, h, -0.3), (w + 0.3, h + 0.3, 0.13), 0.026, "face")
    cut_across(lintel, (-0.45, 0.0, 0.45))
    part.add(lintel, "body", shade=dark, move=camber)
    for x in (-w - 0.11, w + 0.11):
        for y in (h + 0.08, h + 0.2):
            part.add(peg((x, y), 0.02, 0.142), "body", tone=0.7, fine=True)
        part.add(block((x - 0.17, -h, -0.3), (x + 0.17, -h + 0.2, 0.15), 0.02, "front"), "trim", tone=0.9)

    def worn(co):
        if co.y > -h + 0.03:
            co.y -= 0.026 * max(0.0, 1.0 - (co.x / 0.75) ** 2)
        return co

    sole = block((-w + 0.05, -h, -0.3), (w - 0.05, -h + 0.05, 0.24), 0.02, "front")
    cut_across(sole, (-0.35, 0.35))
    part.add(sole, "trim", move=worn)
    return part


def round_hole(a, b, low, high, hole):
    if not hole:
        return [(a, b, low, high)]
    left, right, under, over = hole
    if b <= left or a >= right:
        return [(a, b, low, high)]
    sides = [(a, left, under, over)] if a < left else []
    sides += [(right, b, under, over)] if b > right else []
    return [(a, b, low, under), (a, b, over, high), *sides]


def window_in(part, hole):
    left, right, under, over = hole
    for front, back in ((0.028, 0.046), (-0.046, -0.028)):
        for low, high in (((left - 0.03, under - 0.03), (right + 0.03, under)), ((left - 0.03, over), (right + 0.03, over + 0.03)),
                          ((left - 0.03, under), (left, over)), ((right, under), (right + 0.03, over))):
            part.add(block((*low, front), (*high, back), 0.004, "face"), "body", tone=0.7)
    part.add(block((left, under, -0.006), (right, over, 0.006)), "accent")
    x = (left + right) / 2
    part.add(block((x - 0.006, under, -0.02), (x + 0.006, over, 0.02)), "body", "y", 0.2)


BEHIND_THE_BOARDS = 0.7


def door_leaf(hinge, w=0.6, h=1.3, boards=5, name="door-leaf", hole=None):
    part = Part("%s-%s" % (name, "left" if hinge < 0 else "right"))
    rng = part.rng
    step = 2 * w / boards
    cuts = [-w] + [-w + step * i + rng.uniform(-0.16, 0.16) * step for i in range(1, boards)] + [w]
    for i, (a, b) in enumerate(pairwise(cuts)):
        short = rng.uniform(0, 0.008) * (i > 0)
        front, tone = 0.03 - rng.uniform(0, 0.005), rng.uniform(0.84, 1.0)
        for left, right, low, high in round_hole(a + 0.002, b - 0.002, -h + short, h - short / 2, hole):
            part.add(block((left, low, -0.03), (right, high, front), min(0.01, (right - left) / 3), "long", "y"), "body", "y", tone)
    if hole:
        window_in(part, hole)
    ledge = h - 0.35
    for y in (-ledge, 0.0, ledge):
        part.add(block((-w + 0.04, y - 0.075, -0.062), (w - 0.04, y + 0.075, -0.028), 0.0), "body", tone=0.85)
    for foot in (-ledge, 0.0):
        rise, run = ledge - 0.15, 2 * w - 0.3
        turn = Matrix.Rotation(-hinge * math.atan2(rise, run), 4, "Z")
        half = math.hypot(rise, run) / 2
        part.add(block((-half, -0.055, -0.058), (half, 0.055, -0.028)), "body", tone=0.82, fine=True,
                 move=lambda co, foot=foot, turn=turn: turn @ co + Vector((0, foot + ledge / 2, 0)))
    for y in (-ledge + 0.05, ledge - 0.05):
        root, tip = hinge * (w + 0.004), -hinge * w * 0.66

        def strap(co, root=root, tip=tip, y=y):
            t = abs(co.x - tip) / abs(root - tip)
            co.y = y + (co.y - y) * (0.4 + 0.6 * t)
            return co

        low, high = sorted((root, tip))
        part.add(block((low, y - 0.042, 0.026), (high, y + 0.042, 0.04), 0.004, "face"), "body", tone=0.2, move=strap, fine=True)
        for t in (0.12, 0.42, 0.72):
            part.add(peg((root + (tip - root) * t, y), 0.013, 0.05), "body", tone=0.16, fine=True)
    at = -hinge * (w - 0.16)
    part.add(block((at - 0.035, -0.12, 0.026), (at + 0.035, 0.12, 0.037)), "body", "y", 0.2, fine=True)
    ring = bmesh.new()
    turns, sides = 10, 4
    grid = [[ring.verts.new(Vector((at + (0.062 + 0.009 * math.cos(math.tau * j / sides)) * math.sin(math.tau * i / turns),
                                    -0.06 + (0.062 + 0.009 * math.cos(math.tau * j / sides)) * math.cos(math.tau * i / turns),
                                    0.05 + 0.009 * math.sin(math.tau * j / sides)))) for j in range(sides)] for i in range(turns)]
    for i in range(turns):
        for j in range(sides):
            ring.faces.new((grid[i][j], grid[(i + 1) % turns][j], grid[(i + 1) % turns][(j + 1) % sides], grid[i][(j + 1) % sides]))
    part.add(ring, "body", tone=0.2, fine=True)
    for left, right in ((-w, hole[0]), (hole[1], w)) if hole else ((-w, w),):
        part.add(block((left + 0.004, -h + 0.012, -0.012), (right - 0.004, h - 0.008, 0.012)), "body", "y", BEHIND_THE_BOARDS)
    return part


def door_leaf_ruined(hinge, w=0.6, h=1.3, boards=5, name="door-leaf-ruined"):
    part = Part("%s-%s" % (name, "left" if hinge < 0 else "right"))
    rng = part.rng
    step = 2 * w / boards
    cuts = [-w] + [-w + step * i + rng.uniform(-0.16, 0.16) * step for i in range(1, boards)] + [w]
    gone, snapped = 1, 3
    for i, (a, b) in enumerate(pairwise(cuts)):
        if i == gone:
            continue
        top = h - (rng.uniform(1.1, 1.5) if i == snapped else (0.3 if i == 0 else 0.0))
        low = -h + (0.12 if i == 2 else 0.0)
        part.add(block((a + 0.002, low, -0.03), (b - 0.002, top, 0.03 - rng.uniform(0, 0.005)), 0.01, "long", "y"), "body", "y", rng.uniform(0.7, 0.95))
    ledge = h - 0.35
    for y, span in ((-ledge, 1.0), (0.0, 1.0)):
        lo, hi = -w + 0.04, w - 0.04
        cut = (hi - lo) * (1.0 - span)
        lo, hi = (lo + cut, hi) if hinge < 0 else (lo, hi - cut)
        part.add(block((lo, y - 0.075, -0.062), (hi, y + 0.075, -0.028), 0.0), "body", tone=0.8)
    rise, run = ledge - 0.15, 2 * w - 0.3
    turn = Matrix.Rotation(-hinge * math.atan2(rise, run), 4, "Z")
    half = math.hypot(rise, run) / 2
    part.add(block((-half, -0.055, -0.058), (half, 0.055, -0.028)), "body", tone=0.78, fine=True,
             move=lambda co: turn @ co + Vector((0, -ledge + ledge / 2, 0)))
    root, tip = hinge * (w + 0.004), -hinge * w * 0.5
    low, high = sorted((root, tip))
    for y in (-ledge + 0.05, ledge - 0.05):
        part.add(block((low, y - 0.042, 0.026), (high, y + 0.042, 0.04), 0.004, "face"), "body", tone=0.2, fine=True)
    at = -hinge * (w - 0.18)
    for side in (1, -1):
        front = 0.026 if side > 0 else -0.026
        plate = block((at - 0.05, -0.17, min(front, front + side * 0.026)), (at + 0.05, 0.17, max(front, front + side * 0.026)))
        part.add(plate, "accent", "y", 1.0, fine=True)
        ring = bmesh.new()
        turns, sides, reach, thick = 12, 5, 0.092, 0.014
        grid = [[ring.verts.new(Vector((at + (reach + thick * math.cos(math.tau * j / sides)) * math.sin(math.tau * i / turns),
                                        -0.08 + (reach + thick * math.cos(math.tau * j / sides)) * math.cos(math.tau * i / turns),
                                        side * (0.072 + thick * math.sin(math.tau * j / sides))))) for j in range(sides)] for i in range(turns)]
        for i in range(turns):
            for j in range(sides):
                ring.faces.new((grid[i][j], grid[(i + 1) % turns][j], grid[(i + 1) % turns][(j + 1) % sides], grid[i][(j + 1) % sides]))
        part.add(ring, "accent", tone=1.0, fine=True)
    for v in part.verts:
        free = max(0.0, (-hinge * v.x + w) / (2 * w))
        v.z += 0.012 * free
    return part


def stones(part, y0, y1, half, turn, proud, surface="body"):
    x, z = half
    lap = 0.34 if turn else 0.52
    rects = [((-x, lap * z * 0.6), (x * lap, z)), ((x * lap, -lap * z * 0.4), (x, z)), ((-x * lap, -z), (x, -lap * z * 0.4)),
             ((-x, -z), (-x * lap, lap * z * 0.6))]
    for (ax, az), (bx, bz) in rects:
        out = part.rng.uniform(0.0, proud)
        low, high = [ax, y0 + 0.006, az], [bx, y1 - 0.006, bz]
        for i, limit in ((0, x), (2, z)):
            if abs(low[i] + limit) < 1e-6:
                low[i] -= out
            if abs(high[i] - limit) < 1e-6:
                high[i] += out
        part.add(block(low, high, 0.02, "stood"), surface, tone=part.rng.uniform(0.8, 1.0))


def chimney_course():
    part = Part("chimney-course")
    part.add(block((-0.57, -1.0, -0.445), (0.57, 1.0, 0.445)), "body", tone=0.5)
    heights = [-1.0, -0.62, -0.18, 0.2, 0.63, 1.0]
    for i, (a, b) in enumerate(pairwise(heights)):
        stones(part, a, b, (0.585, 0.46), i % 2, 0.02)
    return part


def chimney_head():
    part = Part("chimney-head")
    part.add(block((-0.57, -0.42, -0.445), (0.57, 0.1, 0.445)), "body", tone=0.5)
    stones(part, -0.42, -0.1, (0.585, 0.46), 0, 0.018)
    part.add(block((-0.66, -0.1, -0.535), (0.66, 0.02, 0.535), 0.018, "all"), "body", tone=0.95)
    part.add(block((-0.735, 0.02, -0.61), (0.735, 0.17, 0.61), 0.024, "all"), "body")

    def weather(co):
        if co.y > 0.25:
            co.x, co.z = co.x * 0.78, co.z * 0.72
        return co

    part.add(block((-0.62, 0.165, -0.5), (0.62, 0.29, 0.5), taper=weather), "body", tone=0.85)
    for x, tall in ((-0.27, 0.0), (0.28, -0.05)):
        rings = [(0.15, 0.2), (0.135, 0.52 + tall), (0.165, 0.55 + tall), (0.165, 0.62 + tall), (0.125, 0.64 + tall), (0.115, 0.42)]
        part.add(lathe(rings, 10, (x, 0.0)), "accent", "y", shade=lambda co, n: 0.25 if n.y > 0.5 and co.y < 0.5 else 1.0)
    return part


def chimney_base():
    part = Part("chimney-base")
    part.add(block((-0.72, -1.4, -0.6), (0.72, 0.1, 0.6)), "body", tone=0.55)
    for i, (a, b) in enumerate(((-0.75, -0.32), (-0.32, 0.12))):
        stones(part, a, b, (0.75, 0.625), i % 2, 0.02)

    def shoulder(co):
        if co.y > 0.3:
            co.x, co.z = co.x * 0.8, co.z * 0.76
        return co

    part.add(block((-0.77, 0.11, -0.645), (0.77, 0.5, 0.645), 0.02, "stood", taper=shoulder), "body", tone=0.95)
    return part


def forged(points, wide, thick):
    bm = bmesh.new()
    loops = []
    for i, at in enumerate(points):
        ahead = Vector(points[min(i + 1, len(points) - 1)]) - Vector(points[max(i - 1, 0)])
        up = Vector((-ahead.y, ahead.x)).normalized() * thick / 2
        loops.append([bm.verts.new(Vector((x, at[1] + hand * up.y, at[0] + hand * up.x)))
                      for x, hand in ((-wide / 2, -1), (wide / 2, -1), (wide / 2, 1), (-wide / 2, 1))])
    for a, b in pairwise(loops):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    return bm


def curl(centre, radius, start, turns, steps, tight=0.25):
    out = []
    for i in range(steps + 1):
        share = i / steps
        angle = start + math.tau * turns * share
        r = radius * (1.0 - (1.0 - tight) * share)
        out.append((centre[0] + r * math.cos(angle), centre[1] + r * math.sin(angle)))
    return out


def inn_sign():
    part = Part("inn-sign")
    swing = Matrix.Rotation(math.radians(52.0), 4, "Y")
    out = lambda co: swing @ co
    iron = 0.75
    part.add(block((-0.05, -0.62, 0.0), (0.05, 0.12, 0.018), 0.006, "front", "y"), "body", "y", iron)
    for y in (-0.55, -0.12, 0.06):
        part.add(peg((0.0, y), 0.016, 0.03), "body", tone=0.6, fine=True)
    part.add(forged([(0.0, 0.0), (0.5, 0.012), (1.0, 0.012), (1.46, 0.0), (1.54, 0.03), (1.57, 0.09), (1.53, 0.14), (1.47, 0.12)], 0.034, 0.03), "body", tone=iron, move=out)
    part.add(forged([(0.01, -0.54), (0.2, -0.5), (0.42, -0.36), (0.58, -0.16), (0.68, -0.005)], 0.026, 0.024), "body", tone=iron, move=out)
    part.add(forged(curl((0.17, -0.17), 0.14, -2.4, 1.35, 13), 0.018, 0.016), "body", tone=iron, move=out, fine=True)
    part.add(forged(curl((0.86, 0.1), 0.088, -1.57, 1.2, 11), 0.016, 0.014), "body", tone=iron, move=out, fine=True)
    near, far, top, low = 0.42, 1.38, -0.16, -1.42
    for z in (near + 0.16, far - 0.16):
        part.add(forged([(z, 0.0), (z + 0.02, -0.05), (z, -0.09), (z - 0.02, -0.05), (z, 0.0)][:4], 0.012, 0.012), "body", tone=iron, move=out, fine=True)
        part.add(block((-0.034, top - 0.09, z - 0.02), (0.034, top + 0.075, z + 0.02), 0.0), "body", "y", iron, move=out)
    for z0, z1 in ((near, near + 0.075), (far - 0.075, far)):
        part.add(block((-0.045, low, z0), (0.045, top, z1), 0.012, "all", "y"), "trim", "y", move=out)
    for y0, y1 in ((low, low + 0.075), (top - 0.075, top)):
        part.add(block((-0.041, y0, near + 0.07), (0.041, y1, far - 0.07), 0.0, "all", "z"), "trim", "z", move=out)
    part.add(block((-0.06, top - 0.004, near - 0.03), (0.06, top + 0.03, far + 0.03), 0.01, "all", "z"), "trim", "z", 0.85, move=out)
    first = len(part.faces)
    part.add(block((-0.022, low + 0.07, near + 0.07), (0.022, top - 0.07, far - 0.07)), "accent", "y", move=out)
    for at in range(first, len(part.faces)):
        face = [swing.inverted() @ part.verts[i] for i in part.faces[at]]
        hand = 0 if max(v.x for v in face) - min(v.x for v in face) > 0.01 else 1 if face[0].x > 0 else -1
        across = [(v.z - near - 0.07) / (far - near - 0.14) for v in face]
        part.uvs[at] = [((1.0 - u if hand > 0 else u) * 0.98 + 0.01 if hand else 0.02, ((v.y - low - 0.07) / (top - low - 0.14)) * 0.98 + 0.01) for u, v in zip(across, face, strict=False)]
        part.tones[at] = [1.0] * len(face)
    x = -0.62
    part.add(forged([(0.0, 0.02), (0.18, 0.05), (0.3, 0.03), (0.32, -0.02)], 0.022, 0.02), "body", tone=iron, move=lambda co: co + Vector((x, 0, 0)))
    part.add(block((x - 0.03, -0.1, 0.0), (x + 0.03, 0.1, 0.014)), "body", "y", iron)
    for dx in (-0.065, 0.065):
        for dz in (-0.065, 0.065):
            part.add(block((x + dx - 0.008, -0.36, 0.32 + dz - 0.008), (x + dx + 0.008, -0.1, 0.32 + dz + 0.008)), "body", "y", iron)
    part.add(lathe([(0.115, -0.39), (0.115, -0.36)], 8, (x, 0.32)), "body", tone=iron)
    part.add(lathe([(0.13, -0.11), (0.03, -0.02), (0.02, 0.0)], 8, (x, 0.32)), "body", tone=iron)
    return part


PARTS = {
    "beam-a": lambda: bar("beam-a", 1),
    "beam-b": lambda: bar("beam-b", 2),
    "beam-c": lambda: bar("beam-c", 3),
    "post": post,
    "window": window,
    "shutter-left": lambda: shutter(1),
    "shutter-right": lambda: shutter(-1),
    "door-frame": door_frame,
    "door-leaf-left": lambda: door_leaf(-1),
    "door-leaf-right": lambda: door_leaf(1),
    "door-leaf-peephole-left": lambda: door_leaf(-1, hole=(-0.08, 0.08, 0.62, 0.8)),
    "door-leaf-ruined-left": lambda: door_leaf_ruined(-1),
    "door-leaf-ruined-right": lambda: door_leaf_ruined(1),
    "door-leaf-wide-left": lambda: door_leaf(-1, 1.3, 1.6, 9, "door-leaf-wide"),
    "door-leaf-wide-right": lambda: door_leaf(1, 1.3, 1.6, 9, "door-leaf-wide"),
    "chimney-base": chimney_base,
    "chimney-course": chimney_course,
    "chimney-head": chimney_head,
    "inn-sign": inn_sign,
}


def object_of(part):
    mesh = bpy.data.meshes.new(part.name)
    mesh.from_pydata([(v.x, -v.z, v.y) for v in part.verts], [], part.faces)
    for name in part.names:
        mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
    layer = mesh.uv_layers.new(name="UVMap")
    colour = mesh.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for face, slot, uvs, tones, fine in zip(mesh.polygons, part.slots, part.uvs, part.tones, part.fine, strict=False):
        face.material_index = slot
        for loop, uv, tone in zip(face.loop_indices, uvs, tones, strict=False):
            layer.data[loop].uv = uv
            colour.data[loop].color = (tone, tone, tone, 0.0 if fine else 1.0)
    mesh.validate(verbose=False)
    thing = bpy.data.objects.new(part.name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    bpy.context.view_layer.objects.active = thing
    thing.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50.0))
    weighted = thing.modifiers.new("weighted", "WEIGHTED_NORMAL")
    weighted.keep_sharp = True
    weighted.weight = 100
    triangulate = thing.modifiers.new("triangles", "TRIANGULATE")
    triangulate.keep_custom_normals = True
    return thing


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the house kit's authored parts (docs/current/house-parts.md) and writes one GLB each")
    parser.add_argument("--out", required=True)
    parser.add_argument("--part", action="append", choices=sorted(PARTS))
    args = parser.parse_args(argv)
    write(args.out, args.part or list(PARTS), PARTS)


def write(folder, names, parts):
    os.makedirs(folder, exist_ok=True)
    for name in names:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        part = parts[name]()
        object_of(part)
        path = os.path.join(folder, name + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True, export_materials="EXPORT",
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_animations=False)
        print("house_parts: %s %d triangles" % (name, part.triangles()))


if __name__ == "__main__":
    main()
