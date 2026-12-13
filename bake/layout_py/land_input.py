"""What a land step's Godot load read, for the land layout port: the step's own in/ folder (MUME_WORLD_FINE) and its declared files, as
BakeLoad.load takes them for each mode. One reader: the steps 6e, 6w, 8s and 8 hand their folder here and the chain gets the land
(world_surface.WorldSurface), the story (HeightStory: heights.json as WorldPack.cached shares it with the surface), the edge table
(BakeLoad.edge_table, 6w and 8s), the way records' ends where they place the ways (None where the way rules do: WayRules.use_rules,
records_apply), the layout step's front stairs (FrontStairsRead.held) and the people record.

    mode   story  rules                 edges                      overlay layers         found_land
    6e     off    no way records there  none                       shipped                none
    6w     on     on                    in/edges_land.json.gz      shipped                none
    8s     on     on                    in/edges_land.json.gz      shipped                none
    8      on     no way records there  none                       the game's overlay     the land verb's answers (found_land.json)"""
from __future__ import annotations

import gzip
import os
from collections import namedtuple

from bake.layout_py import godot_values as gv
from bake.layout_py import world_surface as ws

Mode = namedtuple("Mode", "story rules edges game_overlay")
MODES = {"6e": Mode(False, False, False, False), "6w": Mode(True, True, True, False), "8s": Mode(True, True, True, False),
         "8": Mode(True, False, False, True)}
EDGES = "edges_land.json.gz"
WAYS = "ways.json.gz"
FRONT_STAIRS = "front_stairs.json"
PEOPLE = "people.json"
SCHEMA = 1
Inputs = namedtuple("Inputs", "mode folder surface story edge_table ends front people")


class NotALandStep(ValueError):
    pass


def of_step(mode, folder, edges=None, heights_on=True):
    if mode not in MODES:
        raise NotALandStep("%r is not a land mode of the layout (%s)" % (mode, ", ".join(MODES)))
    held = MODES[mode]
    surface = ws.WorldSurface.of_folder(folder)
    return Inputs(mode, folder, surface, story_of(folder, heights_on) if held.story else None, edge_table(edges or os.path.join(folder, EDGES)) if held.edges else {},
                  None if held.rules or not way_records_present(folder) else way_ends(folder), front_stairs(folder), os.path.join(folder, PEOPLE))


def height_story(data, path, loaded):
    return gv.GodotObject("HeightStory", {"data": data, "path": path, "loaded": loaded})


def story_of(folder, on):
    if not on:
        return height_story({}, "", False)
    path = os.path.join(folder, ws.HEIGHTS)
    parsed = ws.pack_cached(path)
    return height_story(parsed, path, True) if isinstance(parsed, dict) else height_story({}, path, False)


def edge_table(path):
    if not os.path.exists(path):
        raise ws.NoLand("no edge table at %s (--edges=)" % path)
    with (gzip.open(path, "rt", encoding="utf-8") if path.endswith(".gz") else open(path, encoding="utf-8")) as handle:
        table = gv.parse_json(handle.read())
    if not isinstance(table, dict) or not isinstance(table.get("sides"), dict) or not isinstance(table.get("doors"), dict):
        raise ws.NoLand("%s has no sides or doors section (bake the edges again)" % path)
    return table


def schema_part(path, part):
    parsed = ws.pack_cached(path) if ws.pack_exists(path) else None
    if not isinstance(parsed, dict) or int(parsed.get("schema", 0)) != SCHEMA or not isinstance(parsed.get(part), dict):
        return None
    return parsed[part]


def way_ends(folder):
    path = os.path.join(folder, WAYS)
    ends = schema_part(path, "ends")
    if ends is None:
        raise ws.NoLand("%s is not a way records file of schema %d" % (path, SCHEMA))
    return ends


def front_stairs(folder):
    return schema_part(os.path.join(folder, FRONT_STAIRS), "rooms") or {}


def way_records_present(folder):
    return ws.pack_exists(os.path.join(folder, WAYS))
