"""What a land step's Godot load read, for the land layout port: the step's own in/ folder (MUME_WORLD_FINE) and its declared files, as
BakeLoad.load takes them for each mode. One reader: the steps 6e, 6w, 8s and 8 hand their folder here and the chain gets the land
(world_surface.WorldSurface), the story (HeightStory: heights.json as WorldPack.cached shares it with the surface), the edge table
(BakeLoad.edge_table, 6w and 8s), the way records' ends where the step gives them (bake/ways/way_records.game_ends, step 8; None where
the way rules place the ways: WayRules.use_rules, records_apply), the layout step's front stairs (FrontStairsRead.held) and the people
record.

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

Mode = namedtuple("Mode", "story rules edges game_overlay shell")
MODES = {"6e": Mode(False, False, False, False, False), "6w": Mode(True, True, True, False, False),
         "8s": Mode(True, True, True, False, True), "8": Mode(True, False, False, True, True)}
EDGES = "edges_land.json.gz"
FRONT_STAIRS = "front_stairs.json"
PEOPLE = "people.json"
CAVE_SHELL = "cave_shell.bin"
SCHEMA = 1
Inputs = namedtuple("Inputs", "mode folder surface story edge_table ends front people shell")


class NotALandStep(ValueError):
    pass


def of_step(mode, folder, edges=None, heights_on=True, ends=None):
    if mode not in MODES:
        raise NotALandStep("%r is not a land mode of the layout (%s)" % (mode, ", ".join(MODES)))
    held = MODES[mode]
    surface = ws.WorldSurface.of_folder(folder)
    if not surface.loaded:
        raise ws.NoLand(surface.error or ("%s: land did not load" % folder))
    if held.shell and not os.path.exists(os.path.join(folder, CAVE_SHELL)):
        raise ws.NoLand("no %s at %s" % (CAVE_SHELL, folder))
    story = story_of(folder, heights_on) if held.story else None
    if held.story and heights_on and not surface.room_heights:
        raise ws.NoLand("no heights rooms at %s" % os.path.join(folder, ws.HEIGHTS))
    return Inputs(mode, folder, surface, story, edge_table(edges or os.path.join(folder, EDGES)) if held.edges else {},
                  None if held.rules else ends, front_stairs(folder), os.path.join(folder, PEOPLE), held.shell)


def height_story(data, path, loaded):
    return gv.GodotObject("HeightStory", {"data": data, "path": path, "loaded": loaded})


def story_of(folder, on):
    if not on:
        return height_story({}, "", False)
    path = os.path.join(folder, ws.HEIGHTS)
    if not ws.pack_exists(path):
        raise ws.NoLand("no heights record at %s" % path)
    parsed = ws.pack_cached(path)
    if not isinstance(parsed, dict) or not isinstance(parsed.get("rooms"), dict):
        raise ws.NoLand("%s has no rooms section" % path)
    return height_story(parsed, path, True)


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


def front_stairs(folder):
    path = os.path.join(folder, FRONT_STAIRS)
    rooms = schema_part(path, "rooms")
    if rooms is None:
        raise ws.NoLand("no front stairs record at %s" % path)
    return rooms
