"""MapLayout as a fresh MapCatalogue's layout holds it (src/shared/map/map_layout.gd _init and its parts' defaults), with the ground
GroundChoice.of() puts on it, and the writers layers 1-3 call: set_bridges(), set_decks()."""
from __future__ import annotations

from bake.layout_py import rect_index
from bake.layout_py.godot_values import NULL_CALLABLE, GodotObject, Transform3D, Vector2, Vector3i, native
from bake.room_rules.room_facts import death_kind
from bake.shared import exit_rule, keys, vec32

WORLD = ""
RULES = ("displaced",)
VERTICAL = ("up", "down")
HORIZONTAL = ("west", "north", "east", "south")
OFFSETS = (Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0))
ONE = Vector2(1.0, 1.0)
IDENTITY = Transform3D(1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0)
OPPOSITE = {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}


def side_of(direction):
    return HORIZONTAL.index(direction) if direction in HORIZONTAL else -1


def opposite(direction):
    return OPPOSITE.get(direction, "")


def put(holder, name, value):
    holder.props[name] = value


def catalogue(layout):
    held = layout.props.get("_catalogue_ref")
    return held if isinstance(held, GodotObject) else None


def resolve_key(layout, key):
    if key.startswith(keys.SERVER_PREFIX):
        return str(layout.server_ids.get(key[len(keys.SERVER_PREFIX):], ""))
    return key if key in layout.rooms else ""


def mmapper_cell(layout, rid):
    p = layout.rooms[rid]["map_position_enu"]
    return Vector3i(int(p[0]), int(p[1]), int(p[2]))


def of_room(layout, rid, direction):
    return exit_rule.of_room(layout.rooms, rid, direction)


def deathtrap(layout, rid):
    return "DEATHTRAP" in layout.rooms[rid]["fields"].get("loadflag", [])


def death_words(layout, rid):
    room = layout.rooms[rid]
    said = room.get("fields", {}).get("description", [])
    return death_kind.death_words(str(room.get("name", "")), str(said[0]) if said else "")


def build_incoming(layout):
    frames = layout.frames
    if frames.incoming_rooms == len(layout.rooms):
        return
    incoming = {}
    put(frames, "incoming", incoming)
    put(frames, "incoming_rooms", len(layout.rooms))
    for room in layout.rooms:
        for direction in layout.rooms[room]["exits"]:
            for target in of_room(layout, room, direction):
                incoming.setdefault(target, []).append(room)


def index_world_without(layout, held):
    if not held:
        put(layout, "_world_cells", layout.cells)
        return
    world = dict(layout.cells)
    put(layout, "_world_cells", world)
    emptied = {}
    for room in held:
        emptied[mmapper_cell(layout, room)] = True
    for cell in emptied:
        left = [room for room in layout.cells.get(cell, []) if room not in held]
        if not left:
            world.pop(cell, None)
        else:
            world[cell] = left


def reset_frames(frames):
    for name in ("spaces", "groups", "group_of", "frame_of", "cells", "chain", "children", "fronts_from"):
        frames.props[name].clear()


def reset_rects(rects):
    for name in ("sizes", "centres", "scales", "realised", "authored"):
        rects.props[name].clear()


def reset_lifts(lifted):
    lifted.lifts.clear()
    lifted.subs.clear()


def reset_places(places, positions):
    for name in ("local", "held", "moved", "stacked", "stale", "base_moved"):
        places.props[name].clear()
    put(places, "hand", positions)
    put(places, "version", places.version + 1)


def reset_claims(claimed):
    for name in ("held_by", "cells", "touching", "rects", "vertical", "holes"):
        claimed.props[name].clear()


def reset_doors(doors):
    for name in ("side_doors", "side_cells", "portals", "portals_from", "front_ways"):
        doors.props[name].clear()


def frame_of(layout, rid):
    frames = layout.frames
    if not frames.frame_of:
        return WORLD
    realised = layout.rects.realised
    if realised and rid in realised:
        return realised[rid]
    return frames.frame_of.get(rid, WORLD)


def space_of(layout, rid):
    if not layout.frames.frame_of:
        return WORLD
    return layout.frames.frame_of.get(rid, WORLD)


def group_of(layout, rid):
    return layout.frames.group_of.get(rid, WORLD) if layout.frames.group_of else WORLD


def realised(layout, rid):
    return bool(layout.rects.realised) and rid in layout.rects.realised


def realised_any(layout):
    return bool(layout.rects.realised)


def offset_cell(cell, by):
    return Vector3i(cell.x + by.x, cell.y + by.y, cell.z + by.z)


def cell_minus(a, b):
    return Vector3i(a.x - b.x, a.y - b.y, a.z - b.z)


def cell_of(layout, rid):
    local = layout.places.local
    if local and rid in local:
        return local[rid]
    return mmapper_cell(layout, rid)


def storey_of(layout, rid):
    return cell_of(layout, rid).z


def centre_of(layout, rid):
    centres = layout.rects.centres
    if rid in centres:
        return centres[rid]
    cell = cell_of(layout, rid)
    return Vector2(float(cell.x), float(cell.y))


def dims_of(layout, rid):
    return layout.rects.sizes.get(rid, ONE)


def rect_of(layout, rid):
    size = dims_of(layout, rid)
    half = vec32.mul(size, 0.5)
    position = vec32.sub(centre_of(layout, rid), half)
    return rect_index.rect(position[0], position[1], size[0], size[1])


def cells_under(layout, rid):
    return rect_index.rect_cells(rect_of(layout, rid), storey_of(layout, rid))


def index_of(layout, frame):
    if frame == WORLD:
        return layout._world_cells
    return layout.frames.cells.get(frame, {})


def own_world_cells(layout):
    if layout._world_cells is layout.cells:
        put(layout, "_world_cells", dict(layout.cells))
    return layout._world_cells


def rooms_at(layout, frame, cell):
    return index_of(layout, frame).get(cell, [])


def space(layout, sid):
    if sid in layout.frames.spaces:
        return layout.frames.spaces[sid]
    return layout.frames.groups.get(sid, {})


def beside(layout, rid, side, same_band=None):
    if not layout.frames.frame_of and not layout.places.local and not layout.rects.sizes and not layout.rects.centres:
        return layout.cells.get(offset_cell(mmapper_cell(layout, rid), OFFSETS[side]), [])
    index = index_of(layout, frame_of(layout, rid))
    of = rect_of(layout, rid)
    found = []
    banded = bool(layout.lifted.lifts)
    if banded and same_band is None:
        raise NotImplementedError("MapLayout.beside on a banded layout needs GroundHeight.same_band")
    for cell in rect_index.rect_cells(rect_index.side_strip(of, side), storey_of(layout, rid)):
        if cell not in index:
            continue
        for room in index[cell]:
            other = rect_of(layout, room)
            if room != rid and room not in found and rect_index.stands_across(of, other, side) \
                    and (not banded or same_band(rid, room)) and (not banded or not rect_index.rects_overlap(of, other)):
                found.append(room)
    return found


def front_way(layout, sid):
    return layout.doors.front_ways.get(sid, {})


def miniature_space(layout, sid):
    if sid == WORLD or sid not in layout.frames.spaces:
        return False
    record = layout.frames.spaces[sid]
    front = front_way(layout, sid)
    return str(record.get("display", "")) == "miniature" and str(front.get("room", "")) != "" and str(front.get("dir", "")) not in VERTICAL


def chain_of(layout, frame):
    return layout.frames.chain.get(frame, IDENTITY)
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
