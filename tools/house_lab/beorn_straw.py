from __future__ import annotations

import io
import math
import random

import numpy as np
from PIL import Image, ImageDraw

from tools.house_lab.beorn_paint import faces_of
from tools.house_lab.log_parts import Shape, packed
from tools.plant_levels import Model

WIDTH, HEIGHT = 1024, 512
STRAW_ROWS = 448
COURSES = 16
WOOD_FROM, WOOD_TO = 453, 493
DARK_FROM = 499


def straw_uv(turn: float, up: float) -> tuple[float, float]:
    return ((turn + math.pi) / math.tau, (0.5 + (1.0 - up) * (STRAW_ROWS - 1)) / HEIGHT)


def board_uv(turn: float, up: float) -> tuple[float, float]:
    return ((turn + math.pi) / math.tau, (WOOD_TO - up * (WOOD_TO - WOOD_FROM)) / HEIGHT)


def recess_uv(x: float, up: float) -> tuple[float, float]:
    return (0.5 + x, (HEIGHT - 3 - up * (HEIGHT - DARK_FROM - 6)) / HEIGHT)


def wrapped_line(draw: ImageDraw.ImageDraw, points: list[tuple[float, float]], fill, width: int) -> None:
    for dx in (-WIDTH, 0, WIDTH):
        draw.line([(x + dx, y) for x, y in points], fill=fill, width=width)


def strands(colour: Image.Image, relief: Image.Image, radius_at: list[float]) -> None:
    rng = random.Random("beorn's woven straw")
    draw, height = ImageDraw.Draw(colour), ImageDraw.Draw(relief)
    step = STRAW_ROWS / COURSES
    for course in range(COURSES):
        top = (COURSES - course - 1) * step
        for i in range(120):
            x = rng.uniform(0, WIDTH)
            y = top + rng.uniform(2.5, step - 1.5)
            length = rng.uniform(22.0, 170.0)
            bend = rng.uniform(-1.3, 1.3)
            if i % 7 == 0:
                bend *= 2
            points = [(x, y), (x + length * 0.32, y + bend), (x + length * 0.67, y - 0.55 * bend), (x + length, y + 0.22 * bend)]
            tone = rng.choice(((153, 111, 58), (179, 137, 72), (208, 165, 91), (222, 181, 111), (229, 197, 127), (189, 148, 83)))
            wide = rng.choice((1, 1, 2, 2, 3))
            wrapped_line(draw, [(a, b + 0.8) for a, b in points], tuple(max(0, v - 38) for v in tone), wide)
            wrapped_line(draw, points, tone, wide)
            wrapped_line(height, points, rng.randint(157, 212), wide)
        radius = radius_at[course]
        count = max(3, round(math.tau * radius / 0.18))
        period = WIDTH / count
        for i in range(count):
            x = (i + 0.15 + 0.5 * (course % 2) + rng.uniform(-0.15, 0.15)) * period
            width = max(4, min(9, round(0.021 * WIDTH / max(math.tau * radius, 0.8))))
            skew = rng.uniform(4.0, 9.0)
            points = [(x - skew * 0.65, top + 0.8), (x - skew * 0.42, top + 4), (x, top + 13),
                      (x + skew * 0.38, top + step - 5), (x + skew, top + step - 1.2)]
            wrapped_line(draw, points, (88, 59, 29), width + 3)
            wrapped_line(draw, [(a - 0.6, b) for a, b in points], (150, 104, 49), width)
            wrapped_line(draw, [(a - width * 0.20, b) for a, b in points], (224, 185, 110), max(1, width // 3))
            wrapped_line(height, points, 238, width)


def texture(radius_at: list[float]) -> tuple[Image.Image, Image.Image]:
    rng = np.random.default_rng(60917)
    row, col = np.indices((HEIGHT, WIDTH), dtype=np.float32)
    shade = rng.normal(0.0, 2.0, (HEIGHT, WIDTH)) + 3.5 * np.sin(col * math.tau * 7 / WIDTH + row * 0.055)
    bands = ((STRAW_ROWS - (row + 0.5)) * COURSES / STRAW_ROWS)
    coil = np.floor(bands).astype(int).clip(0, COURSES - 1)
    variation = rng.uniform(-7.0, 7.0, COURSES)[coil]
    pixels = np.array((198, 155, 87), dtype=np.float32) + (shade + variation)[..., None]
    pixels[STRAW_ROWS:DARK_FROM] = np.array((92, 63, 39)) + (2.5 * np.sin(row[STRAW_ROWS:DARK_FROM] * 2.1 + 1.2 * np.sin(col[STRAW_ROWS:DARK_FROM] * 0.018)) + shade[STRAW_ROWS:DARK_FROM])[..., None]
    pixels[DARK_FROM:] = np.array((37, 26, 15)) + shade[DARK_FROM:, :, None] * 0.5
    colour = Image.fromarray(np.uint8(np.clip(pixels, 0, 255)))
    relief = Image.new("L", (WIDTH, HEIGHT), 144)
    strands(colour, relief, radius_at)
    phase = bands - np.floor(bands)
    gap = np.exp(-(np.minimum(abs(phase - 0.91), 1 - abs(phase - 0.91)) / 0.078) ** 2)
    crown = np.cos((phase - 0.4) * math.tau) * 0.09
    light = 0.92 + crown - 0.37 * gap
    rgb = np.asarray(colour, dtype=np.float32).copy()
    rgb[:STRAW_ROWS] *= light[:STRAW_ROWS, :, None]
    depths = np.asarray(relief, dtype=np.float32).copy() / 255.0
    depths[:STRAW_ROWS] += 0.18 * crown[:STRAW_ROWS] - 0.22 * gap[:STRAW_ROWS]
    dx = (np.roll(depths, -1, axis=1) - np.roll(depths, 1, axis=1)) * 1.6
    dy = (np.roll(depths, -1, axis=0) - np.roll(depths, 1, axis=0)) * 1.6
    normals = np.stack((-dx, dy, np.ones_like(dx)), axis=2)
    normals /= np.linalg.norm(normals, axis=2, keepdims=True)
    return Image.fromarray(np.uint8(np.clip(rgb, 0, 255))), Image.fromarray(np.uint8((normals + 1.0) * 127.5))


def png(image: Image.Image) -> bytes:
    out = io.BytesIO()
    image.save(out, format="PNG", optimize=True)
    return out.getvalue()


def textured_levels(shapes: list[Shape], radius_at: list[float]) -> list[bytes]:
    colour, relief = (png(image) for image in texture(radius_at))
    result = []
    for level, shape in enumerate(shapes):
        rows, order = faces_of(shape)
        used, order = np.unique(order, return_inverse=True)
        pos = rows[used, :3].astype("<f4")
        normals = rows[used, 3:6].astype("<f4")
        uv = rows[used, 10:12].astype("<f4")
        blocks = [("POSITION", pos, 5126, "VEC3", {"min": pos.min(0).tolist(), "max": pos.max(0).tolist()}),
                  ("NORMAL", normals, 5126, "VEC3", {}), ("TEXCOORD_0", uv, 5126, "VEC2", {}),
                  ("", order.astype("<u4").reshape(-1), 5125, "SCALAR", {})]
        look = {"name": shape.name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.96}, "normalTexture": {"index": 1, "scale": 0.9}}
        model = Model(packed(shape.name, blocks, look, {}))
        model.doc["images"] = [{"name": name, "mimeType": "image/png"} for name in ("woven_straw", "woven_straw_normal")]
        model.doc["textures"] = [{"source": i, "sampler": 0} for i in range(2)]
        model.doc["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 33071}]
        model.pictures[0], model.pictures[1] = colour, relief
        if level:
            model.drop_pictures()
        result.append(model.packed())
    return result
