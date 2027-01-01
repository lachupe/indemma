"""What stands over the gate of Fornost (17857): the oil pot on its axis and the barred opening in the floor, made of plain shapes in the house kit's scanned materials, and the sheet with the picture of the passage below.
Usage: python3 -m tools.house_lab.fornost_gatehouse [--out FOLDER] [--glimpse PICTURE]
PICTURE is what tools/blender/gate_glimpse.py renders."""
from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np
from PIL import Image

from tools.house_lab import ring_parts
from tools.house_lab.inlay_stones import pictures, sheet
from tools.house_lab.ring_parts import BASE, FRAME, OUTER, Part, iron_tone, muted, unit
from tools.house_lab.textured_props import lathe

OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "house_parts" / "fornost_gatehouse"
TIMBERED = "bree_timber"
UP, EAST, SOUTH = (0.0, 1.0, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0)
AXIS, TILT, OIL = 1.4, math.radians(24.0), -0.03
FRAME_AT, BACK = 0.96, -1.0
POT = ((-0.74, 0.16), (-0.72, 0.3), (-0.64, 0.45), (-0.5, 0.56), (-0.3, 0.615), (-0.075, 0.615), (-0.07, 0.645), (0.07, 0.645), (0.075, 0.6),
       (0.2, 0.575), (0.27, 0.64), (0.3, 0.655), (0.315, 0.64), (0.3, 0.6), (0.21, 0.535), (0.0, 0.55), (-0.45, 0.5))

GLIMPSE, HOLE = "passage-below", (2.2, 1.0)
CURB_WIDE, CURB_HIGH, BARS_AT = 0.17, 0.17, 0.115


def wood(part, start, end, across, wide, high, light=0.8):
    ahead = unit(np.asarray(end, float) - np.asarray(start, float))
    across = unit(np.asarray(across, float))
    part.beam(start, end, across, np.cross(ahead, across), wide, high, muted(part.rng, light, 0.08), BASE, part.rng.random(), 5, 0.014, 0.004)


def rod(part, points, radius, sides=10, east=UP):
    part.round([(p, radius, [1.0] * sides) for p in points], iron_tone(part.rng), OUTER, part.rng.random(), sides, east=east, capped=True)


def bolt(part, at, way, radius=0.026):
    at, way = np.asarray(at, float), unit(way)
    east = UP if abs(way[1]) < 0.9 else EAST
    part.round([(at - way * 0.01, radius, [1.0] * 8), (at + way * 0.012, radius * 0.85, [1.0] * 8), (at + way * 0.02, radius * 0.4, [1.0] * 8)], iron_tone(part.rng), OUTER, part.rng.random(), 8, east=east, capped=True)


def chain(part, start, end, link=0.085, thick=0.011):
    start, end = np.asarray(start, float), np.asarray(end, float)
    way, reach = unit(end - start), float(np.linalg.norm(end - start))
    sides = (unit(np.cross(way, EAST)), unit(np.cross(np.cross(way, EAST), way)))
    count = max(1, round(reach / (link * 0.72)))
    for i in range(count):
        middle, beside, off = start + way * reach * (i + 0.5) / count, sides[i % 2], sides[1 - i % 2]
        ring = [middle + way * math.cos(a) * link * 0.5 + beside * math.sin(a) * link * 0.29 for a in np.linspace(0.0, math.tau, 13)]
        part.round([(p, thick, [1.0] * 6) for p in ring], iron_tone(part.rng), OUTER, part.rng.random(), 6, east=off)


def tipped(point):
    x, y, z = point
    return np.array((x, AXIS + y * math.cos(TILT) - z * math.sin(TILT), y * math.sin(TILT) + z * math.cos(TILT)))


def tip(part, first):
    for i in range(first, len(part.rows)):
        row = part.rows[i]
        normal = tipped(row[3:6]) - np.array((0.0, AXIS, 0.0))
        part.rows[i] = (*tipped(row[:3]), *normal, *row[6:])


def pot(part):
    first = len(part.rows)
    lathe(part, 0.0, 0.0, POT, (0.86, 0.84, 0.82), OUTER, part.rng.random(), 32)
    for i in range(first, len(part.rows)):
        x, y, z, *rest = part.rows[i]
        if y > 0.15 and math.hypot(x, z) > 0.5:
            lip = math.exp(-((math.atan2(x, z) / 0.3) ** 2)) * (y - 0.15) / 0.16
            part.rows[i] = (x, y - 0.03 * lip, z + 0.13 * lip, *rest)
    for k in range(16):
        turn = math.tau * (k + 0.5) / 16
        bolt(part, (0.645 * math.sin(turn), 0.0, 0.645 * math.cos(turn)), (math.sin(turn), 0.0, math.cos(turn)), 0.022)
    rod(part, [(0.05 * math.cos(a), -0.52 + 0.075 * math.sin(a), -0.6 - 0.02 * math.sin(a)) for a in np.linspace(0.0, math.tau, 15)], 0.014, 8, SOUTH)
    tip(part, first)
    for way in (-1.0, 1.0):
        rod(part, [(way * x, AXIS, 0.0) for x in (0.6, 0.75, 1.16)], 0.045, 12)
        rod(part, [(way * x, AXIS, 0.0) for x in (0.63, 0.7)], 0.095, 12)
    inside = []
    for k in range(32):
        turn = math.tau * k / 32
        x, z = 0.545 * math.sin(turn), 0.545 * math.cos(turn)
        inside.append(tipped((x, (OIL + z * math.sin(TILT)) / math.cos(TILT), z)))
    heart = sum(inside) / len(inside)
    dark, seed = (0.16, 0.12, 0.07), part.rng.random()
    middle = part.vertex(heart, UP, dark, OUTER, seed)
    ring = [part.vertex(p, UP, dark, OUTER, seed) for p in inside]
    for k in range(32):
        part.turned([middle, ring[k - 1], ring[k]], np.array(UP))


def trestle(part, way):
    x = way * FRAME_AT
    wood(part, (x, 0.08, -1.22), (x, 0.08, 0.52), EAST, 0.08, 0.08, 0.74)
    for z in (-0.46, 0.44):
        wood(part, (x, 0.14, z), (x, AXIS - 0.03, z * 0.2), EAST, 0.06, 0.07)
    wood(part, (x, 0.72, -0.3), (x, 0.72, 0.29), EAST, 0.045, 0.05, 0.86)
    wood(part, (x, AXIS - 0.075, -0.2), (x, AXIS - 0.075, 0.2), EAST, 0.085, 0.055, 0.7)
    wood(part, (x, 0.14, BACK), (x, 2.32, BACK), EAST, 0.065, 0.065)
    wood(part, (x, 0.95, BACK), (x, 1.24, -0.12), EAST, 0.04, 0.045, 0.86)
    arch = [(x, AXIS - 0.02 + 0.075 * math.sin(a), 0.075 * math.cos(a)) for a in np.linspace(0.0, math.pi, 9)]
    for off in (-0.035, 0.0, 0.035):
        rod(part, [np.array(p) + np.array((off, 0.0, 0.0)) for p in arch], 0.02, 8, EAST)
    for z in (-0.13, 0.13):
        bolt(part, (x, AXIS - 0.02, z), UP, 0.03)
    for y, z in ((0.72, -0.27), (0.72, 0.26), (0.62, BACK), (0.95, BACK), (2.24, BACK)):
        bolt(part, (x + way * 0.066, y, z), (way, 0.0, 0.0), 0.028)


def winch(part):
    drum = part.rng.random()
    part.round([((x, 0.62, BACK), r, [1.0] * 14) for x, r in ((-0.88, 0.1), (-0.5, 0.1), (0.0, 0.1), (0.5, 0.1), (0.88, 0.1))], muted(part.rng, 0.8, 0.05), BASE, drum, 14, east=UP, capped=True)
    for x in (-0.3, 0.3):
        rod(part, [(x - 0.02, 0.62, BACK), (x + 0.02, 0.62, BACK)], 0.17, 18)
    turns = [(-0.2 + 0.4 * k / 96, 0.62 + 0.118 * math.sin(math.tau * k / 12), BACK + 0.118 * math.cos(math.tau * k / 12)) for k in range(97)]
    rod(part, turns, 0.02, 6, EAST)
    for way in (-1.0, 1.0):
        rod(part, [(way * x, 0.62, BACK) for x in (0.85, 1.2)], 0.03)
        hub = np.array((way * 1.19, 0.62, BACK))
        for k in range(2):
            a = 0.6 + way * 0.4 + math.pi * k
            tip_at = hub + np.array((0.0, 0.42 * math.sin(a), 0.42 * math.cos(a)))
            wood(part, hub, tip_at, EAST, 0.022, 0.028, 0.88)
            rod(part, [tip_at + np.array((way * x, 0.0, 0.0)) for x in (-0.03, 0.2)], 0.017)
    teeth = 16
    face = [(0.17 if k % 2 else 0.22) for k in range(teeth * 2)]
    ways = [np.array((0.0, math.sin(math.tau * k / len(face)), math.cos(math.tau * k / len(face)))) for k in range(len(face))]
    seed, tone = part.rng.random(), iron_tone(part.rng)
    heart = np.array((0.76, 0.62, BACK))
    for x, out in ((-0.02, (-1.0, 0.0, 0.0)), (0.02, (1.0, 0.0, 0.0))):
        side = [part.vertex(heart + np.array((x, 0.0, 0.0)) + w * r, out, tone, OUTER, seed) for w, r in zip(ways, face, strict=True)]
        middle = part.vertex(heart + np.array((x, 0.0, 0.0)), out, tone, OUTER, seed)
        for k in range(len(side)):
            part.turned([middle, side[k - 1], side[k]], np.array(out))
    for (a, r), (b, s) in pairwise([*zip(ways, face, strict=True), (ways[0], face[0])]):
        part.quad([heart + a * r - np.array((0.02, 0, 0)), heart + a * r + np.array((0.02, 0, 0)), heart + b * s + np.array((0.02, 0, 0)), heart + b * s - np.array((0.02, 0, 0))], tone, OUTER, seed, [a, a, b, b])
    wood(part, (-1.12, 2.4, BACK), (1.12, 2.4, BACK), SOUTH, 0.075, 0.085)
    rod(part, [(0.0, 2.32, BACK), (0.0, 2.2, BACK)], 0.02, 8, EAST)
    for x in (-0.045, 0.045):
        part.box((x - 0.01, 1.98, BACK - 0.05), (x + 0.01, 2.22, BACK + 0.05), iron_tone(part.rng), OUTER, part.rng.random(), 0.004)
    rod(part, [(-0.06, 2.06, BACK), (0.06, 2.06, BACK)], 0.016)
    lathe_wheel = [((x, 2.06, BACK), r, [1.0] * 16) for x, r in ((-0.032, 0.1), (-0.012, 0.08), (0.012, 0.08), (0.032, 0.1))]
    part.round(lathe_wheel, muted(part.rng, 0.84, 0.05), BASE, part.rng.random(), 16, east=UP, capped=True)
    ring = tipped((0.0, -0.595, -0.62))
    chain(part, ring, (0.0, 2.06, BACK + 0.095))
    chain(part, (0.0, 2.06, BACK - 0.095), (0.0, 0.66, BACK - 0.125))


def oil_pot():
    part = Part("fornost-oil-pot")
    pot(part)
    for way in (-1.0, 1.0):
        trestle(part, way)
    for z in (-1.12, 0.0):
        wood(part, (-FRAME_AT, 0.07, z), (FRAME_AT, 0.07, z), SOUTH, 0.06, 0.055, 0.72)
    winch(part)
    return part


def curb(part):
    x, z = HOLE[0] / 2, HOLE[1] / 2
    for way in (-1.0, 1.0):
        cuts = [-x - CURB_WIDE, -0.63 + part.rng.uniform(-0.1, 0.1), part.rng.uniform(-0.12, 0.12), 0.66 + part.rng.uniform(-0.1, 0.1), x + CURB_WIDE]
        for a, b in pairwise(cuts):
            low, high = sorted((way * z, way * (z + CURB_WIDE + part.rng.uniform(-0.012, 0.012))))
            part.box((a + 0.004, 0.0, low), (b - 0.004, CURB_HIGH + part.rng.uniform(-0.012, 0.0), high), muted(part.rng, 0.72, 0.12), FRAME, part.rng.uniform(0, 8), 0.02, 0.2)
        for a, b in ((-z + 0.002, part.rng.uniform(-0.08, 0.08)), (part.rng.uniform(-0.08, 0.08), z - 0.002)):
            low, high = sorted((way * x, way * (x + CURB_WIDE)))
            part.box((low, 0.0, a + 0.003), (high, CURB_HIGH + part.rng.uniform(-0.012, 0.0), b - 0.003), muted(part.rng, 0.72, 0.12), FRAME, part.rng.uniform(0, 8), 0.02, 0.2)


def barred_opening():
    part = Part("fornost-barred-opening")
    curb(part)
    x, z = HOLE[0] / 2 + 0.03, HOLE[1] / 2 + 0.03
    along = (-0.26, 0.26)
    for at in along:
        part.beam((-x, BARS_AT - 0.021, at), (x, BARS_AT - 0.021, at), SOUTH, UP, 0.026, 0.009, iron_tone(part.rng), OUTER, part.rng.random(), 7, 0.004, 0.0015)
    for k in range(8):
        across = (k - 3.5) * 0.275 + part.rng.uniform(-0.006, 0.006)
        rod(part, [(across, BARS_AT, -z), (across + part.rng.uniform(-0.006, 0.006), BARS_AT, 0.0), (across, BARS_AT, z)], 0.0135, 8)
        for at in along:
            bolt(part, (across, BARS_AT + 0.011, at), UP, 0.019)
    return part


PARTS = {"oil-pot-on-its-axis": (oil_pot, TIMBERED), "barred-opening": (barred_opening, TIMBERED)}


def build(name):
    if name == GLIMPSE:
        return sheet(name, *HOLE)
    make, finish = PARTS[name]
    rows, order = make().arrays()
    rows[:, 1] -= rows[:, 1].min()
    return ring_parts.glb(name, finish, rows, order)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUT_DIR)
    parser.add_argument("--glimpse", type=Path)
    given = parser.parse_args()
    out = given.out
    out.mkdir(parents=True, exist_ok=True)
    if given.glimpse:
        with Image.open(given.glimpse) as seen:
            for file, picture in pictures(GLIMPSE, seen.convert("RGB"), Image.new("RGB", seen.size, (128, 128, 255))).items():
                picture.save(out / file, optimize=True)
    for name in (*PARTS, GLIMPSE):
        fresh = out / f"{name}.glb.new"
        fresh.write_bytes(build(name))
        fresh.replace(out / f"{name}.glb")
        print(name, (out / f"{name}.glb").stat().st_size)


if __name__ == "__main__":
    main()
