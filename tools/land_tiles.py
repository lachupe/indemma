#!/usr/bin/env python3
"""The land's own material pictures (PERF.216, package 2 rework, contract section 3): the grounds drawn once by the painter's own scattered
drawing (bake/land_painter/ground_tile.gdshader, on the machine's graphics chip, by hand), each divided by its soft copy and held to mean 1,
and the form of the two arrays: every layer with its own mips, written as a DX10 DDS array (the form tests/land_array_mips_smoke.gd loads).

    python3 tools/land_tiles.py ground LAYER [--size N] [--out DIR]     draw one ground and write its look and slope as pictures
"""
from __future__ import annotations

import argparse
import os
import struct
import sys

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bake.shared import cover_codecs as cc  # noqa: E402

TEXELS = 512
TONE_UNIT = 2.0
GROUND_SHADER = "bake/land_painter/ground_tile.gdshader"
GROUND_LOOK = "assets/ground/ground_albedo_height.webp"
GROUND_SLOPE = "assets/ground/ground_normals.webp"
GROUND_COLUMNS = 2
GROUND_SIDE = 1024
SCALE = 3.2
PERIOD = 5.5 * SCALE
FINE_LATTICE = (19, 11, 22)
BROAD_LATTICE = (5, 3, 5)
DRAWN_OVER = 4.0
COARSE_PIXEL = 0.25
FLOOR = 0.05
LOOK_SPAN = 127.5
SLOPE_SPAN = 6.4
LIFT = 2.0
BLOCK = 16
DXGI_BC7 = 98


def soft(picture, units, period):
    n = picture.shape[0]
    f = np.fft.fftfreq(n, period / n)
    s = np.sinc(f * units) ** 3
    k = s[:, None] * s[None, :]
    return np.stack([np.fft.ifft2(np.fft.fft2(picture[..., c]) * k).real for c in range(picture.shape[2])], -1)


def upsampled(low, size):
    n = low.shape[0]
    j = (np.arange(size) + 0.5) * n / size - 0.5
    i0 = np.floor(j).astype(int)
    f = (j - i0)[:, None, None]
    rows = low[i0 % n] * (1 - f) + low[(i0 + 1) % n] * f
    cols = rows.transpose(1, 0, 2)
    f = f.reshape(-1, 1, 1)
    return (cols[i0 % n] * (1 - f) + cols[(i0 + 1) % n] * f).transpose(1, 0, 2)


class GroundTiles:
    def __init__(self, draw, size=TEXELS, tone_unit=TONE_UNIT):
        self.draw = draw
        self.size = size
        self.tone_unit = tone_unit

    def picture(self, layer):
        ratio, lean, height = self.draw(layer, SCALE, PERIOD / self.size, PERIOD, FINE_LATTICE, BROAD_LATTICE, self.size)
        coarse = self.draw(layer, SCALE, COARSE_PIXEL, PERIOD, FINE_LATTICE, BROAD_LATTICE, max(8, int(round(PERIOD / COARSE_PIXEL))))[0]
        big = upsampled(soft(coarse, self.tone_unit, PERIOD), self.size)
        ratio = ratio / np.maximum(big, FLOOR)
        return ratio / ratio.mean((0, 1)), lean, height

    def tile(self, layer):
        ratio, lean, height = self.picture(layer)
        look = np.dstack([np.clip(ratio * LOOK_SPAN, 0, 255), np.clip(height * 255, 0, 255)]).round().astype(np.uint8)
        slope = np.dstack([np.clip(lean / SLOPE_SPAN * 255 + LOOK_SPAN, 0, 255), np.zeros(lean.shape[:2] + (2,))]).round().astype(np.uint8)
        row = {"layer": layer, "period": PERIOD, "lift": LIFT, "height": float(height.mean())}
        return look, slope, row


def cover_tables():
    import gen_cover_codecs as gen
    names = list(gen.tables())
    offsets, count = gen.offsets_of(names)
    flat = np.zeros(((count + 3) // 4) * 4, np.float32)
    for name, rows in gen.tables().items():
        at = offsets[name]
        for row in rows:
            flat[at:at + len(row)] = row
            at += gen.WIDTH[name]
    return flat


def ground_cuts():
    cuts = []
    for rel in (GROUND_LOOK, GROUND_SLOPE):
        sheet = np.asarray(Image.open(os.path.join(ROOT, rel)).convert("RGBA"))
        cuts.append(np.stack([sheet[(n // GROUND_COLUMNS) * GROUND_SIDE:(n // GROUND_COLUMNS + 1) * GROUND_SIDE,
                                    (n % GROUND_COLUMNS) * GROUND_SIDE:(n % GROUND_COLUMNS + 1) * GROUND_SIDE] for n in range(cc.LAYER_COUNT)]))
    return cuts


class GpuDraw:
    def __init__(self, where=None):
        import land_tiles_gl as gl
        self.gl = gl
        self.g = gl.GL(where or os.environ.get("LAND_TILES_GPU", "weak"))
        self.program = gl.program(self.g, GROUND_SHADER)
        look, slope = ground_cuts()
        self.vals = {"gs_albedo_map": self.g.tex(look, aniso=4), "gs_normal_map": self.g.tex(slope, aniso=4), "cover_all_tables": cover_tables(),
                     "ground_surface_on": 1, "ground_fine_on": 1}

    def __call__(self, layer, scale, pixel, period, fine, broad, size):
        v = dict(self.vals, tile_layer=layer, tile_period=period, tile_scale=scale, tile_road=0.0, tile_square=0.0, fine_lattice=fine,
                 broad_lattice=broad, tile_pixel=pixel)
        a, b = self.gl.draw(self.g, self.program, v, (0.0, 0.0, 1.0), size, step=0.25, targets=2)
        return a[..., :3] * DRAWN_OVER, b[..., :2], b[..., 2]


def box_mips(layer):
    out = [layer]
    while out[-1].shape[0] > 1:
        a = out[-1].astype(np.float64)
        out.append(np.rint((a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]) / 4.0).astype(np.uint8))
    return out


def block_count(side):
    across = max(1, (side + 3) >> 2)
    return across * across


def dds_array(chains, encode):
    side = chains[0][0].shape[0]
    mips = len(chains[0])
    header = bytearray(148)
    struct.pack_into("<4sI", header, 0, b"DDS ", 124)
    struct.pack_into("<IIII", header, 8, 0x1 | 0x2 | 0x4 | 0x1000 | 0x20000 | 0x80000, side, side, block_count(side) * BLOCK)
    struct.pack_into("<I", header, 28, mips)
    struct.pack_into("<II", header, 76, 32, 0x4)
    header[84:88] = b"DX10"
    struct.pack_into("<I", header, 108, 0x8 | 0x400000 | 0x1000)
    struct.pack_into("<IIIII", header, 128, DXGI_BC7, 3, 0, len(chains), 1)
    body = bytearray()
    for chain in chains:
        assert len(chain) == mips and chain[0].shape[0] == side
        for level in chain:
            data = encode(level)
            assert len(data) == block_count(level.shape[0]) * BLOCK, (level.shape, len(data))
            body += data
    return bytes(header) + bytes(body)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("what", choices=("ground",))
    parser.add_argument("layer", type=int)
    parser.add_argument("--size", type=int, default=TEXELS)
    parser.add_argument("--out", default=".")
    args = parser.parse_args()
    look, slope, row = GroundTiles(GpuDraw(), args.size).tile(args.layer)
    Image.fromarray(look, "RGBA").save(os.path.join(args.out, "land_look_%d.png" % args.layer))
    Image.fromarray(slope, "RGBA").save(os.path.join(args.out, "land_slope_%d.png" % args.layer))
    print(row)
    return 0


if __name__ == "__main__":
    sys.exit(main())
