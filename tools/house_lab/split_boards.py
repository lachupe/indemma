"""A wall of thin boards that have split: daylight falls through gaps cut clean through it, without glass. Only walls no neighbour touches are so."""
from __future__ import annotations

import random
from typing import NamedTuple

from tools.house_lab.whole_openings import SIDES, box

BOARD = 0.08
RAIL = 0.12
RAIL_UP = (1.35, 0.1)
POST = 0.3
CLEAR = 0.06
EDGE = 0.05
LEAST = 0.2
SILL = 0.5
CUT = ("wall", "wall_half", "plain_end")
TIMBER = "timber"


class Manner(NamedTuple):
    wide: tuple[float, float]
    high: tuple[float, float]
    apart: tuple[float, float]


MANNERS = {"scattered": Manner((0.04, 0.09), (0.5, 1.5), (0.55, 1.1)), "wide": Manner((0.06, 0.11), (1.6, 3.4), (0.45, 0.8))}


class Gap(NamedTuple):
    low: float
    high: float
    foot: float
    head: float


def gaps(seed: str, side: str, body, tall: float, manner: str) -> list[Gap]:
    """Where the boards of a side have split. The room and the land ask with the same seed, so one rule draws both."""
    rng, said = random.Random(f"{seed}/{side}"), MANNERS[manner]
    low, high = body.reach(side)
    at, found = low + POST + rng.uniform(*said.apart) / 2, []
    while at < high - POST:
        wide, long = rng.uniform(*said.wide), min(rng.uniform(*said.high), tall - 2 * LEAST)
        foot = rng.uniform(LEAST, max(LEAST, tall - LEAST - long))
        found.append(Gap(at, at + wide, foot, foot + long))
        at += wide + rng.uniform(*said.apart)
    return found


def side_by_face(row: dict, body) -> str:
    """The side whose line the outer face of a corner piece lies in."""
    found = []
    for side, (axis, sign, _) in SIDES.items():
        at = 0 if axis == "x" else 2
        if abs(sign * row["origin"][at] + row["size"][at] / 2 - body.line(side)) < 0.01:
            found.append(side)
    return found[0] if len(found) == 1 else ""


def thin(row: dict, side: str, body, deep_at: int, thick: float) -> dict:
    axis, sign, _ = SIDES[side]
    made = {**row, "origin": list(row["origin"]), "size": list(row["size"])}
    made["origin"][0 if axis == "x" else 2] = round(sign * (body.line(side) - thick / 2), 4)
    made["size"][deep_at] = thick
    return made


def cut(row: dict, side: str, found: list[Gap]) -> list[dict]:
    """A board as the pieces left round the gaps that lie whole within its width."""
    at = 2 if SIDES[side][0] == "x" else 0
    middle, half = row["origin"][at], row["size"][0] / 2
    foot, head = (row["origin"][1] + sign * row["size"][1] / 2 for sign in (-1, 1))
    spans, start = [], middle - half
    for gap in found:
        below, above = max(gap.foot, foot + EDGE), min(gap.head, head - EDGE)
        if gap.low < start + EDGE or gap.high > middle + half - EDGE or above - below < LEAST:
            continue
        spans += [(start, gap.low, foot, head), (gap.low, gap.high, foot, below), (gap.low, gap.high, above, head)]
        start = gap.high
    if not spans:
        return [row]
    made = []
    for i, (a, b, c, d) in enumerate([*spans, (start, middle + half, foot, head)]):
        piece = {**row, "key": f"{row['key']}/split-{i}", "origin": list(row["origin"]), "size": [round(b - a, 4), round(d - c, 4), row["size"][2]]}
        piece["origin"][at], piece["origin"][1] = round((a + b) / 2, 4), round((c + d) / 2, 4)
        made.append(piece)
    return made


def rails(side: str, body, tall: float, ways: list, span_of) -> list[dict]:
    """What the boards are nailed to, seen from within; none runs across a doorway."""
    low, high = body.reach(side)
    clear, at = [], low + POST
    for way in sorted((way for way in ways if way.side == side), key=lambda way: way.at):
        clear.append((at, way.at - span_of(way) / 2))
        at = way.at + span_of(way) / 2
    clear.append((at, high - POST))
    return [box(side, f"boards/{name}-{i}", "mid_rail", (a + b) / 2, up, body.line(side) - BOARD - RAIL / 2, (b - a, RAIL, RAIL), TIMBER)
            for name, up in (("rail", RAIL_UP[0]), ("plate", tall - RAIL_UP[1])) for i, (a, b) in enumerate(clear) if b - a > LEAST]


def split(seed: str, ground: dict[str, list[dict]], body, tall: float, ways: list, touch: tuple[str, ...], manner: str, span_of) -> dict[str, list[dict]]:
    """The walls of a house that no neighbour touches, as one skin of split boards on posts and rails."""
    found = {side: gaps(seed, side, body, tall, manner) for side in SIDES if side not in touch}
    made: dict[str, list[dict]] = {}
    for side, rows in ground.items():
        made[side] = held = []
        for row in rows:
            corner = row["key"].startswith("post/") and "/fill-" in row["key"]
            face = side_by_face(row, body) if corner else side
            if face not in found or (row["key"].startswith("post/") and not corner):
                held.append(row)
            elif corner:
                held.append(thin(row, face, body, 0 if SIDES[face][0] == "x" else 2, BOARD))
            elif row["role"] == "interior" or "/reveal-" in row["key"]:
                continue
            elif row["part"] in CUT:
                held += cut(thin(row, side, body, 2, BOARD), side, found[side])
            elif row["key"].endswith("/threshold"):
                held.append(thin(row, side, body, 2, SILL))
            else:
                held.append(row)
        if side in found:
            held += rails(side, body, tall, ways, span_of)
    return made
