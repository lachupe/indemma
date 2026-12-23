#!/usr/bin/env python3
"""The prepared noise tiles the shaders read instead of a noise worked out per pixel, each a picture and its shader include, all
written here: the floors' (PERF.181), assets/noise/fbm_tile.png and src/runtime/world/shaders/fbm_tile.gdshaderinc, and the
water's waves (PERF.194), assets/noise/wave_tile.png and src/runtime/world/shaders/wave_tile.gdshaderinc.

The floors' tile is SPAN x SPAN units at TEXELS texels a unit and repeats seamlessly. Its value noise is the floors' own: smoothstep cells
over the shared lattice hash (bake/shared/noise.py cell_hash, the shader's cell_hash), octaves at half the weight each, summed
over five as road_fbm() sums them; the fifth, finer than the tile holds, stands at its mean. Each octave is turned and grown by the
whole-number matrix TURN, so every octave repeats with the tile and never inside it (its corners wrapped on its own lattice).

    r  the noise
    g  its gradient along x, b along y, in noise per unit, stored as 0.5 + gradient / GRADIENT
    a  a second noise, its corners moved by SECOND

The include declares the material uniform `fbm_tile` (RoomAttach.ground_material, the one maker of floor materials, binds the picture)
fbm_tile_level(pixel), the mip level of a pixel `pixel` units wide, BIAS levels coarser, worked out once a pixel, and
fbm_tile_at(at, scale, level), which reads the tile at a point in tile units at that level plus log2(scale), a constant.

The waves' tile is WAVE_SPAN x WAVE_SPAN units at WAVE_TEXELS texels a unit: the three octaves of ripples() (water.gdshaderinc) at
their own weights, WAVE_WEIGHTS, on the same value noise. Their steps are 1, 2.24 and 4.24 for 1, 2.13 and 4.37, and each is turned,
the whole-number matrices WAVE_TURNS, so that every octave repeats with the tile.

    r  the height of the waves, 0 to 1
    g  its slope along x, b along y, in height per unit, stored as 0.5 + slope / WAVE_SLOPE

The include declares the material uniform `wave_tile` (WaterShaders.bind_surface and bind_reach bind the picture),
wave_tile_level(at), the mip level at which a texel covers a pixel's area of `at`, worked out once a pixel and outside every branch,
and wave_tile_at(at, level), the height and the slope at a point in tile units. water_waves.gdshaderinc carries them downstream.

    python3 tools/fbm_tile.py            write every file
    python3 tools/fbm_tile.py --check    compare, write nothing; exit 1 when one differs
"""
from __future__ import annotations

import argparse
import io
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
from bake.shared import noise  # noqa: E402

PICTURE = "assets/noise/fbm_tile.png"
INCLUDE = "src/runtime/world/shaders/fbm_tile.gdshaderinc"
SPAN = 16
TEXELS = 32
OCTAVES = 4
SUMMED = 5
OCTAVE_OFFSET = 17.3
TURN = np.array([[2, 1], [-1, 2]], dtype=np.int64)
SECOND = (7919, 4099)
GRADIENT = 3.25
BIAS = 0.75
WAVE_PICTURE = "assets/noise/wave_tile.png"
WAVE_INCLUDE = "src/runtime/world/shaders/wave_tile.gdshaderinc"
WAVE_SPAN = 32
WAVE_TEXELS = 16
WAVE_WEIGHTS = (0.55, 0.3, 0.15)
WAVE_TURNS = (np.eye(2, dtype=np.int64), np.array([[2, 1], [-1, 2]], dtype=np.int64), np.array([[3, -3], [3, 3]], dtype=np.int64))
WAVE_OFFSETS = ((0.0, 0.0), (7.1, 3.3), (1.7, 9.2))
WAVE_SLOPE = 4.0


def wrapped(ix, iy, period):
    d = int(round(np.linalg.det(period)))
    a, b, c, e = (int(v) for v in period.ravel())
    w0 = np.floor_divide(e * ix - b * iy, d)
    w1 = np.floor_divide(-c * ix + a * iy, d)
    return ix - (a * w0 + b * w1), iy - (c * w0 + e * w1)


def octave(yx, yy, turn, corner_shift, span=SPAN):
    fx, fy = np.floor(yx), np.floor(yy)
    tx, ty = yx - fx, yy - fy
    sx, sy = tx * tx * (3.0 - 2.0 * tx), ty * ty * (3.0 - 2.0 * ty)
    dsx, dsy = 6.0 * tx * (1.0 - tx), 6.0 * ty * (1.0 - ty)
    ix, iy = fx.astype(np.int64), fy.astype(np.int64)
    period = span * turn
    h = {}
    for a in (0, 1):
        for b in (0, 1):
            wx, wy = wrapped(ix + a, iy + b, period)
            h[a, b] = noise.cell_hash(wx + corner_shift[0], wy + corner_shift[1])
    cross = h[0, 0] - h[1, 0] - h[0, 1] + h[1, 1]
    value = h[0, 0] + (h[1, 0] - h[0, 0]) * sx + (h[0, 1] - h[0, 0]) * sy + cross * sx * sy
    return value, dsx * ((h[1, 0] - h[0, 0]) + cross * sy), dsy * ((h[0, 1] - h[0, 0]) + cross * sx)


def fbm_at(x, y, corner_shift):
    total = sum(0.5 ** (k + 1) for k in range(SUMMED))
    value, gx, gy = np.zeros_like(x), np.zeros_like(x), np.zeros_like(x)
    turn = np.eye(2, dtype=np.int64)
    weight = 0.5
    for k in range(SUMMED):
        if k >= OCTAVES:
            value += weight * 0.5
        else:
            yx = turn[0, 0] * x + turn[0, 1] * y + k * OCTAVE_OFFSET
            yy = turn[1, 0] * x + turn[1, 1] * y + k * OCTAVE_OFFSET
            v, nx, ny = octave(yx, yy, turn, corner_shift)
            value += weight * v
            gx += weight * (turn[0, 0] * nx + turn[1, 0] * ny)
            gy += weight * (turn[0, 1] * nx + turn[1, 1] * ny)
            turn = TURN @ turn
        weight *= 0.5
    return value / total, gx / total, gy / total


def waves_at(x, y):
    value, gx, gy = np.zeros_like(x), np.zeros_like(x), np.zeros_like(x)
    for weight, turn, offset in zip(WAVE_WEIGHTS, WAVE_TURNS, WAVE_OFFSETS, strict=True):
        yx = turn[0, 0] * x + turn[0, 1] * y + offset[0]
        yy = turn[1, 0] * x + turn[1, 1] * y + offset[1]
        v, nx, ny = octave(yx, yy, turn, (0, 0), WAVE_SPAN)
        value += weight * v
        gx += weight * (turn[0, 0] * nx + turn[1, 0] * ny)
        gy += weight * (turn[0, 1] * nx + turn[1, 1] * ny)
    return value, gx, gy


def fbm(corner_shift):
    middles = (np.arange(SPAN * TEXELS) + 0.5) / TEXELS
    x, y = np.meshgrid(middles, middles)
    return fbm_at(x, y, corner_shift)


def byte(a):
    return np.clip(np.rint(a * 255.0), 0, 255).astype(np.uint8)


def wave_tile() -> np.ndarray:
    middles = (np.arange(WAVE_SPAN * WAVE_TEXELS) + 0.5) / WAVE_TEXELS
    x, y = np.meshgrid(middles, middles)
    value, gx, gy = waves_at(x, y)
    return np.dstack([byte(value), byte(0.5 + gx / WAVE_SLOPE), byte(0.5 + gy / WAVE_SLOPE)])


def tile() -> np.ndarray:
    value, gx, gy = fbm((0, 0))
    second = fbm(SECOND)[0]
    return np.dstack([byte(value), byte(0.5 + gx / GRADIENT), byte(0.5 + gy / GRADIENT), byte(second)])


def include() -> str:
    return "\n".join([
        "#ifndef FBM_TILE_INCLUDED",
        "#define FBM_TILE_INCLUDED",
        "uniform sampler2D fbm_tile : filter_linear_mipmap, repeat_enable;",
        "const float FBM_TILE_UNITS = %.1f;" % SPAN,
        "const float FBM_TILE_TEXELS = %.1f;" % TEXELS,
        "const float FBM_TILE_GRADIENT = %.2f;" % GRADIENT,
        "const float FBM_TILE_BIAS = %.2f;" % BIAS,
        "float fbm_tile_level(float pixel) {",
        "\treturn log2(pixel * FBM_TILE_TEXELS) + FBM_TILE_BIAS;",
        "}",
        "vec4 fbm_tile_at(vec2 at, float scale, float level) {",
        "\treturn textureLod(fbm_tile, at / FBM_TILE_UNITS, max(level + log2(scale), 0.0));",
        "}",
        "vec2 fbm_tile_slope(vec4 read, mat2 turn, float scale) {",
        "\treturn ((read.gb - 0.5) * FBM_TILE_GRADIENT) * turn * scale;",
        "}",
        "#endif",
        ""])


def wave_include() -> str:
    return "\n".join([
        "#ifndef WAVE_TILE_INCLUDED",
        "#define WAVE_TILE_INCLUDED",
        "uniform sampler2D wave_tile : filter_linear_mipmap, repeat_enable;",
        "const float WAVE_TILE_UNITS = %.1f;" % WAVE_SPAN,
        "const float WAVE_TILE_TEXELS = %.1f;" % WAVE_TEXELS,
        "const float WAVE_TILE_SLOPE = %.1f;" % WAVE_SLOPE,
        "float wave_tile_level(vec2 at) {",
        "\tvec2 across = dFdx(at) * WAVE_TILE_TEXELS;",
        "\tvec2 down = dFdy(at) * WAVE_TILE_TEXELS;",
        "\treturn 0.5 * log2(max(abs(across.x * down.y - across.y * down.x), 0.000001));",
        "}",
        "vec3 wave_tile_at(vec2 at, float level) {",
        "\tvec3 wave = textureLod(wave_tile, at / WAVE_TILE_UNITS, max(level, 0.0)).rgb;",
        "\treturn vec3(wave.r, (wave.gb - 0.5) * WAVE_TILE_SLOPE);",
        "}",
        "#endif",
        ""])


def outputs() -> dict:
    return {PICTURE: tile, INCLUDE: include, WAVE_PICTURE: wave_tile, WAVE_INCLUDE: wave_include}


def picture_bytes(pixels: np.ndarray) -> bytes:
    out = io.BytesIO()
    Image.fromarray(pixels).save(out, format="PNG", optimize=True)
    return out.getvalue()


def committed_pixels(root: str = ROOT, rel: str = PICTURE) -> np.ndarray:
    with Image.open(os.path.join(root, rel)) as picture:
        return np.asarray(picture)


def committed_include(root: str = ROOT, rel: str = INCLUDE) -> str | None:
    path = os.path.join(root, rel)
    if not os.path.exists(path):
        return None
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--check", action="store_true", help="compare, write nothing")
    args = parser.parse_args()
    stale = []
    for rel, make in outputs().items():
        made, path = make(), os.path.join(ROOT, rel)
        picture = rel.endswith(".png")
        if args.check:
            same = os.path.exists(path) and (np.array_equal(committed_pixels(rel=rel), made) if picture else committed_include(rel=rel) == made)
            stale += [] if same else [rel]
            continue
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as handle:
            handle.write(picture_bytes(made) if picture else made.encode())
    for rel in stale:
        print("differs: %s (tools/fbm_tile.py writes it)" % rel)
    if stale:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
