"""Layer 2 of the layout: the shipped overlay layers read, their keys bound to this map's ids and merged as OverlayMerge.load_files()
merges them (bake/layout/overlay_merge.gd, src/shared/map/overlay_io.gd, overlay_keys.gd, space_schema.gd, map_overlay.gd), found.json
kept apart and bound (OverlayKeys.bind_found), each layer's entries noted (OverlayProvenance.note); then what LayoutPipeline.load
reads of it into the catalogue (RoomLook.open_skies, rock_floors, laid_floors; MapOverlay.house_models)."""
from __future__ import annotations

import copy
import os

from bake.inputs import overlay_layer
from bake.layout_py.godot_values import NULL_CALLABLE, GodotObject, Opaque, PackedInt32Array, native, parse_json, read_json
from bake.room_rules.room_facts import overlay as room_overlay

SCHEMA = 4
SCHEMA_V3 = 3
GROUPS = ("terrain", "regions", "areas", "rooms", "spaces")
RES = "res://"
FOUND_LAYER = "res://data/overlays/found.json"
READINGS_SIDES_LAYER = "res://data/overlays/readings_sides.json"
SPACE_IDS = "data/overlays/space_ids.json"
PROPS_FILE = "props.json.gz"
SERVER_PREFIX = "mume:"
LINEAGE_PREFIX = "mm:"
MAIN_WAY = "front"
INSTANCE = "instance"
LEGEND_HOME = "legendhome"
LOOK_NONE = "none"
LOOK_DOOR = "door"
LOOK_MODEL = "model"
OFFSET = "offset"
UNITS = 2.0
FOUND_LAND = "found_land.json"
LAND_FORMAT = 1
SKY_OPEN = "open"
NATURAL = "natural"
IN_PLACE = "in_place"


class OverlayError(ValueError):
    pass


def shipped(props_path=""):
    """MapOverlay.shipped(): the shipped layers, the props layer (its path, where given) right after the sides' readings."""
    from bake.inputs.overlay_defaults import DEFAULTS as LAYERS
    layers = [RES + path for path in LAYERS]
    if props_path:
        layers.insert(layers.index(READINGS_SIDES_LAYER) + 1, props_path)
    return layers


def empty():
    return {"schema": SCHEMA, "world": "mume", "terrain": {}, "regions": {}, "areas": {}, "rooms": {}, "spaces": {}}


def is_found(candidate):
    return isinstance(candidate.get("found"), dict)


def stored_key(key):
    return ":" in key and not key.startswith(SERVER_PREFIX)


def bound_key(key, catalogue):
    if catalogue is None or not stored_key(key):
        return key
    return catalogue.room_of_key(key) or key


def map_space_id(space, translate):
    cut = space.find(":")
    if cut <= 0:
        return space
    rest, suffix = space[cut + 1:], ""
    mark = rest.rfind("#")
    if mark >= 0 and _valid_int(rest[mark + 1:]):
        rest, suffix = rest[:mark], rest[mark:]
    return space[:cut + 1] + ">".join(translate(part) for part in rest.split(">")) + suffix


def _valid_int(text):
    body = text[1:] if text[:1] in ("+", "-") else text
    return body.isdigit() and body.isascii()


def bound_space_id(space, catalogue):
    return map_space_id(space, lambda part: bound_key(part, catalogue))


def way_key(room, direction):
    return "%s %s" % (room, direction)


def way_of(key):
    cut = key.rfind(" ")
    if cut <= 0:
        return ["", ""]
    return [key[:cut], key[cut + 1:]]


def space_keys(entry, translate):
    """OverlayKeys.space_keys(): a copy of a space's entry with each room key it holds passed through `translate`."""
    result = copy.deepcopy(entry)
    for field in ("rooms", "add", "remove", "house_join"):
        if isinstance(result.get(field), list):
            result[field] = [str(translate(key)) if isinstance(key, str) else key for key in result[field]]
    if isinstance(result.get("seed"), str):
        result["seed"] = str(translate(result["seed"]))
    if isinstance(result.get("into"), str):
        result["into"] = str(translate(result["into"]))
    if isinstance(result.get("front"), str) and result["front"]:
        way = way_of(result["front"])
        result["front"] = way_key(str(translate(way[0])), way[1])
    if isinstance(result.get("portals"), dict):
        portals = {}
        for key, value in result["portals"].items():
            way = way_of(str(key))
            portals[str(key) if not way[0] else way_key(str(translate(way[0])), way[1])] = value
        result["portals"] = portals
    return result


def _merge_ranked(bound, ranks, target, entry, rank):
    if target not in bound:
        bound[target] = entry
        ranks[target] = rank
    elif rank > ranks[target]:
        bound[target].update(entry)
        ranks[target] = rank
    else:
        entry.update(bound[target])
        bound[target] = entry


def bind_spaces(candidate, catalogue):
    spaces = candidate.get("spaces", {})
    bound, ranks = {}, {}
    translate = lambda room: bound_key(room, catalogue)
    for key, value in spaces.items():
        entry = space_keys(value, translate)
        if isinstance(entry.get("parent"), str) and entry["parent"]:
            entry["parent"] = bound_space_id(entry["parent"], catalogue)
        target = bound_space_id(key, catalogue)
        _merge_ranked(bound, ranks, target, entry, 1 if target == key else 0)
    candidate["spaces"] = bound


def found_room(key, catalogue):
    if key.startswith(SERVER_PREFIX):
        return str(catalogue.server_ids.get(key[len(SERVER_PREFIX):], "")) or key
    return bound_key(key, catalogue)


def bind_found(candidate, catalogue):
    room_overlay.bind_rooms(candidate, catalogue)
    room = lambda key: found_room(key, catalogue)
    bound = {}
    for space, value in candidate.get("spaces", {}).items():
        entry = space_keys(value, room)
        if isinstance(entry.get("own"), list):
            entry["own"] = [room(key) if isinstance(key, str) else key for key in entry["own"]]
        if isinstance(entry.get("parent"), str) and entry["parent"]:
            entry["parent"] = bound_space_id(entry["parent"], catalogue)
        bound[bound_space_id(space, catalogue)] = entry
    candidate["spaces"] = bound
    facts = candidate.get("facts", {})
    for fact, value in list(facts.items()):
        if isinstance(value, dict):
            facts[fact] = {room(key): said for key, said in value.items()}
        elif isinstance(value, list):
            facts[fact] = [room(key) if isinstance(key, str) else key for key in value]


def translate_ids(candidate, table):
    if not table:
        return
    spaces = candidate.get("spaces", {})
    if isinstance(spaces, dict):
        renamed = {}
        for space, entry in spaces.items():
            if isinstance(entry, dict):
                parent = entry.get("parent")
                if isinstance(parent, str) and parent in table:
                    entry["parent"] = table[parent]
                if isinstance(entry.get("taken_by"), list):
                    entry["taken_by"] = [table.get(other, other) if isinstance(other, str) else other for other in entry["taken_by"]]
            now = str(table.get(str(space), str(space)))
            if isinstance(renamed.get(now), dict) and isinstance(entry, dict):
                renamed[now].update(entry)
            else:
                renamed[now] = entry
        candidate["spaces"] = renamed
    rooms = candidate.get("rooms", {})
    if isinstance(rooms, dict):
        for entry in rooms.values():
            if not isinstance(entry, dict):
                continue
            for field in ("position", "size"):
                line = entry.get(field)
                if isinstance(line, dict) and isinstance(line.get("frame"), str) and line["frame"] in table:
                    line["frame"] = table[line["frame"]]
            local = entry.get("local")
            if isinstance(local, dict) and isinstance(local.get("space"), str) and local["space"] in table:
                local["space"] = table[local["space"]]


def entrance_display(entrance):
    if "display" in entrance:
        return str(entrance["display"])
    if "icon" in entrance or "model" in entrance:
        return "portal"
    return "rule" if "at" in entrance or "facing" in entrance else "plain"


def space_to_v4(record, front):
    out = {}
    portals = copy.deepcopy(record["portals"]) if isinstance(record.get("portals"), dict) else {}
    front_portal = copy.deepcopy(portals[front]) if isinstance(portals.get(front), dict) else {}
    for field, value in record.items():
        if field in ("anchor", "entrances", "footprint", "outside", "stands", "portals"):
            continue
        if field == "display":
            display = str(value)
            if display == "portal":
                out["display"] = INSTANCE
            elif display == LEGEND_HOME:
                out["display"] = INSTANCE
                front_portal["look"] = LOOK_DOOR
            else:
                out["display"] = value
        else:
            out[field] = copy.deepcopy(value)
    footprint = record["footprint"] if isinstance(record.get("footprint"), dict) else {}
    if "at" in footprint:
        front_portal[OFFSET] = list(footprint["at"])
    if "size" in footprint:
        front_portal["size"] = [float(footprint["size"][0]) / UNITS, float(footprint["size"][1]) / UNITS]
    if "facing" in footprint:
        front_portal["facing"] = footprint["facing"]
    if bool(footprint.get("own", False)):
        front_portal["own"] = True
    if str(record.get("outside", "")) == "none":
        front_portal["look"] = LOOK_NONE
    if str(record.get("stands", "")) == "anchor":
        front_portal["stands"] = "room"
    for entrance in record.get("entrances", []):
        if not isinstance(entrance, dict):
            continue
        display = entrance_display(entrance)
        portal = {} if display == "rule" else {"look": LOOK_MODEL if display == "portal" else LOOK_NONE}
        for said, held in (("icon", "icon"), ("model", "model"), ("evidence", "evidence"), ("size", "sized"), ("front", "sized_front"),
                           ("sink", "sink"), ("at", "at"), ("facing", "facing")):
            if said in entrance:
                portal[held] = entrance[said]
        portals[way_key(str(entrance.get("room", "")), str(entrance.get("side", "")))] = portal
    if front and front != MAIN_WAY:
        out["front"] = front
    if front_portal:
        portals[front] = front_portal
    if portals:
        out["portals"] = portals
    return out


def spaces_from_v3(candidate, warnings):
    spaces = candidate.get("spaces", {})
    if not isinstance(spaces, dict):
        return
    for space in list(spaces):
        if not isinstance(spaces[space], dict):
            continue
        record = copy.deepcopy(spaces[space])
        if "outsides" in record:
            ways = record["entrances"] if isinstance(record.get("entrances"), list) else []
            if isinstance(record["outsides"], list):
                ways.extend(record["outsides"])
            record["entrances"] = ways
            del record["outsides"]
        anchor = record["anchor"] if isinstance(record.get("anchor"), dict) else {}
        front = ""
        if anchor:
            if not str(anchor.get("room", "")) or not str(anchor.get("side", "")):
                warnings.append("Space %s: its anchor %s names no room or no side, left out" % (space, anchor))
            else:
                front = way_key(str(anchor["room"]), str(anchor["side"]))
        for entrance in record.get("entrances", []):
            if isinstance(entrance, dict) and "footprint" in entrance:
                warnings.append("Space %s: the footprint of its way in at %s %s is left out" % (space, entrance.get("room", ""), entrance.get("side", "")))
                del entrance["footprint"]
        out = space_to_v4(record, front or MAIN_WAY)
        if isinstance(anchor.get("to"), str) and front:
            out["into"] = anchor["to"]
        spaces[space] = out


def rooms_from_v3(candidate):
    rooms = candidate.get("rooms", {})
    if not isinstance(rooms, dict):
        return
    for key in list(rooms):
        if isinstance(rooms[key], dict):
            rooms[key] = room_overlay.room_from_v3(rooms[key])


def read_file(candidate, path, table, warnings):
    """OverlayIO.read_file() of a layer already parsed as Godot's JSON parses it (every number a float)."""
    if not isinstance(candidate, dict):
        raise OverlayError("Invalid overlay JSON: " + path)
    schema = int(candidate.get("schema", candidate.get("schema_version", 0)))
    found = is_found(candidate)
    if schema == 1:
        raise OverlayError("a schema 1 overlay is not read by the layout port: " + path)
    if schema == 2:
        room_overlay.convert_v2(candidate)
    elif schema == SCHEMA and not found:
        candidate["schema"] = SCHEMA
        for space, entry in (candidate.get("spaces") or {}).items():
            if not isinstance(entry, dict):
                raise OverlayError("Overlay entry spaces/%s must be an object (%s)" % (space, path))
    elif schema != SCHEMA_V3 and not (found and schema == SCHEMA):
        raise OverlayError("Expected overlay schema %d in %s" % (SCHEMA_V3, path))
    if schema < SCHEMA and not found:
        translate_ids(candidate, table)
        said = []
        spaces_from_v3(candidate, said)
        rooms_from_v3(candidate)
        warnings.extend("%s (%s, schema %d, read as schema %d)" % (line, os.path.basename(path), schema, SCHEMA) for line in said)
    if candidate.get("world") != "mume":
        raise OverlayError("Overlay is not for the mume world: " + path)
    if found:
        return candidate
    for group in GROUPS:
        section = candidate.get(group, {})
        if not isinstance(section, dict):
            raise OverlayError("Overlay section '%s' must be an object in %s" % (group, path))
        for key, patch in section.items():
            if not isinstance(patch, dict):
                raise OverlayError("Overlay entry %s/%s must be an object in %s" % (group, key, path))
    if os.path.basename(path) == PROPS_FILE:
        rooms = candidate.get("rooms", {})
        for key in list(rooms):
            entry = rooms[key]
            if len(entry) == 1 and isinstance(entry.get("baked_props"), list) and not entry["baked_props"]:
                del rooms[key]
    return candidate


def note_unplaced(unplaced, path, candidate):
    counts = {"mume": 0, "mm": 0, "old": 0, "spaces": 0, "keys": []}
    for key in candidate.get("rooms", {}):
        text = str(key)
        kind = "mume" if text.startswith(SERVER_PREFIX) else "mm" if text.startswith(LINEAGE_PREFIX) else "old" if stored_key(text) else ""
        if kind:
            counts[kind] += 1
            counts["keys"].append(text)
    for key in candidate.get("spaces", {}):
        if LINEAGE_PREFIX in str(key):
            counts["spaces"] += 1
            counts["keys"].append(str(key))
    if counts["keys"]:
        unplaced[os.path.basename(path)] = counts


def layer(target, addition):
    for group in GROUPS:
        for key, value in (addition.get(group) or {}).items():
            existing = copy.deepcopy(target[group].get(key, {}))
            patch = room_overlay.lay_room_over(existing, value) if group == "rooms" else value
            room_overlay.merge_patch(existing, patch)
            target[group][key] = existing


def note_layer(index_of, paths, path, index, candidate):
    if index == 0 or len(paths) > index:
        index_of.clear()
        paths.clear()
    while len(paths) <= index:
        paths.append("")
    paths[index] = path
    for group in GROUPS:
        section = candidate.get(group, {})
        if not isinstance(section, dict) or not section:
            continue
        keys = index_of.setdefault(group, {})
        for key in section:
            keys.setdefault(key, PackedInt32Array()).append(index)


def read_land(catalogue, folder):
    path = os.path.join(folder, FOUND_LAND) if folder else ""
    if catalogue is None or not path or not os.path.isfile(path):
        return {}
    parsed = read_json(path)
    if not isinstance(parsed, dict) or int(parsed.get("format", 0)) != LAND_FORMAT:
        return {}
    bound = {bound_space_id(str(space), catalogue): value for space, value in parsed.get("spaces", {}).items()}
    result = dict(parsed)
    result["spaces"] = bound
    return result


def revalidate(data, catalogue, warnings):
    for rid, entry in data["rooms"].items():
        if rid.startswith(SERVER_PREFIX) or stored_key(rid):
            warnings.append("Overlay room %s is not in this map; kept for one that has it" % rid)
            continue
        if rid not in catalogue.rooms:
            warnings.append("Unresolved overlay room: " + rid)
            continue
        recorded = str(entry.get("server_id", ""))
        actual = str(catalogue.rooms[rid]["server_id"])
        if recorded and actual and recorded != actual:
            warnings.append("Room %s now has server id %s, overlay expected %s" % (rid, actual, recorded))


def props_candidate(props):
    """The props pieces as the props layer file Godot reads (bake/props/godot_bridge.py writes it with bake/inputs/overlay_layer.py)."""
    return parse_json(overlay_layer.text(overlay_layer.layer(comment=None, rooms=props)))


def load_files(catalogue, project, props=None, props_path="", bake_folder=""):
    """OverlayMerge.load_files() over MapOverlay.shipped() (every layer under the edited one: none is edited): the MapOverlay object."""
    table_doc = read_json(os.path.join(project, SPACE_IDS))
    table = table_doc["ids"] if isinstance(table_doc, dict) and isinstance(table_doc.get("ids"), dict) else {}
    merged, under, loaded, found, unplaced, warnings = empty(), empty(), [], {}, {}, []
    index_of, paths = {}, []
    for index, path in enumerate(shipped(props_path if props is not None else "")):
        if path.startswith(RES):
            candidate = read_json(os.path.join(project, path[len(RES):]))
        else:
            candidate = props_candidate(props)
        candidate = read_file(candidate, path, table, warnings)
        if is_found(candidate):
            bind_found(candidate, catalogue)
            note_unplaced(unplaced, path, candidate)
            found = candidate
            loaded.append(path)
            continue
        room_overlay.bind_rooms(candidate, catalogue)
        bind_spaces(candidate, catalogue)
        note_unplaced(unplaced, path, candidate)
        layer(under, candidate)
        note_layer(index_of, paths, path, index, candidate)
        layer(merged, candidate)
        loaded.append(path)
    revalidate(merged, catalogue, warnings)
    return GodotObject("MapOverlay", {
        "space_ids": None, "data": merged, "base": under, "error": "", "warnings": warnings, "unplaced": unplaced, "compiled": "",
        "sources": loaded, "found": found, "found_land": read_land(catalogue, bake_folder) if found else {},
        "provenance_index": index_of, "provenance_paths": paths, "_resolved": {}, "forgotten": 1, "_resolved_for": 0,
        "_memo_owner": 1, "_warned_sites": {}, "_warned_lock": native("Mutex"), "_map_facts": {}, "_map_facts_stamp": [],
        "_bound": native("WeakRef"), "bound_to": None, "seeding": NULL_CALLABLE, "_warned_unseeded": False, "said": {},
        "snapshot_of": -1, "looks": NULL_CALLABLE, "look_rule": Opaque("callable", "GDScript::resolve"), "_unbaked_told": False})


def open_skies(data):
    return {str(rid): True for rid, entry in data.get("rooms", {}).items() if isinstance(entry, dict) and str(entry.get("sky", "")) == SKY_OPEN}


def rock_floors(data):
    return {str(rid): True for rid, entry in data.get("rooms", {}).items()
            if isinstance(entry, dict) and str(entry.get("masonry", "")) == NATURAL}


def laid_floors(data):
    out = {}
    for rid, entry in data.get("rooms", {}).items():
        materials = entry.get("materials") if isinstance(entry, dict) else None
        if isinstance(materials, dict) and str(materials.get("floor_look", "")):
            out[str(rid)] = True
    return out


def house_models(data, catalogue, project):
    out = {}
    for rid, entry in data.get("rooms", {}).items():
        if not isinstance(entry, dict):
            continue
        path = entry.get("house_model", "")
        if isinstance(path, str) and path.startswith(RES) and os.path.isfile(os.path.join(project, path[len(RES):])):
            out[str(rid)] = path
        elif "house_in_place" in entry and str(rid) in catalogue.rooms:
            out[str(rid)] = IN_PLACE
    return out
