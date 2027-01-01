import argparse
import math
import os
import sys
from itertools import pairwise

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from home_parts import CORE, Home, object_of  # noqa: E402

WIDTH, HEIGHT = 1.2, 2.5
STILE, RAIL = 0.15, 0.17
CORE_Z, FRAME_Z, CARVED_Z, IRON_Z = 0.026, 0.043, 0.05, 0.0595
MID_RAIL = -0.33
DARK, LIT = 0.5, 1.0


class Leaf(Home):
    def relief(self, points, faces, side, surface="oak"):
        start, slot = len(self.verts), self.slot(surface)
        placed = [Vector((x, y, z * side)) for x, y, z, _ in points]
        self.verts += placed
        for face in faces:
            a, b, c = (placed[i] for i in face[:3])
            face = list(face) if (b - a).cross(c - a).z * side > 0 else list(reversed(face))
            self.faces.append([start + i for i in face])
            self.slots.append(slot)
            self.fine.append(CORE)
            self.uvs.append([(placed[i].y, placed[i].x) for i in face])
            self.tones.append([(points[i][3],) * 3 for i in face])

    def stroke(self, path, side, wide, base=CORE_Z, high=CARVED_Z, taper=1.0):
        points, faces, last = [], [], len(path) - 1
        for i, (x, y) in enumerate(path):
            a, b = path[max(i - 1, 0)], path[min(i + 1, last)]
            way = Vector((b[0] - a[0], b[1] - a[1])).normalized()
            size = 1.0 + (taper - 1.0) * i / last
            top = base + (high - base) * (0.55 + 0.45 * size)
            for across, z, tone in ((-1.0, base - 0.002, DARK), (-0.45, top, LIT), (0.45, top, LIT), (1.0, base - 0.002, DARK)):
                reach = across * wide * size / 2
                points.append((x - way.y * reach, y + way.x * reach, z, tone))
        for i in range(last):
            faces += [(i * 4 + k, i * 4 + k + 1, i * 4 + k + 5, i * 4 + k + 4) for k in range(3)]
        self.relief(points, faces, side)

    def boss(self, x, y, radius, side, petals=0, base=CORE_Z, high=CARVED_Z, surface="oak", sides=12):
        count = petals * 2 if petals else sides
        rim = []
        for i in range(count):
            turn = math.tau * i / count
            reach = radius * (0.62 if petals and i % 2 else 1.0)
            rim.append((math.cos(turn) * reach, math.sin(turn) * reach))
        points = [(x + a, y + b, base - 0.002, DARK) for a, b in rim]
        points += [(x + a * 0.7, y + b * 0.7, high, LIT) for a, b in rim]
        points.append((x, y, high - (0.007 if petals else 0.0), 0.7 if petals else LIT))
        faces = [(i, (i + 1) % count, count + (i + 1) % count, count + i) for i in range(count)]
        faces += [(count + i, count + (i + 1) % count, count * 2) for i in range(count)]
        self.relief(points, faces, side, surface)

    def blade(self, root, turn, long, wide, side):
        along, across = Vector((math.cos(turn), math.sin(turn))), Vector((-math.sin(turn), math.cos(turn)))
        rows = ((0.0, 0.14, 0.4), (0.25, 0.42, 0.85), (0.45, 0.36, 1.0), (0.6, 0.5, 0.9), (0.8, 0.26, 0.7), (1.0, 0.0, 0.15))
        points, faces = [], []
        for at, half, rise in rows:
            spot = Vector(root) + along * long * at
            for hand, z, tone in ((-1, -0.002, DARK), (0, (CARVED_Z - CORE_Z) * rise, LIT), (1, -0.002, DARK)):
                p = spot + across * hand * half * wide
                points.append((p.x, p.y, CORE_Z + z, tone))
        for i in range(len(rows) - 1):
            for k in (0, 1):
                a, b, c, d = i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3
                faces += [(a, b, c), (a, c, d)]
        faces = [f for f in faces if len({tuple(points[i][:2]) for i in f}) == 3]
        self.relief(points, faces, side)

    def notch(self, x, y, half, side):
        points = [(x - half, y, FRAME_Z - 0.001, DARK), (x, y - half * 1.35, FRAME_Z - 0.001, DARK), (x + half, y, FRAME_Z - 0.001, DARK),
                  (x, y + half * 1.35, FRAME_Z - 0.001, DARK), (x, y, CARVED_Z, LIT)]
        self.relief(points, [(i, (i + 1) % 4, 4) for i in range(4)], side)


def curl(x, y, radius, start, turns, hand, steps=24):
    return [(x + math.cos(start + hand * math.tau * turns * i / steps) * radius * (1.0 - 0.78 * i / steps),
             y + math.sin(start + hand * math.tau * turns * i / steps) * radius * (1.0 - 0.78 * i / steps)) for i in range(steps + 1)]


def frame(part):
    x, y = WIDTH / 2, HEIGHT / 2
    part.bar((-x + 0.02, -y + 0.02, -CORE_Z), (x - 0.02, y - 0.02, CORE_Z), "oak", "y", CORE, tone=0.62)
    for hand in (-1, 1):
        low, high = sorted((hand * x, hand * (x - STILE)))
        part.bar((low, -y, -FRAME_Z), (high, y, FRAME_Z), "oak", "y", CORE, chamfer=0.008, edges="all")
    for low, high in ((-y, -y + RAIL * 1.3), (MID_RAIL - RAIL / 2, MID_RAIL + RAIL / 2), (y - RAIL, y)):
        part.bar((-x + STILE - 0.004, low, -FRAME_Z + 0.001), (x - STILE + 0.004, high, FRAME_Z - 0.001), "oak", "x", CORE, chamfer=0.008)


def vine(part, side, low, high):
    long, bays = high - low, 4
    sway, bay = 0.075, long / bays

    def stem(y):
        return sway * math.sin((y - low) / bay * math.pi)

    part.stroke([(stem(low + long * i / 40), low + long * i / 40) for i in range(41)], side, 0.042, taper=0.6)
    for i in range(bays):
        hand = -1 if i % 2 == 0 else 1
        y = low + bay * (i + 0.5)
        root = (stem(y - bay * 0.42), y - bay * 0.42)
        x, radius = hand * 0.235, 0.115
        turn = math.radians(-90)
        part.stroke([root, (hand * 0.1, y - bay * 0.41), *curl(x, y, radius, turn, 1.35, hand)], side, 0.03, taper=0.55)
        part.boss(x, y, 0.042, side, petals=6)
        out = 0.0 if hand > 0 else math.pi
        for lift in (-1, 1):
            part.blade((x + hand * 0.07, y + lift * 0.085), out + hand * lift * math.radians(48), 0.12, 0.11, side)
        part.blade((stem(y) - hand * 0.012, y + 0.01), (math.pi - out) + hand * math.radians(-32), 0.24, 0.16, side)
        part.blade((stem(y) - hand * 0.012, y - 0.05), (math.pi - out) + hand * math.radians(38), 0.19, 0.13, side)
        part.blade((stem(y - bay * 0.42) + hand * 0.07, y - bay * 0.4), out + hand * math.radians(58), 0.12, 0.09, side)
    part.blade((stem(high), high - 0.01), math.radians(90), 0.05, 0.06, side)
    part.boss(stem(low), low, 0.04, side, petals=6)


def knot(part, side, low, high):
    y, reach, tall = (low + high) / 2, WIDTH / 2 - STILE - 0.06, (high - low) / 2 - 0.045
    for phase, high in ((0.0, CARVED_Z), (math.pi, CARVED_Z - 0.004)):
        path = [(-reach + 2 * reach * i / 48, y + tall * 0.62 * math.sin(phase + math.tau * 1.5 * i / 48)) for i in range(49)]
        part.stroke(path, side, 0.036, high=high)
    for x in (-reach * 2 / 3, 0.0, reach * 2 / 3):
        part.boss(x, y, 0.062, side, petals=8)
    for x in (-reach / 3, reach / 3):
        for up in (-1, 1):
            part.blade((x, y + up * 0.055), up * math.radians(90), tall - 0.06, 0.12, side)


def moulding(part, side, low, top):
    x = WIDTH / 2 - STILE - 0.016
    corners = [(-x, low + 0.016), (x, low + 0.016), (x, top - 0.016), (-x, top - 0.016)]
    for high, (a, b) in zip((0.038, 0.036, 0.038, 0.036), pairwise([*corners, corners[0]]), strict=True):
        way = (Vector(b) - Vector(a)).normalized() * 0.011
        part.stroke([tuple(Vector(a) - way), tuple(Vector(b) + way)], side, 0.024, high=high)


def ironwork(part, side):
    x, y = -WIDTH / 2 + STILE / 2, MID_RAIL + 0.16
    part.boss(x, y, 0.06, side, base=FRAME_Z, high=0.048, surface="iron", sides=16)
    ring, tube, count = 0.075, 0.009, 20
    points, faces = [], []
    for i in range(count):
        turn = math.tau * i / count
        for reach, z in ((-tube, 0.0475), (-tube * 0.5, IRON_Z - 0.001), (tube * 0.5, IRON_Z - 0.001), (tube, 0.0475)):
            points.append((x + math.cos(turn) * (ring - 0.02 + reach), y - 0.05 + math.sin(turn) * (ring - 0.02 + reach), z, LIT))
        faces += [(i * 4 + k, i * 4 + k + 1, (i + 1) % count * 4 + k + 1, (i + 1) % count * 4 + k) for k in range(3)]
    part.relief(points, faces, side, "iron")
    part.boss(x, y + 0.005, 0.02, side, base=0.047, high=IRON_Z, surface="iron", sides=8)


def carve(part, side):
    top, foot = HEIGHT / 2 - RAIL, -HEIGHT / 2 + RAIL * 1.3
    upper, lower = MID_RAIL + RAIL / 2, MID_RAIL - RAIL / 2
    moulding(part, side, upper, top)
    moulding(part, side, foot, lower)
    vine(part, side, upper + 0.05, top - 0.07)
    knot(part, side, foot, lower)
    for hand in (-1, 1):
        x = hand * (WIDTH - STILE) / 2
        for i in range(25):
            y = -HEIGHT / 2 + 0.09 + i * (HEIGHT - 0.18) / 24
            if hand > 0 or abs(y - MID_RAIL - 0.13) > 0.15:
                part.notch(x, y, 0.032, side)
    for x in (-0.36, -0.18, 0.0, 0.18, 0.36):
        part.boss(x, MID_RAIL, 0.055, side, petals=6, base=FRAME_Z - 0.001)
        part.notch(x, HEIGHT / 2 - RAIL / 2, 0.045, side)
        part.notch(x, -HEIGHT / 2 + RAIL * 0.65, 0.05, side)


def leaf():
    part = Leaf("carved-oak-leaf", 1)
    frame(part)
    for side in (1, -1):
        carve(part, side)
        ironwork(part, side)
    return part


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models one carved oak door leaf, both faces alike, its hinge at +x and its iron ring at -x, "
                                                 "with the materials oak and iron; writes one GLB and prints its triangles")
    parser.add_argument("--out", required=True, help="the GLB to write, assets/doors/carved-oak-leaf.glb")
    args = parser.parse_args(argv)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    part = leaf()
    object_of(part)
    bpy.ops.export_scene.gltf(filepath=args.out, export_format="GLB", export_apply=True, export_yup=True, export_materials="EXPORT",
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_animations=False)
    print("carved_oak_leaf: %d triangles" % part.triangles())


if __name__ == "__main__":
    main()
