#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))

from tools.house_lab import plain_lids  # noqa: E402

OUT = ROOT / "data" / "house_kit" / "roof_crowns.json"
WALL_TOP = plain_lids.SHAPE["wall_top"]
HALF = 8.0
SEGMENTS, RINGS = 24, 7
RADIUS, RISE, DRUM, SHELL = 6.6, 4.4, 1.0, 0.35
BED = 0.42
DARK, LIGHT, STONE = "8a8a90", "d6d3ca", "b9b5aa"
CLAY, WITHES = "b7a27d", "8a7657"
BOX_FACES = [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]


def hull(key: str, part: str, points: list[tuple[float, float, float]], material: str, colour: str) -> dict:
    low, high = ([end(p[i] for p in points) for i in range(3)] for end in (min, max))
    middle = [round((a + b) / 2, 4) for a, b in zip(low, high, strict=True)]
    return {"key": key, "part": part, "shape": "hull", "role": "cutaway", "layer": "roof", "origin": middle,
            "size": [round(b - a, 4) for a, b in zip(low, high, strict=True)], "yaw": 0.0, "pitch": 0.0, "material": material, "colour": colour,
            "points": [[round(v - m, 4) for v, m in zip(p, middle, strict=True)] for p in points], "faces": BOX_FACES}


def box(key: str, size: tuple, at: tuple, material: str, colour: str) -> dict:
    return {"key": key, "part": "roof_plane", "shape": "box", "role": "cutaway", "layer": "roof", "origin": list(at), "size": list(size),
            "yaw": 0.0, "pitch": 0.0, "material": material, "colour": colour}


def ringed(key: str, inner: tuple[tuple, tuple], outer: tuple[tuple, tuple], colours: tuple[str, str]) -> list[dict]:
    rows = []
    for k in range(SEGMENTS):
        ends = []
        for turn in (math.tau * k / SEGMENTS, math.tau * (k + 1) / SEGMENTS):
            ends.append([(r * math.cos(turn), y, r * math.sin(turn)) for r, y in (outer[0], outer[1], inner[1], inner[0])])
        rows.append(hull(f"{key}-{k}", "roof_plane", ends[0] + ends[1], "stone", colours[k % 2]))
    return rows


def dome() -> list[dict]:
    foot = WALL_TOP + BED
    spring = foot + DRUM
    rows = [box("dome/bed", (2 * HALF + 0.6, BED, 2 * HALF + 0.6), (0.0, WALL_TOP + BED / 2, 0.0), "stone", STONE)]
    rows += ringed("dome/drum", ((RADIUS - SHELL, foot), (RADIUS - SHELL, spring)), ((RADIUS + 0.2, foot), (RADIUS + 0.2, spring)), (STONE, STONE))
    turns = [math.pi / 2 * n / RINGS for n in range(RINGS)] + [math.pi / 2 * 0.97]
    for n in range(RINGS):
        inner, outer = (tuple(((r * math.cos(t)), spring + h * math.sin(t)) for t in turns[n:n + 2]) for r, h in ((RADIUS - SHELL, RISE - SHELL), (RADIUS, RISE)))
        rows += ringed(f"dome/ring-{n}", inner, outer, (DARK, LIGHT) if n % 2 else (LIGHT, DARK))
    rows.append(box("dome/crown", (0.9, 0.5, 0.9), (0.0, round(spring + RISE + 0.1, 4), 0.0), "stone", STONE))
    return rows


def daub() -> list[dict]:
    look = {**plain_lids.look_of("thatch", "plaster"), "covering": {"material": "clay", "colour": CLAY}, "cap": {"material": "thatch_comb", "colour": WITHES},
            "trim": {"material": "timber", "colour": WITHES}, "lights": []}
    return plain_lids.block_rows(None, ["18155"], (0.0, 0.0, 1.0, 1.0), {("roof", "north")}, look, (0.5, 0.5), 0.0)


PLANS = {"95150": ("stone-hall-dome", "stone", "space:a-stone-hall", dome), "18155": ("refugee-pavilion-roof", "timber_house", "space:rivendell-2", daub)}


def build() -> dict:
    return {room: {"key": key, "family": family, "rooms": [room], "size": [1, 1], "wall_top": WALL_TOP, "frame": frame, "tall": 1.0, "placements": made()}
            for room, (key, family, frame, made) in PLANS.items()}


def main() -> None:
    ask = argparse.ArgumentParser(description="Builds the roofs of single rooms this file lists into roof_crowns.json; every other row stays")
    ask.add_argument("--check", action="store_true", help="compare with the stored file, write nothing")
    given = ask.parse_args()
    held = json.loads(OUT.read_text(encoding="utf-8"))
    made = json.loads(json.dumps(build()))
    if given.check:
        sys.exit(0 if all(held["crowns"].get(room) == plan for room, plan in made.items()) else f"{OUT.name} differs from the generator")
    held["crowns"].update(made)
    rows = ",\n".join(f"{json.dumps(room)}:{json.dumps(plan, separators=(',', ':'))}" for room, plan in held["crowns"].items())
    OUT.write_text('{"schema":%s,"crowns":{\n%s\n}}\n' % (json.dumps(held["schema"]), rows), encoding="utf-8")
    print(f"wrote {OUT.name}: {', '.join(f'{room} {len(plan["placements"])} rows' for room, plan in made.items())}")


if __name__ == "__main__":
    main()
