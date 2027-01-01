from __future__ import annotations

import os

from bake.shared.common import PROJECT

OVERLAYS = os.path.join(PROJECT, "data", "overlays")
WORLD = os.path.join(PROJECT, "data", "world")
LAYERS = {
    "growth": ("growth_hand.json", ()),
    "heights": ("heights_hand.json", ("statements",)),
    "land": ("land_hand.json", ("summits", "lakes", "ridges", "horns", "walks")),
    "rivers": ("rivers_hand.json", ("courses",)),
    "survey_curated": ("survey_curated.json", ()),
    "sea_sides": ("sea_sides_hand.json", ()),
    "facts": ("terrain_facts_hand.json", ("facts",)),
    "layout": ("layout_hand.json", ()),
    "readings": ("readings.json", ()),
    "landmarks": ("landmarks_hand.json", ("landmarks",)),
    "instances": ("instances_hand.json", ()),
    "gems": ("gems_hand.json", ("gems",)),
    "play_zones": ("play_zones_hand.json", ("play_zones", "open_floors")),
}
FOLDERS = {"facts": WORLD}


def path_of(layer):
    """The shipped file of a hand layer (LAYERS)."""
    return os.path.join(FOLDERS.get(layer, OVERLAYS), LAYERS[layer][0])
