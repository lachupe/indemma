"""MapLayout as a fresh MapCatalogue's layout holds it (src/shared/map/map_layout.gd _init and its parts' defaults), with the ground
GroundChoice.of() puts on it, and the writers layers 1-3 call: set_bridges(), set_decks()."""
from __future__ import annotations

from bake.layout_py.godot_values import NULL_CALLABLE, GodotObject, native


def _object(cls, *pairs):
    return GodotObject(cls, dict(pairs))


def layout_frames():
    return _object("LayoutFrames", ("spaces", {}), ("frame_of", {}), ("cells", {}), ("chain", {}), ("children", {}),
                   ("fronts_from", {}), ("groups", {}), ("group_of", {}), ("incoming", {}), ("incoming_rooms", -1), ("order", []),
                   ("levels", []), ("levels_rooms", -1))


def space_claims():
    return _object("SpaceClaims", ("cells", {}), ("touching", {}), ("rects", {}), ("vertical", {}), ("holes", {}), ("nested", {}),
                   ("nested_version", -1), ("nested_count", -1), ("held_by", {}), ("held_by_version", -1))


def room_places():
    return _object("RoomPlaces", ("local", {}), ("moved", {}), ("stacked", {}), ("hand", {}), ("stale", []), ("base_moved", []),
                   ("version", 0), ("misplaced", []), ("misplaced_rooms", -1), ("held", {}))


def room_lifts():
    return _object("RoomLifts", ("lifts", {}), ("subs", {}))


def land_state():
    return _object("LandState", ("under", {}), ("sampler", NULL_CALLABLE), ("decks", {}), ("bridges", {}), ("elevation", {}),
                   ("elevation_records", {}), ("border_ways", {}), ("ledge_rooms", {}), ("under_paths", {}), ("river_cells", {}),
                   ("bank_words", None), ("way_words", None))


def room_rects():
    return _object("RoomRects", ("sizes", {}), ("centres", {}), ("scales", {}), ("realised", {}), ("authored", {}))


def ground_land():
    return _object("GroundLand", ("source", 0), ("surface", None), ("sampler", NULL_CALLABLE), ("image", None), ("cuts", None),
                   ("per", 1), ("west", 0), ("north", 0), ("wide", 0), ("deep", 0), ("holder", None), ("cells", None), ("banks", None))


def ground_choice(land):
    return _object("GroundChoice", ("overlay", None), ("land", land), ("_layout", native("WeakRef")), ("ring0_tiled", False),
                   ("_land_rooms", {}), ("_land_rooms_of", None), ("_surface_mutex", native("Mutex")), ("_surface_known", {}),
                   ("_surface_version", -1), ("_unbaked_told", False))


def room_rows_file():
    return _object("RoomRowsFile", ("rooms", {}), ("feet", {}), ("paths", []), ("rank_count", 0), ("paths_drawn", False))


def space_doors():
    return _object("SpaceDoors", ("side_doors", {}), ("side_cells", {}), ("way_doors", {}), ("door_only", {}), ("portals", {}),
                   ("portals_from", {}), ("front_ways", {}))


def new(catalogue):
    """MapLayout.new(catalogue) followed by GroundChoice.of(): the catalogue's rooms, cells and server ids held, not copied."""
    p = catalogue.props
    return _object(
        "MapLayout", ("rooms", p["rooms"]), ("cells", p["cells"]), ("server_ids", p["server_ids"]), ("_world_cells", p["cells"]),
        ("frames", layout_frames()), ("claimed", space_claims()), ("places", room_places()), ("lifted", room_lifts()),
        ("land", land_state()), ("rects", room_rects()), ("derived", {}), ("rules_census", {}), ("rules_dropped", []),
        ("rules_source", ""), ("found_moves", {}), ("story", None), ("plan_ledges", False), ("found_placed", {}), ("fit_answers", {}),
        ("superseded", {}), ("rejected", []), ("falls", {}), ("in_world", []), ("apply_ms", {}), ("seat_ms", 0.0),
        ("seat_took_prepared", False), ("warnings", []), ("version", 0), ("ground", ground_choice(ground_land())), ("grounds", {}),
        ("ground_rows", None), ("space_grounds", {}), ("room_rows", room_rows_file()), ("storeys", {}), ("storey_rule", {}),
        ("buildings", {}), ("space_facts", {}), ("forest", {}), ("sea_levels", {}), ("edge_ways", None), ("surface_version", 0),
        ("elevation_groups", []), ("elevation_counts", {}), ("elevation_version", 0), ("settings", None), ("paths", {}),
        ("paths_drawn", True), ("_path_rooms", {}), ("_catalogue_ref", native("WeakRef")), ("doors", space_doors()),
        ("repointed_positions", []))


def set_bridges(layout, bridges):
    held = layout.props["land"].props["bridges"]
    held.clear()
    for rid in bridges:
        held[str(rid)] = True


def set_decks(layout, decks):
    held = layout.props["land"].props["decks"]
    held.clear()
    for rid, pairs in decks.items():
        held[str(rid)] = list(pairs)
    layout.props["surface_version"] += 1
