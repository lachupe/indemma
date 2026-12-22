from __future__ import annotations

from dataclasses import dataclass

from tools.house_lab import rough
from tools.house_lab.rough import stretch

DEEP = 1.6


@dataclass(frozen=True)
class Hole:
    at: float
    wide: float
    low: float
    high: float
    door: bool
    leaf: bool


@dataclass(frozen=True)
class Body:
    along: float
    across: float
    turned: bool
    holes: dict

    def put(self, a: float, y: float, c: float) -> tuple[float, float, float]:
        return (c, y, a) if self.turned else (a, y, c)

    def wall(self, side: str) -> tuple[float, int, bool]:
        lengthwise = (side in ("east", "west")) == self.turned
        return (self.along if lengthwise else self.across), (1 if side in ("south", "east") else -1), lengthwise

    def on(self, side: str, t: float, y: float, out: float = 0.0) -> tuple[float, float, float]:
        length, hand, lengthwise = self.wall(side)
        rim = (self.across if lengthwise else self.along) + out
        return self.put(t, y, hand * rim) if lengthwise else self.put(hand * rim, y, t)

    def outward(self, side: str) -> tuple[float, float, float]:
        a, b = self.on(side, 0.0, 0.0, 1.0), self.on(side, 0.0, 0.0)
        return a[0] - b[0], 0.0, a[2] - b[2]

    def doorsteps(self) -> list[tuple[float, float]]:
        return [self.on(side, hole.at, 0.0)[::2] for side, held in self.holes.items() for hole in held if hole.door]


SIDES = ("south", "north", "east", "west")


def body_of(fixture, middle: tuple[float, float], leaves: list[dict], gaps: set[str]) -> Body:
    turned = fixture.roof == "z"
    half = [float(v) / 2 for v in fixture.size]
    size = {leaf["key"].removeprefix("leaf/"): leaf["size"] for leaf in leaves}
    holes: dict[str, list[Hole]] = {side: [] for side in SIDES}
    for opening in fixture.openings:
        t = float(opening.at) - middle[0 if opening.side in ("north", "south") else 1]
        if opening.kind == "door":
            name = "/".join(opening.source.split(":")[1:])
            holes[opening.side].append(Hole(t, size[name][0], -DEEP, size[name][1], True, name not in gaps))
        else:
            holes[opening.side].append(Hole(t, 0.8, 1.35, 2.1, False, False))
    return Body(half[1] if turned else half[0], half[0] if turned else half[1], turned, {side: sorted(held, key=lambda h: h.at) for side, held in holes.items()})


def ring_of(body: Body, step: float = 0.9) -> list[tuple[float, float, float, float]]:
    line = []
    for side in ("south", "east", "north", "west"):
        length = body.wall(side)[0]
        ends = (-length, length) if side in ("south", "west") else (length, -length)
        if body.turned:
            ends = {"south": (-length, length), "east": (length, -length), "north": (length, -length), "west": (-length, length)}[side]
        nx, _, nz = body.outward(side)
        ts = stretch(*ends, step) if ends[0] < ends[1] else [-t for t in stretch(-ends[0], -ends[1], step)]
        line += [(*body.on(side, t, 0.0, 0.08)[::2], nx, nz) for t in ts]
    line.append(line[0])
    return line


class Build:
    def __init__(self, name: str, body: Body, lean: tuple[float, float] = (0.0, 0.0), high: float = 3.15) -> None:
        self.body, self.high = body, high
        self.site = rough.Site(name, body.doorsteps(), lean)
        self.noise = self.site.noise

    def ground(self, grass: float = 0.75) -> None:
        gaps = [(*spot, 1.0) for spot in self.body.doorsteps()]
        self.site.bank(ring_of(self.body), gaps, grass)
