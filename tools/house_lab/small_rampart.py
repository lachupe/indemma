from __future__ import annotations

import math
from itertools import pairwise

import numpy as np

from tools.house_lab.small_greenery import smooth_mesh

PIECE_LONG = 16.0
CREST = 5.6
SHELF = -3.1
BED = -6.4
BEND_FROM = 6.35
EDGE = 23.1
LANE_HALF = 0.535
BANK_FROM = 0.585
LIP = 0.095
FOSSE_FLOOR = 0.02
LANE_LEVEL = 0.06
GROWTH = ((5, 0.4, 0.34), (11, 2.2, 0.30), (23, 1.1, 0.22), (41, 4.0, 0.14))
BULGE = ((7, 1.9, 0.40), (17, 0.3, 0.35), (31, 3.3, 0.25))
SECTIONS = (
    ((-9.1, 0.0, "foot"), (-8.25, 2.0, "turf"), (-7.5, 4.3, "brow"), (5.8, 4.5, "walk"), (7.2, 5.6, "crest"), (8.1, 5.0, "brow"),
     (9.6, 1.8, "turf"), (12.2, -2.9, "foot"), (15.6, -4.8, "fosse"), (17.2, -6.4, "water"), (19.6, -6.4, "water"), (23.1, -3.1, "lip")),
    ((-9.1, 0.0, "foot"), (-7.5, 4.3, "brow"), (5.8, 4.5, "walk"), (7.2, 5.6, "crest"), (12.2, -2.9, "foot"), (17.2, -6.4, "water"), (19.6, -6.4, "water"), (23.1, -3.1, "lip")),
    ((-8.4, 0.0, "foot"), (6.6, 5.4, "crest"), (12.2, -2.9, "foot")),
)
SPACING = (0.205, 0.52)
FAR_STATIONS, STRAIGHT_SHARE = 9, 0.12
HILL_RINGS = (((0.86, 62), (0.68, 44), (0.50, 32), (0.32, 20), (0.15, 9)), ((0.74, 24), (0.42, 12)), ())
OUTER_RINGS = ((32, 48), (24, 16), (0, 8))


class Plan:
    def __init__(self, wall: list[dict], scale: float, gate_z: float) -> None:
        gate = wall[0]
        self.foot = np.array(gate["at"], float)
        self.out = np.array([math.sin(gate["turn"]), math.cos(gate["turn"])])
        self.along = np.array([math.cos(gate["turn"]), -math.sin(gate["turn"])])
        self.scale, self.gate_z = scale, gate_z
        self.points, self.ways = self.course(wall)
        steps = np.linalg.norm(np.diff(np.vstack((self.points, self.points[:1])), axis=0), axis=1)
        self.length = float(steps.sum())
        self.at = np.concatenate(([0.0], np.cumsum(steps)))

    def place(self, x: float, z: float) -> np.ndarray:
        away = np.array([x, z]) - self.foot
        return np.array([float(away @ self.along), float(away @ self.out)]) * self.scale + (0.0, self.gate_z)

    def course(self, wall: list[dict]) -> tuple[np.ndarray, np.ndarray]:
        points, ways = [], []
        for row in wall:
            radius, stretch = row["curve"][:2]
            half = PIECE_LONG * stretch / 2
            for x in np.linspace(-half, half, 17)[:-1]:
                turn = row["turn"] + (x / radius if radius else 0.0)
                way = np.array([math.sin(turn), math.cos(turn)])
                spot = np.array(row["at"]) + (way * radius if radius else x * np.array([math.cos(turn), -math.sin(turn)]))
                points.append(self.place(*spot))
                ways.append((float(way @ self.along), float(way @ self.out)))
        start = next(i for i, p in enumerate(points) if p[0] >= -1e-9)
        points, ways = points[start:] + points[:start], ways[start:] + ways[:start]
        return np.array(points), np.array(ways)

    def station(self, u: float) -> tuple[np.ndarray, np.ndarray]:
        u %= self.length
        loop, ways = np.vstack((self.points, self.points[:1])), np.vstack((self.ways, self.ways[:1]))
        spot = np.array([np.interp(u, self.at, loop[:, k]) for k in (0, 1)])
        way = np.array([np.interp(u, self.at, ways[:, k]) for k in (0, 1)])
        return spot, way / np.linalg.norm(way)

    def reach(self, off: float) -> float:
        near = BEND_FROM * self.scale
        return off * self.scale if off <= BEND_FROM else near + (off - BEND_FROM) * (1.0 - near) / (EDGE - BEND_FROM)


def waves(table: tuple, share: float) -> float:
    return sum(tall * math.sin(math.tau * count * share + start) for count, start, tall in table)


def stitch(inner: list[int], outer: list[int], turns: np.ndarray) -> list[tuple[int, int, int]]:
    out, i, j = [], 0, 0
    turn = lambda ring, k: turns[ring[k % len(ring)]] + math.tau * (k // len(ring))
    while i < len(inner) or j < len(outer):
        a, b = inner[i % len(inner)], outer[j % len(outer)]
        if j >= len(outer) or (i < len(inner) and turn(inner, i + 1) + turn(inner, i) <= turn(outer, j + 1) + turn(outer, j)):
            i += 1
            out.append((a, inner[i % len(inner)], b))
        else:
            j += 1
            out.append((b, a, outer[j % len(outer)]))
    return out


class Terrain:
    def __init__(self, points: np.ndarray, triangles: list[tuple[int, int, int]], tones: np.ndarray, rampart: int) -> None:
        self.points, self.triangles, self.tones, self.rampart = points, triangles, tones, rampart
        corners = points[np.array(triangles)]
        flat = corners[:, :, (0, 2)]
        self.heights = corners[:, :, 1]
        self.low, self.high, self.origin = flat.min(axis=1), flat.max(axis=1), flat[:, 0]
        self.u, self.v = flat[:, 1] - self.origin, flat[:, 2] - self.origin
        self.area = self.u[:, 0] * self.v[:, 1] - self.u[:, 1] * self.v[:, 0]

    def height(self, x: float, z: float) -> float:
        spot = np.array([x, z])
        near = np.flatnonzero(np.all(self.low - 1e-7 <= spot, axis=1) & np.all(self.high + 1e-7 >= spot, axis=1) & (np.abs(self.area) > 1e-9))
        p = spot - self.origin[near]
        s = (p[:, 0] * self.v[near, 1] - p[:, 1] * self.v[near, 0]) / self.area[near]
        t = (p[:, 1] * self.u[near, 0] - p[:, 0] * self.u[near, 1]) / self.area[near]
        hit = (s >= -1e-6) & (t >= -1e-6) & (s + t <= 1.0 + 1e-6)
        if not hit.any():
            raise ValueError(f"no ground at {(x, z)}")
        h = self.heights[near]
        return float((h[:, 0] + s * (h[:, 1] - h[:, 0]) + t * (h[:, 2] - h[:, 0]))[hit].max())

    def draw(self, builder) -> None:
        smooth_mesh(builder, self.points, self.triangles, self.tones)


def stations(plan: Plan, level: int) -> list[float]:
    if level == 2:
        return [LANE_HALF, *far_stations(plan), plan.length - LANE_HALF]
    count = round((plan.length - 2 * BANK_FROM) / SPACING[level])
    beside = [BANK_FROM + (plan.length - 2 * BANK_FROM) * i / count for i in range(count + 1)]
    return [0.0, LANE_HALF, *beside, plan.length - LANE_HALF]


def far_stations(plan: Plan) -> list[float]:
    marks = np.linspace(BANK_FROM, plan.length - BANK_FROM, 400)
    ways = np.array([plan.station(u)[1] for u in marks])
    bends = np.arccos(np.clip((ways[1:] * ways[:-1]).sum(axis=1), -1.0, 1.0))
    weight = np.concatenate(([0.0], np.cumsum(bends + STRAIGHT_SHARE * np.diff(marks))))
    return [float(u) for u in np.interp(np.linspace(0.0, weight[-1], FAR_STATIONS), weight, marks)]


def bank_height(off: float, tall: float, foot: float, upright: float) -> float:
    crest = LANE_LEVEL + CREST * upright
    if off < 7.0:
        return foot + tall * (crest - foot) / CREST
    if tall >= SHELF:
        return LIP + (tall - SHELF) * (crest - LIP) / (CREST - SHELF)
    return LIP + (tall - SHELF) * (LIP - FOSSE_FLOOR) / (SHELF - BED)


def terrain(plan: Plan, level: int, upright: float, half: float, hill, tone_of) -> Terrain:
    section = SECTIONS[level]
    held = []
    for u in stations(plan, level):
        spot, way = plan.station(u)
        far = min(u, plan.length - u)
        bank = 1.0 if far >= BANK_FROM - 1e-9 else 0.0
        inside = spot + way * plan.reach(section[0][0])
        foot = hill(*inside)
        rise, bulge = waves(GROWTH, u / plan.length), waves(BULGE, u / plan.length)
        rows = []
        for off, tall, kind in section:
            turf = bank * (kind in ("turf", "brow", "crest"))
            at = spot + way * (plan.reach(off) + 0.055 * bulge * turf * (1.0 if off > 0 else -0.6))
            y = bank_height(off, tall, foot, upright)
            y += 0.085 * rise * bank * {"crest": 1.0, "brow": 0.6, "walk": 0.35, "turf": 0.25}.get(kind, 0.0)
            if not bank and tall > SHELF + 0.3:
                y = min(y, LANE_LEVEL if off > 0 else foot)
            shade = "cheek" if far < BANK_FROM + 1e-6 and kind in ("turf", "brow", "crest", "walk") and bank else kind if bank or kind in ("fosse", "water", "lip") else "lane"
            rows.append(((at[0], y, at[1]), tone_of(shade, at[0], at[1], u)))
        held.append((math.atan2(spot[1], spot[0]), rows))
    held.sort(key=lambda each: each[0])
    count, deep = len(held), len(section)
    points = [rows[k][0] for k in range(deep) for _, rows in held]
    tones = [rows[k][1] for k in range(deep) for _, rows in held]
    rings = [list(range(k * count, (k + 1) * count)) for k in range(deep)]
    triangles = []
    for low, high in pairwise(rings):
        for i in range(count):
            a, b, c, d = low[i], low[(i + 1) % count], high[(i + 1) % count], high[i]
            triangles += [(a, b, d), (d, b, c)] if (i + low[0] // count) % 2 else [(a, b, c), (a, c, d)]
    rampart = len(triangles)

    def ring(rows: list) -> list[int]:
        start = len(points)
        for spot, tone in rows:
            points.append(spot)
            tones.append(tone)
        return list(range(start, len(points)))

    def turns_about(x: float, z: float) -> np.ndarray:
        return np.array([math.atan2(p[2] - z, p[0] - x) for p in points])

    def around(ids: list[int], x: float, z: float) -> list[int]:
        turns = turns_about(x, z)
        return sorted(ids, key=lambda at: turns[at])

    foot = np.array([points[at] for at in rings[0]])
    middle = foot[:, (0, 2)].mean(axis=0)
    last = rings[0]
    edge = np.array([[math.atan2(p[2] - middle[1], p[0] - middle[0]), math.hypot(p[0] - middle[0], p[2] - middle[1])] for p in foot])
    edge = edge[np.argsort(edge[:, 0])]
    for share, number in HILL_RINGS[level]:
        rows = []
        for k in range(number):
            turn = -math.pi + math.tau * (k + 0.5) / number
            far = float(np.interp(turn, edge[:, 0], edge[:, 1], period=math.tau)) * share
            x, z = middle[0] + far * math.cos(turn), middle[1] + far * math.sin(turn)
            rows.append(((x, hill(x, z), z), tone_of("hill", x, z, 0.0)))
        now = ring(rows)
        turns = turns_about(*middle)
        triangles += stitch(around(now, *middle), around(last, *middle), turns)
        last = now
    top = ring([((middle[0], hill(*middle), middle[1]), tone_of("hill", *middle, 0.0))])[0]
    last = around(last, *middle)
    triangles += [(top, b, a) for a, b in zip(last, last[1:] + last[:1], strict=True)]
    last = around(rings[-1], 0.0, 0.0)
    between, square = OUTER_RINGS[level]
    border = []
    for k in range(square):
        turn = -math.pi + math.tau * k / square
        way = np.array([math.cos(turn), math.sin(turn)])
        way *= half / np.abs(way).max()
        border.append(((way[0], 0.0, way[1]), tone_of("rim", way[0], way[1], 0.0)))
    if between:
        lip = np.array([[math.atan2(points[at][2], points[at][0]), math.hypot(points[at][0], points[at][2])] for at in last])
        rows = []
        for k in range(between):
            turn = -math.pi + math.tau * (k + 0.5) / between
            way = np.array([math.cos(turn), math.sin(turn)])
            far = 0.55 * float(np.interp(turn, lip[:, 0], lip[:, 1], period=math.tau)) + 0.45 * half / np.abs(way).max()
            rows.append(((way[0] * far, LIP * 0.6, way[1] * far), tone_of("rim", way[0] * far, way[1] * far, 0.0)))
        now = ring(rows)
        turns = turns_about(0.0, 0.0)
        triangles += stitch(last, around(now, 0.0, 0.0), turns)
        last = around(now, 0.0, 0.0)
    now = ring(border)
    turns = turns_about(0.0, 0.0)
    triangles += stitch(last, around(now, 0.0, 0.0), turns)
    return Terrain(np.array(points, float), triangles, np.array(tones, float), rampart)
