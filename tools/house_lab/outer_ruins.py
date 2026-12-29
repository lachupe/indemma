from __future__ import annotations

import argparse
import itertools
import json
import math
import sys
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.shared.grid import LEVEL_HEIGHT
from bake.ways import way_records
from tools.house_lab import home_site, homes, ruins
from tools.house_lab.rough_houses import DEEP, SEAM, SIDES, Body, Build, Hole

OUT_PATH = ROOT / "data" / "house_kit" / "outer" / "ruins.json"
FAMILY = "ruin"
STONE = "c9c1b0"
GREY = "b8b4aa"
DARK_WOOD = "443a31"
WIDE, SILL, HEAD = ruins.WINDOW
UPPER = (5.5, 6.8)
STEPS, FIRST_STEPS = 17, 10
TOWER_OUT, TOWER_IN = 3.4, 2.8
TOP, DOOR_TURN, DOOR_HIGH = 6.6, 16.0, 2.7
SLIT = (3.6, 4.8)
MERLONS = (0.8, 0.8, 0.45, 0.0, 0.0, 0.7, 0.8, 0.8, 0.0, 0.8, 0.3, 0.0, 0.8, 0.8, 0.6, 0.0)
ARCH_HALF, ARCH_SPRING, ARCH_CROWN = 1.4, 2.0, 3.4


def window(at: float, low: float = SILL, high: float = HEAD) -> Hole:
    return Hole(at, WIDE, low, high, False, False)


def archway(at: float, wide: float, high: float) -> Hole:
    return Hole(at, wide, -DEEP, high, True, False)


def body_with(along: float, across: float, holes: dict) -> Body:
    return Body(along, across, False, {side: sorted(holes.get(side, []), key=lambda h: h.at) for side in SIDES})


def crest_of(points: list[tuple[float, float]], t: float) -> float:
    if t <= points[0][0]:
        return points[0][1]
    for (a, low), (b, high) in itertools.pairwise(points):
        if t <= b:
            return low + (high - low) * (t - a) / (b - a)
    return points[-1][1]


class BrokenRoofRuin(ruins.Ruin):
    def __init__(self, name: str, body: Body) -> None:
        super().__init__(name, body, "stone", STONE, True, False)
        self.hearth, self.at = "north", 0.0
        self.windows = self.picked_windows()
        self.gaps = {side: [] for side in SIDES}
        self.line = {side: self.profile(side) for side in SIDES}

    def rows(self) -> list[dict]:
        self.stump()
        return [row for row in super().rows() if row["key"] != "stack/2" and not row["key"].startswith("stack/chip/")]


class TallRuin(ruins.Ruin):
    def __init__(self, name: str, body: Body, crests: dict, upper: dict) -> None:
        self.crests, self.upper = crests, upper
        super().__init__(name, body, "stone", STONE, False, False)

    def picked_windows(self) -> list[tuple[str, float]]:
        return [(side, h.at) for side in SIDES for h in self.body.holes[side] if not h.door]

    def gap_places(self) -> dict:
        return {side: [] for side in SIDES}

    def profile(self, side: str):
        def crest(t: float) -> float:
            return crest_of(self.crests[side], t) + 0.14 * self.noise.at(t * 2.3 + 13 * SIDES.index(side), 3) + SEAM * SIDES.index(side)
        return crest

    def openings(self, side: str) -> list[Hole]:
        return self.body.holes[side] + self.upper.get(side, [])

    def foot_of(self, side: str, hole: Hole, t: float) -> float:
        return hole.high

    def masonry(self, side: str) -> None:
        length, rng = self.body.wall(side)[0], self.rng
        held = self.openings(side)
        cuts = sorted({-length, length} | {h.at + s * h.wide / 2 for h in held for s in (-1, 1)})
        for a, b in itertools.pairwise(cuts):
            if b - a < 0.02:
                continue
            holes = sorted((h for h in held if h.at - h.wide / 2 < (a + b) / 2 < h.at + h.wide / 2), key=lambda h: h.low)
            t = a
            while t < b - 0.04:
                span = rng.uniform(0.3, 0.42) if any(self.curved(side, h) for h in holes) else rng.uniform(0.5, 1.15)
                end = b if b - (t + span) < 0.25 else min(b, t + span)
                top = self.line[side]((t + end) / 2)
                top = round(top / ruins.COURSE) * ruins.COURSE + rng.choice((0.0, 0.12, -0.12, 0.2))
                self.tops[side].append((t, end, top))
                spans, foot = [], 0.3
                for hole in holes:
                    spans.append((foot, min(top, hole.low)))
                    foot = max(foot, self.foot_of(side, hole, (t + end) / 2))
                spans.append((foot, top))
                for low, high in spans:
                    if high - low < 0.05:
                        continue
                    count = max(1, round((high - low) / 0.9))
                    for k in range(count):
                        y0, y1 = (low + (high - low) * j / count for j in (k, k + 1))
                        self.block(f"wall/{side}", side, t, end, (y0, y0), (y1, y1), rng.uniform(0.0, 0.07), -ruins.WALL_DEEP, self.rubble)
                t = end

    def curved(self, side: str, hole: Hole) -> bool:
        return False

    def upper_windows(self) -> None:
        for side in SIDES:
            for number, hole in enumerate(self.upper.get(side, [])):
                self.window(side, hole, number + 2)

    def timbers(self) -> None:
        return


class SouthRoadInn(TallRuin):
    def stair(self) -> None:
        body = self.body
        west, north = -body.along + ruins.WALL_DEEP, -body.across + ruins.WALL_DEEP
        corner = north + 0.9
        start = body.across - ruins.WALL_DEEP - 0.15
        for k in range(FIRST_STEPS):
            run = (start - corner) / FIRST_STEPS
            self.block_at("stair", (west, west + 0.9), (0.0, LEVEL_HEIGHT * (k + 1) / STEPS), (start - run * (k + 1), start - run * k), "stone", STONE)
        self.block_at("stair", (west, west + 0.9), (0.0, LEVEL_HEIGHT * FIRST_STEPS / STEPS), (north, corner), "stone", STONE)
        for k in range(STEPS - FIRST_STEPS):
            x = west + 0.9 + 0.28 * k
            self.block_at("stair", (x, x + 0.28), (0.0, LEVEL_HEIGHT * (FIRST_STEPS + k + 1) / STEPS), (north, corner), "stone", STONE)
        x = west + 0.9 + 0.28 * (STEPS - FIRST_STEPS)
        while x < body.along - ruins.WALL_DEEP - 0.1:
            wide = min(self.site.rng.uniform(0.9, 1.4), body.along - ruins.WALL_DEEP - x)
            reach = north + self.site.rng.uniform(0.9, 1.6)
            self.block_at("upper", (x, x + wide - 0.03), (LEVEL_HEIGHT - 0.16, LEVEL_HEIGHT), (north, reach), "stone", GREY)
            self.site.pole("upper/joist", (x + wide / 2, LEVEL_HEIGHT - 0.25, -body.across + 0.3), (x + wide / 2, LEVEL_HEIGHT - 0.25, body.across - 0.3), 0.11, 0.1, DARK_WOOD, sides=5, leans=False)
            x += wide

    def block_at(self, name: str, xs: tuple, ys: tuple, zs: tuple, material: str, colour: str) -> None:
        near, far = ([(x, ys[0], z), (x, ys[1], z), (xs[1], ys[1], z), (xs[1], ys[0], z)] for x, z in ((xs[0], zs[0]), (xs[0], zs[1])))
        self.site.prism(name, "floor", near, far, material, colour, leans=False)

    def bar(self) -> None:
        x = self.body.along - ruins.WALL_DEEP - 1.3
        deep = self.body.across - ruins.WALL_DEEP - 0.1
        self.block_at("bar", (x, x + 0.5), (0.0, 1.05), (-deep + 0.45, deep - 0.45), "oak", DARK_WOOD)
        self.block_at("bar", (x - 0.06, x + 0.58), (1.05, 1.15), (-deep + 0.35, deep - 0.35), "oak", ruins.OAK)

    def rows(self) -> list[dict]:
        self.stair()
        self.bar()
        self.upper_windows()
        return super().rows()


class ArchedRuin(TallRuin):
    def curved(self, side: str, hole: Hole) -> bool:
        return hole.door

    def foot_of(self, side: str, hole: Hole, t: float) -> float:
        if not hole.door:
            return hole.high
        share = min(1.0, abs(t - hole.at) / (hole.wide / 2))
        return ARCH_SPRING + (ARCH_CROWN - ARCH_SPRING) * math.sqrt(1.0 - share * share)

    def jambs(self, side: str, hole: Hole) -> None:
        body, site = self.body, self.site
        for s in (-1, 1):
            y = 0.0
            while y < ARCH_SPRING - 0.05:
                tall = min(site.rng.uniform(0.38, 0.62), ARCH_SPRING - y)
                reach = site.rng.uniform(0.26, 0.5)
                back = -ruins.WALL_DEEP - 0.05
                ends = [[body.on(side, hole.at + s * (hole.wide / 2 + d), h, o) for h, o in ((y, 0.1), (y + tall - 0.02, 0.1), (y + tall - 0.02, back), (y, back))]
                        for d in (-SEAM, reach)]
                site.prism(f"jamb/{side}", "wall", *ends, self.material, self.colour, leans=False)
                y += tall
        half, rise, count = hole.wide / 2, ARCH_CROWN - ARCH_SPRING, 9
        for k in range(count):
            ends = []
            for turn in (math.pi * k / count, math.pi * (k + 0.96) / count):
                t, y = hole.at - math.cos(turn) * half, ARCH_SPRING + math.sin(turn) * rise
                far_t, far_y = hole.at - math.cos(turn) * (half + 0.4), ARCH_SPRING + math.sin(turn) * (rise + 0.4)
                ends.append([body.on(side, t, y, 0.11), body.on(side, far_t, far_y, 0.11), body.on(side, far_t, far_y, -ruins.WALL_DEEP - 0.05), body.on(side, t, y, -ruins.WALL_DEEP - 0.05)])
            site.prism(f"lintel/{side}", "wall", *ends, self.material, GREY, leans=False)

    def stair(self) -> None:
        body, site = self.body, self.site
        x0, x1 = -body.along + ruins.WALL_DEEP, -body.along + ruins.WALL_DEEP + 1.0
        count, start = 17, body.across - ruins.WALL_DEEP - 0.3
        run = 0.29
        for k in range(count):
            if k in (6, 11, 12):
                continue
            z, high = start - run * k, 4.4 * (k + 1) / count
            site.board("stair/tread", (x0, high, z), (x1, high, z - 0.02), 0.3, 0.07, (0.0, 1.0, 0.0), "timber", DARK_WOOD, leans=False)
        for x in (x0 + 0.08, x1 - 0.08):
            site.pole("stair/string", (x, 0.05, start + 0.15), (x, 4.3, start - run * count), 0.09, 0.08, DARK_WOOD, sides=5, leans=False)
        end = start - run * count
        for x in (x0 + 0.15, x0 + 0.5, x0 + 0.85):
            site.board("stair/landing", (x, 4.42, end + 0.2), (x, 4.42, -body.across + ruins.WALL_DEEP), 0.32, 0.08, (0.0, 1.0, 0.0), "timber", DARK_WOOD, leans=False)

    def rows(self) -> list[dict]:
        self.stair()
        return super().rows()


def turned_to(angle: float, radius: float, y: float) -> tuple[float, float, float]:
    way = math.radians(angle)
    return radius * math.sin(way), y, -radius * math.cos(way)


class RoundTower:
    def __init__(self, name: str) -> None:
        self.build = Build(name, body_with(TOWER_OUT, TOWER_OUT, {}), high=3.5)
        self.site, self.noise, self.rng = self.build.site, self.build.noise, self.build.site.rng

    def wedge(self, name: str, part: str, turn: tuple, radii: tuple, ys: tuple, material: str, colour: str, **more) -> None:
        ends = [[turned_to(a, radii[1], ys[0]), turned_to(a, radii[1], ys[1]), turned_to(a, radii[0], ys[1]), turned_to(a, radii[0], ys[0])] for a in turn]
        self.site.prism(name, part, *ends, material, colour, leans=False, **more)

    def wall(self) -> None:
        rng = self.rng
        start = 180.0 + DOOR_TURN
        while start < 540.0 - DOOR_TURN - 0.1:
            end = min(start + 9.0, 540.0 - DOOR_TURN)
            middle = (start + end) / 2 % 360.0
            self.wedge("plinth", "plinth", (start, end), (TOWER_IN - 0.07, TOWER_OUT + 0.1), (-DEEP, 0.3), "rubble", "")
            slit = min(abs(middle - 70.0), abs(middle - 290.0)) < 4.0
            for low, high in ((0.3, SLIT[0]), (SLIT[1], TOP)) if slit else ((0.3, TOP),):
                count = max(1, round((high - low) / 0.85))
                for k in range(count):
                    y0, y1 = (low + (high - low) * j / count for j in (k, k + 1))
                    self.wedge("wall", "wall", (start, end), (TOWER_IN, TOWER_OUT + rng.uniform(0.0, 0.07)), (y0, y1), "stone", GREY)
            start = end
        for side in (-1, 1):
            a = 180.0 + side * DOOR_TURN
            self.wedge("jamb", "wall", (a, a + side * 4.0), (TOWER_IN - 0.06, TOWER_OUT + 0.11), (0.0, DOOR_HIGH), "stone", STONE)
        self.wedge("head", "wall", (180.0 - DOOR_TURN, 180.0 + DOOR_TURN), (TOWER_IN - 0.02, TOWER_OUT + 0.09), (DOOR_HIGH, DOOR_HIGH + 0.45), "stone", STONE)
        for k in range(4):
            a = 180.0 - DOOR_TURN + k * DOOR_TURN / 2
            self.wedge("wall", "wall", (a, a + DOOR_TURN / 2), (TOWER_IN, TOWER_OUT), (DOOR_HIGH + 0.45, TOP), "stone", GREY)

    def stair(self) -> None:
        count = 26
        for k in range(count):
            a, high = 220.0 + 230.0 * k / count, (TOP - 0.2) * (k + 1) / count
            self.wedge("stair", "floor", (a, a + 230.0 / count + 0.4), (TOWER_IN - 0.95, TOWER_IN + 0.02), (high - 0.14, high), "plank", DARK_WOOD)

    def top_floor(self) -> None:
        for k in range(16):
            turn = (22.5 * k, 22.5 * (k + 1))
            if k in (3, 9):
                spans = ((0.05, 0.9), (2.0, TOWER_IN + 0.05))
            elif k == 4:
                spans = ((0.05, 1.4),)
            elif k == 2:
                spans = ((0.05, 1.3),)
            else:
                spans = ((0.05, TOWER_IN + 0.05),)
            for radii in spans:
                self.wedge("top", "floor", turn, radii, (TOP - 0.22, TOP), "stone", GREY, layer="roof")

    def battlements(self) -> None:
        rng = self.rng
        for k in range(32):
            a = 11.25 * k
            self.wedge("parapet", "wall", (a, a + 11.25), (TOWER_IN, TOWER_OUT + 0.06), (TOP, TOP + 0.45 + rng.choice((0.0, 0.0, -0.18))), "stone", GREY, layer="roof")
        for number, high in enumerate(MERLONS):
            if high <= 0.0:
                continue
            a = 22.5 * number
            self.wedge("merlon", "wall", (a, a + 12.0), (TOWER_IN, TOWER_OUT + 0.08), (TOP + 0.27, TOP + 0.45 + high), "stone", STONE, layer="roof")

    def litter(self) -> None:
        rng, site = self.rng, self.site
        for _ in range(30):
            angle, radius = rng.uniform(0.0, 360.0), rng.uniform(TOWER_OUT + 0.2, TOWER_OUT + 1.6)
            if abs(angle - 180.0) < 40.0:
                continue
            size = rng.uniform(0.2, 0.65)
            site.stone("heap", turned_to(angle, radius, size * 0.18), (size, size * rng.uniform(0.5, 0.8), size * rng.uniform(0.7, 1.1)))
        for _ in range(8):
            site.tuft(turned_to(rng.uniform(0.0, 140.0), rng.uniform(0.3, TOWER_IN - 1.2), 0.0), rng.uniform(0.18, 0.3))

    def bank(self) -> None:
        line = []
        for k in range(41):
            angle = math.radians(k * 9.0)
            out, along = math.sin(angle), -math.cos(angle)
            line.append(((TOWER_OUT + 0.08) * out, (TOWER_OUT + 0.08) * along, out, along))
        self.site.bank(line, [(0.0, TOWER_OUT, 1.5)], 0.9)

    def rows(self) -> list[dict]:
        self.wall()
        self.stair()
        self.top_floor()
        self.battlements()
        self.litter()
        self.bank()
        return ruins.Ruin.levelled(None, self.site.rows)


def round_tower(door: float) -> list[dict]:
    return RoundTower("ruin-tower").rows()


def south_road_inn(door: float) -> list[dict]:
    body = body_with(3.5, 1.8, {"south": [window(-2.3), archway(door, 2.0, 2.7), window(2.3)], "north": [window(1.0), window(2.4)], "east": [window(0.0)]})
    crests = {"south": [(-3.5, 7.2), (-2.3, 7.0), (-1.2, 5.6), (0.0, 5.2), (1.4, 6.9), (3.5, 7.1)],
              "north": [(-3.5, 7.4), (-1.4, 7.7), (0.4, 7.3), (2.2, 5.0), (3.5, 6.4)],
              "east": [(-1.8, 6.6), (-0.6, 7.6), (0.6, 7.6), (1.8, 7.0)],
              "west": [(-1.8, 7.6), (0.0, 7.4), (0.8, 7.7), (1.8, 7.4)]}
    upper = {"west": [window(0.4, *UPPER)], "north": [window(-0.4, *UPPER)], "east": [window(0.0, *UPPER)]}
    return SouthRoadInn("ruin-inn-tall", body, crests, upper).rows()


def tower_house(door: float) -> list[dict]:
    body = body_with(2.8, 3.1, {"east": [archway(door, 2 * ARCH_HALF, ARCH_CROWN)]})
    crests = {"south": [(-2.8, 6.0), (-1.2, 5.6), (-0.5, 5.8), (-0.2, 2.6), (1.3, 1.9), (2.8, 2.4)],
              "north": [(-2.8, 5.5), (-1.8, 6.2), (-0.5, 5.4), (-0.1, 2.2), (1.5, 2.9), (2.8, 3.0)],
              "west": [(-3.1, 5.8), (0.0, 6.2), (3.1, 5.6)],
              "east": [(-3.1, 3.4), (-1.2, 4.7), (0.2, 4.4), (1.6, 3.9), (3.1, 2.4)]}
    return ArchedRuin("ruin-arch", body, crests, {}).rows()


def fireplace_inn(door: float) -> list[dict]:
    return BrokenRoofRuin("ruin-inn", body_with(4.2, 4.6, {"south": [window(-2.0), window(2.0)], "west": [window(-2.2), window(2.2)], "north": [window(2.6)]})).rows()


RUINS: dict[str, tuple] = {
    "space:house-11099": ("ruin-inn", fireplace_inn, (4.2, 4.6), 0.0),
    "space:the-remains-of-an-inn": ("ruin-inn-tall", south_road_inn, (3.5, 1.8), 0.0),
    "space:ruined-tower-2": ("ruin-tower", round_tower, (3.5, 3.5), 0.0),
    "space:decaying-building": ("ruin-arch", tower_house, (2.8, 3.1), 1.2),
}


def plan_of(space: str, world, rows: dict, ground) -> tuple[dict, str]:
    key, build, (along, across), shift = RUINS[space]
    record = world.spaces[space]
    members = [str(room) for room in record.get("claimed") or record["members"]]
    front = record["front"]["room"]
    ways = [(row, face) for row in rows.values() if row.get("drawer") == "model:" + space for face in row["faces"].values() if face["room"] in members and face["far"] == front]
    if len(ways) != 1 or record.get("display") != "portal":
        raise ValueError(f"{space}: it is not drawn as one outside with one front way")
    row, face = ways[0]
    side = face["dir"]
    shut = any(held.get("secret") for held in row["faces"].values())
    outside = next(held for held in row["faces"].values() if held["room"] == face["far"])
    fit = record["front_fit"]
    door = tuple(at * home_site.CELL_UNITS + toward + step for at, toward, step in zip(fit["at"], fit["toward"], outside["window"]["at"], strict=True))
    site = home_site.Site(space, door, side, record["land"], ())
    length, depth = (2 * along, 2 * across) if side in ("north", "south") else (2 * across, 2 * along)
    text = world.rooms[members[0]]["text"]
    look = replace(homes.look_of("cottage", space, text, (), side), length=length, depth=depth, front="long", porch=False, shift=shift)
    near = replace(ground, homes={k: r for k, r in ground.homes.items() if k != space})
    centre = site.spot(-shift, -look.depth / 2)
    offset = door[0] - centre[0] if side in ("north", "south") else centre[1] - door[1]
    offset = round(offset, 2) + 0.0
    foot = body_with(along, across, {}).on(side, offset, 0.0)
    plan = {"key": key, "family": FAMILY, "old": True, "rooms": members, "leaf_kind": "none", "door_side": side, "door_foot": [round(v, 4) for v in foot], "placements": build(offset)}
    if shut:
        plan["lamp"] = False
    return plan, home_site.problem(site, look, near)


def build_outer_ruins(world_root: Path | None = None) -> tuple[dict, list[str]]:
    sys.path.insert(0, str(ROOT / "tools"))
    import house_drawers

    base = world_root or ROOT
    world = house_drawers.Baked(str(base))
    rows = way_records.read_sides(way_records.path_in(base / "data" / "world"))
    ground = home_site.read(base / "data" / "world", world.spaces)
    spaces, problems = {}, []
    for space in RUINS:
        spaces[space], problem = plan_of(space, world, rows, ground)
        if problem:
            problems.append(f"{space}: {problem}")
    return {"schema": "house-kit-outer-1", "spaces": spaces}, problems


def main(argv: list[str] | None = None) -> int:
    ask = argparse.ArgumentParser(description="Builds the outer ruins this file lists")
    ask.add_argument("--world", type=Path, default=ROOT, metavar="CHECKOUT", help="the checkout whose data/world is read; without it this one")
    ask.add_argument("--check", action="store_true", help="compare with the stored file, write nothing")
    given = ask.parse_args(argv)
    doc, problems = build_outer_ruins(given.world)
    for line in problems:
        print(line)
    text = json.dumps(doc, separators=(",", ":"))
    if given.check:
        same = OUT_PATH.exists() and OUT_PATH.read_text(encoding="utf-8") == text
        print(f"{OUT_PATH.name}: {'up to date' if same else 'differs'}")
        return 0 if same and not problems else 1
    if problems:
        return 1
    OUT_PATH.write_text(text, encoding="utf-8")
    print(f"wrote {OUT_PATH.name}: {len(doc['spaces'])} outer ruins, {sum(len(v['placements']) for v in doc['spaces'].values())} pieces")
    return 0


if __name__ == "__main__":
    sys.exit(main())
