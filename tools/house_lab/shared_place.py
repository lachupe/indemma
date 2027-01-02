"""The houses that stand inside a place they share with others: one hand row a building in data/house_kit/whole_forms.json (`shared`), and the refusal of every row the world no longer bears out."""
from __future__ import annotations

import functools
import json
from collections.abc import Iterable
from pathlib import Path
from typing import NamedTuple

from bake.room_rules.side_records import plot_house
from bake.shared import side_key
from bake.shared.grid import LEVEL_HEIGHT
from bake.shared.keys import room_key
from tools.house_lab import checks, elven_front, kept_storeys, whole_plan
from tools.house_lab import parts as P

KIT = Path(__file__).resolve().parents[2] / "data" / "house_kit"
FIELDS = {"rooms", "frame", "replaces", "sides", "source", "why"}
REPLACES = ("plot", "bree_crown", "fornost_crown", "elven_roof", "old_roof")
FLUSH, CLEAR = "flush", "clear"
STANDS = (FLUSH, CLEAR)
STEPS = {"west": (-1, 0), "east": (1, 0), "north": (0, 1), "south": (0, -1)}
OUT = {"west": (0, -1), "east": (3, 1), "north": (2, -1), "south": (5, 1)}
LATER = {"beorn_crowns": "one of Beorn's own crowns", "shack_crowns": "one of the shack crowns", "tower_bodies": "one of the towers", "roof_crowns": "one of the roof crowns"}
NEAR = 0.01
EAVE = 0.8
OVER_STREET = whole_plan.STANDS_OUT + EAVE
ROOFED = "roofed"
MOST_ROOMS = 2
ACROSS = {"west": ("north", "south"), "east": ("north", "south"), "north": ("west", "east"), "south": ("west", "east")}
ONE_LOOK = ("state", "tall", "ridge", "trunks")
ONE_SKIN = ("wall_", "lining_", "roof_")


class NoRow(ValueError):
    pass


class Building(NamedTuple):
    room: str
    frame: str
    replaces: str
    sides: dict[str, str]

    @property
    def flush(self) -> tuple[str, ...]:
        return tuple(side for side in STEPS if self.sides.get(side) == FLUSH)


class Drawer(NamedTuple):
    name: str
    rooms: tuple[str, ...]


@functools.cache
def crowns(name: str) -> dict:
    doc = json.loads((KIT / f"{name}.json").read_text(encoding="utf-8"))
    return doc["roofs"] if name == "elven_roofs" else doc["crowns"]


def drawers(plots: Iterable[dict]) -> dict[str, list[Drawer]]:
    """Who draws each room's house without the whole houses, in the order the game asks."""
    found: dict[str, list[Drawer]] = {}

    def add(name: str, rooms: Iterable[str]) -> None:
        held = tuple(rooms)
        for room in held:
            found.setdefault(room, []).append(Drawer(name, held))

    for table, name in (("bree_crowns", "bree_crown"), ("fornost_crowns", "fornost_crown")):
        for crown in crowns(table).values():
            add(name, crown["rooms"])
    for plot in plots:
        add("plot", plot["rooms"])
    for room in crowns("elven_roofs"):
        add("elven_roof", [room])
    return found


def touches(rect: list, other: list) -> list[str]:
    """The sides of a room on which another stands: they share a stretch of the line, not a corner alone. A rect is its south-west corner and its size."""
    found = []
    for side, (dx, dy) in STEPS.items():
        across, along = (0, 1) if dx else (1, 0)
        line, far = (rect[across] + rect[across + 2], other[across]) if dx + dy > 0 else (rect[across], other[across] + other[across + 2])
        if abs(far - line) < NEAR and lap(rect, other, along) > NEAR:
            found.append(side)
    return found


def lap(rect: list, other: list, axis: int) -> float:
    return min(rect[axis] + rect[axis + 2], other[axis] + other[axis + 2]) - max(rect[axis], other[axis])


def open_run(rooms: dict, room: str, side: str) -> tuple[float, float] | None:
    """The run of a shared side no neighbour stands against, in metres of the room along it from its middle; None where they cover it whole."""
    rect = rooms[room]
    at = 0 if side in ("north", "south") else 1
    middle, metres = rect[at] + rect[at + 2] / 2, float(P.CELL) / scale_of(rect)
    taken = sorted((rooms[other][at], rooms[other][at] + rooms[other][at + 2]) for other in beside(rooms, room).get(side, ()))
    runs, edge = [], rect[at]
    for low, high in [*taken, (rect[at] + rect[at + 2],) * 2]:
        if low - edge > NEAR:
            runs.append((edge, low))
        edge = max(edge, high)
    if not runs:
        return None
    if len(runs) > 1:
        raise NoRow(f"room {room}: its neighbours leave {len(runs)} runs of the {side} side free, and one is drawn")
    ends = [round((end - middle) * metres * (1 if at == 0 else -1), 4) for end in runs[0]]
    return min(ends), max(ends)


def level(rect: list, other: list) -> bool:
    """Two rooms of one storey: a slope may part their floors by less than half of one."""
    return rect[4] == other[4] and abs(rect[5] - other[5]) < LEVEL_HEIGHT / 2


def beside(rooms: dict, room: str) -> dict[str, set[str]]:
    """The roofed rooms that touch a room, side by side on its own storey."""
    found: dict[str, set[str]] = {}
    for other, rect in rooms.items():
        if other != room and level(rect, rooms[room]) and rect[8] == ROOFED:
            for side in touches(rooms[room], rect):
                found.setdefault(side, set()).add(other)
    return found


def stacked(rooms: dict, room: str) -> list[str]:
    here = rooms[room]
    return sorted(other for other, rect in rooms.items() if other != room and not level(rect, here) and all(lap(rect, here, at) > NEAR for at in (0, 1)))


def shaped(row: dict) -> None:
    if not isinstance(row, dict) or set(row) != FIELDS:
        raise NoRow(f"a shared row has the fields {', '.join(sorted(FIELDS))}, this one {', '.join(sorted(row)) if isinstance(row, dict) else row!r}")
    rooms = row["rooms"]
    if not isinstance(rooms, list) or not rooms or not all(isinstance(key, str) for key in rooms):
        raise NoRow(f"rooms is {rooms!r}: a shared row names its rooms by their stable keys")
    name = ", ".join(rooms)
    if len(rooms) > MOST_ROOMS:
        raise NoRow(f"{name}: a house of {len(rooms)} rooms: one of three or more is shown to the user first")
    if row["replaces"] not in REPLACES:
        raise NoRow(f"{name}: replaces is {row['replaces']!r}: it has to be one of {', '.join(REPLACES)}")
    if not isinstance(row["sides"], dict) or not set(row["sides"]) <= set(STEPS):
        raise NoRow(f"{name}: sides is {row['sides']!r}: it holds the sides another roofed room touches, of {', '.join(STEPS)}")
    for side, said in row["sides"].items():
        if not isinstance(said, dict) or set(said) != {"beside", "stands"} or said["stands"] not in STANDS or not isinstance(said["beside"], list) or not said["beside"]:
            raise NoRow(f"{name}: sides.{side} is {said!r}: it names the rooms `beside` and how the house `stands`, {' or '.join(STANDS)}")
    if not all(isinstance(row[field], str) and row[field] for field in ("source", "why")):
        raise NoRow(f"{name}: a shared row gives its source and why")


def checked(row: dict, forms: dict, frames: dict, records: dict, drawn: dict[str, list[Drawer]]) -> list[Building]:
    """One row held against the world as it is: a building of one room, or the two halves of one."""
    shaped(row)
    numbers = {room_key(None, record["look"]["server_id"]): room for room, record in records.items() if record.get("look", {}).get("server_id")}
    found = [placed(row, key, numbers, forms, frames) for key in row["rooms"]]
    rooms = frames[row["frame"]]["rooms"]
    if set(rooms) == set(found):
        raise NoRow(f"{', '.join(row['rooms'])}, room {', '.join(found)}, has {row['frame']} to itself: it needs no shared row")
    world = {room: beside(rooms, room) for room in found}
    join = joined(row, found, numbers, rooms, forms) if len(found) > 1 else {}
    free = {room: {side: others - set(found) for side, others in sides.items() if others - set(found)} for room, sides in world.items()}
    outer = {side: set().union(*(sides.get(side, ()) for sides in free.values())) for side in STEPS}
    outer = {side: others for side, others in outer.items() if others}
    said = {side: {numbers.get(other, other) for other in what["beside"]} for side, what in row["sides"].items()}
    if said != outer:
        listed = "; ".join(f"{side} {', '.join(sorted(outer[side]))}" for side in sorted(outer)) or "none"
        raise NoRow(f"{', '.join(row['rooms'])}, room {', '.join(found)}: the roofed rooms that touch it are {listed}; its shared row says otherwise")
    for room in found:
        replaced(row["replaces"], room, records[room], drawn, found)
    return [Building(room, row["frame"], row["replaces"], {side: what["stands"] for side, what in row["sides"].items() if side in free[room]} | join.get(room, {})) for room in found]


def joined(row: dict, found: list[str], numbers: dict, rooms: dict, forms: dict) -> dict[str, dict[str, str]]:
    """The side on which each half of one house meets the other, by the one rule for rooms under one roof (ADR 0621)."""
    def ground_at(room: str) -> plot_house.Ground:
        rect = rooms[room]
        return plot_house.Ground(room, row["frame"], tuple(rect[:4]), scale_of(rect), rect[4] * LEVEL_HEIGHT + rect[5])

    try:
        plot_house.rooms_of_join(row, numbers, ground_at, lambda _frame: "")
    except plot_house.BadJoin as why:
        raise NoRow(str(why)) from None
    first, other = found
    meets = {first: touches(rooms[first], rooms[other])[0], other: touches(rooms[other], rooms[first])[0]}
    one, two = forms[first], forms[other]
    names = [name for name in sorted(one.keys() | two.keys()) if name in ONE_LOOK or name.startswith(ONE_SKIN)]
    apart = [name for name in names if one.get(name, {}).get("is") != two.get(name, {}).get("is")]
    bodies = [form.get("body", {}).get("is", {}) for form in (one, two)]
    apart += [f"body {side}" for side in ACROSS[meets[first]] if bodies[0].get(side) != bodies[1].get(side)]
    if apart:
        raise NoRow(f"rooms {first} and {other} are not one house: they differ in {', '.join(apart)}")
    return {room: {side: FLUSH} for room, side in meets.items()}


def scale_of(rect: list) -> float:
    """What the contents of a room are drawn at; a made-up row may leave it out."""
    return (rect[6] if len(rect) > 6 else 0.0) or 1.0


def placed(row: dict, key: str, numbers: dict, forms: dict, frames: dict) -> str:
    """The room of a key of the row, where the row says it stands."""
    room = numbers.get(key)
    if room is None:
        raise NoRow(f"{key}: no room of this world has this key")
    if room not in forms:
        raise NoRow(f"{key}, room {room}, has no form")
    if forms[room]["key"] != key:
        raise NoRow(f"room {room} has the key {key}, its form says {forms[room]['key']}")
    held = [name for name, frame in frames.items() if room in frame["rooms"]]
    if held != [row["frame"]]:
        raise NoRow(f"{key}, room {room}, stands in {', '.join(held) or 'no place'}, its shared row says {row['frame']}")
    if over := stacked(frames[row["frame"]]["rooms"], room):
        raise NoRow(f"{key}, room {room}, lies over or under {', '.join(over)}: a house of several storeys is not drawn yet")
    return room


def replaced(name: str, room: str, record: dict, drawn: dict[str, list[Drawer]], house: list[str]) -> None:
    """The named drawer is the one that draws this room today, and draws no room outside the house with it."""
    for table, who in LATER.items():
        if any(room in crown["rooms"] for crown in crowns(table).values()):
            raise NoRow(f"room {room} is drawn by {who}, which comes after the whole houses")
    if model := record.get("house_model"):
        raise NoRow(f"room {room} has the model {model}: it would stand inside the new house")
    today = drawn.get(room, [])
    if [drawer.name for drawer in today] != ([] if name == "old_roof" else [name]):
        raise NoRow(f"room {room} is drawn today by {', '.join(drawer.name for drawer in today) or 'old_roof'}, its shared row replaces {name}")
    if today and set(today[0].rooms) not in ({room}, set(house)):
        raise NoRow(f"room {room} shares its {name} with {', '.join(other for other in today[0].rooms if other != room)}: the two lists must hold the same rooms")


def buildings(rows: list[dict], forms: dict, frames: dict, records: dict, plots: Iterable[dict]) -> dict[str, Building]:
    """Every shared row by its room."""
    found: dict[str, Building] = {}
    drawn = drawers(plots) if rows else {}
    for row in rows:
        for made in checked(row, forms, frames, records, drawn):
            if made.room in found:
                raise NoRow(f"room {made.room} has two shared rows")
            found[made.room] = made
    return found


def beside_models(buildings: dict[str, Building], covered: dict[str, list], sides: Iterable[dict]) -> None:
    """A wall a building model covers has one owner, the room under that model. A whole house on the other side stands clear of it, and no way leads through: the kept wall has no doorway and the house closes its own."""
    passed = {(str(face["room"]), face["dir"]) for row in sides for face in row["faces"].values() if face.get("exit") or face.get("window")}
    for edge, listed in covered.items():
        faces, under = side_key.sides_of(edge), set(map(str, listed))
        for room, side in faces:
            if room not in buildings:
                continue
            if room in under:
                raise NoRow(f"room {room} lies under a building model: {edge} is the model's wall")
            owners = [other for other, _ in faces if other in under]
            if len(owners) != 1:
                raise NoRow(f"room {room}: the model's wall {edge} has {len(owners)} owners, not one")
            if buildings[room].sides.get(side) != CLEAR:
                raise NoRow(f"room {room} has to stand clear on the {side}: the wall there is the model's over room {owners[0]}")
            if (room, side) in passed or any((other, facing) in passed for other, facing in faces if other in owners):
                raise NoRow(f"room {room} has a way through the {side}, where the wall is the model's over room {owners[0]}")


def within_plot(building: Building, plan: dict) -> None:
    """Nothing of the house passes the line to a neighbour, and over a street hangs no more than a free wall and its eave. A village roof or an upper storey that is kept reaches as far as it did."""
    half = {"west": plan["size"][0], "east": plan["size"][0], "north": plan["size"][1], "south": plan["size"][1]}
    form = whole_plan.forms().get(building.room, {})
    standing = {row["key"] for field, keeper in (("roof_kept", elven_front), ("crown_kept", kept_storeys)) if field in form for row in keeper.share(building.room)}
    if building.replaces == kept_storeys.KEPT and "crown_kept" not in form and kept_storeys.storeyed(building.room):
        raise NoRow(f"room {building.room} has storeys over its ground storey, and its form does not keep them (crown_kept)")
    rows = [row for row in plan["placements"] if row["key"] not in standing] + plan["miniature_ground"] + [row for part in plan.get("doors", ()) for row in part["ground"]]
    for side, (at, sign) in OUT.items():
        stands = building.sides.get(side)
        line = half[side] * float(P.CELL) / 2
        wall = plan["body"][("west", "east", "north", "south").index(side)]
        if stands == FLUSH and abs(wall - line) > NEAR:
            raise NoRow(f"room {building.room} stands flush on the {side}, but its wall is {line - wall:.2f} m short of the line")
        reach = line if stands else line + OVER_STREET
        over = [row["key"] for row in rows if checks.extents(row)[at] * sign > reach + NEAR]
        if over:
            passes = "passes" if len(over) == 1 else "pass"
            if stands:
                raise NoRow(f"room {building.room} stands {stands} on the {side}, but {', '.join(over[:4])} {passes} the line to its neighbour")
            raise NoRow(f"room {building.room} has no neighbour on the {side}, but {', '.join(over[:4])} {passes} its line by more than {OVER_STREET:.2f} m")
