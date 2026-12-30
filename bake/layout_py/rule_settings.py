"""RuleSettings (tools/found_gd/layout/rule_settings.gd): the space rules' and the layout's tunables, the built-in defaults or
data/world/rule_settings.json laid over them (RuleSettings.load_file, apply), as the object the layout state holds; and RulesHash.stamp
(tools/found_gd/layout/rules_hash.gd), the rules' digest found.json's header is checked against."""
from __future__ import annotations

import copy
import hashlib
import json
import os
import re

from bake.shared.keys import SERVER_PREFIX
from bake.layout_py.godot_values import GodotObject, native, load_json, var_to_str, godot_str
from bake.layout_py.map_layout import catalogue, put
from bake.room_rules.room_facts import words
from bake.shared import vocab

PATH = "res://data/world/rule_settings.json"
SCHEMA = 1
SOURCE_DEFAULT = "built-in defaults"
ROOM_WORDS = "data/vocab/room_words.json"
HOUSE_TYPES = "data/house_kit/house_types.json"
RULES_HASH_GD = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "tools", "found_gd", "layout", "rules_hash.gd")


def ledger(path=RULES_HASH_GD):
    with open(path, encoding="utf-8") as handle:
        text = handle.read()
    version = re.search(r"^const RULES_VERSION: int = (\d+)$", text, re.M)
    code = re.search(r'^const RULES_CODE: String = "([0-9a-f]{32})"$', text, re.M)
    if not version or not code:
        raise ValueError("%s: no RULES_VERSION or RULES_CODE line" % path)
    return int(version.group(1)), code.group(1)


RULES_VERSION, RULES_CODE = ledger()
POCKET_ROOMS = 6
WATER_ROOMS = 80
GRID_OFFSETS = "[(-1, 0, 0), (0, 1, 0), (1, 0, 0), (0, -1, 0)]"
LEGEND_DOOR = "legend_home"
RULE_WORDS = ("space_rules_map.DEATH_FIRE", "space_rules_map.DEATH_WATER", "space_rules_map.DEATH_FALL", "found_family.PERCH_WORDS",
              "found_family.CAVE_WORDS", "found_family.DEN_WORDS", "found_family.PATCH_WORDS", "found_family.BUILDING_WORDS",
              "space_kind.VILLAGE_NAMES", "space_kind.TOWN_NAMES",
              "sky_rule.OVERHEAD", "sky_rule.OPEN_TOP")

INT, FLOAT, STRING, STRINGS, FLOATS = "int", "float", "string", "Array[String]", "Array[float]"

DEFAULTS = (
    ("space_cut", INT, 10), ("space_covers", FLOAT, 0.9), ("space_text_sample", INT, 60), ("space_split_links", INT, 2),
    ("maze_beside", FLOAT, 0.1), ("maze_inside", INT, 6), ("maze_astray", FLOAT, 0.15), ("maze_odd", INT, 3),
    ("maze_odd_share", FLOAT, 0.03), ("maze_names", INT, 3), ("tower_storeys", INT, 3), ("tower_per_storey", INT, 2),
    ("tower_grow_least", INT, 12), ("tower_grow_per", INT, 3), ("keep_least", INT, 9), ("keep_most", INT, 40),
    ("house_max_rooms", INT, 8), ("house_roofs", INT, 3), ("house_cellars", INT, 4), ("cave_openings", INT, 3),
    ("cave_city_share", FLOAT, 0.3), ("cave_city_links", INT, 2), ("compact_least", INT, 8), ("compact_free", INT, 4),
    ("compact_terrain", STRINGS, ["CITY", "INDOORS", "TUNNEL", "CAVERN", "UNDERWATER"]), ("enclosed_least", INT, 2),
    ("enclosed_open_least", INT, 4), ("enclosed_island", FLOAT, 0.5), ("enclosed_hidden", FLOAT, 0.7),
    ("place_rules", STRINGS, ["tower", "keep", "house", "cave", "compact", "enclosed"]), ("place_pocket", INT, 40),
    ("place_cap", INT, 320), ("place_storey_cap", INT, 320), ("town_share", FLOAT, 0.15), ("city_rooms", INT, 60),
    ("name_tagged", FLOAT, 0.3), ("name_top", FLOAT, 0.6), ("name_pair", FLOAT, 0.8), ("name_second", FLOAT, 0.2),
    ("name_own_area_rooms", INT, 60), ("front_home", FLOAT, 5.0), ("front_both_ways", FLOAT, 8.0), ("front_horizontal", FLOAT, 4.0),
    ("front_odd", FLOAT, -10.0), ("front_door", FLOAT, 1.0), ("front_road", FLOAT, 1.0), ("front_multi", FLOAT, -2.0),
    ("front_open_built", FLOAT, 2.0), ("front_word", FLOAT, 3.0), ("front_ends", FLOAT, 0.5), ("front_far", FLOAT, -0.2),
    ("front_merged", FLOAT, 20.0), ("kind_entrance", FLOAT, 3.0), ("kind_own", FLOAT, 2.0), ("kind_front", FLOAT, 2.0),
    ("kind_door", FLOAT, 2.0), ("kind_name_share", FLOAT, 3.0), ("kind_text_share", FLOAT, 1.0), ("kind_said", FLOAT, 0.5),
    ("kind_rule_tower", FLOAT, 3.0), ("kind_rule_cave", FLOAT, 2.0), ("kind_rule_house", FLOAT, 1.5), ("kind_rule_keep", FLOAT, 2.0),
    ("fit_reach", INT, 12), ("miniature_floor", FLOAT, 0.25), ("max_stretch", FLOAT, 2.0), ("inside_spot", FLOAT, 7.0),
    ("inside_rooms", INT, 6), ("inside_floor", FLOAT, 0.2), ("tower_cells", INT, 2), ("stacked_storeys", INT, 3),
    ("model_cells", INT, 2), ("stairwell_spot", FLOAT, 5.0),
    ("vertical_scales", FLOATS, [1.0, 0.9, 0.8, 0.75, 2.0 / 3.0, 0.6, 0.5, 0.4, 1.0 / 3.0, 0.3, 0.25]), ("give_way", FLOAT, 0.8),
    ("detached_rooms", INT, 6), ("raised_reach", INT, 3), ("storey_levels", INT, 8),
    ("tower_hint", STRING, r"\b(?:tower|towers|lighthouse|spire|turret|watchtower|belfry|minaret|steeple)\b"),
    ("tree_words", STRING, r"\b(?:trees?|branch(?:es)?|treetops?|canopy|boughs?|trunk|talan|flets?|mallorn|oak|beech|pine)\b"),
    ("cliff_words", STRING, r"\b(?:cliffs?|scarp|escarpment|crag|precipice|ledge|rock face|bluff|ravine|gorge)\b"),
    ("maze_name", STRING, r"\b(?:lost|maze|labyrinth|shifting|confusing|bewildering)\b"),
    ("front_words", STRING, r"\b(?:gates?|entrance|door|doorway|outside|before|base of|foot of|mouth|threshold|porch|front)\b"),
    ("proper_of", STRING, r"\b(?:gates?|walls?|entrance|doors?|doorway|outskirts|edge|streets?|centre|center|square) (?:of|to|into) (?:the )?([A-Z][\w'-]+(?: [A-Z][\w'-]+)*)"),
    ("roadish", STRING, r"\b(?:road|trail|path|track|lane|way|street|bridge|ford|crossing|passage)\b"),
    ("camp_names", STRING, r"\b(?:camps?|encampment|outpost|fort|fortress|stockade|palisade|bivouac|garrison|keep|hold|halls?)\b"),
    ("stacked_words", STRING, r"\b(tree|trees|treetop|treehouse|branch|branches|bough|boughs|flet|talan|platform|canopy|trunk|limb|limbs|nest|web|webs|mallorn|crown|loft|attic|roof|rooftop|tower|turret|wall|walls|battlement|battlements|rampart|parapet|cellar|basement|crypt|well|pit|hole|burrow|underwater|beneath|under|bottom|lake|pool)\b"),
    ("bank_words", STRING, r"\b(north|south|east|west)(?:ern)?\s+(?:bank|side|shore)\b"),
    ("way_words", STRING, r"\b(?:stairs?|stairway|staircase|steps|path|trail|track|slope|ramp|ladder|climb\w*|scramble|cut into)\b"),
    ("roofed_words", STRING, r"\b(?:tunnels?|caverns?|caves?|underground|ceilings?|carved (?:out of|from|into)(?! (?:the |a |an |its )?(?:[a-z]+ )?(?:road|roads|wood|woodwork|wooden|bark|trees?|doors?|oak|city wall|figures?|statues?|lintel|beams?|posts?))|hewn(?![^.]{0,30}\b(?:oak|wood|wooden|timber|logs?|pine|beech|ash|planks?)\b)|(?<!michel |little )delvings?|rock walls?|walls? of (?:solid |living |bare )?(?:rock|stone)|stalactites?|vaulted)\b"),
    ("under_rock_words", STRING, r"\b(?:tunnels?|caverns?|caves?(?![- ]?bears?\b)|underground|carved (?:out of|from|into)(?! (?:the |a |an |its )?(?:[a-z]+ )?(?:road|roads|wood|woodwork|wooden|bark|trees?|doors?|oak|city wall|figures?|statues?|lintel|beams?|posts?))|hewn(?![^.]{0,30}\b(?:oak|wood|wooden|timber|logs?|pine|beech|ash|planks?)\b)|(?<!michel |little )delvings?|rock walls?|walls? of (?:solid |living |bare )?(?:rock|stone)|stalactites?)\b"),
    ("sunless_words", STRING, r"\b(?:underground|subterranean|beneath the (?:earth|mountains?|ground)|under the (?:earth|mountains?|ground))\b"),
    ("open_way_names", STRING, r"\b(?:street|road|way|lane|alley|avenue|square|bridge|ship|deck|foredeck|aftdeck|arcade|colonnade|portico|cloister|walkway|causeway)\b"),
    ("building_names", STRING, r"\b(?:inn|tavern|stables?|house|hall|shop|station|room|chamber|hut|cabin|tower|temple|guild|office|store)\b"),
    ("building_look_names", STRING, r"\b(?:house|home|manor|lodge|dwelling|halls?|hallway|temple|chapel|condo|condominium|inn|tavern)\b"),
    ("open_way_words", STRING, r"\b(?:arcade|colonnade|portico|cloister|covered (?:way|walk|walkway|street|road|bridge|passage|market)|on (?:the|this) (?:deck|bridge)|the deck of)\b"),
    ("opening_words", STRING, words.BUILT_IN["opening_words"]),
    ("opening_away", STRING, words.BUILT_IN["opening_away"]),
    ("opening_far", STRING, words.BUILT_IN["opening_far"]),
    ("gap_words", STRING, words.BUILT_IN["gap_words"]),
)
KINDS = (
    ["dark tower", r"\b(?:dark|black|evil|shadowy|sinister) (?:tower|spire|keep|fortress)\b"],
    ["tower", r"\b(?:tower|lighthouse|spire|turret|watchtower|belfry|minaret|steeple)\b"],
    ["gate", r"\b(?:gates?|gateway|gatehouse|portcullis|palisade|town walls?|city walls?|drawbridge)\b"],
    ["keep", r"\b(?:keep|castle|fortress|fort|citadel|stronghold|bastion|battlements?|ramparts?|palace)\b"],
    ["temple", r"\b(?:temple|shrine|chapel|sanctuary|altar)\b"],
    ["barrow", r"\b(?:barrows?|tombs?|crypts?|cairns?|mausoleum|sepulchre|catacombs?|grave|burial)\b"],
    ["mine", r"\b(?:mines?|mine shaft|mining|miners?|ore|lode|quarry|excavation)\b"],
    ["cave", r"\b(?:caves?|caverns?|grotto|tunnels?|burrow|den|lair|warrens?|underground)\b"],
    ["inn", r"\b(?:inn|tavern|pub|alehouse|taproom|common room)\b"],
    ["hut", r"\b(?:hut|huts|cottage|hovel|shack|cabin|shed|lean-to|shanty|hermitage)\b"],
    ["house", r"\b(?:hobbit[ -]holes?|house|home|farmhouse|smial|hall|manor|lodge|dwelling|shop|store|barn|stable|mill|workshop|bakery|smithy|forge)\b"],
    ["stair", r"\b(?:stairs?|stairway|staircase|stairwell|steps|flight)\b"],
    ["shaft", r"\b(?:shaft|chimney|pit|well(?!-)|hole|chute|ladder|rope|trapdoor)\b"],
)
KEYS = {
    "space.cut": "space_cut", "space.covers": "space_covers", "space.text_sample": "space_text_sample",
    "space.split_links": "space_split_links", "space.maze.beside": "maze_beside", "space.maze.inside": "maze_inside",
    "space.maze.astray": "maze_astray", "space.maze.odd": "maze_odd", "space.maze.odd_share": "maze_odd_share",
    "space.maze.names": "maze_names", "space.tower.storeys": "tower_storeys", "space.tower.per_storey": "tower_per_storey",
    "space.tower.grow_least": "tower_grow_least", "space.tower.grow_per": "tower_grow_per", "space.keep.least": "keep_least",
    "space.keep.most": "keep_most", "space.house.max_rooms": "house_max_rooms", "space.house.roofs": "house_roofs",
    "space.house.cellars": "house_cellars", "space.cave.openings": "cave_openings", "space.cave.city_share": "cave_city_share",
    "space.cave.city_links": "cave_city_links", "space.compact.least": "compact_least", "space.compact.free": "compact_free",
    "space.compact.terrain": "compact_terrain", "space.enclosed.least": "enclosed_least",
    "space.enclosed.open_least": "enclosed_open_least", "space.enclosed.island": "enclosed_island",
    "space.enclosed.hidden": "enclosed_hidden", "space.place.rules": "place_rules", "space.place.pocket": "place_pocket",
    "space.place.cap": "place_cap", "space.place.storey_cap": "place_storey_cap", "space.settlement.town_share": "town_share",
    "space.settlement.city_rooms": "city_rooms", "space.name.tagged": "name_tagged", "space.name.top": "name_top",
    "space.name.pair": "name_pair", "space.name.second": "name_second", "space.name.own_area_rooms": "name_own_area_rooms",
    "space.front.home": "front_home", "space.front.both_ways": "front_both_ways", "space.front.horizontal": "front_horizontal",
    "space.front.odd": "front_odd", "space.front.door": "front_door", "space.front.road": "front_road",
    "space.front.multi": "front_multi", "space.front.open_built": "front_open_built", "space.front.word": "front_word",
    "space.front.ends": "front_ends", "space.front.far": "front_far", "space.front.merged": "front_merged",
    "space.kind.entrance": "kind_entrance", "space.kind.own": "kind_own", "space.kind.front": "kind_front",
    "space.kind.door": "kind_door", "space.kind.name_share": "kind_name_share", "space.kind.text_share": "kind_text_share",
    "space.kind.said": "kind_said", "space.kind.rule.tower": "kind_rule_tower", "space.kind.rule.cave": "kind_rule_cave",
    "space.kind.rule.house": "kind_rule_house", "space.kind.rule.keep": "kind_rule_keep", "layout.fit_reach": "fit_reach",
    "layout.miniature_floor": "miniature_floor", "layout.max_stretch": "max_stretch", "layout.inside_spot": "inside_spot",
    "layout.inside_rooms": "inside_rooms", "layout.inside_floor": "inside_floor", "layout.tower_cells": "tower_cells",
    "layout.stacked_storeys": "stacked_storeys", "layout.model_cells": "model_cells", "layout.stairwell_spot": "stairwell_spot",
    "layout.vertical_scales": "vertical_scales", "layout.give_way": "give_way", "layout.detached_rooms": "detached_rooms",
    "layout.raised_reach": "raised_reach", "layout.storey_levels": "storey_levels", "words.tower_hint": "tower_hint",
    "words.tree": "tree_words", "words.cliff": "cliff_words", "words.maze_name": "maze_name", "words.front": "front_words",
    "words.proper_of": "proper_of", "words.roadish": "roadish", "words.camp": "camp_names", "words.stacked": "stacked_words",
    "words.bank": "bank_words", "words.way": "way_words", "words.roofed": "roofed_words", "words.under_rock": "under_rock_words",
    "words.sunless": "sunless_words", "words.open_way": "open_way_names", "words.building": "building_names",
    "words.open_way_words": "open_way_words", "words.building_look": "building_look_names",
}
PATTERNS = ("tower_hint", "tree_words", "cliff_words", "maze_name", "front_words", "proper_of", "roadish", "camp_names", "stacked_words",
            "bank_words", "way_words", "roofed_words", "under_rock_words", "sunless_words", "open_way_names", "building_names",
            "open_way_words", "opening_words", "opening_away", "opening_far", "gap_words", "building_look_names")
TYPE_OF = {member: kind for member, kind, _ in DEFAULTS}


class SettingsError(ValueError):
    pass


def new():
    props = {"source": SOURCE_DEFAULT, "error": "", "_regexes": {}}
    for member, _, value in DEFAULTS:
        props[member] = copy.deepcopy(value)
    props["kinds"] = [list(kind) for kind in KINDS]
    return GodotObject("RuleSettings", props)


def apply(settings, data):
    if int(data.get("schema", 0)) != SCHEMA:
        raise SettingsError("its schema is %s, not %d" % (data.get("schema", "missing"), SCHEMA))
    props = settings.props
    for path, member in KEYS.items():
        node = data
        for part in path.split("."):
            if not isinstance(node, dict) or part not in node:
                raise SettingsError("%s is missing" % path)
            node = node[part]
        kind = TYPE_OF[member]
        if kind == INT:
            if not isinstance(node, (int, float)) or float(node) != float(int(node)):
                raise SettingsError("%s is not a whole number" % path)
            props[member] = int(node)
        elif kind == FLOAT:
            if not isinstance(node, (int, float)):
                raise SettingsError("%s is not a number" % path)
            props[member] = float(node)
        elif kind == STRING:
            pattern = words.pattern_of(node)
            if not pattern:
                raise SettingsError("%s is not a pattern (a string, or an array of alternatives)" % path)
            props[member] = pattern
        else:
            if not isinstance(node, list):
                raise SettingsError("%s is not an array" % path)
            props[member] = [str(item) for item in node] if kind == STRINGS else [float(item) for item in node]
    said = data["words"].get("kinds")
    if not isinstance(said, list):
        raise SettingsError("words.kinds is missing")
    made = []
    for kind in said:
        if not isinstance(kind, list) or len(kind) != 2 or not words.pattern_of(kind[1]):
            raise SettingsError("words.kinds holds an entry that is not [name, pattern]")
        made.append([godot_str(kind[0]), words.pattern_of(kind[1])])
    props["kinds"] = made


def load_file(project):
    """RuleSettings.load_file(): the shipped file over the defaults, its patterns compiled (warm); an unreadable file is an error here,
    where Godot falls back to the defaults with a pushed error."""
    settings = new()
    path = os.path.join(project, PATH[len("res://"):])
    apply(settings, load_json(path))
    settings.props["source"] = PATH
    settings.props["_regexes"] = {member: native("RegEx") for member in PATTERNS}
    return settings


def values(settings):
    out = {path: settings.props[member] for path, member in KEYS.items()}
    out["words.kinds"] = settings.props["kinds"]
    return out


def digest(settings):
    held = values(settings)
    parts = []
    for path in sorted(held):
        member = KEYS.get(path)
        typed = TYPE_OF.get(member) if member else "Array[Array]"
        parts.append("%s=%s" % (path, var_to_str(held[path], typed if typed in (STRINGS, FLOATS, "Array[Array]") else None)))
    return hashlib.md5("|".join(parts).encode("utf-8")).hexdigest()


def room_words(project):
    with open(os.path.join(project, ROOM_WORDS), encoding="utf-8") as handle:
        return json.load(handle)


def open_keys(project):
    with open(os.path.join(project, HOUSE_TYPES), encoding="utf-8") as handle:
        return ",".join(sorted(json.load(handle)["open"]))


def rules_constants(settings, project):
    patterns = room_words(project)
    water = "[%s]" % ", ".join(json.dumps(name) for name in vocab.terrain("water"))
    return "|".join([digest(settings), str(POCKET_ROOMS), str(WATER_ROOMS), GRID_OFFSETS, SERVER_PREFIX,
                     "|".join(patterns[key] for key in RULE_WORDS), water, LEGEND_DOOR, open_keys(project)])


def stamp(settings, project):
    return hashlib.md5(("%d|%s" % (RULES_VERSION, rules_constants(settings, project))).encode("utf-8")).hexdigest()


class NoSettings(LookupError):
    pass


def of(layout):
    if layout.settings is None:
        map_catalogue = catalogue(layout)
        held = map_catalogue.props.get("rule_settings") if map_catalogue is not None else None
        if held is None:
            raise NoSettings("the layout's catalogue holds no RuleSettings (MapCatalogue.rule_settings, read by RuleSettings.of_map)")
        put(layout, "settings", held)
    return layout.settings
