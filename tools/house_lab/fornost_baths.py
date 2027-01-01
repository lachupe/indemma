"""The basin of the Thermal Baths of Fornost (3915), made of dressed stones in the house kit's scanned materials. Its water is real water, named in data/props/imported_pieces.json.
Usage: python3 -m tools.house_lab.fornost_baths [--out FOLDER]"""
from __future__ import annotations

import argparse
import math
from pathlib import Path

from tools.house_lab import ring_parts
from tools.house_lab.ring_parts import BASE, Part, muted
from tools.house_lab.textured_props import lathe

OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "house_parts" / "fornost_baths"
FINISH = "fornost_ashlar"
LEVEL, WATER = 0.33, 5.6
BED, SEAT, WALL, CORE, COPING = 0.06, 0.2, 0.3, 0.385, 0.43
PAVING = ((0.7, 1.75, 9), (1.75, 2.85, 15), (2.85, 3.95, 21), (3.95, 5.0, 27))
SULPHUR = (1.0, 0.87, 0.56)


def spot(radius, turn, high):
    return (radius * math.sin(turn), high, radius * math.cos(turn))


def slab(part, near, far, start, end, low, high, tone, joint=0.006, bevel=0.018, soil=0.0):
    ends = lambda r: (start + joint / r, end - joint / r)
    ring = [(far, ends(far)[0]), (far, ends(far)[1]), (near, ends(near)[1]), (near, ends(near)[0])]
    part.hexa([spot(r, a, y) for y in (low, high) for r, a in ring], tone, BASE, part.rng.uniform(0, 8), bevel, soil)


def stained(part, light, spread, share):
    return tuple(c * (1.0 - share + share * s) for c, s in zip(muted(part.rng, light, spread), SULPHUR, strict=True))


def course(part, count, near, far, low, high, light, share, **more):
    first = part.rng.random()
    cuts = [math.tau * (k + first + part.rng.uniform(-0.12, 0.12)) / count for k in range(count)]
    for start, end in zip(cuts, [*cuts[1:], cuts[0] + math.tau], strict=True):
        slab(part, near, far, start, end, low, high + part.rng.uniform(-0.008, 0.0), stained(part, light, 0.1, share), **more)


def basin():
    part = Part("fornost-thermal-basin")
    lathe(part, 0.0, 0.0, ((0.0, 6.08), (CORE, 6.08), (CORE, 5.58), (0.02, 5.58)), stained(part, 0.5, 0.02, 0.6), BASE, part.rng.random(), 48)
    lathe(part, 0.0, 0.0, ((0.02, 0.694), (BED - 0.012, 0.694), (BED, 0.67)), stained(part, 0.94, 0.05, 1.0), BASE, part.rng.random(), 24)
    for near, far, count in PAVING:
        course(part, count, near + 0.006, far - 0.006, 0.02, BED, 0.94, 1.0)
    course(part, 26, 5.0, 5.56, 0.02, SEAT, 0.92, 0.9, bevel=0.03)
    course(part, 30, 5.54, 6.14, 0.0, WALL, 0.84, 0.35, soil=0.12)
    course(part, 24, 5.47, 6.22, WALL, COPING, 0.95, 0.12, bevel=0.035)
    for k in range(3):
        slab(part, 6.17, 6.72, (k - 1.5) * 0.17, (k - 0.5) * 0.17, 0.0, 0.21 + part.rng.uniform(-0.006, 0.0), muted(part.rng, 0.9, 0.08), bevel=0.03, soil=0.08)
    return part


PARTS = {"thermal-basin": basin}


def build(name):
    rows, order = PARTS[name]().arrays()
    rows[:, 1] -= rows[:, 1].min()
    return ring_parts.glb(name, FINISH, rows, order)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUT_DIR)
    out = parser.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    for name in PARTS:
        fresh = out / f"{name}.glb.new"
        fresh.write_bytes(build(name))
        fresh.replace(out / f"{name}.glb")
        print(name, (out / f"{name}.glb").stat().st_size)


if __name__ == "__main__":
    main()
