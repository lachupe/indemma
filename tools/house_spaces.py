#!/usr/bin/env python3
"""FEAT.271: the rule that makes free-standing buildings instances, written as a place_by_hand spec (docs/tasks/houses/plan.md).

    python3 tools/house_spaces.py [--out=tools/place_by_hand/houses.json]       then: tools/place_by_hand.py apply THAT_FILE, then this again with --removals

Each building of the pilot and of the WAVES: its rooms become one space drawn as an instance, entered by its main way in (a dry compass way from outside:
a road, then a path, then the lowest floor), with one outside model standing on that way's side line. The bake's building_fronts lays
the pad at that way's floor, never a height-solve node. The model is picked by kind and its longest side is SHARE of a room."""
from __future__ import annotations

import argparse
import gzip
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]

import gem_spec  # noqa: E402

from bake.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home)
PILOT = {"11344", "11230", "11331", "11360", "11394", "11404"}       # wave 0
WAVES = ("shire", 1, 2, 3)                                                   # THE SCOPE LINE: the waves written besides the pilot; 3 added 2026-11-28 (the user: "land the pads fixes")
WAVE_DATA = os.path.join(HERE, "place_by_hand", "house_waves.json")  # each building's place, type and seat (tools/house_waves.py, its dry run)
SHIRE_DATA = os.path.join(HERE, "place_by_hand", "house_shire.json")  # the Shire wave's rows, each with its model to swap
SHARE = {"hut": 0.45, "cabin": 0.45, "boat": 0.65, "cottage": 0.55, "house": 0.65, "farm": 0.7, "barn": 0.7, "mill": 0.7, "hall": 0.8, "temple": 0.8}
MODELS = {"mill": "Old_Mill", "cabin": "Small_Cabin", "cottage": "Cosy_Hut", "boat": "Boat_House", "barn": "Barn", "farm": "Farmhouse"}
MODELS = {kind: "res://assets/props/meshy-houses/%s.glb" % name for kind, name in MODELS.items()}
KIND_WORDS = (("mill", "mill"), ("barn", "barn"), ("farm", "farm"), ("cosy", "cottage"), ("cottage", "cottage"), ("cabin", "cabin"), ("hut", "hut"),
              ("boat", "boat"), ("house", "house"))
WET = {"WATER", "RAPIDS", "UNDERWATER", "SHALLOW"}
SPACE_OF = {"11344": "space:an-old-mill"}                            # a building the rules already hold as a space keeps its id
OUTSIDE_PROP = {"mill": "watermill"}                                 # a prop that drew the building itself from its doorstep
COMPASS = ("north", "east", "south", "west")


def kind_of(name):
    """The building type of a room's name (KIND_WORDS, first match), "house" where no word says."""
    low = name.lower()
    return next((kind for word, kind in KIND_WORDS if word in low), "house")


def size_of(kind, direction):
    """The layout's claim on the land in cells on the frame's [x, y] for a way going `direction` (a portal `size` with `claim`): the model's
    longest side at its kind's SHARE of a room, its own proportions kept. Only the layout reads it (where the house stands and what it leaves
    its neighbours); the drawn model is the near rule's (bake/building_size.py, FIX.797 slice 2), never this."""
    size = gem_spec.measure(os.path.join(ROOT, MODELS[kind].replace("res://", "")))["size"]
    scale = SHARE[kind] / max(size)
    across, deep = round(size[0] * scale, 3), round(size[1] * scale, 3)
    return [across, deep] if direction in ("north", "south") else [deep, across]


def main_way(room, rooms, floor):
    """The (outside room, its direction) of `room`'s main way in: dry, compass; a road, then a path, then the lowest floor. None if none."""
    ways = []
    for out, row in rooms.items():
        if out == room or str(row["terrain"]).upper() in WET:
            continue
        for direction, targets, _flags in row["exits"]:
            if direction in COMPASS and room in targets:
                terrain = str(row["terrain"]).upper()
                ways.append((0 if terrain == "ROAD" else 1 if terrain == "PATH" else 2, floor.get(out, 0.0), out, direction))
    return min(ways)[2:] if ways else None


def ways_in(members, rooms):
    """Every (outside room, its direction) with a compass exit into one of `members`, wet or dry."""
    inside = set(members)
    return [(out, direction) for out, row in rooms.items() if out not in inside for direction, targets, _flags in row["exits"]
            if direction in COMPASS and inside & set(targets)]


def main_way_of(members, rooms, floor):
    """main_way() of a building of several rooms: the best of its rooms' ways in from outside it."""
    inside = set(members)
    ways = []
    for out, direction in ways_in(members, rooms):
        terrain = str(rooms[out]["terrain"]).upper()
        if terrain not in WET:
            ways.append((0 if terrain == "ROAD" else 1 if terrain == "PATH" else 2, floor.get(out, 0.0), out, direction))
    return min(ways)[2:] if ways and inside else None


def wave_line(row):
    """The hand line of a proposed row of tools/place_by_hand/house_waves.json (only its fields: exits and readings are not touched)."""
    front = "map:" + row["front"]
    # the layout's claim (`claim`): where the house stands and what it leaves its neighbours; the drawn model is the bake's near rule's
    # (bake/building_size.py, FIX.797 slice 2). Without it the layout laid whole cells and pushed its neighbours (w7: 118427 W, 13420 N)
    portal = {"size": row["size"] if row["front"].split()[1] in ("north", "south") else row["size"][::-1], "claim": True}
    if row["seat"]["how"] != "as it stands":
        portal["at"] = row["seat"]["at"]
    icon = row.get("icon") or ("hut" if row["type"] in ("Small_Cabin", "Hut_Round", "Small_Shed", "Ruined_Cabin", "Treehouse", "Hobbit_Hole", "Hobbit_Overgrown") else "house")
    line = {"display": row["display"], "house_model": True, "front": front, "icon": icon, "portals": {front: portal},
            "evidence": "FEAT.271 wave %s, by rule (tools/house_waves.py): %s %s is a %s outside on a level pad at its main way's floor (%s), its inside %s" % (
                row["wave"], row["rooms"][0], row["name"], row["type"], row["seat"]["how"], "an instance" if row["display"] == "instance" else "a miniature")}
    # No `model`: the way-in's model is the one chooser's (DoorLook.entrance_model(), facts.json wayin.look) and the bake's pick of its
    # look (bake/entrance_fronts.py), as a tower's is the bake's (FIX.797 step 3a; a model this tool wrote beat the chooser on 111 fronts).
    if row.get("under"):
        line["house_under"] = True      # its cellar keeps the place under the house the rules gave it (bake/house_solve.py stand_under())
    if row.get("apart"):
        line["house_apart"] = True      # a place of its own before it took a model: its rooms stay out of the land's solve (bake/house_solve.py held())
    if not row["space"].startswith("space:house-"):
        return row["space"], line
    line.update(name=row["name"], rooms=["map:" + r for r in row["rooms"]])
    return row["space"], line


def wave_lines(waves):
    """{space id: hand line} of the proposed, instance rows of `waves`."""
    if not waves:
        return {}
    rows = []
    for path in (WAVE_DATA, SHIRE_DATA):
        with open(path, encoding="utf-8") as handle:
            rows += json.load(handle)["rows"]
    return dict(wave_line(r) for r in rows if r["wave"] in waves and r["status"] == "proposed" and r["display"] == "instance")


def in_place_rows():
    """The rows of both wave files drawn where they stand (status `in place`): their model goes on the rooms' own hand line (write_in_place())."""
    rows = []
    for path in (WAVE_DATA, SHIRE_DATA):
        with open(path, encoding="utf-8") as handle:
            rows += [r for r in json.load(handle)["rows"] if r["status"] == "in place"]
    return rows


def moved_rows():
    """The rows of the waves this tool writes that became places of their own (house lines: wave_lines())."""
    with open(WAVE_DATA, encoding="utf-8") as handle:
        return [r for r in json.load(handle)["rows"] if r["wave"] in WAVES and r["status"] == "proposed" and r["display"] == "instance"]


def join_rows():
    """The buildings whose every way leads into one place (status `joins`): their rooms are added to it."""
    with open(WAVE_DATA, encoding="utf-8") as handle:
        return [r for r in json.load(handle)["rows"] if r["status"] == "joins"]


def apart_rows():
    """The legend homes that take a model on their front way (status `apart`)."""
    with open(WAVE_DATA, encoding="utf-8") as handle:
        return [r for r in json.load(handle)["rows"] if r["status"] == "apart"]


def write_apart(row, layer, key_of):
    """The legend home's space line takes the model on its front way, in place of the door alone (`look`), merged into the hand's line. `house_apart`: its rooms stay off the land."""
    room, direction = row["front"].split(" ")
    front = "%s %s" % (key_of[room], direction)
    line = layer["spaces"].setdefault(row["space"], {"origin": "hand", "display": "instance", "evidence": "FEAT.271: %s, a legend home on open land, its door the model's" % row["name"]})
    portal = line.setdefault("portals", {}).setdefault(front, {})
    before = json.dumps(line, sort_keys=True)
    portal.pop("look", None)
    if "at" not in portal or portal["at"] == row["at"] or "size" in portal and portal["size"] in (row["size"], row["size"][::-1]):      # a hand's own place and size of this way stay
        portal["size"] = row["size"] if direction in ("north", "south") else row["size"][::-1]
        portal["at"] = row["at"]
    import house_waves
    name = row["model"].split("/")[-1].removesuffix(".glb")
    line.update(front=front, house_model=True, house_apart=True, icon="chapel" if name in house_waves.CHAPELS else "hut" if "Hobbit" in name else "house", model=row["model"])
    for member in row["rooms"]:
        held = layer["rooms"].get(key_of.get(member), {})
        if str(held.get("house_model", "")) == row["model"]:
            del held["house_model"]
            if not held:
                del layer["rooms"][key_of[member]]
    return int(json.dumps(line, sort_keys=True) != before)


def wave_models():
    """Every res:// model the waves stand where a building stands (a room's hand `house_model` this tool wrote): a hand's own model is none of these."""
    import house_models
    import house_waves
    return {house_waves.model_path(name) for name in list(house_models.MODELS) + list(house_waves.PIECE_TYPES)} | set(house_waves.TOWERS.values())


def hand_models():
    """{map id} of the rooms whose `house_model` a place_by_hand spec wrote (its applied listing names `rooms map:ID house_model`): a person's choice."""
    import place_by_hand as hand
    rooms = set()
    if not os.path.isdir(hand.APPLIED):
        return rooms
    for name in sorted(os.listdir(hand.APPLIED)):
        if name.endswith(".json"):
            with open(os.path.join(hand.APPLIED, name), encoding="utf-8") as handle:
                rooms |= {entry.split()[1][4:] for entry in json.load(handle) if entry.startswith("rooms map:") and entry.endswith(" house_model")}
    return rooms


def wave_written(room, held, hand, ours):
    """FIX.736, the one rule of who owns a room's hand `house_model`: whether `held`, the model the layer holds on map room `room`, is the waves'
    own (a model of wave_models(), `ours`) and no spec's (`hand`: hand_models()). The waves' own model follows its building's row and gives way to a
    hand's or a rule's newer choice (write_in_place(), place_by_hand's apply); a model a person chose is never written over by the waves."""
    return held is not None and room not in hand and held in ours


IN_PLACE_ICON = {"tower": "tower", "temple": "chapel", "crypt": "chapel", "hut": "hut", "tent": "hut", "dugout": "hut", "tree home": "hut"}


def in_place_flag(row, key_of):
    """The `house_in_place` a room of an `in place` row takes (FIX.797 step 3b, OverlaySchema): what the building is read as (`icon`, by the row's
    kind: IN_PLACE_ICON, else a house) and which building it is (`with`: the overlay key of its first room). Never a model: the game's one chooser
    picks it (DoorLook.building_model(), DoorLook.in_place_model()). None where the first room has no key."""
    first = min(row["rooms"], key=int)
    return {"icon": IN_PLACE_ICON.get(row.get("kind", ""), "house"), "with": key_of[first]} if first in key_of else None


def place_in_place(layer, rows, key_of, hand, ours):
    """write_in_place()'s rooms on `layer`: each room of an `in place` row of `rows` takes the row's `house_in_place` (in_place_flag()) where it holds no
    model or the waves' own (wave_written(), which it then loses); a person's model stays and takes no flag. The number of rooms changed: a second run
    changes none."""
    changed = 0
    for row in rows:
        flag = in_place_flag(row, key_of)
        for room in row["rooms"]:
            key = key_of.get(room)
            if key is None or flag is None:
                print("house_spaces: %s has no overlay key, left as it is" % room, file=sys.stderr)
                continue
            line = layer["rooms"].setdefault(key, {})
            held = line.get("house_model")
            if held is not None and not wave_written(room, held, hand, ours):
                continue
            if held is not None or line.get("house_in_place") != flag:
                line.pop("house_model", None)
                line["house_in_place"] = flag
                changed += 1
    return changed


def write_in_place():
    """Each `in place` building's rooms get their hand `house_in_place` (in_place_flag(); the game's one chooser picks the model MapRoof stands over
    them, the side bake lays no kit wall there): nothing else of the room changes, so no floor moves. A room a hand gave a model keeps it; one the waves
    gave a model loses it for the flag (FIX.736 wave_written(), FIX.797 step 3b). A building that became a place of its own (a proposed instance)
    loses what the waves gave its rooms; one whose every way leads into a place (`joins`) is added to that place's hand line. Safe to run again."""
    import place_by_hand as hand
    from bake import mapxml, paths, story
    map_path = mapxml.default_map()
    rooms = mapxml.read_map(paths.map_path())
    key_of = {room: key for key, room in story.overlay_ids(rooms, map_path).items()}
    with open(hand.LAYER, encoding="utf-8") as handle:
        layer = json.load(handle)
    changed = 0
    for row in apart_rows():
        changed += write_apart(row, layer, key_of)
    ours, chosen = wave_models(), hand_models()
    for row in moved_rows():
        for room in row["rooms"]:
            line = layer["rooms"].get(key_of.get(room))
            if isinstance(line, dict) and (wave_written(room, line.get("house_model"), chosen, ours) or "house_in_place" in line):
                line.pop("house_model", None)
                line.pop("house_in_place", None)
                changed += 1
                if not line:
                    del layer["rooms"][key_of[room]]
    for row in join_rows():
        line = layer["spaces"].setdefault(row["space"], {"origin": "hand", "evidence": "FEAT.271 step 3, by rule (tools/house_waves.py): rooms whose every way leads into this place are its rooms"})
        for room in row["rooms"]:
            if key_of.get(room) and key_of[room] not in line.setdefault("add", []):
                line["add"].append(key_of[room])
                changed += 1
            if key_of.get(room) and key_of[room] not in line.setdefault("house_join", []):
                line["house_join"].append(key_of[room])        # rooms of the land until the join (bake/house_solve.py held()): the land round them keeps its floors
                changed += 1
    changed += place_in_place(layer, in_place_rows(), key_of, chosen, ours)
    if changed:
        hand.write_layer(layer)
    print("house_spaces: %d rooms took their building's model where they stand" % changed)


def spec_of(world):
    from bake import mapxml, paths
    rooms = mapxml.read_map(paths.map_path())
    names = {k: v["name"] for k, v in rooms.items()}
    heights = json.load(open(os.path.join(world, "heights.json")))
    floor = {str(k): float(v.get("floor", 0.0)) for k, v in (heights.get("rooms") or {}).items()}
    spaces = {}
    for room in sorted(PILOT):
        way = main_way(room, rooms, floor)
        if way is None:
            print("house_spaces: %s has no dry way in, left as it is" % room, file=sys.stderr)
            continue
        kind = kind_of(names.get(room, ""))
        front = "map:%s %s" % way
        evidence = "FEAT.271 pilot (the user, 2026-11-23, approving docs/tasks/houses/plan.md): %s %s is one model outside on a level pad at its main way's floor, its inside an instance (%s, %.2f of a room)" % (room, names.get(room, ""), kind, SHARE[kind])
        line = {"display": "instance", "house_model": True, "front": front, "icon": "hut" if kind in ("hut", "cabin") else "house",
                "portals": {front: {"size": size_of(kind, way[1]), "claim": True}}, "evidence": evidence}
        if room not in SPACE_OF:
            line.update(name=names.get(room, ""), rooms=["map:" + room])
        spaces[SPACE_OF.get(room, "space:house-" + room)] = line
    spaces.update(wave_lines(WAVES))
    return {"name": "houses", "who": "the user, 2026-11-23 (FEAT.271 houses pilot)", "rooms": [], "spaces": spaces}


def drop_outside_copies(spec):
    """The doorstep room's baked prop that drew this building beside its way (a reading's `watermill@west`) is now the model: a hand's
    `remove` on that room in the hand layer takes the drawing out, and the read row stays in the props layer. Safe to run again."""
    import place_by_hand as hand
    from bake import mapxml, paths
    rooms = mapxml.read_map(paths.map_path())
    props = json.load(gzip.open(os.path.join(ROOT, "data", "overlays", "props.json.gz")))["rooms"]
    with open(hand.LAYER, encoding="utf-8") as handle:
        layer = json.load(handle)
    changed = 0
    for line in spec["spaces"].values():
        room, direction = line["front"].removeprefix("map:").split()
        word = OUTSIDE_PROP.get(kind_of(rooms.get(room, {}).get("name", "")))
        server = rooms.get(room, {}).get("server")
        if not word or not server:
            continue
        key, name = "mume:" + server, "%s@%s" % (word, direction)
        count = sum(1 for p in (props.get(key) or {}).get("baked_props", ()) if p.get("prop") == name)
        entry = layer["rooms"].setdefault(key, {})
        for n in range(count):
            if "baked:%s#%d" % (name, n) not in entry.setdefault("remove", []):
                entry["remove"].append("baked:%s#%d" % (name, n))
                entry["note"] = "FEAT.271: the building's model stands on this side; the reading's row is kept in the props layer"
                changed += 1
    if changed:
        hand.write_layer(layer)
    print("house_spaces: %d outside copies taken out" % changed)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--out", default=os.path.join(HERE, "place_by_hand", "houses.json"))
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--removals", action="store_true", help="after `place_by_hand.py apply`: take the doorstep's drawn copy of the building out")
    ap.add_argument("--in-place", action="store_true", help="write the `in place` rows' models onto their rooms' hand lines, and nothing else")
    a = ap.parse_args()
    if a.in_place:
        write_in_place()
        return 0
    spec = spec_of(a.world)
    with open(a.out, "w", encoding="utf-8") as handle:
        json.dump(spec, handle, indent=1, ensure_ascii=False)
        handle.write("\n")
    print("house_spaces: wrote", a.out)
    if a.removals:
        drop_outside_copies(spec)
    return 0


if __name__ == "__main__":
    sys.exit(main())
