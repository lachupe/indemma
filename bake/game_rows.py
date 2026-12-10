"""The files the game reads for the bake's JSON outputs, and the defaults of the records in the row files (rooms.var, edges.var): the
bake's, their one owner. The game reads the defaults from the file (src/shared/map/world_rows.gd) and holds no copy.

    python3 -m bake.game_rows twin FILE...       the file the game reads for each JSON FILE, beside it (a row file or a twin)
    python3 -m bake.game_rows twin --all DIR     every such file of a bake folder
    python3 -m bake.game_rows check FILE...      exit 1 where a FILE's game file is missing or stale
    python3 -m bake.game_rows game NAME IN OUT   the JSON document IN as the bake's file NAME (a test's made-up table)"""
from __future__ import annotations

import argparse
import os
import sys

from bake import godot_variant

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
EDGE = {
    "key": "", "a": "", "b": "", "dir_a": "", "dir_b": "", "exit_a": False, "exit_b": False, "closure_a": {}, "closure_b": {},
    "passage": "none", "way_kind": "", "door": {}, "doorway_prop": {}, "portal": {}, "arch": {}, "home": {}, "way": {},
    "discovery": {}, "one_way": False, "one_way_kind": "", "high_face": "", "cue": "", "class_pair": "", "kind": "", "kind_by": "",
    "through": False, "beside": "", "far": "", "bent": False, "loop": False, "unmapped": False, "also": [], "runs_a": {}, "runs_b": {},
}
FILES = {"rooms.json.gz": "rooms_rows", "edges.json.gz": "edges_rows"}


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
    names = sorted({edge.get("kind", "") for edge in edges})
    head = {"rooms": doc.get("rooms", -1), "models": doc.get("models") or {}, "kind_names": names,
            "kinds": bytes(names.index(edge.get("kind", "")) for edge in edges)}
    tables = {EDGES: {"rows": edges, "keys": keys, "defaults": "edge", "nested": {}, "packed": PACKED},
              DOORS: {"rows": doors, "keys": door_keys, "defaults": "", "nested": {}, "packed": PACKED},
              EXIT_DOORS: {"rows": exit_doors, "keys": exit_door_keys, "defaults": "exit_door", "nested": {}}}
    return head, {"edge": EDGE, "exit_door": EXIT_DOOR}, tables


def file_of(name: str, doc: dict) -> bytes:
    head, defaults, tables = globals()[FILES[name]](doc)
    tables = {key: dict(table, rows=godot_variant.json_parsed(table["rows"])) for key, table in tables.items()}
    return godot_variant.rows_file(godot_variant.json_parsed(head), godot_variant.json_parsed(defaults), tables)


def write(path: str, doc=None) -> str:
    """The file the game reads for the bake's JSON file `path`, written beside it: a row file for a table of records (FILES), else
    its twin."""
    name = os.path.basename(path)
    if name not in FILES:
        return godot_variant.write_twin(path, doc)
    return godot_variant.write_file(godot_variant.twin_path(path), file_of(name, doc if doc is not None else godot_variant.json_value(path)))


def write_all(folder: str) -> list:
    rows = [write(os.path.join(folder, name)) for name in FILES if os.path.exists(os.path.join(folder, name))]
    return godot_variant.twin_all(folder) + rows


def holds(path: str) -> bool:
    name = os.path.basename(path)
    if name not in FILES:
        return godot_variant.twin_holds(path)
    target = godot_variant.twin_path(path)
    if not os.path.exists(target):
        return False
    with open(target, "rb") as handle:
        return handle.read() == file_of(name, godot_variant.json_value(path))


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="verb", required=True)
    twin = sub.add_parser("twin")
    twin.add_argument("--all", action="store_true", help="the arguments are bake folders: every file the game reads in each")
    twin.add_argument("paths", nargs="+")
    check = sub.add_parser("check")
    check.add_argument("paths", nargs="+")
    game = sub.add_parser("game")
    game.add_argument("name")
    game.add_argument("source")
    game.add_argument("target")
    args = parser.parse_args(argv)
    if args.verb == "game":
        print(godot_variant.write_file(args.target, file_of(args.name, godot_variant.json_value(args.source))))
        return 0
    if args.verb == "twin":
        for path in args.paths:
            for written in (write_all(path) if args.all else [write(path)]):
                print(written)
        return 0
    bad = [path for path in args.paths if not holds(path)]
    for path in bad:
        print("%s: the file the game reads is missing or stale (python3 -m bake.game_rows twin %s)" % (path, path))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
