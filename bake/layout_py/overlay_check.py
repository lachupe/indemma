"""Whether a shipped overlay layer's entry is one the game reads: OverlaySchema.patch_error() for a terrain, region, area or room patch,
space_error() for a space, and the terrain names (src/shared/map/overlay_schema.gd, OverlayIO.read_file()). The bake's one Python owner
of these checks: overlay_load.read_file() stops on the first entry refused, with its reason, as OverlayIO did. Values are read as
Godot's JSON gives them (every number a float); a check answers as the GDScript does for the same value."""
from __future__ import annotations

import glob
import gzip
import json
import math
import os
import re
from itertools import pairwise

from bake.inputs import hall_outline
from bake.inputs.tree_flag import UP_A_TREE
from bake.layout_py import godot_math as gm
from bake.layout_py import map_layout, space_ids, space_schema
from bake.layout_py.godot_values import godot_str
from bake.room_rules import model_doors
from bake.room_rules.room_facts import world
from bake.shared import dry_ground, grid, keys, mapxml, overlay_defaults, vocab, way_shape
from bake.shared import keyed_table
from bake.shared.boundary_kinds import BOUNDARY_KINDS
from bake.shared.common import PROJECT

RES = "res://"
MODEL_SUFFIX = ".glb"
MODEL_BUILT = "built"
AUTO = "auto"
IMPORTED_PIECES = keyed_table.PIECES
ROOM_HALF = 8.0
POSITION_REACH = 100000.0
FOOTPRINT_REACH = 256.0
INT64 = 2 ** 63 - 1

TERRAINS = vocab.terrain("every")
FIELDS = {
    "region": "name", "biome": "name", "masonry": "masonry", "wall_kit": "name", "dressed": "flag", "culture": "culture", "ground_color": "color", "palette": "color",
    "saturation": "scale", "environment": "environment", "sky": "sky", "look_sky": "sky", "building": "flag", "road_style": "road_style",
    "streets": "streets", "complex": "flag", "boundaries": "boundaries", "town_edge": "town_edge", "elven_roof": "elven_roof",
    "door_leaves": "door_leaves", "door_looks": "door_looks", "door_sizes": "door_sizes", "one_sided_doors": "one_sided_doors",
    "doorway_kits": "doorway_kits", "wall_kits_by_side": "wall_kits_by_side",
    "side_kinds": "side_kinds", "tree_scale": "scale", "vegetation": "scale", "variant": "variant", "canopy": "scale",
    "tree_height": "span", "dead_trees": "scale", "cobwebs": "variant", "eyes": "scale", "gloom": "scale", "filler": "filler",
    "snow": "scale", "land": "land", "suppress": "names", "accents": "names", "props": "props", "add": "props",
    "baked_props": "baked_props", "hand": "hand_props", "remove": "removals", "place": "places", "fingerprints": "fingerprints",
    "curated": "flag", "landmark": "landmark", "note": "text", "server_id": "text", "ways": "ways", "elevation": "elevation",
    "instance_grade": "instance_grade",
    "climb": "climb", "position": "position", "local": "local", "size": "size", "scale": "room_scale", "relief_scale": "relief_scale",
    "water_pace": "water_pace", "water_dry": "water_dry", "waterfall": "waterfall", "mist": "mist", "lamp": "lamp",
    "open_over_water": "flag", "waterfront": "waterfront", "stands_on": "stands_on",
    "particles": "reading_kind", "ground_cover": "reading_kind", "materials": "materials", "looks_out": "looks_out", UP_A_TREE: "flag",
    "way_models": "way_models", "built_floor": "built_floor", "house_model": "house_model", "by": "text", "house_group": "text", "house_inside": "flag", "house_stands": "flag",
    "house_in_place": "house_in_place", "ceiling_rise": "rise", "ceiling_hall": "text", "ceiling_unseen": "flag", "dome": "flag", "roof_state": "roof_state", "roof_open_side": "roof_side", "daylight": "flag",
    "house_words": "house_words", "envelope": "envelope", "path_course": "path_course", "trodden": "trodden", "way_stands": "way_stands",
}
SPACE_FIELDS = {
    "name": "name", "family": "family", "rooms": "keys", "add": "keys", "remove": "keys", "house_join": "keys", "rule": "rule",
    "seed": "key", "front": "way", "into": "key", "portals": "portals", "display": "display", "icon": "icon", "scale": "space_scale",
    "origin": "space_origin", "evidence": "text", "state": "state", "note": "text", "by": "text", "ground": "terrain", "floor": "floor",
    "heights": "heights", "layout": "layout", "kind": "space_kind", "taken_by": "space_ids", "model": "model", "below": "below",
    "model_height": "model_height", "model_scale": "model_scale", "model_shift": "model_shift", "stairwell_model": "model",
    "footing": "space_footing", "model_rim": "model_rim", "model_ruins": "space_flag", "house_model": "space_flag",
    "house_under": "space_flag", "house_apart": "space_flag", "one_roof": "one_roof", "town_gate": "town_gate", "earthworks": "earthworks", "hillside": "hillside", "ring_course": "ring_course", "wood_round": "wood_round", "frame": "frame",
    "parent": "space_parent", "number": "space_number", "aliases": "aliases", "walls": "space_walls", "members": "keys",
    "land": "space_land",
}

PLACEMENT_KEYS = ("at", "facing", "scale")
WAY_PLACEMENT_KEYS = ("at", "facing", "scale", "reach", "size", "drawn_by")
WAY_DRAWERS = ("city",)
PLACED_KEYS = ("prop", "at", "facing", "scale", "origin", "evidence", "n", "where", "amount")
ORIGINS = ("words", "reading", "hand", "seeded", "flag")
DOOR_LOOKS = ("growth", "rock", "ground", "fence", "wall", "stone", "inlay", "rockdoor")
DOOR_SIZE_RANGE = (0.25, 2.0)
ITEM_KINDS = ("baked", "reading", "list", "hand", "seed", "exit", "spot", "slot")
MASONRY = ("natural", "worked", "hewn")
MATERIAL_WALLS = ("dressed_stone", "rough_stone", "hewn_rock", "living_rock", "marble", "brick", "timber", "wattle", "earth", "hide",
                  "living_wood")
MATERIAL_FLOORS = ("flagstones", "cobbles", "tiles", "marble", "planks", "earth", "rushes", "carpet", "rock", "sand", "gravel", "broken")
MATERIAL_TONES = ("pale", "dark", "grey", "red", "warm", "green")
MATERIAL_CULTURES = ("dwarven", "numenorean", "elven", "silvan", "mannish", "dunlending", "hobbit", "orcish", "trollish")
MATERIAL_STATES = ("ruined", "forgotten", "abandoned", "neglected", "worn", "defiled")
MATERIAL_BASES = ("stated", "implied", "lore", "desc", "building", "region", "road", "named")
MATERIAL_ROOFS = ("timber", "stone", "hide")
MATERIAL_ROOF_STONES = ("slate", "dark_slate")
FLOOR_LOOKS = ("grand", "common", "ruby", "homes", "shrine", "market", "temple", "temple_panels")
ENVIRONMENTS = ("interior", "outdoor")
SKY_NAMES = ("open", "roofed", "underground")
ROAD_STYLES = ("trail", "dirt", "gravel", "paved")
STREET_FLOORS = ("earth", "sand", "gravel", "cobbles", "broken", "paved")
BOUNDARY_SIDES = ("west", "north", "east", "south")
PATH_COURSES = ("straight",)
HILL_COURSE_WIDTH = (1.6, 8.0)
TOWN_EDGE_KINDS = ("stone", "rock", "hedge", "none", "fence", "low_wall", "town_wall")
ELVEN_ROOFS = ("white_tile", "weathered_shingle")
ROOF_STATES = ("whole", "holed", "half", "gone", "unknown")
ROOF_SIDES = ("west", "north", "east", "south")
SIDE_KINDS = ("sea_edge", "open_water", "cliff", "crag", "scree", "ruin_wall", "thorns", "wood_edge", "brush", "fence", "bank", "hedge",
              "parapet", "low_wall", "earth_wall", "palisade", "town_wall", "railing")
SIDE_PARTS = ("kind", "height", "evidence", "along", "gate", "cliff", "seen", "make", "end_gaps")
RAIL_MAKES = ("rivendell_rail", "havens_rail", "havens_barricade", "rivendell_wood_rail", "rivendell_dark_rail", "lorien_rail", "lorien_screen", "orc_rail", "rivendell_trellis")
SIDE_HEIGHTS = ("low", "high")
SIDE_ALONG = ("west half", "east half", "north half", "south half", "west end", "east end", "north end", "south end")
SLOTS = ("floor_nw", "floor_ne", "floor_sw", "floor_se", "floor_center", "edge_north", "edge_south", "edge_east", "edge_west")
HEIGHTS = ("stated",)
FOOTINGS = ("cut", "draped")
TOWN_GATES = ("great",)
ENVELOPE_PARTS = ("place", "preset", "reach", "edge", "dressing", "glow", "pitch", "mist", "sides", "origin", "evidence")
ENVELOPE_PRESETS = ("cavern", "hall", "chasm")
ENVELOPE_EDGES = ("dark", "rock", "drop")
ENVELOPE_DRESSING = ("stalagmite", "boulder", "rubble", "pillar_row", "water")
ENVELOPE_GLOW_AT = ("middle", "north", "east", "south", "west", "northeast", "northwest", "southeast", "southwest", "below")
ENVELOPE_ORIGINS = ("reading", "hand")
ENVELOPE_REACH = (4.0, 96.0)
ENVELOPE_PITCH = (4.0, 32.0)
ENVELOPE_STRENGTH_MOST = 2.0
ENVELOPE_SIDE_EDGES = ("wall", "rim", "drop", "open")
ENVELOPE_RECESSES_MOST = 6
ENVELOPE_DOORS = ("boulder",)
LAMP_KINDS = ("torch", "fire", "campfire", "lamp", "fungus", "lava", "glow", "wall_torches", "great_fire")
LAMP_FROM = ("north", "east", "south", "west", "northeast", "northwest", "southeast", "southwest", "above", "below")
SPACE_KINDS = ("dark tower", "tower", "gate", "keep", "temple", "barrow", "mine", "cave", "inn", "hut", "house", "stair", "shaft", "door",
               "path", "town", "village", "wreck")
FLOORS = ("cave", "rooms")
BELOW = ("shown", "hidden", "seen")
LAYOUTS = ("held", "named", "over")
SPACE_ORIGINS = ("rule", "hand", "pandora")
SPACE_WALLS = ("dungeon",)
SPACE_STATES = (space_ids.REJECTED, space_schema.ACCEPTED)
PORTAL_LOOKS = ("none", "door", "model", "unseen")
LINE_ORIGINS = ("hand", "macro", "relax", "pandora", "relief", "reading")
CLIMB_RISE = (0.3, 13.8)
CLIMB_RUN = (3.0, 12.5)
CLIMB_ALONG = 6.5
CLIMB_KINDS = ("path", "stairs", "slope", "bank")
CLIMB_LAYS = ("flank", "face")
CLIMB_LANES = 3
CLIMB_SEEDS = 9973
LAND_FORM = {"ridge": (0.0, 2.0), "spires": (0.0, 2.0), "knolls": (0.0, 2.0), "terrace": (0.0, 1.0), "relief": (0.0, 1.0)}
EXACT_HAND_COMMON = ("prop", "pieces", "anchor", "facing", "height", "tint", "evidence")
EXACT_HAND_ANCHORS = {"wall": ("side", "along", "off", "up"), "floor": ("at",), "ceiling": ("at", "drop")}
EXACT_HAND_SIDES = ("north", "east", "south", "west")
EXACT_HAND_TALLEST = 40.0
EXACT_HAND_STATES = ("whole", "worn", "ruined", "broken", "out", "empty")
IN_PLACE_ICONS = ("house", "hut", "tower", "chapel")
BAKED_KEYS = ("prop", "origin", "evidence", "n", "where", "builder", "source", "rule", "material", "make", "size", "state", "also", "amount",
              "on", "faded", "few")
AMOUNT_WORDS = ("one", "few", "many", "covers", "littered")
WATERFRONT_KINDS = ("pier", "jetty", "dock", "landing", "quay", "vessel")
WATERFRONT_PARTS = ("kind", "deck", "water_sides", "ruined", "evidence", "hull")
WATERFALL_PARTS = ("side", "partner", "role", "basis", "origin", "evidence", "corner", "behind", "cascade")
HEX = "0123456789abcdefABCDEF"


def number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def finite_number(value):
    return number(value) and math.isfinite(float(value))


def among(value, choices):
    return isinstance(value, str) and value in choices


def strip_edges(text):
    start, end = 0, len(text)
    while start < end and ord(text[start]) <= 32:
        start += 1
    while end > start and ord(text[end - 1]) <= 32:
        end -= 1
    return text[start:end]


def blank(value):
    return not isinstance(value, str) or not strip_edges(value)


def html_is_valid(text):
    color = text[1:] if text.startswith("#") else text
    return len(color) in (3, 4, 6, 8) and all(c in HEX for c in color)


def is_valid_hex_number(text):
    if not text:
        return False
    start = 1 if len(text) != 1 and text[0] in "+-" else 0
    return all(c in HEX for c in text[start:])


def is_valid_int(text):
    if not text:
        return False
    start = 1 if len(text) != 1 and text[0] in "+-" else 0
    return all(c in "0123456789" for c in text[start:])


def to_int(text):
    return max(-INT64 - 1, min(INT64, int(text)))


def is_valid_ascii_identifier(text):
    return bool(text) and not text[0].isdigit() and all(c == "_" or ("a" <= c.lower() <= "z") or c in "0123456789" for c in text)


def get_slice(text, delimiter, index):
    parts = text.split(delimiter)
    return parts[index] if index < len(parts) else ""


def truncated(value):
    return int(value) if math.isfinite(float(value)) else None


def each(value):
    """What GDScript's `for x in value` walks, or None where it cannot walk it."""
    if isinstance(value, (list, str)):
        return list(value)
    if isinstance(value, dict):
        return list(value.keys())
    if number(value) and math.isfinite(float(value)):
        return [0.0] if float(value) > 0.0 else []
    return None


def text_of(value):
    return godot_str(value) if isinstance(value, (str, int, float)) and not isinstance(value, bool) else json.dumps(value)


def listed(words):
    return "[%s]" % ", ".join('"%s"' % word for word in words)


def resource_exists(path):
    return isinstance(path, str) and path.startswith(RES) and os.path.isfile(os.path.join(PROJECT, path[len(RES):]))


def valid_house_model(value):
    if not isinstance(value, str) or not resource_exists(value):
        return False
    if value.endswith(".tscn"):
        return bool(model_doors.standing_house(value))
    if value.startswith(model_doors.PLANS):
        return value.endswith(".json") and bool(model_doors.standing_house(value))
    return value.endswith(MODEL_SUFFIX)


def imported_pieces(project=PROJECT):
    return keyed_table.load(os.path.join(project, IMPORTED_PIECES))["pieces"]


def known_prop(name):
    return isinstance(name, str) and world.kind_of(name) in world.prop_rules()["kinds"]


def valid_room_key(value):
    if not isinstance(value, str):
        return False
    key = value
    if key.startswith(keys.LINEAGE_PREFIX):
        key = key[len(keys.LINEAGE_PREFIX):]
    elif key.startswith(keys.SERVER_PREFIX):
        key = key[len(keys.SERVER_PREFIX):]
    return is_valid_int(key) and to_int(key) >= 0 and str(to_int(key)) == key


def valid_way(key):
    if not isinstance(key, str):
        return False
    way = space_ids.way_of(key)
    return valid_room_key(way[0]) and (way[1] in BOUNDARY_SIDES or way[1] in map_layout.VERTICAL)


def valid_model(value):
    if not isinstance(value, str):
        return False
    if value == MODEL_BUILT:
        return True
    drawn = value.lower().endswith(MODEL_SUFFIX) or (value.startswith(model_doors.SHELLS) and value.endswith(".json"))
    return value.startswith(RES) and drawn and resource_exists(value)


def valid_room_groups(value):
    return isinstance(value, list) and len(value) > 0 and all(
        isinstance(group, list) and len(group) >= 2 and all(valid_room_key(key) for key in group) and len(set(map(str, group))) == len(group)
        for group in value)


def valid_portal_field(field, given, said, across):
    if field == "at":
        return isinstance(given, list) and len(given) == 2 and finite_number(given[0]) and finite_number(given[1])
    if field == "size":
        return isinstance(given, list) and len(given) == 2 \
            and all(finite_number(axis) and float(axis) > 0.0 and float(axis) * grid.CELL_UNITS <= FOOTPRINT_REACH for axis in given)
    if field == "offset":
        return isinstance(given, list) and len(given) == 2 and all(finite_number(axis) and abs(float(axis)) <= FOOTPRINT_REACH for axis in given)
    if field == "facing":
        return finite_number(given)
    if field == "own":
        return isinstance(given, bool)
    if field == "claim":
        return given is True and "size" in said
    if field == "over_line":
        return across and finite_number(given) and 0.0 < float(given) <= FOOTPRINT_REACH and "size" in said
    if field == "look":
        return among(given, PORTAL_LOOKS) and (given != space_schema.LOOK_UNSEEN or across)
    if field == "stands":
        return given == "room"
    if field == "icon":
        return among(given, map_layout.ICONS) and across
    if field == "model":
        return valid_model(given) and across
    if field == "evidence":
        return isinstance(given, str)
    if field == "sized":
        return across and finite_number(given) and 2.0 <= float(given) <= 32.0
    if field == "sized_front":
        return finite_number(given) and 0.0 <= float(given) <= 1.0 and "sized" in said
    if field == "sink":
        return finite_number(given) and 0.0 <= float(given) <= 4.0 and "sized" in said
    return False


def valid_portals(value):
    if not isinstance(value, dict):
        return False
    for key, said in value.items():
        if key != space_schema.MAIN_WAY and not valid_way(key):
            return False
        if not isinstance(said, dict):
            return False
        across = key == space_schema.MAIN_WAY or space_ids.way_of(key)[1] in BOUNDARY_SIDES
        if not all(valid_portal_field(str(field), given, said, across) for field, given in said.items()):
            return False
    return True


def valid_space_value(kind, value):
    if kind in ("display", "icon", "space_scale") and value == AUTO:
        return True
    if kind == "name":
        return not blank(value)
    if kind == "text":
        return isinstance(value, str)
    if kind == "key":
        return valid_room_key(value)
    if kind == "keys":
        return isinstance(value, list) and all(valid_room_key(key) for key in value)
    if kind == "rule":
        return among(value, map_layout.RULES)
    if kind == "display":
        return among(value, tuple(space_schema.DISPLAYS.values()))
    if kind == "icon":
        return among(value, map_layout.ICONS)
    if kind == "space_origin":
        return among(value, SPACE_ORIGINS)
    if kind == "terrain":
        return among(value, TERRAINS)
    if kind == "state":
        return among(value, SPACE_STATES)
    if kind == "space_kind":
        return among(value, SPACE_KINDS)
    if kind == "family":
        return isinstance(value, str) and is_valid_ascii_identifier(value) and value == value.lower()
    if kind in ("aliases", "space_ids"):
        return isinstance(value, list) and not any(blank(item) for item in value)
    if kind == "floor":
        return among(value, FLOORS)
    if kind == "heights":
        return among(value, HEIGHTS)
    if kind == "below":
        return among(value, BELOW)
    if kind == "layout":
        return among(value, LAYOUTS)
    if kind == "frame":
        return space_ids.valid_frame(value)
    if kind == "space_parent":
        return isinstance(value, str)
    if kind == "space_scale":
        return finite_number(value) and 0.0 < float(value) <= 1.0
    if kind == "space_number":
        return finite_number(value) and float(value) >= 0.0 and float(value) == math.floor(float(value))
    if kind == "space_land":
        return among(value, ("rooms", "seat"))
    if kind == "space_footing":
        return among(value, FOOTINGS)
    if kind == "town_gate":
        return among(value, TOWN_GATES)
    if kind == "space_flag":
        return isinstance(value, bool)
    if kind == "one_roof":
        return isinstance(value, bool) or valid_room_groups(value)
    if kind == "space_walls":
        return among(value, SPACE_WALLS)
    if kind == "model_rim":
        return finite_number(value) and 0.0 <= float(value) <= 1.0
    if kind == "model":
        return valid_model(value)
    if kind == "model_height":
        return finite_number(value) and float(value) > 0.0
    if kind == "model_scale":
        return finite_number(value) and 0.0 < float(value) <= 3.0
    if kind == "model_shift":
        return isinstance(value, list) and len(value) == 2 and finite_number(value[0]) and finite_number(value[1])
    if kind == "earthworks":
        return valid_earthworks(value)
    if kind == "hillside":
        return valid_hillside(value)
    if kind == "ring_course":
        return valid_ring_course(value)
    if kind == "wood_round":
        return valid_wood_round(value)
    if kind == "way":
        return valid_way(value)
    if kind == "portals":
        return valid_portals(value)
    return False


def space_error(patch):
    """OverlaySchema.space_error(): '' where a space's entry is one the game reads, else the first fault."""
    if "members" in patch and not space_ids.is_rejected(patch):
        return "'members' only lists the rooms a rejection (\"state\": \"rejected\") turns down; a hand's space lists its rooms as 'rooms'"
    for key, value in patch.items():
        if key not in SPACE_FIELDS:
            return "Unknown field '%s'" % key
        if not valid_space_value(SPACE_FIELDS[key], value):
            if key == "model":
                return "Invalid value for 'model': %s is not the res:// path of an existing .glb or shell plan" % text_of(value)
            return "Invalid value for '%s'" % key
    return ""


def patch_error(patch, hall=None):
    """OverlaySchema.patch_error(): '' where a terrain, region, area or room patch is one the game reads, else the first fault. A room of
    a great hall has its ground, `hall` (hall_outline.Ground), and its hand's things stand anywhere on it."""
    for key, value in patch.items():
        if key not in FIELDS:
            return "Unknown field '%s'" % key
        if FIELDS[key] == "hand_props":
            problem = hand_error(value, hall)
            if problem:
                return "Invalid value for '%s': %s" % (key, problem)
        elif not valid_value(FIELDS[key], value):
            return "Invalid value for '%s'" % key
    return ""


def per_side(value, ok):
    return isinstance(value, dict) and all(side in BOUNDARY_SIDES and ok(said) for side, said in value.items())


def valid_item_id(item):
    kind = get_slice(item, ":", 0)
    rest = item[len(kind) + 1:]
    if ":" not in item or kind not in ITEM_KINDS or not rest:
        return False
    if kind == "exit":
        return rest in ("up", "down") or rest in BOUNDARY_SIDES
    if kind in ("spot", "slot"):
        return strip_edges(rest) == rest and " " not in rest
    ordinal = get_slice(rest, "#", 1)
    return "#" in rest and is_valid_int(ordinal) and to_int(ordinal) >= 0 and bool(get_slice(rest, "#", 0))


def item_in(item, lists):
    return isinstance(item, str) and valid_item_id(item) and get_slice(item, ":", 0) in lists


def valid_placement(placed, allowed):
    if any(key not in allowed for key in placed):
        return False
    if "at" in placed:
        at = placed["at"]
        if not isinstance(at, list) or len(at) not in (2, 3) or not all(finite_number(axis) and abs(float(axis)) <= ROOM_HALF for axis in at):
            return False
    if "facing" in placed and not finite_number(placed["facing"]):
        return False
    if "drawn_by" in placed and not among(placed["drawn_by"], WAY_DRAWERS):
        return False
    return "scale" not in placed or (finite_number(placed["scale"]) and 0.0 < float(placed["scale"]) <= 4.0)


def valid_prop(entry):
    if isinstance(entry, str):
        return known_prop(entry)
    if not isinstance(entry, dict) or not known_prop(entry.get("prop")):
        return False
    if "origin" in entry and not among(entry["origin"], ORIGINS):
        return False
    if "evidence" in entry and not isinstance(entry["evidence"], str):
        return False
    if "n" in entry and not (finite_number(entry["n"]) and 1.0 <= float(entry["n"]) <= 99.0):
        return False
    if "where" in entry and not isinstance(entry["where"], str):
        return False
    if "amount" in entry and not among(entry["amount"], AMOUNT_WORDS):
        return False
    return valid_placement(entry, PLACED_KEYS)


def valid_baked(entry):
    if not isinstance(entry, dict) or not known_prop(entry.get("prop")):
        return False
    if any(key not in BAKED_KEYS for key in entry):
        return False
    if "origin" in entry and not among(entry["origin"], ORIGINS):
        return False
    if "amount" in entry and text_of(entry["amount"]) not in AMOUNT_WORDS:
        return False
    if "on" in entry and not known_prop(entry["on"]):
        return False
    if any(key in entry and not isinstance(entry[key], bool) for key in ("faded", "few")):
        return False
    return "n" not in entry or (finite_number(entry["n"]) and 1.0 <= float(entry["n"]) <= 99.0)


def hand_error(value, hall=None):
    if not isinstance(value, list):
        return "a hand list is a list"
    for index, entry in enumerate(value):
        if isinstance(entry, dict) and "anchor" in entry:
            problem = exact_hand_error(entry, hall)
            if problem:
                return "hand line %d: %s" % (index, problem)
        elif not valid_prop(entry):
            return "hand line %d is not a valid prop" % index
    return ""


def exact_hand_error(line, hall=None):
    anchor = line.get("anchor")
    if not isinstance(anchor, str) or anchor not in EXACT_HAND_ANCHORS:
        return "anchor must be one of %s" % listed(EXACT_HAND_ANCHORS)
    if "n" in line:
        return "an exact line is one item: no `n`"
    wanted = EXACT_HAND_COMMON + EXACT_HAND_ANCHORS[anchor]
    for key in wanted:
        if key not in line:
            return "missing `%s`" % key
    for key in line:
        if key not in wanted and key != "state":
            return "`%s` is not a field of a %s line" % (key, anchor)
    if "state" in line and not among(line["state"], EXACT_HAND_STATES):
        return "`state` is one of %s" % listed(EXACT_HAND_STATES)
    if not known_prop(line["prop"]):
        return "`prop` names no known kind"
    pieces = line["pieces"]
    if not isinstance(pieces, list) or not pieces:
        return "`pieces` is a non-empty list of catalogue keys"
    for piece in pieces:
        if not isinstance(piece, str) or piece not in imported_pieces():
            return "piece %s is not in data/props/imported_pieces.json" % text_of(piece)
    if not finite_number(line["facing"]) or abs(float(line["facing"])) > 360.0:
        return "`facing` is degrees, -360..360"
    if not finite_number(line["height"]) or not 0.0 < float(line["height"]) <= EXACT_HAND_TALLEST:
        return "`height` is metres over 0"
    tint = line["tint"]
    if not isinstance(tint, str) or not (tint == "none" or (len(tint) == 7 and tint.startswith("#") and is_valid_hex_number(tint[1:])
                                                             and tint[1] not in "+-")):
        return "`tint` is \"none\" or \"#rrggbb\""
    if blank(line["evidence"]):
        return "`evidence` is a non-empty text"
    if anchor == "wall":
        if not among(line["side"], EXACT_HAND_SIDES):
            return "`side` is one of %s" % listed(EXACT_HAND_SIDES)
        if not finite_number(line["along"]) or not 0.0 <= float(line["along"]) <= 1.0:
            return "`along` is 0..1"
        if not finite_number(line["off"]) or not 0.0 <= float(line["off"]) <= ROOM_HALF * 2.0:
            return "`off` is metres into the room, 0..%.0f" % (ROOM_HALF * 2.0)
        if not finite_number(line["up"]) or not -float(line["height"]) <= float(line["up"]) <= EXACT_HAND_TALLEST:
            return "`up` is metres over the floor, or under it by the item's height at the most"
        return ""
    at = line["at"]
    if not isinstance(at, list) or len(at) != 2:
        return "`at` is [east, north]"
    if not all(finite_number(axis) and (hall is not None or abs(float(axis)) <= ROOM_HALF) for axis in at):
        return "`at` lies within %.0f of the room's middle" % ROOM_HALF
    if hall is not None and not hall_outline.stands(hall, float(at[0]), float(at[1])):
        return "`at` lies on the floor of the room's hall, inside its rock"
    if anchor == "ceiling" and (not finite_number(line["drop"]) or not 0.0 <= float(line["drop"]) <= EXACT_HAND_TALLEST):
        return "`drop` is metres down from the ceiling"
    return ""


def envelope_side_fault(side, entry):
    """OverlaySchema.valid_envelope_side() of side `side` (its name checked too): '' when valid, else what is wrong."""
    if side not in BOUNDARY_SIDES or not isinstance(entry, dict) or not among(entry.get("edge"), ENVELOPE_SIDE_EDGES):
        return "side %s %r" % (side, entry)
    for part, value in entry.items():
        if part == "edge":
            continue
        if part == "recesses":
            if not finite_number(value) or float(value) != math.floor(float(value)) or not 0.0 <= float(value) <= ENVELOPE_RECESSES_MOST:
                return "side %s recesses %r" % (side, value)
        elif part == "door":
            if not among(value, ENVELOPE_DOORS):
                return "side %s door %r" % (side, value)
        elif part == "origin":
            if not among(value, ENVELOPE_ORIGINS):
                return "side %s origin %r" % (side, value)
        elif part == "evidence":
            if blank_text(value):
                return "side %s evidence" % side
        else:
            return "side %s part %s" % (side, part)
    return ""


def blank_text(value):
    return not isinstance(value, str) or not value


def envelope_fault(value):
    """OverlaySchema.valid_envelope(): '' when valid, else what is wrong."""
    if not isinstance(value, dict):
        return "not an object"
    for part in value:
        if part not in ENVELOPE_PARTS:
            return "unknown part %s" % part
    if blank_text(value.get("place")):
        return "no place"
    if not among(value.get("preset"), ENVELOPE_PRESETS):
        return "preset %r" % value.get("preset")
    if not among(value.get("edge"), ENVELOPE_EDGES):
        return "edge %r" % value.get("edge")
    if not among(value.get("origin"), ENVELOPE_ORIGINS):
        return "origin %r" % value.get("origin")
    if blank_text(value.get("evidence")):
        return "no evidence"
    reach = value.get("reach")
    if not finite_number(reach) or not ENVELOPE_REACH[0] <= float(reach) <= ENVELOPE_REACH[1]:
        return "reach %r" % reach
    dressing = value.get("dressing", [])
    if not isinstance(dressing, list) or not all(among(item, ENVELOPE_DRESSING) for item in dressing):
        return "dressing %r" % dressing
    if "pitch" in value and (not finite_number(value["pitch"]) or not ENVELOPE_PITCH[0] <= float(value["pitch"]) <= ENVELOPE_PITCH[1]):
        return "pitch %r" % value["pitch"]
    if "mist" in value and not isinstance(value["mist"], bool):
        return "mist %r" % value["mist"]
    if "sides" in value:
        if not isinstance(value["sides"], dict):
            return "sides %r" % value["sides"]
        for side, entry in value["sides"].items():
            wrong = envelope_side_fault(side, entry)
            if wrong:
                return wrong
    if "glow" in value:
        glow = value["glow"]
        if not isinstance(glow, dict) or any(part not in ("color", "strength", "at") for part in glow):
            return "glow %r" % glow
        color = glow.get("color")
        if not isinstance(color, str) or len(color) != 6 or not is_valid_hex_number(color):
            return "glow colour %r" % color
        strength = glow.get("strength", 1.0)
        if not finite_number(strength) or not 0.0 < float(strength) <= ENVELOPE_STRENGTH_MOST:
            return "glow strength %r" % strength
        if not among(glow.get("at", "middle"), ENVELOPE_GLOW_AT):
            return "glow at %r" % glow.get("at")
    return ""


def valid_materials(value):
    if not isinstance(value, dict):
        return False
    if "floor_finish" in value and value.get("floor") != "rock":
        return False
    lists = {"walls": MATERIAL_WALLS, "floor": MATERIAL_FLOORS, "family": MASONRY, "tone": MATERIAL_TONES, "culture": MATERIAL_CULTURES,
             "state": MATERIAL_STATES, "roof": MATERIAL_ROOFS, "roof_stone": MATERIAL_ROOF_STONES, "floor_finish": ("smooth",), "floor_look": FLOOR_LOOKS}
    for part, said in value.items():
        if part in lists:
            if not among(said, lists[part]):
                return False
        elif part in ("rug", "evidence"):
            if not isinstance(said, str):
                return False
        elif part == "how":
            if not isinstance(said, dict):
                return False
            for field, how in said.items():
                if field not in ("walls", "floor", "culture", "state", "roof") or field not in value or not among(how, MATERIAL_BASES):
                    return False
        else:
            return False
    return True


def valid_provenance(key, value):
    if key == "origin":
        return among(value, LINE_ORIGINS)
    return isinstance(value, str)


def valid_climb(value):
    if not isinstance(value, dict) or not finite_number(value.get("rise")):
        return False
    for key, said in value.items():
        if key == "rise":
            ok = CLIMB_RISE[0] <= float(said) <= CLIMB_RISE[1]
        elif key == "run":
            ok = finite_number(said) and CLIMB_RUN[0] <= float(said) <= CLIMB_RUN[1]
        elif key == "along":
            ok = finite_number(said) and abs(float(said)) <= CLIMB_ALONG
        elif key == "kind":
            ok = among(said, CLIMB_KINDS)
        elif key == "lay":
            ok = among(said, CLIMB_LAYS)
        elif key == "lanes":
            ok = finite_number(said) and float(said) == math.floor(float(said)) and 1.0 <= float(said) <= CLIMB_LANES
        elif key == "seed":
            ok = finite_number(said) and float(said) == math.floor(float(said)) and 0.0 <= float(said) < CLIMB_SEEDS
        elif key in ("origin", "evidence"):
            ok = valid_provenance(key, said)
        else:
            ok = False
        if not ok:
            return False
    return True


def valid_position(value):
    if not isinstance(value, dict):
        return False
    for key, said in value.items():
        if key in ("at", "was"):
            if not isinstance(said, list) or not 2 <= len(said) <= 3:
                return False
            for index, axis in enumerate(said):
                if not finite_number(axis) or abs(float(axis)) > (space_ids.POSITION_STOREYS if index == 2 else POSITION_REACH):
                    return False
        elif key in ("keep", "over", "afloat"):
            if not isinstance(said, bool):
                return False
        elif key in ("origin", "evidence"):
            if not valid_provenance(key, said):
                return False
        else:
            return False
    return "at" in value or bool(value.get("keep", False))


def valid_local(value):
    if not isinstance(value, dict) or blank(value.get("space")):
        return False
    position = {key: said for key, said in value.items() if key != "space"}
    return not position or ("at" in position and "keep" not in position and valid_position(position))


def valid_size(value):
    if not isinstance(value, dict) or not isinstance(value.get("cells"), list):
        return False
    for key, said in value.items():
        if key in ("origin", "evidence"):
            if not valid_provenance(key, said):
                return False
        elif key not in ("cells", "in", "grow"):
            return False
    if "in" in value and value["in"] != "local":
        return False
    if "grow" in value and value["grow"] != "ne":
        return False
    cells = value["cells"]
    return len(cells) == 2 and all(finite_number(axis) and map_layout.ROOM_SIZE_MIN - 0.0001 <= float(axis) <= map_layout.ROOM_SIZE_MAX + 0.0001
                                   for axis in cells)


def valid_land(value):
    if not isinstance(value, dict):
        return False
    for key, said in value.items():
        if key == "rock":
            ok = isinstance(said, str) and html_is_valid(said)
        elif key == "strata_dip":
            ok = finite_number(said) and 0.0 <= float(said) <= 2.0
        elif key == "form":
            ok = isinstance(said, dict) and all(knob in LAND_FORM and finite_number(amount)
                                                and LAND_FORM[knob][0] <= float(amount) <= LAND_FORM[knob][1] for knob, amount in said.items())
        elif key == "evidence":
            ok = isinstance(said, str)
        else:
            ok = False
        if not ok:
            return False
    return True


def whole_in(value, low, high):
    whole = truncated(value) if number(value) else None
    return whole is not None and low <= whole <= high


def valid_filler(value):
    if not isinstance(value, dict):
        return False
    for key, part in value.items():
        if key == "band":
            ok = whole_in(part, 1, 5)
        elif key == "keep":
            ok = isinstance(part, list) and bool(part) and all(number(share) and 0.0 <= float(share) <= 1.0 for share in part)
        elif key in ("seeds", "kinds"):
            ok = valid_value("names", part) and bool(part)
        elif key == "height":
            ok = valid_value("span", part)
        elif key == "dead":
            ok = valid_value("scale", part) and float(part) <= 1.0
        elif key == "canopy":
            ok = isinstance(part, bool)
        else:
            ok = False
        if not ok:
            return False
    return True


def valid_wood_round(value):
    """A space's ring of its region's own trees (FEAT.769): `clear` cells stay open round its rooms, `band` cells of wood follow, five at most together."""
    if not isinstance(value, dict) or any(key not in ("clear", "band", "evidence") for key in value):
        return False
    for key, least, most in (("clear", 0, 3), ("band", 1, 5)):
        number = value.get(key)
        if not finite_number(number) or float(number) != round(float(number)) or not least <= number <= most:
            return False
    return value["clear"] + value["band"] <= 5 and isinstance(value.get("evidence"), str) and bool(value["evidence"].strip())


def valid_earthworks(value):
    if not isinstance(value, dict):
        return False
    if any(key not in ("storey", "bank", "fosse", "spans", "landings", "hedge", "evidence") for key in value):
        return False
    if "storey" in value:
        storey = value["storey"]
        if not finite_number(storey) or not gm.is_equal_approx(float(storey), gm.roundf(float(storey))):
            return False
    if "bank" not in value and "fosse" not in value:
        return False
    for part, measure in (("bank", "top"), ("fosse", "depth")):
        if part not in value:
            continue
        said = value[part]
        if not isinstance(said, dict) or not isinstance(said.get("line"), list) or not finite_number(said.get(measure)) \
                or not 0.0 < float(said[measure]) <= 2.0 * grid.LEVEL_HEIGHT:
            return False
        line = said["line"]
        if len(line) < 2 or not all(isinstance(point, list) and len(point) == 2 and finite_number(point[0]) and finite_number(point[1])
                                    for point in line):
            return False
    landings = value.get("landings", [])
    if not isinstance(landings, list) or not all(isinstance(box, list) and len(box) == 4 and all(finite_number(v) for v in box)
                                                 and box[0] < box[2] and box[1] < box[3] for box in landings):
        return False
    if "hedge" in value:
        from bake.inputs import town_hedge
        if town_hedge.fault(value["hedge"]):
            return False
    return "spans" not in value or (isinstance(value["spans"], list) and all(valid_room_key(key) for key in value["spans"]))


def valid_hillside(value):
    from bake.inputs import hillside_spec
    return hillside_spec.fault(value) == "" and all(valid_room_key(key) for group in ("rooms", "ramps", "over") for key in value.get(group, ()))


def valid_ring_course(value):
    from bake.inputs import ring_course
    return ring_course.fault(value) == ""


def valid_side_kinds(value):
    if not isinstance(value, dict):
        return False
    for side, entry in value.items():
        if side not in BOUNDARY_SIDES or not isinstance(entry, dict) or not among(entry.get("kind"), SIDE_KINDS):
            return False
        if any(part not in SIDE_PARTS for part in entry):
            return False
        if "height" in entry and not finite_number(entry["height"]) and not among(entry["height"], SIDE_HEIGHTS):
            return False
        if "along" in entry and not among(entry["along"], SIDE_ALONG):
            return False
        if "gate" in entry and not (isinstance(entry["gate"], bool) and entry["kind"] in ("fence", "hedge")):
            return False
        if "seen" in entry and not (isinstance(entry["seen"], bool) and bool(entry.get("gate", False))):
            return False
        if "cliff" in entry and not (isinstance(entry["cliff"], bool) and entry["kind"] == "sea_edge"):
            return False
        if ("make" in entry) != (entry["kind"] == "railing") or ("make" in entry and not among(entry["make"], RAIL_MAKES)):
            return False
        if "end_gaps" in entry:
            gaps = entry["end_gaps"]
            ends = ("west", "east") if side in ("north", "south") else ("south", "north")
            if entry["kind"] != "railing" or not isinstance(gaps, dict) or not gaps or any(
                    end not in ends or not finite_number(width) or width <= 0.0 for end, width in gaps.items()):
                return False
        if not isinstance(entry.get("evidence", ""), str):
            return False
    return True


def valid_looks_out(value):
    if not isinstance(value, dict) or not among(value.get("side", ""), ("north", "east", "south", "west", "all")):
        return False
    if any(part not in ("side", "note", "sees") for part in value):
        return False
    if "sees" in value:
        sees = value["sees"]
        if not isinstance(sees, list) or not sees or any(blank_text(each_one) for each_one in sees):
            return False
    return "note" not in value or isinstance(value["note"], str)


def valid_places(value):
    if not isinstance(value, dict):
        return False
    for item, placed in value.items():
        if not isinstance(item, str) or not valid_item_id(item) or get_slice(item, ":", 0) in ("list", "hand"):
            return False
        way = item in ("exit:up", "exit:down")
        if not isinstance(placed, dict) or not valid_placement(placed, WAY_PLACEMENT_KEYS if way else PLACEMENT_KEYS):
            return False
        if way and "size" in placed:
            size = placed["size"]
            if not isinstance(size, list) or len(size) != 2 or not all(finite_number(n) and 1.0 <= float(n) <= 2.0 * ROOM_HALF for n in size):
                return False
        if way and "reach" in placed and not (finite_number(placed["reach"]) and 0.0 < float(placed["reach"]) <= 2.0 * grid.LEVEL_HEIGHT):
            return False
    return True


def valid_hill_course(value):
    if not isinstance(value, dict) or not {"points", "width"} <= set(value) <= {"points", "width", "stairs"}:
        return False
    points, stairs = value["points"], value.get("stairs", [])
    if not isinstance(points, list) or len(points) < 2 or not isinstance(stairs, list):
        return False
    if not all(isinstance(point, list) and len(point) == 2 and all(finite_number(part) for part in point) for point in points):
        return False
    if any(points[i] == points[i + 1] for i in range(len(points) - 1)):
        return False
    if not finite_number(value["width"]) or not HILL_COURSE_WIDTH[0] <= float(value["width"]) <= HILL_COURSE_WIDTH[1]:
        return False
    if not all(finite_number(at) and float(at) == math.floor(float(at)) and 0 <= float(at) < len(points) - 1 for at in stairs):
        return False
    return all(float(a) < float(b) for a, b in pairwise(stairs))


def valid_path_course(value):
    if not isinstance(value, dict) or not value:
        return False
    for side, said in value.items():
        if side == "up":
            if not valid_hill_course(said):
                return False
            continue
        if side not in BOUNDARY_SIDES:
            return False
        if isinstance(said, list):
            if not said or not all(isinstance(cell, list) and len(cell) == 2 for cell in said):
                return False
        elif not among(said, PATH_COURSES):
            return False
    return True


def valid_waterfront(value):
    if not isinstance(value, dict) or not among(value.get("kind"), WATERFRONT_KINDS) or not among(value.get("deck", "planks"), ("planks", "logs", "stone")) \
            or not isinstance(value.get("ruined", False), bool) or not among(value.get("hull", "ship"), ("ship", "ferry")):
        return False
    sides = each(value.get("water_sides", []))
    if sides is None or not all(side in BOUNDARY_SIDES for side in sides):
        return False
    if any(part not in WATERFRONT_PARTS for part in value):
        return False
    return isinstance(value.get("evidence", ""), str)


def valid_stands_on(value):
    return isinstance(value, dict) and among(value.get("on"), ("building", "tree", "ship")) and not any(part not in ("on", "evidence") for part in value) \
        and isinstance(value.get("evidence", ""), str)


def valid_reading_kind(value):
    if not isinstance(value, dict) or blank_text(value.get("kind")):
        return False
    return all(part in ("kind", "amount", "family", "origin", "evidence") and isinstance(said, str) for part, said in value.items())


def valid_mist(value):
    if not isinstance(value, dict) or not finite_number(value.get("density")) or not 0.0 <= float(value["density"]) <= 0.5:
        return False
    sides = value.get("sides", "all")
    if isinstance(sides, str):
        if sides not in ("all", "water"):
            return False
    elif isinstance(sides, list):
        if not all(side in BOUNDARY_SIDES for side in sides):
            return False
    else:
        return False
    return all(part in ("density", "sides", "origin", "evidence") and (part not in ("origin", "evidence") or isinstance(said, str))
               for part, said in value.items())


def valid_waterfall(value):
    if not isinstance(value, dict) or not among(value.get("side", ""), ("", "west", "north", "east", "south")) \
            or not among(value.get("partner", "across"), ("across", "down", "up", "wall")) or not among(value.get("role", ""), ("", "top", "foot")):
        return False
    partner, side = value.get("partner", "across"), value.get("side", "")
    if partner != "across" and not side:
        return False
    if "corner" in value:
        here = BOUNDARY_SIDES.index(side) if side in BOUNDARY_SIDES else -1
        corner = value["corner"]
        there = BOUNDARY_SIDES.index(corner) if among(corner, BOUNDARY_SIDES) else -1
        if here < 0 or there < 0 or here % 2 == there % 2 or partner != "across":
            return False
    if "behind" in value and value["behind"] != "opening":
        return False
    if "drop" in value and "hole" in value:
        return False
    if "cascade" in value and ("drop" not in value or not isinstance(value["cascade"], str) or not value["cascade"].strip()):
        return False
    height = "drop" if "drop" in value else "hole"
    limit = grid.CELL_UNITS * (4 if "cascade" in value and "basin" in value else 1)
    if height in value and (partner != "wall" or not finite_number(value[height]) or not 1.0 <= float(value[height]) <= limit):
        return False
    if "basin" in value and ("drop" not in value or "behind" in value or not finite_number(value["basin"])
                             or not 1.0 <= float(value["basin"]) <= grid.CELL_UNITS):
        return False
    if "hole_high" in value and ("hole" not in value or not finite_number(value["hole_high"]) or not 1.0 <= float(value["hole_high"]) <= grid.CELL_UNITS):
        return False
    for part, said in value.items():
        if part in (height, "hole_high", "basin"):
            continue
        if part in ("width", "along"):
            if not finite_number(said) or (part == "width" and not 0.0 < float(said) <= grid.CELL_UNITS) \
                    or (part == "along" and abs(float(said)) > 0.5):
                return False
            continue
        if part not in WATERFALL_PARTS or not isinstance(said, str):
            return False
    return True


def valid_lamp(value):
    if not isinstance(value, dict) or not among(value.get("kind", ""), LAMP_KINDS):
        return False
    for part, said in value.items():
        if part not in ("kind", "from", "dark", "night", "tint", "origin", "evidence") or (part == "from" and not among(said, LAMP_FROM)) \
                or (part == "tint" and not (isinstance(said, str) and len(said) == 7 and said[0] == "#" and all(c in HEX for c in said[1:]))) \
                or (part in ("dark", "night") and not isinstance(said, bool)) or (part in ("origin", "evidence") and not isinstance(said, str)):
            return False
    return True


def valid_water_pace(value):
    if isinstance(value, dict):
        if any(part not in ("pace", "origin", "evidence") or (part != "pace" and not isinstance(said, str)) for part, said in value.items()):
            return False
        value = value.get("pace")
    return finite_number(value) and 0.0 <= float(value) <= 4.0


def valid_water_dry(value):
    return isinstance(value, dict) and among(value.get("ground", ""), dry_ground.GROUNDS) \
        and all(part in ("ground", "origin", "evidence") and isinstance(said, str) for part, said in value.items())


def valid_house_in_place(value):
    return isinstance(value, dict) and among(value.get("icon", ""), IN_PLACE_ICONS) and value.get("with", "") != "" and len(value) == 2


def valid_built_floor(value):
    if value is None or isinstance(value, bool):
        return True
    return isinstance(value, dict) and all(key in ("origin", "evidence") and isinstance(said, str) for key, said in value.items())


def valid_way_models(value):
    return isinstance(value, dict) and all(direction in ("up", "down") and not blank_text(model) for direction, model in value.items())


def valid_span(value):
    if not isinstance(value, list) or len(value) != 2 or not all(number(each_one) and 0.5 <= float(each_one) <= 40.0 for each_one in value):
        return False
    return float(value[0]) <= float(value[1])


def valid_house_words(value):
    said = {"walls": ("timber", "dressed_stone", "brick"), "roof": ("half", "holed")}
    if not isinstance(value, dict) or blank_text(value.get("from")) or not set(value) <= {"from", *said, *(part + "_quote" for part in said)}:
        return False
    parts = [part for part in said if part in value or part + "_quote" in value]
    return bool(parts) and all(among(value.get(part), said[part]) and not blank_text(value.get(part + "_quote")) for part in parts)


def valid_scale(value):
    return number(value) and math.isfinite(float(value)) and 0.0 <= float(value) <= 4.0


def valid_way_stands(value):
    return isinstance(value, dict) and all(side in BOUNDARY_SIDES and valid_way_stand(said) for side, said in value.items())


def valid_way_stand(said):
    if not isinstance(said, dict) or not isinstance(said.get("stands"), str):
        return False
    if not said["stands"]:
        return set(said) == {"stands"}
    return set(said) == {"stands", "quote", "opening"} and not blank_text(said["quote"]) and isinstance(said["opening"], bool)


CHECKS = {
    "way_stands": valid_way_stands,
    "color": lambda value: isinstance(value, str) and html_is_valid(value),
    "environment": lambda value: among(value, ENVIRONMENTS),
    "sky": lambda value: among(value, SKY_NAMES),
    "looks_out": valid_looks_out,
    "masonry": lambda value: among(value, MASONRY),
    "boundary_kind": lambda value: among(value, BOUNDARY_KINDS),
    "town_edge": lambda value: among(value, TOWN_EDGE_KINDS),
    "elven_roof": lambda value: among(value, ELVEN_ROOFS),
    "roof_state": lambda value: among(value, ROOF_STATES),
    "roof_side": lambda value: among(value, ROOF_SIDES),
    "culture": lambda value: among(value, MATERIAL_CULTURES),
    "road_style": lambda value: among(value, ROAD_STYLES),
    "streets": lambda value: among(value, STREET_FLOORS),
    "name": lambda value: not blank(value),
    "text": lambda value: isinstance(value, str),
    "rise": lambda value: number(value) and 0.0 <= float(value) <= 20.0,
    "scale": valid_scale,
    "house_words": valid_house_words,
    "variant": lambda value: whole_in(value, 0, 63),
    "span": valid_span,
    "names": lambda value: isinstance(value, list) and all(isinstance(entry, str) for entry in value),
    "flag": lambda value: isinstance(value, bool),
    "filler": valid_filler,
    "land": valid_land,
    "props": lambda value: isinstance(value, list) and all(valid_prop(entry) for entry in value),
    "hand_props": lambda value: not hand_error(value),
    "baked_props": lambda value: isinstance(value, list) and all(valid_baked(entry) for entry in value),
    "removals": lambda value: isinstance(value, list) and all(item_in(item, ("baked", "reading", "seed")) for item in value),
    "fingerprints": lambda value: isinstance(value, dict) and all(item_in(item, ("baked", "reading", "seed")) and not blank_text(said)
                                                                  for item, said in value.items()),
    "places": valid_places,
    "boundaries": lambda value: per_side(value, lambda word: among(word, BOUNDARY_KINDS)),
    "trodden": lambda value: per_side(value, lambda style: among(style, ROAD_STYLES)),
    "door_looks": lambda value: per_side(value, lambda word: among(word, DOOR_LOOKS)),
    "door_sizes": lambda value: per_side(value, lambda scale: finite_number(scale) and DOOR_SIZE_RANGE[0] <= float(scale) <= DOOR_SIZE_RANGE[1]),
    "door_leaves": lambda value: per_side(value, lambda word: not blank(word)),
    "one_sided_doors": lambda value: per_side(value, lambda word: not blank(word)),
    "doorway_kits": lambda value: per_side(value, lambda word: not blank(word)),
    "wall_kits_by_side": lambda value: per_side(value, lambda word: not blank(word)),
    "side_kinds": valid_side_kinds,
    "ways": lambda value: way_shape.valid_ways(value),
    "house_model": lambda value: valid_house_model(value),
    "house_in_place": valid_house_in_place,
    "built_floor": valid_built_floor,
    "way_models": valid_way_models,
    "path_course": valid_path_course,
    "instance_grade": lambda value: finite_number(value) and abs(float(value)) <= grid.LEVEL_HEIGHT,
    "elevation": lambda value: value is None or (finite_number(value) and abs(float(value)) <= 9.2),
    "climb": lambda value: value is None or valid_climb(value),
    "position": valid_position,
    "local": valid_local,
    "size": valid_size,
    "room_scale": lambda value: finite_number(value) and 0.0 < float(value) <= 1.0,
    "relief_scale": lambda value: finite_number(value) and 0.7 <= float(value) <= 1.0,
    "waterfront": valid_waterfront,
    "stands_on": valid_stands_on,
    "reading_kind": valid_reading_kind,
    "mist": valid_mist,
    "materials": valid_materials,
    "waterfall": valid_waterfall,
    "envelope": lambda value: not envelope_fault(value),
    "lamp": valid_lamp,
    "water_pace": valid_water_pace,
    "water_dry": valid_water_dry,
    "landmark": lambda value: isinstance(value, dict) and isinstance(value.get("family"), str)
    and ("slot" not in value or among(value["slot"], SLOTS)),
}


def valid_value(kind, value):
    check = CHECKS.get(kind)
    return check is not None and bool(check(value))


KEYED_DATA = ("data/**/*.json", "data/**/*.json.gz")
NOT_HAND = ("data/world/", "data/overlays/drafts/")
NO_ROOM_KEYS = ("data/props/meshy_kits/",)
ROOM_HOLDERS = ("rooms", "room", "summits", "gate_rooms")
NAMESPACED = re.compile(r"^([A-Za-z]{1,8}):+\d+$")
OTHER_IDS = ("cave", "compact", "enclosed", "house", "keep", "nook", "patch", "quarter", "small", "space", "special", "stack", "tower")
PREFIXED = re.compile(r"(?i)^(?:mm|mume)\s*:")
LIKE_A_KEY = re.compile(r"^(?:-?\d+|[A-Za-z]{1,8}:+\d+)$")
KEY_ENDS = re.compile(r"[ #|/]")


def keyed_files(project=PROJECT):
    found = {os.path.relpath(path, project).replace(os.sep, "/") for pattern in KEYED_DATA
             for path in glob.glob(os.path.join(project, pattern), recursive=True)}
    return sorted(rel for rel in found
                  if (rel.startswith("data/world/") and rel.endswith("_hand.json")) or not rel.startswith(NOT_HAND + NO_ROOM_KEYS))


def names_a_room(text, path):
    head = KEY_ENDS.split(text)[0]
    spaced = NAMESPACED.match(head)
    held = bool(path) and path[-1] in ROOM_HOLDERS and bool(LIKE_A_KEY.match(head))
    return held or bool(PREFIXED.match(text)) or (spaced is not None and spaced.group(1) not in OTHER_IDS)


def keys_in(value, stored, path=()):
    if isinstance(value, dict):
        for key, row in value.items():
            if stored and path == ("rooms",):
                yield key, path, row, True
            elif names_a_room(key, path):
                yield key, path, row, False
            yield from keys_in(row, stored, path + (key,))
    elif isinstance(value, list):
        for item in value:
            if isinstance(item, int) and not isinstance(item, bool):
                if path and path[-1] in ROOM_HOLDERS:
                    yield str(item), path, value, False
            elif isinstance(item, str):
                if names_a_room(item, path):
                    yield item, path, value, False
            else:
                yield from keys_in(item, stored, path)
    elif isinstance(value, str) and names_a_room(value, path):
        yield value, path, value, False


def key_faults(layer, name, ids, resolve):
    faults = []
    for key, path, row, stored in keys_in(layer, name in overlay_defaults.DEFAULTS):
        head = key if stored else KEY_ENDS.split(key)[0]
        known = resolve(head) is not None or (not stored and head.isdigit() and int(head) in ids)
        if not known:
            faults.append("%s: '%s' is no room of data/map (%s): %s" % (name, key, "/".join(path) or "top", json.dumps(row, ensure_ascii=False)[:200]))
    return faults


def shipped_key_faults(ids, resolve, project=PROJECT):
    faults = []
    for rel in keyed_files(project):
        path = os.path.join(project, rel)
        with (gzip.open if rel.endswith(".gz") else open)(path, "rt", encoding="utf-8") as handle:
            faults += key_faults(json.load(handle), rel, ids, resolve)
    return faults


def entry_error(group, key, patch, path):
    """The fault OverlayIO.read_file() stops the layer at `path` on for its entry `group`/`key`, or ''."""
    hall = hall_outline.of_hand(PROJECT, mapxml.default_map()).get(key) if group == "rooms" and "hand" in patch else None
    reason = space_error(patch) if group == "spaces" else patch_error(patch, hall)
    if reason:
        return "%s in %s/%s (%s)" % (reason, group, key, path)
    if group == "terrain" and key not in TERRAINS:
        return "Unknown terrain '%s' in %s" % (key, path)
    return ""
