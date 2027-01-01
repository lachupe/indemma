from __future__ import annotations

import json
import math
import sys
from itertools import pairwise
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.inputs.hand_readers import read_ground_patches
from bake.shared.grid import CELL_UNITS, UNIT
from tools.house_lab import yard_shelter
from tools.house_lab.rough import Site, mixed, stretch

OUT = ROOT / "data/house_kit/fort_courts.json"
EDGE = CELL_UNITS / 2
HEAD = EDGE - 3.0
TAIL = EDGE + 3.0
LIP = 6.55
CUT = [-LIP, HEAD + 0.32, 2 * LIP, TAIL - HEAD - 0.64]
DRY = "b69b5a"
WET = "6a6356"


def paving(patch: dict):
    x0, z0 = ((p + 0.5) * UNIT - EDGE for p in patch["at"]["point"])
    heights = patch["heights"]

    def surface(x: float, z: float) -> float:
        u, v = (x - x0) / UNIT, (z - z0) / UNIT
        i, j = math.floor(u), math.floor(v)
        if not 0 <= u <= len(heights[0]) - 1 or not 0 <= v <= len(heights) - 1:
            raise ValueError(f"{x}, {z} outside the held bank")
        if u == i:
            i = max(0, i - 1)
        if v == j:
            j = max(0, j - 1)
        if any(patch["held"][row][col] != "1" for col in (i, i + 1) for row in (j, j + 1)):
            raise ValueError("unheld approach")
        return mixed(*(mixed(row[i], row[i + 1], u - i) for row in heights[j:j + 2]), v - j)

    return surface


def block(site: Site, name: str, x0, x1, z0, z1, bottom, top, material: str, tint: str) -> None:
    site.prism(name, name, *([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)] for y in (bottom, top)), material, tint)


def bank(site: Site, grade) -> None:
    bottom = -7.0
    block(site, "depth", -7, 7, HEAD, TAIL, bottom - 0.2, bottom, "rock", "201c19")
    for direction, end in ((1, HEAD), (-1, TAIL)):
        for i, (left, right) in enumerate(pairwise(stretch(-7, 7, 1.0))):
            lip = end + direction * site.rng.uniform(0.39, 0.53)
            tread = abs((left + right) / 2) < 1.8
            top = max(grade(x, end) for x in (left, right)) + (-0.12 if tread else 0.12)
            out = end - direction * 0.21
            rock = "574d42" if i % 2 else WET
            block(site, "scarp", left - 0.02, right + 0.02, out, lip, bottom - 0.12, top, "rock", rock)
            if not tread:
                site.stone("talus", ((left + right) / 2, top - 0.35, lip), (1.25, 1.2, 0.94), colour="756b57")
        h = grade(0, end)
        block(site, "sill", -1.74, 1.74, end - 0.23 * direction, end + 0.56 * direction, h - 2.0, h - 0.025, "rubble", "847762")
        for sign in (-1, 1):
            x = sign * 1.36
            block(site, "bearing", x - 0.32, x + 0.32, end + 0.43 * direction, end + 0.82 * direction, h - 2.5, h - 0.92, "stone", WET)
    for sign in (-1, 1):
        for a, b in pairwise(stretch(HEAD, TAIL, 1.15)):
            x = 7 * sign
            high = max(grade(x, a), grade(x, b))
            block(site, "cheek", x - 0.62, x + 0.62, a - 0.04, b + 0.04, bottom - 0.2, high + 0.28, "rock", "675b4b")
            site.stone("split", (x - 0.68 * sign, high - 0.32, (a + b) / 2), (1.6, 1.55, 1.35), colour="76664f")


def span(site: Site, grade) -> None:
    def deck(z):
        return grade(0, z) + 0.055

    def rib(z):
        return deck(z) - 0.34 - 1.44 * ((z - EDGE) / 3) ** 2

    for a, b in pairwise(stretch(HEAD, TAIL, 0.28)):
        lo, hi = a + 0.005, b - 0.005
        ends = []
        for z, height in ((lo, deck(lo)), (hi, deck(hi))):
            radius = site.rng.uniform(1.58, 1.72)
            ends.append([(-radius, height, z), (radius, height, z), (radius, height - 0.15, z), (-radius, height - 0.15, z)])
        site.prism("tread", "board", *ends, "oak", site.rng.choice(("95826c", "887460", "9c917b")))
    for sign in (-1, 1):
        x = sign * 1.36
        for a, b in pairwise(stretch(HEAD, TAIL, 0.5)):
            for name, height, thickness in (("stringer", lambda z: deck(z) - 0.21, 0.16), ("bow", rib, 0.31)):
                site.board(name, (x, height(a), a - 0.012), (x, height(b), b + 0.012), thickness, 0.26, (sign, 0, 0), "timber", "675342")
        rails = []
        for i, z in enumerate(stretch(HEAD + 0.12, TAIL - 0.12, 0.95)):
            h = deck(z)
            at = x + 0.085 * sign
            rail = (at + site.rng.uniform(-0.06, 0.06), h + site.rng.uniform(0.8, 0.97), z)
            site.pole("upright", (at, rib(z), z), rail, 0.079, 0.067, "625445")
            if i:
                site.pole("rail", rails[-1], rail, 0.068, 0.057, "81725e")
                if i != (2 if sign < 0 else 5):
                    site.pole("rail_tie", (at, h + 0.09, z), rails[-1], 0.036, 0.036, "73614a", sides=4)
            rails.append(rail)


def creeper(site: Site, x: float, high: float, z: float, dx: float, dz: float) -> None:
    at = (x, high + 0.08, z)
    for _ in range(site.rng.randint(3, 5)):
        shift = site.rng.uniform(-0.16, 0.16)
        below = (at[0] + dx * shift, at[1] - site.rng.uniform(0.21, 0.34), at[2] + dz * shift)
        site.pole("vine", at, below, 0.03, 0.022, "545535", sides=4)
        site.stone("ivy", at, (0.32, 0.24, 0.28), "earth", "63703c")
        at = below


def curtain(name: str, a: tuple, b: tuple, levels: tuple) -> list:
    site = Site(name, [])
    length = math.dist(a, b)
    dx, dz = ((q - p) / length for p, q in zip(a, b, strict=True))
    for n, (lo, hi) in enumerate(pairwise(stretch(0, length, 1.28))):
        def at(along, y, across):
            return a[0] + dx * along - dz * across, y, a[1] + dz * along + dx * across

        def course(key, start, stop, foot, head, wide, material, tint):
            site.prism(key, key, *([at(start, y, -wide), at(start, y, wide), at(stop, y, wide), at(stop, y, -wide)] for y in (foot, head)), material, tint)

        top = mixed(*levels, (lo + hi) / (length * 2)) + site.rng.uniform(-0.12, 0.17)
        if n == 0:
            top += 0.2
        course("foot", lo - 0.02, hi + 0.02, -6.5, top - 1.45, 0.51 + 0.02 * (n % 2), "rubble", "706956")
        course("curtain", lo - 0.009, hi + 0.009, top - 1.53, top, site.rng.uniform(0.39, 0.46), "rubble", "99917b")
        course("coping", lo, hi - 0.02, top - 0.08, top + 0.13, 0.49, "stone", "948772")
        if n % 5 != 3:
            course("hay", lo + 0.03, hi, top + 0.09, top + site.rng.uniform(0.19, 0.28), 0.52, "thatch", DRY)
            for u in (0.23, 0.82):
                site.tuft(at(mixed(lo, hi, u), top + 0.2, site.rng.uniform(-0.37, 0.37)), site.rng.uniform(0.19, 0.4))
            side = site.rng.choice((-1, 1))
            for u in (0.24, 0.64):
                t = mixed(lo, hi, u)
                site.board("straw", at(t, top + 0.22, side * 0.43), at(t, top - site.rng.uniform(0.09, 0.31), side * 0.53),
                           0.38, 0.05, (-dz * side, 0, dx * side), "thatch", DRY)
            if n % 2 == 0:
                creeper(site, *at(mixed(lo, hi, 0.32), top + 0.02, -side * 0.489), dx, dz)
    return site.rows


def badland(patch: dict) -> dict:
    heights = paving(patch)
    base = heights(0, HEAD)

    def grade(x, z):
        return heights(x, z) - base

    crossing = Site("badland", [])
    bank(crossing, grade)
    span(crossing, grade)
    runs, turns = [], []
    for side, sign, levels in (("west", -1, (2.18, 1.88)), ("east", 1, (2.28, 3.22))):
        x = sign * (EDGE - 0.15)
        ring = curtain(side, (x, -EDGE), (x, EDGE), levels)
        runs.append({"side": side, "placements": ring})
        turn = curtain(side + "-break", (sign * 1.85, HEAD - 0.4), (x, HEAD - 0.4), (2.05, mixed(*levels, 0.8)))
        turns.extend(turn)
    runs.append({"side": "south", "placements": turns})
    runs.append({"placements": crossing.rows})
    return {"seat": [0.0, 0.0, HEAD], "cut": CUT, "courses": runs, "ground": patch["id"]}


def courts() -> dict:
    patches = {patch["id"]: patch for patch in read_ground_patches()}
    return {"117141": badland(patches["GP.3"]), yard_shelter.YARD: yard_shelter.court()}


if __name__ == "__main__":
    OUT.write_text(json.dumps(courts(), separators=(",", ":")) + "\n", encoding="utf-8")
