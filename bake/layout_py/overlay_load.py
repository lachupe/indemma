"""Layer 2 of the layout: the shipped overlay layers read, their keys bound to this map's ids and merged as OverlayMerge.load_files()
merges them (tools/found_gd/layout/overlay_merge.gd, src/shared/map/overlay_io.gd, overlay_keys.gd, space_schema.gd, map_overlay.gd), found.json
kept apart and bound (OverlayKeys.bind_found), each layer's entries noted (OverlayProvenance.note); then what LayoutPipeline.load
reads of it into the catalogue (RoomLook.open_skies, rock_floors, laid_floors; MapOverlay.house_models)."""
from __future__ import annotations

import copy
import os

from bake.inputs import overlay_layer
from bake.layout_py.godot_values import NULL_CALLABLE, GodotObject, Opaque, PackedInt32Array, load_json, native, parse_json, stringify
from bake.layout_py import godot_math as gm
from bake.layout_py import overlay_check, overlay_schema, space_ids, space_schema
from bake.layout_py.overlay_schema import GROUPS, SCHEMA, SCHEMA_V3, empty, is_found
from bake.layout_py.space_ids import bound_key, bound_space_id, stored_key, way_key, way_of
from bake.room_rules.room_facts import overlay as room_overlay
from bake.shared import found_layer

RES = "res://"
FOUND_LAYER = RES + found_layer.REL
READINGS_SIDES_LAYER = "res://data/overlays/readings_sides.json"
SPACE_IDS = "data/overlays/space_ids.json"
SERVER_PREFIX = "mume:"
LINEAGE_PREFIX = "mm:"
GAME_OVERLAY = "res://data/world_overlay.json"
SKY_OPEN = "open"
NATURAL = "natural"
IN_PLACE = "in_place"


class OverlayError(ValueError):
    pass

MAIN_THREAD = 1

def stack(edited, props_path=""):
    """OverlayMerge.stack(): the shipped layers but `edited`, then `edited` last."""
    layers = [path for path in shipped(props_path) if path != edited]
    return layers + [edited] if edited else layers


def shipped(props_path=""):
    """MapOverlay.shipped(): the shipped layers, the props layer (its path, where given) right after the sides' readings."""
    from bake.shared.overlay_defaults import DEFAULTS as LAYERS
    layers = [RES + path for path in LAYERS]
    if props_path:
        layers.insert(layers.index(READINGS_SIDES_LAYER) + 1, props_path)
    return layers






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


def bind_spaces(candidate, catalogue, own=False):
    spaces = candidate.get("spaces", {})
    bound, ranks = {}, {}
    translate = lambda room: bound_key(room, catalogue, own=own)
    for key, value in spaces.items():
        entry = space_keys(value, translate)
        if isinstance(entry.get("parent"), str) and entry["parent"]:
            entry["parent"] = bound_space_id(entry["parent"], catalogue, own=own)
        target = bound_space_id(key, catalogue, own=own)
        _merge_ranked(bound, ranks, target, entry, 1 if target == key else 0)
    candidate["spaces"] = bound


def found_room(key, catalogue, own=False):
    if key.startswith(SERVER_PREFIX):
        return str(catalogue.server_ids.get(key[len(SERVER_PREFIX):], "")) or key
    return bound_key(key, catalogue, own=own)


def bind_found(candidate, catalogue, own=False):
    room_overlay.bind_rooms(candidate, catalogue, own=own)
    room = lambda key: found_room(key, catalogue, own=own)
    bound = {}
    for space, value in candidate.get("spaces", {}).items():
        entry = space_keys(value, room)
        if isinstance(entry.get("own"), list):
            entry["own"] = [room(key) if isinstance(key, str) else key for key in entry["own"]]
        if isinstance(entry.get("parent"), str) and entry["parent"]:
            entry["parent"] = bound_space_id(entry["parent"], catalogue, own=own)
        bound[bound_space_id(space, catalogue, own=own)] = entry
    candidate["spaces"] = bound
    facts = candidate.get("facts", {})
    for fact, value in list(facts.items()):
        if isinstance(value, dict):
            facts[fact] = {room(key): said for key, said in value.items()}
        elif isinstance(value, list):
            facts[fact] = [room(key) if isinstance(key, str) else key for key in value]






def read_file(candidate, path, table, warnings, props_layer=False):
    """OverlayIO.read_file() of a layer already parsed as Godot's JSON parses it (every number a float); `props_layer` the props layer
    (Godot's props.json.gz), whose rooms with no baked props and nothing else are dropped."""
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
        space_schema.translate_ids(candidate, table)
        said = []
        space_schema.spaces_from_v3(candidate, said)
        space_schema.rooms_from_v3(candidate)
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
            reason = overlay_check.entry_error(group, key, patch, path)
            if reason:
                raise OverlayError(reason)
    if props_layer:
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
    """The props pieces as the props layer (bake/inputs/overlay_layer.py), parsed as Godot parses a layer file."""
    return parse_json(overlay_layer.text(overlay_layer.layer(comment=None, rooms=props)))


def found_and_stamps(doc):
    """The found layer's view and its stamps (found_layer.view(), found_layer.stamps()), of one parse."""
    return found_layer.view(doc), found_layer.stamps(doc)


def lay_found(overlay, found, stamps, catalogue):
    """A found layer laid in place of the stack's (the found tool's): its view `found` bound as the found prop, its `stamps`
    (found_layer.stamps() of the same file) beside it as "_found_stamps", carried together as load_files() carries them."""
    if not isinstance(stamps, dict):
        raise TypeError("a found layer is laid with its stamps (found_layer.stamps()), not %r" % (stamps,))
    bind_found(found, catalogue)
    overlay.props["found"] = found
    overlay.props["_found_stamps"] = stamps


def load_files(catalogue, project, props=None, props_path="", found_land=None, layers=None):
    """OverlayMerge.load_files() over `layers` (MapOverlay.shipped() where None), every layer under the edited one (a bake's load names
    none edited, the game's overlay included): the MapOverlay object. `found_land` the bound found_land.json (layout_found.read_found_land), kept where found.json is."""
    table_doc = load_json(os.path.join(project, SPACE_IDS))
    table = table_doc["ids"] if isinstance(table_doc, dict) and isinstance(table_doc.get("ids"), dict) else {}
    merged, under, loaded, found, stamps, unplaced, warnings = empty(), empty(), [], {}, {}, {}, []
    index_of, paths = {}, []
    paths_read = shipped(props_path if props is not None else "") if layers is None else layers
    shipped_defaults = frozenset(shipped())
    for index, entry in enumerate(paths_read):
        path, source = entry if isinstance(entry, tuple) else (entry, entry)
        props_layer = props is not None and path == props_path
        full = os.path.join(project, source[len(RES):]) if source.startswith(RES) else source
        if props_layer:
            candidate = props_candidate(props)
        elif found_layer.is_found(full):
            candidate, stamps = found_layer.load(full, parse=parse_json, part=found_and_stamps)
        else:
            candidate = load_json(full)
            if isinstance(candidate, dict) and is_found(candidate):
                candidate, stamps = found_and_stamps(candidate)
        candidate = read_file(candidate, path, table, warnings, props_layer)
        own = path not in shipped_defaults and not props_layer
        if is_found(candidate):
            bind_found(candidate, catalogue, own=own)
            note_unplaced(unplaced, path, candidate)
            found = candidate
            loaded.append(path)
            continue
        room_overlay.bind_rooms(candidate, catalogue, own=own)
        bind_spaces(candidate, catalogue, own=own)
        note_unplaced(unplaced, path, candidate)
        layer(under, candidate)
        note_layer(index_of, paths, path, index, candidate)
        layer(merged, candidate)
        loaded.append(path)
    revalidate(merged, catalogue, warnings)
    return make_overlay(merged, base=under, warnings=warnings, unplaced=unplaced, sources=loaded,
                        found=found, found_land=(found_land or {}) if found else {},
                        provenance_index=index_of, provenance_paths=paths, found_stamps=stamps)


def make_overlay(data, base=None, warnings=None, unplaced=None, sources=None, found=None, found_land=None,
                 provenance_index=None, provenance_paths=None, found_stamps=None):
    return GodotObject("MapOverlay", {
        "space_ids": None, "data": data, "base": data if base is None else base, "error": "",
        "warnings": [] if warnings is None else warnings, "unplaced": {} if unplaced is None else unplaced, "compiled": "",
        "sources": [] if sources is None else sources, "found": {} if found is None else found,
        "found_land": {} if found_land is None else found_land,
        "provenance_index": {} if provenance_index is None else provenance_index,
        "provenance_paths": [] if provenance_paths is None else provenance_paths,
        "_resolved": {}, "forgotten": 1, "_resolved_for": 0,
        "_memo_owner": MAIN_THREAD, "_warned_sites": {}, "_warned_lock": native("Mutex"), "_map_facts": {}, "_map_facts_stamp": [],
        "_bound": native("WeakRef"), "bound_to": None, "seeding": NULL_CALLABLE, "_warned_unseeded": False, "said": {},
        "snapshot_of": -1, "looks": NULL_CALLABLE, "look_rule": Opaque("callable", "GDScript::resolve"), "_unbaked_told": False,
        "_found_stamps": {} if found_stamps is None else found_stamps})


def claim(overlay):
    overlay.props["_memo_owner"] = MAIN_THREAD


def forget_resolved(overlay):
    overlay.props["_resolved"].clear()
    overlay.props["_map_facts"].clear()
    overlay.props["forgotten"] += 1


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


def portable_key(key, catalogue):
    """OverlayKeys.portable_key(): a map id with no MUME id as its lineage key (`mm:<id>`), any other key as it is."""
    if catalogue is None or key not in catalogue.rooms or str(catalogue.rooms[key].get("server_id", "")):
        return key
    return catalogue.stable_key(key)


def portable_space_id(space, catalogue):
    return space_ids.map_space_id(space, lambda part: portable_key(part, catalogue))


def same(a, b):
    """OverlayIO.same(): numbers equal within Godot's is_equal_approx, arrays and dictionaries item by item, anything else by kind and value."""
    numbers = (int, float)
    if isinstance(a, numbers) and isinstance(b, numbers) and not isinstance(a, bool) and not isinstance(b, bool):
        return gm.is_equal_approx(float(a), float(b))
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(same(x, y) for x, y in zip(a, b))
    if isinstance(a, dict) and isinstance(b, dict):
        return len(a) == len(b) and all(key in b and same(item, b[key]) for key, item in a.items())
    return type(a) is type(b) and a == b


def inline(value):
    """OverlayIO.inline(): one line of JSON, the keys sorted, ", " and ": " between."""
    if isinstance(value, dict):
        if not value:
            return "{}"
        return "{" + ", ".join("%s: %s" % (stringify(str(key)), inline(value[key])) for key in sorted(value, key=str)) + "}"
    if isinstance(value, list):
        return "[" + ", ".join(inline(item) for item in value) + "]"
    return stringify(value)
