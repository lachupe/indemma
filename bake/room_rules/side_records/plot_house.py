from __future__ import annotations

import json
import os

from bake.room_rules.room_facts import words
from bake.room_rules.side_records import house_type, kit_house
from bake.shared import code_ran
from bake.shared.common import PROJECT

LOOKS = os.path.join(PROJECT, "data", "house_kit", "plot_houses.json")
OPEN = "open"
PLOT, FITTED = "plot", "fitted"
FULL, HALF, LEVEL = 1.0, 0.5, 0.01


@code_ran.memo()
def table():
    with open(LOOKS, encoding="utf-8") as handle:
        return json.load(handle)


def on_open_ground(w, rooms):
    frame = w.layout.frame_of(rooms[0])
    return any(w.layout.frame_of(to) == frame and w.sky.look_sky(to) == OPEN for _room, _side, to in kit_house.exit_ways(w, rooms) if to in w.catalogue.rooms)


def in_view(w, rooms):
    held = set(rooms)
    return any(room not in held and room in w.catalogue.rooms and w.sky.look_sky(room) == OPEN for room in w.layout.frame_rooms(w.layout.frame_of(rooms[0])))


def walked_over(w, rooms):
    return any(w.sky.look_sky(to) == OPEN and w.layout.frame_of(to) == w.layout.frame_of(room)
               for room in rooms for to in w.catalogue.targets(room, "up") if to in w.catalogue.rooms)


def stands_alone(w, rooms, said):
    if walked_over(w, rooms):
        return False
    if said.type not in house_type.buildings() or not house_type.is_house(said, [w.catalogue.field(room, "terrain") for room in rooms]):
        return False
    return on_open_ground(w, rooms) or (not said.room_of and in_view(w, rooms))


def footing(w, ground):
    layout = w.layout
    sizes = [layout.of(room).get("size", (FULL, FULL)) for room in ground]
    if any(abs(layout.scale_of(room) - FULL) > LEVEL or abs(layout.floor(room) - layout.floor(ground[0])) > LEVEL for room in ground):
        return FITTED
    if len(ground) == 1:
        return PLOT if min(sizes[0]) >= HALF else FITTED
    placed = kit_house.cells_of(w, ground)
    whole = all(abs(v - FULL) < LEVEL for size in sizes for v in size)
    return PLOT if whole and len(set(placed.values())) == len(ground) else FITTED


def asked(w, rooms):
    if not rooms or w.layout.frame_of(rooms[0]) not in table()["frames"] or kit_house.people_of(w, rooms) not in table()["peoples"]:
        return {}
    said = kit_house.told_by(w, rooms)
    if not stands_alone(w, rooms, said):
        return {}
    ways = [way for way in kit_house.exit_ways(w, rooms) if way[2] in w.catalogue.rooms]
    ground = kit_house.ground_rooms(w, rooms, ways)
    return {"footing": footing(w, ground) if said.type in table()["types"] else FITTED, "rooms": ground, "ways": [way for way in ways if way[0] in ground]}


def stacked(w, rooms, ground):
    base = w.layout.storey_of(ground[0])
    over = [room for room in rooms if w.layout.storey_of(room) > base and w.sky.look_sky(room) != OPEN]
    lived = [room for room in over if not kit_house.says(words.room_words(w.catalogue, room)["name"], table()["roof_rooms"])]
    return 1 + len({w.layout.storey_of(room) for room in lived})


def part(w, rooms):
    found = asked(w, rooms)
    if found.get("footing") != PLOT:
        return {}
    ground = sorted(found["rooms"], key=lambda room: (len(room), room))
    kind = kit_house.kind_of(w, ground, [])
    said = kit_house.told_by(w, rooms)
    own = table()["types"][said.type].get("wall")
    return {"rooms": ground, "kind": said.type, "wall": own or kit_house.wall_of(w, ground, kind), "state": kit_house.state_of(w, ground, kind),
            "people": table()["peoples"][kit_house.people_of(w, ground)], "storeys": stacked(w, rooms, ground), "key": w.catalogue.keys[ground[0]]}
