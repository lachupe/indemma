import argparse
import math
import os
import sys
from itertools import pairwise

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from house_parts import Part, block  # noqa: E402

FINE, MIDDLE, CORE = 0.0, 0.7, 1.0
PITCH = 48.0
THICK = 0.3
NARROW, WIDE = 4.4, 5.8
EAVE = 0.45
STRAW = ((1.0, 0.96, 0.88), (0.86, 0.82, 0.75), (0.74, 0.71, 0.66), (0.95, 0.88, 0.76))
SOOT = (0.55, 0.52, 0.48)
MOSS = (0.6, 0.68, 0.45)
STONES = ((1.0, 0.97, 0.9), (0.86, 0.85, 0.82), (0.95, 0.86, 0.74), (0.78, 0.76, 0.72))
OUT = Vector((0.0, 0.0, 1.0))


class Home(Part):
    def solid(self, points, faces, surface="body", level=MIDDLE, tones=None, uvs=None, tint=(1.0, 1.0, 1.0)):
        start, slot = len(self.verts), self.slot(surface)
        points = [Vector(p) for p in points]
        middle = sum(points, Vector()) / len(points)
        self.verts += points
        volume = 0.0
        for face in faces:
            a = points[face[0]] - middle
            for b, c in pairwise(face[1:]):
                volume += a.dot((points[b] - middle).cross(points[c] - middle))
        for face in faces:
            face = list(face) if volume > 0 else list(reversed(face))
            self.faces.append([start + i for i in face])
            self.slots.append(slot)
            self.fine.append(level)
            self.uvs.append([uvs[i] for i in face] if uvs else self.flat([points[i] for i in face]))
            self.tones.append([tuple(min(1.0, (tones[i] if tones else 1.0) * t) for t in tint) for i in face])

    @staticmethod
    def flat(corners):
        normal = (corners[1] - corners[0]).cross(corners[2] - corners[0])
        flat = max(range(3), key=lambda axis: abs(normal[axis]))
        across, down = [axis for axis in range(3) if axis != flat]
        return [(p[across], p[down]) for p in corners]

    def bar(self, low, high, surface="body", grain="x", level=MIDDLE, tint=(1.0, 1.0, 1.0), tone=1.0, move=None, chamfer=0.0, edges="long", rough=0.0, shade=None):
        bm = block(low, high, chamfer, edges, grain)
        bm.verts.index_update()
        shift = Vector((self.rng.uniform(0, 3), self.rng.uniform(0, 3), 0.0))
        along = "xyz".index(grain)
        tone *= self.rng.uniform(0.84, 1.0)
        plain = [v.co.copy() for v in bm.verts]
        placed = [co + Vector([self.rng.uniform(-rough, rough) for _ in range(3)]) for co in plain]
        placed = [move(co) if move else co for co in placed]
        start, slot = len(self.verts), self.slot(surface)
        self.verts += placed
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for face in bm.faces:
            flat = max(range(3), key=lambda axis: abs(face.normal[axis]))
            axes = sorted((axis for axis in range(3) if axis != flat), key=lambda axis: axis != along)
            self.faces.append([start + v.index for v in face.verts])
            self.slots.append(slot)
            self.fine.append(level)
            self.uvs.append([(plain[v.index][axes[0]] + shift.x, plain[v.index][axes[1]] + shift.y) for v in face.verts])
            self.tones.append([tuple(min(1.0, tone * t * (shade(plain[v.index]) if shade else 1.0)) for t in tint) for v in face.verts])
        bm.free()


class Slope:
    def __init__(self, top, down, out, long, span):
        self.top, self.down, self.out, self.long, self.span = Vector(top), Vector(down).normalized(), Vector(out).normalized(), long, span
        self.across = self.down.cross(self.out)

    def at(self, s, x, lift):
        return self.top + self.down * s + self.across * x + self.out * lift


def ribbon(part, slope, head, foot, rough=0.12, width=0.21, lift=0.055, level=MIDDLE, thick=0.09, bright=1.0, wave=0.07):
    low, high = slope.span(foot)
    if high - low < 0.25:
        return
    rng = part.rng
    count = max(1, round((high - low) / width))
    marks = [low + (high - low) * i / count for i in range(count + 1)]
    marks = [m + (rng.uniform(-0.3, 0.3) * width if 0 < i < count else rng.uniform(0.0, 0.07) * (1 if i else -1)) for i, m in enumerate(marks)]
    points, tones, uvs = [], [], []
    drift = rng.uniform(0, 3)
    for i, x in enumerate(marks):
        proud = lift * (rng.uniform(1.0, 1.7) if i % 2 else rng.uniform(0.6, 1.0)) * (0.3 if i in (0, count) else 1.0)
        drop = foot + wave * math.sin(math.pi * x + foot * 5) + rng.uniform(-0.8, 0.8) * rough + (0.4 if i % 2 else -0.4) * rough
        ends = slope.span(head)
        x0 = min(max(x, ends[0]), ends[1])
        tone = rng.uniform(0.62, 1.0) * bright
        for s, over, height, shade in ((head, x0, -0.03, 0.62), (drop, x, proud, 1.0), (drop - 0.03, x, proud - thick, 0.42)):
            points.append(slope.at(s, over, height))
            tones.append(tone * shade)
            uvs.append((s + drift, over + height))
    faces = []
    for i in range(count):
        a, b = i * 3, i * 3 + 3
        faces += [(a, b, b + 1, a + 1), (a + 1, b + 1, b + 2, a + 2), (a + 2, b + 2, b, a)]
    faces += [(0, 1, 2), tuple(reversed(range(count * 3, count * 3 + 3)))]
    part.solid(points, faces, "body", level, tones, uvs, rng.choice(STRAW))


def wisps(part, slope, count, places, lift=0.12):
    rng = part.rng
    for turn in range(count):
        s = rng.choice(places) + rng.uniform(-0.12, 0.16)
        low, high = slope.span(s)
        if high - low < 0.4:
            continue
        x, wide, sag = rng.uniform(low + 0.12, high - 0.12), rng.uniform(0.05, 0.13), rng.uniform(-0.09, 0.09)
        reach = rng.uniform(0.35, 0.75)
        points = [slope.at(s - reach, x + sag, 0.03), slope.at(s - 0.07, x - wide, 0.02), slope.at(s - 0.05, x + wide, 0.02), slope.at(s + rng.uniform(0.06, 0.2), x + sag * 0.5, lift * rng.uniform(0.75, 1.1))]
        tint = MOSS if rng.random() < 0.06 else SOOT if rng.random() < 0.12 else rng.choice(STRAW)
        shift = rng.uniform(0, 3)
        part.solid(points, [(0, 1, 3), (0, 3, 2), (0, 2, 1), (1, 2, 3)], "body", MIDDLE if turn % 5 < 2 else FINE, [0.6, 0.85, 0.85, 1.0], [(shift, 0), (shift + reach, -wide), (shift + reach, wide), (shift + reach, 0)], tint)


def thatched(part, slope, long, step=0.95, eave_rough=0.18):
    count = max(2, round(long / step))
    for k in range(count):
        last = k == count - 1
        foot = long * (k + 1) / count + (0.1 if last else 0.0)
        ribbon(part, slope, max(0.0, foot - long / count * 1.35), foot, eave_rough if last else 0.14, thick=0.3 if last else 0.09, lift=0.05 if last else 0.06)
    area = sum(max(0.0, slope.span(long * f)[1] - slope.span(long * f)[0]) for f in (0.3, 0.6, 0.9)) / 3 * long
    feet = [long * (k + 1) / count for k in range(count)]
    wisps(part, slope, round(area * 6.5), [*feet, feet[-1], *(foot - long / count / 2 for foot in feet)])


class Roof:
    def __init__(self, depth, eave=EAVE, pitch=PITCH, thick=THICK):
        self.half, self.eave, self.thick = depth / 2, eave, thick
        self.angle = math.radians(pitch)
        self.rise = self.half * math.tan(self.angle)
        self.lift = thick / math.cos(self.angle)
        self.crest = self.rise + self.lift
        self.long = (self.half + eave) / math.cos(self.angle)
        self.low = -eave * math.tan(self.angle)

    def section(self):
        s, c = math.sin(self.angle), math.cos(self.angle)
        edge = self.half + self.eave - 0.09
        out = (edge + s * self.thick * 0.9, self.rise - edge * math.tan(self.angle) + c * self.thick * 0.9)
        shoulder = 0.3
        return [(0.0, self.rise), (edge, self.rise - edge * math.tan(self.angle)), out, (shoulder, self.crest - shoulder * math.tan(self.angle)), (0.0, self.crest - 0.1),
                (-shoulder, self.crest - shoulder * math.tan(self.angle)), (-out[0], out[1]), (-edge, self.rise - edge * math.tan(self.angle))]

    def core(self, part, x0, x1, cut=None):
        section = self.section()
        bm = bmesh.new()
        rows = [[bm.verts.new((x, y, z)) for z, y in section] for x in (x0, x1)]
        count = len(section)
        for i in range(count):
            j = (i + 1) % count
            bm.faces.new((rows[0][i], rows[0][j], rows[1][j], rows[1][i]))
        half = (0, 1, 2, 3, 4), (0, 4, 5, 6, 7)
        for row in rows:
            for side in half:
                bm.faces.new([row[i] for i in side])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if cut:
            spot, normal = cut
            made = bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], plane_co=spot, plane_no=normal, clear_outer=True)
            rim = [e for e in made["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
            bmesh.ops.holes_fill(bm, edges=rim, sides=0)
            bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.lay(part, bm)

    def lay(self, part, bm):
        bm.verts.index_update()
        start, slot = len(part.verts), part.slot("body")
        part.verts += [v.co.copy() for v in bm.verts]
        for face in bm.faces:
            under = face.normal.y < 0.1
            part.faces.append([start + v.index for v in face.verts])
            part.slots.append(slot)
            part.fine.append(CORE)
            side = abs(face.normal.x) > 0.6
            part.uvs.append([(v.co.x, v.co.y + v.co.z) if side else (-v.co.y / math.sin(self.angle), v.co.x) for v in face.verts])
            part.tones.append([(0.4, 0.37, 0.32) if under else (0.8, 0.76, 0.68)] * len(face.verts))
        bm.free()

    def slopes(self, span):
        for hand in (1, -1):
            down = (0.0, -math.sin(self.angle), hand * math.cos(self.angle))
            out = (0.0, math.cos(self.angle), hand * math.sin(self.angle))
            yield Slope((0.0, self.crest - 0.05, 0.0), down, out, self.long, lambda s, h=hand: tuple(sorted(-v * h for v in span(s))))


def crest_roll(part, roof, x0, x1, bound=True, size=1.0):
    rng, sides, rings = part.rng, 7, max(2, round((x1 - x0) / 0.4))
    points, tones, uvs = [], [], []
    for i in range(rings + 1):
        x = x0 + (x1 - x0) * i / rings
        edge = i in (0, rings)
        radius = size * (0.25 if edge else rng.uniform(0.2, 0.32))
        for k in range(sides):
            turn = 2 * math.pi * k / sides
            points.append((x, roof.crest - 0.1 + math.cos(turn) * radius * 0.85, math.sin(turn) * radius * 1.2))
            tones.append(0.95 if math.cos(turn) > 0 else 0.6)
            uvs.append((x, turn * radius))
    faces = [(i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k) for i in range(rings) for k in range(sides)]
    faces += [tuple(reversed(range(sides))), tuple(range(rings * sides, (rings + 1) * sides))]
    part.solid(points, faces, "body", MIDDLE, tones, uvs, STRAW[0])
    if not bound:
        return
    for at in (0.27, 0.77):
        x = x0 + (x1 - x0) * at + rng.uniform(-0.05, 0.05)
        for hand in (1, -1):
            spine = [(roof.crest + 0.13, 0.0), (roof.crest + 0.05, 0.26), (roof.crest - 0.42, 0.62)]
            for (y0, z0), (y1, z1) in pairwise(spine):
                part.solid([(x + dx, y + dy, hand * z) for y, z in ((y0, z0), (y1, z1)) for dx, dy in ((-0.035, 0.0), (0.035, 0.0), (0.0, 0.06))],
                           [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], "body", FINE, None, None, (0.5, 0.4, 0.3))


def crest_skirt(part, roof, span):
    for slope in roof.slopes(span):
        ribbon(part, slope, 0.12, 0.6, 0.06, 0.25, 0.1, MIDDLE, 0.12)


def thatch_run(name, depth, seed):
    part, roof = Home(name, seed), Roof(depth)
    roof.core(part, -1.0, 1.0)
    span = lambda s: (-1.0, 1.0)
    for slope in roof.slopes(span):
        thatched(part, slope, roof.long)
    crest_skirt(part, roof, span)
    crest_roll(part, roof, -1.0, 1.0)
    return part


def thatch_end(name, depth, hip=None, past=0.5, inner=1.0, seed=1, eave=EAVE, thick=THICK, bound=True):
    part, roof = Home(name, seed), Roof(depth, eave, PITCH, thick)
    if hip is None:
        roof.core(part, -inner, past)
        span = lambda s: (-inner, past)
        for slope in roof.slopes(span):
            thatched(part, slope, roof.long)
        crest_skirt(part, roof, span)
        crest_roll(part, roof, -inner, past + 0.03, bound)
        return part
    lean = math.radians(56.0)
    foot = roof.low if hip == 0 else roof.rise * hip
    tip = past + thick * math.sin(lean)
    foot_out = foot + thick * math.cos(lean)
    edge = lambda y: tip - max(0.0, y - foot_out) / math.tan(lean)
    normal = Vector((math.sin(lean), math.cos(lean), 0.0))
    roof.core(part, -inner, past, (Vector((tip, foot_out, 0.0)) - normal * 0.12, normal))
    crest_x = edge(roof.crest - 0.05)
    span = lambda s: (-inner, min(past, edge(roof.crest - 0.05 - s * math.sin(roof.angle))))
    for slope in roof.slopes(span):
        thatched(part, slope, roof.long)
    crest_skirt(part, roof, span)
    crest_roll(part, roof, -inner, crest_x + 0.12, bound)
    long = (roof.crest - foot_out) / math.sin(lean)
    wide = lambda s: s * math.sin(lean) / math.tan(roof.angle)
    face = Slope((crest_x, roof.crest - 0.05, 0.0), (math.cos(lean), -math.sin(lean), 0.0), normal, long, lambda s: (-wide(s), wide(s)))
    plate = [face.at(0.05, 0.0, -0.02), face.at(long, -wide(long), -0.02), face.at(long, wide(long), -0.02)]
    deep = [face.at(0.35, 0.0, -thick), face.at(long, -wide(long) + 0.25, -thick), face.at(long, wide(long) - 0.25, -thick)]
    part.solid(plate + deep, [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], "body", CORE, None, [(p.y * 1.2, p.z) for p in plate + deep], (0.8, 0.76, 0.68))
    thatched(part, face, long)
    return part


def thatch_corner(name, depth, reach=3.7, seed=4, lap=0.9):
    part, roof = Home(name, seed), Roof(depth)
    section, bm = roof.section(), bmesh.new()
    rows = [[bm.verts.new((x, y, z)) for x, y, z in ring] for ring in ([(reach, y, z) for z, y in section], [(z, y, z) for z, y in section], [(z, y, reach) for z, y in section])]
    for a, b in pairwise(rows):
        for i, j in ((i, (i + 1) % len(section)) for i in range(len(section))):
            bm.faces.new((a[i], a[j], b[j], b[i]))
    for row in (rows[0], rows[2]):
        for side in ((0, 1, 2, 3, 4), (0, 4, 5, 6, 7)):
            bm.faces.new([row[i] for i in side])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    roof.lay(part, bm)
    sine, cosine, top = math.sin(roof.angle), math.cos(roof.angle), roof.crest - 0.05
    slopes = []
    for hand in (1, -1):
        edge = (lambda s: max(0.0, s * cosine - lap)) if hand > 0 else (lambda s: -s * cosine)
        for east in (True, False):
            down = (0.0, -sine, hand * cosine) if east else (hand * cosine, -sine, 0.0)
            out = (0.0, cosine, hand * sine) if east else (hand * sine, cosine, 0.0)
            turn = -hand if east else hand
            slopes.append(Slope((0.0, top, 0.0), down, out, roof.long, lambda s, e=edge, t=turn: tuple(sorted((e(s) * t, reach * t)))))
    for slope in slopes:
        thatched(part, slope, roof.long)
        ribbon(part, slope, 0.12, 0.6, 0.06, 0.25, 0.1, MIDDLE, 0.12)
    crest_roll(part, roof, -0.12, reach)
    held = Home("roll", seed + 1)
    held.names = part.names
    crest_roll(held, roof, 0.1, reach)
    join(part, held, lambda v: Vector((-v.z, v.y, v.x)))
    hip_roll(part, roof)
    valley(part, roof)
    return part


def join(part, held, move):
    start = len(part.verts)
    part.verts += [move(v) for v in held.verts]
    part.faces += [[start + i for i in face] for face in held.faces]
    for field in ("slots", "uvs", "tones", "fine"):
        setattr(part, field, getattr(part, field) + getattr(held, field))


def swept(part, rings, round_uv, level=MIDDLE, tint=STRAW[0], closed=True):
    wide = len(rings[0][0])
    points = [p for ring, _ in rings for p in ring]
    tones = [t for _, row in rings for t in row]
    uvs = [(i * round_uv, k * 0.17) for i in range(len(rings)) for k in range(wide)]
    faces = [(i * wide + k, i * wide + (k + 1) % wide, (i + 1) * wide + (k + 1) % wide, (i + 1) * wide + k) for i in range(len(rings) - 1) for k in range(wide)]
    if closed:
        faces += [tuple(reversed(range(wide))), tuple(range((len(rings) - 1) * wide, len(rings) * wide))]
    part.solid(points, faces, "body", level, tones, uvs, tint)


def hip_roll(part, roof, count=7):
    rng, rings = part.rng, []
    far, slant, drop = roof.half + roof.eave + 0.12, math.sqrt(0.5), math.tan(roof.angle)
    for i in range(count + 1):
        d = far * i / count
        radius, ring, tones = rng.uniform(0.17, 0.24) * (0.8 if i == count else 1.0), [], []
        for k in range(7):
            turn = 2 * math.pi * k / 7
            side, up = math.sin(turn) * radius * 1.25, math.cos(turn) * radius * 0.8
            ring.append((-d + side * slant, roof.crest - 0.1 - d * drop + up, -d - side * slant))
            tones.append(0.93 if up > 0 else 0.6)
        rings.append((ring, tones))
    swept(part, rings, 0.55)


def valley(part, roof, courses=4):
    rng, rings = part.rng, []
    far, drop = roof.half + roof.eave + 0.04, math.tan(roof.angle)
    level = lambda x, z: roof.crest + 0.01 - min(x, z) * drop
    for i in range(courses):
        for share, proud in ((0.0, 0.01), (0.55, 0.05), (1.0, 0.1)):
            d = max(0.12, far * (i + share) / courses + (rng.uniform(-0.06, 0.06) if i < courses - 1 or share < 1.0 else 0.0))
            wide = 0.15 + 0.1 * d / far + share * rng.uniform(0.03, 0.12)
            left, right = wide * rng.uniform(0.8, 1.2), wide * rng.uniform(0.8, 1.2)
            spots = ((d - left * 0.5, d + left * 0.5, -0.05), (d - left * 0.2, d + left * 0.2, proud * 0.6), (d, d, proud + 0.04), (d + right * 0.2, d - right * 0.2, proud * 0.6), (d + right * 0.5, d - right * 0.5, -0.05), (d, d, -0.25))
            tone = 1.0 if share == 1.0 else 0.72
            rings.append(([(x, level(d, d) + up + abs(x - z) * drop / 2, z) for x, z, up in spots], [tone * t for t in (0.8, 0.9, 0.85, 0.9, 0.8, 0.4)]))
    swept(part, rings, 0.3, tint=STRAW[1])


def timber(name, seed):
    part = Home(name, seed)
    rng, rings = part.rng, 4
    points, uvs = [], []
    shape = [(-0.1, -0.08), (0.1, -0.08), (0.1, 0.05), (0.075, 0.08), (-0.075, 0.08), (-0.1, 0.05)]
    girth = [0.0]
    for a, b in zip(shape, shape[1:] + shape[:1], strict=True):
        girth.append(girth[-1] + math.dist(a, b))
    for i in range(rings):
        x, inner = -1.0 + 2.0 * i / (rings - 1), 0 < i < rings - 1
        bend, swell = rng.uniform(-0.03, 0.03) if inner else 0.0, rng.uniform(0.9, 1.06) if inner else 1.0
        for k, (y, z) in enumerate(shape):
            points.append((x, y * swell + bend, z * (swell if z > 0 else 1.0)))
            uvs.append((x, girth[k] + seed * 0.7))
    faces = [(i * 6 + k, i * 6 + (k + 1) % 6, (i + 1) * 6 + (k + 1) % 6, (i + 1) * 6 + k) for i in range(rings - 1) for k in range(6)]
    faces += [tuple(reversed(range(6))), tuple(range((rings - 1) * 6, rings * 6))]
    part.solid(points, faces, "body", CORE, [rng.uniform(0.8, 1.0) for _ in points], uvs)
    return part


def rounded(part, x0, x1, y, radius, level, bend=0.02, ends=(1.0, 1.0)):
    rng = part.rng
    shape = [(-1.0, -0.4), (1.0, -0.4), (0.8, 0.55), (0.0, 1.0), (-0.8, 0.55)]
    points, tones, uvs = [], [], []
    drift, tone = rng.uniform(0, 4), rng.uniform(0.78, 1.0)
    for i in range(3):
        x, dy = (x0, (x0 + x1) / 2 + rng.uniform(-0.2, 0.2), x1)[i], rng.uniform(-bend, bend) if i == 1 else 0.0
        for k, (up, out) in enumerate(shape):
            points.append((x, y + up * radius + dy, out * radius * (1.0 if i != 1 else rng.uniform(0.92, 1.08))))
            tones.append(tone * (0.45 if k == 0 else 0.62 if k == 1 else 1.0))
            uvs.append((x + drift, k * radius * 0.8 + drift))
    faces = [(i * 5 + k, i * 5 + (k + 1) % 5, (i + 1) * 5 + (k + 1) % 5, (i + 1) * 5 + k) for i in range(2) for k in range(5)]
    faces += [tuple(reversed(range(5))), tuple(range(10, 15))]
    part.solid(points, faces, "body", level, tones, uvs)


def slab(part, points, depth0, depth1, surface="body", tone=0.8, tint=(1.0, 1.0, 1.0)):
    count = len(points)
    both = [(x, y, depth1) for x, y in points] + [(x, y, depth0) for x, y in points]
    faces = [tuple(range(count)), tuple(reversed(range(count, 2 * count)))]
    faces += [(i, i + count, (i + 1) % count + count, (i + 1) % count) for i in range(count)]
    part.solid(both, faces, surface, CORE, [tone] * (2 * count), None, tint)


def log_wall():
    part = Home("log-wall")
    slab(part, [(-1.0, -1.1), (1.0, -1.1), (1.0, 1.1), (-1.0, 1.1)], -0.12, 0.09, tone=0.6)
    for i in range(8):
        rounded(part, -1.0, 1.0, -1.1 + 0.1375 + i * 0.275, 0.142, MIDDLE)
    for _ in range(8):
        x, i = part.rng.uniform(-0.75, 0.75), part.rng.randrange(1, 8)
        part.bar((x - 0.22, -1.1 + i * 0.275 - 0.02, 0.06), (x + 0.22, -1.1 + i * 0.275 + 0.02, 0.115), level=FINE, tint=(0.7, 0.66, 0.55), rough=0.012)
    return part


def log_corner():
    part = Home("log-corner")
    part.bar((-0.13, -1.1, -0.13), (0.13, 1.1, 0.13), grain="y", level=CORE, tone=0.6)
    rng = part.rng
    for i in range(8):
        y, along, reach = -1.1 + 0.1375 + i * 0.275, i % 2, rng.uniform(0.3, 0.4)
        points, uvs, tones = [], [], []
        drift = rng.uniform(0, 3)
        for at, tone in ((-0.16, 0.8), (reach, 1.0)):
            for k in range(7):
                turn = 2 * math.pi * k / 7
                a, b = math.cos(turn) * 0.145, math.sin(turn) * 0.145
                points.append((at, y + a, b) if along else (b, y + a, at))
                uvs.append((at + drift, turn * 0.15))
                tones.append(tone * (0.6 if a < -0.05 else 1.0))
        faces = [(k, (k + 1) % 7, 7 + (k + 1) % 7, 7 + k) for k in range(7)] + [tuple(reversed(range(7))), tuple(range(7, 14))]
        part.solid(points, faces, "body", MIDDLE, tones, uvs)
    for i in range(8):
        y, along = -1.1 + 0.1375 + i * 0.275, i % 2
        size = 0.36
        low, high = ((-0.05, y - 0.05, 0.1), (size, y + 0.02, 0.15)) if along else ((0.1, y - 0.05, -0.05), (0.15, y + 0.02, size))
        part.bar(low, high, grain="x" if along else "z", level=FINE, tone=0.8, rough=0.01)
    return part


def triangle(half, rise, foot=0.0):
    return [(-half, foot), (half, foot), (0.0, rise)]


def cut_triangle(half, rise, top):
    reach = half * (1 - top / rise)
    return [(-half, 0.0), (half, 0.0), (reach, top), (-reach, top)] if top < rise else triangle(half, rise)


def log_gable(name="log-gable", share=1.0):
    part, half = Home(name), NARROW / 2
    rise = half * math.tan(math.radians(PITCH))
    top = rise * share
    slab(part, cut_triangle(half, rise, top), -0.12, 0.08, tone=0.6)
    y = 0.1375
    while y < min(rise - 0.15, top):
        reach = half * (1 - y / rise) + 0.1
        rounded(part, -reach, reach, y, 0.142, MIDDLE)
        y += 0.275
    for i in range(1, int(top / 0.275)):
        part.bar((-0.2, i * 0.275 - 0.02, 0.06), (0.2, i * 0.275 + 0.02, 0.112), level=FINE, tint=(0.7, 0.66, 0.55), rough=0.012)
    return part


def boards_of(part, x0, x1, top, foot, level=MIDDLE):
    rng, x = part.rng, x0
    while x < x1 - 0.02:
        wide = min(rng.uniform(0.19, 0.3), x1 - x)
        wide = x1 - x if x1 - x - wide < 0.1 else wide
        front, tone, drift = rng.uniform(0.035, 0.065), rng.uniform(0.74, 1.0), rng.uniform(0, 4)
        a, b = x + 0.007, x + wide - 0.007
        low = foot + rng.uniform(-0.03, 0.03)
        points = [(p, y, z) for p, high in ((a, top(a)), (b, top(b))) for y in (low, high) for z in (-0.02, front)]
        uvs = [(p[1] + drift, p[0] + p[2] + drift) for p in points]
        part.solid(points, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], "body", level, [tone * (0.8 if i % 4 < 2 else 1.0) for i in range(8)], uvs)
        x += wide


def strips(part, half, tall, seed_top):
    rng = part.rng
    y = 0.4
    for y in seed_top:
        reach = half(y) - 0.05
        if reach < 0.3:
            continue
        for _ in range(max(2, int(reach * 2.6))):
            x, z = rng.uniform(-reach, reach), 0.05
            part.bar((x - 0.018, y - 0.018, z), (x + 0.018, y + 0.018, z + 0.028), level=FINE, tint=(0.35, 0.33, 0.32))


def board_wall():
    part = Home("board-wall")
    slab(part, [(-1.0, -1.2), (1.0, -1.2), (1.0, 1.2), (-1.0, 1.2)], -0.1, 0.03, tone=0.8)
    boards_of(part, -1.0, 1.0, lambda x: 1.2, -1.2)
    strips(part, lambda y: 1.0, 1.2, (-0.95, 0.95))
    return part


def board_gable(name="board-gable", share=1.0):
    part, half = Home(name), WIDE / 2
    rise = half * math.tan(math.radians(PITCH))
    top = rise * share
    slab(part, cut_triangle(half, rise, top), -0.1, 0.03, tone=0.8)
    boards_of(part, -half + 0.1, half - 0.1, lambda x: min(top, max(0.05, rise * (1 - abs(x) / half) + 0.05)), 0.0)
    strips(part, lambda y: half * (1 - y / rise), rise, (0.2, 1.1, 1.9) if share == 1.0 else (0.2, 0.8, 1.4))
    return part


def laps(part, half, foot, top, count):
    rng, high = part.rng, (top - foot) / count
    for i in range(count):
        y0, y1 = foot + i * high - 0.02, foot + (i + 1) * high + 0.02
        a, b = half(y0) + 0.0, half(y1) + 0.0
        if a < 0.12:
            break
        tone, drift, sag = rng.uniform(0.8, 1.0), rng.uniform(0, 4), rng.uniform(-0.008, 0.008)
        b = max(b, 0.03)
        points = [(-a, y0 + sag, -0.02), (a, y0 - sag, -0.02), (b, y1, -0.02), (-b, y1, -0.02), (-a, y0 + sag, 0.07), (a, y0 - sag, 0.07), (b, y1, 0.022), (-b, y1, 0.022)]
        part.solid(points, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (0, 4, 7, 3), (1, 2, 6, 5)], "body", MIDDLE,
                   [tone * t for t in (0.4, 0.4, 0.6, 0.6, 1.0, 1.0, 0.72, 0.72)], [(p[0] + drift, p[1] + p[2] + drift) for p in points])


def lap_wall():
    part = Home("lap-wall")
    slab(part, [(-1.0, -1.2), (1.0, -1.2), (1.0, 1.2), (-1.0, 1.2)], -0.1, 0.03, tone=0.85)
    laps(part, lambda y: 1.0, -1.2, 1.2, 9)
    for _ in range(5):
        x, y = part.rng.uniform(-0.8, 0.8), -1.2 + 2.4 / 9 * (part.rng.randrange(9) + 0.35)
        part.bar((x - 0.004, y - 0.09, 0.03), (x + 0.004, y + 0.08, 0.066), level=FINE, tint=(0.4, 0.36, 0.33))
    return part


def lap_gable(name="lap-gable", share=1.0):
    part, half = Home(name), WIDE / 2
    rise = half * math.tan(math.radians(PITCH))
    top = rise * share
    slab(part, cut_triangle(half, rise, top), -0.1, 0.03, tone=0.85)
    laps(part, lambda y: half * max(0.0, 1 - y / rise) + 0.06, 0.0, top, round(12 * share))
    for i in range(round(7 * share)):
        y = rise / 12 * (i + 0.35)
        x = part.rng.uniform(-0.8, 0.8) * half * (1 - y / rise)
        part.bar((x - 0.004, y - 0.09, 0.03), (x + 0.004, y + 0.08, 0.066), level=FINE, tint=(0.4, 0.36, 0.33))
    return part


def stone(part, low, high, level=MIDDLE, bulge=0.05):
    rng = part.rng
    (x0, y0, z0), (x1, y1, z1) = low, high
    inset = min(x1 - x0, y1 - y0) * 0.2
    shake = lambda v, by=0.018: v + rng.uniform(-by, by)
    back = [(shake(x), shake(y), z0) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
    mid = [(shake(x), shake(y), z1 - bulge) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
    face = [(shake(x), shake(y), shake(z1, 0.02)) for x, y in ((x0 + inset, y0 + inset), (x1 - inset, y0 + inset), (x1 - inset, y1 - inset), (x0 + inset, y1 - inset))]
    faces = [(0, 3, 2, 1), (8, 9, 10, 11)] + [(r + i, r + (i + 1) % 4, r + 4 + (i + 1) % 4, r + 4 + i) for r in (0, 4) for i in range(4)]
    tone = rng.uniform(0.8, 1.0)
    drift = rng.uniform(0, 5)
    points = back + mid + face
    part.solid(points, faces, "body", level, [tone * t for t in (0.4,) * 4 + (0.55, 0.55, 0.72, 0.72) + (0.92, 0.92, 1.0, 1.0)],
               [(p[0] + p[2] + drift, p[1] + p[2] * 0.7 + drift) for p in points], rng.choice(STONES))


def stone_foot():
    part = Home("stone-foot")
    rng = part.rng
    slab(part, [(-1.0, -1.4), (1.0, -1.4), (1.0, 0.36), (-1.0, 0.36)], -0.2, 0.07, "trim", 0.8)
    for y0, y1, count in ((-0.12, 0.2, 3), (0.17, 0.44, 4)):
        marks = [-1.0] + sorted(-1.0 + 2.0 * (i + rng.uniform(-0.2, 0.2)) / count for i in range(1, count)) + [1.0]
        for a, b in pairwise(marks):
            stone(part, (a + 0.008, y0, -0.15), (b - 0.008, y1 + rng.uniform(-0.03, 0.03), rng.uniform(0.13, 0.19)))
    for _ in range(4):
        x, wide = rng.uniform(-0.85, 0.85), rng.uniform(0.1, 0.19)
        stone(part, (x - wide, -0.35, 0.05), (x + wide, rng.uniform(-0.02, 0.08), rng.uniform(0.22, 0.34)), FINE)
    return part


def stone_corner():
    part = Home("stone-corner")
    part.bar((-0.2, -1.4, -0.2), (0.2, 0.3, 0.2), "trim", "y", CORE, tone=0.8)
    for i, (y0, y1) in enumerate(((-0.15, 0.2), (0.18, 0.5))):
        long, short = part.rng.uniform(0.3, 0.36), part.rng.uniform(0.24, 0.28)
        part.bar((-0.24, y0, -0.24), (long if i else short, y1, short if i else long), grain="x", tint=STONES[i * 2], chamfer=0.05, edges="all", rough=0.015)
    for i, (x, z) in enumerate(((-0.3, 0.1),)):
        part.bar((x - 0.12, -0.3, z - 0.11), (x + 0.12, part.rng.uniform(0.04, 0.12), z + 0.11), level=FINE, tint=STONES[i], chamfer=0.045, edges="all", rough=0.015)
    return part


def crooked(part, a, b, wide, deep, surface="trim", level=MIDDLE, bend=0.03, tone=1.0, start=0.0):
    rng = part.rng
    a, b = Vector(a), Vector(b)
    along = (b - a).normalized()
    side = along.cross(OUT).normalized() if abs(along.z) < 0.9 else Vector((1.0, 0.0, 0.0))
    front = side.cross(along).normalized()
    if front.z < 0:
        front = -front
    points, uvs, drift = [], [], rng.uniform(0, 4)
    for i in range(3):
        spot = a.lerp(b, i / 2) + side * (rng.uniform(-bend, bend) if i == 1 else 0.0)
        swell = 1.0 if i != 1 else rng.uniform(0.9, 1.08)
        for k, (s, f) in enumerate(((-1, 0), (1, 0), (1, 0.75), (0.7, 1), (-0.7, 1), (-1, 0.75))):
            points.append(spot + side * s * wide / 2 * swell + front * (f * deep + start))
            uvs.append(((b - a).length * i / 2 + drift, k * 0.09 + drift))
    faces = [(i * 6 + k, i * 6 + (k + 1) % 6, (i + 1) * 6 + (k + 1) % 6, (i + 1) * 6 + k) for i in range(2) for k in range(6)]
    faces += [tuple(reversed(range(6))), tuple(range(12, 18))]
    part.solid(points, faces, surface, level, [tone * rng.uniform(0.82, 1.0) for _ in points], uvs)


def home_window():
    part = Home("home-window")
    crooked(part, (-0.5, -0.62, -0.02), (-0.5, 0.62, -0.02), 0.13, 0.13, "body", CORE, 0.01)
    crooked(part, (0.5, -0.62, -0.02), (0.5, 0.62, -0.02), 0.13, 0.13, "body", CORE, 0.01)
    crooked(part, (-0.68, 0.55, -0.02), (0.68, 0.55, -0.02), 0.16, 0.17, "body", CORE, 0.015)
    crooked(part, (-0.7, -0.53, -0.02), (0.7, -0.53, -0.02), 0.12, 0.22, "body", CORE, 0.01)
    part.bar((-0.025, -0.47, 0.0), (0.025, 0.47, 0.06), "body", "y")
    part.bar((-0.44, -0.015, 0.0), (0.44, 0.03, 0.055), "body", "x")
    for hand in (-1, 1):
        swing = lambda co, h=hand: Vector((h * (0.57 + co.x * 0.96), co.y, 0.075 + co.x * 0.2 + co.z))
        for i in range(3):
            drop = part.rng.uniform(-0.02, 0.02)
            part.bar((0.01 + i * 0.165, -0.47 + drop, 0.0), (0.165 + i * 0.165, 0.47 + drop, 0.035), "accent", "y", move=swing)
        for y in (-0.31, 0.29):
            part.bar((0.03, y - 0.05, 0.03), (0.48, y + 0.05, 0.065), "accent", "x", FINE, move=swing)
            part.bar((-0.06, y - 0.02, 0.06), (0.36, y + 0.02, 0.075), "trim", "x", FINE, move=swing)
        part.bar((0.03, -0.03, 0.03), (0.48, 0.03, 0.055), "accent", "x", FINE, move=swing, rough=0.01)
    return part


def home_door():
    part = Home("home-door")
    for hand in (-1, 1):
        crooked(part, (hand * 0.65, -1.05, -0.04), (hand * 0.65, 1.1, -0.04), 0.2, 0.24, "accent", CORE, 0.025)
        for y in (-0.6, 0.1, 0.75):
            part.bar((hand * 0.65 - 0.02, y - 0.02, 0.19), (hand * 0.65 + 0.02, y + 0.02, 0.225), "accent", "y", FINE, (0.6, 0.55, 0.5))
    crooked(part, (-0.95, 1.19, -0.04), (0.95, 1.19, -0.04), 0.28, 0.32, "accent", CORE, 0.03)
    part.bar((-0.72, -1.4, 0.0), (0.72, -1.05, 0.56), "trim", "x", CORE, STONES[0], 0.9, chamfer=0.05, edges="all", rough=0.012)
    for x0, x1 in ((-0.62, -0.1), (-0.05, 0.6)):
        part.bar((x0, -1.4, 0.5), (x1, -1.12, 0.86), "trim", "x", FINE, STONES[2], 0.86, chamfer=0.045, edges="all", rough=0.02)
    return part


def barn_door():
    part = Home("barn-door")
    for hand in (-1, 1):
        crooked(part, (hand * 1.47, -1.3, -0.04), (hand * 1.47, 1.35, -0.04), 0.26, 0.26, "accent", CORE, 0.02)
        crooked(part, (hand * 1.52, 0.72, -0.02), (hand * 0.92, 1.36, -0.02), 0.17, 0.19, "accent", MIDDLE, 0.02)
    crooked(part, (-1.85, 1.46, -0.04), (1.85, 1.46, -0.04), 0.32, 0.34, "accent", CORE, 0.03)
    for x in (-1.0, -0.33, 0.35, 1.05):
        part.bar((x - 0.34, -1.6, 0.05), (x + 0.32, -1.3, part.rng.uniform(0.4, 0.62)), "trim", "x", FINE, part.rng.choice(STONES), 0.9, chamfer=0.045, edges="all", rough=0.02)
    return part


def loft_hatch():
    part = Home("loft-hatch")
    for hand in (-1, 1):
        crooked(part, (hand * 0.5, -0.6, 0.0), (hand * 0.5, 0.6, 0.0), 0.12, 0.13, "body", CORE, 0.01)
    crooked(part, (-0.62, 0.6, 0.0), (0.62, 0.6, 0.0), 0.14, 0.17, "body", CORE, 0.015)
    crooked(part, (-0.62, -0.58, 0.0), (0.62, -0.58, 0.0), 0.14, 0.17, "body", CORE, 0.01)
    for i in range(4):
        part.bar((-0.43 + i * 0.215, -0.51, 0.01), (-0.223 + i * 0.215, 0.53, 0.055 + part.rng.uniform(0, 0.012)), "accent", "y")
    for y in (-0.3, 0.32):
        part.bar((-0.4, y - 0.06, 0.05), (0.4, y + 0.06, 0.09), "accent", "x", FINE)
        part.bar((-0.46, y - 0.02, 0.085), (0.25, y + 0.02, 0.1), "trim", "x", FINE)
    crooked(part, (0.0, 0.95, -0.1), (0.0, 0.98, 1.0), 0.15, 0.17, "body", MIDDLE, 0.0)
    part.bar((-0.012, 0.35, 0.86), (0.012, 0.98, 0.884), "trim", "y", FINE)
    part.bar((-0.05, 0.27, 0.85), (0.05, 0.35, 0.9), "trim", "y", FINE, chamfer=0.015)
    return part


def home_porch():
    part = Home("home-porch")
    for hand in (-1, 1):
        crooked(part, (hand * 0.92, 0.08, 1.08), (hand * 0.92, 2.2, 1.08), 0.16, 0.16, "trim", CORE, 0.04)
        crooked(part, (hand * 0.92, 2.24, -0.02), (hand * 0.92, 2.24, 1.45), 0.16, 0.16, "trim", FINE, 0.0)
        crooked(part, (hand * 0.92, 1.66, 1.12), (hand * 0.5, 2.18, 1.12), 0.1, 0.1, "trim", FINE, 0.02)
        part.bar((hand * 0.92 - 0.17, -0.5, 0.98), (hand * 0.92 + 0.17, 0.12, 1.33), "accent", "x", MIDDLE, STONES[1], chamfer=0.05, edges="all", rough=0.015)
        for y in (0.5, 0.86):
            part.bar((hand * 0.92 - 0.035, y, 0.05), (hand * 0.92 + 0.035, y + 0.09, 1.1), "trim", "z", FINE, rough=0.012)
    crooked(part, (-1.12, 2.28, 1.12), (1.12, 2.28, 1.12), 0.17, 0.17, "trim", MIDDLE, 0.03)
    roof = Roof(1.84, 0.28, 44.0, 0.2)
    slab_points = [(-0.86, 2.36), (0.86, 2.36), (0.0, 2.36 + 0.86 * math.tan(math.radians(44.0)))]
    slab(part, slab_points, 1.12, 1.19, "trim", 0.75)
    held = Home("roof", 3)
    held.names = part.names
    roof.core(held, -0.75, 0.75)
    span = lambda s: (-0.75, 0.75)
    for slope in roof.slopes(span):
        thatched(held, slope, roof.long, 0.6, 0.09)
    crest_roll(held, roof, -0.75, 0.78, False, 0.62)
    start = len(part.verts)
    part.verts += [Vector((-v.z, v.y + 2.33, v.x + 0.75)) for v in held.verts]
    part.faces += [[start + i for i in face] for face in held.faces]
    for field in ("slots", "uvs", "tones", "fine"):
        setattr(part, field, getattr(part, field) + getattr(held, field))
    return part


def home_dormer():
    part = Home("home-dormer")
    roof = Roof(1.5, 0.22, 46.0, 0.2)
    slab(part, [(-0.75, -0.55), (0.75, -0.55), (0.75, 0.62), (0.0, 0.62 + 0.75 * math.tan(math.radians(46.0))), (-0.75, 0.62)], -1.9, 0.0, "accent", 0.9)
    for hand in (-1, 1):
        crooked(part, (hand * 0.7, -0.6, 0.0), (hand * 0.7, 0.68, 0.0), 0.14, 0.09, "trim", MIDDLE, 0.015)
        crooked(part, (hand * 0.36, -0.36, 0.0), (hand * 0.36, 0.5, 0.0), 0.08, 0.1, "trim", FINE, 0.0)
        crooked(part, (hand * 0.62, 0.68, 0.0), (0.0, 1.32, 0.0), 0.09, 0.07, "trim", FINE, 0.01)
    crooked(part, (-0.82, 0.6, 0.0), (0.82, 0.6, 0.0), 0.16, 0.13, "trim", MIDDLE, 0.01)
    crooked(part, (-0.6, -0.38, 0.0), (0.6, -0.38, 0.0), 0.11, 0.17, "trim", MIDDLE, 0.0)
    part.bar((-0.02, -0.33, 0.0), (0.02, 0.53, 0.07), "trim", "y")
    part.bar((-0.33, 0.08, 0.0), (0.33, 0.115, 0.065), "trim", "x", FINE)
    held = Home("roof", 5)
    held.names = part.names
    roof.core(held, -1.9, 0.4)
    span = lambda s: (-1.9, 0.4)
    for slope in roof.slopes(span):
        thatched(held, slope, roof.long, 0.6, 0.09)
    crest_roll(held, roof, -1.9, 0.42, False, 0.62)
    start = len(part.verts)
    part.verts += [Vector((-v.z, v.y + 0.62, v.x)) for v in held.verts]
    part.faces += [[start + i for i in face] for face in held.faces]
    for field in ("slots", "uvs", "tones", "fine"):
        setattr(part, field, getattr(part, field) + getattr(held, field))
    return part


def home_chimney():
    part = Home("home-chimney")
    rng = part.rng
    width = lambda y: 0.74 - 0.12 * min(1.0, max(0.0, (y - 1.4) / 0.6)) if y > 1.4 else 0.74
    deep = lambda y: 0.44 if y < 1.5 else 0.44 - 0.1 * min(1.0, (y - 1.5) / 0.5)
    part.bar((-0.66, -1.4, -0.36), (0.66, 1.6, 0.36), "body", "y", CORE, STONES[1], 0.7)
    part.bar((-0.52, 1.6, -0.28), (0.52, 5.9, 0.28), "body", "y", CORE, STONES[1], 0.7)
    y = -0.2
    while y < 5.75:
        high = rng.uniform(0.44, 0.56)
        w, d = width(y), deep(y)
        joint = rng.uniform(-0.25, 0.25)
        for x0, x1, z0, z1 in ((-w, joint, 0.0, d), (joint + 0.01, w, 0.0, d + rng.uniform(-0.02, 0.03)), (-w, w * 0.2, -d, 0.0), (w * 0.2 + 0.01, w, -d, 0.0)):
            part.bar((x0, y, z0), (x1, y + high - 0.012, z1), "body", "x", MIDDLE, rng.choice(STONES), 1.0, rough=0.022, shade=lambda co, a=y, b=high: 0.7 + 0.3 * (co.y - a) / b)
        for _ in range(2):
            x, hand = rng.uniform(-w + 0.15, w - 0.15), rng.choice((-1, 1))
            z = hand * d
            part.bar((x - 0.13, y + 0.05, min(z, z + hand * 0.05)), (x + 0.13, y + high - 0.06, max(z, z + hand * 0.05)), "body", "x", FINE, rng.choice(STONES), rough=0.02)
        y += high
    part.bar((-0.72, 5.72, -0.46), (0.72, 5.9, 0.46), "body", "x", CORE, STONES[2], chamfer=0.04, edges="all", rough=0.015)
    part.bar((-0.3, 5.9, -0.2), (0.3, 6.12, 0.2), "body", "x", CORE, (0.3, 0.27, 0.25), 0.9, rough=0.015)
    return part


def wood_stack():
    part = Home("wood-stack")
    rng = part.rng
    part.bar((-0.95, -0.35, -0.2), (0.95, 0.6, 0.18), "body", "z", CORE, (0.4, 0.34, 0.28))
    for hand in (-1, 1):
        crooked(part, (hand * 1.0, -0.4, -0.05), (hand * 0.98, 1.15, -0.05), 0.1, 0.1, "body", CORE, 0.03)
    for row in range(6):
        for i in range(9):
            x, y, radius = -0.86 + i * 0.205 + (row % 2) * 0.1 + rng.uniform(-0.02, 0.02), 0.08 + row * 0.165, rng.uniform(0.075, 0.1)
            if x > 0.95 or (row == 5 and rng.random() < 0.3):
                continue
            turn, reach = rng.uniform(0, 6.28), rng.uniform(0.22, 0.32)
            sides = rng.choice((3, 5))
            ring = [(math.cos(turn + 6.283 * k / sides) * radius * 1.12, math.sin(turn + 6.283 * k / sides) * radius * 1.12) for k in range(sides)]
            points = [(x + a, y + b, z) for z in (-0.2, reach) for a, b in ring]
            faces = [(k, (k + 1) % sides, sides + (k + 1) % sides, sides + k) for k in range(sides)] + [tuple(reversed(range(sides))), tuple(range(sides, 2 * sides))]
            level = FINE if (row + i) % 5 < 2 else MIDDLE
            part.solid(points, faces, "body", level, [0.55] * sides + [1.0] * sides, None, rng.choice(((1.0, 0.86, 0.66), (0.86, 0.72, 0.55), (0.95, 0.8, 0.6))))
    return part


def flat_stones():
    part = Home("flat-stones", 6)
    rng, z = part.rng, -0.02
    while z < 1.55:
        deep, x = rng.uniform(0.42, 0.6), -1.0 + rng.uniform(0.0, 0.12)
        end = 1.0 - rng.uniform(0.0, 0.12)
        while x < end - 0.12:
            wide = rng.uniform(0.38, 0.7)
            wide = end - x if end - x - wide < 0.25 else wide
            corners = [(x + 0.02, z + 0.02), (x + wide - 0.02, z + 0.02), (x + wide - 0.02, z + deep - 0.02), (x + 0.02, z + deep - 0.02)]
            corners = [(a + rng.uniform(-0.03, 0.03), b + rng.uniform(-0.03, 0.03)) for a, b in corners]
            middle = (sum(a for a, _ in corners) / 4, sum(b for _, b in corners) / 4)
            top, drift = rng.uniform(0.03, 0.055), rng.uniform(0, 4)
            face = [(middle[0] + (a - middle[0]) * 0.9, top + rng.uniform(-0.006, 0.006), middle[1] + (b - middle[1]) * 0.9) for a, b in corners]
            points = [(a, -0.3, b) for a, b in corners] + [(a, top - 0.025, b) for a, b in corners] + face
            faces = [(8, 9, 10, 11)] + [(row + i, row + (i + 1) % 4, row + 4 + (i + 1) % 4, row + 4 + i) for row in (0, 4) for i in range(4)] + [(0, 3, 2, 1)]
            tone = rng.uniform(0.78, 1.0)
            part.solid(points, faces, "body", MIDDLE, [tone * t for t in (0.5,) * 4 + (0.7,) * 4 + (1.0,) * 4], [(p[0] + drift, p[2] + p[1] + drift) for p in points], rng.choice(STONES))
            x += wide
        z += deep
    return part


def water_trough():
    part = Home("water-trough", 3)
    for hand in (-1, 1):
        part.bar((-0.8, 0.16, hand * 0.27 - 0.04), (0.8, 0.62, hand * 0.27 + 0.04), "body", "x", CORE, chamfer=0.012, rough=0.008)
        part.bar((hand * 0.74 - 0.045, 0.14, -0.25), (hand * 0.74 + 0.045, 0.65, 0.25), "body", "z", CORE, chamfer=0.012, rough=0.008)
        for z in (-0.24, 0.24):
            crooked(part, (hand * 0.6, -0.4, z), (hand * 0.6, 0.2, z), 0.12, 0.1, "body", MIDDLE, 0.01)
        for z in (-0.315, 0.315):
            part.bar((hand * 0.5 - 0.03, 0.13, min(z, z * 1.05)), (hand * 0.5 + 0.03, 0.63, max(z, z * 1.05)), "body", "y", FINE, tone=0.6)
        for y in (0.3, 0.48):
            part.bar((hand * 0.785 - 0.012, y - 0.02, -0.27), (hand * 0.785 + 0.012, y + 0.02, 0.27), "body", "z", FINE, tone=0.6)
    part.bar((-0.72, 0.12, -0.25), (0.72, 0.2, 0.25), "body", "x", MIDDLE, tone=0.6)
    part.solid([(-0.7, 0.53, -0.23), (0.7, 0.53, -0.23), (0.7, 0.53, 0.23), (-0.7, 0.53, 0.23), (0.0, 0.3, 0.0)], [(0, 1, 2, 3), (0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)], "trim", CORE)
    return part


def hay_heap():
    part = Home("hay-heap", 7)
    rng, around, rings = part.rng, 13, []
    for reach, y, tone in ((1.0, -0.3, 0.5), (1.04, 0.04, 0.62), (0.88, 0.32, 0.85), (0.6, 0.56, 0.95), (0.24, 0.68, 1.0)):
        ring = []
        for k in range(around):
            turn = 2 * math.pi * k / around
            swell = rng.uniform(0.84, 1.14)
            ring.append((math.cos(turn) * reach * swell, y + rng.uniform(-0.04, 0.04), math.sin(turn) * reach * 0.6 * swell))
        rings.append((ring, [tone * rng.uniform(0.85, 1.0) for _ in range(around)]))
    swept(part, rings, 0.4, CORE, STRAW[0])
    for turn in range(120):
        way, up = rng.uniform(0, 6.283), rng.uniform(0.0, 0.64)
        reach = 1.02 - 1.35 * up ** 1.6
        spot = Vector((math.cos(way) * reach, up, math.sin(way) * reach * 0.6))
        out = Vector((math.cos(way), 0.55, math.sin(way) * 1.3)).normalized()
        lean = Vector((rng.uniform(-1, 1), rng.uniform(-0.9, 0.3), rng.uniform(-1, 1))).normalized() * rng.uniform(0.2, 0.42)
        side = lean.cross(out).normalized() * rng.uniform(0.03, 0.07)
        points = [spot - side - out * 0.05, spot + side - out * 0.05, spot + lean + out * 0.06, spot + lean * 0.4 + out * 0.09]
        part.solid(points, [(0, 1, 3), (1, 2, 3), (2, 0, 3), (0, 2, 1)], "body", FINE if turn % 3 else MIDDLE, [0.7, 0.7, 1.0, 1.0], None, rng.choice(STRAW))
    return part


def hitching_rail():
    part = Home("hitching-rail", 5)
    for hand in (-1, 1):
        crooked(part, (hand * 0.98, -0.7, -0.07), (hand * 0.98, 1.3, -0.07), 0.15, 0.14, "body", CORE, 0.02)
    crooked(part, (-1.25, 1.12, 0.03), (1.25, 1.14, 0.03), 0.12, 0.11, "body", CORE, 0.03)
    for x in (-0.6, 0.05, 0.55):
        part.bar((x - 0.03, 1.02, 0.0), (x + 0.03, 1.22, 0.17), "body", "y", FINE, (0.62, 0.55, 0.42), rough=0.008)
    return part


PARTS = {
    "thatch-corner-wide": lambda: thatch_corner("thatch-corner-wide", WIDE),
    "flat-stones": flat_stones,
    "water-trough": water_trough,
    "hay-heap": hay_heap,
    "hitching-rail": hitching_rail,
    "thatch-run-narrow-a": lambda: thatch_run("thatch-run-narrow-a", NARROW, 1),
    "thatch-run-narrow-b": lambda: thatch_run("thatch-run-narrow-b", NARROW, 2),
    "thatch-gable-narrow": lambda: thatch_end("thatch-gable-narrow", NARROW),
    "thatch-run-wide-a": lambda: thatch_run("thatch-run-wide-a", WIDE, 1),
    "thatch-run-wide-b": lambda: thatch_run("thatch-run-wide-b", WIDE, 2),
    "thatch-gable-wide": lambda: thatch_end("thatch-gable-wide", WIDE),
    "thatch-half-wide": lambda: thatch_end("thatch-half-wide", WIDE, 0.52, inner=1.0),
    "thatch-half-narrow": lambda: thatch_end("thatch-half-narrow", NARROW, 0.52, inner=1.0),
    "timber-a": lambda: timber("timber-a", 1),
    "timber-b": lambda: timber("timber-b", 2),
    "timber-c": lambda: timber("timber-c", 3),
    "log-wall": log_wall,
    "log-corner": log_corner,
    "log-gable": log_gable,
    "log-gable-half": lambda: log_gable("log-gable-half", 0.6),
    "board-wall": board_wall,
    "board-gable": board_gable,
    "board-gable-half": lambda: board_gable("board-gable-half", 0.6),
    "lap-wall": lap_wall,
    "lap-gable": lap_gable,
    "lap-gable-half": lambda: lap_gable("lap-gable-half", 0.6),
    "stone-foot": stone_foot,
    "stone-corner": stone_corner,
    "home-window": home_window,
    "home-door": home_door,
    "barn-door": barn_door,
    "loft-hatch": loft_hatch,
    "home-porch": home_porch,
    "home-dormer": home_dormer,
    "home-chimney": home_chimney,
    "wood-stack": wood_stack,
}


def object_of(part):
    mesh = bpy.data.meshes.new(part.name)
    mesh.from_pydata([(v[0], -v[2], v[1]) for v in part.verts], [], part.faces)
    for name in part.names:
        mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
    layer = mesh.uv_layers.new(name="UVMap")
    colour = mesh.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for face, slot, uvs, tones, level in zip(mesh.polygons, part.slots, part.uvs, part.tones, part.fine, strict=True):
        face.material_index = slot
        for loop, uv, tone in zip(face.loop_indices, uvs, tones, strict=True):
            layer.data[loop].uv = uv
            colour.data[loop].color = (*tone, level)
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


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the parts of the homes in the open land (docs/current/house-parts.md), one GLB each")
    parser.add_argument("--out", required=True)
    parser.add_argument("--part", action="append", choices=sorted(PARTS))
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    for name in args.part or PARTS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        part = PARTS[name]()
        object_of(part)
        bpy.ops.export_scene.gltf(filepath=os.path.join(args.out, name + ".glb"), export_format="GLB", export_apply=True, export_yup=True, export_materials="EXPORT",
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_animations=False)
        levels = [sum(len(f) - 2 for f, held in zip(part.faces, part.fine, strict=True) if held >= least) for least in (FINE, MIDDLE, CORE)]
        print("home_parts: %s %d %d %d triangles" % (name, *levels))


if __name__ == "__main__":
    main()
