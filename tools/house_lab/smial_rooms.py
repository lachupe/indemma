from __future__ import annotations

import itertools
import math
from typing import NamedTuple

SCHEMA = "whole-house-2"
ROOM = "0.0"
YAW = {"north": 180.0, "south": 0.0, "east": 90.0, "west": 270.0}
OUT = {"north": (0.0, -1.0), "south": (0.0, 1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
ALONG = {"north": (-1.0, 0.0), "south": (1.0, 0.0), "east": (0.0, -1.0), "west": (0.0, 1.0)}
SIDES = tuple(YAW)

STAND, FACE, BACK, TALL = 7.36, 7.46, 7.92, 4.15
ROUND = 1.1
RAIL, PANELLING = (0.95, 1.03), 0.05
EYE, GLASS, SPLAY, CELL = 1.75, 0.5, 0.62, 0.72
TURNS, DOOR_TURNS = 16, 32
DOOR_RING = (1.70, 1.95)
REBATE, REBATE_DEEP, ROUND_RING = 1.25, 0.25, 1.5
ROCK = 8.0
LID = 0.7

PLASTER = ("white_plaster", "ecdfc4")
OAK, POST, STONE = ("oak", ""), ("home_timber", ""), ("rubble", "")


class Measure(NamedTuple):
    stand: float = STAND
    face: float = FACE
    back: float = BACK
    tall: float = TALL


CELLED = Measure()


class Round(NamedTuple):
    eye: float = EYE
    glass: float = GLASS
    splay: float = SPLAY
    cell: float = CELL


SMALL, GREAT = Round(), Round(2.05, 0.7, 0.87, 1.0)


class Look(NamedTuple):
    key: str
    portholes: dict[str, tuple[float, ...]]
    posts: dict[str, tuple[float, ...]]
    stone: bool
    view: str = ""
    measure: Measure = CELLED
    roofed: bool = False
    round_door: bool = False
    great: tuple[str, ...] = ()

    def window(self, side: str) -> Round:
        return GREAT if side in self.great else SMALL


ROOMS = {
    "118124": Look("mume:6762355", {"north": (-5.0, -3.0, 3.0, 5.0), "east": (2.3, 4.9), "west": (-4.9, -2.3)},
                   {"north": (-4.0, 4.0), "south": (-3.2, 0.0, 3.2), "east": (-2.8, 0.6, 3.6), "west": (-3.6, -0.6, 2.8)}, False, "archet"),
    "118125": Look("mume:13642783", {}, {side: (-6.0, -2.0, 2.0, 6.0) for side in SIDES}, True),
    "114933": Look("mume:574955", {"east": (2.73,)}, {"north": (-2.2, 2.2), "south": (-2.2, 2.2), "west": (-2.2, 2.2)}, False, "country", Measure(4.5, 4.6, 5.6, 3.1), True, True),
    "2461": Look("mume:6081244", {"south": (2.3, 4.0)}, {"north": (-3.4, 0.0, 3.4), "east": (-3.2, 0.0, 3.2), "west": (-3.2, 0.0, 3.2)}, False, "country", Measure(6.0, 6.1, 7.1, 3.4), True, True),
    "2431": Look("mume:4657997", {"south": (-2.6, 2.6), "east": (-2.0,), "west": (2.0,)}, {"north": (-2.4, 2.4), "east": (-3.6, 0.6, 3.4), "west": (-3.4, -0.6, 3.6)}, False, "country", Measure(5.6, 5.7, 6.7, 3.1), True, True),
    "2444": Look("mume:9558621", {"south": (2.6,)}, {"north": (-2.6, 2.6), "east": (-2.6, 2.6), "west": (-2.6, 2.6)}, False, "country", Measure(5.2, 5.3, 6.3, 3.1), True, True),
    "123205": Look("mume:3814744", {"north": (2.7,)}, {"south": (-2.4, 2.4), "east": (-2.4, 2.4), "west": (-2.4, 2.4)}, False, "country", Measure(4.8, 4.9, 5.9, 3.1), True, True),
    "19452": Look("mume:14378775", {"east": (2.7,)}, {"north": (-2.4, 2.4), "south": (-2.4, 2.4), "west": (-2.4, 2.4)}, False, "country", Measure(4.8, 4.9, 5.9, 3.1), True, True),
    "104066": Look("mume:15223154", {"west": (-2.6,), "east": (0.0,)}, {"north": (-2.6, 2.6), "south": (-2.6, 2.6), "east": (-2.6, 2.6)}, False, "country", Measure(5.2, 5.3, 6.3, 3.4), True, True, ("east",)),
}


def exact(value: float) -> float:
    return round(value, 4) + 0.0


class Wall:
    def __init__(self, side: str, measure: Measure = CELLED) -> None:
        self.side, self.measure, self.rows = side, measure, []

    def row(self, key: str, part: str, shape: str, look: tuple[str, str], origin: tuple[float, float, float], size: tuple[float, float, float], **more) -> None:
        material, colour = look
        made = {"key": f"{self.side}/{key}", "part": part, "shape": shape, "role": "exterior" if part == "smial_wall" else "detail", "layer": "walls",
                "origin": [exact(v) for v in origin], "size": [exact(v) for v in size], "yaw": YAW[self.side], "pitch": 0.0, "material": material, "ground": True}
        self.rows.append(made | ({"colour": colour} if colour else {}) | more)

    def spot(self, along: float, up: float, out: float) -> tuple[float, float, float]:
        (ax, az), (ox, oz) = ALONG[self.side], OUT[self.side]
        return ax * along + ox * out, up, az * along + oz * out

    def box(self, key: str, part: str, look: tuple[str, str], across: tuple[float, float], up: tuple[float, float], out: tuple[float, float]) -> None:
        if across[1] - across[0] < 0.005 or up[1] - up[0] < 0.005:
            return
        middle = [(a + b) / 2 for a, b in (across, up, out)]
        self.row(key, part, "box", look, self.spot(*middle), (across[1] - across[0], up[1] - up[0], out[1] - out[0]))

    def hull(self, key: str, part: str, look: tuple[str, str], inner: list[tuple[float, float]], outer: list[tuple[float, float]], out: tuple[float, float]) -> None:
        count = len(inner)
        points = [[exact(x), exact(y), exact(out[0])] for x, y in inner] + [[exact(x), exact(y), exact(out[1])] for x, y in outer]
        faces = [list(range(count)), list(range(count, 2 * count)), *([k, (k + 1) % count, count + (k + 1) % count, count + k] for k in range(count))]
        low, high = ([pick(p[axis] for p in points) for axis in range(3)] for pick in (min, max))
        self.row(key, part, "hull", look, (0.0, 0.0, 0.0), tuple(b - a for a, b in zip(low, high, strict=True)), points=points, faces=faces)


def arc(centre: tuple[float, float], radius: float, turn: float) -> tuple[float, float]:
    return centre[0] + radius * math.cos(turn), centre[1] + radius * math.sin(turn)


def on_square(centre: tuple[float, float], half: float, turn: float) -> tuple[float, float]:
    x, y = math.cos(turn), math.sin(turn)
    grow = half / max(abs(x), abs(y))
    return centre[0] + x * grow, centre[1] + y * grow


def porthole(wall: Wall, name: str, along: float, view: str, window: Round = SMALL) -> None:
    eye, glass, splay, cell = window
    centre, (stand, face, back, _tall) = (along, eye), wall.measure
    turns = [math.tau * k / TURNS for k in range(TURNS + 1)]
    for k, (one, two) in enumerate(itertools.pairwise(turns)):
        rim = [on_square(centre, cell, one), on_square(centre, cell, two)]
        wall.hull(f"{name}/round-{k}", "smial_wall", PLASTER, [arc(centre, splay, one), *rim, arc(centre, splay, two)], [arc(centre, glass, one), *rim, arc(centre, glass, two)], (face, back))
        ring(wall, f"{name}/frame-{k}", OAK, centre, (one, two), (splay - 0.02, cell), (stand, face))
        ring(wall, f"{name}/sash-{k}", POST, centre, (one, two), (glass - 0.07, glass + 0.03), (back - 0.18, back - 0.12))
    wall.box(f"{name}/bar-up", "smial_sash", POST, (along - 0.025, along + 0.025), (eye - glass + 0.05, eye + glass - 0.05), (back - 0.19, back - 0.13))
    wall.box(f"{name}/bar-across", "smial_sash", POST, (along - glass + 0.05, along + glass - 0.05), (eye - 0.025, eye + 0.025), (back - 0.185, back - 0.135))
    wall.row(f"{name}/glass", "blind_glass", "box", ("glass", ""), wall.spot(along, eye, back - 0.06), (2 * glass, 2 * glass, 0.08), view=view)


def ring(wall: Wall, key: str, look: tuple[str, str], centre: tuple[float, float], turn: tuple[float, float], reach: tuple[float, float], out: tuple[float, float]) -> None:
    line = [arc(centre, reach[0], turn[0]), arc(centre, reach[1], turn[0]), arc(centre, reach[1], turn[1]), arc(centre, reach[0], turn[1])]
    wall.hull(key, "smial_frame", look, line, line, out)


def wedge(wall: Wall, hand: float, name: str, ground: list[tuple[float, float]], up: tuple[float, float] | None = None, part: str = "smial_wall", look: tuple[str, str] = PLASTER) -> None:
    count = len(ground)
    points = [[exact(x), exact(y), exact(out)] for y in up or (0.0, wall.measure.tall) for x, out in ground]
    faces = [list(range(count)), list(range(count, 2 * count)), *([k, (k + 1) % count, count + (k + 1) % count, count + k] for k in range(count))]
    size = tuple(max(p[axis] for p in points) - min(p[axis] for p in points) for axis in range(3))
    wall.row(f"corner-{'r' if hand > 0 else 'l'}/{name}", part, "hull", look, (0.0, 0.0, 0.0), size, points=points, faces=faces)


def corner(wall: Wall, hand: float) -> None:
    _stand, face, back, _tall = wall.measure
    centre, behind = (hand * (face - ROUND), face - ROUND), (hand * back, back)
    turns = [math.pi / 2 - k * math.pi / 16 for k in range(5)]
    wedge(wall, hand, "back", [(centre[0], face), (centre[0], back), behind])
    for k, (one, two) in enumerate(itertools.pairwise(turns)):
        line = [(centre[0] + hand * ROUND * math.cos(t), centre[1] + ROUND * math.sin(t)) for t in (one, two)]
        wedge(wall, hand, str(k), [*line, behind])
        for name, (low, high), proud in (("panel", (0.0, RAIL[0]), PANELLING), ("rail", RAIL, 0.08)):
            inner = [(centre[0] + hand * (ROUND - proud) * math.cos(t), centre[1] + (ROUND - proud) * math.sin(t)) for t in (one, two)]
            wedge(wall, hand, f"{name}-{k}", [*inner, *reversed(line)], (low, high), "smial_panel", OAK if name == "panel" else POST)


def gaps(low: float, high: float, taken: list[tuple[float, float]]) -> list[tuple[float, float]]:
    found, at = [], low
    for one, two in sorted(taken):
        found.append((at, one))
        at = two
    return [pair for pair in [*found, (at, high)] if pair[1] - pair[0] > 0.005]


def doorway(wall: Wall, along: float, wide: float, tall: float) -> None:
    half, centre = wide / 2, (along, tall / 2)
    radius = math.hypot(half, tall / 2) + 0.02
    reach = (radius, radius + DOOR_RING[1] - DOOR_RING[0])
    foot = -math.asin(tall / 2 / reach[0])
    turns = [foot + (math.pi - 2 * foot) * k / 28 for k in range(29)]
    for k, (one, two) in enumerate(itertools.pairwise(turns)):
        line = [arc(centre, reach[0], one), arc(centre, reach[1], one), arc(centre, reach[1], two), arc(centre, reach[0], two)]
        line = [(x, max(y, 0.0)) for x, y in line]
        wall.hull(f"door/ring-{k}", "smial_frame", POST, line, line, wall.measure[:2])
    side = math.atan2(tall / 2, half)
    for name, start, end in (("right", -side, side), ("top", side, math.pi - side), ("left", math.pi - side, math.pi + side)):
        bow = [arc(centre, radius, start + (end - start) * k / 10) for k in range(11)]
        wall.hull(f"door/board-{name}", "smial_panel", OAK, [(x, max(y, 0.0)) for x, y in bow], [(x, max(y, 0.0)) for x, y in bow], (wall.measure.stand + 0.03, wall.measure.face))


def round_doorway(wall: Wall, way: tuple[float, float, float]) -> None:
    """A round hole through the wall for a round leaf: the leaf shuts against a rebate, wide enough before it for the leaf to turn out of."""
    (along, wide, tall), (stand, face, back, _tall) = way, wall.measure
    if abs(wide - tall) > 0.01:
        raise ValueError(f"a round door needs an opening as high as it is wide, not {wide} x {tall}")
    centre, turns = (along, tall / 2), [math.tau * k / DOOR_TURNS for k in range(DOOR_TURNS + 1)]
    for k, (one, two) in enumerate(itertools.pairwise(turns)):
        low = math.sin((one + two) / 2) < 0.0
        for name, part, look, radius, out in (("ring", "smial_frame", POST, REBATE, (stand, face)), ("rebate", "smial_wall", OAK if low else PLASTER, REBATE, (face, face + REBATE_DEEP)),
                                              ("round", "smial_wall", OAK, wide / 2, (face + REBATE_DEEP, back))):
            edge = arc if name == "ring" else on_square
            line = [arc(centre, radius, one), edge(centre, ROUND_RING, one), edge(centre, ROUND_RING, two), arc(centre, radius, two)]
            line = [(x, max(y, 0.0)) for x, y in line]
            line = [spot for spot, last in zip(line, [line[-1], *line], strict=False) if math.dist(spot, last) > 0.005]
            if max(y for _, y in line) > 0.005:
                wall.hull(f"door/{name}-{k}", part, look, line, line, out)
        if low:
            bow, side = [arc(centre, ROUND_RING, turn) for turn in (one, two)], along + math.copysign(ROUND_RING, math.cos((one + two) / 2))
            line = [*bow, *((side, y) for _, y in reversed(bow))]
            line = [(x, min(max(y, 0.0), RAIL[0])) for x, y in line]
            line = [spot for spot, last in zip(line, [line[-1], *line], strict=False) if math.dist(spot, last) > 0.005]
            if len(line) > 2 and max(y for _, y in line) > 0.005:
                wall.hull(f"door/panel-{k}", "smial_panel", OAK, line, line, (face - PANELLING, face))


def side_rows(look: Look, side: str, way: tuple[float, float, float] | None) -> list[dict]:
    wall, (stand, face, back, tall) = Wall(side, look.measure), look.measure
    end = face - ROUND if not look.stone else back if side in ("north", "south") else face
    ends = (-end, end)
    fill = STONE if look.stone else PLASTER
    cut = ROUND_RING if look.round_door else way[1] / 2 if way else 0.0
    hole = [(way[0] - cut, way[0] + cut)] if way else []
    window = look.window(side)
    cells = [(at - window.cell, at + window.cell) for at in look.portholes.get(side, ())]
    low, high = window.eye - window.cell, window.eye + window.cell
    top = 0.0 if not way else way[2] / 2 + ROUND_RING if look.round_door else way[2]
    if cells or way:
        upper = max(high if cells else 0.0, top)
        for k, span in enumerate(gaps(*ends, hole)):
            wall.box(f"foot-{k}", "smial_wall", fill, span, (0.0, low if cells else upper), (face, back))
        if cells:
            for k, span in enumerate(gaps(*ends, [*hole, *cells])):
                wall.box(f"between-{k}", "smial_wall", fill, span, (low, high), (face, back))
            for k, span in enumerate(gaps(*ends, hole)):
                wall.box(f"over-{k}", "smial_wall", fill, span, (high, upper), (face, back))
        wall.box("head", "smial_wall", fill, ends, (upper, tall), (face, back))
    else:
        wall.box("whole", "smial_wall", fill, ends, (0.0, tall), (face, back))
    for k, at in enumerate(look.portholes.get(side, ())):
        porthole(wall, f"porthole-{k}", at, look.view, window)
    for k, at in enumerate(look.posts.get(side, ())):
        wall.box(f"post-{k}", "smial_post", POST, (at - 0.1, at + 0.1), (0.0, tall - 0.28), (stand, face))
    wall.box("plate", "smial_post", POST, ends if not look.stone else (-stand, stand), (tall - 0.28, tall - 0.08), (stand, face))
    if look.stone:
        return wall.rows
    for hand in (-1.0, 1.0):
        corner(wall, hand)
    ring_half = ROUND_RING if look.round_door else DOOR_RING[1]
    ringed = [(way[0] - ring_half, way[0] + ring_half)] if way else []
    posts = [(at - 0.1, at + 0.1) for at in look.posts.get(side, ())]
    for k, span in enumerate(gaps(*ends, [*ringed, *posts])):
        wall.box(f"panel-{k}", "smial_panel", OAK, span, (0.0, RAIL[0]), (face - PANELLING, face))
        wall.box(f"rail-{k}", "smial_panel", POST, span, RAIL, (stand + 0.02, face))
    if way and look.round_door:
        round_doorway(wall, way)
    elif way:
        doorway(wall, *way)
    return wall.rows


def lid(measure: Measure) -> list[dict]:
    """The turf over a home that stands on the land: one low slab with sloped sides, lifted away with the roof layer."""
    half, low = measure.back + 0.1, -LID / 2
    points = [[exact(x), exact(y), exact(z)] for reach, y in ((half, low), (half - 1.2, -low)) for x, z in ((-reach, -reach), (reach, -reach), (reach, reach), (-reach, reach))]
    faces = [[0, 1, 2, 3], [7, 6, 5, 4], *([k + 4, (k + 1) % 4 + 4, (k + 1) % 4, k] for k in range(4))]
    return [{"key": "roof/turf", "part": "smial_turf", "shape": "hull", "role": "cutaway", "layer": "roof", "origin": [0.0, exact(measure.tall + LID / 2), 0.0], "size": [exact(2 * half), LID, exact(2 * half)],
             "yaw": 0.0, "pitch": 0.0, "material": "turf", "points": points, "faces": faces}]


def plan(room: str, ways: dict[str, tuple[float, float, float, tuple[float, ...]]]) -> dict:
    look, ground, frames = ROOMS[room], [], {}
    for side in SIDES:
        way = ways.get(side)
        rows = side_rows(look, side, way[:3] if way else None)
        frames[side] = {"way": list(way[3]) if way else [], "out": 0.0, "rows": list(range(len(ground), len(ground) + len(rows)))}
        ground += rows
    material, colour = STONE if look.stone else PLASTER
    return {"schema": SCHEMA, "key": f"whole-{room}", "family": "smial", "whole": True, **({"small": True} if look.roofed else {"under": True}), "old": False, "round": 0.0 if look.stone else ROUND, "rooms": [ROOM],
            "size": [1.0, 1.0], "offsets": [[0, 0]], "wall_top": look.measure.tall, "body": [look.measure.back] * 4, "inside": [look.measure.stand] * 4,
            "finish": {"lining": "stone" if look.stone else "plaster", "inside_colour": colour or "b0aca2", "material": material, "colour": colour or "b0aca2", "framing": []},
            "placements": lid(look.measure) if look.roofed else [], "frames": {ROOM: frames}, "miniature_ground": ground}
