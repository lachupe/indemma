#!/usr/bin/env python3
"""The floor each room's words state, decided once (block B9, FIX.444; the user's rule "words > area > terrain"): a floor the room's own
words state (the readings' `materials.floor`, data/overlays/readings_materials.json: flagstones, cobbles, tiles, marble, planks, rushes,
broken; earth and sand on a street) is the room's floor on EVERY terrain, in place of the terrain's paint, wherever a texture for it
exists. Written by the bake as room_floors.json (one writer: this module, at the start of world_bake.py's planes stage, beside the
sites and the play zones); the game only reads it (src/shared/map/room_floors.gd) and lays the floor as the record says: it decides
no floor of its own (the terrain-gated floor_kind / street gating of RoomMaterials is deleted; tests/test_room_floors.py forbids it).

One reader of the words: stated_floor() below reads the readings' materials row (the census, tools/materials_census.py, and this
step share it). One table of textures: the game's own (src/shared/map/material_rule.gd FLOOR_KINDS, read from the file by game_tables(),
plus flagstones, the paving every plate already lays): a stated floor with no texture there (carpet: a rug prop, not a floor) is
listed under `no_texture` and keeps today's paint, never invented.

decide() answers one room, the first that holds:
  shell     the room is owned by the cave shell (bake/cave_shell/rooms.py FINISHES): the shell draws its own floor, rock in a vertex colour
            with no texture and no material; the room is left to it and listed
  water     the terrain is water (WATER, SHALLOW, RAPIDS): the water is drawn, not a floor under it (UNDERWATER keeps its bottom)
  hand      a CITY street whose hand entry (data/overlays/regions.json rooms) says its own `streets`: the hand outranks the words; the
            game's street rule (MaterialRule.street_floor()) lays it
  no_texture the stated floor has no texture in the game's table
  floor     the floor is laid: a kind of the table. Where it applies: INDOORS and UNDERWATER every kind (earth, sand and rock too, as the
            game laid them before), a CITY room the kinds a street takes (the built kinds and earth, sand) and rock (FIX.738: a smithy or mine in a dwarven hall), any other terrain the built
            kinds (BUILT: earth, sand and rock there are what the paint says already)
The record, per room id: the floor's name (a key of FLOOR_KINDS, or "flagstones").

    python3 -m bake.room_floors --out=DIR      write DIR/room_floors.json
"""
from __future__ import annotations

import argparse
import collections
import json
import os
import re

from bake import keys as room_keys
from bake import paths
from bake.paths import ROOT

FILE = "room_floors.json"
GAME_FILE = os.path.join(ROOT, "src", "shared", "map", "material_rule.gd")
MATERIALS = os.path.join(ROOT, "data", "overlays", "readings_materials.json")
REGIONS = os.path.join(ROOT, "data", "overlays", "regions.json")
HAND = os.path.join(ROOT, "data", "overlays", "readings.json")   # the hand layer over the readings' materials (MapOverlay order)
BUILT = ("flagstones", "cobbles", "tiles", "marble", "planks", "rushes", "broken")   # the floors a built place states, on any terrain
STREET_ONLY = ("earth", "sand")           # a street's own words; on open ground they are what the terrain paint says already
CITY_KINDS = STREET_ONLY + ("rock",)      # what a CITY room lays beside the built kinds (FIX.738: rock under the mountain)
WATER = ("WATER", "SHALLOW", "RAPIDS")
EVERY_KIND = ("INDOORS", "UNDERWATER")    # the terrains that laid any kind of the table before this rule
PAVING = "flagstones"                     # kind 0 of the shader: the paving every plate already lays


def game_tables(path=GAME_FILE) -> dict:
    """{"FLOOR_KINDS": {kind: n}} of material_rule.gd, read from the file (the game's one table of the floors it has a texture for)."""
    with open(path, encoding="utf-8") as handle:
        text = handle.read()
    kinds = re.search(r"const FLOOR_KINDS: Dictionary = \{(.*?)\}", text, re.S).group(1)
    return {"FLOOR_KINDS": {k: int(v) for k, v in re.findall(r'"(\w+)":\s*(\d+)', kinds)}}


def has_texture(floor: str, tables: dict) -> bool:
    """Whether the game draws `floor`: a kind of FLOOR_KINDS, or the paving."""
    return floor in tables["FLOOR_KINDS"] or floor == PAVING


def stated_floor(said: dict | None, terrain: str = "", every: bool = False) -> str:
    """The floor a room's own words state: its readings' `materials.floor` where it is one this rule is about (BUILT on any terrain, earth and
    sand on a street: the materials census' scope); with `every` also what INDOORS and UNDERWATER rooms laid before (earth, sand, rock) and
    carpet, which no texture draws (decide() lists it). "" else."""
    floor = str((said or {}).get("floor") or "")
    if floor in BUILT or floor in CITY_KINDS and terrain == "CITY":
        return floor
    if every and floor and (terrain in EVERY_KIND or floor == "carpet"):
        return floor
    return ""


def decide(floor: str, terrain: str, owner: str, tables: dict, hand_streets: bool = False, finishes=("natural", "rough", "finished")) -> tuple:
    """(floor name or "", why) of one room: `floor` stated_floor()'s, `terrain` MMapper's, `owner` the cave shell's (frame_rooms(): natural,
    rough, finished, built) or "land", `hand_streets` whether a hand entry gives a CITY street its own `streets`."""
    if not floor:
        return "", ""
    if owner in finishes:
        return "", "shell"
    if terrain in WATER:
        return "", "water"
    if terrain == "CITY" and hand_streets:
        return "", "hand"
    if not has_texture(floor, tables):
        return "", "no_texture"
    # FIX.738: a CITY room's rock is laid too (a dwarven hall's smithy or mine under the mountain: the words or its work-room kind say
    # rock, and the hall's paving is not its floor; the user, 2026-11-30: "Smithy likely does not have tiled floor").
    if terrain in EVERY_KIND or floor in BUILT or floor in CITY_KINDS and terrain == "CITY":
        return floor, "floor"
    return "", ""


# --- reading the map and the shell's owners (shared with tools/materials_census.py) ---------------------------------------------------

def readings_materials(map_path: str) -> tuple:
    """({room id: materials row}, {room id: reading key}) of the readings' materials layer through the overlay keys (bake/keys.py)."""
    from bake import pandora_match as pm
    mm = pm.load_mmapper(map_path)
    key_of = {str(i): k for i, k in room_keys.overlay_keys(mm, room_keys.file_hash(map_path, "sha256")).items()}
    with open(MATERIALS, encoding="utf-8") as handle:
        layer = dict(json.load(handle)["rooms"])
    # A hand entry's `materials` wins over the reading's, whole, as in the game (MapOverlay: readings.json over readings_materials.json);
    # read without it, a hand's floor was never laid (FEAT.285, 2026-12-01: Gabil Felak's one rock floor).
    if os.path.exists(HAND):
        with open(HAND, encoding="utf-8") as handle:
            for k, entry in (json.load(handle).get("rooms") or {}).items():
                if isinstance(entry, dict) and isinstance(entry.get("materials"), dict):
                    layer[k] = {"materials": entry["materials"]}
    return {i: (layer[k].get("materials") or {}) for i, k in key_of.items() if k in layer}, key_of


def hand_street_rooms(key_of: dict) -> set:
    """The room ids whose hand entry (regions.json rooms) gives the street its own `streets`."""
    if not os.path.exists(REGIONS):
        return set()
    with open(REGIONS, encoding="utf-8") as handle:
        hand = json.load(handle).get("rooms", {}) or {}
    return {i for i, k in key_of.items() if isinstance(hand.get(k), dict) and "streets" in hand[k]}


def owners(table: dict, names: dict, pilot: dict) -> dict:
    """{room id: (frame, Room)} of the first frame that owns each room (the cave shell's frame_rooms())."""
    from bake.cave_shell import rooms as R
    owned = {}
    for frame, body in table["frames"].items():
        for k, room in R.frame_rooms(table, body["rooms"], names, pilot).items():
            owned.setdefault(k, (frame, room))
    return owned


def build(map_path: str, edges_path: str) -> dict:
    """The document: {"schema", "tool", "census", "rooms": {id: floor}, "left": {why: [ids]}}."""
    from bake.cave_shell import rooms as R
    table, names = R.sources(edges_path, map_path)
    with open(os.path.join(ROOT, "data", "cave_shell_pilot.json"), encoding="utf-8") as handle:
        pilot = json.load(handle)
    tables = game_tables()
    said, key_of = readings_materials(map_path)
    owned = owners(table, names, pilot)
    hand = hand_street_rooms(key_of)
    rooms, left = {}, collections.defaultdict(list)
    by = collections.Counter()
    for k, room in names.items():
        terrain = room.get("terrain", "")
        floor = stated_floor(said.get(k), terrain, True)
        owner = owned[k][1].owner if k in owned else "land"
        laid, why = decide(floor, terrain, owner, tables, k in hand, R.FINISHES)
        if laid:
            rooms[k] = laid
            by[(laid, terrain)] += 1
        elif why:
            left[why].append(k)
    census = {"rooms": len(rooms), "by_floor": dict(collections.Counter(rooms.values())),
              "by_terrain": dict(collections.Counter(t for _f, t in by.elements())), "left": {w: len(v) for w, v in left.items()}}
    return {"schema": 1, "tool": "bake/room_floors.py", "census": census,
            "rooms": dict(sorted(rooms.items(), key=lambda kv: int(kv[0]) if kv[0].isdigit() else 0)),
            "left": {w: sorted(v, key=lambda s: int(s) if s.isdigit() else 0) for w, v in sorted(left.items())}}


def write(map_path, edges_path, out, say=print):
    """OUT/room_floors.json from the map and the edge table at `edges_path`; an empty record where there is no edge table."""
    if os.path.exists(edges_path):
        document = build(map_path, edges_path)
    else:
        say("  warning: no %s: room_floors.json holds no floor" % edges_path)
        document = {"schema": 1, "tool": "bake/room_floors.py", "census": {"rooms": 0}, "rooms": {}, "left": {}}
    with open(os.path.join(out, FILE), "w", encoding="utf-8") as handle:
        json.dump(document, handle, ensure_ascii=False, separators=(",", ":"))
        handle.write("\n")
    say("  room floors: %d rooms laid (%s); left to others: %s" % (
        len(document["rooms"]), ", ".join("%s %d" % kv for kv in sorted(document["census"].get("by_floor", {}).items())),
        ", ".join("%s %d" % kv for kv in sorted(document["census"].get("left", {}).items())) or "none"))
    return document


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--out", required=True, help="the bake folder")
    p.add_argument("--map", default=paths.map_path())
    p.add_argument("--edges", default=os.path.join(ROOT, "data", "world", "edges.json.gz"))
    a = p.parse_args(argv)
    write(a.map, a.edges, a.out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
