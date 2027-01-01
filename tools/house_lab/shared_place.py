"""The houses that stand inside a place they share with others: one hand row a building in data/house_kit/whole_forms.json (`shared`), and the refusal of every row the world no longer bears out."""
from __future__ import annotations

import functools
import json
from collections.abc import Iterable
from pathlib import Path
from typing import NamedTuple

from bake.shared.grid import LEVEL_HEIGHT
from tools.house_lab import checks, whole_plan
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
    """The sides of a room on which another stands: they share a stretch of the line, not a corner alone."""
    found = []
    for side, (dx, dy) in STEPS.items():
        apart = (other[0] - rect[0], other[1] - rect[1])
        reach = ((rect[2] + other[2]) / 2, (rect[3] + other[3]) / 2)
        across, along = (0, 1) if dx else (1, 0)
        if abs(apart[across] - (dx + dy) * reach[across]) < NEAR and abs(apart[along]) < reach[along] - NEAR:
            found.append(side)
    return found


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
    return sorted(other for other, rect in rooms.items() if other != room and not level(rect, here) and all(abs(rect[at] - here[at]) < (rect[at + 2] + here[at + 2]) / 2 - NEAR for at in (0, 1)))


def shaped(row: dict) -> None:
    if not isinstance(row, dict) or set(row) != FIELDS:
        raise NoRow(f"a shared row has the fields {', '.join(sorted(FIELDS))}, this one {', '.join(sorted(row)) if isinstance(row, dict) else row!r}")
    rooms = row["rooms"]
    if not isinstance(rooms, list) or not rooms or not all(isinstance(key, str) for key in rooms):
        raise NoRow(f"rooms is {rooms!r}: a shared row names its rooms by their stable keys")
    name = ", ".join(rooms)
    if len(rooms) > 1:
        raise NoRow(f"{name}: a house of several rooms inside a shared place is not drawn yet")
    if row["replaces"] not in REPLACES:
        raise NoRow(f"{name}: replaces is {row['replaces']!r}: it has to be one of {', '.join(REPLACES)}")
    if not isinstance(row["sides"], dict) or not set(row["sides"]) <= set(STEPS):
        raise NoRow(f"{name}: sides is {row['sides']!r}: it holds the sides another roofed room touches, of {', '.join(STEPS)}")
    for side, said in row["sides"].items():
        if not isinstance(said, dict) or set(said) != {"beside", "stands"} or said["stands"] not in STANDS or not isinstance(said["beside"], list) or not said["beside"]:
            raise NoRow(f"{name}: sides.{side} is {said!r}: it names the rooms `beside` and how the house `stands`, {' or '.join(STANDS)}")
    if not all(isinstance(row[field], str) and row[field] for field in ("source", "why")):
        raise NoRow(f"{name}: a shared row gives its source and why")


def checked(row: dict, forms: dict, frames: dict, records: dict, drawn: dict[str, list[Drawer]]) -> Building:
    """One row held against the world as it is."""
    shaped(row)
    key = row["rooms"][0]
    numbers = {f"mume:{record['look']['server_id']}": room for room, record in records.items() if record.get("look", {}).get("server_id")}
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
    rooms = frames[row["frame"]]["rooms"]
    if set(rooms) == {room}:
        raise NoRow(f"{key}, room {room}, has {row['frame']} to itself: it needs no shared row")
    if over := stacked(rooms, room):
        raise NoRow(f"{key}, room {room}, lies over or under {', '.join(over)}: a house of several storeys is not drawn yet")
    said = {side: {numbers.get(other, other) for other in what["beside"]} for side, what in row["sides"].items()}
    world = beside(rooms, room)
    if said != world:
        listed = "; ".join(f"{side} {', '.join(sorted(world[side]))}" for side in sorted(world)) or "none"
        raise NoRow(f"{key}, room {room}: the roofed rooms that touch it are {listed}; its shared row says otherwise")
    replaced(row["replaces"], room, records[room], drawn)
    return Building(room, row["frame"], row["replaces"], {side: what["stands"] for side, what in row["sides"].items()})


def replaced(name: str, room: str, record: dict, drawn: dict[str, list[Drawer]]) -> None:
    """The named drawer is the one that draws this room today, and draws no other with it."""
    for table, who in LATER.items():
        if any(room in crown["rooms"] for crown in crowns(table).values()):
            raise NoRow(f"room {room} is drawn by {who}, which comes after the whole houses")
    if model := record.get("house_model"):
        raise NoRow(f"room {room} has the model {model}: it would stand inside the new house")
    today = drawn.get(room, [])
    if [drawer.name for drawer in today] != ([] if name == "old_roof" else [name]):
        raise NoRow(f"room {room} is drawn today by {', '.join(drawer.name for drawer in today) or 'old_roof'}, its shared row replaces {name}")
    if today and today[0].rooms != (room,):
        raise NoRow(f"room {room} shares its {name} with {', '.join(other for other in today[0].rooms if other != room)}: the two lists must hold the same rooms")


def buildings(rows: list[dict], forms: dict, frames: dict, records: dict, plots: Iterable[dict]) -> dict[str, Building]:
    """Every shared row by its room."""
    found: dict[str, Building] = {}
    drawn = drawers(plots) if rows else {}
    for row in rows:
        made = checked(row, forms, frames, records, drawn)
        if made.room in found:
            raise NoRow(f"room {made.room} has two shared rows")
        found[made.room] = made
    return found


def within_plot(building: Building, plan: dict) -> None:
    """Nothing of the house passes the line to a neighbour, and over a street hangs no more than a free wall and its eave."""
    half = {"west": plan["size"][0], "east": plan["size"][0], "north": plan["size"][1], "south": plan["size"][1]}
    rows = plan["placements"] + plan["miniature_ground"] + [row for part in plan.get("doors", ()) for row in part["ground"]]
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
