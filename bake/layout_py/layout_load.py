"""Layers 1-3 of the layout (LayoutPipeline.load up to the B3 boundary, bake/layout/layout_pipeline.gd): the map parsed, the shipped
overlay layers merged with the props layer and found.json bound, the space rules of found.json's stored branch, the stored moves and
placements and the decks. The state equals the B3 boundary dump (FEAT.599, made by the Godot layout before 3l left it) field by field; `compare` proves it."""
from __future__ import annotations

from bake.layout_py import layout_found, map_catalogue, map_layout, overlay_load, rule_settings, rule_views, space_rules_load

NOT_LAYOUT = (
    "catalogue.source_path", "catalogue.bake_folder", "catalogue.load_ms", "rules.elapsed_ms", "overlay._resolved_for",
    "overlay._map_facts_stamp",
)
CACHES = (
    "catalogue.place_floors", "catalogue._derived", "overlay._resolved", "overlay._map_facts",
)


class State:
    def __init__(self, layout, catalogue, overlay=None, rules=None, extra=None):
        self.layout, self.catalogue, self.overlay, self.rules, self.extra = layout, catalogue, overlay, rules, extra


def load(map_path, project, people, props=None, props_path="", bake_folder=""):
    """Layers 1-3 over the map seed `map_path`: `people` the people step's record, `props` the props pieces ({overlay key: entry}, None
    for no props layer) and `props_path` the name the props layer is known by (MapOverlay.sources)."""
    catalogue = map_catalogue.Catalogue(project)
    catalogue.load_map(map_path)
    made = catalogue.godot(people)
    layout = made.props["layout"]
    overlay = overlay_load.load_files(catalogue, project, props, props_path, bake_folder)
    overlay.props["bound_to"] = made
    data = overlay.props["data"]
    made.props["open_skies"] = overlay_load.open_skies(data)
    made.props["house_floors"] = overlay_load.house_models(data, catalogue, project)
    made.props["rock_floors"] = overlay_load.rock_floors(data)
    made.props["laid_floors"] = overlay_load.laid_floors(data)
    set_decks(layout, catalogue, overlay)
    settings = rule_settings.load_file(project)
    made.props["rule_settings"] = settings
    rules = space_rules_load.for_load(catalogue, overlay, settings, project)
    moves = layout_found.stored_moves(catalogue, overlay.props["found"], str(rules.props["found_state"].get("state", "")))
    layout.props["found_moves"] = {"detached": moves["detached"], "under": moves["under"]} if moves["state"] == "stored" else {}
    placed = layout_found.stored_placements(overlay.props["found_land"], moves)
    layout.props["found_placed"] = {"fits": placed["fits"]} if placed["state"] == "stored" else {}
    extra = {"moves": moves, "placed": placed, "spaces": data["spaces"], "positions": layout_found.room_positions(data)}
    return State(layout, made, overlay, rules, extra)


class FoundDecks(RuntimeError):
    pass


def set_decks(layout, catalogue, overlay):
    data = overlay.props["data"]
    shown = layout_found.props_shown(catalogue, data, rule_views.terrain_reader(catalogue, overlay, layout))
    map_layout.set_bridges(layout, layout_found.bridges_among(catalogue, data, shown))
    banks = layout_found.stored_banks(catalogue, overlay.props["found"])
    if banks is None:
        raise FoundDecks("found.json holds no banks for the decks: LayoutLand.find_decks would look for them (run tools/found.gd)")
    map_layout.set_decks(layout, layout_found.decks_among(banks, shown))
