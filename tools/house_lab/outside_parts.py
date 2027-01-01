from __future__ import annotations

import argparse
import io
import math
import random
from itertools import pairwise
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from tools.house_lab.beorn_paint import faces_of
from tools.house_lab.log_parts import Shape, packed, unit
from tools.plant_levels import Model

FOLDER = Path(__file__).resolve().parents[2] / "assets" / "house_parts" / "outsides"
SIDE = 1024
BRUSH, MUD, THORN, WOOD, REED, STONE, DARK, BOARD = ((0, 0, 512, 320), (512, 0, 1024, 320), (0, 320, 512, 480), (512, 320, 1024, 480),
                                                    (0, 480, 512, 768), (512, 480, 1024, 768), (0, 768, 512, 1024), (512, 768, 1024, 1024))
WHITE = (1.0, 1.0, 1.0)
HUTS = ((-0.3, 1.9, 2.7, 2.5, 1.0, 1.35), (-2.7, -0.2, 2.6, 2.3, 0.9, 1.2), (0.1, -1.0, 3.1, 2.8, 1.15, 1.75), (2.8, 0.3, 2.4, 2.6, 0.95, 1.25),
        (1.4, -3.0, 2.2, 1.9, 0.8, 1.05), (-1.8, -2.8, 2.1, 2.0, 0.75, 1.0))
WALL_RADIUS = 6.55
GATE_HALF = 0.24
GATES = (0.0, math.pi)
SIGN_WORDS = ("JASPER'S", "TAVERN")


def uv(region: tuple[int, int, int, int], u: float, v: float) -> tuple[float, float]:
    left, top, right, bottom = region
    return ((left + 3 + min(1.0, max(0.0, u)) * (right - left - 6)) / SIDE, (top + 3 + min(1.0, max(0.0, v)) * (bottom - top - 6)) / SIDE)


def strokes(draw: ImageDraw.ImageDraw, region, rng: random.Random, count: int, tones, length, lean, wide) -> None:
    left, top, right, bottom = region
    for _ in range(count):
        x, y = rng.uniform(left, right), rng.uniform(top, bottom)
        long, turn = rng.uniform(*length), rng.uniform(*lean)
        end = (min(right - 1, max(left, x + math.cos(turn) * long)), min(bottom - 1, max(top, y + math.sin(turn) * long)))
        tone, broad = rng.choice(tones), rng.randint(*wide)
        draw.line([(x + 1.5, y + 1.5), (end[0] + 1.5, end[1] + 1.5)], fill=tuple(int(v * 0.6) for v in tone), width=broad)
        draw.line([(x, y), end], fill=tone, width=broad)


def blots(draw: ImageDraw.ImageDraw, region, rng: random.Random, count: int, tones, size) -> None:
    left, top, right, bottom = region
    for _ in range(count):
        x, y, across = rng.uniform(left, right), rng.uniform(top, bottom), rng.uniform(*size)
        box = (max(left, x - across), max(top, y - across * 0.6), min(right - 1, x + across), min(bottom - 1, y + across * 0.6))
        draw.ellipse(box, fill=rng.choice(tones))


def texture() -> Image.Image:
    rng = random.Random("the small outsides")
    picture = Image.new("RGB", (SIDE, SIDE), (60, 50, 38))
    draw = ImageDraw.Draw(picture)
    upright = (math.pi * 0.44, math.pi * 0.56)
    draw.rectangle((BRUSH[0], BRUSH[1], BRUSH[2] - 1, BRUSH[3] - 1), fill=(78, 68, 54))
    strokes(draw, BRUSH, rng, 2600, ((126, 111, 90), (104, 92, 74), (146, 131, 105), (91, 78, 60), (116, 103, 86)), (30, 120), upright, (2, 4))
    for band in (BRUSH[1] + 90, BRUSH[1] + 230):
        for x in range(BRUSH[0], BRUSH[2], 7):
            draw.line([(x, band + rng.uniform(-3, 3)), (x + 9, band + rng.uniform(-3, 3))], fill=(70, 56, 40), width=6)
    draw.rectangle((MUD[0], MUD[1], MUD[2] - 1, MUD[3] - 1), fill=(112, 93, 70))
    blots(draw, MUD, rng, 700, ((122, 102, 77), (101, 83, 62), (131, 112, 86), (93, 77, 58)), (5, 34))
    strokes(draw, MUD, rng, 420, ((150, 134, 100), (168, 152, 114), (118, 102, 74)), (20, 90), upright, (2, 3))
    draw.rectangle((THORN[0], THORN[1], THORN[2] - 1, THORN[3] - 1), fill=(56, 47, 37))
    strokes(draw, THORN, rng, 900, ((99, 82, 62), (81, 68, 52), (118, 99, 76), (64, 56, 44)), (10, 60), (-math.pi, math.pi), (2, 4))
    draw.rectangle((WOOD[0], WOOD[1], WOOD[2] - 1, WOOD[3] - 1), fill=(104, 78, 52))
    strokes(draw, WOOD, rng, 700, ((121, 92, 61), (88, 66, 44), (139, 108, 73)), (30, 140), (-0.03, 0.03), (2, 4))
    draw.rectangle((REED[0], REED[1], REED[2] - 1, REED[3] - 1), fill=(150, 124, 76))
    strokes(draw, REED, rng, 2400, ((188, 161, 103), (166, 138, 84), (205, 180, 122), (139, 113, 70)), (25, 90), upright, (2, 3))
    for course in range(1, 5):
        y = REED[1] + course * 56
        draw.line([(REED[0], y), (REED[2] - 1, y)], fill=(104, 82, 48), width=7)
    draw.rectangle((STONE[0], STONE[1], STONE[2] - 1, STONE[3] - 1), fill=(82, 80, 74))
    for row in range(5):
        x = STONE[0] - rng.randint(0, 60)
        while x < STONE[2]:
            wide, y = rng.randint(60, 120), STONE[1] + row * 58
            tone = rng.choice(((132, 128, 118), (116, 112, 104), (143, 137, 124), (104, 104, 96)))
            draw.rounded_rectangle((max(STONE[0], x + 3), y + 3, min(STONE[2] - 1, x + wide - 3), min(STONE[3] - 1, y + 55)), 16, fill=tone)
            x += wide
    draw.rectangle((DARK[0], DARK[1], DARK[2] - 1, DARK[3] - 1), fill=(24, 20, 16))
    blots(draw, DARK, rng, 80, ((30, 27, 22), (22, 26, 24)), (8, 40))
    draw.rectangle((BOARD[0], BOARD[1], BOARD[2] - 1, BOARD[3] - 1), fill=(157, 124, 82))
    strokes(draw, BOARD, rng, 260, ((172, 138, 93), (139, 108, 72)), (40, 170), (-0.03, 0.03), (2, 4))
    draw.rectangle((BOARD[0] + 14, BOARD[1] + 14, BOARD[2] - 15, BOARD[3] - 15), outline=(92, 66, 42), width=9)
    for line, word in enumerate(SIGN_WORDS):
        stamp = Image.new("L", (80, 14), 0)
        ImageDraw.Draw(stamp).text((0, 0), word, font=ImageFont.load_default_imagefont(), fill=255)
        stamp = stamp.crop(stamp.getbbox())
        wide = 420 if len(word) > 6 else 360
        stamp = stamp.resize((wide, 78), Image.Resampling.BILINEAR).point(lambda v: 255 if v > 110 else 0)
        picture.paste((150, 28, 22), (BOARD[0] + (512 - wide) // 2, BOARD[1] + 40 + line * 100), stamp)
    return picture


def quad(made: Shape, points, out, region, spans=((0, 1), (1, 1), (1, 0), (0, 0)), tone=WHITE) -> None:
    made.flat([tuple(p) for p in points], tuple(out), tone, 1.0, [uv(region, *span) for span in spans])


def stick(made: Shape, start, end, thick: float, thin: float, region, sides: int = 4) -> None:
    start, end = np.array(start, float), np.array(end, float)
    way = end - start
    aside = np.cross(way, (0.0, 1.0, 0.0))
    if np.linalg.norm(aside) < 1e-6:
        aside = np.array((1.0, 0.0, 0.0))
    aside = aside / np.linalg.norm(aside)
    up = np.cross(aside, way) / max(1e-9, float(np.linalg.norm(way)))
    around = [aside * math.cos(k * math.tau / sides) + up * math.sin(k * math.tau / sides) for k in range(sides + 1)]
    long = min(1.0, float(np.linalg.norm(way)) / 4.0)
    for k, (a, b) in enumerate(pairwise(around)):
        quad(made, (start + a * thick, start + b * thick, end + b * thin, end + a * thin), a + b, region,
             ((0.0, k / sides), (0.0, (k + 1) / sides), (long, (k + 1) / sides), (long, k / sides)))
    for centre, size, out, ring in ((end, thin, way, around), (start, thick, -way, around)):
        quad(made, [centre + ring[k] * size for k in (0, 1, 2, 3)] if sides == 4 else [centre + ring[k] * size for k in range(sides)],
             out, region, ((0.4, 0.4), (0.5, 0.4), (0.5, 0.5), (0.4, 0.5))[:sides])


def hut(made: Shape, spot, rng: random.Random) -> None:
    x, z, wide, deep, wall, rise = spot
    sides = 20
    swell = [1.0 + rng.uniform(-0.07, 0.07) for _ in range(sides)]
    heads = [wall + rng.uniform(-0.12, 0.12) for _ in range(sides)]

    def at(k: int, share: float, height: float) -> np.ndarray:
        turn = k * math.tau / sides
        return np.array((x + wide * share * swell[k % sides] * math.sin(turn), height, z + deep * share * swell[k % sides] * math.cos(turn)))

    for k in range(sides):
        out = np.array((math.sin((k + 0.5) * math.tau / sides), 0.3, math.cos((k + 0.5) * math.tau / sides)))
        span = (k % 5) / 5
        quad(made, (at(k, 1.0, 0.0), at(k + 1, 1.0, 0.0), at(k + 1, 0.93, heads[(k + 1) % sides]), at(k, 0.93, heads[k])), out, BRUSH,
             ((span, 1), (span + 0.2, 1), (span + 0.2, 0.05), (span, 0.05)))
        courses = ((1.04, 0.0), (0.82, 0.55), (0.52, 0.86), (0.16, 1.0))
        for step, ((low, low_up), (high, high_up)) in enumerate(pairwise(courses)):
            points = [at(k, low, heads[k] + rise * low_up - (0.06 if step == 0 else 0.0)),
                      at(k + 1, low, heads[(k + 1) % sides] + rise * low_up - (0.06 if step == 0 else 0.0)),
                      at(k + 1, high, heads[(k + 1) % sides] + rise * high_up), at(k, high, heads[k] + rise * high_up)]
            quad(made, points, out + np.array((0.0, 0.8 + step, 0.0)), MUD, ((span, low_up), (span + 0.2, low_up), (span + 0.2, high_up), (span, high_up)))
        apex = np.array((x, wall + rise * 1.03, z))
        top = [at(k, 0.16, heads[k] + rise), at(k + 1, 0.16, heads[(k + 1) % sides] + rise), apex]
        made.flat([tuple(p) for p in top], (0.0, 1.0, 0.0), WHITE, 1.0, [uv(MUD, 0.3, 0.3), uv(MUD, 0.5, 0.3), uv(MUD, 0.4, 0.5)])
    for k in range(sides):
        if rng.random() < 0.55:
            base = at(k, 0.9, heads[k] + 0.08)
            crown = np.array((x + rng.uniform(-0.3, 0.3), wall + rise + rng.uniform(0.05, 0.4), z + rng.uniform(-0.3, 0.3)))
            stick(made, base, crown, 0.055, 0.025, WOOD)
        for _ in range(2):
            turn = rng.uniform(-0.5, 0.5)
            base = at(k, 1.02, rng.uniform(0.2, wall))
            tip = base + np.array((math.sin(k * math.tau / sides + turn) * 0.3, rng.uniform(0.2, 0.55), math.cos(k * math.tau / sides + turn) * 0.3))
            stick(made, base, tip, 0.03, 0.006, THORN, 3)


def doorway(made: Shape) -> None:
    x, z, _wide, deep, _wall, _rise = HUTS[0]
    face = z + deep * 1.07
    quad(made, ((x - 0.48, 0.0, face + 0.05), (x + 0.48, 0.0, face + 0.05), (x + 0.4, 1.12, face - 0.04), (x - 0.4, 1.12, face - 0.04)), (0, 0, 1), DARK)
    for side in (-0.55, 0.55):
        stick(made, (x + side, 0.0, face + 0.09), (x + side * 0.86, 1.22, face + 0.02), 0.085, 0.07, WOOD)
    stick(made, (x - 0.66, 1.2, face + 0.05), (x + 0.66, 1.24, face + 0.05), 0.1, 0.1, WOOD)


def thorn_wall(made: Shape, rng: random.Random) -> None:
    pieces = 56
    lumps = [(1.0 + rng.uniform(-0.03, 0.03), rng.uniform(0.95, 1.45)) for _ in range(pieces)]

    def at(k: int, inward: float, height: float) -> np.ndarray:
        turn = k * math.tau / pieces
        reach = (WALL_RADIUS * lumps[k % pieces][0] - inward)
        return np.array((reach * math.sin(turn), height, reach * math.cos(turn)))

    for k in range(pieces):
        turn = (k + 0.5) * math.tau / pieces
        if any(abs(math.remainder(turn - gate, math.tau)) < GATE_HALF for gate in GATES):
            continue
        out = np.array((math.sin(turn), 0.0, math.cos(turn)))
        tall, next_tall = lumps[k][1], lumps[(k + 1) % pieces][1]
        span = (k % 6) / 6
        for low, high, side in (((0.0, 0.0), (0.18, 1.0), out), ((0.55, 0.0), (0.38, 1.0), -out)):
            quad(made, (at(k, low[0], 0.0), at(k + 1, low[0], 0.0), at(k + 1, high[0], next_tall * high[1]), at(k, high[0], tall * high[1])), side, THORN,
                 ((span, 1), (span + 0.16, 1), (span + 0.16, 0), (span, 0)))
        quad(made, (at(k, 0.18, tall), at(k + 1, 0.18, next_tall), at(k + 1, 0.38, next_tall), at(k, 0.38, tall)), (0, 1, 0), THORN,
             ((span, 0.3), (span + 0.16, 0.3), (span + 0.16, 0.6), (span, 0.6)))
        for _ in range(16):
            inward, height = rng.uniform(-0.05, 0.6), rng.uniform(0.15, 1.0) * tall
            base = at(k, inward, height) + out * 0.0
            lean = np.array((rng.uniform(-0.45, 0.45), rng.uniform(0.05, 0.6), rng.uniform(-0.45, 0.45)))
            tip = base + lean
            reach = math.hypot(tip[0], tip[2])
            if reach > WALL_RADIUS + 0.4:
                tip[[0, 2]] *= (WALL_RADIUS + 0.4) / reach
            stick(made, base, tip, 0.035, 0.005, THORN, 3)


def hidden_village() -> Shape:
    made = Shape("hidden-village")
    for spot in HUTS:
        hut(made, spot, made.rng)
    doorway(made)
    thorn_wall(made, made.rng)
    return made


def reed_well() -> Shape:
    made = Shape("reed-well")
    sides = 12
    for k in range(sides):
        a, b = (k * math.tau / sides, (k + 1) * math.tau / sides)
        out = np.array((math.sin((a + b) / 2), 0.0, math.cos((a + b) / 2)))
        ring = {r: (np.array((r * math.sin(a), 0.0, r * math.cos(a))), np.array((r * math.sin(b), 0.0, r * math.cos(b)))) for r in (0.95, 0.68)}
        rise = np.array((0.0, 0.62, 0.0))
        span = (k % 4) / 4
        across = ((span, 0.5), (span + 0.25, 0.5), (span + 0.25, 0.0), (span, 0.0))
        quad(made, (ring[0.95][0], ring[0.95][1], ring[0.95][1] + rise, ring[0.95][0] + rise), out, STONE, across)
        quad(made, (ring[0.68][0], ring[0.68][1], ring[0.68][1] + rise, ring[0.68][0] + rise), -out, STONE, across)
        quad(made, (ring[0.95][0] + rise, ring[0.95][1] + rise, ring[0.68][1] + rise, ring[0.68][0] + rise), (0, 1, 0), STONE, across)
        water = [ring[0.68][0] + rise * 0.7, ring[0.68][1] + rise * 0.7, np.array((0.0, 0.62 * 0.7, 0.0))]
        made.flat([tuple(p) for p in water], (0.0, 1.0, 0.0), WHITE, 1.0, [uv(DARK, 0.2, 0.2), uv(DARK, 0.8, 0.2), uv(DARK, 0.5, 0.8)])
    for x, z in ((-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)):
        stick(made, (x, 0.0, z), (x, 2.05, z), 0.1, 0.09, WOOD)
    eaves = [np.array((x * 1.45, 1.9, z * 1.45)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    apex = np.array((0.0, 3.0, 0.0))
    for a, b in pairwise([*eaves, eaves[0]]):
        out = unit(tuple((a + b) / 2 - np.array((0.0, 0.6, 0.0))))
        made.flat([tuple(a), tuple(b), tuple(apex)], out, WHITE, 1.0, [uv(REED, 0.0, 1.0), uv(REED, 1.0, 1.0), uv(REED, 0.5, 0.0)])
        made.flat([tuple(a), tuple(b), (0.0, 2.45, 0.0)], tuple(-v for v in out), (0.6, 0.6, 0.6), 1.0, [uv(REED, 0.0, 1.0), uv(REED, 1.0, 1.0), uv(REED, 0.5, 0.0)])
        stick(made, a, b, 0.06, 0.06, REED)
        stick(made, a, apex, 0.07, 0.05, REED)
    stick(made, (0.0, 2.85, 0.0), (0.0, 3.3, 0.0), 0.12, 0.04, REED, 4)
    return made


def tavern_sign() -> Shape:
    made = Shape("tavern-sign")
    for side in (-1.35, 1.35):
        stick(made, (side, 0.0, 0.0), (side, 2.9, 0.0), 0.11, 0.09, WOOD)
    stick(made, (-1.55, 2.82, 0.0), (1.55, 2.82, 0.0), 0.09, 0.09, WOOD)
    low, high, half = 1.25, 2.6, 1.2
    for z, sign in ((0.07, 1.0), (-0.07, -1.0)):
        quad(made, ((-half * sign, low, z), (half * sign, low, z), (half * sign, high, z), (-half * sign, high, z)), (0, 0, sign), BOARD)
    for a, b, out in (((-half, low), (half, low), (0, -1, 0)), ((half, low), (half, high), (1, 0, 0)), ((half, high), (-half, high), (0, 1, 0)),
                      ((-half, high), (-half, low), (-1, 0, 0))):
        quad(made, ((*a, 0.07), (*b, 0.07), (*b, -0.07), (*a, -0.07)), out, WOOD)
    return made


PARTS = {"hidden-village": hidden_village, "reed-well": reed_well, "tavern-sign": tavern_sign}


def glb(shape: Shape, picture: bytes) -> bytes:
    rows, order = faces_of(shape)
    used, order = np.unique(order, return_inverse=True)
    pos = rows[used, :3].astype("<f4")
    blocks = [("POSITION", pos, 5126, "VEC3", {"min": pos.min(0).tolist(), "max": pos.max(0).tolist()}),
              ("NORMAL", rows[used, 3:6].astype("<f4"), 5126, "VEC3", {}), ("TEXCOORD_0", rows[used, 10:12].astype("<f4"), 5126, "VEC2", {}),
              ("", order.astype("<u4").reshape(-1), 5125, "SCALAR", {})]
    look = {"name": shape.name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.96}}
    model = Model(packed(shape.name, blocks, look, {}))
    model.doc["images"] = [{"name": "outsides_paint", "mimeType": "image/png"}]
    model.doc["textures"] = [{"source": 0, "sampler": 0}]
    model.doc["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}]
    model.pictures[0] = picture
    return model.packed()


def built() -> dict[str, bytes]:
    out = io.BytesIO()
    texture().save(out, format="PNG", optimize=True)
    return {name: glb(make(), out.getvalue()) for name, make in PARTS.items()}


def main() -> None:
    ask = argparse.ArgumentParser(description="Model the parts the small outsides of camp_outsides.json need beside the kit's")
    ask.add_argument("--out", default=str(FOLDER))
    out = Path(ask.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    for name, data in built().items():
        (out / f"{name}.glb").write_bytes(data)


if __name__ == "__main__":
    main()
