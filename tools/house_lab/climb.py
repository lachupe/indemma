from __future__ import annotations

import math
from dataclasses import dataclass
from fractions import Fraction

from tools.house_lab import parts as P

KINDS = ("stair", "turning", "ladder", "trapdoor")
HEADROOM = float(P.FOLK["door_tall"][1])
LADDER_SLANT = 0.27
LADDER_WIDTH = 0.8
LADDER_WELL = (1.4, 1.4)
RUNG = 0.3
RAIL = 0.12
HATCH = 0.1


@dataclass(frozen=True)
class Climb:
    kind: str
    low: str
    high: str
    at: tuple[Fraction, Fraction]
    heading: int = 0
    width: Fraction = P.q(2)
    turn: str = "left"


@dataclass(frozen=True)
class Piece:
    key: str
    part: str
    along: tuple[float, float]
    across: tuple[float, float]
    y: tuple[float, float]
    flight: int


@dataclass
class Shape:
    pieces: list[Piece]
    wells: list[tuple[float, float, float, float]]
    rise: float
    arrive: tuple[float, float]
    hatch: tuple[tuple[float, float], tuple[float, float]] | None = None


def axes(heading: int) -> tuple[tuple[float, float], tuple[float, float]]:
    a = math.radians(heading)
    u = (round(math.cos(a), 12), round(math.sin(a), 12))
    return u, (u[1], -u[0])


def to_plan(c: Climb, along: float, across: float) -> tuple[float, float]:
    u, n = axes(c.heading)
    return float(c.at[0]) + u[0] * along + n[0] * across, float(c.at[1]) + u[1] * along + n[1] * across


def plan_rect(c: Climb, along: tuple[float, float], across: tuple[float, float]) -> tuple[float, float, float, float]:
    pts = [to_plan(c, a, b) for a in along for b in across]
    return (round(min(p[0] for p in pts), 6), round(min(p[1] for p in pts), 6),
            round(max(p[0] for p in pts), 6), round(max(p[1] for p in pts), 6))


def risers(height: float) -> tuple[int, float]:
    n = math.ceil(height / float(P.RISER) - 1e-9)
    return n, height / n


def _steps(c: Climb, base: float, height: float) -> tuple[list[Piece], float, tuple[float, float]]:
    n, r = risers(height)
    t, w = float(P.TREAD), float(c.width)
    side = (-w / 2, w / 2)
    if c.kind == "stair":
        pieces = [Piece(f"tread-{i}", "tread", (i * t, (i + 1) * t), side, (base, base + (i + 1) * r), 0) for i in range(n - 1)]
        return pieces, r, ((n - 1) * t + 0.5, 0.0)
    first = n // 2
    pieces = [Piece(f"tread-{i}", "tread", (i * t, (i + 1) * t), side, (base, base + (i + 1) * r), 0) for i in range(first)]
    land = (first * t, first * t + w)
    pieces.append(Piece("landing", "tread", land, side, (base, base + (first + 1) * r), 1))
    sign = 1.0 if c.turn == "left" else -1.0
    for k in range(n - 2 - first):
        a, b = w / 2 + k * t, w / 2 + (k + 1) * t
        pieces.append(Piece(f"tread-{first + 1 + k}", "tread", land, (min(sign * a, sign * b), max(sign * a, sign * b)),
                            (base, base + (first + 2 + k) * r), 1))
    reach = w / 2 + (n - 2 - first) * t + 0.5
    return pieces, r, ((land[0] + land[1]) / 2, sign * reach)


def _ladder(c: Climb, base: float, height: float, underside: float) -> tuple[list[Piece], float, tuple[float, float]]:
    d = height * LADDER_SLANT
    half = LADDER_WIDTH / 2
    pieces = []
    i = 1
    while base + i * RUNG + 0.04 < underside:
        y = base + i * RUNG
        at = d * (y - base) / height
        pieces.append(Piece(f"rung-{i}", "rung", (at - 0.05, at + 0.05), (-half + RAIL, half - RAIL), (y - 0.04, y + 0.04), 0))
        i += 1
    for name, edge in (("rail-l", -half), ("rail-r", half - RAIL)):
        pieces.append(Piece(name, "rail", (0.0, d), (edge, edge + RAIL), (base, base + height), 0))
    return pieces, RUNG, (d + 0.5, 0.0)


def shape(c: Climb, base: float, height: float, underside: float) -> Shape:
    if c.kind not in KINDS:
        raise ValueError(f"climb kind {c.kind} is not one of {', '.join(KINDS)}")
    if c.kind in ("ladder", "trapdoor"):
        pieces, rise, arrive = _ladder(c, base, height, underside)
        d = height * LADDER_SLANT
        side = (-LADDER_WELL[1] / 2, LADDER_WELL[1] / 2)
        wells = [plan_rect(c, (d - LADDER_WELL[0], d), side)]
        hatch = ((d - LADDER_WELL[0] - HATCH, d - LADDER_WELL[0]), side) if c.kind == "trapdoor" else None
        return Shape(pieces, wells, rise, arrive, hatch)
    pieces, rise, arrive = _steps(c, base, height)
    low = [p for p in pieces if underside - p.y[1] < HEADROOM]
    wells = []
    for flight in sorted({p.flight for p in low}):
        group = [p for p in low if p.flight == flight]
        wells.append(plan_rect(c, (min(p.along[0] for p in group), max(p.along[1] for p in group)),
                               (min(p.across[0] for p in group), max(p.across[1] for p in group))))
    return Shape(pieces, wells, rise, arrive)


def rect_minus(rect: tuple[float, float, float, float], holes: list[tuple[float, float, float, float]]
               ) -> list[tuple[float, float, float, float]]:
    x0, z0, x1, z1 = rect
    cut = [(max(h[0], x0), max(h[1], z0), min(h[2], x1), min(h[3], z1)) for h in holes]
    cut = [h for h in cut if h[2] - h[0] > 1e-6 and h[3] - h[1] > 1e-6]
    xs = sorted({x0, x1} | {v for h in cut for v in (h[0], h[2])})
    out = []
    for a, b in zip(xs, xs[1:]):
        mid = (a + b) / 2
        blocked = sorted((h[1], h[3]) for h in cut if h[0] < mid < h[2])
        z = z0
        for s, e in blocked:
            if s > z + 1e-6:
                out.append((a, z, b, s))
            z = max(z, e)
        if z1 > z + 1e-6:
            out.append((a, z, b, z1))
    return out
