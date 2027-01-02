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
THIN = 0.001
FAR = 20.0
CORNER, BAND, COURSES = "quoin", "storey_course", "base_course"
CORNER_WIDE, POST = 0.4, 0.3
PLAIN = ("wall", "wall_half", "plain_end")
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


def less(row: dict, hole: tuple[float, ...]) -> list[dict]:
    """An upright box without the part of it inside `hole`, as the fewest boxes: under it, over it, and beside it at its height. The first keeps the key."""
    box = list(checks.extents(row))
    if any(min(box[at + 3], hole[at + 3]) - max(box[at], hole[at]) <= THIN for at in range(3)):
        return [row]
    left = []
    for at in (1, 0, 2):
        for low, high in ((box[at], hole[at]), (hole[at + 3], box[at + 3])):
            if high - low > THIN:
                left.append((*box[:at], low, *box[at + 1:3], *box[3:at + 3], high, *box[at + 4:]))
        box[at], box[at + 3] = max(box[at], hole[at]), min(box[at + 3], hole[at + 3])
    return [boxed(row, piece, row["key"] + (f"/part-{i}" if i else "")) for i, piece in enumerate(left)]


def without(row: dict, holes: list[tuple[float, ...]]) -> list[dict]:
    left = [row]
    for hole in holes:
        left = [piece for part in left for piece in less(part, hole)]
    return left


def boxed(row: dict, box: tuple[float, ...], key: str) -> dict:
    wide, tall, deep = (box[at + 3] - box[at] for at in range(3))
    across = row["yaw"] % 180 == 90
    return {**row, "key": key, "origin": [round((box[at] + box[at + 3]) / 2, 4) for at in range(3)], "size": [round(size, 4) for size in ((deep, tall, wide) if across else (wide, tall, deep))]}


def along(side: str, low: float, high: float, foot: float, top: float, near: float, far: float) -> tuple[float, ...]:
    """The box between two places along a side, two heights and two distances out from the middle."""
    near, far = sorted((near * LINES[side][1], far * LINES[side][1]))
    return (low, foot, near, high, top, far) if side in ("north", "south") else (near, foot, low, far, top, high)


def trim(room: str, side: str) -> tuple[dict, list[dict]]:
    """The band over the ground storey of a side and the curbs of its doorway, as the crown has them, on the height of the room."""
    rows = [{**row, "origin": [row["origin"][0], round(row["origin"][1] + LEVEL_HEIGHT, 4), row["origin"][2]]} for row in parted(room)[0] if row["key"].startswith(side + "/")]
    bands = [row for row in rows if row["part"] == BAND]
    if len(bands) != 1:
        raise NoPlan(f"{room}: crown_kept is {KEPT!r}: its crown has {len(bands)} bands over the ground storey on the {side} side, not one")
    return bands[0], [row for row in rows if "/stoop-curb-" in row["key"]]


def faced(room: str, ground: dict[str, list[dict]], body, touch: tuple[str, ...], ways: list, material: str, colour: str) -> None:
    """The ground storey in the look of the storeys over it, where a corner goes with its north or south wall, as everywhere. To the street: stone courses to the crown's band, the band, its corner stones and the curbs of its doorway. A wall against a neighbour stays plain. No foot stands inside a wall and no two linings cross in a corner, so no face is drawn twice."""
    open_sides = [side for side in LINES if side not in touch]
    for rows in ground.values():
        for row in rows:
            if row["part"] in FRAMED and row["material"] == TIMBER:
                row.update(material=material, colour=colour)
    lines = {side: body.line(side) * LINES[side][1] for side in LINES}
    walls = (lines["west"], 0.0, lines["north"], lines["east"], LEVEL_HEIGHT, lines["south"])
    across = [checks.extents(row) for side in ("north", "south") for row in ground[side] if row["role"] == "interior"]
    for side, rows in ground.items():
        holes = {"plinth": [walls]} | ({"wall": across, "wall_half": across} if side in ("west", "east") else {})
        ground[side] = [piece for row in rows for piece in without(row, holes.get(row["part"], []) if row["part"] == "plinth" or row["role"] == "interior" else [])]
    corners = {(x, z): (x not in touch or z not in touch) for x in ("west", "east") for z in ("north", "south")}
    posts: dict[tuple[str, str], str] = {}
    for (x, z), seen in corners.items():
        ends = [sorted((body.line(side) * LINES[side][1], (body.line(side) - (CORNER_WIDE if seen else POST)) * LINES[side][1])) for side in (x, z)]
        stone = (ends[0][0], 0.0, ends[1][0], ends[0][1], LEVEL_HEIGHT, ends[1][1])
        for side, rows in ground.items():
            held = []
            for row in rows:
                if row["part"] == "post_outside" and all(stone[at] - NEAR <= row["origin"][at] <= stone[at + 3] + NEAR for at in (0, 2)):
                    posts[(x, z)] = row["key"]
                    held.append(boxed({**row, "part": CORNER if seen else COURSES}, stone, row["key"]))
                else:
                    held += less(row, stone) if row["key"].startswith("post/") else [row]
            ground[side] = held
    for side in open_sides:
        band, curbs = trim(room, side)
        box = checks.extents(band)
        at, sign = LINES[side]
        face, back = sorted((abs(box[at % 3]), abs(box[at % 3 + 3])), reverse=True)
        ends = ("west", "east") if side in ("north", "south") else ("north", "south")
        slot = along(side, -FAR, FAR, box[1], box[4] + NEAR, back, FAR)
        for where, rows in ground.items():
            ground[where] = [piece for row in rows for piece in (less(row, slot) if outer(row) else [row])]
        low, high = (LINES[end][1] * (body.line(end) - CORNER_WIDE) for end in ends)
        ground[side].append(boxed(band, along(side, low, high, box[1], box[4], back, face), band["key"]))
        for end, near in zip(ends, (low, high), strict=True):
            far = LINES[end][1] * (back if side in ("west", "east") and end not in touch else body.line(end))
            holder, name = (side, end) if side in ("north", "south") else (end, side)
            ground[holder].append(boxed(band, along(side, *sorted((near, far)), box[1], box[4], back, face), f"{posts[(name, holder)]}/{BAND}-{side}"))
        reach = max((abs(checks.extents(row)[at]) for row in ground[side] if row["part"] == "gate" and "/jamb-" in row["key"]), default=body.line(side))
        for curb in curbs:
            edge = checks.extents(curb)
            ends = (0, 3) if side in ("north", "south") else (2, 5)
            inner = min(abs(edge[end] - way.at) - way.width / 2 for end in ends for way in ways if way.side == side)
            if inner < NEAR:
                raise NoPlan(f"{room}: {curb['key']} stands in the doorway it should run beside")
            out = max(abs(edge[at % 3]), abs(edge[at % 3 + 3]))
            top = 0.0 if curb["part"] == "plinth" else edge[4]
            ground[side].append(boxed(curb, along(side, edge[ends[0]], edge[ends[1]], edge[1], top, reach, out), curb["key"]))
    for side, rows in ground.items():
        for row in rows:
            corner = row["key"].startswith("post/") and any(row["origin"][LINES[to][0] % 3] * LINES[to][1] > body.line(to) - 1.0 for to in open_sides)
            if outer(row) and row["part"] in PLAIN and (side in open_sides or corner):
                row["part"] = COURSES
    used: set[str] = set()
    for rows in ground.values():
        for row in rows:
            key, again = row["key"], 1
            while row["key"] in used:
                again += 1
                row["key"] = f"{key}-{again}"
            used.add(row["key"])


def outer(row: dict) -> bool:
    return row["role"] != "interior" and "/reveal-" not in row["key"]
