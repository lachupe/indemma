from __future__ import annotations

import json
import math
from collections.abc import Callable, Iterator
from dataclasses import dataclass, field, replace
from pathlib import Path

import numpy as np

from bake.inputs import open_air
from bake.shared import world_io
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from bake.side_pieces import side_pieces_file
from bake.side_pieces.home_clear import EAVE, VERGE
from tools import see_through
from tools.house_lab import homes, parts

OUTWARD = {"north": (0.0, 1.0), "south": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
FALL = homes.FOOT_DEEP - 0.2
RISE = homes.FOOT
DOORSTEP = 0.2
PATH_WIDE = 2.2
FAR = 16.0
PORCH = (1.5, 1.7)
LEAN = 1 / 3
SMALL = frozenset(("tuft", "reed", "snow", "ice", "cobble"))
SOFT = frozenset(("thicket", "tree", "limb", "crown"))


def body_of(look: homes.Look) -> tuple[float, float]:
    return (look.length, look.depth) if look.front == "long" else (look.depth, look.length)


def row_of(at: tuple[float, float], size: tuple[float, float], land: float) -> list:
    level = math.floor(land / LEVEL_HEIGHT)
    return [at[0] - size[0] / 2, at[1] - size[1] / 2, *size, level, land - level * LEVEL_HEIGHT, 1.0, "kkkk", "roofed"]


@dataclass(frozen=True)
class World:
    ground: Callable[[float, float], float]
    route: Callable[[float, float], float]
    pieces: list[tuple[str, float, float, float]] = field(default_factory=list)
    homes: dict[str, list] = field(default_factory=dict)


@dataclass(frozen=True)
class Site:
    space: str
    door: tuple[float, float]
    side: str
    land: float
    ways: tuple[tuple[str, float, float, float, float], ...] = ()

    def spot(self, along: float, out: float) -> tuple[float, float]:
        east, north = OUTWARD[self.side]
        return self.door[0] - north * along + east * out, self.door[1] + east * along + north * out

    def local(self, x: float, y: float) -> tuple[float, float]:
        east, north = OUTWARD[self.side]
        dx, dy = x - self.door[0], y - self.door[1]
        return -north * dx + east * dy, east * dx + north * dy

    def row(self, look: homes.Look) -> list:
        wide, deep = body_of(look)
        middle = self.spot(-look.shift, -deep / 2)
        across = (deep, wide) if self.side in ("east", "west") else (wide, deep)
        return row_of(tuple(at / CELL_UNITS for at in middle), tuple(at / CELL_UNITS for at in across), self.land)


def grid(low: float, high: float, step: float = 0.5) -> np.ndarray:
    return np.linspace(low, high, max(2, math.ceil((high - low) / step) + 1))


def open_sides(site: Site, look: homes.Look, world: World) -> tuple[str, ...]:
    row = site.row(look)
    rows, facing = world.homes | {site.space: row}, open_air.SIDES.index(site.side)
    land = open_air.grounds({site.space: row}, lambda east, north: (False, world.ground(east * CELL_UNITS, north * CELL_UNITS)))
    up, found = open_air.floor_of(row) + homes.WINDOW_AT, []
    for word, turn in (("back", 2), ("left", 1), ("right", 3)):
        side = open_air.SIDES[(facing + turn) % 4]
        stands = [*open_air.before(rows, site.space, side), *land.get((site.space, side), ())]
        if not open_air.shut_spans(stands, *(at * CELL_UNITS for at in open_air.along(row, row, side)), up):
            found.append(word)
    return tuple(sorted(found))


def off_segment(point: tuple[float, float], start: tuple[float, float], end: tuple[float, float]) -> float:
    run = (end[0] - start[0], end[1] - start[1])
    part = max(0.0, min(1.0, sum((p - a) * r for p, a, r in zip(point, start, run, strict=True)) / sum(r * r for r in run)))
    return math.dist(point, (start[0] + run[0] * part, start[1] + run[1] * part))


def off_turn(point: tuple[float, float], door: tuple[float, float], way: tuple[str, float, float, float, float]) -> float:
    corners = (door, way[1:3], way[3:5])
    sides = [(corners[i], corners[(i + 1) % 3]) for i in range(3)]
    turns = [(b[0] - a[0]) * (point[1] - a[1]) - (b[1] - a[1]) * (point[0] - a[0]) for a, b in sides]
    if len({turn > 0.0 for turn in turns}) == 1 and all(turns):
        return 0.0
    return min(off_segment(point, a, b) for a, b in sides)


def doorways(site: Site, look: homes.Look) -> tuple[tuple[str, float], ...]:
    return tuple((word, homes.doorway_at(look, word, *site.local(x, y))) for word, _, _, x, y in site.ways)


def doorway_problem(site: Site, look: homes.Look, world: World) -> str:
    for way, (word, at) in zip(site.ways, doorways(site, look), strict=True):
        spot = site.spot(*homes.doorway_spot(look, word, at))
        if off_segment(spot, way[1:3], way[3:5]) > PATH_WIDE:
            return f"the {word} way passes the house by"
        if world.ground(*spot) - site.land > DOORSTEP:
            return f"the land stands over the {word} doorway"
    return ""


def problem(site: Site, look: homes.Look, world: World, *, roof: tuple[float, float, float] | None = None) -> str:
    wide, deep = body_of(look)
    low, high = -look.shift - wide / 2, -look.shift + wide / 2
    over = (EAVE, VERGE) if look.front == "long" else (VERGE, EAVE)
    front, rear, verge = roof or (over[0], over[0], over[1])
    for along in grid(low, high):
        for out in grid(-deep, 0.0):
            step = world.ground(*site.spot(along, out)) - site.land
            if step < -FALL:
                return f"the land falls {-step:.1f} under the foot"
            if step > (DOORSTEP if out > -0.5 and abs(along) < 1.0 else RISE):
                return f"the land stands {step:.1f} over the floor"
    for along in grid(low - verge, high + verge):
        for out in grid(-deep - rear, front):
            spot = site.spot(along, out)
            if abs(along) > PATH_WIDE and world.route(*spot) < 0.0 and all(off_turn(spot, site.door, way) > PATH_WIDE for way in site.ways):
                return "the roof stands over a road"
    for mesh, x, y, half in world.pieces:
        along, out = site.local(x, y)
        reach = half * LEAN if mesh in SOFT else half
        ahead, behind, edge = (0.0, 0.0, 0.0) if mesh in SOFT else (front, rear, verge)
        if mesh not in SMALL and low - edge - reach < along < high + edge + reach and -deep - behind - reach < out < ahead + reach:
            return f"{mesh} stands in it"
    mine = site.row(look)
    for other, row in world.homes.items():
        if all(min(mine[i] + mine[i + 2], row[i] + row[i + 2]) - max(mine[i], row[i]) > 0.0 for i in (0, 1)):
            return f"{other} stands in it"
    return doorway_problem(site, look, world)


def porch_problem(site: Site, world: World) -> str:
    half, reach = PORCH
    for out in grid(0.0, reach):
        if world.ground(*site.spot(0.0, out)) - site.land > DOORSTEP:
            return "the land stands over the porch"
        if any(all(world.route(*site.spot(hand * along, out)) < 0.0 for along in (half, 2 * half)) for hand in (-1, 1)):
            return "a road runs through the porch"
    for mesh, x, y, wide in world.pieces:
        along, out = site.local(x, y)
        if mesh not in SMALL and abs(along) < half + wide and -wide < out < reach + wide:
            return f"{mesh} stands in the porch"
    return ""


def looks(kind: str, seed: str, text: str, sides: tuple[str, ...] = ("back", "left", "right"), facing: str = "south") -> Iterator[homes.Look]:
    first, spec = homes.look_of(kind, seed, text, sides, facing), homes.spec_of(kind, text)
    yield first
    for length in sorted(spec["length"], reverse=True):
        for shift in (*spec["shift"], *spec.get("site_shift", ())):
            yield replace(first, length=length, shift=shift)


def chosen(site: Site, kind: str, text: str, world: World, *, depth: float | None = None, body: tuple[float, float] | None = None,
           drip: float | None = None, verge: float | None = None) -> homes.Look:
    if body:
        look = replace(homes.look_of(kind, site.space, text, facing=site.side), length=body[0], depth=body[1], shift=0.0, front="long")
        eave = float(parts.COVERINGS["shingle"].eave_default)
        roof = (drip if drip is not None else eave, eave, verge if verge is not None else float(parts.COUNTRY_HOUSE.roof.verge))
        if issue := problem(site, look, world, roof=roof):
            raise ValueError(f"{site.space}: {kind} cannot stand on its measured footprint: {issue}")
        return replace(look, open_sides=open_sides(site, look, world))
    why = []
    for at, plain in enumerate(looks(kind, site.space, text, facing=site.side)):
        if depth is not None:
            plain = replace(plain, depth=depth)
        found = problem(site, plain, world)
        if found:
            why.append(found)
            continue
        look = next(look for i, look in enumerate(looks(kind, site.space, text, open_sides(site, plain, world), facing=site.side)) if i == at)
        look = replace(look, depth=plain.depth)
        return replace(look, porch=False) if look.porch and porch_problem(site, world) else look
    raise ValueError(f"{site.space}: no {kind} fits its site: {', '.join(sorted(set(why)))}")


def read(folder: Path, spaces: dict[str, dict]) -> World:
    see_through.W.update(see_through.load_world(str(folder)))
    paint = json.loads((folder / "world.json").read_text(encoding="utf-8"))["surface"]["paint"]
    ways, (west, _, _, north) = paint["ways"], paint["cells"]
    routes = world_io.read_raster(str(folder), ways, depth=4)
    head, rows = side_pieces_file.read(str(folder / "side_pieces.bin"))
    at = side_pieces_file.placed(head, rows)

    def ground(x: float, y: float) -> float:
        return float(see_through.land_height(np.array([x]), np.array([-y]))[0])

    def beside(line: int, column: int) -> float:
        if not (0 <= line < routes.shape[0] and 0 <= column < routes.shape[1]):
            return FAR
        east, south, wide, near = (int(v) for v in routes[line, column])
        return math.hypot(east - 128, south - 128) / 16 - wide / 32 if near else FAR

    def route(x: float, y: float) -> float:
        down, over = (north + 0.5 - y / CELL_UNITS) * ways["per_cell"] - 0.5, (x / CELL_UNITS - west + 0.5) * ways["per_cell"] - 0.5
        line, column = math.floor(down), math.floor(over)
        below, aside = down - line, over - column
        return sum(beside(line + i, column + j) * (below if i else 1 - below) * (aside if j else 1 - aside) for i in (0, 1) for j in (0, 1))

    land = np.flatnonzero(at["frame"] == 0)
    pieces = [(head["meshes"][rows["mesh"][i]], float(at["x"][i]), float(at["y"][i]), rows["w"][i] / 200.0) for i in land]
    standing = {key: row_of(held["front_fit"]["at"], held["front_fit"]["size"], held["land"]) for key, held in spaces.items()
                if held.get("front_fit") and held.get("display") == "portal"}
    return World(ground, route, pieces, standing)
