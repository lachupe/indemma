from __future__ import annotations

import argparse
import math
import os
import random
from pathlib import Path

import numpy as np
from PIL import Image

from tools.blender.drawn_leaves import Canvas, mixed, oval_leaf, spot, toned
from tools.house_lab import part_mesh
from tools.house_lab.lorien_parts import TREE, TREE_AXIS

GOLD, PALE, GREEN, TWIG = (0.83, 0.69, 0.24), (0.9, 0.81, 0.42), (0.56, 0.6, 0.26), (0.5, 0.48, 0.42)
VIEWS, COLUMNS, WIDE, HIGH, FINE = 8, 4, 256, 320, 2
SPAN, TALL, TILT = 23.0, 30.6, math.radians(12.0)


def spray(rng, side=512):
    canvas = Canvas(side, side)
    line = [(side / 2 + 26 * math.sin(2.4 * i / 8 + rng.uniform(-0.1, 0.1)), side * 0.9 * i / 8) for i in range(9)]
    twigs = 11
    for i in range(twigs):
        share = 0.04 + 0.86 * i / twigs
        at, turn = spot(line, share)
        way = 1 if i % 2 else -1
        out = turn + way * rng.uniform(0.75, 1.15)
        long = side * 0.37 * math.sin(math.pi * (0.24 + 0.7 * share)) * rng.uniform(0.85, 1.1)
        tip = (at[0] + math.sin(out) * long, at[1] + math.cos(out) * long)
        canvas.line([at, tip], 3.5, TWIG)
        for k in range(5):
            along = (k + 0.7) / 5
            foot = (at[0] + (tip[0] - at[0]) * along, at[1] + (tip[1] - at[1]) * along)
            leaf = mixed(mixed(GOLD, PALE, rng.random()), GREEN, 0.75 * rng.random() ** 2)
            canvas.paint(foot, out + (0.95 if k % 2 else -0.95) * rng.uniform(0.7, 1.1) * (0.35 if k == 4 else 1.0), rng.uniform(66, 92), oval_leaf(toned(rng, leaf, 0.09), 0.27, 1))
    canvas.line(line, 6, TWIG)
    canvas.paint(line[-2], 0.1, 88, oval_leaf(PALE, 0.27, 1))
    return canvas.done()


def leaves():
    rng = random.Random(1224)
    cells = [spray(rng) for _ in range(4)]
    return np.vstack([np.hstack(cells[:2]), np.hstack(cells[2:])])


def seen(points, normals, coords, faces, picture, turn):
    wide, high = WIDE * FINE, HIGH * FINE
    c, s = math.cos(turn), math.sin(turn)
    about = np.array(((c, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, c)))
    p, n = points @ about.T, normals @ about.T
    x = (p[:, 0] / SPAN + 0.5) * wide
    y = (1.0 - (p[:, 1] - 0.18 * p[:, 2] * math.tan(TILT)) / TALL) * high
    depth = p[:, 2] + p[:, 1] * math.tan(TILT)
    near = np.full((high, wide), -1e9)
    colour, facing = np.zeros((high, wide, 3)), np.zeros((high, wide, 3))
    tall, broad = picture.shape[:2]
    for a, b, d in faces:
        xs, ys = x[[a, b, d]], y[[a, b, d]]
        x0, x1 = max(int(xs.min()), 0), min(int(xs.max()) + 2, wide)
        y0, y1 = max(int(ys.min()), 0), min(int(ys.max()) + 2, high)
        area = (xs[1] - xs[0]) * (ys[2] - ys[0]) - (xs[2] - xs[0]) * (ys[1] - ys[0])
        if x1 <= x0 or y1 <= y0 or abs(area) < 1e-9:
            continue
        px, py = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        v = ((px - xs[0]) * (ys[2] - ys[0]) - (xs[2] - xs[0]) * (py - ys[0])) / area
        w = ((xs[1] - xs[0]) * (py - ys[0]) - (px - xs[0]) * (ys[1] - ys[0])) / area
        u = 1.0 - v - w
        z = u * depth[a] + v * depth[b] + w * depth[d]
        window = np.s_[y0:y1, x0:x1]
        mask = (u >= -1e-6) & (v >= -1e-6) & (w >= -1e-6) & (z > near[window])
        if not mask.any():
            continue
        u, v, w = u[mask][:, None], v[mask][:, None], w[mask][:, None]
        uv = u * coords[a] + v * coords[b] + w * coords[d]
        normal = u * n[a] + v * n[b] + w * n[d]
        near[window][mask] = z[mask]
        colour[window][mask] = picture[(uv[:, 1] % 1.0 * tall).astype(int) % tall, (uv[:, 0] % 1.0 * broad).astype(int) % broad]
        facing[window][mask] = np.where(normal[:, 2:3] < -0.2, -normal, normal)
    full = near > -1e8
    blocked = np.zeros((high, wide))
    for reach in (6, 14, 28):
        for way in range(8):
            dx, dy = round(reach * math.cos(way * math.pi / 4)), round(reach * math.sin(way * math.pi / 4))
            other = np.roll(near, (dy, dx), (0, 1))
            blocked += np.clip((other - near) / 3.0 - 0.15, 0.0, 1.0) * full / 24.0
    colour *= (1.0 - 0.75 * blocked)[..., None]
    shape = (HIGH, FINE, WIDE, FINE)
    alpha = full.reshape(shape).mean((1, 3))
    share = np.maximum(alpha, 1e-3)[..., None]
    colour = (colour * full[..., None]).reshape(*shape, 3).mean((1, 3)) / share
    facing = (facing * full[..., None]).reshape(*shape, 3).mean((1, 3)) / share
    plain = colour[alpha > 0.5].mean(0)
    colour = np.where((alpha > 0.02)[..., None], colour, plain)
    facing = np.where((alpha > 0.02)[..., None], facing, (0.0, 0.5, 0.8))
    facing /= np.maximum(np.linalg.norm(facing, axis=2), 1e-6)[..., None]
    return np.dstack([colour, alpha]), facing * 0.5 + 0.5


def trees():
    whole = part_mesh.read(TREE)[0]
    points = whole["vertices"].astype(float) - np.array((TREE_AXIS[0], 0.0, TREE_AXIS[1]))
    picture = np.asarray(Image.open(TREE.with_name("Tree_Mallorn_Image_0.jpg")).convert("RGB")) / 255.0
    done = [seen(points, whole["normals"].astype(float), whole["coords"].astype(float), whole["triangles"], picture, math.tau * k / VIEWS) for k in range(VIEWS)]
    return [np.vstack([np.hstack([d[kind] for d in done[row * COLUMNS:(row + 1) * COLUMNS]]) for row in range(VIEWS // COLUMNS)]) for kind in (0, 1)]


def main():
    parser = argparse.ArgumentParser(description="Draws the leaf sprays of the mallorn and takes the pictures of the far mallorns from the installed tree (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    colour, facing = trees()
    for name, pixels in (("mallorn-leaves", leaves()), ("mallorn-far", colour), ("mallorn-far-normal", facing)):
        Image.fromarray((np.clip(pixels, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)).save(Path(args.out) / (name + ".png"), optimize=True)


if __name__ == "__main__":
    main()
