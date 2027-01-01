"""Models the washing strung over Short Street in Fornost (3923): lines from house front to house front, whose cloths blow out in one wind.

    python3 -m tools.house_lab.fornost_laundry [--out FOLDER]

Writes one GLB a line and the picture pair they share, and prints each line's size and the height its lowest hem hangs at."""
from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from tools.house_lab import ring_parts
from tools.house_lab.inlay_stones import soft
from tools.house_lab.ring_parts import Part, unit

OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "house_parts" / "fornost_laundry"
PICTURES = ("fornost-washing.png", "fornost-washing-normal.png")
SIDE = 1024
CELLS = {"sheet": (0, 0, 384, 400), "blanket": (384, 0, 704, 400), "cloth": (704, 0, 1024, 400), "shirt": (0, 400, 400, 800), "tunic": (400, 400, 800, 800), "hose": (800, 400, 1024, 800),
         "rope": (0, 816, 1024, 848), "wood": (0, 864, 512, 1024), "iron": (512, 864, 1024, 1024)}
DYES = {"sheet": "e4ddcc", "blanket": "8b4a3a", "cloth": "d9ceb0", "shirt": "ded5bf", "tunic": "5f7480", "hose": "8a7a52", "rope": "a08a62", "wood": "7d6246", "iron": "4a4743"}
STEPS = 14


def shirt(wide, high, long):
    x = lambda share: 0.5 * wide + share * wide
    half = [(0.09, 0.03), (0.2, 0.05), (0.47, 0.36), (0.36, 0.47), (0.235, 0.3), (0.25 + long * 0.04, 0.97)]
    right = [(x(a), b * high) for a, b in half]
    return [*right, *[(x(-a), b * high) for a, b in reversed(half)], (x(-0.05), 0.075 * high), (x(0.05), 0.075 * high)]


def hose(wide, high):
    return [(0.1 * wide, 0.02 * high), (0.9 * wide, 0.02 * high), (0.96 * wide, 0.97 * high), (0.63 * wide, 0.98 * high), (0.52 * wide, 0.3 * high), (0.46 * wide, 0.3 * high), (0.36 * wide, 0.97 * high), (0.04 * wide, 0.98 * high)]


def painted():
    """The one picture of all cloths and its relief."""
    rng = np.random.default_rng(3923)
    colour, relief, keep = np.zeros((SIDE, SIDE, 3)), np.zeros((SIDE, SIDE)), np.full((SIDE, SIDE), True)
    for name, (x0, y0, x1, y1) in CELLS.items():
        wide, high = x1 - x0, y1 - y0
        down, along = np.mgrid[0:high, 0:wide]
        dye = np.array([int(DYES[name][i:i + 2], 16) for i in (0, 2, 4)], float)
        tone = np.tile(dye, (high, wide, 1))
        cloud = lambda reach, high=high, wide=wide: soft(rng.normal(0, 1, (high, wide)), reach)
        blotch = sum(field / max(field.std(), 1e-6) for field in (cloud(5), cloud(20)))
        lift = np.zeros((high, wide))
        if name in ("wood", "iron"):
            grain = soft(rng.normal(0, 1, (high, wide)), 1) if name == "iron" else np.repeat(soft(rng.normal(0, 1, (high, 1)), 1), wide, 1)
            tone = tone * (1 + 0.09 * grain / max(grain.std(), 1e-6) + 0.05 * blotch)[..., None]
            lift = grain
        elif name == "rope":
            strand = np.sin((along + down * 1.6) * math.tau / 16)
            tone, lift = tone * (0.82 + 0.2 * strand + 0.03 * blotch)[..., None], strand * 1.5
        else:
            if name == "blanket":
                for at, broad, stripe in ((0.12, 0.03, "d8c79c"), (0.19, 0.012, "46525a"), (0.5, 0.05, "46525a"), (0.5, 0.015, "d8c79c"), (0.81, 0.012, "46525a"), (0.88, 0.03, "d8c79c")):
                    tone[np.abs(down / high - at) < broad] = [int(stripe[i:i + 2], 16) for i in (0, 2, 4)]
            if name == "cloth":
                band = np.minimum.reduce([along, wide - 1 - along, down, high - 1 - down])
                diamond = (np.abs((along % 20) - 10) + np.abs((down % 20) - 10)) < 6
                tone[(band > 14) & (band < 20) | (band > 44) & (band < 50) | (band >= 20) & (band <= 44) & diamond] = (111, 62, 52)
            if name == "tunic":
                tone[(down > high * 0.9) & (down < high * 0.93)] = (190, 170, 120)
            weave = ((along // 2 + down // 2) % 2) * 2.0 - 1.0
            thread = np.repeat(rng.normal(0, 1, (1, wide)), high, 0) + np.repeat(rng.normal(0, 1, (high, 1)), wide, 1)
            tone = tone * (1 + 0.028 * weave + 0.022 * thread + 0.028 * blotch - 0.1 * np.clip(down / high - 0.86, 0, 1))[..., None]
            shape = Image.new("L", (wide, high), 0)
            edge = {"shirt": shirt(wide, high, 0.6), "tunic": shirt(wide, high, 1.3), "hose": hose(wide, high)}.get(name, [(5, 3), (wide - 6, 3), (wide - 5, high - 5), (4, high - 6)])
            ImageDraw.Draw(shape).polygon(edge, fill=255)
            hem = np.asarray(shape.filter(ImageFilter.MinFilter(9))) < 128
            stitch = hem & (np.asarray(shape.filter(ImageFilter.MinFilter(7))) >= 128) & ((along + down) % 6 < 4)
            tone = tone * np.where(hem, 0.93, 1.0)[..., None] * np.where(stitch, 0.72, 1.0)[..., None]
            keep[y0:y1, x0:x1] = np.asarray(shape) > 127
            crease = sum(np.sin((along * math.cos(a) + down * math.sin(a)) / span + 1.4 * blotch) for a, span in ((0.25, 13.0), (-0.4, 21.0)))
            lift = 0.35 * weave + 0.9 * crease + 1.2 * hem
        colour[y0:y1, x0:x1], relief[y0:y1, x0:x1] = tone, lift
    dx, dy = (np.roll(relief, -1, 1) - np.roll(relief, 1, 1)) * 0.22, (np.roll(relief, -1, 0) - np.roll(relief, 1, 0)) * 0.22
    normals = np.stack((-dx, dy, np.ones_like(dx)), 2)
    normals /= np.linalg.norm(normals, axis=2, keepdims=True)
    rgba = Image.fromarray(np.dstack((np.clip(colour, 0, 255), keep * 255.0)).astype(np.uint8), "RGBA")
    bumps = Image.fromarray(np.uint8((normals + 1) * 127.5), "RGB").resize((SIDE // 2, SIDE // 2), Image.Resampling.LANCZOS)
    return rgba.quantize(224, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE), bumps.quantize(128, dither=Image.Dither.NONE)


def on(cell, across, down):
    x0, y0, x1, y1 = CELLS[cell]
    return (x0 + 1 + across * (x1 - x0 - 2)) / SIDE, (y0 + 1 + down * (y1 - y0 - 2)) / SIDE


def grid(part, spots, lies, tone):
    """A sheet of points with the normals of its own bends."""
    ahead, down = np.gradient(spots, axis=0), np.gradient(spots, axis=1)
    out = np.cross(down, ahead)
    ids = [[part.vertex(spots[i, k], out[i, k], tone, *lies(i, k)) for k in range(spots.shape[1])] for i in range(spots.shape[0])]
    for i in range(spots.shape[0] - 1):
        for k in range(spots.shape[1] - 1):
            part.turned([ids[i][k], ids[i][k + 1], ids[i + 1][k + 1], ids[i + 1][k]], out[i, k])


def cord(part, path, radius):
    sides, run = 6, 0.0
    rows = []
    for i, at in enumerate(path):
        ahead = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
        first = unit(np.cross(ahead, (0.0, 0.31, 0.95)))
        second = np.cross(ahead, first)
        run += float(np.linalg.norm(at - path[max(i - 1, 0)]))
        ways = [first * math.cos(math.tau * k / sides) + second * math.sin(math.tau * k / sides) for k in range(sides + 1)]
        rows.append([(at + way * radius, way, on("rope", (run * 0.35) % 1.0, 0.1 + 0.8 * k / sides)) for k, way in enumerate(ways)])
    for low, high in pairwise(rows):
        for k in range(sides):
            part.turned([part.vertex(at, way, (0.95, 0.95, 0.95), *lie) for at, way, lie in (low[k], low[k + 1], high[k + 1], high[k])], low[k][1])


def peg(part, at, tone):
    wood = on("wood", part.rng.random(), part.rng.random())
    part.box(at + np.array((-0.011, -0.075, -0.024)), at + np.array((0.011, 0.045, 0.024)), tone, *wood, 0.004)


def hanging(part, line, start, cell, wide, long, blow, tone):
    """One cloth from its pegs down: each thread of it swings out by `blow` radians and a ripple runs through it, its length unchanged."""
    rng = part.rng
    columns = max(6, round(wide * 11))
    phase, lean = rng.uniform(0, math.tau), rng.uniform(-0.35, 0.35)
    pegs = max(1, round(wide / 0.75))
    spots = np.zeros((columns + 1, STEPS + 1, 3))
    for i in range(columns + 1):
        share = i / columns
        slack = 0.035 * math.sin(math.pi * ((share * pegs) % 1.0)) ** 2
        at = line(start + wide * share) + np.array((0.0, -slack, 0.0))
        spots[i, 0] = at
        belly = 0.55 + 0.45 * math.sin(math.pi * share)
        for k in range(STEPS):
            down = (k + 0.5) / STEPS
            fold = 0.3 * down ** 0.7 * math.sin(share * wide * 7.5 + phase + 1.6 * down)
            angle = blow * belly * (1.15 - 0.5 * down) + fold + 0.42 * blow * math.sin(math.tau * (down * 1.15 + lean * share) + phase)
            step = long / STEPS
            spots[i, k + 1] = spots[i, k] + np.array((0.12 * step * math.cos(share * wide * 7.5 + phase) * down, -math.cos(angle) * step, math.sin(angle) * step))
    grid(part, spots, lambda i, k: on(cell, i / columns, k / STEPS), tone)
    for i in range(pegs + 1):
        inside = {"shirt": 0.33, "tunic": 0.33, "hose": 0.14}.get(cell, 0.03)
        peg(part, line(start + wide * (inside + (1 - 2 * inside) * i / pegs)), (0.8 + 0.2 * rng.random(),) * 3)


def hook(part, end, way):
    """An iron stay let into the wall `way` leads to: its arm, its strut and the eye the rope is tied to."""
    iron, way = on("iron", part.rng.random(), part.rng.random()), np.asarray(way, float)
    reach = float(np.linalg.norm(way))
    beside = np.cross(way / reach, (0.0, 1.0, 0.0))
    at = lambda out, rise: end + way / reach * out + np.array((0.0, rise, 0.0))
    part.round([(at(out, rise), 0.017, [1.0] * 8) for out, rise in ((reach, 0.05), (0.2, 0.05), (0.05, 0.035), (0.0, 0.0))], (0.9, 0.9, 0.9), *iron, 8, east=beside, capped=True)
    part.round([(at(out, rise), 0.013, [1.0] * 8) for out, rise in ((reach, -0.3), (reach * 0.3, 0.03))], (0.8, 0.8, 0.8), *iron, 8, east=beside, capped=True)
    ring = [(end + np.array((0.045 * math.cos(a), -0.02 + 0.045 * math.sin(a), 0.0)), 0.009, [1.0] * 6) for a in np.linspace(0, math.tau, 13)]
    part.round(ring, (0.9, 0.9, 0.9), *iron, 6, east=(0.0, 0.0, 1.0))


def row(name, rope_end, stay, top, sag, washing):
    """The points of one line, its lowest hem at 0, its faces, and the height that hem hangs at."""
    part = Part(name)
    line = lambda x: np.array((x, top - sag * (1.0 - (x / rope_end) ** 2), 0.0))
    for way in (-1.0, 1.0):
        hook(part, line(way * rope_end), (way * stay[0], 0.0, stay[1]))
        cord(part, [line(way * rope_end) + np.array((-way * 0.05 * k, 0.012 * math.sin(k * 2.2), 0.02 * math.cos(k * 2.2))) for k in range(6)], 0.013)
    cord(part, [line(x) for x in np.linspace(-rope_end, rope_end, 41)], 0.0095)
    for start, cell, wide, long, blow, tone in washing:
        hanging(part, line, start, cell, wide, long, blow, tone)
    rows, order = part.arrays()
    low = float(rows[:, 1].min())
    rows[:, 1] -= low
    return rows, order, low


WHITE, CREAM, GREYED = (1.0, 1.0, 1.0), (1.0, 0.95, 0.86), (0.86, 0.88, 0.9)
OVER_A = ((-5.6, "sheet", 1.9, 1.95, 0.88, WHITE), (-3.35, "shirt", 0.95, 0.95, 0.4, CREAM), (-2.2, "hose", 0.5, 0.98, 0.36, WHITE), (-1.45, "blanket", 1.75, 1.75, 0.72, WHITE),
          (0.6, "sheet", 1.95, 1.9, 0.98, GREYED), (2.8, "tunic", 1.0, 1.1, 0.42, WHITE), (4.05, "cloth", 1.35, 1.3, 0.75, WHITE))
OVER_B = ((-5.3, "tunic", 1.0, 1.1, 0.45, (0.92, 0.8, 0.66)), (-4.05, "sheet", 2.0, 1.95, 0.92, CREAM), (-1.8, "cloth", 1.4, 1.45, 0.74, WHITE), (-0.15, "shirt", 0.95, 1.0, 0.42, WHITE),
          (1.0, "shirt", 0.8, 0.8, 0.44, GREYED), (2.05, "blanket", 1.7, 1.7, 0.8, (0.72, 0.86, 0.8)), (4.0, "hose", 0.48, 0.95, 0.35, GREYED), (4.7, "hose", 0.45, 0.85, 0.4, WHITE))
FRONT = ((-2.3, "shirt", 0.9, 0.95, 0.24, WHITE), (-1.2, "hose", 0.48, 0.95, 0.2, WHITE), (-0.5, "cloth", 1.25, 1.2, 0.26, CREAM), (0.95, "tunic", 0.95, 1.05, 0.24, GREYED), (1.98, "shirt", 0.55, 0.55, 0.26, CREAM))
PARTS = {"washing-over-the-road-a": (7.4, (0.55, 0.0), 4.95, 0.34, OVER_A), "washing-over-the-road-b": (7.4, (0.55, 0.0), 4.8, 0.36, OVER_B), "washing-between-houses": (2.85, (0.0, -1.2), 3.85, 0.12, FRONT)}


def build(name):
    rows, order, _ = row(name, *PARTS[name])
    return ring_parts.glb("fornost_washing", "fornost_washing", rows, order, PICTURES)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, default=OUT_DIR)
    out = parser.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    for file, picture in zip(PICTURES, painted(), strict=True):
        picture.save(out / file, optimize=True)
    for name in PARTS:
        fresh = out / f"{name}.glb.new"
        fresh.write_bytes(build(name))
        fresh.replace(out / f"{name}.glb")
        rows, order, low = row(name, *PARTS[name])
        print(name, len(order), np.ptp(rows[:, :3], axis=0).round(3), "hem at", round(low, 3))


if __name__ == "__main__":
    main()
