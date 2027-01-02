"""A home under its share of a village roof of the elves: the roof rows that stand over it, its leaf-pair doorway with an arched head, and tied drapes at its windows."""
from __future__ import annotations

import functools
import itertools
import json
import math
from pathlib import Path

from tools.house_lab import checks, hull, roof_flashing
from tools.house_lab.open_roof import moulded
from tools.house_lab.whole_openings import SIDES, WALL, box, on_side
from tools.house_lab.whole_record import NoPlan

ROOFS = Path(__file__).resolve().parents[2] / "data" / "house_kit" / "elven_roofs.json"
KEPT = "elven_roof"
FORKED, LEAFED = "forked", "leafed"
PATINA = ("patina_wood", "56664f")
BROWN = ("carved_wood", "a5794c")
TRIM = {FORKED: PATINA, LEAFED: BROWN}
STACK, STACK_OVER, CAP, CAP_LAP, POT = 0.8, 1.3, 0.16, 0.12, 0.5
SEAT = 0.03

ARCH = (1.0, 0.978, 0.95, 0.919, 0.881, 0.831, 0.767, 0.658)
HEAD_THICK, HEAD_LAP = 0.1, 0.04
FRAME, PROUD = 0.33, 0.08

POST_ASIDE, POST_OUT, POST_THICK, POST_FOOT = 1.5, 0.66, 0.14, 0.3
FORK_UP, FORK_WIDE, FORK_THICK, BEAM = 2.95, 0.5, 0.1, 0.12
UNDER_EAVE = 4.25

DRAPE_RAIL, DRAPE_FOOT, DRAPE_OVER = 0.28, 0.45, 0.3
TIE_UP, TIE_HIGH = 1.45, 0.1
FOLDS, FOLD_LAP = 6, 1.5
DRAPE_OUT = 0.16


@functools.cache
def roofs() -> dict:
    return json.loads(ROOFS.read_text(encoding="utf-8"))["roofs"]


def share(room: str) -> list[dict]:
    """The rows of the village roof over this room, under the keys a whole house gives its roof."""
    if room not in roofs():
        raise NoPlan(f"{room}: roof_kept is {KEPT!r}: no village roof of the elves stands over this room")
    return [{**row, "key": f"roof/{row['key']}"} for row in roofs()[room]["placements"]]


def covered(room: str, body, tall: float, axis: str, wall: dict, made: list[dict], hearth: str) -> list[dict]:
    """Its share of the village roof in place of its own, the gables on its walls and in their covering, and only the head of its chimney over the slope."""
    rows = share(room)
    slopes = [dict(row, local={"origin": row["origin"]}) for row in rows if row["part"] == "roof_plane"]
    for side in ("west", "east") if axis == "z" else ("north", "south"):
        spot = on_side(side, 0.0, 0.0, body.line(side))
        under = min(cut[0] for row in slopes if (cut := checks.hull_section(row, spot[0], spot[2])))
        if not 0.0 <= under - tall <= SEAT:
            raise NoPlan(f"{room}: tall is {tall:g}: the village roof passes the {side} wall at {under:.2f} m")
    return [standing(row, tall, wall) if row["part"] == "gable" else row for row in rows] + chimney(made, rows, hearth)


def standing(row: dict, tall: float, wall: dict) -> dict:
    points = [[a + b for a, b in zip(point, row["origin"], strict=True)] for point in row["points"]]
    return moulded({**row, **wall}, *hull.cut(points, row["faces"], [(0.0, -1.0, 0.0, SEAT - tall)]))


def chimney(made: list[dict], roof: list[dict], hearth: str) -> list[dict]:
    """A slim stack where the chimney of the house would come through the village roof. It keeps that chimney's face towards the room, for the pipe of a stove rises close behind it."""
    held = {row["part"]: row for row in made if row["part"].startswith("chimney")}
    if not held:
        return []
    stack = held["chimney"]
    along, sign, _ = SIDES[hearth]
    at, inward = (0 if along == "x" else 2), sign * (stack["size"][0] - STACK) / 2
    x, _, z = (round(v - inward, 4) if i == at else v for i, v in enumerate(stack["origin"]))
    through = next(c + px * x + pz * z for poly, (c, px, pz) in (roof_flashing.slope_of(row) for row in roof if row["part"] == "roof_plane") if hull.contains(poly, x, z))
    foot, top = through - STACK, through + STACK_OVER
    stack = {**stack, "origin": [x, round((foot + top) / 2, 4), z], "size": [STACK, round(top - foot, 4), STACK]}
    wide = STACK + 2 * CAP_LAP
    return [stack, {**held["chimney_foot"], "origin": [x, round(through, 4), z]}, {**held["chimney_cap"], "origin": [x, round(top + CAP / 2, 4), z], "size": [wide, CAP, wide]},
            {**held["chimney_pot"], "origin": [x, round(top + CAP + POT / 2, 4), z], "size": [0.36, POT, 0.36]}, *roof_flashing.flashed(stack, roof)]


def shape(side: str, key: str, part: str, made: tuple, finish: tuple[str, str], role: str = "detail") -> dict:
    row = box(side, key, part, 0.0, 0.0, 0.0, (0.0, 0.0, 0.0), *finish, role=role)
    return {**moulded(row, *made), "shape": "hull", "yaw": 0.0}


def slab(side: str, poly: list[tuple[float, float]], near: float, far: float) -> tuple:
    """A flat outline on a wall, given along and up, with its thickness."""
    return hull.bridge([on_side(side, along, up, far) for along, up in poly], [on_side(side, along, up, near) for along, up in poly])


def leaf(side: str, key: str, at: tuple[float, float], lean: float, long: float, face: float, finish: tuple[str, str]) -> dict:
    """One carved leaf from its stem upward, leaning by so many degrees, bevelled to its edge."""
    turn = math.radians(lean)

    def outline(shrink: float, out: float) -> list[list[float]]:
        found = []
        for up, aside in ((0.0, 0.0), (0.3, 0.19), (0.6, 0.15), (1.0, 0.0), (0.6, -0.15), (0.3, -0.19)):
            rise, across = (0.45 + (up - 0.45) * shrink) * long, aside * shrink * long
            found.append(on_side(side, at[0] + rise * math.sin(turn) + across * math.cos(turn), at[1] + rise * math.cos(turn) - across * math.sin(turn), out))
        return found

    return shape(side, key, "gable_inlay", hull.bridge(outline(0.55, face + 0.05), outline(1.0, face - 0.01)), finish)


def arched(side: str, way, face: float, finish: tuple[str, str]) -> list[dict]:
    """The head of a doorway above a pair of leaves that rise to its middle: in the plane of the leaves alone, so that they swing clear both ways."""
    axis = SIDES[side][0]
    plane = abs(way.window[0 if axis == "x" else 1])
    if not face - WALL < plane < face:
        raise NoPlan(f"the leaves of the {side} doorway hang {plane:.2f} m out, outside the wall they close")
    step = way.width / 2 / (len(ARCH) - 1)
    rows = []
    for hand, sign in (("left", -1.0), ("right", 1.0)):
        for i, (high, low) in enumerate(itertools.pairwise(ARCH)):
            a, b = (way.at + sign * step * at for at in (i, i + 1))
            poly = [(a, high * way.height - HEAD_LAP), (b, low * way.height - HEAD_LAP), (b, way.height), (a, way.height)]
            rows.append(shape(side, f"entrance/head-{hand}-{i}", "front_arch", slab(side, poly, plane - HEAD_THICK / 2, plane + HEAD_THICK / 2), finish))
    return rows


def ring(side: str, at: float, up: float, out: float, radius: float) -> list[list[float]]:
    turns = [math.radians(22.5 + 45.0 * i) for i in range(8)]
    return [on_side(side, at + radius * math.cos(turn), up, out + radius * math.sin(turn)) for turn in turns]


def forked(side: str, way, face: float) -> list[dict]:
    """Two slim posts before the doorway, each parting in two under a beam below the eaves."""
    out, rows = face + POST_OUT, []
    for hand, sign in (("left", -1.0), ("right", 1.0)):
        at = way.at + sign * POST_ASIDE
        rows.append(shape(side, f"entrance/post-{hand}", "entrance_post", hull.bridge(ring(side, at, FORK_UP, out, POST_THICK / 2), ring(side, at, -POST_FOOT, out, POST_THICK * 0.72)), PATINA))
        rise = UNDER_EAVE - BEAM - FORK_UP
        for name, way_out in (("in", -1.0), ("out", 1.0)):
            end, t = at + way_out * FORK_WIDE, FORK_THICK / 2
            bend = at + way_out * FORK_WIDE * 0.72
            middle = FORK_UP + rise * 0.55
            for part, (a, low), (b, high) in ((0, (at, FORK_UP - 0.06), (bend, middle)), (1, (bend, middle - 0.03), (end, FORK_UP + rise))):
                rows.append(shape(side, f"entrance/fork-{hand}-{name}-{part}", "entrance_post", slab(side, [(a - t, low), (a + t, low), (b + t, high), (b - t, high)], out - t, out + t), PATINA))
        rows.append(leaf(side, f"entrance/carving-{hand}", (at, FORK_UP - 0.14), 0.0, 0.42, out + POST_THICK / 2, PATINA))
    long = 2 * (POST_ASIDE + FORK_WIDE) + 0.3
    rows.append(box(side, "entrance/beam", "entrance_post", way.at, UNDER_EAVE - BEAM / 2, out, (long, BEAM, BEAM), *PATINA))
    return rows


def leafed(side: str, way, face: float) -> list[dict]:
    """A spray of carved leaves up each side of the casing and one at its crown, flat on the wall."""
    rows, half = [], way.width / 2 + FRAME + 0.16
    for hand, sign in (("left", -1.0), ("right", 1.0)):
        at = way.at + sign * half
        rows.append(box(side, f"entrance/stem-{hand}", "strap", at, 2.05, face + 0.02, (0.05, 3.1, 0.05), *BROWN))
        rows += [leaf(side, f"entrance/carving-{hand}-{i}", (at, up), sign * turn, long, face + 0.03, BROWN)
                 for i, (up, turn, long) in enumerate(((1.5, 38.0, 0.4), (2.0, -32.0, 0.4), (2.5, 38.0, 0.44), (3.0, -32.0, 0.44), (3.5, 8.0, 0.5)))]
    rows += [leaf(side, f"entrance/crown-{i}", (way.at, way.height + 0.03), turn, long, face + PROUD, BROWN) for i, (turn, long) in enumerate(((-58.0, 0.3), (0.0, 0.36), (58.0, 0.3)))]
    return rows


def joinery(kind: str, ground: dict[str, list[dict]]) -> None:
    """The posts of the corners and the frames of the doors and windows, all in the one wood of the entrance."""
    material, colour = TRIM[kind]
    for row in itertools.chain(*ground.values()):
        if row.get("material") == "timber":
            row.update(material=material, colour=colour)


def entrance(kind: str, way, face: float) -> list[dict]:
    return arched(way.side, way, face, TRIM[kind]) + (forked if kind == FORKED else leafed)(way.side, way, face)


def folds(side: str, key: str, levels: list[tuple[float, float, float, float]], line: float, colour: str) -> list[dict]:
    """A hanging cloth in folds: at each height where its two edges hang and how deep its folds stand out."""
    rows = []
    for fold in range(FOLDS):
        rings = []
        for up, start, end, deep in levels:
            wide = (end - start) / FOLDS
            at, half = start + wide * (fold + 0.5), abs(wide) * FOLD_LAP / 2
            stand = DRAPE_OUT - (0.03 if fold % 2 else 0.0)
            rings.append([on_side(side, at + along * half, up, line - stand - out * deep) for along, out in ((-1.0, 0.0), (-0.45, 0.8), (0.45, 0.8), (1.0, 0.0), (0.0, -0.5))])
        for i, (top, foot) in enumerate(itertools.pairwise(rings)):
            rows.append(shape(side, f"{key}/fold-{fold}-{i}", "drape", hull.bridge(top, foot), ("cloth", colour), role="interior"))
    return rows


def drapes(said: dict, rows: list[dict], side: str, line: float) -> list[dict]:
    """A pair of drapes at every window of a wall, drawn back to both sides by ties of their own cloth. The pairs take the colours in turn."""
    axis = 0 if SIDES[side][0] == "z" else 2
    made = []
    panes = sorted((row for row in rows if row["part"] == "blind_glass"), key=lambda row: row["origin"][axis])
    for i, pane in enumerate(panes):
        at, half = pane["origin"][axis], pane["size"][0] / 2
        colour = said["colours"][i % len(said["colours"])]
        rail = pane["origin"][1] + pane["size"][1] / 2 + DRAPE_RAIL
        reach = half + DRAPE_OVER
        made.append(box(side, f"drape-{i}/rail", "top_rail", at, rail + 0.03, line - DRAPE_OUT, (2 * reach + 0.2, 0.05, 0.05), *PATINA, role="interior"))
        for hand, sign in (("left", -1.0), ("right", 1.0)):
            edge, key = at + sign * reach, f"drape-{i}/{hand}"
            levels = [(rail, at + sign * half * 0.18, edge, 0.06), (TIE_UP + 0.55, at + sign * half * 0.48, edge, 0.07), (TIE_UP, at + sign * (reach - 0.2), edge, 0.05),
                      (TIE_UP - 0.35, at + sign * (reach - 0.3), edge, 0.07), (DRAPE_FOOT, at + sign * (reach - 0.36), edge, 0.07)]
            made += folds(side, key, levels, line, colour)
            made.append(box(side, f"{key}/tie", "drape", at + sign * (reach - 0.1), TIE_UP, line - DRAPE_OUT - 0.01, (0.28, TIE_HIGH, 0.16), "cloth", colour, role="interior"))
    return made
