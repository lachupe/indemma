from __future__ import annotations

import argparse
import json
import math
from itertools import pairwise
from pathlib import Path

from tools.house_lab import forts
from tools.house_lab.watchtowers import CORE, DARK, FINE, MIDDLE, Mesh, courses, grey, wall

TETRA = ((0, 1, 2), (0, 3, 1), (0, 2, 3), (3, 2, 1))
STEM, BRIAR, THORN = (0.33, 0.21, 0.13), (0.2, 0.14, 0.1), (0.27, 0.2, 0.14)


def basalt(rng):
    return grey(rng.uniform(0.55, 0.96), rng.uniform(0.01, 0.07))


def shaft(mesh, shape):
    half, front, rear = shape["body"] / 2, shape["front"], shape["rear"]
    door, slit, deck = shape["door"], shape["slit"], shape["deck"]
    foot, head = door["y"], door["y"] + door["tall"]
    sill, lintel = slit["sill"], slit["sill"] + slit["tall"]
    centre, deep = (front + rear) / 2, (rear - front) / 2

    def face(turn):
        def at(s, y, d):
            share = max(0.0, y - head) / (deck - head)
            span, reach = (half, deep) if turn % 2 == 0 else (deep, half)
            u = s * (1 - shape["batter"] * share / span)
            v = reach + d - shape["batter"] * share
            x, z = ((u, -v), (v, u), (-u, v), (-v, -u))[turn]
            return x + share * shape["lean"], y, z + centre
        return at

    for side in range(4):
        skin, w = face(side), deep if side % 2 else half
        sections = [(0.0, deck, 0.0)]
        if side == 0:
            sections = [(0.0, foot, 0.0), (foot, head, door["wide"] / 2), (head, sill, 0.0),
                        (sill, lintel, slit["wide"] / 2), (lintel, deck, 0.0)]
        for low, high, hole in sections:
            for a, b in ((-w, -hole), (hole, w)) if hole else ((-w, w),):
                mesh.block(skin, (a, b), (low, high), (-0.38, -0.02), grey(0.39), level=CORE)
                courses(mesh, skin, a, b, low, high, 0.32, 0.79, basalt, proud=0.039, joint=0.009)
        for low, high, proud in ((0.04, 0.32, 0.086), (3.74, 3.93, 0.1), (7.68, 7.83, 0.12), (8.04, deck, 0.16)):
            mesh.block(skin, (-w - 0.04, w + 0.04), (low, high), (-0.1, proud), grey(0.74), "trim", CORE)
        for s in (-0.9, -0.45, 0, 0.45, 0.9):
            mesh.block(skin, (s * w - 0.11, s * w + 0.11), (7.84, 8.06), (-0.04, 0.13), grey(0.9), "trim", MIDDLE, 0.022)
    south = face(0)
    width = slit["wide"] / 2
    mesh.block(south, (-width - 0.05, width + 0.05), (sill - 0.06, lintel + 0.06), (-0.41, -0.33), DARK, "body", CORE)
    for sign in (-1, 1):
        mesh.block(south, sorted((sign * width, sign * (width + 0.17))), (sill, lintel), (-0.14, 0.1), grey(0.82), "trim", CORE)
    for y in (sill - 0.16, lintel):
        mesh.block(south, (-width - 0.25, width + 0.25), (y, y + 0.16), (-0.03, 0.19), grey(0.94), "trim", CORE)
    for y in (foot - 0.18, head + 0.03):
        mesh.box((-1.95, y, -0.86), (1.95, y + 0.18, 2.2), grey(0.22), level=CORE)
    mesh.box((-1.94, foot, 1.91), (1.94, head + 0.07, 2.12), DARK, level=CORE)
    return face


def threshold(mesh, shape, skin):
    door, steps = shape["door"], shape["steps"]
    half, top = door["wide"] / 2, door["y"] + door["tall"]
    low = -shape["across"] / 2
    for i in range(steps):
        high = door["y"] * (i + 1) / steps
        wide, edge = half + 0.37 - 0.04 * i, low + i * shape["tread"]
        mesh.box((-wide, 0.0, edge), (wide, high, shape["front"] + 0.005), grey(0.76 + 0.055 * i), "trim", CORE)
        for side in (-1, 1):
            a, b = sorted((side * (wide - 0.14), side * wide))
            mesh.box((a, high - 0.04, edge + 0.02), (b, high + 0.11, edge + shape["tread"]), grey(0.77), "body", MIDDLE)
    for side in (-1, 1):
        for i in range(7):
            a, b = sorted((side * half, side * (half + (0.32 if i % 2 else 0.42))))
            course = door["tall"] / 7
            mesh.block(skin, (a, b), (door["y"] + i * course, door["y"] + (i + 1) * course - 0.01),
                       (-0.23, 0.2 if i % 2 else 0.16), grey(mesh.rng.uniform(0.71, 0.98)), "trim", CORE, 0.01)
    mesh.block(skin, (-half - 0.44, half + 0.44), (top, top + 0.33), (-0.24, 0.24), grey(0.89), "trim", CORE)
    for x in (-1.36, 0.0, 1.36):
        mesh.block(skin, (x - 0.11, x + 0.11), (top + 0.013, top + 0.42), (0.22, 0.3), grey(0.68), "trim", MIDDLE, 0.022)


def crown(mesh, shape):
    deck, shift, front, rear = shape["deck"], shape["lean"], shape["front"], shape["rear"]
    x, z = shift, (front + rear) / 2
    a, b = shape["body"] / 2 - shape["batter"] + 0.11, (rear - front) / 2 - shape["batter"] + 0.11
    mesh.box((x - a, deck - 0.22, z - b), (x + a, deck + 0.018, z + b), grey(0.79), level=CORE)
    for side, normal in enumerate(((0, -1), (1, 0), (0, 1), (-1, 0))):
        length, out = (a, b) if side % 2 == 0 else (b - 0.35, a)
        face = wall(x + out * normal[0], z + out * normal[1], normal)
        mesh.block(face, (-length, length), (deck, deck + 0.37), (-0.37, 0.0), grey(0.76), level=CORE)
        count = 4 if not side % 2 else 3
        step = 2 * length / count
        for i in range(count):
            s = (i + 0.5) * step - length
            high = deck + mesh.rng.uniform(1.0, 1.28)
            wedge = step * 0.27
            for j in range(3):
                start, end = j / 3, (j + 1) / 3
                block = []
                for t in (start, end):
                    y = deck + 0.37 + t * (high - deck - 0.37)
                    angle = 0.48 * t
                    for u, v in ((-wedge, -0.145), (wedge, -0.145), (wedge, 0.145), (-wedge, 0.145)):
                        block.append(face(s + 0.105 * t + u * math.cos(angle) - v * math.sin(angle), y,
                                          -0.20 + u * math.sin(angle) + v * math.cos(angle) + t * 0.068))
                mesh.solid(block, grey(0.66 + j * 0.11), "trim" if j == 2 else "body", CORE)


def branch(mesh, first, last, size, colour, level):
    x, y, z = first
    u, v, w = last
    length = math.hypot(u - x, v - y)
    if length < 0.001:
        return
    a, b = (y - v) * size / length, (u - x) * size / length
    ends = [(px + s * a, py + s * b, pz + t * size) for px, py, pz in (first, last)
            for s, t in ((1, 1), (-1, 1), (-1, -1), (1, -1))]
    mesh.solid(ends, colour, "accent", level)


def leaves(mesh, skin, spot, size, count, level):
    """Folded ivy leaves fanned over the wall round one joint of a stem."""
    s, y, d = spot
    for i in range(count):
        turn = (i + mesh.rng.uniform(0.1, 0.9)) * math.tau / count
        long = mesh.rng.uniform(0.7, 1.0) * size
        out, up = math.sin(turn), math.cos(turn)
        foot, tip = 0.02, 0.02 + long
        points = [(along * out + wide * up, along * up - wide * out, deep) for along, wide, deep in
                  ((foot, 0.0, 0.03), (foot + 0.38 * long, -0.42 * long, 0.012), (foot + 0.38 * long, 0.42 * long, 0.012), (tip, 0.0, 0.05))]
        light = mesh.rng.uniform(0.75, 1.15)
        mesh.solid([skin(s + a, max(0.01, y + b), d + c) for a, b, c in points],
                   (0.28 * light, 0.38 * light, 0.14 * light), "accent", level, faces=TETRA)


def shoots(mesh, shape, face):
    rng = mesh.rng
    for side in (-1, 1):
        for trail in range(2):
            length = 28 + (8 if side == 1 else 0) - 13 * trail
            skin = face(0 if not trail else (1 if side == 1 else 3))
            line = []
            for i in range(length):
                y = 0.045 + i * 0.17
                along = 1.91 - max(0, y - 3.8) * 0.31 if not trail else -0.89 + 0.29 * math.sin(i * 0.28)
                s = side * (along + 0.13 * math.sin(i * 0.63 + trail * 3) + rng.uniform(-0.06, 0.06))
                line.append((s, y, 0.085 + 0.041 * math.cos(i * 0.72)))
            for i, (start, end) in enumerate(pairwise(line)):
                share = i / length
                branch(mesh, skin(*start), skin(*end), 0.042 - 0.024 * share, STEM, MIDDLE)
                leaves(mesh, skin, end, 0.19 - 0.06 * share, rng.randrange(3, 7), FINE if i % 2 else MIDDLE)
        for depth in (-1.64, -0.42, 0.68, 1.77):
            line = []
            phase = rng.uniform(0.0, math.tau)
            for i in range(rng.randrange(20, 29)):
                theta = i * 0.65 + phase
                r = 0.17 - i * 0.003
                x = side * ((1.96 if depth < shape["front"] else 2.24) + r * math.sin(theta))
                line.append((x, 0.032 + i * 0.044, depth + r * math.cos(theta)))
            for i, (p, q) in enumerate(pairwise(line)):
                branch(mesh, p, q, 0.032, BRIAR, MIDDLE)
                if i % 2:
                    sign = 1 if i % 4 == 1 else -1
                    points = [(p[0] + dx, p[1] + dy, p[2] + dz) for dx, dy, dz in
                              ((0, 0, -0.025), (0, 0, 0.025), (0, 0.057, 0.0), (sign * 0.092, 0.115, -0.05))]
                    mesh.solid(points, THORN, "accent", FINE, faces=TETRA)


def tower(shape):
    mesh = Mesh(shape["file"])
    face = shaft(mesh, shape)
    threshold(mesh, shape, face(0))
    crown(mesh, shape)
    shoots(mesh, shape, face)
    return mesh


def slab(shape):
    door = shape["door"]
    mesh = Mesh("badland-door")
    w, h = door["wide"] / 2, door["tall"] / 2
    mesh.box((-w, -h, -0.08), (w, h, 0.08), grey(0.8), level=CORE)
    for s in (-1, 1):
        a, b = sorted((s * (w - 0.23), s * (w - 0.12)))
        mesh.box((a, -h + 0.1, 0.07), (b, h - 0.1, 0.112), grey(0.9), "trim", MIDDLE)
        a, b = sorted((s * (h - 0.21), s * (h - 0.1)))
        mesh.box((-w + 0.24, a, 0.07), (w - 0.24, b, 0.112), grey(0.9), "trim", MIDDLE)
    mesh.box((-0.92, -0.2, 0.064), (-0.64, 0.18, 0.12), grey(0.67), "accent", CORE)
    for i in range(12):
        pair = [(-0.78 + 0.09 * math.cos(t), -0.075 + 0.11 * math.sin(t), 0.148) for t in (i * math.pi / 6, (i + 1) * math.pi / 6)]
        branch(mesh, *pair, 0.018, grey(1.0), MIDDLE)
    mesh.box((-0.81, -0.012, 0.11), (-0.75, 0.08, 0.17), grey(0.78), "accent", MIDDLE)
    return mesh


def models():
    places = json.loads(forts.PLACES.read_text(encoding="utf-8"))["places"]
    for place in places.values():
        for shape in place["shapes"]:
            if shape["kind"] == "badland_tower":
                yield shape["file"], tower(shape)
                yield Path(shape["door"]["finish"]["file"]).name, slab(shape)


def main():
    parser = argparse.ArgumentParser(description="Build the leaning watchtower and its hinged stone slab.")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    for name, mesh in models():
        path = forts.FOLDER / f"{name}.glb"
        data = mesh.glb(name)
        if args.check:
            if path.read_bytes() != data:
                raise SystemExit(f"{name} needs python3 -m tools.house_lab.badland_tower")
        else:
            path.write_bytes(data)


if __name__ == "__main__":
    main()
