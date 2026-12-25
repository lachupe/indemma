import argparse
import math
import os
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
CORE, MIDDLE, FINE = 1.0, 0.5, 0.0
HEXA = ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))


def times(c, k):
    return (max(0.0, min(1.0, c[0] * k)), max(0.0, min(1.0, c[1] * k)), max(0.0, min(1.0, c[2] * k)))


class Part:
    def __init__(self, name, seed=9706):
        self.name = name
        self.rng = random.Random(seed)
        self.verts = []
        self.faces = []
        self.slots = []
        self.uvs = []
        self.tones = []
        self.levels = []
        self.names = []

    def slot(self, name):
        if name not in self.names:
            self.names.append(name)
        return self.names.index(name)

    def solid(self, pts, faces, mat, level, tone):
        base = len(self.verts)
        self.verts.extend(pts)
        sl = self.slot(mat)
        for f in faces:
            self.faces.append(tuple(base + i for i in f))
            self.slots.append(sl)
            vs = [Vector(pts[i]) for i in f]
            n = (vs[1] - vs[0]).cross(vs[2] - vs[0])
            ax = max(range(3), key=lambda k: abs(n[k]))
            if ax == 1:
                self.uvs.append([(v.x * 0.35, v.z * 0.35) for v in vs])
            elif ax == 0:
                self.uvs.append([(v.z * 0.35, v.y * 0.35) for v in vs])
            else:
                self.uvs.append([(v.x * 0.35, v.y * 0.35) for v in vs])
            self.tones.append([tone] * len(f))
            self.levels.append(level)

    def box(self, a, b, mat, level, tone):
        x0, y0, z0 = a
        x1, y1, z1 = b
        pts = [
            (x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1),
            (x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1),
        ]
        self.solid(pts, HEXA, mat, level, tone)

    def log_x(self, x0, x1, y, z, r, mat, level, tone):
        segs = 8
        ang = [math.tau * i / segs for i in range(segs)]
        ring_a = [(x0, y + r * math.sin(a), z + r * math.cos(a)) for a in ang]
        ring_b = [(x1, y + r * math.sin(a), z + r * math.cos(a)) for a in ang]
        base = len(self.verts)
        self.verts.extend(ring_a + ring_b)
        sl = self.slot(mat)
        for i in range(segs):
            ni = (i + 1) % segs
            f = (base + i, base + ni, base + segs + ni, base + segs + i)
            self.faces.append(f)
            self.slots.append(sl)
            self.uvs.append([(0.0, i / segs), (0.0, (i + 1) / segs), ((x1 - x0) * 0.35, (i + 1) / segs), ((x1 - x0) * 0.35, i / segs)])
            self.tones.append([tone] * 4)
            self.levels.append(level)
        for cap in (tuple(base + i for i in range(segs - 1, -1, -1)), tuple(base + segs + i for i in range(segs))):
            self.faces.append(cap)
            self.slots.append(sl)
            self.uvs.append([(0.5 + 0.4 * math.cos(a), 0.5 + 0.4 * math.sin(a)) for a in ang])
            self.tones.append([times(tone, 0.82)] * segs)
            self.levels.append(level)

    def log_z(self, x, y, z0, z1, r, mat, level, tone):
        segs = 8
        ang = [math.tau * i / segs for i in range(segs)]
        ring_a = [(x + r * math.cos(a), y + r * math.sin(a), z0) for a in ang]
        ring_b = [(x + r * math.cos(a), y + r * math.sin(a), z1) for a in ang]
        base = len(self.verts)
        self.verts.extend(ring_a + ring_b)
        sl = self.slot(mat)
        for i in range(segs):
            ni = (i + 1) % segs
            f = (base + i, base + ni, base + segs + ni, base + segs + i)
            self.faces.append(f)
            self.slots.append(sl)
            self.uvs.append([(0.0, i / segs), (0.0, (i + 1) / segs), ((z1 - z0) * 0.35, (i + 1) / segs), ((z1 - z0) * 0.35, i / segs)])
            self.tones.append([tone] * 4)
            self.levels.append(level)
        for cap in (tuple(base + i for i in range(segs)), tuple(base + segs + i for i in range(segs - 1, -1, -1))):
            self.faces.append(cap)
            self.slots.append(sl)
            self.uvs.append([(0.5 + 0.4 * math.cos(a), 0.5 + 0.4 * math.sin(a)) for a in ang])
            self.tones.append([times(tone, 0.82)] * segs)
            self.levels.append(level)

    def post_y(self, x, z, y0, y1, r, mat, level, tone):
        ring_a = [(x + r * math.cos(a), y0, z + r * math.sin(a)) for a in (0.0, 1.05, 2.09, 3.14, 4.19, 5.24)]
        ring_b = [(x + r * math.cos(a), y1, z + r * math.sin(a)) for a in (0.0, 1.05, 2.09, 3.14, 4.19, 5.24)]
        faces = [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)] + [(5, 4, 3, 2, 1, 0), (6, 7, 8, 9, 10, 11)]
        self.solid(ring_a + ring_b, faces, mat, level, tone)


def log_wall_x(part, x0, x1, z, y0, courses, r=0.24, over=0.42):
    for i in range(courses):
        y = y0 + r + i * (r * 1.72)
        tone = times((0.52, 0.42, 0.31), part.rng.uniform(0.8, 1.1))
        part.log_x(x0 - over, x1 + over, y, z, r, "accent", MIDDLE, tone)


def log_wall_z(part, x, z0, z1, y0, courses, r=0.24, over=0.42):
    for i in range(courses):
        y = y0 + r + i * (r * 1.72) + r * 0.86
        tone = times((0.5, 0.4, 0.29), part.rng.uniform(0.8, 1.1))
        part.log_z(x, y, z0 - over, z1 + over, r, "accent", MIDDLE, tone)


def log_gable_x(part, x0, x1, z, ye, yr, r=0.22, level=MIDDLE):
    span = (x1 - x0) * 0.5
    xm = (x0 + x1) * 0.5
    y = ye + r * 0.65
    while y < yr - r * 1.4:
        frac = max(0.0, 1.0 - (y + r * 1.15 - ye) / max(yr - ye, 0.01))
        hw = span * frac - 0.12
        if hw > 0.25:
            tone = times((0.52, 0.42, 0.31), part.rng.uniform(0.8, 1.1))
            part.log_x(xm - hw, xm + hw, y, z, r, "accent", level, tone)
        y += r * 1.65


def log_gable_z(part, x, z0, z1, ye, yr, r=0.22, level=MIDDLE):
    span = (z1 - z0) * 0.5
    zm = (z0 + z1) * 0.5
    y = ye + r * 0.65
    while y < yr - r * 1.4:
        frac = max(0.0, 1.0 - (y + r * 1.15 - ye) / max(yr - ye, 0.01))
        hd = span * frac - 0.12
        if hd > 0.25:
            tone = times((0.5, 0.4, 0.29), part.rng.uniform(0.8, 1.1))
            part.log_z(x, y, zm - hd, zm + hd, r, "accent", level, tone)
        y += r * 1.65


def gable_roof_x(part, x0, x1, z0, z1, ye, yr, over_x=0.55, over_z=0.55, boards=16, gable_logs=True, detail=MIDDLE):
    zm = (z0 + z1) * 0.5
    t = 0.14
    for sz in (-1, 1):
        ze = z0 - over_z if sz < 0 else z1 + over_z
        pts = [
            (x0 - over_x, ye - t, ze), (x1 + over_x, ye - t, ze), (x1 + over_x, yr - t, zm), (x0 - over_x, yr - t, zm),
            (x0 - over_x, ye, ze), (x1 + over_x, ye, ze), (x1 + over_x, yr, zm), (x0 - over_x, yr, zm),
        ]
        if sz < 0:
            pts = [pts[0], pts[1], pts[2], pts[3], pts[4], pts[5], pts[6], pts[7]]
        part.solid(pts, HEXA, "trim", CORE, (0.36, 0.29, 0.22))
        step = (x1 - x0 + 2 * over_x) / boards
        for i in range(boards):
            bx0 = x0 - over_x + i * step + 0.02
            bx1 = bx0 + step - 0.04
            dy = part.rng.uniform(0.01, 0.055)
            tone = times((0.4, 0.32, 0.24), part.rng.uniform(0.76, 1.12))
            part.solid([
                (bx0, ye + dy, ze), (bx1, ye + dy, ze), (bx1, yr + dy, zm), (bx0, yr + dy, zm),
                (bx0, ye + dy + 0.05, ze), (bx1, ye + dy + 0.05, ze), (bx1, yr + dy + 0.05, zm), (bx0, yr + dy + 0.05, zm),
            ], HEXA, "trim", detail, tone)
    for gx in (x0, x1):
        inset = 0.16 if gable_logs else 0.0
        gx0, gx1 = (gx + inset, gx + inset + 0.22) if gx == x0 else (gx - inset - 0.22, gx - inset)
        pts = [(gx0, ye, z0), (gx0, ye, z1), (gx0, yr, zm), (gx1, ye, z0), (gx1, ye, z1), (gx1, yr, zm)]
        part.solid(pts, ((0, 1, 2), (3, 5, 4), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)), "accent", CORE, (0.36, 0.28, 0.2))
        if gable_logs:
            log_gable_z(part, gx, z0, z1, ye, yr, r=0.22, level=detail)


def gable_roof_z(part, x0, x1, z0, z1, ye, yr, over_x=0.5, over_z=0.5, boards=9, gable_logs=True, detail=MIDDLE):
    xm = (x0 + x1) * 0.5
    t = 0.14
    for sx in (-1, 1):
        xe = x0 - over_x if sx < 0 else x1 + over_x
        pts = [
            (xe, ye - t, z0 - over_z), (xm, yr - t, z0 - over_z), (xm, yr - t, z1 + over_z), (xe, ye - t, z1 + over_z),
            (xe, ye, z0 - over_z), (xm, yr, z0 - over_z), (xm, yr, z1 + over_z), (xe, ye, z1 + over_z),
        ]
        part.solid(pts, HEXA, "trim", CORE, (0.36, 0.29, 0.22))
        step = (z1 - z0 + 2 * over_z) / boards
        for i in range(boards):
            bz0 = z0 - over_z + i * step + 0.02
            bz1 = bz0 + step - 0.04
            dy = part.rng.uniform(0.01, 0.055)
            tone = times((0.4, 0.32, 0.24), part.rng.uniform(0.76, 1.12))
            part.solid([
                (xe, ye + dy, bz0), (xm, yr + dy, bz0), (xm, yr + dy, bz1), (xe, ye + dy, bz1),
                (xe, ye + dy + 0.05, bz0), (xm, yr + dy + 0.05, bz0), (xm, yr + dy + 0.05, bz1), (xe, ye + dy + 0.05, bz1),
            ], HEXA, "trim", detail, tone)
    inset = 0.16 if gable_logs else 0.0
    pts = [(x0, ye, z0 + inset), (x1, ye, z0 + inset), (xm, yr, z0 + inset), (x0, ye, z0 + inset + 0.22), (x1, ye, z0 + inset + 0.22), (xm, yr, z0 + inset + 0.22)]
    part.solid(pts, ((0, 1, 2), (3, 5, 4), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)), "accent", CORE, (0.36, 0.28, 0.2))
    if gable_logs:
        log_gable_x(part, x0, x1, z0, ye, yr, r=0.22, level=detail)


def build_beorn_hall(part):
    ye = 2.45
    yr_main = 5.45
    yr_wing = 4.55

    part.box((-6.54, 0.0, 0.51), (6.54, ye - 0.06, 4.19), "accent", CORE, (0.36, 0.28, 0.2))
    part.box((-6.54, 0.0, -3.19), (-3.31, ye - 0.06, 0.55), "accent", CORE, (0.36, 0.28, 0.2))
    part.box((3.31, 0.0, -3.19), (6.54, ye - 0.06, 0.55), "accent", CORE, (0.36, 0.28, 0.2))

    log_wall_x(part, -6.7, 6.7, 4.35, 0.0, 6)
    log_wall_x(part, -3.15, -0.88, 0.35, 0.0, 6, over=0.05)
    log_wall_x(part, 0.88, 3.15, 0.35, 0.0, 6, over=0.05)
    log_wall_x(part, -6.7, -3.15, -3.35, 0.0, 6)
    log_wall_x(part, 3.15, 6.7, -3.35, 0.0, 6)
    log_wall_z(part, -6.7, -3.35, 4.35, 0.0, 5, over=0.32)
    log_wall_z(part, 6.7, -3.35, 4.35, 0.0, 5, over=0.32)
    log_wall_z(part, -3.15, -3.35, 0.35, 0.0, 5, over=0.32)
    log_wall_z(part, 3.15, -3.35, 0.35, 0.0, 5, over=0.32)

    gable_roof_x(part, -6.7, 6.7, 0.35, 4.35, ye, yr_main, over_x=0.6, over_z=1.15, boards=20, detail=FINE)
    gable_roof_z(part, -6.7, -3.15, -3.35, 1.65, ye, yr_wing, over_x=0.85, over_z=0.55, boards=10, detail=FINE)
    gable_roof_z(part, 3.15, 6.7, -3.35, 1.65, ye, yr_wing, over_x=0.85, over_z=0.55, boards=10, detail=FINE)

    part.box((-1.55, yr_main - 0.15, 1.78), (1.55, yr_main + 0.52, 2.92), "accent", MIDDLE, (0.34, 0.27, 0.2))
    part.box((-1.3, yr_main + 0.05, 1.72), (1.3, yr_main + 0.42, 2.98), "body", MIDDLE, (0.08, 0.07, 0.06))
    for lx in (-0.65, 0.0, 0.65):
        part.box((lx - 0.05, yr_main + 0.02, 1.7), (lx + 0.05, yr_main + 0.46, 3.0), "accent", FINE, (0.36, 0.28, 0.2))
    gable_roof_x(part, -1.65, 1.65, 1.72, 2.98, yr_main + 0.48, yr_main + 1.02, over_x=0.25, over_z=0.24, boards=6, gable_logs=False, detail=FINE)

    part.box((-3.15, 0.0, -0.78), (3.15, 0.26, 0.42), "accent", CORE, (0.44, 0.35, 0.25))
    part.box((-3.15, 0.0, -2.95), (-2.12, 0.26, -0.72), "accent", MIDDLE, (0.44, 0.35, 0.25))
    part.box((2.12, 0.0, -2.95), (3.15, 0.26, -0.72), "accent", MIDDLE, (0.44, 0.35, 0.25))
    part.box((-1.05, 0.0, -1.05), (1.05, 0.13, -0.75), "accent", FINE, (0.42, 0.33, 0.24))

    for px in (-2.2, -0.95, 0.95, 2.2):
        part.post_y(px, -0.72, 0.2, ye + 0.18, 0.14, "accent", MIDDLE, (0.4, 0.31, 0.22))
    for pz in (-1.85, -2.9):
        part.post_y(-2.2, pz, 0.2, ye + 0.18, 0.14, "accent", MIDDLE, (0.4, 0.31, 0.22))
        part.post_y(2.2, pz, 0.2, ye + 0.18, 0.14, "accent", MIDDLE, (0.4, 0.31, 0.22))

    part.box((-0.78, 0.26, 0.18), (0.78, 2.15, 0.42), "body", MIDDLE, (0.16, 0.12, 0.09))
    part.box((-0.96, 2.12, 0.12), (0.96, 2.38, 0.46), "accent", MIDDLE, (0.36, 0.28, 0.2))

    for x0, x1 in ((-3.25, -1.15), (1.15, 3.25)):
        part.box((x0, 0.0, -3.28), (x1, 0.96, -3.12), "accent", MIDDLE, (0.45, 0.36, 0.26))
    for px in (-3.2, -1.2, 1.2, 3.2):
        part.post_y(px, -3.2, 0.0, 1.16, 0.13, "accent", MIDDLE, (0.38, 0.3, 0.21))

    part.post_y(0.0, -2.05, 0.0, 0.78, 0.36, "accent", MIDDLE, (0.42, 0.32, 0.22))

    part.box((-4.2, 0.0, 4.35), (4.2, 0.26, 5.75), "accent", MIDDLE, (0.44, 0.35, 0.25))
    part.box((-1.3, 0.0, 5.72), (1.3, 0.13, 6.08), "accent", FINE, (0.42, 0.33, 0.24))
    for px in (-3.9, -1.95, 0.0, 1.95, 3.9):
        part.post_y(px, 5.58, 0.2, ye - 0.38, 0.15, "accent", MIDDLE, (0.4, 0.31, 0.22))
    part.box((-0.62, 0.26, 4.3), (0.62, 1.95, 4.52), "body", MIDDLE, (0.16, 0.12, 0.09))
    part.solid([
        (-4.5, ye - 0.1, 4.3), (4.5, ye - 0.1, 4.3), (4.5, ye - 0.55, 5.95), (-4.5, ye - 0.55, 5.95),
        (-4.5, ye + 0.06, 4.3), (4.5, ye + 0.06, 4.3), (4.5, ye - 0.39, 5.95), (-4.5, ye - 0.39, 5.95),
    ], HEXA, "trim", CORE, (0.36, 0.29, 0.22))


def build_beorn_granary(part):
    hw, hd, ye, yr = 2.6, 2.6, 4.2, 6.2
    part.box((-hw + 0.18, 0.0, -hd + 0.18), (hw - 0.18, ye - 0.06, hd - 0.18), "accent", CORE, (0.36, 0.28, 0.2))
    log_wall_x(part, -hw, hw, -hd, 0.0, 10, r=0.24, over=0.32)
    log_wall_x(part, -hw, hw, hd, 0.0, 10, r=0.24, over=0.32)
    log_wall_z(part, -hw, -hd, hd, 0.0, 9, r=0.24, over=0.28)
    log_wall_z(part, hw, -hd, hd, 0.0, 9, r=0.24, over=0.28)
    gable_roof_x(part, -hw, hw, -hd, hd, ye, yr, over_x=0.55, over_z=0.55, boards=10)


def build_beorn_outbuilding(part, roof_mat):
    hw, hd, ye, yr = 2.8, 2.1, 2.25, 4.15
    part.box((-hw + 0.18, 0.0, -hd + 0.18), (hw - 0.18, ye - 0.06, hd - 0.18), "accent", CORE, (0.36, 0.28, 0.2))
    log_wall_x(part, -hw, hw, -hd, 0.0, 6, r=0.22, over=0.28)
    log_wall_x(part, -hw, hw, hd, 0.0, 6, r=0.22, over=0.28)
    log_wall_z(part, -hw, -hd, hd, 0.0, 5, r=0.22, over=0.24)
    log_wall_z(part, hw, -hd, hd, 0.0, 5, r=0.22, over=0.24)
    if roof_mat == "thatch":
        t = 0.26
        for sz in (-1, 1):
            ze = -hd - 0.52 if sz < 0 else hd + 0.52
            part.solid([
                (-hw - 0.5, ye - t, ze), (hw + 0.5, ye - t, ze), (hw + 0.5, yr - t, 0.0), (-hw - 0.5, yr - t, 0.0),
                (-hw - 0.5, ye, ze), (hw + 0.5, ye, ze), (hw + 0.5, yr, 0.0), (-hw - 0.5, yr, 0.0),
            ], HEXA, "body", CORE, (0.68, 0.6, 0.42))
        for gx in (-hw, hw):
            gx0, gx1 = (gx + 0.16, gx + 0.36) if gx < 0 else (gx - 0.36, gx - 0.16)
            part.solid([(gx0, ye, -hd), (gx0, ye, hd), (gx0, yr, 0.0), (gx1, ye, -hd), (gx1, ye, hd), (gx1, yr, 0.0)],
                       ((0, 1, 2), (3, 5, 4), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)), "accent", CORE, (0.36, 0.28, 0.2))
            log_gable_z(part, gx, -hd, hd, ye, yr, r=0.20)
    else:
        gable_roof_x(part, -hw, hw, -hd, hd, ye, yr, over_x=0.5, over_z=0.5, boards=10)


def export(part, out_path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = bpy.data.meshes.new(part.name)
    mesh.from_pydata([(v[0], -v[2], v[1]) for v in part.verts], [], part.faces)
    for name in part.names:
        mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
    uv_layer = mesh.uv_layers.new(name="UVMap")
    col_layer = mesh.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for poly, sl, uvs, tones, lvl in zip(mesh.polygons, part.slots, part.uvs, part.tones, part.levels, strict=True):
        poly.material_index = sl
        for loop, uv, tone in zip(poly.loop_indices, uvs, tones, strict=True):
            uv_layer.data[loop].uv = uv
            col_layer.data[loop].color = (*tone, lvl)
    obj = bpy.data.objects.new(part.name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35.0))
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_active_vertex_color_when_no_material=True,
        export_animations=False,
    )
    counts = [sum(len(f) - 2 for f, held in zip(part.faces, part.levels, strict=True) if held >= least) for least in (FINE, MIDDLE, CORE)]
    print(f"beorn_hall: {part.name} near={counts[0]} mid={counts[1]} far={counts[2]} triangles")
    assert counts[2] <= 300, f"far {counts[2]} > 300"


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models Beorn's Hall (Look A) and farmstead outbuildings in assets/house_parts/vale_village")
    parser.add_argument("--out-dir", default=str(ROOT / "assets" / "house_parts" / "vale_village"))
    args = parser.parse_args(argv)
    out_dir = Path(args.out_dir)

    p_hall = Part("beorn-hall", 9706)
    build_beorn_hall(p_hall)
    export(p_hall, out_dir / "beorn-hall.glb")

    p_gran = Part("beorn-granary", 9704)
    build_beorn_granary(p_gran)
    export(p_gran, out_dir / "beorn-granary.glb")

    p_thatch = Part("beorn-outbuilding-thatch", 9703)
    build_beorn_outbuilding(p_thatch, "thatch")
    export(p_thatch, out_dir / "beorn-outbuilding-thatch.glb")

    p_boards = Part("beorn-outbuilding-boards", 97031)
    build_beorn_outbuilding(p_boards, "boards")
    export(p_boards, out_dir / "beorn-outbuilding-boards.glb")


if __name__ == "__main__":
    main()
