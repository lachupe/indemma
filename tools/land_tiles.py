#!/usr/bin/env python3
"""The land's own material pictures (PERF.216, package 2 rework, contract section 3): the grounds drawn once by the painter's own scattered
drawing (bake/land_painter/ground_tile.gdshader, on the machine's graphics chip, by hand), each divided by its soft copy and held to mean 1,
and the form of the two arrays: every layer with its own mips, written as a DX10 DDS array (the form tests/land_array_mips_smoke.gd loads).

    python3 tools/land_tiles.py ground LAYER [--size N] [--out DIR]     draw one ground and write its look and slope as pictures
    python3 tools/land_tiles.py set --noise FILE [--size N] --out DIR   draw every layer, write DIR/raw/*.png, DIR/manifest.json and the json
    python3 tools/land_tiles.py pack --out DIR                          pack DIR/encoded/*.bc7 into the two DDS arrays
"""
from __future__ import annotations

import argparse
import json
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
TONE_UNIT = 0.5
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
STONE_SHADER = "bake/land_painter/stone_tile.gdshader"
STONE_PIXEL = 1.4142
NOISE_SIDE = 256
LAND_JSON = "data/render/land_tiles.json"
LAND_LOOK_DDS = "assets/floors/land_look.dds"
LAND_SLOPE_DDS = "assets/floors/land_slope.dds"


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


def noise_chain(noise):
    chain, side, at = [], NOISE_SIDE, 0
    flat = np.asarray(noise, np.uint8).ravel()
    while side:
        chain.append(flat[at:at + side * side * 4].reshape(side, side, 4))
        at += side * side * 4
        side //= 2
    return chain


def stone_fitted(text):
    import re
    text = re.sub(r"stones_noise\(xz / ([\d.]+)", r"stones_noise(xz / stone_fit(\1)", text)
    text = text.replace("stones_noise(xz / 0.5)", "stones_noise(xz / stone_fit(0.5))")
    steps = (("ivec2 c = b + ivec2(i, j);", "ivec2 c = b + ivec2(i, j); c = ivec2(stone_wrap(c.x, cell), stone_wrap(c.y, cell));"),
             ("vec2 grid = xz / (course * vec2(4.5, 1.0));", "vec2 grid = xz / (course * vec2(4.5, 1.0)); vec2 low = floor(grid);"),
             ("vec4 corners = lattice_hash(ivec2(floor(grid)));", "ivec2 g0 = ivec2(low); ivec2 g1 = g0 + 1; g0 = ivec2(stone_wrap(g0.x, course * 4.5), stone_wrap(g0.y, course)); "
              "g1 = ivec2(stone_wrap(g1.x, course * 4.5), stone_wrap(g1.y, course)); vec4 corners = vec4(cell_hash(g0), cell_hash(ivec2(g1.x, g0.y)), cell_hash(ivec2(g0.x, g1.y)), cell_hash(g1));"),
             ("float rh = cell_hash(ivec2(int(row), 7919));", "int lane = stone_wrap(int(row), size.y); float rh = cell_hash(ivec2(lane, 7919));"),
             ("float along = xz.x + cell_hash(ivec2(int(row), 104729)) * len;", "len = stone_fit(len); float unit_len = len; float along = xz.x + cell_hash(ivec2(lane, 104729)) * len;"))
    for a, b in steps:
        if text.count(a) != 1:
            raise SystemExit("stone shader: %r found %d times" % (a, text.count(a)))
        text = text.replace(a, b)
    start = text.index("ivec2 road_stone_cell(")
    end = text.index("return ivec2(int(col), int(row));", start)
    body = re.sub(r"road_joint_shift\(int\(col\)( \+ 1)?, int\(row\)\)", lambda m: "road_joint_shift(stone_wrap(int(col)%s, unit_len), lane)" % (m[1] or ""), text[start:end])
    tail = "return ivec2(int(col), int(row));"
    return text[:start] + body + "return ivec2(stone_wrap(int(col), unit_len), lane);" + text[end + len(tail):]


def table_of(flat, name):
    import gen_cover_codecs as gen
    rows = gen.tables()[name]
    at = gen.offsets_of(list(gen.tables()))[0][name]
    width = gen.WIDTH[name]
    return np.asarray(flat[at:at + len(rows) * width], np.float64).reshape(len(rows), width)


def ground_cuts():
    cuts = []
    for rel in (GROUND_LOOK, GROUND_SLOPE):
        sheet = np.asarray(Image.open(os.path.join(ROOT, rel)).convert("RGBA"))
        cuts.append(np.stack([sheet[(n // GROUND_COLUMNS) * GROUND_SIDE:(n // GROUND_COLUMNS + 1) * GROUND_SIDE,
                                    (n % GROUND_COLUMNS) * GROUND_SIDE:(n % GROUND_COLUMNS + 1) * GROUND_SIDE] for n in range(cc.LAYER_COUNT)]))
    return cuts


class GpuDraw:
    def __init__(self, where=None, noise=None):
        import land_tiles_gl as gl
        self.gl = gl
        self.g = gl.GL(where or os.environ.get("LAND_TILES_GPU", "weak"))
        self.program = gl.program(self.g, GROUND_SHADER)
        self.cuts = ground_cuts()
        self.vals = {"gs_albedo_map": self.g.tex(self.cuts[0], aniso=4), "gs_normal_map": self.g.tex(self.cuts[1], aniso=4),
                     "cover_all_tables": cover_tables(), "ground_surface_on": 1, "ground_fine_on": 1}
        self.stones = None
        if noise is not None:
            chain = noise_chain(noise)
            self.vals["noise_map"] = self.g.tex(chain[0], chain=chain[1:])
            self.stones = gl.program(self.g, STONE_SHADER, edit=stone_fitted)

    def __call__(self, layer, scale, pixel, period, fine, broad, size, road=False, square=False):
        v = dict(self.vals, tile_layer=layer, tile_period=period, tile_scale=scale, tile_road=float(road), tile_square=float(square),
                 fine_lattice=fine, broad_lattice=broad, tile_pixel=pixel)
        a, b = self.gl.draw(self.g, self.program, v, (0.0, 0.0, 1.0), size, step=COARSE_PIXEL, targets=2)
        return a[..., :3] * DRAWN_OVER, b[..., :2], b[..., 2]

    def stone(self, kind, period, pixel, wear, grain, size):
        v = dict(self.vals, stone_period=period, stone_pixel=pixel * STONE_PIXEL, stone_kind=kind, stone_wear=(*wear, 0), stone_grain=grain)
        return self.gl.draw(self.g, self.stones, v, (0.0, 0.0, 1.0), size, step=COARSE_PIXEL, targets=2)

    def rock(self, layer):
        return self.cuts[0][layer]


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
        assert len(chain) == mips
        assert chain[0].shape[0] == side
        for level in chain:
            data = encode(level)
            assert len(data) == block_count(level.shape[0]) * BLOCK, (level.shape, len(data))
            body += data
    return bytes(header) + bytes(body)


class Blocks:
    def __init__(self, side, data):
        self.shape = (side, side)
        self.data = data


def raw_names(layer, mip):
    return "look_%03d_%02d" % (layer, mip), "slope_%03d_%02d" % (layer, mip)


def write_raw(land, out, json_path):
    raw = os.path.join(out, "raw")
    os.makedirs(raw, exist_ok=True)
    for n, (look, slope) in enumerate(land.layers):
        for m, (a, b) in enumerate(zip(look, slope, strict=True)):
            names = raw_names(n, m)
            Image.fromarray(a, "RGBA").save(os.path.join(raw, names[0] + ".png"))
            Image.fromarray(b, "RGBA").save(os.path.join(raw, names[1] + ".png"))
    with open(os.path.join(out, "manifest.json"), "w") as handle:
        json.dump({"size": land.size, "layers": len(land.layers), "mips": len(land.layers[0][0])}, handle)
    with open(json_path, "w") as handle:
        json.dump(land.tables(), handle, separators=(",", ":"))
        handle.write("\n")


def pack(out, look_path, slope_path):
    with open(os.path.join(out, "manifest.json")) as handle:
        made = json.load(handle)
    for which, path in (("look", look_path), ("slope", slope_path)):
        chains = []
        for n in range(made["layers"]):
            chain = []
            for m in range(made["mips"]):
                with open(os.path.join(out, "encoded", raw_names(n, m)[which == "slope"] + ".bc7"), "rb") as handle:
                    chain.append(Blocks(made["size"] >> m, handle.read()))
            chains.append(chain)
        new = path + ".new"
        with open(new, "wb") as handle:
            handle.write(dds_array(chains, lambda level: level.data))
        os.replace(new, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("what", choices=("ground", "set", "pack"))
    parser.add_argument("layer", type=int, nargs="?", default=0)
    parser.add_argument("--size", type=int, default=TEXELS)
    parser.add_argument("--out", default=".")
    parser.add_argument("--noise", help="the noise map's bytes with their mips, dumped by tools/land_tiles_encode.gd --noise-out")
    parser.add_argument("--json", default=os.path.join(ROOT, LAND_JSON))
    args = parser.parse_args()
    if args.size & (args.size - 1):
        raise SystemExit("the size must be a power of two")
    if args.what == "pack":
        pack(args.out, os.path.join(ROOT, LAND_LOOK_DDS), os.path.join(ROOT, LAND_SLOPE_DDS))
        return 0
    if args.what == "ground":
        look, slope, row = GroundTiles(GpuDraw(), args.size).tile(args.layer)
        Image.fromarray(look, "RGBA").save(os.path.join(args.out, "land_look_%d.png" % args.layer))
        Image.fromarray(slope, "RGBA").save(os.path.join(args.out, "land_slope_%d.png" % args.layer))
        print(row)
        return 0
    import land_tiles_set as made

    from bake.inputs import regions
    from bake.land_inputs import land_inputs
    noise = np.fromfile(args.noise, np.uint8)
    land = made.LandSet(GpuDraw(noise=noise), noise_chain(noise)[0], cover_tables(), land_inputs.palette(regions.load()), args.size,
                        report=lambda *a: print(*a, flush=True))
    write_raw(land, args.out, args.json)
    return 0


if __name__ == "__main__":
    sys.exit(main())
