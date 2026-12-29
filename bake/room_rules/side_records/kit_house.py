"""The house built of kit parts that stands over a building's rooms where no made model has a doorway on every side they have a way out
(fact house.kit_design): its type, walls and state come from the rooms' names and readings through data/house_kit/plain_houses.json, its
doorways from the ways out. A design is its name; tools/house_lab/plain_houses.py builds the file of that name."""
from __future__ import annotations

import collections
import json
import os
import re
from dataclasses import dataclass, field, replace

from bake.room_rules import model_doors
from bake.room_rules.room_facts import sky as room_sky
from bake.room_rules.room_facts import words
from bake.room_rules.room_facts.layout import WORLD
from bake.room_rules.side_records import house_type
from bake.shared import code_ran
from bake.shared.common import PROJECT

FOLDER = "res://data/house_kit/plain/"
KINDS = os.path.join(PROJECT, "data", "house_kit", "plain_houses.json")
FACES = ("front", "back", "right", "left")
STEPS = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}
RUIN_NAMES = ("ruin", "ruins", "ruined", "roofless")
STATES = ("kept", "old", "ramshackle", "roofed", "cottage")
RUIN_UNDER_A_ROOF = STATES[3]
GAP, AIRY, BLIND, HEARTH, FALLEN = "_open", "airy", "blind", "hearth", "no_"
FACE_SIDES = {"front": "south", "back": "north", "right": "east", "left": "west"}
WHOLE, HOLED, HALF, GONE = ROOF_STATES = ("whole", "holed", "half", "gone")
UNKNOWN = "unknown"
BROKEN = {HOLED: "kit_house.ROOF_HOLED", HALF: "kit_house.ROOF_HALF", GONE: "kit_house.ROOF_GONE"}


@code_ran.memo()
def kinds():
    with open(KINDS, encoding="utf-8") as handle:
        return json.load(handle)


@dataclass(frozen=True)
class Design:
    kind: str
    wall: str
    state: str
    cells: dict
    gaps: frozenset = field(default_factory=frozenset)
    airy: frozenset = field(default_factory=frozenset)
    blind: frozenset = field(default_factory=frozenset)
    hearth: frozenset = field(default_factory=frozenset)
    fallen: frozenset = field(default_factory=frozenset)

    @property
    def old(self):
        return self.state != "kept"

    @property
    def name(self):
        held = [".".join(["%d.%d" % cell, *([AIRY] if cell in self.airy else []), *([BLIND] if cell in self.blind else []), *([HEARTH] if cell in self.hearth else []),
                          *(FALLEN + f for f in FACES if (cell, f) in self.fallen),
                          *(f + (GAP if (cell, f) in self.gaps else "") for f in FACES if f in faces)])
                for cell, faces in sorted(self.cells.items())]
        return "-".join([self.kind, self.wall, self.state, *held])

    @classmethod
    def read(cls, name):
        kind, wall, state, *held = name.split("-")
        cells, gaps, airy, blind, hearth, fallen = {}, set(), set(), set(), set(), set()
        for word in held:
            x, z, *faces = word.split(".")
            cell = (int(x), int(z))
            airy |= {cell} if AIRY in faces else set()
            blind |= {cell} if BLIND in faces else set()
            hearth |= {cell} if HEARTH in faces else set()
            gaps |= {(cell, face.removesuffix(GAP)) for face in faces if face.endswith(GAP)}
            fallen |= {(cell, face.removeprefix(FALLEN)) for face in faces if face.startswith(FALLEN)}
            cells[cell] = tuple(face.removesuffix(GAP) for face in faces if face not in (AIRY, BLIND, HEARTH) and not face.startswith(FALLEN))
        return cls(kind, wall, state, cells, frozenset(gaps), frozenset(airy), frozenset(blind), frozenset(hearth), frozenset(fallen))

    def spread(self):
        return max(x for x, _ in self.cells) + 1, max(z for _, z in self.cells) + 1

    def ridge(self):
        wide, deep = self.spread()
        if wide == deep:
            return {"across": "x", "deep": "z"}[kinds()["types"][self.kind]["ridge"]]
        return "x" if wide > deep else "z"


def of_this_roof(sentence, earlier, found):
    before = sentence[:found.start()]
    if words.rx("kit_house.ROOF_NEGATED").search(re.split(r"[,;:]|\b(?:as|because|since)\b", before)[-1]):
        return False
    if words.rx("kit_house.ROOF_UNDER").search(before) or words.rx("kit_house.ROOF_ELSEWHERE").search(before):
        return False
    return words.rx("kit_house.ROOF_ELSEWHERE").search(earlier) is None or words.rx("kit_house.ROOF_HERE").search(sentence) is not None


def roof_in(sentence, earlier):
    for state, pattern in BROKEN.items():
        if state == HOLED and words.rx("kit_house.ROOF_VENT").search(sentence):
            continue
        if any(of_this_roof(sentence, earlier, found) for found in words.rx(pattern).finditer(sentence)):
            return state
    return WHOLE


def roof_told(name, description):
    if words.rx("kit_house.ROOF_OUTSIDE").search(name.lower()):
        return WHOLE
    sentences = house_type.SENTENCE.split(" ".join(description.lower().split()))
    return worst(roof_in(sentence, earlier) for earlier, sentence in zip(["", *sentences], sentences, strict=False))


def worst(states):
    return max(states, key=ROOF_STATES.index, default=WHOLE)


def roof_state(w, room):
    by_hand = w.resolve(room).get("roof_state")
    if by_hand and by_hand != UNKNOWN:
        return by_hand
    if w.sky.look_sky(room) != room_sky.ROOFED:
        return WHOLE
    said = words.room_words(w.catalogue, room)
    told = roof_told(said["name"], said["description"])
    row = w.resolve(room).get("house_words")
    return row.get("roof", told) if told == WHOLE and row else told


def roof_fact(w, room):
    if w.sky.sky(room) != room_sky.ROOFED or w.sky.look_sky(room) != room_sky.ROOFED:
        return ""
    by_hand = w.resolve(room).get("roof_state")
    if by_hand == UNKNOWN:
        return ""
    state = roof_state(w, room)
    if state == WHOLE and not by_hand and named_ruin(w, [room]):
        return ""
    return state


def roof_open_side(w, room):
    by_hand = w.resolve(room).get("roof_open_side")
    if by_hand:
        return by_hand
    said = words.room_words(w.catalogue, room)
    if roof_fact(w, room) != HALF or words.rx("kit_house.ROOF_OUTSIDE").search(said["name"].lower()):
        return ""
    sentences = house_type.SENTENCE.split(" ".join(said["description"].lower().split()))
    sides = {found.group("a") or found.group("b") for sentence in sentences for found in words.rx("kit_house.ROOF_SIDE").finditer(sentence)}
    return sides.pop() if len(sides) == 1 else ""


def fallen_slopes(w, design, cell_of, front_side):
    if design.kind != house_type.RUIN or design.state != RUIN_UNDER_A_ROOF:
        return design
    slopes = ("right", "left") if design.ridge() == "z" else ("front", "back")
    open_sides = ((room, roof_open_side(w, room)) for room in cell_of)
    faces = ((cell_of[room], model_doors.model_face(front_side, side)) for room, side in open_sides if side)
    return replace(design, fallen=frozenset((cell, face) for cell, face in faces if face in slopes))


def roof_over(w, rooms):
    return worst(roof_state(w, room) for room in rooms if room in w.catalogue.rooms)


def named_ruin(w, rooms):
    return any(words.names_word(words.room_words(w.catalogue, room)["name"].lower(), RUIN_NAMES) or roof_state(w, room) == GONE
               for room in rooms if room in w.catalogue.rooms)


def exit_ways(w, rooms):
    held = set(rooms)
    out = []
    for room in rooms:
        if room not in w.catalogue.rooms:
            continue
        for direction in model_doors.SIDES:
            targets = w.catalogue.targets(room, direction)
            if targets and not set(targets) <= held:
                out.append((room, direction, sorted(set(targets) - held, key=lambda t: (len(t), t))[0]))
    return sorted(out, key=lambda way: (len(way[0]), way[0], model_doors.SIDES.index(way[1])))


def ground_rooms(w, rooms, ways):
    storey = w.layout.authored_storey
    out = [(w.sky.look_sky(to) != "open", storey(room) != storey(to), storey(room)) for room, _direction, to in ways if to in w.catalogue.rooms]
    level = min(out)[2] if out else min((storey(room) for room in rooms), default=0)
    return [room for room in rooms if storey(room) == level]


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


def said_by(w, room):
    return words.room_words(w.catalogue, room)["description"].lower()


def says(text, phrases):
    return any(re.search(r"\b%s\b" % phrase, text) for phrase in phrases)


def told_by(w, rooms):
    texts = [words.room_words(w.catalogue, room) for room in rooms]
    return house_type.type_of([(text["name"], text["description"]) for text in texts], named_ruin(w, rooms), [w.catalogue.keys.get(room, "") for room in rooms])


def kind_of(w, rooms, looks, people=""):
    table = kinds()
    said = next((kind for kind, phrases in table["said_kinds"].items() if any(says(said_by(w, room), phrases) for room in rooms)), "")
    told = house_type.kind_of(told_by(w, rooms))
    if told == house_type.RUIN:
        return told
    kind = said or told or next((table["looks"][look] for look in looks if look in table["looks"]), "")
    return table["peoples"].get(people, {}).get(kind, kind)


def people_of(w, rooms):
    layout, own = w.layout, w.people.of(rooms[0])
    frame = layout.frame_of(rooms[0])
    if frame == WORLD:
        return own
    count = collections.Counter(w.people.of(room) for room in layout.frame_rooms(frame) if w.people.kit_culture(room) == w.people.kit_culture(rooms[0]))
    return max(count, key=lambda people: (count[people], people), default=own)


def wall_of(w, rooms, kind):
    table = kinds()
    said = " ".join(said_by(w, room) for room in rooms)
    own = table["types"][kind].get("wall") or table["people_walls"].get(people_of(w, rooms)) or table["own_walls"][kind]
    if table["types"][kind].get("one_wall"):
        return own
    for word, wall in table["said_walls"].items():
        if says(said, [word]):
            return wall
    read = [(w.resolve(room).get("materials") or {}).get("walls") for room in rooms]
    return next((table["read_walls"][wall] for wall in read if wall in table["read_walls"]), own)


def falling_named(name, said):
    table = kinds()["ramshackle"]
    parts = r"\b(?:%s)\b" % "|".join(table["house"])
    return says(name.lower(), table["names"] + table["words"]) or any(
        re.search(parts, each) and says(each, table["words"]) for each in re.split(r"[.;:!?]", said.lower()))


def falling_down(w, room):
    return falling_named(words.room_words(w.catalogue, room)["name"], said_by(w, room))


def name_says_old(w, room):
    return old_named(words.room_words(w.catalogue, room)["name"])


def old_named(name):
    return says(name.lower(), kinds()["ramshackle"]["words"] + kinds()["old_names"])


def state_named(kind, read, named_old, falling):
    table = kinds()
    if not any(state in table["old_states"] or (not state and named_old[room]) for room, state in read.items()):
        return "kept"
    return "ramshackle" if table["types"][kind].get("ramshackle") and any(falling[room] for room in read) else "old"


def state_of(w, rooms, kind):
    table = kinds()
    if kind == "ruin":
        return "roofed" if roof_over(w, rooms) == HALF or any(says(said_by(w, room), table["roof_there"]) for room in rooms) else "old"
    read = {room: (w.resolve(room).get("materials") or {}).get("state") for room in rooms}
    return state_named(kind, read, {room: name_says_old(w, room) for room in rooms}, {room: falling_down(w, room) for room in rooms})


def shuts(w, room, side, to):
    back = model_doors.BACK[side]
    return any("DOOR" in w.catalogue.exits_of(at).get(way, {}).get("flags", ()) for at, way in ((room, side), (to, back)))


def design_of(w, rooms, looks, front, ways, people=""):
    kind = kind_of(w, rooms, looks, people)
    placed = cells_of(w, rooms)
    if not kind or (front.get("room"), front.get("dir")) not in {way[:2] for way in ways} or len(placed) != len(rooms) or len(set(placed.values())) != len(rooms):
        return None
    at = {room: turned(cell, front["dir"]) for room, cell in placed.items()}
    west, south = min(x for x, _ in at.values()), min(y for _, y in at.values())
    cell_of = {room: (x - west, y - south) for room, (x, y) in at.items()}
    out, gaps = {cell_of[room]: [] for room in rooms}, set()
    for room, side, to in ways:
        face = model_doors.model_face(front["dir"], side)
        out[cell_of[room]].append(face)
        if kinds()["types"][kind].get("broken_ways") and not shuts(w, room, side, to):
            gaps.add((cell_of[room], face))
    airy = {cell_of[room] for room in rooms if kind == "shed" and says(said_by(w, room), kinds()["said_airy"])}
    cells = {cell: tuple(f for f in FACES if f in faces) for cell, faces in out.items()}
    design = Design(kind, wall_of(w, rooms, kind), state_of(w, rooms, kind), cells, frozenset(gaps), frozenset(airy))
    return fallen_slopes(w, design, cell_of, front["dir"])


class NotBuilt(ValueError):
    def __init__(self, design):
        super().__init__("no kit house of the design %s: python3 tools/house_lab/plain_houses.py %s; python3 tools/model_doors.py" % (design, design))
        self.design = design


def file_of(design):
    path = FOLDER + design.name + ".json"
    if not model_doors.standing_house(path):
        raise NotBuilt(design.name)
    return path
