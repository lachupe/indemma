"""What a land step's Godot load read, for the land layout port: the step's own in/ folder (MUME_WORLD_FINE) and its declared files, as
BakeLoad.load takes them for each mode. One reader: the steps 6e, 6w, 8s and 8 hand their folder here and the chain gets the land
(world_surface.WorldSurface), the story (HeightStory: heights.json as WorldPack.cached shares it with the surface), the edge table
(BakeLoad.edge_table, 6w and 8s), the way records' ends where the step gives them (bake/ways/way_records.game_ends, step 8; None where
the way rules place the ways: WayRules.use_rules, records_apply), the layout step's front stairs (FrontStairsRead.held) and the people
record.

    mode   story  rules                 edges                      overlay layers         found_land
    6e     off    no way records there  none                       shipped                none
    6w     on     on                    store (answered_edges)     shipped                none
    8s     on     on                    store (answered_edges)     shipped                none
    8      on     no way records there  none                       the game's overlay     the land verb's answers (found_land.json)"""
from __future__ import annotations

import os
from collections import namedtuple

from bake.layout_py import godot_values as gv
from bake.layout_py import world_surface as ws
from bake.shared import land_surface_pieces

Mode = namedtuple("Mode", "story rules edges game_overlay shell ledges")
MODES = {"6e": Mode(False, False, False, False, False, False), "6w": Mode(True, True, True, False, False, False),
         "8s": Mode(True, True, True, False, True, True), "8": Mode(True, False, False, True, True, True)}
CAVE_SHELL = "cave_shell.bin"
SCHEMA = 1
Inputs = namedtuple("Inputs", "mode folder source surface story edge_table ends front people shell")


class NotALandStep(ValueError):
    pass


def of_step(mode, source, edges=None, heights_on=True, ends=None, people=None, front=None):
    if mode not in MODES:
        raise NotALandStep("%r is not a land mode of the layout (%s)" % (mode, ", ".join(MODES)))
    held = MODES[mode]
    is_store = isinstance(source, land_surface_pieces.StoreSurface)
    folder = "" if is_store else source
    if is_store:
        surface = ws.WorldSurface.of_store(source, require_heights=heights_on, require_ledges=held.ledges)
    else:
        surface = ws.WorldSurface.of_folder(source, require_heights=heights_on, require_ledges=held.ledges)
    if not surface.loaded:
        raise ws.NoLand(surface.error or ("%s: land did not load" % source))
    if held.shell and (is_store or not os.path.exists(os.path.join(folder, CAVE_SHELL))):
        raise ws.NoLand("no %s at %s" % (CAVE_SHELL, folder or "store"))
    if not isinstance(people, dict):
        raise ws.NoLand("no people record (run step 2p first)")
    if not isinstance(front, dict):
        raise ws.NoLand("no front stairs record (run step 3l first)")
    if held.story:
        story = story_of_store(source, heights_on) if is_store else story_of(folder, heights_on)
    else:
        story = None
    return Inputs(mode, folder, source, surface, story, edge_table(edges) if held.edges else {},
                  None if held.rules else ends, gv.as_godot_json(front), gv.as_godot_json(people), held.shell)


def height_story(data, path, loaded):
    return gv.GodotObject("HeightStory", {"data": data, "path": path, "loaded": loaded})


def story_of_store(source, on):
    if not on:
        return height_story({}, "", False)
    if not source.has_pack(ws.HEIGHTS):
        raise ws.NoLand("no heights record in store:land_surface.%s" % source.stage)
    parsed = source.read_var(ws.HEIGHTS)
    if not isinstance(parsed, dict) or not isinstance(parsed.get("rooms"), dict):
        raise ws.NoLand("store:land_surface.%s/heights.var has no rooms section" % source.stage)
    return height_story(parsed, "store:land_surface.%s/%s" % (source.stage, ws.HEIGHTS), True)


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


def edge_table(table):
    if not isinstance(table, dict) or not isinstance(table.get("sides"), dict) or not isinstance(table.get("doors"), dict):
        raise ws.NoLand("edge table has no sides or doors section (run step 6e first)")
    return gv.as_godot_json(table)
