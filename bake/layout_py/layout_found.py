"""What layers 1-3 read of found.json and the overlay for the layout: the bridges and the decks (LayoutPipeline._set_decks:
LayoutLand.bridges_among, stored_banks, decks_among in bake/ground/layout_land.gd), the rule's stored moves (LayoutSpaces.stored_moves),
the stored placements (FoundLayer.stored_placements) and the hand's positions (OverlayPositions.room_positions)."""
from __future__ import annotations

import copy
import hashlib
import math
import os

from bake.layout_py import overlay_load, overlay_schema, space_ids
from bake.layout_py.godot_values import Vector2, Vector3i, parse_json, read_json, stringify, whole_numbers
from bake.room_rules.room_facts import overlay as room_overlay, world
from bake.shared import vec32
from bake.shared.game_file import Name

DETACHED_RULE = "L-4"
UNDER_RULE = "L-2b"
LAST_STEP = 5
SIDES = ("west", "north", "east", "south")
PROP_FIELDS = ("props", "baked_props", "add", "hand", "remove", "suppress", "fingerprints", "note")


FORMAT = 1
SECTIONS = ("found", "retired", "spaces", "rooms", "facts", "held", "bake")
DEPTHS = {"spaces": 1, "rooms": 1, "held": 1, "facts": 2, "bake": 2}
SEARCHED = {"state": "computed", "why": "found.json not read", "warn": False}
LAND_FILE = "found_land.json"
LAND_FORMAT = 1
LAND_FILES = ("world.var", "height.bin", "height_fine.bin", "heights.var", "ground.bin", "classes.bin")


class TerrainProps(RuntimeError):
    pass


class NotAFoundLayer(ValueError):
    pass


def found_holds(found):
    if not isinstance(found.get("found"), dict):
        return {"state": "computed", "why": "no found.json", "warn": False}
    steps = str(found["found"].get("steps", ""))
    last = steps.split("-")[-1]
    if not last.lstrip("-").isdigit() or int(last) < LAST_STEP:
        return {"state": "computed", "why": "found.json holds no rule moves (steps %s): run tools/found.gd" % steps, "warn": True}
    return {"state": ""}


def shown_patch(data, catalogue, rid):
    """The props fields RoomLook.resolve() merges for room `rid`: its region's patch, then its own (MapOverlay.merge_patch). A terrain
    default that states one is refused: its terrain is PlaceFloor's, which this port does not hold."""
    for terrain, patch in data["terrain"].items():
        if isinstance(patch, dict) and any(field in patch for field in PROP_FIELDS):
            raise TerrainProps("the terrain default %s states props: the layout port reads a room's terrain patch through PlaceFloor" % terrain)
    room_patch = data["rooms"].get(rid)
    region = str(room_patch["region"]) if isinstance(room_patch, dict) and "region" in room_patch \
        else str(data["areas"].get(catalogue.field(rid, "area", ""), {}).get("region", ""))
    result = {}
    for patch in (data["regions"].get(region), room_patch):
        room_overlay.merge_patch(result, patch if patch is not None else {})
    return result


def room_props(data, catalogue, rid):
    return [name for name, _ in world.items_of(shown_patch(data, catalogue, rid))]


def spans(names):
    return any(world.is_span(world.kind_of(name)) for name in names)


def bridges_among(catalogue, data):
    found = []
    entries = data["rooms"]
    for rid, room in catalogue.rooms.items():
        may = "bridge" in str(room.get("name", "")).lower() or "bridge" in catalogue.field(rid, "description").lower()
        stated = entries.get(rid)
        if not may and isinstance(stated, dict):
            for listed in ("add", "props", "hand"):
                values = stated.get(listed)
                if not isinstance(values, list):
                    continue
                for value in values:
                    named = str(value.get("prop", "")) if isinstance(value, dict) else str(value)
                    if world.is_span(world.kind_of(named)):
                        may = True
        if may and spans(room_props(data, catalogue, rid)):
            found.append(rid)
    return found


def stored_banks(catalogue, found):
    if found_holds(found).get("state", ""):
        return None
    bound = {}
    for rid, entry in found.get("rooms", {}).items():
        said = entry.get("found", {}).get("banks") if isinstance(entry, dict) else None
        if not isinstance(said, list):
            continue
        pairs = []
        for pair in said:
            if not isinstance(pair, list) or len(pair) != 3:
                return None
            pairs.append([overlay_load.found_room(str(pair[0]), catalogue), overlay_load.found_room(str(pair[1]), catalogue), int(pair[2])])
        bound[str(rid)] = pairs
    ordered = {rid: bound[rid] for rid in catalogue.rooms if rid in bound}
    return ordered if len(ordered) == len(bound) else None


def decks_among(catalogue, data, banks):
    return {str(rid): pairs for rid, pairs in banks.items() if spans(room_props(data, catalogue, str(rid)))}


def cell_of_list(at):
    return Vector3i(int(at[0]), int(at[1]) if len(at) > 1 else 0, int(at[2]) if len(at) > 2 else 0)


def stored_moves(catalogue, found, rules_state):
    held = found_holds(found)
    if held["state"]:
        return held
    if rules_state == "live area":
        return {"state": "live", "why": "a hand's statement moved the spaces (a live area)", "warn": False}
    if rules_state not in ("stored", "rules changed", "layers changed"):
        return {"state": "computed", "why": "the spaces are not found.json's (%s)" % rules_state, "warn": False}
    detached, under = [], {}
    room = lambda key: overlay_load.found_room(str(key), catalogue)
    for rid, entry in found.get("rooms", {}).items():
        entry = entry if isinstance(entry, dict) else {}
        position = entry["position"] if isinstance(entry.get("position"), dict) else {}
        facts = entry["found"] if isinstance(entry.get("found"), dict) else {}
        rule = str(position.get("rule", ""))
        if not rule:
            continue
        incomplete = {"state": "computed", "why": "found.json's move of %s is incomplete" % rid, "warn": True}
        if str(rid) not in catalogue.rooms or not isinstance(position.get("at"), list) or not isinstance(position.get("was"), list):
            return incomplete
        at, was = cell_of_list(position["at"]), cell_of_list(position["was"])
        if rule == DETACHED_RULE:
            move = facts["move"] if isinstance(facts.get("move"), dict) else {}
            anchor, start, way = room(move.get("anchor", "")), room(move.get("start", "")), str(move.get("way", ""))
            if anchor not in catalogue.rooms or start not in catalogue.rooms or "how" not in move:
                return incomplete
            exits = catalogue.rooms[anchor].get("exits", {})
            outgoing = exits.get(way, {}).get("outgoing", [])
            detached.append((anchor, _find(list(exits), way), _find(outgoing, start), int(move.get("n", 0)), str(rid), at,
                             {"by": "rule", "rule": str(move["how"]), "evidence": str(position.get("evidence", "")), "from": was,
                              "anchor": anchor}))
        elif rule == UNDER_RULE:
            said = facts["under"] if isinstance(facts.get("under"), dict) else {}
            course = said["course"] if isinstance(said.get("course"), list) else []
            if len(course) != 2 or "bridge" not in said:
                return incomplete
            under[str(rid)] = [room(said["bridge"]), room(course[0]), room(course[1])]
    detached.sort(key=lambda move: move[:4])
    ordered = {rid: under[rid] for rid in catalogue.rooms if rid in under} if under else {}
    return {"state": "stored", "why": "", "warn": False, "detached": [[move[4], move[5], move[6]] for move in detached], "under": ordered}


def _find(values, wanted):
    return values.index(wanted) if wanted in values else -1


def stored_placements(found_land, moves):
    state = str(moves.get("state", ""))
    if state != "stored":
        return {"state": "live" if state == "live" else "computed", "why": "the rule's moves are %s" % state, "warn": False}
    made_with = str(found_land.get("placements", ""))
    if not made_with:
        return {"state": "computed", "why": "no found_land.json for this map in the bake folder", "warn": False}
    fits = {Name(str(space)): placed for space, placed in found_land.get("spaces", {}).items()
            if isinstance(placed, dict) and str(placed.get("by", "")) == "fit"}
    return {"state": "stored", "why": "", "warn": False, "fits": fits}


def finite_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)


def room_positions(data):
    result = {}
    for rid, entry in data.get("rooms", {}).items():
        if not isinstance(entry, dict):
            continue
        rid = str(rid)
        if isinstance(entry.get("position"), dict):
            result[rid] = copy.deepcopy(entry["position"])
        if isinstance(entry.get("local"), dict):
            result.setdefault(rid, {})["local"] = copy.deepcopy(entry["local"])
        if isinstance(entry.get("size"), dict):
            result.setdefault(rid, {})["size"] = copy.deepcopy(entry["size"])
        if finite_number(entry.get("scale")):
            result.setdefault(rid, {})["scale"] = float(entry["scale"])
        built = entry.get("built_floor")
        if isinstance(built, dict) or built is True:
            result.setdefault(rid, {})["built_floor"] = True
        places = entry.get("place")
        if isinstance(places, dict):
            for side in SIDES:
                placed = places.get("exit:" + side)
                if isinstance(placed, dict) and isinstance(placed.get("at"), list) and len(placed["at"]) == 2:
                    result.setdefault(rid, {}).setdefault("exits_at", {})[side] = Vector2(*(vec32.r(float(v)) for v in placed["at"]))
    return result



def read(path):
    """FoundLayer.read(): found.json parsed as Godot parses it, {} where there is none. Of FoundLayer.validate() the header, the world, the
    schema, the format and the sections are checked; each space's and room's fields are not (the found tool checks them on writing)."""
    if not os.path.isfile(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        try:
            parsed = parse_json(handle.read())
        except ValueError as error:
            raise NotAFoundLayer("Invalid found JSON: %s (%s)" % (path, error)) from None
    if not isinstance(parsed, dict) or parsed.get("world") != "mume" or parsed.get("schema") not in (overlay_schema.SCHEMA_V3, overlay_schema.SCHEMA) \
            or not isinstance(parsed.get("found"), dict) or int(parsed["found"].get("format", FORMAT)) > FORMAT \
            or any(section not in SECTIONS + ("world", "schema") for section in parsed):
        raise NotAFoundLayer("%s is not a found layer this code reads" % path)
    return parsed


def layout_text(written):
    """FoundLayer.layout(): the file's text, the keys sorted, spaces, rooms and held one entry a line, facts and bake two levels deep."""
    data = whole_numbers(written)
    lines = ["\t%s: %s" % (stringify(str(key)), spread(data[key], DEPTHS.get(str(key), 0), 1)) for key in sorted(data, key=str)]
    return "{\n" + ",\n".join(lines) + "\n}\n"


def spread(value, depth, indent):
    if depth <= 0 or not isinstance(value, dict) or not value:
        return overlay_load.inline(value)
    tabs = "\t" * (indent + 1)
    parts = ["%s%s: %s" % (tabs, stringify(str(key)), spread(value[key], depth - 1, indent + 1)) for key in sorted(value, key=str)]
    return "{\n" + ",\n".join(parts) + "\n" + "\t" * indent + "}"


def placement_inputs(data):
    return hashlib.md5(stringify(data, "", True).encode("utf-8")).hexdigest()[:12]


def file_md5(path):
    digest = hashlib.md5()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def land_stamp(folder):
    sums = [name + ":" + file_md5(os.path.join(folder, name)) for name in LAND_FILES if os.path.isfile(os.path.join(folder, name))]
    return hashlib.md5(";".join(sums).encode("utf-8")).hexdigest()[:12] if sums else "none"


def land_file(answers, inputs, land):
    return {"format": LAND_FORMAT, "land": land, "placements": inputs, "spaces": answers}


def land_text(file):
    return stringify(whole_numbers(file), " ", True) + "\n"


def write_land(folder, file):
    path = os.path.join(folder, LAND_FILE)
    with open(path + ".part", "w", encoding="utf-8", newline="") as handle:
        handle.write(land_text(file))
    os.replace(path + ".part", path)
    return path


def bound_land(file, catalogue):
    result = dict(file)
    result["spaces"] = {space_ids.bound_space_id(str(space), catalogue): value for space, value in file.get("spaces", {}).items()}
    return result


def read_found_land(catalogue, folder):
    path = os.path.join(folder, LAND_FILE) if folder else ""
    if catalogue is None or not path or not os.path.isfile(path):
        return {}
    parsed = read_json(path)
    if not isinstance(parsed, dict) or int(parsed.get("format", 0)) != LAND_FORMAT:
        return {}
    return bound_land(parsed, catalogue)
