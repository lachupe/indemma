from __future__ import annotations

import itertools
import math
from dataclasses import dataclass, replace

from tools.house_lab import rough
from tools.house_lab.rough import mixed, stretch
from tools.house_lab.rough_houses import DEEP, SIDES, Body, Build, Hole, Roof, ring_of

OAK, BACKING = "6b5138", "655a4c"
NEAR, MIDDLE = 0, 1
KEY = "caravanserai"
SMALL = {"footstone": NEAR, "tuft": NEAR, "bank": MIDDLE, "rubble": NEAR, "patch": NEAR, "board": MIDDLE, "gable": MIDDLE, "post": MIDDLE, "roofplank": NEAR}
LEVEL = 0.02
BANDS = 3
SLATES = ("8d8579", "7f786d", "979083", "867c6c")
ARCH_HALF, ARCH_SPRING, ARCH_RING, ARCH_STONES = 1.7, 1.75, 0.46, 11
WINDOW = (0.9, 1.35, 2.25)
DOOR = (2.0, 2.7)
DOORS = {"arch": 8.0, "hallway": -8.0}
PROUD = {"arch": 0.12, "hallway": -0.14}
PLOT, LINE, WIDE, BACK = 8.0, 7.4, 15.4, -7.4
FRONT_DEEP, REAR_DEEP = 9.4, 5.4
FRONT, REAR = LINE - FRONT_DEEP / 2, BACK + REAR_DEEP / 2
SALVAGED, SOOT, SHADE = "6a6154", "3a3530", "3f372e"


@dataclass(frozen=True)
class Wing:
    name: str
    middle: tuple[float, float]
    along: float
    across: float
    high: float
    pitch: float
    sag: float
    stone: float
    windows: dict
    fallen: tuple[tuple[float, int, int], ...] = ()

    def reaches(self) -> tuple[float, float, float, float]:
        return self.middle[0] - self.along, self.middle[0] + self.along, self.middle[1] - self.across, self.middle[1] + self.across


WINGS = (
    Wing("arch", (WIDE / 2, FRONT), WIDE / 2, FRONT_DEEP / 2, 4.2, 35.0, 0.3, 1.9, {"south": (-4.4, 5.2), "east": (0.0,)}, ((-2.1, 1, 1), (4.4, 1, 2), (4.4, -1, 2))),
    Wing("hallway", (-WIDE / 2, FRONT), WIDE / 2, FRONT_DEEP / 2, 3.25, 33.0, 0.45, 1.6, {"south": (-5.2, 4.4), "west": (0.0,)}, ((-4.1, 1, 3), (2.0, -1, 2))),
    Wing("rear", (9.4, REAR), WIDE - 9.4, REAR_DEEP / 2, 2.5, 31.0, 0.35, 1.4, {"east": (0.0,)}, ((1.2, -1, 2),)),
)


def holes_of(wing: Wing) -> dict[str, list[Hole]]:
    held = {side: [Hole(at, WINDOW[0], WINDOW[1], WINDOW[2], False, False) for at in wing.windows.get(side, ())] for side in SIDES}
    held["south"] += [Hole(at - wing.middle[0], DOOR[0], 0.0, DOOR[1], True, True) for name, at in DOORS.items() if name == wing.name]
    return {side: sorted(found, key=lambda hole: hole.at) for side, found in held.items()}


def under_arch(t: float, half: float = ARCH_HALF) -> float:
    return ARCH_SPRING + math.sqrt(max(0.0, half * half - t * t))


class Range:
    def __init__(self, name: str, wing: Wing) -> None:
        self.wing, self.arch = wing, DOORS["arch"] - wing.middle[0] if wing.name == "arch" else None
        self.body = Body(wing.along, wing.across, False, holes_of(wing))
        self.build = Build(f"{name}/{wing.name}", self.body, high=wing.high)
        self.site, self.rng = self.build.site, self.build.site.rng
        self.roof = Roof(self.build, wing.pitch, wing.sag, eave=0.45, over=0.4, belly=0.05, swell=0.07)

    def stone_line(self, side: str):
        return lambda t: self.wing.stone + 0.45 * self.build.noise.at(t * 0.5 + 9 * SIDES.index(side), 3)

    def in_arch(self, side: str, t: float) -> bool:
        return self.arch is not None and side == "south" and abs(t - self.arch) < ARCH_HALF + ARCH_RING * 0.6

    def walls(self) -> None:
        body, build, site = self.body, self.build, self.site
        for side in SIDES:
            line = self.stone_line(side)
            head = lambda t, s=side: build.top(s, t)
            build.strip(side, "rubble", "", lambda t: -DEEP, line, 0.07, batter=0.12, step=2.0, part="plinth")
            build.strip(side, "plank", BACKING, line, lambda t, h=head: h(t) - 0.05, 0.0, deep=0.14, proud=-0.04, step=5.0)
            gone = {round(self.rng.uniform(-body.wall(side)[0], body.wall(side)[0]), 1) for _ in range(3)}
            self.planks(side, head, gone)
            build.patches(side, 2)
            for t in stretch(-body.wall(side)[0] + 0.15, body.wall(side)[0] - 0.15, 3.6):
                if not self.in_arch(side, t) and all(abs(h.at - t) > h.wide / 2 + 0.35 for h in body.holes[side]):
                    site.pole(f"post/{side}", body.on(side, t, line(t) - 0.3, 0.0), body.on(side, t + self.rng.uniform(-0.05, 0.05), build.high, 0.0), 0.15, 0.13)
            build.footstones(side, step=2.6, size=(0.6, 1.1))
            for hole in body.holes[side]:
                if not hole.door:
                    build.shuttered(side, hole)
                elif hole.at != self.arch:
                    build.doorway(side, hole)

    def planks(self, side: str, head, gone: set[float]) -> None:
        body, site, rng = self.body, self.site, self.rng
        length, out = body.wall(side)[0], body.outward(side)
        t = -length
        while t < length - 0.05:
            wide = min(rng.uniform(0.32, 0.56), length - t)
            middle, t = t + wide / 2, t + wide
            if self.in_arch(side, middle) or (any(abs(middle - at) < 0.3 for at in gone) and not self.near_way(side, middle)):
                continue
            hole = next((h for h in body.holes[side] if abs(h.at - middle) < (h.wide + wide) / 2 - 0.05), None)
            low = self.wing.stone - 0.35
            for foot, stop in ((low, None),) if hole is None else ((low, hole.low - 0.05), (hole.high + 0.1, None)):
                top = head(middle) + rng.uniform(-0.16, 0.05) if stop is None else stop
                if top - foot < 0.15:
                    continue
                tilt = rng.uniform(-0.03, 0.03) * min(1.0, top - foot)
                site.board(f"board/{side}", body.on(side, middle - tilt, foot + rng.uniform(-0.12, 0.05), rng.uniform(0.0, 0.03)), body.on(side, middle + tilt, top, rng.uniform(0.0, 0.04)), wide - 0.015, 0.05, out)

    def near_way(self, side: str, t: float) -> bool:
        return any(h.door and abs(h.at - t) < h.wide / 2 + 0.8 for h in self.body.holes[side])

    def archway(self) -> None:
        body, site, at = self.body, self.site, self.arch
        hole = next(h for h in body.holes["south"] if h.at == at)
        out = body.outward("south")
        for a, b in itertools.pairwise(stretch(-ARCH_HALF, ARCH_HALF, 0.3)):
            t = (a + b) / 2
            foot = hole.high + 0.12 if abs(t) < hole.wide / 2 + 0.05 else 0.02
            head = under_arch(t) + 0.12
            if head - foot > 0.1:
                site.board("infill", body.on("south", at + t, foot, 0.16), body.on("south", at + t, head, 0.16), b - a - 0.012, 0.06, out, "plank", SALVAGED, leans=False)
        for s in (-1, 1):
            t = at + s * (hole.wide / 2 + 0.1)
            site.pole("door/arch/post", body.on("south", t, -0.3, 0.2), body.on("south", t, hole.high + 0.12, 0.2), 0.11, 0.11, OAK, sides=4, leans=False)
        site.pole("door/arch/lintel", body.on("south", at - hole.wide / 2 - 0.3, hole.high + 0.12, 0.2), body.on("south", at + hole.wide / 2 + 0.3, hole.high + 0.12, 0.2), 0.12, 0.12, OAK, sides=4, leans=False)

        def ringed(points: list[tuple[float, float]], proud: float) -> None:
            site.prism("arch", "arch_stone", [body.on("south", at + t, y, proud) for t, y in points], [body.on("south", at + t, y, -0.3) for t, y in points], "stone", self.rng.choice(SLATES), leans=False)

        for s in (-1, 1):
            y = -DEEP
            while y < ARCH_SPRING - 0.05:
                top = min(ARCH_SPRING, 0.35 if y < 0 else y + self.rng.uniform(0.32, 0.46))
                top = ARCH_SPRING if ARCH_SPRING - top < 0.2 else top
                reach = ARCH_HALF + ARCH_RING * self.rng.uniform(0.95, 1.4)
                ringed([(s * ARCH_HALF, y), (s * reach, y), (s * reach, top - 0.015), (s * ARCH_HALF, top - 0.015)], self.rng.uniform(0.26, 0.34))
                y = top
        turns = [math.pi * i / ARCH_STONES for i in range(ARCH_STONES + 1)]
        for i, (a, b) in enumerate(itertools.pairwise(turns)):
            crown = i == ARCH_STONES // 2
            ring = ARCH_RING * (1.25 if crown else self.rng.uniform(0.92, 1.08))
            a, b = a + 0.006, b - 0.006
            ringed([(r * math.cos(w), ARCH_SPRING + r * math.sin(w)) for r, w in ((ARCH_HALF, a), (ARCH_HALF + ring, a), (ARCH_HALF + ring, b), (ARCH_HALF, b))], 0.38 if crown else self.rng.uniform(0.27, 0.34))
        site.stone("door/arch/step", body.on("south", at, -0.08, 0.35), (hole.wide + 1.0, 0.2, 0.9), leans=False)

    def covering(self) -> None:
        roof, site, rng, far = self.roof, self.site, self.rng, self.roof.reach()
        line = stretch(-far, far, 1.5)
        middles = [(a + b) / 2 for a, b in itertools.pairwise(line)]
        gone = set()
        for at, hand, wide in self.wing.fallen:
            first = min(range(len(middles)), key=lambda i: abs(middles[i] - at))
            for i in range(first, min(first + wide, len(middles))):
                gone |= {(i, band, hand) for band in range(1 if i == first else 0, BANDS if i % 2 else BANDS - 1)}
        for hand in (-1, 1):
            for a, b in itertools.pairwise(stretch(-far + 0.35, far - 0.35, 5.0)):
                site.prism("ceiling", "wall", *[[roof.at(at, share, hand, lift) for share, lift in ((0.0, -0.2), (0.86, -0.2), (0.86, -0.28), (0.0, -0.28))] for at in (a, b)], "oak", SHADE, layer="roof")
            for i, (a, b) in enumerate(itertools.pairwise(line)):
                for band in range(BANDS):
                    if (i, band, hand) in gone:
                        continue
                    ragged = rng.uniform(-0.03, 0.05)
                    low, high = band / BANDS, (band + 1) / BANDS + ragged
                    lift = 0.05 + rng.uniform(0.0, 0.035)
                    faces = [[roof.at(at, low, hand, lift + 0.03), roof.at(at, high, hand, lift + 0.12), roof.at(at, high, hand, lift - 0.02), roof.at(at, low, hand, lift - 0.06)] for at in (a, b)]
                    site.prism("shingles", "roof_plane", *faces, "weathered_shingle", rng.choice(SLATES), layer="roof")
        for i, _band, hand in sorted({(i, 0, hand) for i, _, hand in gone}):
            for a in (middles[i] - 0.3, middles[i] + 0.3):
                site.pole("rafter", roof.at(a, 0.0, hand, -0.02), roof.at(a + rng.uniform(-0.08, 0.08), 1.02, hand, -0.02), 0.085, 0.075, rough.LOG_PALE, layer="roof")
        bare = [a for a in stretch(-far, far, 1.2) if rng.random() > 0.12]
        for a in bare:
            if a + 1.2 <= far + LEVEL:
                site.pole("ridgepole", roof.at(a, 0.0, 1, 0.14), roof.at(min(a + 1.24, far), 0.0, 1, 0.14), 0.13, 0.12, rough.LOG, layer="roof")
        for i, band, hand in rng.sample(sorted(gone), min(3, len(gone))):
            spot = roof.at(middles[i], (band + 0.5) / BANDS, hand, 0.1)
            if band == BANDS - 1:
                site.tuft(spot, 0.3)
        roof.planks_over([(rng.uniform(-0.7, 0.7) * self.body.along, rng.uniform(0.35, 0.7), rng.choice((-1, 1)))])
        for side in SIDES:
            if not self.body.wall(side)[2]:
                roof.gable(side)

    def debris(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        for at, hand, wide in self.wing.fallen:
            side = next(s for s in SIDES if body.wall(s)[2] and body.wall(s)[1] == hand)
            for _ in range(4 * wide):
                t, out = at + rng.uniform(-0.4, 0.8 * wide + 0.4), rng.uniform(0.15, 0.6)
                size = rng.uniform(0.2, 0.5)
                if not self.near_way(side, t) and not self.in_arch(side, t):
                    site.stone("rubble", body.on(side, t, size * 0.2, out), (size, size * 0.7, size * 0.85), leans=False)

    def rows(self) -> list[dict]:
        self.walls()
        if self.arch is not None:
            self.archway()
        self.covering()
        self.debris()
        self.site.bank(ring_of(self.body, 1.9), [(*spot, 1.0) for spot in self.body.doorsteps()], 0.7)
        return moved(self.site.rows, self.wing.name, self.wing.middle)


def stack(name: str, x: float, z: float) -> list[dict]:
    site = rough.Site(f"{name}/stack", [])
    rings = []
    for y, half, deep in ((-DEEP, 1.25, 0.75), (1.6, 1.2, 0.72), (2.6, 0.75, 0.55), (4.6, 0.7, 0.55), (7.9, 0.66, 0.5), (9.1, 0.62, 0.48)):
        slip = 0.06 * site.noise.at(y * 1.7, 50)
        rings.append([(x + slip + s * half * site.rng.uniform(0.94, 1.06), y + (0.35 if y > 6 and s > 0 else 0.0), z + d * deep) for s, d in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for a, b in itertools.pairwise(rings):
        site.prism("stack", "plinth", a, b, "rubble", SOOT if b is rings[-1] else "", leans=False)
    return site.rows


def tumbled(name: str, middle: tuple[float, float], half: tuple[float, float], sides: tuple[str, ...], low: float, high: float) -> list[dict]:
    build = Build(name, Body(*half, False, {side: [] for side in SIDES}), high=high)
    site, rng = build.site, build.site.rng
    for side in sides:
        line = lambda t, s=side: min(high, max(low, (low + high) / 2 + (high - low) * build.noise.at(t * 0.42 + 13 * SIDES.index(s), 7)))
        build.strip(side, "rubble", "", lambda t: -DEEP, line, 0.09, deep=0.5, batter=0.1, step=1.4, part="plinth")
        for _ in range(4):
            size, t = rng.uniform(0.25, 0.6), rng.uniform(-0.9, 0.9) * build.body.wall(side)[0]
            site.stone("rubble", build.body.on(side, t, size * 0.2, -rng.uniform(0.8, 1.8)), (size, size * 0.7, size * 0.85), leans=False)
    return moved(site.rows, name.split("/")[-1], middle)


def fallen_beams(name: str, middle: tuple[float, float]) -> list[dict]:
    site = rough.Site(name, [])
    for foot, head in (((-5.0, 0.1, 1.6), (-7.4, 2.6, -1.4)), ((4.6, 0.1, 1.2), (6.6, 2.3, -1.9)), ((-2.0, 0.12, 1.7), (2.4, 0.25, -1.2))):
        site.pole("beam", foot, head, 0.15, 0.12, rough.LOG_PALE, leans=False)
    return moved(site.rows, name.split("/")[-1], middle)


def moved(rows: list[dict], name: str, middle: tuple[float, float]) -> list[dict]:
    dx, dz = middle
    return [row | {"key": f"{name}/{row['key']}", "origin": [round(row["origin"][0] + dx, 3), row["origin"][1], round(row["origin"][2] + dz, 3)]} for row in rows]


def inside(wing: Wing, x: float, z: float) -> bool:
    west, east, north, south = wing.reaches()
    return west + 0.05 < x < east - 0.05 and north + 0.05 < z < south - 0.05


def buried(row: dict, own: Wing) -> bool:
    if row["layer"] == "roof":
        return False
    spots = [(row["origin"][0] + p[0], row["origin"][2] + p[2]) for p in row["points"]]
    return any(all(inside(other, *spot) for spot in spots) for other in WINGS if other is not own)


def leaf(name: str, way: list[str]) -> dict:
    x, z, (wide, high) = DOORS[name], LINE + PROUD[name], DOOR
    return {"key": f"{name}/door/leaf", "part": "door_leaf", "shape": "box", "role": "leaf", "layer": "walls", "origin": [-x, high / 2, -z], "size": [wide, high, 0.1],
            "yaw": 180.0, "pitch": 0.0, "material": "oak", "colour": OAK, "pivot": [wide / 2 - x, 0.0, -z], "axis": 1, "way": way}


def walled_up(name: str, way: list[str]) -> list[dict]:
    site = rough.Site(f"{KEY}/{name}/shut", [])
    for i, (a, b) in enumerate(itertools.pairwise(stretch(-DOOR[0] / 2 - 0.12, DOOR[0] / 2 + 0.12, 0.34))):
        x, z, tilt = DOORS[name] + (a + b) / 2, LINE + max(0.0, PROUD[name]) - 0.02 * (i % 2), site.rng.uniform(-0.03, 0.03)
        site.board("board", (x - tilt, 0.0, z), (x + tilt, DOOR[1] + 0.16, z), b - a - 0.012, 0.06, (0.0, 0.0, 1.0), "plank", SALVAGED if name == "arch" else "", leans=False)
    rows = [turned(row | {"key": f"{name}/door/shut" + (f"/{i}" if i else "")}) for i, row in enumerate(site.rows)]
    rows[0]["way"] = way
    return rows


def turned(row: dict) -> dict:
    x, y, z = row["origin"]
    return row | {"origin": [-x, y, -z], "points": [[-a, b, -c] for a, b, c in row["points"]]}


def pieces() -> list[dict]:
    out = []
    for wing in WINGS:
        out += [row for row in Range(KEY, wing).rows() if not buried(row, wing)]
    out += stack(KEY, 5.2, BACK + REAR_DEEP + 0.15)
    yard = ((3.5 - WIDE) / 2, REAR)
    out += tumbled(f"{KEY}/tumbled", yard, ((WIDE + 3.5) / 2 - 0.3, REAR_DEEP / 2), ("north", "west"), 0.5, 2.7) + fallen_beams(f"{KEY}/tumbled", yard)
    for row in out:
        level = SMALL.get(row["key"].split("/")[1])
        if level is not None and "/back" not in row["key"]:
            row["detail"] = level
    return out


def plan(rooms: list[str], ways: dict[str, list[str]]) -> dict:
    return {"key": KEY, "family": "country_house", "old": True, "rooms": rooms, "leaf_kind": "plank", "door_side": "north", "door_foot": [-DOORS["arch"], 0.0, -PLOT], "lamp": False,
            "shut": [row for name, way in ways.items() for row in walled_up(name, way)],
            "placements": [turned(row) for row in pieces()] + [leaf(name, way) for name, way in ways.items()]}
