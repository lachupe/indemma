from __future__ import annotations

import argparse
import itertools
import json
import math
from pathlib import Path

from tools.house_lab import gate_tower
from tools.house_lab.rough import Site

ROOT = Path(__file__).resolve().parents[2]
PLACES = ROOT / "data" / "house_kit" / "forts.json"
OUT = ROOT / "data" / "house_kit" / "outer" / "forts.json"

STONE, TRIM, DARK, IRON = "c4beb2", "a8a49c", "16130f", "4a3a30"
DEEP = 1.4
THICK = 2.2
BREAST, MERLON, MERLON_LONG, CRENEL, RIM = 0.85, 0.65, 1.3, 0.95, 0.55
QUOIN, COURSE = 0.62, 0.55
ROUND = 16
TURNS = {"north": lambda x, z: (x, z), "west": lambda x, z: (-z, x), "east": lambda x, z: (z, -x), "south": lambda x, z: (-x, -z)}
SIDES = {"north": (0, -1), "east": (1, 0), "south": (0, 1), "west": (-1, 0)}
NEAR, MIDDLE = "near", "middle"


class Works:
    def __init__(self, key: str, front: str, bedded: bool = False) -> None:
        self.bedded = bedded
        self.site, self.turn = Site(key, []), TURNS[front]
        self.rng = self.site.rng

    def level(self, at: int, level: str) -> None:
        if level:
            for row in self.site.rows[at:]:
                row["level"] = level

    def solid(self, part: str, ring: list[tuple[float, float]], low: float, high: float, colour: str = STONE, material: str = "stone", level: str = "", lean: float = 1.0) -> None:
        if low < 0.0 and not self.bedded:
            if not level:
                self.site.prism("plinth", "plinth", *([(x, y, z) for x, z in (self.turn(*p) for p in ring)] for y in (low, 0.0)), material, colour)
            low = 0.0
        at = len(self.site.rows)
        middle = [sum(p[k] for p in ring) / len(ring) for k in (0, 1)]
        head = [(middle[0] + (x - middle[0]) * lean, middle[1] + (z - middle[1]) * lean) for x, z in ring]
        rings = [[(x, y, z) for x, z in (self.turn(*p) for p in line)] for line, y in ((ring, low), (head, high))]
        self.site.prism(part, part, *rings, material, colour)
        self.level(at, level)

    def box(self, part: str, x: tuple[float, float], y: tuple[float, float], z: tuple[float, float], colour: str = STONE, material: str = "stone", level: str = "") -> None:
        if y[0] < 0.0 < y[1] and not self.bedded:
            if not level:
                self.box("plinth", x, (y[0], 0.0), z, colour, material)
            y = (0.0, y[1])
        (a, b), (c, d) = (self.turn(u, v) for u, v in ((x[0], z[0]), (x[1], z[1])))
        name = part
        self.site.count[name] = self.site.count.get(name, -1) + 1
        row = {"key": f"{name}/{self.site.count[name]}", "part": part, "shape": "box", "role": "exterior", "layer": "wall",
               "origin": [round((a + c) / 2, 3), round(sum(y) / 2, 3), round((b + d) / 2, 3)],
               "size": [round(abs(c - a), 3), round(y[1] - y[0], 3), round(abs(d - b), 3)], "yaw": 0.0, "pitch": 0.0, "material": material, "colour": colour}
        self.site.rows.append(row)
        self.level(-1 % len(self.site.rows), level)

    def stones(self, at: tuple[float, float], y: float, reach: float, count: int, size: tuple[float, float] = (0.5, 1.3), level: str = NEAR) -> None:
        for _ in range(count):
            turn, out, big = self.rng.uniform(0, math.tau), reach * math.sqrt(self.rng.random()), self.rng.uniform(*size)
            x, z = self.turn(at[0] + out * math.cos(turn), at[1] + out * math.sin(turn))
            start = len(self.site.rows)
            self.site.stone("rubble", (x, y + big * 0.22, z), (big * 1.25, big * 0.75, big), "stone", self.rng.choice((STONE, TRIM)))
            self.level(start, level)

    def heap(self, at: tuple[float, float], reach: float, high: float, count: int = 18) -> None:
        for step, (low, top, share) in enumerate(((-0.6, high * 0.4, 1.0), (high * 0.1, high * 0.68, 0.62), (high * 0.3, high * 0.85, 0.45), (high * 0.5, high, 0.3))):
            turn, aside = self.rng.uniform(0, math.tau), reach * (0.0, 0.22, 0.38, 0.14)[step]
            middle = at[0] + aside * math.cos(turn), at[1] + aside * math.sin(turn)
            ring = [(middle[0] + out * math.cos(math.tau * i / 9), middle[1] + out * math.sin(math.tau * i / 9)) for i, out in enumerate(reach * share * self.rng.uniform(0.7, 1.15) for _ in range(9))]
            self.solid("heap", ring, low, top, TRIM, "rubble", MIDDLE if step == 3 else "", 0.72)
        for i in range(count):
            out = reach * (i + 0.5) / count
            turn = i * 2.39996
            spot = at[0] + out * math.cos(turn), at[1] + out * math.sin(turn)
            self.stones(spot, max(0.0, high * (0.9 - out / reach) * 0.9), 0.4, 1, (0.9, 2.6), MIDDLE if i % 3 == 0 else NEAR)


def crest(works: Works, line: tuple, level_y: float, out: tuple[int, int], gone: float = 0.0, rim: float = RIM) -> None:
    (x0, z0), (x1, z1) = line
    long = abs(x1 - x0) + abs(z1 - z0)
    along_x = abs(x1 - x0) > abs(z1 - z0)
    deep = sorted((0.0, -rim * (out[1] if along_x else out[0])))

    def lay(a: float, b: float, y0: float, y1: float, part: str, level: str, proud: float = 0.0) -> None:
        cross = deep[0] - proud, deep[1] + proud
        if along_x:
            works.box(part, (min(x0, x1) + a, min(x0, x1) + b), (y0, y1), (z0 + cross[0], z0 + cross[1]), STONE if part != "coping" else TRIM, level=level)
        else:
            works.box(part, (x0 + cross[0], x0 + cross[1]), (y0, y1), (min(z0, z1) + a, min(z0, z1) + b), STONE if part != "coping" else TRIM, level=level)

    if not gone:
        lay(0.0, long, level_y, level_y + BREAST, "parapet", "")
    else:
        spans = max(1, round(long / 4.0))
        for i in range(spans):
            a, b = long * i / spans, long * (i + 1) / spans
            drop = works.rng.uniform(0.2, 0.75) if works.rng.random() < gone else 0.0
            lay(a, b, level_y, level_y + BREAST - drop, "parapet", "")
    count = max(1, int((long + CRENEL) // (MERLON_LONG + CRENEL)))
    gap = (long - count * MERLON_LONG) / max(1, count - 1) if count > 1 else 0.0
    for i in range(count):
        a = i * (MERLON_LONG + gap) if count > 1 else (long - MERLON_LONG) / 2
        fallen = works.rng.random() < gone
        if fallen and works.rng.random() < 0.7:
            continue
        top = level_y + BREAST + MERLON * (works.rng.uniform(0.3, 0.7) if fallen else 1.0)
        lay(a, a + MERLON_LONG, level_y + BREAST - (0.75 if gone else 0.02), top, "merlon", MIDDLE)
        if not fallen:
            lay(a - 0.05, a + MERLON_LONG + 0.05, top, top + 0.12, "coping", NEAR, 0.06)


def wall(works: Works, spec: dict) -> None:
    (x0, z0), (x1, z1) = spec["from"], spec["to"]
    high, thick, out = spec["high"], spec.get("thick", THICK), SIDES[spec["out"]]
    along_x = abs(x1 - x0) > abs(z1 - z0)
    low, top = (min(x0, x1), max(x0, x1)) if along_x else (min(z0, z1), max(z0, z1))
    fixed = z0 if along_x else x0
    gaps = spec.get("broken", [])
    broken = spec.get("worn", 0.0)
    whole = []

    def lay(a: float, b: float, y0: float, y1: float, part: str, colour: str, level: str = "", proud: float = 0.0) -> None:
        cross = (fixed - thick / 2 - proud, fixed + thick / 2 + proud)
        x, z = ((a, b), cross) if along_x else (cross, (a, b))
        works.box(part, x, (y0, y1), z, colour, level=level)

    cuts = sorted({low, top, *(v for a, b, _ in gaps for v in (a, b))})
    for a, b in itertools.pairwise(cuts):
        dropped = next((h for g0, g1, h in gaps if g0 <= a and b <= g1), None)
        if dropped is None:
            lay(a, b, -DEEP, high, "wall", STONE)
            whole.append((a, b))
            continue
        steps = max(2, round((b - a) / 1.3))
        for i in range(steps):
            share = (i + 0.5) / steps
            edge = abs(share * 2 - 1) ** 1.6
            left = high if (dropped < high and a > low) else dropped
            right = high if b < top else dropped
            side = left if share < 0.5 else right
            top_here = max(0.35, dropped + (side - dropped) * edge * 0.85 + works.rng.uniform(-0.35, 0.35))
            lay(a + (b - a) * i / steps, a + (b - a) * (i + 1) / steps, -DEEP, top_here, "wall", STONE)
        middle = (a + b) / 2
        spot = (middle, fixed + out[1] * 2.0) if along_x else (fixed + out[0] * 2.0, middle)
        works.stones(spot, 0.0, min(3.5, (b - a) / 2), max(4, round((b - a) * 0.7)), (0.5, 1.4))
    for a, b in whole:
        lay(a, b, -DEEP, 0.75, "base_course", TRIM, MIDDLE, 0.16)
        face = fixed + (out[1] if along_x else out[0]) * thick / 2
        line = ((a, face), (b, face)) if along_x else ((face, a), (face, b))
        crest(works, line, high, out, broken)
        inner = fixed - (out[1] if along_x else out[0]) * (thick / 2 - 0.15)
        x, z = ((a, b), (inner - 0.15, inner + 0.15)) if along_x else ((inner - 0.15, inner + 0.15), (a, b))
        works.box("kerb", x, (high, high + 0.4), z, TRIM, level=NEAR)


def openings(works: Works, block: tuple, spec: dict) -> None:
    x0, x1, z0, z1 = block
    for side, rows in spec.get("lights", {}).items():
        step = SIDES[side]
        for along, y, kind in rows:
            wide, tall = {"slit": (0.24, 1.5), "window": (1.0, 1.5), "great": (1.3, 2.6)}[kind]
            face = {"north": z0, "south": z1, "west": x0, "east": x1}[side]
            middle = (x0 + x1) / 2 + along if step[0] == 0 else (z0 + z1) / 2 + along

            def lay(part: str, a: float, b: float, y0: float, y1: float, proud: float, colour: str, material: str, level: str, face: float = face, step: tuple = step, middle: float = middle) -> None:
                cross = sorted((face - (step[0] or step[1]) * 0.12, face + (step[0] or step[1]) * proud))
                x, z = ((middle + a, middle + b), cross) if step[0] == 0 else (cross, (middle + a, middle + b))
                works.box(part, x, (y0, y1), z, colour, material, level)

            half = wide / 2
            lay("slit" if kind == "slit" else "blind_glass", -half, half, y, y + tall, 0.03, DARK if kind == "slit" else "2a3036", "paint", "")
            for a, b in ((-half - 0.3, -half), (half, half + 0.3)):
                lay("quoin", a, b, y, y + tall, 0.12, TRIM, "stone", NEAR)
            lay("window_sill", -half - 0.42, half + 0.42, y - 0.24, y, 0.18, TRIM, "stone", NEAR)
            lay("window_hood", -half - 0.42, half + 0.42, y + tall, y + tall + 0.34, 0.18, TRIM, "stone", MIDDLE)
            if kind == "great":
                lay("mullion", -0.07, 0.07, y, y + tall, 0.07, TRIM, "stone", NEAR)


def block(works: Works, spec: dict) -> None:
    (x, z), (wide, deep), high = spec["at"], spec["size"], spec["high"]
    x0, x1, z0, z1 = x - wide / 2, x + wide / 2, z - deep / 2, z + deep / 2
    gate = spec.get("gate")
    if gate:
        passage(works, (x0, x1, z0, z1), high, gate, spec)
    else:
        works.box("wall", (x0, x1), (-DEEP, high), (z0, z1))
    skip = {SIDES[gate["side"]], tuple(-v for v in SIDES[gate["side"]])} if gate else set()
    for ax, az in SIDES.values():
        if (ax, az) in skip:
            continue
        xs, zs = ((x0 - 0.16, x1 + 0.16), sorted((z0 if az < 0 else z1, (z0 if az < 0 else z1) + az * 0.16))) if ax == 0 else (sorted((x0 if ax < 0 else x1, (x0 if ax < 0 else x1) + ax * 0.16)), (z0, z1))
        works.box("base_course", xs, (-DEEP, 0.75), zs, TRIM, level=MIDDLE)
        for line in spec.get("bands", [high - 0.3]):
            grown = 0.12
            xs2, zs2 = ((x0 - grown, x1 + grown), sorted((z0 if az < 0 else z1, (z0 if az < 0 else z1) + az * grown))) if ax == 0 else (sorted((x0 if ax < 0 else x1, (x0 if ax < 0 else x1) + ax * grown)), (z0, z1))
            works.box("storey_course", xs2, (line, line + 0.3), zs2, TRIM, level=MIDDLE)
    y, i = 0.75, 0
    while y < high - 0.35:
        for cx, cz in itertools.product((x0, x1), (z0, z1)):
            along, across = (1.15, 0.65) if i % 2 else (0.65, 1.15)
            ax = sorted((cx + (0.09 if cx == x1 else -0.09), cx - (along if cx == x1 else -along)))
            az = sorted((cz + (0.09 if cz == z1 else -0.09), cz - (across if cz == z1 else -across)))
            works.box("quoin", ax, (y + 0.02, min(y + QUOIN - 0.02, high)), az, TRIM, level=NEAR)
        y, i = y + QUOIN, i + 1
    openings(works, (x0, x1, z0, z1), spec)
    top = spec.get("top", "battlements")
    grown = 0.12 if top == "battlements" else 0.0
    x0, x1, z0, z1 = x0 - grown, x1 + grown, z0 - grown, z1 + grown
    if top == "battlements":
        for a, b, out in (((x0, z0), (x1, z0), (0, -1)), ((x0, z1), (x1, z1), (0, 1)), ((x0, z0 + RIM), (x0, z1 - RIM), (-1, 0)), ((x1, z0 + RIM), (x1, z1 - RIM), (1, 0))):
            if [k for k, v in SIDES.items() if v == out][0] not in spec.get("bare", []):
                crest(works, (a, b), high, out, spec.get("worn", 0.0))
    elif top == "flat":
        works.box("coping", (x0 - 0.15, x1 + 0.15), (high, high + 0.22), (z0 - 0.15, z1 + 0.15), TRIM)
    elif top == "broken":
        torn(works, (x0, x1, z0, z1), high, spec.get("drop", 2.4))


def torn(works: Works, box: tuple, high: float, drop: float) -> None:
    x0, x1, z0, z1 = box
    thick = 1.4
    for a, b, along_x in ((x0, x1, True), (z0, z1, False)):
        for far in (False, True):
            steps = max(3, round((b - a) / 1.4))
            for i in range(steps):
                rise = drop * (0.5 + 0.5 * math.sin(i * 1.7 + (2.4 if far else 0.0) + (1.1 if along_x else 0.0))) * works.rng.uniform(0.7, 1.1)
                if rise < 0.25:
                    continue
                s = a + (b - a) * i / steps, a + (b - a) * (i + 1) / steps
                edge = ((z1 - thick, z1) if far else (z0, z0 + thick)) if along_x else ((x1 - thick, x1) if far else (x0, x0 + thick))
                works.box("wall", s if along_x else edge, (high - 0.05, high + rise), edge if along_x else s, level="" if rise > 1.0 else MIDDLE)
    works.stones(((x0 + x1) / 2, (z0 + z1) / 2), high, min(x1 - x0, z1 - z0) / 2 - 1.5, 7, (0.6, 1.3))


def passage(works: Works, box: tuple, high: float, gate: dict, spec: dict) -> None:
    x0, x1, z0, z1 = box
    wide, tall = gate["wide"] / 2, gate["tall"]
    along_x = SIDES[gate["side"]][0] == 0
    middle = ((x0 + x1) if along_x else (z0 + z1)) / 2 + gate.get("aside", 0.0)
    low, top = (x0, x1) if along_x else (z0, z1)
    spring = tall - wide * 0.8
    cross = (z0, z1) if along_x else (x0, x1)

    def lay(part: str, a: float, b: float, y0: float, y1: float, c: tuple[float, float], colour: str = STONE, material: str = "stone", level: str = "") -> None:
        works.box(part, (a, b) if along_x else c, (y0, y1), c if along_x else (a, b), colour, material, level)

    lay("wall", low, middle - wide, -DEEP, high, cross)
    lay("wall", middle + wide, top, -DEEP, high, cross)
    lay("wall", middle - wide, middle + wide, tall, high, cross)
    steps = 6
    for hand in (-1, 1):
        for i in range(steps):
            a, b = i / steps, (i + 1) / steps
            y0 = spring + (tall - spring) * math.sqrt(max(0.0, 1 - ((a + b) / 2) ** 2))
            lay("wall", *sorted((middle + hand * wide * a, middle + hand * wide * b)), y0, tall, cross, level=MIDDLE)
    out = SIDES[gate["side"]][0] or SIDES[gate["side"]][1]
    face = cross[0] if out < 0 else cross[1]
    trim = min(0.75, wide * 0.55)
    ring = []
    for i in range(12):
        turn = math.pi * i / 11
        ring.append((middle - wide * math.cos(turn), spring + (tall - spring) * math.sin(turn), middle - (wide + trim) * math.cos(turn), spring + (tall - spring + trim) * math.sin(turn)))
    for a, b in itertools.pairwise(ring):
        at = len(works.site.rows)
        points = []
        for depth in (face - out * 0.3, face + out * 0.18):
            for u, y in ((a[0], a[1]), (b[0], b[1]), (b[2], b[3]), (a[2], a[3])):
                x, z = works.turn(*((u, depth) if along_x else (depth, u)))
                points.append((x, y, z))
        works.site.prism("voussoir", "voussoir", points[:4], points[4:], "stone", TRIM)
        works.level(at, NEAR)
    for hand in (-1, 1):
        a, b = sorted((middle + hand * wide, middle + hand * (wide + trim)))
        lay("jamb", a, b, -DEEP, spring, tuple(sorted((face - out * 0.3, face + out * 0.18))), TRIM, level=NEAR)
    lay("threshold", middle - wide, middle + wide, -DEEP, 0.04, (cross[0] - 0.4, cross[1] + 0.4), TRIM)
    if gate.get("recess"):
        plane = face - out * gate["recess"]
        lay("dark_hall", middle - wide, middle + wide, 0.0, tall, tuple(sorted((plane, plane - out * 0.1))), DARK, "paint")
    grate = gate.get("grate", "")
    if grate:
        foot = {"shut": 0.05, "half": tall * 0.52}[grate]
        plane = face - out * min(1.6, (cross[1] - cross[0]) * 0.3)
        bars = 7
        for i in range(bars):
            u = middle - wide + 2 * wide * (i + 0.5) / bars
            bottom = foot + (works.rng.uniform(0.3, 1.0) if grate == "half" and i in (2, 4) else 0.0)
            lay("bar", u - 0.08, u + 0.08, bottom, tall, (plane - 0.08, plane + 0.08), IRON, "iron", "")
        y = foot + 0.6
        while y < tall - 0.2:
            lay("bar", middle - wide, middle + wide, y, y + 0.13, (plane - 0.05, plane + 0.05), IRON, "iron", MIDDLE)
            y += 1.05


def tower(works: Works, spec: dict) -> None:
    if not spec.get("round"):
        block(works, spec | {"size": [spec["across"], spec["across"]]})
        return
    (x, z), reach, high = spec["at"], spec["across"] / 2, spec["high"]
    ring = lambda r: [(x + r * math.cos(math.tau * (i + 0.5) / ROUND), z + r * math.sin(math.tau * (i + 0.5) / ROUND)) for i in range(ROUND)]
    door = spec.get("door")
    if door:
        drum_with_door(works, (x, z), reach, high, door)
    else:
        works.solid("wall", ring(reach), -DEEP, high, lean=0.97)
    if not door:
        works.solid("base_course", ring(reach + 0.18), -DEEP, 0.8, TRIM, level=MIDDLE, lean=0.985)
    top = spec.get("top", "battlements")
    for turn, y in spec.get("slits", []):
        slit(works, (x, z), reach, turn, y)
    if top in ("battlements", "hatch"):
        works.solid("storey_course", ring(reach + 0.2), high - 0.35, high, TRIM)
        crown(works, (x, z), reach + 0.2, high, spec.get("worn", 0.0))
        if top == "hatch":
            a = spec["hatch"]
            works.box("hatch", (x + a[0] - 0.9, x + a[0] + 0.9), (high - 0.02, high + 0.05), (z + a[1] - 0.9, z + a[1] + 0.9), DARK, "paint")
            for dx, dz, wx, wz in ((-1.05, 0, 0.3, 2.4), (1.05, 0, 0.3, 2.4), (0, -1.05, 1.8, 0.3), (0, 1.05, 1.8, 0.3)):
                works.box("kerb", (x + a[0] + dx - wx / 2, x + a[0] + dx + wx / 2), (high - 0.02, high + 0.16), (z + a[1] + dz - wz / 2, z + a[1] + dz + wz / 2), TRIM, level=NEAR)
    else:
        drop = spec.get("drop", 2.4)
        for i in range(ROUND):
            a, b = math.tau * (i + 0.5) / ROUND, math.tau * (i + 1.5) / ROUND
            rise = max(0.3, drop * (0.5 + 0.5 * math.sin(i * 0.9 + 0.6)) + works.rng.uniform(-0.3, 0.3))
            r0, r1 = reach * 0.97 - 1.3, reach * 0.97
            works.solid("wall", [(x + r * math.cos(t), z + r * math.sin(t)) for r, t in ((r0, a), (r1, a), (r1, b), (r0, b))], high - 0.3, high + rise)
        works.solid("floor", ring(reach - 1.3), high - 0.05, high + 0.02, TRIM)
        works.stones((x, z), high, reach - 2.0, 6)


def crown(works: Works, at: tuple[float, float], reach: float, high: float, gone: float) -> None:
    def arc(part: str, a: float, b: float, y0: float, y1: float, colour: str, level: str, r0: float = reach - RIM, r1: float = reach) -> None:
        works.solid(part, [(at[0] + r * math.cos(t), at[1] + r * math.sin(t)) for r, t in ((r0, a), (r1, a), (r1, b), (r0, b))], y0, y1, colour, level=level)

    for i in range(ROUND):
        a, b = math.tau * (i + 0.5) / ROUND, math.tau * (i + 1.5) / ROUND
        arc("parapet", a, b, high, high + BREAST, STONE, "")
        half = min(0.33, MERLON_LONG / 2 / reach)
        middle = (a + b) / 2
        if works.rng.random() >= gone:
            wide = max(half * 0.55, 0.13)
            arc("merlon", middle - wide, middle + wide, high + BREAST - 0.02, high + BREAST + MERLON, STONE, MIDDLE)
            arc("coping", middle - wide - 0.01, middle + wide + 0.01, high + BREAST + MERLON, high + BREAST + MERLON + 0.12, TRIM, NEAR, reach - RIM - 0.05, reach + 0.05)


def drum_with_door(works: Works, at: tuple[float, float], reach: float, high: float, door: dict) -> None:
    x, z = at
    half, tall = door["wide"] / 2, door["tall"]
    inner = reach - 1.3
    gap = math.asin(min(0.95, (half + 0.45) / reach))
    first = -math.pi / 2 + gap
    last = -math.pi / 2 - gap + math.tau
    turns = [first + (last - first) * i / ROUND for i in range(ROUND + 1)]
    for a, b in itertools.pairwise(turns):
        for part, low, top, r1, colour, level in (("wall", -DEEP, high, reach, STONE, ""), ("base_course", -DEEP, 0.8, reach + 0.16, TRIM, MIDDLE)):
            works.solid(part, [(x + r * math.cos(t), z + r * math.sin(t)) for r, t in ((inner, a), (r1, a), (r1, b), (inner, b))], low, top, colour, level=level)
    works.solid("floor", [(x + (reach + 0.05) * math.cos(t), z + (reach + 0.05) * math.sin(t)) for t in turns], high - 0.3, high + 0.012, TRIM)
    front = z - reach * math.cos(gap) - 0.35
    back = z - inner * math.cos(gap)
    for hand in (-1, 1):
        works.box("jamb", tuple(sorted((x + hand * half, x + hand * (half + 0.75)))), (-DEEP, tall), (front, back))
        works.box("quoin", tuple(sorted((x + hand * half, x + hand * (half + 0.55)))), (0.0, tall), (front - 0.1, front + 0.2), TRIM, level=NEAR)
    works.box("lintel", (x - half - 0.75, x + half + 0.75), (tall, high), (front, back))
    works.box("window_hood", (x - half - 0.7, x + half + 0.7), (tall, tall + 0.5), (front - 0.14, front + 0.2), TRIM, level=MIDDLE)
    works.box("threshold", (x - half, x + half), (-DEEP, 0.03), (front - 0.5, back), TRIM)
    works.box("dark_hall", (x - half, x + half), (0.0, tall), (back - 0.1, back), DARK, "paint")


def slit(works: Works, at: tuple[float, float], reach: float, turn: float, y: float) -> None:
    way = math.radians(turn - 90.0)
    ax, az = math.cos(way), math.sin(way)
    for part, half, y0, y1, proud, colour, material, level in (("slit", 0.13, y, y + 1.5, 0.04, DARK, "paint", ""), ("quoin", 0.45, y - 0.3, y, 0.12, TRIM, "stone", NEAR), ("quoin", 0.45, y + 1.5, y + 1.85, 0.12, TRIM, "stone", NEAR)):
        ring = [(at[0] + ax * r - az * s, at[1] + az * r + ax * s) for r, s in ((reach - 0.5, -half), (reach + proud, -half), (reach + proud, half), (reach - 0.5, half))]
        works.solid(part, ring, y0, y1, colour, material, level)


def heap(works: Works, spec: dict) -> None:
    works.heap(tuple(spec["at"]), spec["across"] / 2, spec["high"], spec.get("stones", 18))


def stump(works: Works, spec: dict) -> None:
    (x, z), reach, high = spec["at"], spec["across"] / 2, spec["high"]
    for i in range(ROUND):
        a, b = math.tau * i / ROUND, math.tau * (i + 1) / ROUND
        rise = high * works.rng.uniform(0.35, 1.0)
        works.solid("wall", [(x + r * math.cos(t), z + r * math.sin(t)) for r, t in ((reach - 1.3, a), (reach, a), (reach, b), (reach - 1.3, b))], -DEEP, rise)
    works.stones((x, z), 0.0, reach + 2.0, 9)


def yard(works: Works, spec: dict) -> None:
    (x, z), (wide, deep) = spec["at"], spec["size"]
    works.box("yard", (x - wide / 2, x + wide / 2), (-DEEP, 0.02), (z - deep / 2, z + deep / 2), "8f8a7c", "rubble")


def fountain(works: Works, spec: dict) -> None:
    (x, z), reach = spec["at"], spec["across"] / 2
    ring = lambda r, count=8: [(x + r * math.cos(math.tau * (i + 0.5) / count), z + r * math.sin(math.tau * (i + 0.5) / count)) for i in range(count)]
    works.solid("basin", ring(reach), 0.0, 0.75, TRIM)
    works.solid("basin", ring(reach - 0.35), 0.75, 0.77, "39443c", "paint")
    works.solid("basin", ring(0.45), 0.7, 2.0, STONE, level=MIDDLE, lean=0.7)
    works.solid("basin", ring(1.0), 1.95, 2.25, TRIM, level=MIDDLE)


def stair(works: Works, spec: dict) -> None:
    (x0, z0), (x1, z1), high, wide = spec["from"], spec["to"], spec["high"], spec.get("wide", 2.0)
    along_x = abs(x1 - x0) > abs(z1 - z0)
    steps = max(4, round(high / 0.42))
    for i in range(steps):
        a, b = i / steps, (i + 1) / steps
        rise = high * b - (0.2 if i in spec.get("cracked", []) else 0.0)
        if along_x:
            works.box("step", tuple(sorted((x0 + (x1 - x0) * a, x0 + (x1 - x0) * b))), (-0.4, rise), (z0 - wide / 2, z0 + wide / 2), TRIM, level="" if i % 2 else MIDDLE)
        else:
            works.box("step", (x0 - wide / 2, x0 + wide / 2), (-0.4, rise), tuple(sorted((z0 + (z1 - z0) * a, z0 + (z1 - z0) * b))), TRIM, level="" if i % 2 else MIDDLE)


KINDS = {"wall": wall, "block": block, "tower": tower, "heap": heap, "stump": stump, "yard": yard, "fountain": fountain, "stair": stair}


def leaf(door: dict, front: float, pose: tuple[float, float]) -> dict:
    wide, tall = door["wide"], door["tall"]
    return {"key": "door/leaf", "part": "door_leaf", "shape": "box", "role": "detail", "layer": "wall", "origin": [pose[0], round(tall / 2, 4), front],
            "size": [wide, tall, 0.16], "yaw": 180.0, "pitch": 0.0, "material": "oak", "colour": "4a3a2c", "pivot": [round(pose[0] - wide / 2, 4), round(tall / 2, 4), front], "axis": -1.0}


def build(space: str, spec: dict) -> dict:
    works = Works(space, spec.get("front", "north"), spec.get("gem", False))
    for piece in spec["blocks"]:
        KINDS[piece["kind"]](works, piece)
    rows = works.site.rows
    doors = [p["door"] | {"at": p["at"], "across": p["across"]} for p in spec["blocks"] if p.get("door", {}).get("leaf")]
    for door in doors:
        front = door["at"][1] - door["across"] / 2 * math.cos(math.asin(min(0.95, (door["wide"] / 2 + 0.45) / (door["across"] / 2)))) + 0.1
        rows.append(leaf(door, round(front, 4), (door["at"][0], front)))
    share, moved = spec.get("scale", 1.0), spec.get("back", 0.0)
    out = {"key": space.removeprefix("space:"), "family": "castle", "old": spec.get("old", False), "rooms": spec["rooms"],
           "leaf_kind": "plank" if doors else "none", "door_side": "north", "placements": [scaled(row, share, moved) for row in rows]}
    out["low"], out["size"] = box_of(out["placements"])
    if spec.get("gem"):
        out["gem"] = True
    if spec.get("door_foot"):
        out["door_foot"] = spec["door_foot"]
    return out


def scaled(row: dict, share: float, back: float) -> dict:
    if share == 1.0 and not back:
        return row
    placed = {name: [row[name][0], row[name][1], row[name][2] - back] for name in ("origin", "pivot") if name in row}
    row = row | placed
    out = row | {name: [round(v * share, 4) for v in row[name]] for name in ("origin", "size", "pivot") if name in row}
    if "points" in row:
        out["points"] = [[round(v * share, 4) for v in point] for point in row["points"]]
    return out


def box_of(rows: list[dict]) -> tuple[list[float], list[float]]:
    low, high = gate_tower.box_of(rows)
    return low, [round(b - a, 3) for a, b in zip(low, high, strict=True)]


def triangles(rows: list[dict]) -> tuple[int, int, int]:
    counts = [0, 0, 0]
    for row in rows:
        here = 12 if row["shape"] == "box" else sum(len(face) - 2 for face in row["faces"])
        for at in range({"near": 1, "middle": 2}.get(row.get("level", ""), 3)):
            counts[at] += here
    return tuple(counts)


def made() -> dict:
    places = json.loads(PLACES.read_text(encoding="utf-8"))["places"]
    return {"schema": "house-kit-outer-1", "spaces": {space: build(space, spec) for space, spec in places.items()}}


def main() -> None:
    parser = argparse.ArgumentParser(description="Builds the forts and towers of the open land from data/house_kit/forts.json (docs/current/house-parts.md)")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    doc = made()
    text = json.dumps(doc, separators=(",", ":")) + "\n"
    for space, plan in doc["spaces"].items():
        looks = {(row["material"], row.get("colour", "")) for row in plan["placements"]}
        print(space, "rows", len(plan["placements"]), "near/middle/far", *triangles(plan["placements"]), "surfaces", len(looks), "size", plan["size"])
    if args.check:
        raise SystemExit(0 if OUT.read_text(encoding="utf-8") == text else "data/house_kit/outer/forts.json is older than forts.json: python3 -m tools.house_lab.forts")
    OUT.write_text(text, encoding="utf-8")


if __name__ == "__main__":
    main()
