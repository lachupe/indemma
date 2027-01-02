"""A house whose walls are the trunks of trees standing side by side in many greys and browns, its tables cut from some of them, and a large mirror on a wall."""
from __future__ import annotations

from bake.room_rules.model_pool import pool_pick
from tools.house_lab import checks
from tools.house_lab.whole_openings import SIDES, box
from tools.house_lab.whole_record import NoPlan

TRUNK, THICK, LEAST, HIGH = 0.85, 0.7, 0.7, 1.6
BACK = {False: 0.27, True: 0.33}
LOG, TIMBER = "home_log", "timber"
CUT_WOOD = "b39a74"
TABLE_LONG, TABLE_OUT, TABLE_UP, TABLE_THICK = 1.7, 1.15, 0.78, 0.1
GROWN = 0.9
SEAT_WIDE, SEAT_HIGH = 0.7, 0.72
LANE = 1.05
RAISED = 0.06
MIRROR_WIDE, MIRROR_HIGH, MIRROR_UP, FRAME = 1.5, 2.0, 1.55, 0.14
GLASS, GLASS_TONE = "silver_inlay", "8095a0"


def tone(tones: list[str], key: str, at: int) -> str:
    return tones[(tones.index(pool_pick(tones, key)) + at) % len(tones)]


def upright(row: dict, side: str, within: bool, tones: list[str]) -> list[dict]:
    """A stretch of wall as trunks from the floor to the eaves. One too low or too narrow for a trunk stays a board in a tone of the same wood."""
    wide, high, deep = row["size"]
    if wide < LEAST or high < HIGH:
        return [{**row, "colour": tone(tones, row["key"], 0)}]
    axis, sign, _ = SIDES[side]
    out, along = (0, 2) if axis == "x" else (2, 0)
    into = sign * (1.0 if within else -1.0)
    face = row["origin"][out] - into * deep / 2
    board = {**row, "origin": list(row["origin"]), "size": [wide, high, round(deep - BACK[within], 4)], "colour": tone(tones, row["key"], 0)}
    board["origin"][out] = round(row["origin"][out] + into * BACK[within] / 2, 4)
    count = max(1, round(wide / TRUNK))
    step, made = wide / count, [board]
    for at in range(count):
        origin = list(row["origin"])
        origin[along] = round(row["origin"][along] - wide / 2 + (at + 0.5) * step, 4)
        origin[out] = round(face + into * THICK / 2, 4)
        made.append({**row, "key": f"{row['key']}/trunk-{at}", "part": "vale_log", "shape": "anchor", "origin": origin, "size": [round(step, 4), high, THICK],
                     "material": LOG, "colour": tone(tones, row["key"], at + 1)})
    return made


def tables(said: dict[str, int], inside: list[float], ways: list, tall: float, tones: list[str]) -> dict[str, list[dict]]:
    """Tables cut from trees that still stand in the wall behind them."""
    made: dict[str, list[dict]] = {}
    west, east, north, south = inside
    for side, count in said.items():
        if any(way.side == side for way in ways):
            raise NoPlan(f"trunk_tables are on the {side}: a doorway stands in this wall")
        line = dict(zip(("west", "east", "north", "south"), inside, strict=True))[side]
        low, high = (-north, south) if side in ("west", "east") else (-west, east)
        share = (high - low) / count
        if share < TABLE_LONG + LANE or line - TABLE_OUT < LANE:
            raise NoPlan(f"trunk_tables are {count} on the {side}: no way round them is left")
        made[side] = []
        for at in range(count):
            along, name = low + (at + 0.5) * share, f"trunk-table-{at}"
            made[side] += [
                dict(box(side, f"{name}/trunk", "vale_log", along, tall / 2, line + GROWN / 2 - RAISED, (GROWN, tall, GROWN), LOG, tone(tones, name + side, 0), role="interior"), shape="anchor"),
                box(side, f"{name}/top", "table_top", along, TABLE_UP, line - TABLE_OUT / 2 + 0.05, (TABLE_LONG, TABLE_THICK, TABLE_OUT), LOG, CUT_WOOD, role="interior"),
                dict(box(side, f"{name}/stump", "vale_log", along, SEAT_HIGH / 2, line - TABLE_OUT + 0.4, (SEAT_WIDE, SEAT_HIGH, SEAT_WIDE), LOG, tone(tones, name + side, 1), role="interior"), shape="anchor")]
    return made


def footprints(rows: list[dict]) -> list[list[float]]:
    """The floor under each table, from its west and north edge, so that nothing else is set there."""
    found = []
    for row in rows:
        if row["part"] == "table_top":
            west, _, north, east, _, south = checks.extents(row)
            found.append([round(west, 4), round(north, 4), round(east - west, 4), round(south - north, 4)])
    return found


def mirror(side: str, inside: list[float], ways: list, touch: tuple[str, ...]) -> list[dict]:
    if side in touch or any(way.side == side for way in ways):
        raise NoPlan(f"mirror is on the {side}: it needs a wall of its own")
    west, east, north, south = inside
    line = {"west": west, "east": east, "north": north, "south": south}[side]
    along = (south - north) / 2 if side in ("west", "east") else (east - west) / 2
    rows = [box(side, "mirror/glass", "mirror_glass", along, MIRROR_UP, line - 0.02, (MIRROR_WIDE, MIRROR_HIGH, 0.04), GLASS, GLASS_TONE, role="interior")]
    for sign, name in ((-1, "a"), (1, "b")):
        rows += [box(side, f"mirror/post-{name}", "mirror_frame", along + sign * (MIRROR_WIDE + FRAME) / 2, MIRROR_UP, line - RAISED / 2, (FRAME, MIRROR_HIGH + 2 * FRAME, RAISED), TIMBER, role="interior"),
                 box(side, f"mirror/rail-{name}", "mirror_frame", along, MIRROR_UP + sign * (MIRROR_HIGH + FRAME) / 2, line - RAISED / 2, (MIRROR_WIDE, FRAME, RAISED), TIMBER, role="interior")]
    return rows
