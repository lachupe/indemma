"""The house built of kit parts that stands over a building's rooms where no made model has a doorway on every side they have a way out
(fact house.kit_design): its type, walls and state come from the rooms' names and readings through data/house_kit/plain_houses.json, its
doorways from the ways out. A design is its name; tools/house_lab/plain_houses.py builds the file of that name."""
from __future__ import annotations

import json
import os
import re
from dataclasses import dataclass

from bake.room_rules import model_doors
from bake.room_rules.room_facts import words
from bake.shared import code_ran
from bake.shared.common import PROJECT

FOLDER = "res://data/house_kit/plain/"
KINDS = os.path.join(PROJECT, "data", "house_kit", "plain_houses.json")
FACES = ("front", "back", "right", "left")
STEPS = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}
RUIN_NAMES = ("ruin", "ruins", "ruined", "roofless")


@code_ran.memo()
def kinds():
    with open(KINDS, encoding="utf-8") as handle:
        return json.load(handle)


@dataclass(frozen=True)
class Design:
    kind: str
    wall: str
    old: bool
    cells: dict

    @property
    def name(self):
        held = ["%d.%d%s" % (x, z, "".join("." + f for f in FACES if f in faces)) for (x, z), faces in sorted(self.cells.items())]
        return "-".join([self.kind, self.wall, "old" if self.old else "kept", *held])

    @classmethod
    def read(cls, name):
        kind, wall, state, *held = name.split("-")
        cells = {}
        for word in held:
            x, z, *faces = word.split(".")
            cells[(int(x), int(z))] = tuple(faces)
        return cls(kind, wall, state == "old", cells)

    def spread(self):
        return max(x for x, _ in self.cells) + 1, max(z for _, z in self.cells) + 1


def named_ruin(w, rooms):
    return any(words.names_word(words.room_words(w.catalogue, room)["name"].lower(), RUIN_NAMES) for room in rooms if room in w.catalogue.rooms)


def cells_of(w, rooms):
    found, queue = {rooms[0]: (0, 0)}, [rooms[0]]
    while queue:
        at = queue.pop(0)
        for direction, (dx, dy) in STEPS.items():
            for nxt in w.catalogue.targets(at, direction):
                if nxt in rooms and nxt not in found:
                    found[nxt] = (found[at][0] + dx, found[at][1] + dy)
                    queue.append(nxt)
    return found


def turned(cell, front_side):
    x, y = cell
    for _ in range((model_doors.SIDES.index(front_side) - model_doors.SIDES.index("south")) % 4):
        x, y = -y, x
    return x, y


def kind_of(w, rooms, looks, named):
    table = kinds()
    if named_ruin(w, rooms):
        return "ruin"
    return table["names"].get(named) or next((table["looks"][look] for look in looks if look in table["looks"]), "")


def wall_of(w, rooms, kind):
    table = kinds()
    said = " ".join(words.room_words(w.catalogue, room)["description"].lower() for room in rooms)
    own = table["types"][kind].get("wall", table["own_walls"][kind])
    for word, wall in table["said_walls"].items():
        if re.search(r"\b%s\b" % word, said):
            return wall
    read = [(w.resolve(room).get("materials") or {}).get("walls") for room in rooms]
    return next((table["read_walls"][wall] for wall in read if wall in table["read_walls"]), own)


def design_of(w, rooms, looks, named, front, ways):
    kind = kind_of(w, rooms, looks, named)
    placed = cells_of(w, rooms)
    if not kind or (front.get("room"), front.get("dir")) not in {way[:2] for way in ways} or len(placed) != len(rooms) or len(set(placed.values())) != len(rooms):
        return None
    at = {room: turned(cell, front["dir"]) for room, cell in placed.items()}
    west, south = min(x for x, _ in at.values()), min(y for _, y in at.values())
    out = {at[room]: [] for room in rooms}
    for room, side, _to in ways:
        out[at[room]].append(model_doors.model_face(front["dir"], side))
    states = {(w.resolve(room).get("materials") or {}).get("state") for room in rooms}
    cells = {(x - west, y - south): tuple(f for f in FACES if f in faces) for (x, y), faces in out.items()}
    return Design(kind, wall_of(w, rooms, kind), bool(states & set(kinds()["old_states"])), cells)


class NotBuilt(ValueError):
    pass


def file_of(design):
    path = FOLDER + design.name + ".json"
    if not model_doors.standing_house(path):
        raise NotBuilt("no kit house of the design %s: python3 tools/house_lab/plain_houses.py %s; python3 tools/model_doors.py" % (design.name, design.name))
    return path
