from __future__ import annotations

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
RAIL, PANEL = (0.95, 1.03), 7.41
EYE, GLASS, SPLAY, CELL = 1.75, 0.5, 0.62, 0.72
TURNS = 16
DOOR_RING = (1.70, 1.95)
ROCK = 8.0

PLASTER = ("white_plaster", "ecdfc4")
OAK, POST, STONE = ("oak", ""), ("home_timber", ""), ("rubble", "")


class Look(NamedTuple):
    key: str
    portholes: dict[str, tuple[float, ...]]
    posts: dict[str, tuple[float, ...]]
    stone: bool


ROOMS = {
    "118124": Look("mume:6762355", {"north": (-5.0, -3.0, 3.0, 5.0), "east": (2.3, 4.9), "west": (-4.9, -2.3)},
                   {"north": (-4.0, 4.0), "south": (-3.2, 0.0, 3.2), "east": (-2.8, 0.6, 3.6), "west": (-3.6, -0.6, 2.8)}, False),
    "118125": Look("mume:13642783", {}, {side: (-6.0, -2.0, 2.0, 6.0) for side in SIDES}, True),
}


def exact(value: float) -> float:
    return round(value, 4) + 0.0


class Wall:
    def __init__(self, side: str) -> None:
        self.side, self.rows = side, []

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
        """A convex piece between its line on the room's face and its line behind, both the same way round."""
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


def porthole(wall: Wall, name: str, along: float) -> None:
    centre = (along, EYE)
    turns = [math.tau * k / TURNS for k in range(TURNS + 1)]
    for k, (one, two) in enumerate(zip(turns, turns[1:], strict=False)):
        rim = [on_square(centre, CELL, one), on_square(centre, CELL, two)]
        wall.hull(f"{name}/round-{k}", "smial_wall", PLASTER, [arc(centre, SPLAY, one), *rim, arc(centre, SPLAY, two)], [arc(centre, GLASS, one), *rim, arc(centre, GLASS, two)], (FACE, BACK))
        ring(wall, f"{name}/frame-{k}", OAK, centre, (one, two), (SPLAY - 0.02, CELL), (STAND, FACE))
        ring(wall, f"{name}/sash-{k}", POST, centre, (one, two), (GLASS - 0.07, GLASS + 0.03), (7.74, 7.80))
    wall.box(f"{name}/bar-up", "smial_sash", POST, (along - 0.025, along + 0.025), (EYE - GLASS + 0.05, EYE + GLASS - 0.05), (7.73, 7.79))
    wall.box(f"{name}/bar-across", "smial_sash", POST, (along - GLASS + 0.05, along + GLASS - 0.05), (EYE - 0.025, EYE + 0.025), (7.735, 7.785))
    wall.row(f"{name}/glass", "blind_glass", "box", ("glass", ""), wall.spot(along, EYE, 7.86), (2 * GLASS, 2 * GLASS, 0.08), looks_out=True)


def ring(wall: Wall, key: str, look: tuple[str, str], centre: tuple[float, float], turn: tuple[float, float], reach: tuple[float, float], out: tuple[float, float]) -> None:
    line = [arc(centre, reach[0], turn[0]), arc(centre, reach[1], turn[0]), arc(centre, reach[1], turn[1]), arc(centre, reach[0], turn[1])]
    wall.hull(key, "smial_frame", look, line, line, out)


def wedge(wall: Wall, hand: float, name: str, ground: list[tuple[float, float]], up: tuple[float, float] = (0.0, TALL), part: str = "smial_wall", look: tuple[str, str] = PLASTER) -> None:
    """An upright piece over a convex outline of (along, out)."""
    count = len(ground)
    points = [[exact(x), exact(y), exact(out)] for y in up for x, out in ground]
    faces = [list(range(count)), list(range(count, 2 * count)), *([k, (k + 1) % count, count + (k + 1) % count, count + k] for k in range(count))]
    size = tuple(max(p[axis] for p in points) - min(p[axis] for p in points) for axis in range(3))
    wall.row(f"corner-{'r' if hand > 0 else 'l'}/{name}", part, "hull", look, (0.0, 0.0, 0.0), size, points=points, faces=faces)


def corner(wall: Wall, hand: float) -> None:
    """The half of a rounded corner that hangs on this wall."""
    centre, behind = (hand * (FACE - ROUND), FACE - ROUND), (hand * BACK, BACK)
    turns = [math.pi / 2 - k * math.pi / 16 for k in range(5)]
    wedge(wall, hand, "back", [(centre[0], FACE), (centre[0], BACK), behind])
    for k, (one, two) in enumerate(zip(turns, turns[1:], strict=False)):
        line = [(centre[0] + hand * ROUND * math.cos(t), centre[1] + ROUND * math.sin(t)) for t in (one, two)]
        wedge(wall, hand, str(k), [*line, behind])
        for name, (low, high), proud in (("panel", (0.0, RAIL[0]), FACE - PANEL), ("rail", RAIL, 0.08)):
            inner = [(centre[0] + hand * (ROUND - proud) * math.cos(t), centre[1] + (ROUND - proud) * math.sin(t)) for t in (one, two)]
            wedge(wall, hand, f"{name}-{k}", [*inner, *reversed(line)], (low, high), "smial_panel", OAK if name == "panel" else POST)


def gaps(low: float, high: float, taken: list[tuple[float, float]]) -> list[tuple[float, float]]:
    found, at = [], low
    for one, two in sorted(taken):
        found.append((at, one))
        at = two
    return [pair for pair in [*found, (at, high)] if pair[1] - pair[0] > 0.005]


def doorway(wall: Wall, along: float, wide: float, tall: float) -> None:
    """A round of oak about a square doorway: the hole of the way stays whole, the wood round it makes the circle."""
    half, centre = wide / 2, (along, tall / 2)
    radius = math.hypot(half, tall / 2) + 0.02
    reach = (radius, radius + DOOR_RING[1] - DOOR_RING[0])
    foot = -math.asin(tall / 2 / reach[0])
    turns = [foot + (math.pi - 2 * foot) * k / 28 for k in range(29)]
    for k, (one, two) in enumerate(zip(turns, turns[1:], strict=False)):
        line = [arc(centre, reach[0], one), arc(centre, reach[1], one), arc(centre, reach[1], two), arc(centre, reach[0], two)]
        line = [(x, max(y, 0.0)) for x, y in line]
        wall.hull(f"door/ring-{k}", "smial_frame", POST, line, line, (STAND, FACE))
    side = math.atan2(tall / 2, half)
    for name, start, end in (("right", -side, side), ("top", side, math.pi - side), ("left", math.pi - side, math.pi + side)):
        bow = [arc(centre, radius, start + (end - start) * k / 10) for k in range(11)]
        wall.hull(f"door/board-{name}", "smial_panel", OAK, [(x, max(y, 0.0)) for x, y in bow], [(x, max(y, 0.0)) for x, y in bow], (STAND + 0.03, FACE))


def side_rows(look: Look, side: str, way: tuple[float, float, float] | None) -> list[dict]:
    wall = Wall(side)
    end = FACE - ROUND if not look.stone else BACK if side in ("north", "south") else FACE
    ends = (-end, end)
    face, fill = (FACE, STONE) if look.stone else (FACE, PLASTER)
    hole = [(way[0] - way[1] / 2, way[0] + way[1] / 2)] if way else []
    cells = [(at - CELL, at + CELL) for at in look.portholes.get(side, ())]
    low, high = EYE - CELL, EYE + CELL
    top = way[2] if way else 0.0
    if cells or way:
        upper = max(high if cells else 0.0, top)
        for k, span in enumerate(gaps(*ends, hole)):
            wall.box(f"foot-{k}", "smial_wall", fill, span, (0.0, low if cells else upper), (face, BACK))
        if cells:
            for k, span in enumerate(gaps(*ends, [*hole, *cells])):
                wall.box(f"between-{k}", "smial_wall", fill, span, (low, high), (face, BACK))
            for k, span in enumerate(gaps(*ends, hole)):
                wall.box(f"over-{k}", "smial_wall", fill, span, (high, upper), (face, BACK))
        wall.box("head", "smial_wall", fill, ends, (upper, TALL), (face, BACK))
    else:
        wall.box("whole", "smial_wall", fill, ends, (0.0, TALL), (face, BACK))
    for k, at in enumerate(look.portholes.get(side, ())):
        porthole(wall, f"porthole-{k}", at)
    for k, at in enumerate(look.posts.get(side, ())):
        wall.box(f"post-{k}", "smial_post", POST, (at - 0.1, at + 0.1), (0.0, TALL - 0.28), (STAND, FACE))
    wall.box("plate", "smial_post", POST, ends if not look.stone else (-STAND, STAND), (TALL - 0.28, TALL - 0.08), (STAND, FACE))
    if look.stone:
        return wall.rows
    for hand in (-1.0, 1.0):
        corner(wall, hand)
    ringed = [(way[0] - DOOR_RING[1], way[0] + DOOR_RING[1])] if way else []
    posts = [(at - 0.1, at + 0.1) for at in look.posts.get(side, ())]
    for k, span in enumerate(gaps(*ends, [*ringed, *posts])):
        wall.box(f"panel-{k}", "smial_panel", OAK, span, (0.0, RAIL[0]), (PANEL, FACE))
        wall.box(f"rail-{k}", "smial_panel", POST, span, RAIL, (STAND + 0.02, FACE))
    if way:
        doorway(wall, *way)
    return wall.rows


def plan(room: str, ways: dict[str, tuple[float, float, float, tuple[float, ...]]]) -> dict:
    look, ground, frames = ROOMS[room], [], {}
    for side in SIDES:
        way = ways.get(side)
        rows = side_rows(look, side, way[:3] if way else None)
        frames[side] = {"way": list(way[3]) if way else [], "out": 0.0, "rows": list(range(len(ground), len(ground) + len(rows)))}
        ground += rows
    material, colour = STONE if look.stone else PLASTER
    return {"schema": SCHEMA, "key": f"whole-{room}", "family": "smial", "whole": True, "under": True, "old": False, "round": 0.0 if look.stone else ROUND, "rooms": [ROOM],
            "size": [1.0, 1.0], "offsets": [[0, 0]], "wall_top": TALL, "body": [BACK] * 4, "inside": [STAND] * 4,
            "finish": {"lining": "stone" if look.stone else "plaster", "inside_colour": colour or "b0aca2", "material": material, "colour": colour or "b0aca2", "framing": []},
            "placements": [], "frames": {ROOM: frames}, "miniature_ground": ground}
