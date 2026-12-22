"""Layers 1-3 of the layout (LayoutPipeline.load up to the B3 boundary, tools/found_gd/layout/layout_pipeline.gd): the map parsed, the shipped
overlay layers merged with the props layer and found.json bound, the space rules of found.json's stored branch, the stored moves and
placements and the decks. The state equals the B3 boundary dump (FEAT.599, made by the Godot layout before 3l left it) field by field; `compare` proves it."""
from __future__ import annotations

from bake.inputs import reading_rows
from bake.layout_py import layout_found, layout_land, map_catalogue, map_layout, overlay_load, rule_settings, rule_views, space_rules_load, world_surface

NOT_LAYOUT = (
    "catalogue.source_path", "catalogue.bake_folder", "catalogue.load_ms", "rules.elapsed_ms", "overlay._resolved_for",
    "overlay._map_facts_stamp",
)
CACHES = (
    "catalogue.place_floors", "catalogue._derived", "overlay._resolved", "overlay._map_facts",
)


class State:
    def __init__(self, layout, catalogue, overlay=None, rules=None, extra=None, space_types=None):
        self.space_types = space_types
        self.layout, self.catalogue, self.overlay, self.rules, self.extra = layout, catalogue, overlay, rules, extra


def load(map_path, project, people, props=None, props_path="", bake_folder="", land=None, layers=None, found=None, found_land=None,
         search=False, edge_table=None, found_stamps=None):
    """Layers 1-3 over the map seed `map_path`: `people` the people step's record, `props` the props pieces ({overlay key: entry}, None
    for no props layer) and `props_path` the name the props layer is known by (MapOverlay.sources). `land` a land step's inputs
    (land_input.of_step): its edge table installed, its land taken where it fits the map (LayoutLand.set_land), the cave shell's rooms and its story held, as
    LayoutPipeline.load lays the map out for 6e, 6w, 8s and 8; None for 3l, which reads no land. `layers` the overlay's layers
    (MapOverlay.shipped() where None); `found` a found layer's view laid in place of the stack's (the found tool's, parsed, bound here)
    with its `found_stamps` (found_layer.stamps());
    `found_land` placement answers in place of the bake folder's (unbound, as a found_land file); `search` the placements searched,
    never read (the found tool's search)."""
    catalogue = map_catalogue.Catalogue(project)
    catalogue.load_map(map_path)
    edges = edge_table if edge_table is not None else (land.edge_table if land is not None else None)
    made = catalogue.godot(people, edges)
    made.props["bake_folder"] = bake_folder or (land.folder if land is not None else "")
    made.meta["cave_shells"] = land.shell if land is not None else {}
    layout = made.props["layout"]
    overlay = overlay_load.load_files(catalogue, project, props, props_path, layout_found.read_found_land(catalogue, bake_folder), layers)
    if found is not None:
        overlay_load.lay_found(overlay, found, found_stamps, catalogue)
    if found_land is not None:
        overlay.props["found_land"] = layout_found.bound_land(found_land, catalogue) if found_land else {}
    overlay.props["bound_to"] = made
    data = overlay.props["data"]
    made.props["open_skies"] = overlay_load.open_skies(data)
    made.props["house_floors"] = overlay_load.house_models(data, catalogue, project)
    made.props["rock_floors"] = overlay_load.rock_floors(data)
    made.props["laid_floors"] = overlay_load.laid_floors(data)
    made.props["dry_rooms"] = overlay_load.dry_rooms(data)
    set_decks(layout, catalogue, overlay)
    if land is not None:
        take_land(layout, made, land)
    settings = rule_settings.load_file(project)
    made.props["rule_settings"] = settings
    rules = space_rules_load.for_load(catalogue, overlay, settings, project)
    moves = layout_found.stored_moves(catalogue, overlay.props["found"], str(rules.props["found_state"].get("state", "")))
    layout.props["found_moves"] = {"detached": moves["detached"], "under": moves["under"]} if moves["state"] == "stored" else {}
    placed = layout_found.SEARCHED if search else layout_found.stored_placements(overlay.props["found_land"], moves)
    layout.props["found_placed"] = {"fits": placed["fits"]} if placed["state"] == "stored" else {}
    extra = {"moves": moves, "placed": placed, "spaces": data["spaces"], "positions": layout_found.room_positions(data)}
    return State(layout, made, overlay, rules, extra, reading_rows.space_types(reading_rows.instance_readings(project)))


def set_decks(layout, catalogue, overlay):
    data = overlay.props["data"]
    shown = layout_found.props_shown(catalogue, data, rule_views.terrain_reader(catalogue, overlay, layout))
    map_layout.set_bridges(layout, layout_found.bridges_among(catalogue, data, shown))
    banks = layout_found.stored_banks(catalogue, overlay.props["found"])
    if banks is None:
        banks = layout_land.bank_pairs(layout)
    map_layout.set_decks(layout, layout_found.decks_among(banks, shown))


def take_land(layout, catalogue, land):
    surface = land.surface
    if not surface.loaded or not surface.fits(catalogue, layout):
        raise world_surface.NoLand("land at %s does not fit this map" % land.folder)
    layout_land.set_land(layout, surface.sampler())
    map_layout.put(layout, "story", land.story)
