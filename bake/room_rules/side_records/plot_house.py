from __future__ import annotations

import collections
import itertools
import json
import os
from typing import NamedTuple

from bake.room_rules.room_facts import words
from bake.room_rules.room_facts.layout import WORLD
from bake.room_rules.side_records import house_type, kit_house
from bake.shared import code_ran
from bake.shared.common import PROJECT

LOOKS = os.path.join(PROJECT, "data", "house_kit", "plot_houses.json")
OPEN = "open"
PLOT, FITTED = "plot", "fitted"
FULL, HALF, LEVEL = 1.0, 0.5, 0.01
TOWN = "town"
MOST_ROOMS_OUTSIDE = 2
WALKED_HIP, WALKED_PLANKS = "walkhip", "walkplanks"
WALKED_ROOFS = (WALKED_HIP, WALKED_PLANKS)


class BadJoin(ValueError):
    pass


class Ground(NamedTuple):
    room: str
    frame: str
    rect: tuple
    scale: float
    floor: float


@code_ran.memo()
def table():
    with open(LOOKS, encoding="utf-8") as handle:
        return json.load(handle)


def on_open_ground(w, rooms):
    frame = w.layout.frame_of(rooms[0])
    return any(w.layout.frame_of(to) == frame and w.sky.look_sky(to) == OPEN for _room, _side, to in kit_house.exit_ways(w, rooms) if to in w.catalogue.rooms)


def in_view(w, rooms):
    held, storeys = set(rooms), {w.layout.authored_storey(room) for room in rooms}
    return any(room not in held and room in w.catalogue.rooms and w.sky.look_sky(room) == OPEN and w.layout.authored_storey(room) in storeys
               for room in w.layout.frame_rooms(w.layout.frame_of(rooms[0])))


def lies_over(w, upper, lower):
    layout = w.layout
    a, b = ((layout.of(room).get("centre"), layout.of(room).get("size", (FULL, FULL))) for room in (upper, lower))
    return bool(a[0] and b[0]) and layout.authored_storey(upper) > layout.authored_storey(lower) and \
        all(abs(a[0][axis] - b[0][axis]) < (a[1][axis] + b[1][axis]) / 2 - LEVEL for axis in (0, 1))


def roof_walk(w, over):
    return w.sky.look_sky(over) == OPEN and not w.up_a_tree(over)


def under_a_roof_walk(w, rooms):
    return any(roof_walk(w, over) and lies_over(w, over, room) for over in w.layout.frame_rooms(w.layout.frame_of(rooms[0]))
               if over in w.catalogue.rooms and over not in rooms for room in rooms)


def walked_over(w, rooms):
    return under_a_roof_walk(w, rooms) or any(roof_walk(w, to) and w.layout.frame_of(to) == w.layout.frame_of(room)
               for room in rooms for to in w.catalogue.targets(room, "up") if to in w.catalogue.rooms)


def walked_row(w, rooms):
    held = table()["walked"]
    return next((held[key] for key in (w.catalogue.keys.get(room, "") for room in rooms) if key in held), {})


def in_a_fort(w, rooms):
    return any(kit_house.says(words.room_words(w.catalogue, room)["name"].lower(), table()["forts"]) for room in rooms)


def stands_alone(w, rooms, said):
    if (walked_over(w, rooms) and not walked_row(w, rooms)) or in_a_fort(w, rooms):
        return False
    if said.type not in house_type.buildings() or not house_type.is_house(said, [w.catalogue.field(room, "terrain") for room in rooms]):
        return False
    return on_open_ground(w, rooms) or (not said.room_of and in_view(w, rooms))


def builders_of(w, rooms):
    own = kit_house.people_of(w, rooms)
    if own:
        return own
    count = collections.Counter(filter(None, (w.people.of(room) for room in w.layout.frame_rooms(w.layout.frame_of(rooms[0])))))
    return max(count, key=lambda people: (count[people], people), default="")


def plot_people(w, rooms):
    builder = builders_of(w, rooms)
    local = table().get("frame_peoples", {}).get(w.layout.frame_of(rooms[0]), {}).get("peoples", {})
    return local.get(builder, table()["peoples"].get(builder))


def slivers(w, ground):
    return any(min(w.layout.of(room).get("size", (FULL, FULL))) < HALF * min(FULL, w.layout.scale_of(room)) - LEVEL for room in ground)


def fill_one_rectangle(rects):
    low, high = ([edge(rect[axis] + rect[axis + 2] * far for rect in rects) for axis in (0, 1)] for far, edge in ((0, min), (1, max)))
    apart = all(any(a[axis] + a[axis + 2] <= b[axis] + LEVEL or b[axis] + b[axis + 2] <= a[axis] + LEVEL for axis in (0, 1)) for a, b in itertools.combinations(rects, 2))
    return apart and abs(sum(rect[2] * rect[3] for rect in rects) - (high[0] - low[0]) * (high[1] - low[1])) < LEVEL


def ground_of(w, room):
    view = w.layout.of(room)
    (x, y), (wide, deep) = view["centre"], view.get("size", (FULL, FULL))
    return Ground(room, w.layout.frame_of(room), (x - wide / 2, y - deep / 2, wide, deep), w.layout.scale_of(room), w.layout.floor(room))


def one_footing(grounds, scale=FULL):
    return all(abs(ground.scale - scale) <= LEVEL and abs(ground.floor - grounds[0].floor) <= LEVEL for ground in grounds) and fill_one_rectangle([ground.rect for ground in grounds])


def fill_one_cell(w, ground):
    grounds = [ground_of(w, room) for room in ground]
    return one_footing(grounds) and sum(one.rect[2] * one.rect[3] for one in grounds) <= FULL + LEVEL


def footing(w, ground, joined=False):
    layout = w.layout
    if joined and len(ground) > 1:
        return PLOT if one_footing([ground_of(w, room) for room in ground]) else FITTED
    if len(ground) > 1 and fill_one_cell(w, ground):
        return PLOT
    sizes = [layout.of(room).get("size", (FULL, FULL)) for room in ground]
    if any(abs(layout.scale_of(room) - FULL) > LEVEL or abs(layout.floor(room) - layout.floor(ground[0])) > LEVEL for room in ground):
        return FITTED
    if len(ground) == 1:
        return PLOT if min(sizes[0]) >= HALF else FITTED
    placed = kit_house.cells_of(w, ground)
    whole = all(abs(v - FULL) < LEVEL for size in sizes for v in size)
    return PLOT if whole and len(set(placed.values())) == len(ground) else FITTED


def left_out(w, rooms):
    leaves = table()["own_plans"].get(w.layout.frame_of(rooms[0]), {}).get("leaves", {})
    return next((leaves[key] for key in (w.catalogue.keys.get(room, "") for room in rooms) if key in leaves), {})


def joined_row(w, rooms):
    keys = {w.catalogue.keys.get(room, "") for room in rooms}
    return next((row for row in table()["joined"]["houses"] if keys & set(row["rooms"])), {})


def rooms_of_join(row, ids, ground_at, icon_of):
    if any(key not in ids for key in row["rooms"]) or len(set(row["rooms"])) < 2 or not row.get("source") or not row.get("why"):
        raise BadJoin("a joined house names two rooms or more of the map, its source and its reason: %s" % row)
    grounds = [ground_at(ids[key]) for key in row["rooms"]]
    named, frames, most = [ground.room for ground in grounds], {ground.frame for ground in grounds}, table()["joined"]["most_cells"]
    if len(frames) != 1 or WORLD in frames:
        raise BadJoin("the rooms %s stand in no one place" % ", ".join(named))
    town = icon_of(*frames) == TOWN
    if not town and len(named) > MOST_ROOMS_OUTSIDE:
        raise BadJoin("the rooms %s are joined outside a town: a house of three rooms or more is shown to the user first" % ", ".join(named))
    if sum(ground.rect[2] * ground.rect[3] for ground in grounds) > most + LEVEL:
        raise BadJoin("the rooms %s joined cover more than %s cells" % (", ".join(named), most))
    if not one_footing(grounds, FULL if town else min(FULL, grounds[0].scale)):
        raise BadJoin("the rooms %s do not fill one rectangle at %s on one floor" % (", ".join(named), "full scale" if town else "one scale"))
    return named


def joined_rooms(w, row):
    named = rooms_of_join(row, w.catalogue.ids, lambda room: ground_of(w, room), lambda frame: w.layout.space(frame).get("icon"))
    return [*named, *dict.fromkeys(other for room in named for other in w.layout.house(room) if other not in named)]


def own_rooms(w, rooms):
    if not rooms:
        return rooms
    row = joined_row(w, rooms)
    if row:
        return joined_rooms(w, row)
    named = left_out(w, rooms).get("rooms")
    return [room for room in rooms if w.catalogue.keys.get(room, "") in named] if named else rooms


def asked(w, rooms):
    rooms = own_rooms(w, rooms)
    if not rooms or w.layout.frame_of(rooms[0]) == WORLD or (w.layout.frame_of(rooms[0]) in table()["own_plans"] and not (left_out(w, rooms) or joined_row(w, rooms))):
        return {}
    if plot_people(w, rooms) is None:
        return {}
    if any(w.catalogue.keys.get(room, "") in table()["waits"] for room in rooms):
        return {}
    said = kit_house.told_by(w, rooms)
    if said.type not in {*table()["types"], house_type.RUIN} or not stands_alone(w, rooms, said):
        return {}
    ways = [way for way in kit_house.exit_ways(w, rooms) if way[2] in w.catalogue.rooms]
    record, entrance, _front = legend_home(w, rooms)
    if record:
        home = set(w.layout.frame_rooms(w.layout.frame_of(entrance)))
        ways = [way for way in ways if way[2] not in home]
    ground = kit_house.ground_rooms(w, rooms, ways)
    if slivers(w, ground):
        return {}
    return {"footing": footing(w, ground, bool(joined_row(w, rooms))) if said.type in table()["types"] else FITTED, "rooms": ground, "ways": [way for way in ways if way[0] in ground]}


def stacked(w, rooms, ground):
    storey = w.layout.authored_storey
    over = [room for room in rooms if storey(room) > storey(ground[0]) and w.sky.look_sky(room) != OPEN]
    lived = [room for room in over if not kit_house.says(words.room_words(w.catalogue, room)["name"].lower(), table()["roof_rooms"])]
    return 1 + len({storey(room) for room in lived})


def trade_of(w, rooms, kind):
    named = " ".join(words.room_words(w.catalogue, room)["name"].lower() for room in rooms)
    return next((emblem for emblem, said in table()["trades"].items() if kind == "shop" and kit_house.says(named, said)), table()["types"][kind].get("sign", ""))


def fronts_of(w, rooms, kind, ways):
    held = table()["types"][kind]
    gable = left_out(w, rooms).get("gable")
    out = [way for way in ways if w.sky.look_sky(way[2]) == OPEN]
    if gable:
        return [{"room": rooms[0], "side": gable, "board": "", "wall": True}]
    if not held.get("gable_front") or not out:
        return []
    facing = w.layout.house_facing(rooms[0])
    shut = {(w.resolve(one).get("materials") or {}).get("state") for one in rooms} & set(table()["shut"])
    hides = table()["signed"] + table()["unmarked"]
    return [{"room": room, "side": side, "board": trade_of(w, rooms, kind) if not shut and not kit_house.says(kit_house.said_by(w, to), hides) else ""}
            for room, side, to in sorted(out, key=lambda way: way[:2] != (facing.get("room"), facing.get("dir")))]


def legend_record(w, frame):
    if not frame or frame == WORLD or not hasattr(w.layout, "space"):
        return {}
    record = w.layout.space(frame)
    return record if record and record.get("legend_house") else {}


def record_front(record):
    return str(record.get("front_to", "")), str(record.get("front", ""))


def legend_home(w, rooms):
    for room in rooms:
        record = legend_record(w, w.layout.frame_of(room))
        if not record:
            continue
        entrance, front = record_front(record)
        if entrance in rooms:
            return record, entrance, front
    return {}, "", ""


def legend_setup(w, rooms):
    record, entrance, front = legend_home(w, rooms)
    if not record or not w.encloses(entrance):
        return None
    parent = w.layout.frame_of(front) if front else str(record.get("parent", WORLD))
    town = table()["towns"].get(parent)
    return (record, town) if town else None


def legend_part(w, rooms, setup):
    record, town = setup
    _record, entrance, front = legend_home(w, rooms)
    ground = [entrance]
    home = w.layout.frame_rooms(w.layout.frame_of(entrance))
    said = kit_house.told_by(w, ground)
    if bool(record.get("legend_garden", False)):
        return {}
    kind = "barn" if said.type == "barn" else "house"
    built_kind = "barn" if kind == "barn" else "farmhouse"
    people = builders_of(w, ground)
    if people not in table()["peoples"] and front in w.catalogue.rooms:
        people = builders_of(w, [front])
    if people not in table()["peoples"]:
        return {}
    ways = [way for way in kit_house.exit_ways(w, ground) if way[2] in w.catalogue.rooms and way[2] not in home]
    read = {fact for room in ground for fact, value in (w.resolve(room).get("materials") or {}).items() if value}
    wall = table()["types"][kind].get("wall") or ("walls" not in read and town.get("wall")) or kit_house.wall_of(w, ground, built_kind)
    state = ("state" not in read and town.get("state")) or kit_house.state_of(w, ground, built_kind)
    roof = kit_house.roof_over(w, ground)
    frame = w.layout.frame_of(ground[0])
    return {"rooms": ground, "over_or_under": [], "kind": kind, "wall": table()["dresses"][people].get("walls", {}).get(wall, wall),
            "state": state, "people": people, "storeys": max(stacked(w, home, ground), town.get("storeys", 1)), "key": w.catalogue.keys[ground[0]],
            "fronts": fronts_of(w, ground, kind, ways),
            "windowless": [room for room in ground if kit_house.says(kit_house.said_by(w, room), table()["windowless"])],
            "legend": {"frame": frame, "inside": [room for room in w.layout.frame_rooms(frame) if room not in ground]},
            **({"roof": roof} if roof in (kit_house.HOLED, kit_house.HALF) else {})}


def plot_part(w, rooms, found):
    ground = sorted(found["rooms"], key=lambda room: (len(room), room))
    kind = kit_house.kind_of(w, rooms, [])
    said = kit_house.told_by(w, rooms)
    people = plot_people(w, rooms)
    town = table()["towns"].get(w.layout.frame_of(rooms[0]), {})
    read = {fact for room in ground for fact, value in (w.resolve(room).get("materials") or {}).items() if value}
    wall = table()["types"][said.type].get("wall") or ("walls" not in read and town.get("wall")) or kit_house.wall_of(w, ground, kind)
    state = ("state" not in read and town.get("state")) or kit_house.state_of(w, ground, kind)
    roof = walked_row(w, rooms).get("roof") or kit_house.roof_over(w, rooms)
    return {"rooms": ground, "over_or_under": [room for room in rooms if room not in ground], "kind": said.type, "wall": table()["dresses"][people].get("walls", {}).get(wall, wall), "state": state,
            "people": people, "storeys": max(stacked(w, rooms, ground), town.get("storeys", 1)), "key": w.catalogue.keys[ground[0]], "fronts": fronts_of(w, rooms, said.type, found["ways"]),
            "windowless": [room for room in ground if kit_house.says(kit_house.said_by(w, room), table()["windowless"])],
            **({"roof": roof} if roof in (kit_house.HOLED, kit_house.HALF, *WALKED_ROOFS) else {}),
            **({"joined": True} if joined_row(w, rooms) else {})}


def part(w, rooms):
    setup = legend_setup(w, rooms)
    if setup:
        _record, entrance, _front = legend_home(w, rooms)
        frame = w.layout.frame_of(entrance)
        ordinary = own_rooms(w, [entrance])
        found = asked(w, ordinary)
        made = plot_part(w, ordinary, found) if found.get("footing") == PLOT else legend_part(w, [entrance], setup)
        if not made:
            return {}
        made["rooms"] = [entrance]
        made["over_or_under"] = []
        made["legend"] = {"frame": frame, "inside": [room for room in w.layout.frame_rooms(frame) if room != entrance]}
        return made
    rooms = own_rooms(w, rooms)
    found = asked(w, rooms)
    return plot_part(w, rooms, found) if found.get("footing") == PLOT else {}
