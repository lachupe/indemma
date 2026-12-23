"""The files the game reads for the bake's JSON outputs: a row file for a table of records (FILES: rooms.var, edges.var), a twin for
every other. The records' defaults are bake/shared/game_defaults.py's; the game reads them from the file (src/shared/map/world_rows.gd).

    python3 -m bake.shared.game_rows twin FILE...       the file the game reads for each JSON FILE, beside it (a row file or a twin)
    python3 -m bake.shared.game_rows twin --all DIR     every such file of a bake folder
    python3 -m bake.shared.game_rows check FILE...      exit 1 where a FILE's game file is missing or stale
    python3 -m bake.shared.game_rows game NAME IN OUT   the JSON document IN as the bake's file NAME (a test's made-up table)
    python3 -m bake.shared.game_rows rows [--packed] IN OUT   the row file of a JSON document {head, defaults, tables} (a test's fixture)

The row file's encoder is bake/shared/game_file.py; the twins are bake/shared/godot_variant.py's."""
from __future__ import annotations

import argparse
import os
import sys

from bake.shared import game_file, godot_variant
from bake.shared.game_defaults import EDGE, EXIT, EXIT_DOOR, ROOM

ROOMS = "rooms"
EDGES = "edges"
DOORS = "doors"
EXIT_DOORS = "exit_doors"
PACKED = game_file.DEFLATE
SIDE_BANKS = "banks"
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
    head = {"rooms": doc.get("rooms", -1), "models": doc.get("models") or {}, "plots": doc.get("plots") or [], "kind_names": names,
            "kinds": bytes(names.index(edge.get("kind", "")) for edge in edges)}
    tables = {EDGES: {"rows": edges, "keys": keys, "defaults": "edge", "nested": {}, "packed": PACKED},
              DOORS: {"rows": doors, "keys": door_keys, "defaults": "", "nested": {}, "packed": PACKED},
              EXIT_DOORS: {"rows": exit_doors, "keys": exit_door_keys, "defaults": "exit_door", "nested": {}}}
    return head, {"edge": EDGE, "exit_door": EXIT_DOOR}, tables


def side_banks_rows(doc: dict):
    rows, keys = _keyed({room: {"sides": sides} for room, sides in (doc.get(SIDE_BANKS) or {}).items()})
    return {"schema": doc.get("schema", 1), "count": len(rows)}, {}, {SIDE_BANKS: {"rows": rows, "keys": keys, "defaults": "", "nested": {}}}


FILES = {"rooms.json.gz": rooms_rows, "edges.json.gz": edges_rows, "side_banks.json": side_banks_rows}


def file_of(name: str, doc: dict) -> bytes:
    head, defaults, tables = FILES[name](doc)
    tables = {key: dict(table, rows=game_file.json_parsed(table["rows"])) for key, table in tables.items()}
    return game_file.rows_file(game_file.json_parsed(head), game_file.json_parsed(defaults), tables)


def rows_document_file(doc: dict, packed: str = "") -> bytes:
    tables = {name: dict(table, rows=game_file.json_parsed(table["rows"]), packed=packed) for name, table in doc["tables"].items()}
    return game_file.rows_file(game_file.json_parsed(doc["head"]), game_file.json_parsed(doc["defaults"]), tables)


def write(path: str, doc=None, into=None) -> str:
    """The file the game reads for the bake's JSON file `path`, written beside it (or in the folder `into`): a row file for a table of
    records (FILES), else its twin."""
    name = os.path.basename(path)
    if name not in FILES:
        return godot_variant.write_twin(path, doc, into)
    target = os.path.join(into, godot_variant.twin_name(path)) if into else godot_variant.twin_path(path)
    return game_file.write_file(target, file_of(name, doc if doc is not None else godot_variant.json_value(path)))


def write_all(folder: str, into=None) -> list:
    """The game's file of every JSON file of `folder` it reads, beside it or in the folder `into`; the files written."""
    rows = [write(os.path.join(folder, name), into=into) for name in FILES if os.path.exists(os.path.join(folder, name))]
    return godot_variant.twin_all(folder, FILES, into) + rows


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
    rows = sub.add_parser("rows")
    rows.add_argument("--packed", action="store_true", help="every table's rows deflated one by one")
    rows.add_argument("source")
    rows.add_argument("target")
    args = parser.parse_args(argv)
    if args.verb == "game":
        print(game_file.write_file(args.target, file_of(args.name, godot_variant.json_value(args.source))))
        return 0
    if args.verb == "rows":
        print(game_file.write_file(args.target, rows_document_file(godot_variant.json_value(args.source), game_file.DEFLATE if args.packed else "")))
        return 0
    if args.verb == "twin":
        for path in args.paths:
            for written in (write_all(path) if args.all else [write(path)]):
                print(written)
        return 0
    bad = [path for path in args.paths if not holds(path)]
    for path in bad:
        print("%s: the file the game reads is missing or stale (python3 -m bake.shared.game_rows twin %s)" % (path, path))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
