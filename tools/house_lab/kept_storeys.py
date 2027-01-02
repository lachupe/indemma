"""The upper storeys of a town house that stay when its ground storey is drawn from one plan (`crown_kept`): every row of its crown above the seam, lifted to the floor of the room and otherwise as it is."""
from __future__ import annotations

import functools
import json
from pathlib import Path

from bake.shared.grid import LEVEL_HEIGHT
from tools.house_lab import checks
from tools.house_lab.whole_record import NoPlan

CROWNS = Path(__file__).resolve().parents[2] / "data" / "house_kit" / "fornost_crowns.json"
KEPT = "fornost_crown"
NEAR = 0.01
CORNER = "quoin"
FRAMED, TIMBER = ("post_outside", "gate"), "timber"
LINES = {"west": (0, -1), "east": (3, 1), "north": (2, -1), "south": (5, 1)}


@functools.cache
def crowns() -> dict:
    return json.loads(CROWNS.read_text(encoding="utf-8"))["crowns"]


def storeyed(room: str) -> bool:
    """Whether the crown over a room has more than a roof over its ground storey."""
    return any(not row.get("ground") and row["layer"] == "walls" for row in crowns().get(room, {}).get("placements", ()))


def parted(room: str) -> tuple[list[dict], list[dict]]:
    """The rows of a crown below its seam and those above it, as the crown has them: the seam is its level 0, one storey over the floor."""
    crown = crowns().get(room)
    if crown is None or crown["rooms"] != [room]:
        raise NoPlan(f"{room}: crown_kept is {KEPT!r}: no town crown stands over this room alone")
    if held := [name for name in ("shut", "board") if crown.get(name)]:
        raise NoPlan(f"{room}: crown_kept is {KEPT!r}: its crown changes with what the player knows ({', '.join(held)}), which is not kept yet")
    below = [row for row in crown["placements"] if row.get("ground")]
    above = [row for row in crown["placements"] if not row.get("ground")]
    if not above:
        raise NoPlan(f"{room}: crown_kept is {KEPT!r}: its crown has nothing over the ground storey")
    crossing = [row["key"] for row in below if checks.extents(row)[4] > NEAR] + [row["key"] for row in above if checks.extents(row)[1] < -NEAR and not row["key"].startswith("roof/")]
    if crossing:
        raise NoPlan(f"{room}: crown_kept is {KEPT!r}: {', '.join(crossing[:4])} cross the seam between its storeys")
    return below, above


def share(room: str) -> list[dict]:
    """The rows over the ground storey where a whole house has them. Their keys stay: the game reads the storey of a window from them."""
    _, above = parted(room)
    return [{**row, "origin": [row["origin"][0], round(row["origin"][1] + LEVEL_HEIGHT, 4), row["origin"][2]]} for row in above]


def covered(room: str, body, tall: float) -> list[dict]:
    """The kept storeys in place of a roof of its own, where the walls below end at the seam and stand on the line of the walls above."""
    if abs(tall - LEVEL_HEIGHT) > NEAR:
        raise NoPlan(f"{room}: tall is {tall:g}: the storey over it stands on {LEVEL_HEIGHT:g} m")
    rows = share(room)
    corners = [checks.extents(row) for row in rows if row["part"] == CORNER]
    for side, (at, sign) in LINES.items():
        line = max(box[at] * sign for box in corners)
        if abs(body.line(side) - line) > NEAR:
            raise NoPlan(f"{room}: body {side} is {body.line(side):g}: the storey over it stands on {line:g} m")
    return rows


def dressed(ground: dict[str, list[dict]], material: str, colour: str) -> None:
    """The corners and the door frame under a stone storey are of its stone, as they are in the crown."""
    for rows in ground.values():
        for row in rows:
            if row["part"] in FRAMED and row["material"] == TIMBER:
                row.update(material=material, colour=colour)
