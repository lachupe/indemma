#!/usr/bin/env python3
"""The floor each room's words state, decided once (block B9, FIX.444; the user's rule "words > area > terrain"): a floor the room's own
words state (the readings' `materials.floor`, data/overlays/readings_materials.json: flagstones, cobbles, tiles, marble, planks, rushes,
broken; earth, sand and gravel on a street) is the room's floor on EVERY terrain, in place of the terrain's paint, wherever a texture for it
exists. Written by the bake as room_floors.json (one writer: this module, at the start of world_bake.py's planes stage, beside the
sites and the play zones); the game only reads it (src/shared/rooms/room_floors.gd) and lays the floor as the record says: it decides
no floor of its own (the terrain-gated floor_kind / street gating of RoomMaterials is deleted; tests/test_room_floors.py forbids it).

One reader of the words: stated_floor() below reads the readings' materials row (the census, bake/tools/materials_census.py, and this
step share it). One table of textures: data/floor_kinds.json, the game's and the bake's (game_tables(),
plus flagstones, the paving every plate already lays): a stated floor with no texture there (carpet: a rug prop, not a floor) is
listed under `no_texture` and keeps today's paint, never invented.

decide() answers one room, the first that holds:
  shell     the room is drawn by the cave shell (bake/cave_shell/rooms.py floor_rooms()): the shell draws its own floor, rock in a vertex colour
            with no texture and no material; the room is left to it and listed
  bed       the terrain is water (WATER, SHALLOW, RAPIDS) and the words name its bed sand or gravel (the water.bed fact,
            tools/readings_materials.py floor_of()): the bed is laid under the water, which the game keeps (RoomMaterials.dress_floor())
  water     any other floor of a room of water: the water is drawn, not a floor under it (UNDERWATER keeps its bottom)
  hand      a CITY street whose hand entry (data/overlays/regions.json rooms) says its own `streets`: the hand outranks the words; the
            game's street rule (MaterialRule.street_floor()) lays it
  no_texture the stated floor has no texture in the game's table
  floor     the floor is laid: a kind of the table. Where it applies: INDOORS and UNDERWATER every kind (earth, sand and rock too, as the
            game laid them before), a CITY room the kinds a street takes (the built kinds and earth, sand, gravel) and rock (FIX.738: a smithy or mine in a dwarven hall), any other terrain the built
            kinds (BUILT: earth, sand, gravel and rock there are the ground the paint and its cover lay)
The record, per room id: the floor's name (a key of FLOOR_KINDS, or "flagstones").
"""
from __future__ import annotations

import collections
import json
import os

from bake.shared import keys as room_keys
from bake.shared.mapxml import read_map
from bake.shared.paths import ROOT

FILE = "room_floors.json"
KIND = "room_floor"
BY = "land.room_floor"
KINDS_FILE = os.path.join(ROOT, "data", "floor_kinds.json")
MATERIALS = os.path.join(ROOT, "data", "overlays", "readings_materials.json")
REGIONS = os.path.join(ROOT, "data", "overlays", "regions.json")
HAND = os.path.join(ROOT, "data", "overlays", "readings.json")   # the hand layer over the readings' materials (MapOverlay order)
BUILT = ("flagstones", "cobbles", "tiles", "marble", "planks", "rushes", "broken")   # the floors a built place states, on any terrain
STREET_ONLY = ("earth", "sand", "gravel")
CITY_KINDS = STREET_ONLY + ("rock",)
WATER = ("WATER", "SHALLOW", "RAPIDS")
BEDS = ("sand", "gravel")
EVERY_KIND = ("INDOORS", "UNDERWATER")    # the terrains that laid any kind of the table before this rule
PAVING = "flagstones"                     # kind 0 of the shader: the paving every plate already lays


def game_tables(path=KINDS_FILE) -> dict:
    """{"FLOOR_KINDS": {kind: n}} of data/floor_kinds.json, the one table of the floors the game has a texture for (facts.json
    floor.textures; MaterialRule.floor_kind() reads the same file)."""
    with open(path, encoding="utf-8") as handle:
        return {"FLOOR_KINDS": {k: int(v) for k, v in json.load(handle)["kinds"].items()}}


def has_texture(floor: str, tables: dict) -> bool:
    """Whether the game draws `floor`: a kind of FLOOR_KINDS, or the paving."""
    return floor in tables["FLOOR_KINDS"] or floor == PAVING


def stated_floor(said: dict | None, terrain: str = "", every: bool = False) -> str:
    """The floor a room's own words state: its readings' `materials.floor` where it is one this rule is about (BUILT on any terrain, earth and
    sand on a street: the materials census' scope); with `every` also what INDOORS and UNDERWATER rooms laid before (earth, sand, rock) and
    carpet, which no texture draws (decide() lists it). "" else."""
    floor = str((said or {}).get("floor") or "")
    if floor in BUILT or floor in CITY_KINDS and terrain == "CITY" or floor in BEDS and terrain in WATER:
        return floor
    if every and floor and (terrain in EVERY_KIND or floor == "carpet"):
        return floor
    return ""


def decide(floor: str, terrain: str, shell: bool, tables: dict, hand_streets: bool = False) -> tuple:
    """(floor name or "", why) of one room: `floor` stated_floor()'s, `terrain` MMapper's, `shell` whether the cave shell draws the room's
    floor (cave_shell.rooms.floor_rooms()), `hand_streets` whether a hand entry gives a CITY street its own `streets`."""
    if not floor:
        return "", ""
    if shell:
        return "", "shell"
    if terrain in WATER:
        return (floor, "bed") if floor in BEDS and has_texture(floor, tables) else ("", "water")
    if terrain == "CITY" and hand_streets:
        return "", "hand"
    if not has_texture(floor, tables):
        return "", "no_texture"
    # FIX.738: a CITY room's rock is laid too (a dwarven hall's smithy or mine under the mountain: the words or its work-room kind say
    # rock, and the hall's paving is not its floor; the user, 2026-11-30: "Smithy likely does not have tiled floor").
    if terrain in EVERY_KIND or floor in BUILT or floor in CITY_KINDS and terrain == "CITY":
        return floor, "floor"
    return "", ""


def readings_materials(map_path: str) -> tuple:
    """({room id: materials row}, {room id: reading key}) of the readings' materials layer through the overlay keys (bake/shared/keys.py)."""
    from bake.inputs import pandora_survey
    from bake.shared import keys as room_keys
    mm = pandora_survey.load_mmapper(map_path)
    key_of = {str(i): k for i, k in room_keys.overlay_keys(mm).items()}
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


def build(map_path: str, shell_rooms: set) -> dict:
    """The document: {"schema", "tool", "census", "rooms": {id: floor}, "left": {why: [ids]}}. `shell_rooms`: the ids the cave shell draws."""
    names = read_map(map_path)
    tables = game_tables()
    said, key_of = readings_materials(map_path)
    hand = hand_street_rooms(key_of)
    rooms, left = {}, collections.defaultdict(list)
    by = collections.Counter()
    for k, room in names.items():
        terrain = room.get("terrain", "")
        floor = stated_floor(said.get(k), terrain, True)
        laid, why = decide(floor, terrain, k in shell_rooms, tables, k in hand)
        if laid:
            rooms[k] = laid
            by[(laid, terrain)] += 1
        elif why:
            left[why].append(k)
    census = {"rooms": len(rooms), "by_floor": dict(collections.Counter(rooms.values())),
              "by_terrain": dict(collections.Counter(t for _f, t in by.elements())), "left": {w: len(v) for w, v in left.items()}}
    return {"schema": 1, "tool": "bake/rooms/room_floors.py", "census": census,
            "rooms": dict(sorted(rooms.items(), key=lambda kv: int(kv[0]) if kv[0].isdigit() else 0)),
            "left": {w: sorted(v, key=lambda s: int(s) if s.isdigit() else 0) for w, v in sorted(left.items())}}


def write(map_path, shell_rooms, out, say=print):
    """OUT/room_floors.json from the map and the ids the cave shell draws; an empty record where `shell_rooms` is None (no edge table)."""
    if shell_rooms is not None:
        document = build(map_path, shell_rooms)
    else:
        say("  warning: no edge table: room_floors.json holds no floor")
        document = {"schema": 1, "tool": "bake/rooms/room_floors.py", "census": {"rooms": 0}, "rooms": {}, "left": {}}
    with open(os.path.join(out, FILE), "w", encoding="utf-8") as handle:
        json.dump(document, handle, ensure_ascii=False, separators=(",", ":"))
        handle.write("\n")
    say("  room floors: %d rooms laid (%s); left to others: %s" % (
        len(document["rooms"]), ", ".join("%s %d" % kv for kv in sorted(document["census"].get("by_floor", {}).items())),
        ", ".join("%s %d" % kv for kv in sorted(document["census"].get("left", {}).items())) or "none"))
    return document


def put(store, document):
    names = {str(room): str(name) for room, name in document.get("rooms", {}).items()}
    with store.tx() as tx:
        for room, name in names.items():
            tx.put(KIND, room, name, BY)
        for room in tx.keys(KIND):
            if room not in names:
                tx.remove(KIND, room, BY)
        return dict(tx.puts)
