#!/usr/bin/env python3
import argparse
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

TILE = 256
LAYERS = 9
ROOT = store_paths.ROOT
OUT_PATH = os.path.join(ROOT, "assets", "render", "palette_detail.png")
STEP = np.array([73856093, 19349663, 83492791], dtype=np.uint32)


def uhash(h):
    h = np.asarray(h, dtype=np.uint32)
    h ^= h >> np.uint32(13)
    h = (h * np.uint32(1274126177)) & np.uint32(0xFFFFFFFF)
    h ^= h >> np.uint32(16)
    return (h & np.uint32(16777215)).astype(np.float32) / 16777215.0


def pnoise2(u, v, px, py, seed=0):
    x = u * px
    y = v * py
    ix = np.floor(x).astype(np.int32)
    iy = np.floor(y).astype(np.int32)
    fx = x - ix
    fy = y - iy
    fx = fx * fx * (3.0 - 2.0 * fx)
    fy = fy * fy * (3.0 - 2.0 * fy)
    x0 = (ix % px).astype(np.uint32) * STEP[0]
    x1 = ((ix + 1) % px).astype(np.uint32) * STEP[0]
    y0 = (iy % py).astype(np.uint32) * STEP[1]
    y1 = ((iy + 1) % py).astype(np.uint32) * STEP[1]
    zs = np.uint32((int(seed) * int(STEP[2])) & 0xFFFFFFFF)
    c00 = uhash(x0 ^ y0 ^ zs)
    c10 = uhash(x1 ^ y0 ^ zs)
    c01 = uhash(x0 ^ y1 ^ zs)
    c11 = uhash(x1 ^ y1 ^ zs)
    c0 = c00 + (c10 - c00) * fx
    c1 = c01 + (c11 - c01) * fx
    return c0 + (c1 - c0) * fy


def phash(cx, cy, cz):
    px = np.asarray(cx, dtype=np.int32).astype(np.uint32) * STEP[0]
    py = np.asarray(cy, dtype=np.int32).astype(np.uint32) * STEP[1]
    pz = np.asarray(cz, dtype=np.int32).astype(np.uint32) * STEP[2]
    return uhash(px ^ py ^ pz)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def fract(x):
    return x - np.floor(x)


def make_rock(u, v):
    fine = pnoise2(u, v, 9, 9, 1) * 0.6 + pnoise2(u, v, 24, 24, 2) * 0.4
    broad = pnoise2(u, v, 2, 2, 3)
    band = np.abs(fract(v * 4.0 + broad * 0.8) - 0.5)
    strata = (smoothstep(0.1, 0.4, band) - 0.5) * smoothstep(0.35, 0.65, pnoise2(u, v, 2, 2, 4))
    crack = (1.0 - smoothstep(0.008, 0.024, np.abs(pnoise2(u, v, 6, 6, 5) - 0.5))) * smoothstep(0.62, 0.8, pnoise2(u, v, 3, 3, 6))
    base = 1.0 + (fine - 0.5) * 0.18 + (broad - 0.5) * 0.12 - crack * 0.14
    gloss = pnoise2(u, v, 4, 4, 7) * 0.65 + pnoise2(u, v, 10, 10, 8) * 0.35
    r = np.clip(np.rint(base * 128.0), 0.0, 255.0)
    g = np.clip(np.rint((0.5 + strata * 0.1) * 255.0), 0.0, 255.0)
    b = np.clip(np.rint(gloss * 255.0), 0.0, 255.0)
    return np.stack([r, g, b], axis=2).astype(np.uint8)


def make_thatch(u, v):
    straw = pnoise2(u, v, 24, 3, 11) * 0.6 + pnoise2(u, v, 64, 7, 12) * 0.4
    layer = fract(v * 3.0 + pnoise2(u, v, 2, 1, 13) * 0.4)
    shade = 0.95 + (straw - 0.5) * 0.2 - (1.0 - smoothstep(0.0, 0.2, layer)) * 0.09
    return np.clip(np.rint(np.repeat(shade[..., None], 3, axis=2) * 128.0), 0.0, 255.0).astype(np.uint8)


def make_roof_tiles(u, v, cols, rows, seed, slate):
    row = np.floor(v * rows)
    slide = u * cols + np.mod(row, 2.0) * 0.5 + phash(row.astype(np.int32), 3, 11) * 0.3
    piece = np.mod(np.floor(slide).astype(np.int32), cols)
    tone = phash(piece, row.astype(np.int32), seed)
    fx = fract(slide)
    fy = fract(v * rows)
    joint = 1.0 - smoothstep(0.0, 0.07, np.minimum(fx, 1.0 - fx))
    shadow = smoothstep(0.72, 1.0, fy)
    butt = 1.0 - smoothstep(0.0, 0.1, fy)
    shade = 0.96 + (tone - 0.5) * 0.2 - shadow * 0.2 - joint * 0.14 + butt * 0.05
    if slate:
        lo = np.array([0.97, 0.99, 1.03], dtype=np.float32)[None, None, :]
        hi = np.array([1.03, 1.0, 0.96], dtype=np.float32)[None, None, :]
        cast = lo * (1.0 - tone[..., None]) + hi * tone[..., None]
        rgb = shade[..., None] * cast
    else:
        rgb = np.repeat(shade[..., None], 3, axis=2)
    return np.clip(np.rint(rgb * 128.0), 0.0, 255.0).astype(np.uint8)


def make_paving(u, v):
    grain = 1.0 + ((pnoise2(u, v, 8, 11, 21) * 0.6 + pnoise2(u, v, 20, 30, 22) * 0.4) - 0.5) * 0.16
    cols, rows = 2, 4
    course = np.floor(v * rows)
    slide = u * cols + np.mod(course, 2.0) * 0.5 + phash(course.astype(np.int32), 5, 17) * 0.35
    col = np.mod(np.floor(slide).astype(np.int32), cols)
    tone = phash(col, course.astype(np.int32), 23)
    edge = np.minimum(np.minimum(fract(slide), 1.0 - fract(slide)) * 1.25, np.minimum(fract(v * rows), 1.0 - fract(v * rows)) * 0.9)
    joint = 1.0 - smoothstep(0.0, 0.05, edge)
    flags = 1.0 + (tone - 0.5) * 0.14 - joint * 0.22
    r = np.clip(np.rint(grain * 128.0), 0.0, 255.0)
    g = np.clip(np.rint(flags * 128.0), 0.0, 255.0)
    b = np.full_like(r, 128.0)
    return np.stack([r, g, b], axis=2).astype(np.uint8)


def make_timber(u, v):
    fiber = pnoise2(u, v, 6, 28, 31) * 0.6 + pnoise2(u, v, 14, 64, 32) * 0.4
    broad = pnoise2(u, v, 2, 2, 33)
    shade = 1.0 + (fiber - 0.5) * 0.22 + (broad - 0.5) * 0.14
    return np.clip(np.rint(np.repeat(shade[..., None], 3, axis=2) * 128.0), 0.0, 255.0).astype(np.uint8)


def make_masonry(u, v):
    cols, rows = 4, 6
    row = np.floor(v * rows)
    slide = u * cols + np.mod(row, 2.0) * 0.5 + phash(row.astype(np.int32), 9, 13) * 0.28
    col = np.mod(np.floor(slide).astype(np.int32), cols)
    tone = phash(col, row.astype(np.int32), 31)
    fx = fract(slide)
    fy = fract(v * rows)
    mortar_y = 1.0 - smoothstep(0.0, 0.09, np.minimum(fy, 1.0 - fy))
    mortar_x = 1.0 - smoothstep(0.0, 0.06, np.minimum(fx, 1.0 - fx))
    mortar = np.clip(mortar_y + mortar_x, 0.0, 1.0)
    micro = pnoise2(u, v, 18, 13, 41) * 0.55 + pnoise2(u, v, 38, 28, 42) * 0.45
    base = 1.0 + (tone - 0.5) * 0.22 + (micro - 0.5) * 0.14
    r = np.clip(np.rint(base * 128.0), 0.0, 255.0)
    g = np.clip(np.rint(mortar * 255.0), 0.0, 255.0)
    b = np.full_like(r, 128.0)
    return np.stack([r, g, b], axis=2).astype(np.uint8)


def make_ashlar(u, v, ruin):
    cols, rows = 3, 4
    row = np.floor(v * rows)
    cx = u * cols + 0.5 * np.mod(row, 2.0)
    ex = (0.5 - np.abs(fract(cx) - 0.5)) * 1.33333
    ey = (0.5 - np.abs(fract(v * rows) - 0.5)) * 0.69
    joint = 1.0 - smoothstep(0.0, 0.026, np.minimum(ex, ey))
    col = np.mod(np.floor(cx).astype(np.int32), cols)
    tone = phash(col, row.astype(np.int32), 19) - 0.5
    fleck = pnoise2(u, v, 32, 22, 51 if not ruin else 52) - 0.5
    tint = np.array([0.12, 0.16, 0.23], dtype=np.float32)[None, None, :]
    rgb = (1.0 + fleck * 0.17 - joint * 0.42)[..., None] + tone[..., None] * tint
    return np.clip(np.rint(rgb * 128.0), 0.0, 255.0).astype(np.uint8)


def build_atlas():
    grid = (np.arange(TILE, dtype=np.float32) + 0.5) / TILE
    u, v = np.meshgrid(grid, grid)
    slices = [
        make_rock(u, v),
        make_thatch(u, v),
        make_roof_tiles(u, v, 4, 8, 3, False),
        make_roof_tiles(u, v, 4, 10, 4, True),
        make_paving(u, v),
        make_timber(u, v),
        make_masonry(u, v),
        make_ashlar(u, v, False),
        make_ashlar(u, v, True),
    ]
    stacked = np.concatenate(slices, axis=0)
    return Image.fromarray(stacked, mode="RGB")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=OUT_PATH)
    args = parser.parse_args()
    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    atlas = build_atlas()
    atlas.save(args.out, optimize=True)
    print(f"wrote {args.out} ({atlas.size[0]}x{atlas.size[1]}, {os.path.getsize(args.out)} bytes)")


if __name__ == "__main__":
    main()
