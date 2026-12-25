import argparse
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dwarven_causeway as C  # noqa: E402

SIDE = 512
WALL = 1.2
SNAP = 0.85
ROOT, TIP = Vector((-0.6, 1.45, 0.65)), Vector((2.35, -3.15, 1.2))
TALL, THICK = 1.22, 0.62
LEVELS = {"": (40, 18, 13), "_LOD1": (16, 9, 13), "_LOD2": (7, 7, 13)}
HIDDEN_SIDE = 0.35
PICKED = [(0.36, 1.2, 0.5, 0.5), (0.44, 3.0, 0.5, 0.34), (0.5, 1.9, 0.34, 0.34), (0.56, 0.2, 0.42, 0.3), (0.61, 1.45, 0.3, 0.34),
          (0.66, 4.6, 0.4, 0.34), (0.7, 2.6, 0.28, 0.22), (0.77, 1.5, 0.22, 0.2), (0.82, 5.0, 0.2, 0.16), (0.3, 0.2, 0.36, 0.26), (0.47, 4.9, 0.36, 0.3)]
WALL_STONE = (0.4, 0.335, 0.27)


def frame():
    along = (TIP - ROOT).normalized()
    across = along.cross(Vector((0, 0, 1))).normalized()
    return along, across, across.cross(along)


def surface(share, angle):
    along, across, up = frame()
    middle = ROOT.lerp(TIP, share) + up * 0.1 * math.sin(share * math.pi)
    size = max(0.015, 1.0 - share ** 1.55) * (1.0 + 0.3 * math.exp(-share * 9.0))
    c, s = math.cos(angle), math.sin(angle)
    edge = (abs(c) ** 1.15 + abs(s) ** 1.15) ** (-1 / 1.15)
    aim = across * c * edge * THICK + up * s * edge * TALL
    at = middle + aim * size
    rough = 0.17 * noise.noise(at * 0.9 + Vector((3, 1, 7))) + 0.08 * noise.noise(at * 2.6) + 0.03 * noise.noise(at * 7.0)
    return middle, at + aim.normalized() * rough * min(1.0, size * 1.6)


def point(share, angle):
    middle, at = surface(share, angle)
    cut = 0.0
    for place, turn, wide, deep in PICKED:
        hub = surface(place, turn)[1]
        far = (at - hub).length / wide
        if far < 1.0:
            cut = max(cut, deep * (1.0 - far ** 2.4))
    inward = middle - at
    return at + inward.normalized() * min(cut, inward.length * 0.72), cut


def blade(level):
    rings, around, _ = LEVELS[level]
    rng, faces, tube = random.Random(118675), [], []
    long = (TIP - ROOT).length
    along, across, up = frame()
    snapped = [0.26 * math.sin(2 * math.pi * k / around + 0.5) + rng.uniform(-0.05, 0.05) for k in range(around)]
    for i in range(rings):
        share = SNAP * i / (rings - 1)
        tube.append([point(share, 2 * math.pi * (k + 0.5 * (i % 2)) / around + 0.2) for k in range(around)])
    tube[-1] = [(at + along * snapped[k], 1.0) for k, (at, _) in enumerate(tube[-1])]
    for i in range(rings - 1):
        for k in range(around):
            j = (k + 1) % around
            a, b, c, d = (tube[i][k], i, k), (tube[i][j], i, k + 1), (tube[i + 1][j], i + 1, k + 1), (tube[i + 1][k], i + 1, k)
            for tri in ((a, b, d), (b, c, d)) if i % 2 == 0 else ((a, b, c), (a, c, d)):
                fresh = max(q[0][1] for q in tri) > 0.02
                tone = rng.uniform(0.9, 1.0) if fresh else 0.93
                tones = [tuple(v * tone * (1.0 - 0.3 * max(0.0, 0.16 - q[1] / (rings - 1)) / 0.16) for v in ((1.0, 1.0, 0.98) if fresh else (1.0, 0.97, 0.9))) for q in tri]
                faces.append(([tuple(q[0][0]) for q in tri], [(q[1] / (rings - 1) * long * 0.4, (q[2] + 0.5 * (q[1] % 2)) / around * 1.6) for q in tri], tones, not fresh))
    hub = sum((q[0] for q in tube[-1]), Vector()) / around - along * 0.04
    for k in range(around):
        tri = [tube[-1][k][0], tube[-1][(k + 1) % around][0], hub]
        faces.append(([tuple(p) for p in tri], [(p.x * 0.4, p.z * 0.4) for p in tri], [(rng.uniform(0.88, 1.0),) * 3] * 3, None))
    if level:
        base = sum((q[0] for q in tube[0]), Vector()) / around
        for k in range(around):
            tri = [tube[0][(k + 1) % around][0], tube[0][k][0], base]
            faces.append(([tuple(p) for p in tri], [(p.x * 0.4, p.z * 0.4) for p in tri], [(0.5,) * 3] * 3, None))
    return faces


def socket(level):
    count = LEVELS[level][2]
    if not count:
        return []
    rng, faces = random.Random("socket"), []
    share = (ROOT.y - WALL) / (ROOT.y - TIP.y)
    middle = ROOT.lerp(TIP, share)
    for ring, (near, far, lift) in enumerate(((0.9, 1.22, 0.36), (1.25, 1.55, 0.16))):
        cuts = sorted((k + rng.uniform(-0.3, 0.3)) / count * 2 * math.pi + ring * 0.25 for k in range(count))
        for k in range(count):
            a, b = cuts[k] + 0.035, (cuts[(k + 1) % count] + (2 * math.pi if k == count - 1 else 0)) - 0.035
            if ring and rng.random() < 0.4:
                continue
            outer = [far * rng.uniform(0.86, 1.12) for _ in range(2)]
            rise = [lift * rng.uniform(0.6, 1.2) for _ in range(2)]
            rim = [0.05 * rng.uniform(0.4, 1.3) for _ in range(2)]
            front = [(near, a, rise[0]), (near, b, rise[1]), (outer[1], b, rim[1]), (outer[0], a, rim[0])]
            spots = [(middle.x + math.cos(t) * r * THICK * 1.35, WALL - up, middle.z + math.sin(t) * r * TALL * 1.05) for r, t, up in front]
            if max(p[2] for p in spots) < 0.05:
                continue
            tone = rng.uniform(0.75, 1.1)
            paint = tuple(v * tone for v in WALL_STONE)
            dark = tuple(v * 0.45 for v in paint)
            shift = (rng.random(), rng.random())
            stone = []
            stone.append((spots, [(p[0] * 0.4 + shift[0], p[2] * 0.4 + shift[1]) for p in spots], [paint] * 4, False))
            back = [(p[0], WALL + HIDDEN_SIDE, p[2]) for p in spots]
            if level:
                stone.append((back, [(p[0] * 0.4, p[2] * 0.4) for p in back], [dark] * 4, False))
            for m in range(4):
                n = (m + 1) % 4
                quad = [spots[m], back[m], back[n], spots[n]]
                stone.append((quad, [(p[0] * 0.4 + p[1] * 0.4, p[2] * 0.4) for p in quad], [dark] * 4, False))
            core = sum((Vector(p) for p in spots + back), Vector()) / 8
            for corners, uv, tones, soft in stone:
                p = [Vector(c) for c in corners]
                facing = (p[1] - p[0]).cross(p[2] - p[0]).dot(sum(p, Vector()) / 4 - core)
                faces.append((corners[::-1], uv[::-1], tones[::-1], soft) if facing < 0 else (corners, uv, tones, soft))
    return faces


def outward(faces):
    along, turned = frame()[0], []
    for corners, uv, tones, soft in faces:
        p = [Vector(c) for c in corners]
        middle = sum(p, Vector()) / len(p)
        away = middle - ROOT - along * (middle - ROOT).dot(along) if soft is not None else along
        turned.append((corners[::-1], uv[::-1], tones[::-1], soft) if (p[1] - p[0]).cross(p[2] - p[0]).dot(away) < 0 else (corners, uv, tones, soft))
    return turned


def closed(faces):
    """The faces of a body without a hole, all turned out together: a face by itself can lie in a picked hollow and look inward."""
    volume = sum(Vector(c[0]).dot(Vector(c[1]).cross(Vector(c[2]))) for c, _, _, _ in faces)
    return faces if volume > 0 else [(c[::-1], uv[::-1], tones[::-1], soft) for c, uv, tones, soft in faces]


def thirds(faces):
    return [([corners[m] for m in pick], [uv[m] for m in pick], [tones[m] for m in pick], soft)
            for corners, uv, tones, soft in faces for pick in ((0, n, n + 1) for n in range(1, len(corners) - 1))]


def picture(folder):
    rng = np.random.default_rng(118675)
    warp = C.cloud(rng, SIDE, SIDE, 64, 6) * 26
    yy, xx = np.mgrid[0:SIDE, 0:SIDE]
    broad = C.cloud(rng, SIDE, SIDE, 64, 5)
    fine = C.cloud(rng, SIDE, SIDE, 8, 2)
    grain = rng.normal(0, 1, (SIDE, SIDE))
    waves = np.abs(np.sin((xx + yy * 0.35 * 2 + warp) * 2 * math.pi / 256))
    veins = np.clip(1.0 - waves * 14.0, 0, 1) * np.clip(broad + 0.6, 0, 1)
    value = 0.93 + 0.03 * broad + 0.02 * fine + 0.012 * grain - 0.16 * C.smooth(veins, 1)
    colour = value[..., None] * np.array((1.0, 0.972, 0.905)) + C.smooth(veins, 2)[..., None] * np.array((0.05, 0.025, -0.02))
    relief = broad * 2.0 + fine * 2.2 + C.smooth(grain, 1) * 1.4 - veins * 4.0
    dy, dx = (np.roll(relief, -1, 0) - np.roll(relief, 1, 0)) / 2, (np.roll(relief, -1, 1) - np.roll(relief, 1, 1)) / 2
    bump = np.stack([-dx, dy, np.full_like(dx, 3.2)], 2)
    C.saved(os.path.join(folder, "white-rock_stone.jpg"), np.clip(colour, 0, 1), False)
    C.saved(os.path.join(folder, "white-rock_relief.jpg"), bump / np.linalg.norm(bump, axis=2, keepdims=True) * 0.5 + 0.5, True)


def shown(folder):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples, scene.cycles.use_denoising = 24, True
    scene.render.threads_mode, scene.render.threads = "FIXED", 6
    scene.render.resolution_x, scene.render.resolution_y = 1000, 700
    scene.view_settings.exposure = 0.6
    scene.world = bpy.data.worlds.new("dark")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.05, 0.055, 1)
    plain = bpy.data.materials.new("wall")
    plain.use_nodes = True
    plain.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.13, 0.1, 0.07, 1)
    for size, at in (((16, 0.6, 5), (0, WALL + 0.3, 2.5)), ((16, 1.0, 14), (0, 1.15, -7.05)), ((16, 4, 14), (0, -5.0, -7.0))):
        bpy.ops.mesh.primitive_cube_add(size=1, location=at)
        bpy.context.object.scale = size
        bpy.context.object.data.materials.append(plain)
    for at, power, tone in (((0.8, -0.9, 3.0), 90, (1.0, 0.93, 0.8)), ((-3, -6, 2.4), 260, (1.0, 0.72, 0.42))):
        lamp = bpy.data.lights.new("lamp", "POINT")
        lamp.energy, lamp.color, lamp.shadow_soft_size = power, tone, 0.4
        thing = bpy.data.objects.new("lamp", lamp)
        thing.location = at
        scene.collection.objects.link(thing)
    C.view("rock-deck", folder, (5.5, -5.0, 1.75), (1.2, -1.5, 0.9), 32.0)
    C.view("rock-front", folder, (-3.4, -6.4, 1.75), (0.3, 0.0, 0.8), 26.0)
    C.view("rock-play", folder, (13, -9.0, 14), (1.0, -1.0, 0.5), 40.0)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the great white rock of 118675 that juts from the wall like a sword, picked by hands, in cracked wall stone")
    parser.add_argument("--out", required=True)
    parser.add_argument("--pictures", default="")
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    picture(args.out)
    pale = C.material_of("white-rock", args.out, "white-rock_stone.jpg", "white-rock_relief.jpg")
    for level in reversed(LEVELS):
        made = C.made_object("white-rock" + level, thirds((closed if level else outward)(blade(level)) + socket(level)), pale)
        made.select_set(True)
        bpy.context.view_layer.objects.active = made
        path = os.path.join(args.out, made.name + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True, use_selection=True, export_image_format="JPEG", export_animations=False, export_tangents=True, export_vertex_color="ACTIVE")
        C.outside(path, ["white-rock_relief.jpg" if "relief" in held else "white-rock_stone.jpg" for held in C.pictures_of(path)])
        if level:
            bpy.data.objects.remove(made)
    if args.pictures:
        os.makedirs(args.pictures, exist_ok=True)
        shown(args.pictures)


if __name__ == "__main__":
    main()
