"""The row files the game reads (rooms.var, edges.var) and the defaults of their records: the bake's, their one owner. The game reads the
defaults from the file (src/shared/map/world_rows.gd) and holds no copy."""
from __future__ import annotations

FOUR_FALSE = [False, False, False, False]
FOUR_ZERO = [0.0, 0.0, 0.0, 0.0]
WHITE = [1.0, 1.0, 1.0, 1.0]

ROOM = {
    "look": {}, "masonry": "natural", "cave": False, "under_rock": False, "floor_terrain": "FIELD", "natural_terrain": "", "indoor": False,
    "sky": "open", "look_sky": "open", "deathtrap": False, "built": False, "kit": "", "kit_roofed": False, "exits": {}, "closed": "",
    "wall_top": False, "earth_wall_top": False, "watch_platform": False, "wharf": False, "waterfront": {}, "waterfront_deck": {},
    "inside_landing": {}, "quay_sides": [], "natural_city": False, "roofed_city": False, "street_like": False, "many_buildings": False,
    "over_lava": False, "over_water": False, "bridge": False, "water_under": "", "water_kind": "", "water_kinds": FOUR_ZERO,
    "water_edges": FOUR_ZERO, "water_beside": FOUR_ZERO, "keepers": [], "services": [], "guild": "", "text": "", "biome_density": 0.0,
    "natural_ground": False, "encloses": False, "stops_eave": False, "mark_rooms": [], "path_rooms": [], "course_kinds": [], "waded": False,
    "pool": FOUR_ZERO, "roads": {}, "path_arms": [], "sea_cliff": FOUR_FALSE, "sea_edge": FOUR_FALSE, "stated": FOUR_FALSE,
    "climb": FOUR_FALSE, "inlaid": FOUR_FALSE, "maze": False, "watery": False, "shire": False, "wall_look": "", "wall_tint": WHITE,
    "tint_by_culture": False, "culture_tint": WHITE, "aloft": False, "canopy": "", "gnarled": False, "one_tree": False, "culture": "",
    "read_culture": "", "people": "", "people_by": "", "house_model": "", "smial": False, "home": False, "open_water": False,
    "sea_words": 0.0, "spiral": False, "rock": "", "ceiling_art": False, "edge_styles": [[], [], [], []], "sides": {},
}
EXIT = {
    "visible": False, "door_name": "", "name_from": [], "target": "", "tied": False, "manner": "", "climb_way": "", "into_noride": False,
    "far_end": "", "road": {}, "flag_words": [], "targets": [], "one_way": {}, "back_unmapped": {}, "said": {}, "shifting": False, "way": {},
    "derived_kind": "stairs",
}
EXIT_DOOR = {"secret": False, "seamless": False, "delayed": False, "label": ""}

ROOMS = "rooms"
EDGES = "edges"
DOORS = "doors"
EXIT_DOORS = "exit_doors"
PACKED = "deflate"
FILES = {"rooms.json.gz": "rooms_rows", "edges.json.gz": "edges_rows"}


def edge_defaults() -> dict:
    from bake.edges import records
    return dict(records.new_edge(), runs_a={}, runs_b={})


def _keyed(records: dict):
    keys = sorted(records)
    return [records[key] for key in keys], {key: at for at, key in enumerate(keys)}


def rooms_rows(doc: dict):
    rows, keys = _keyed(doc["rooms"])
    head = {name: value for name, value in doc.items() if name != "rooms"}
    head["count"] = len(rows)
    return head, {"room": ROOM, "exit": EXIT}, {ROOMS: {"rows": rows, "keys": keys, "defaults": "room", "nested": {"exits": "exit"}, "packed": PACKED}}


def edges_rows(doc: dict):
    edges = doc.get("edges") or []
    keys = {}
    for at, edge in enumerate(edges):
        keys["%s:%s" % (edge["a"], edge["dir_a"])] = at
        if edge.get("b"):
            keys["%s:%s" % (edge["b"], edge["dir_b"])] = at
    doors, door_keys = _keyed(doc.get(DOORS) or {})
    exit_doors, exit_door_keys = _keyed(doc.get(EXIT_DOORS) or {})
    head = {"rooms": doc.get("rooms", -1), "models": doc.get("models") or {}}
    tables = {EDGES: {"rows": edges, "keys": keys, "defaults": "edge", "nested": {}, "packed": PACKED},
              DOORS: {"rows": doors, "keys": door_keys, "defaults": "", "nested": {}, "packed": PACKED},
              EXIT_DOORS: {"rows": exit_doors, "keys": exit_door_keys, "defaults": "exit_door", "nested": {}}}
    return head, {"edge": edge_defaults(), "exit_door": EXIT_DOOR}, tables


def file_of(name: str, doc: dict) -> bytes:
    from bake import godot_variant
    head, defaults, tables = globals()[FILES[name]](doc)
    tables = {key: dict(table, rows=godot_variant.json_parsed(table["rows"])) for key, table in tables.items()}
    return godot_variant.rows_file(godot_variant.json_parsed(head), godot_variant.json_parsed(defaults), tables)
