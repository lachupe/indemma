from __future__ import annotations

import itertools
import math
import random

SOD, SOD_DRY, BANK = "76804e", "8b8452", "7d7650"
GRASS = ("7d8a48", "8f9152", "6d7d42")
BOARDS = ("958672", "82755f", "9f917b", "74695a", "8a7a62")
LOG, LOG_PALE = "7c654f", "94806a"
MOSS = "6c7a42"
HOLE = "4a4034"
DECIMALS = 3


class Noise:
    def __init__(self, seed: str) -> None:
        self.seed, self.held = seed, {}

    def _corner(self, i: int, j: int) -> float:
        if (i, j) not in self.held:
            self.held[(i, j)] = random.Random(f"{self.seed}/{i}/{j}").uniform(-1.0, 1.0)
        return self.held[(i, j)]

    def at(self, x: float, z: float = 0.0) -> float:
        i, j = math.floor(x), math.floor(z)
        u, v = x - i, z - j
        u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        near = self._corner(i, j) * (1 - u) + self._corner(i + 1, j) * u
        far = self._corner(i, j + 1) * (1 - u) + self._corner(i + 1, j + 1) * u
        return near * (1 - v) + far * v


def mixed(a: float, b: float, share: float) -> float:
    return a + (b - a) * share


def between(a: tuple, b: tuple, share: float) -> tuple:
    return tuple(mixed(p, q, share) for p, q in zip(a, b, strict=False))


def eased(value: float) -> float:
    value = min(1.0, max(0.0, value))
    return value * value * (3 - 2 * value)


def crossed(a: tuple, b: tuple) -> tuple:
    return a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]


def unit(a: tuple) -> tuple:
    size = math.sqrt(sum(v * v for v in a)) or 1.0
    return tuple(v / size for v in a)


class Site:
    def __init__(self, seed: str, doors: list[tuple[float, float]], lean: tuple[float, float] = (0.0, 0.0)) -> None:
        self.rng, self.noise = random.Random(seed), Noise(seed)
        self.doors, self.lean = doors, lean
        self.rows: list[dict] = []
        self.count: dict[str, int] = {}

    def leant(self, at: tuple) -> tuple:
        x, y, z = at
        apart = min((math.dist((x, z), door) for door in self.doors), default=9.0)
        share = max(0.0, y) * eased((apart - 0.9) / 2.6)
        return x + self.lean[0] * share, y, z + self.lean[1] * share

    def hull(self, name: str, part: str, points: list, faces: list, material: str, colour: str = "", leans: bool = True, layer: str = "wall") -> None:
        at = [self.leant(p) for p in points] if leans else points
        low, high = ([pick(p[k] for p in at) for k in range(3)] for pick in (min, max))
        middle = [(a + b) / 2 for a, b in zip(low, high, strict=False)]
        self.count[name] = self.count.get(name, -1) + 1
        row = {"key": f"{name}/{self.count[name]}", "part": part, "shape": "hull", "role": "exterior", "layer": layer,
               "origin": [round(v, DECIMALS) for v in middle], "size": [round(b - a, DECIMALS) for a, b in zip(low, high, strict=False)], "yaw": 0.0, "pitch": 0.0,
               "material": material, "points": [[round(v - m, DECIMALS) for v, m in zip(p, middle, strict=False)] for p in at], "faces": faces}
        self.rows.append(row | ({"colour": colour} if colour else {}))

    def prism(self, name: str, part: str, near: list, far: list, material: str, colour: str = "", **more) -> None:
        count = len(near)
        faces = [list(range(count)), list(range(count, 2 * count))] + [[i, (i + 1) % count, count + (i + 1) % count, count + i] for i in range(count)]
        self.hull(name, part, [*near, *far], faces, material, colour, **more)

    def pole(self, name: str, a: tuple, b: tuple, thick: float, thin: float | None = None, colour: str = LOG, sides: int = 6, **more) -> None:
        way = unit(tuple(q - p for p, q in zip(a, b, strict=False)))
        across = unit(crossed(way, (0.0, 1.0, 0.0) if abs(way[1]) < 0.9 else (1.0, 0.0, 0.0)))
        other = crossed(way, across)
        turn = self.rng.uniform(0, 1)
        rings = []
        for at, radius in ((a, thick), (b, thick if thin is None else thin)):
            spread = [radius * self.rng.uniform(0.88, 1.1) for _ in range(sides)]
            rings.append([tuple(at[k] + r * (across[k] * math.cos(w) + other[k] * math.sin(w)) for k in range(3))
                          for r, w in ((spread[i], math.tau * (i + turn) / sides) for i in range(sides))])
        self.prism(name, "log", *rings, "timber", colour, **more)

    def board(self, name: str, a: tuple, b: tuple, width: float, thick: float, out: tuple, material: str = "plank", colour: str = "", **more) -> None:
        way = unit(tuple(q - p for p, q in zip(a, b, strict=False)))
        side = unit(crossed(way, out))
        ends = [[tuple(at[k] + side[k] * s * width / 2 + out[k] * d for k in range(3)) for s, d in ((-1, 0.0), (1, 0.0), (1, thick), (-1, thick))] for at in (a, b)]
        self.prism(name, "board", *ends, material, colour or self.rng.choice(BOARDS), **more)

    def stone(self, name: str, at: tuple, size: tuple, material: str = "rock", colour: str = "", **more) -> None:
        big = max(size) > 0.55
        rings = ((-0.5, 0.72), (-0.05, 1.0), (0.42, 0.66)) if big else ((-0.5, 0.95), (0.4, 0.66))
        count, turn, tip = (7 if big else 6), self.rng.uniform(0, math.tau), [self.rng.uniform(-0.22, 0.22) for _ in range(2)]
        points = []
        for high, reach in rings:
            for i in range(count):
                w = math.tau * i / count + self.rng.uniform(-0.25, 0.25)
                r = reach * self.rng.uniform(0.82, 1.12) / 2
                u, v = math.cos(w) * r * size[0], math.sin(w) * r * size[2]
                points.append((at[0] + u * math.cos(turn) - v * math.sin(turn), at[1] + high * size[1] + u * tip[0] + v * tip[1],
                               at[2] + u * math.sin(turn) + v * math.cos(turn)))
        faces = [list(range(count)), list(range(len(points) - count, len(points)))]
        for ring in range(len(rings) - 1):
            faces += [[ring * count + i, ring * count + (i + 1) % count, (ring + 1) * count + (i + 1) % count, (ring + 1) * count + i] for i in range(count)]
        self.hull(name, "rubble", points, faces, material, colour, **more)

    def tuft(self, at: tuple, high: float) -> None:
        count, points = 7, []
        for i in range(count):
            w = math.tau * (i + self.rng.uniform(-0.2, 0.2)) / count
            wide, reach, tall = 0.3 / count * math.tau * 0.5, high * self.rng.uniform(0.25, 0.75), high * self.rng.uniform(0.6, 1.0)
            for s in (-wide, wide):
                points.append((at[0] + 0.09 * math.cos(w + s), at[1] - 0.05, at[2] + 0.09 * math.sin(w + s)))
            points.append((at[0] + reach * math.cos(w), at[1] + tall, at[2] + reach * math.sin(w)))
        self.hull("tuft", "tuft", points, [[3 * i, 3 * i + 1, 3 * i + 2] for i in range(count)], "earth", self.rng.choice(GRASS), leans=False)

    def bank(self, line: list[tuple[float, float, float, float]], gaps: list[tuple[float, float, float]], grass: float = 0.7) -> None:
        def edge(x: float, z: float, nx: float, nz: float) -> list[tuple]:
            near = min((math.dist((x, z), gap[:2]) - gap[2] for gap in gaps), default=9.0)
            share = eased(near / 0.8 + 0.1)
            high = (0.13 + 0.09 * self.noise.at(x * 0.8 + 9, z * 0.8)) * share
            wide = (0.42 + 0.2 * self.noise.at(x * 0.6, z * 0.6 + 5)) * (0.4 + 0.6 * share)
            return [(x - nx * 0.05, -0.3, z - nz * 0.05), (x - nx * 0.05, high, z - nz * 0.05), (x + nx * wide * 0.45, high * 0.55, z + nz * wide * 0.45),
                    (x + nx * wide, -0.06, z + nz * wide)]

        for a, b in itertools.pairwise(line):
            middle = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
            if any(math.dist(middle, gap[:2]) < gap[2] for gap in gaps):
                continue
            self.prism("bank", "bank", edge(*a), edge(*b), "earth", BANK, leans=False)
            if self.rng.random() < grass:
                out, share = self.rng.uniform(0.02, 0.4), self.rng.random()
                self.tuft((mixed(a[0], b[0], share) + mixed(a[2], b[2], share) * out, 0.02, mixed(a[1], b[1], share) + mixed(a[3], b[3], share) * out),
                          self.rng.uniform(0.16, 0.34))


def stretch(a: float, b: float, step: float) -> list[float]:
    count = max(1, round((b - a) / step))
    return [mixed(a, b, i / count) for i in range(count + 1)]
