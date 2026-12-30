"""What a land step's Godot load read, for the land layout port: the step's own in/ folder (MUME_WORLD_FINE) and its declared files, as
BakeLoad.load takes them for each mode. One reader: the steps 6e, 6w, 8s and 8 hand their folder here and the chain gets the land
(world_surface.WorldSurface), the story (HeightStory: heights.json as WorldPack.cached shares it with the surface), the way records'
ends where the step gives them (bake/ways/way_records.game_ends, step 8; None where the way rules place the ways: WayRules.use_rules,
records_apply), the layout step's front stairs (FrontStairsRead.held), the people record and, on every land the caves are known for (6w, 8s and 8), the rooms
the cave shell draws (step 6c's pieces, `shell` {room: True}; none in 6e, which runs before 6c). No mode reads the edge table: the layout asks no door.

    mode   story  rules
    6e     off    no way records there
    6w     on     on
    8s     on     on
    8      on     no way records there"""
from __future__ import annotations

import os
from collections import namedtuple

from bake.layout_py import godot_values as gv
from bake.layout_py import world_surface as ws
from bake.shared import land_surface_pieces
from bake.shared.overlay_defaults import EDGE_ONLY_FIELDS

Mode = namedtuple("Mode", "story rules shell withheld")
MODES = {"6e": Mode(False, False, False, ()), "6w": Mode(True, True, True, EDGE_ONLY_FIELDS), "8s": Mode(True, True, True, EDGE_ONLY_FIELDS),
         "8": Mode(True, False, True, ())}
SCHEMA = 1
Inputs = namedtuple("Inputs", "mode folder source surface story ends front people shell withheld")


class NotALandStep(ValueError):
    pass


def of_step(mode, source, heights_on=True, ends=None, people=None, front=None, shell=None):
    if mode not in MODES:
        raise NotALandStep("%r is not a land mode of the layout (%s)" % (mode, ", ".join(MODES)))
    held = MODES[mode]
    is_store = isinstance(source, land_surface_pieces.StoreSurface)
    folder = "" if is_store else source
    surface = (ws.WorldSurface.of_store if is_store else ws.WorldSurface.of_folder)(source, require_heights=heights_on)
    if not surface.loaded:
        raise ws.NoLand(surface.error or ("%s: land did not load" % source))
    if held.shell and shell is None:
        raise ws.NoLand("no record of the cave shell's rooms (run step 6c first)")
    if not isinstance(people, dict):
        raise ws.NoLand("no people record (run step 2p first)")
    if not isinstance(front, dict):
        raise ws.NoLand("no front stairs record (run step 3l first)")
    if held.story:
        story = story_of_store(source, heights_on) if is_store else story_of(folder, heights_on)
    else:
        story = None
    return Inputs(mode, folder, source, surface, story, None if held.rules else ends, gv.as_godot_json(front), people, dict(shell) if held.shell else {},
                  held.withheld)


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
