"""MapLayout as a fresh MapCatalogue's layout holds it (src/shared/map/map_layout.gd _init and its parts' defaults), with the ground
GroundChoice.of() puts on it, and the writers layers 1-3 call: set_bridges(), set_decks()."""
from __future__ import annotations

import math

from bake.layout_py import rect_index as rx
from bake.layout_py.godot_values import NULL_CALLABLE, GodotObject, Transform3D, Vector3i, native
from bake.room_rules.room_facts import death_kind
from bake.shared import exit_rule, keys, vocab
from bake.shared import vec32 as v32

WORLD = ""
RULES = ("displaced",)
VERTICAL = ("up", "down")
HORIZONTAL = ("west", "north", "east", "south")
OFFSETS = (Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0))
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


LEVEL_HEIGHT = 4.6
SOURCE_FINE = 2
TOWN_TERRAIN = ("CITY", "INDOORS", "ROAD")
BUILT_OR_DUG = ("CITY", "INDOORS", "TUNNEL", "CAVERN", "UNDERWATER")
SETTLED_TERRAIN = ("CITY",)
SETTLED_ICONS = ("town", "village")
SETTLE_REACH = 2
NO_ROOMS = ()
ONE = (1.0, 1.0)
IDENTITY = Transform3D(1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0)


class Unported(NotImplementedError):
    pass


def frame_of(layout, rid):
    frames = layout.frames
    if not frames.frame_of:
        return WORLD
    realised = layout.rects.realised
    if realised and rid in realised:
        return realised[rid]
    return frames.frame_of.get(rid, WORLD)


def space_of(layout, rid):
    frame_of_room = layout.frames.frame_of
    return frame_of_room.get(rid, WORLD) if frame_of_room else WORLD


def realised(layout, rid):
    return bool(layout.rects.realised) and rid in layout.rects.realised


def cell_of(layout, rid):
    local = layout.places.local
    if local and rid in local:
        return local[rid]
    return mmapper_cell(layout, rid)


def storey_of(layout, rid):
    return cell_of(layout, rid)[2]


def index_of(layout, frame):
    if frame == WORLD:
        return layout._world_cells
    return layout.frames.cells.get(frame, {})


def rooms_at(layout, frame, cell):
    return index_of(layout, frame).get(cell, NO_ROOMS)


def centre_of(layout, rid):
    centres = layout.rects.centres
    if rid in centres:
        return tuple(centres[rid])
    cell = cell_of(layout, rid)
    return float(cell[0]), float(cell[1])


def dims_of(layout, rid):
    return tuple(layout.rects.sizes.get(rid, ONE))


def rect_of(layout, rid):
    size = dims_of(layout, rid)
    x, y = v32.sub(centre_of(layout, rid), v32.mul(size, 0.5))
    return x, y, size[0], size[1]


def front_way(layout, space):
    return layout.doors.front_ways.get(space, {})


def space(layout, name):
    if name in layout.frames.spaces:
        return layout.frames.spaces[name]
    return layout.frames.groups.get(name, {})


def miniature_space(layout, name):
    if name == WORLD or name not in layout.frames.spaces:
        return False
    record = layout.frames.spaces[name]
    front = front_way(layout, name)
    return str(record.get("display", "")) == "miniature" and bool(str(front.get("room", ""))) and str(front.get("dir", "")) not in VERTICAL


def inside_instance(layout, rid):
    name = space_of(layout, rid)
    return name != WORLD and rid not in layout.rects.realised and not miniature_space(layout, name)


def scale_of(layout, rid):
    scales = layout.rects.scales
    if rid in scales:
        return scales[rid]
    if inside_instance(layout, rid):
        return 1.0
    size = dims_of(layout, rid)
    return min(1.0, math.sqrt(size[0] * size[1]))


def in_open_space(layout, rid):
    name = space_of(layout, rid)
    return name != WORLD and name in layout.frames.spaces and bool(layout.frames.spaces[name].get("open", False))


def drawn_frame(layout, name):
    frame = name
    if frame in layout.frames.groups:
        frame = layout.frames.groups[frame]["parent"]
    steps = 0
    while frame != WORLD and miniature_space(layout, frame) and steps < 64:
        frame = layout.frames.spaces[frame]["parent"]
        steps += 1
    return frame


def terrain_of(layout, rid):
    fields = layout.rooms[rid].get("fields", {})
    return str(fields["terrain"][0]) if "terrain" in fields else "FIELD"


def water(layout, rid):
    return terrain_of(layout, rid) in vocab.terrain("water")


def covered(layout, frame, cell):
    return cell in layout.claimed.cells.get(frame, {})


def river_under(layout, bridge):
    for rid, under in layout.land.under.items():
        if str(under[0]) == bridge:
            return rid
    return ""


def is_deck(layout, rid):
    return rid in layout.land.decks and not river_under(layout, rid)


def side_doors_of(layout, rid):
    at = layout.doors.side_doors.get(rid, {})
    return {side: door for side, door in at.items() if not bool(door.get("marker", False))}


def fronts_from(layout, rid):
    return layout.frames.fronts_from.get(rid, ())


def same_band(layout, a, b):
    lifts = layout.lifted.lifts
    if not lifts:
        return True
    la, lb = lifts.get(a, 0.0), lifts.get(b, 0.0)
    if la == lb:
        return True
    return abs(la - lb) < LEVEL_HEIGHT * 0.5 * min(scale_of(layout, a), scale_of(layout, b))


def has_land(layout):
    sampler = layout.land.sampler
    return not (sampler.kind == "callable" and sampler.text == "null::null")


def beside(layout, rid, side):
    frames, places, rects = layout.frames, layout.places, layout.rects
    if not frames.frame_of and not places.local and not rects.sizes and not rects.centres:
        return layout.cells.get(offset_cell(mmapper_cell(layout, rid), OFFSETS[side]), [])
    index = index_of(layout, frame_of(layout, rid))
    rect = rect_of(layout, rid)
    found = []
    banded = bool(layout.lifted.lifts)
    for cell in rx.rect_cells(rx.side_strip(rect, side), storey_of(layout, rid)):
        if cell not in index:
            continue
        for room in index[cell]:
            other = rect_of(layout, room)
            if room != rid and room not in found and rx.stands_across(rect, other, side) and (not banded or same_band(layout, rid, room)) \
                    and (not banded or not rx.rects_overlap(rect, other)):
                found.append(room)
    return found


def edge_cells(layout, rid, side):
    if rid not in layout.rects.sizes and rid not in layout.rects.centres:
        return [offset_cell(cell_of(layout, rid), OFFSETS[side])]
    return rx.rect_cells(rx.side_strip(rect_of(layout, rid), side), storey_of(layout, rid))


def is_free(layout, rect, frame, storey):
    index = index_of(layout, frame)
    if not index:
        return True
    for cell in rx.rect_cells(rect, storey):
        for room in index.get(cell, ()):
            if rx.rects_overlap(rx.rect_in(layout, room, frame), rect):
                return False
    return True


def taken_by(layout, rect, frame, storey, except_=()):
    found = []
    index = index_of(layout, frame)
    if not index:
        return found
    for cell in rx.rect_cells(rect, storey):
        for room in index.get(cell, ()):
            if room not in found and room not in except_ and rx.rects_overlap(rx.rect_in(layout, room, frame), rect):
                found.append(room)
    return found


def cell_free(layout, frame, cell):
    if not is_free(layout, rx.cell_rect(cell), frame, cell[2]):
        return False
    if cell in layout.doors.side_cells.get(frame, {}):
        return False
    return frame not in layout.claimed.cells or cell not in layout.claimed.cells[frame]


def spaces_over(layout, frame, cell):
    spaces = layout.frames.spaces
    found = []
    claimed = layout.claimed.cells.get(frame, {}).get(cell)
    if claimed is not None and claimed in spaces and spaces[claimed]["display"] != "hidden":
        found.append(claimed)
    for other in layout.claimed.touching.get(frame, {}).get(cell, []):
        if other not in found and other in spaces and spaces[other]["display"] != "hidden":
            found.append(other)
    for room in rooms_at(layout, frame, cell):
        for name in layout.frames.fronts_from.get(room, []):
            if name not in found and spaces[name]["parent"] == frame and spaces[name]["display"] != "hidden":
                found.append(name)
    return found


def house_model(layout, name):
    record = layout.frames.spaces.get(name)
    return isinstance(record, dict) and bool(record.get("entry", {}).get("house_model", False))


def left_for_another_frame(layout, frame, rid):
    name = space_of(layout, rid)
    if name == frame:
        return False
    return drawn_frame(layout, name) != frame and frame_of(layout, rid) != frame


def settled(layout, cell, frame):
    city = 0
    claims = layout.claimed.cells.get(frame, {})
    for dx in range(-SETTLE_REACH, SETTLE_REACH + 1):
        for dy in range(-SETTLE_REACH, SETTLE_REACH + 1):
            near = Vector3i(cell[0] + dx, cell[1] + dy, cell[2])
            for room in rooms_at(layout, frame, near):
                if terrain_of(layout, room) in SETTLED_TERRAIN:
                    city += 1
                    if dx == 0 and dy == 0 or city >= 2:
                        return True
            claimed = claims.get(near)
            if claimed is not None and str(space(layout, str(claimed)).get("icon", "")) in SETTLED_ICONS:
                return True
    return False


def holes(layout, frame):
    if frame in layout.claimed.holes:
        return list(layout.claimed.holes[frame])
    spaces = layout.frames.spaces
    candidates = {}
    if frame != WORLD and str(spaces.get(frame, {}).get("icon", "")) == "ship":
        return []
    if frame == WORLD:
        for name, record in spaces.items():
            if record["parent"] == WORLD and not house_model(layout, name):
                for rid in record["claimed"]:
                    if left_for_another_frame(layout, frame, rid):
                        candidates[mmapper_cell(layout, rid)] = True
    elif frame in spaces and not house_model(layout, frame):
        for rid in spaces[frame]["claimed"]:
            if left_for_another_frame(layout, frame, rid):
                candidates[mmapper_cell(layout, rid)] = True
    packed, packed_storeys = [], []
    for group, record in layout.frames.groups.items():
        if drawn_frame(layout, group) != frame:
            continue
        members = record["members"]
        if not members:
            continue
        bounds = rect_of(layout, str(members[0]))
        for rid in members:
            bounds = v32.merge(bounds, rect_of(layout, str(rid)))
        packed.append(bounds)
        packed_storeys.append(storey_of(layout, str(members[0])))
    found = []
    ground = 0 if frame == WORLD else int(space(layout, frame).get("front_level", 0))
    for cell in candidates:
        if rooms_at(layout, frame, cell) or covered(layout, frame, cell):
            continue
        in_group = False
        for index in range(len(packed)):
            in_group = in_group or (packed_storeys[index] == cell[2] and v32.has_point(packed[index], (float(cell[0]), float(cell[1]))))
        if in_group:
            continue
        flanks = 0
        for side in range(4):
            beyond = Vector3i(cell[0] + OFFSETS[side][0], cell[1] + OFFSETS[side][1], cell[2] + OFFSETS[side][2])
            if covered(layout, frame, beyond):
                flanks += 1
                continue
            for rid in rooms_at(layout, frame, beyond):
                if str(layout.rooms[rid]["fields"].get("terrain", [""])[0]) in TOWN_TERRAIN:
                    flanks += 1
                    break
        if flanks >= 2 and not cell[2] < ground and settled(layout, cell, frame):
            found.append(cell)
    found.sort()
    return found


def group_of(layout, rid):
    return layout.frames.group_of.get(rid, WORLD) if layout.frames.group_of else WORLD


def realised_any(layout):
    return bool(layout.rects.realised)


def offset_cell(cell, by):
    return Vector3i(cell.x + by.x, cell.y + by.y, cell.z + by.z)


def cell_minus(a, b):
    return Vector3i(a.x - b.x, a.y - b.y, a.z - b.z)


def around_cell(layout, rid, dx, dy):
    own = cell_of(layout, rid)
    if rid not in layout.rects.sizes and rid not in layout.rects.centres:
        return Vector3i(own[0] + dx, own[1] + dy, own[2])
    rect = rect_of(layout, rid)
    ex, ey = v32.end(rect)
    middle = rx.centre_cell(v32.center(rect), own[2])
    x = math.floor(rect[0] - 0.01 + 0.5) if dx < 0 else math.floor(ex + 0.01 + 0.5) if dx > 0 else middle[0]
    y = math.floor(rect[1] - 0.01 + 0.5) if dy < 0 else math.floor(ey + 0.01 + 0.5) if dy > 0 else middle[1]
    return Vector3i(x, y, own[2])


def corner_cell(layout, rid, dx, dy, across):
    own = cell_of(layout, rid)
    if rid not in layout.rects.sizes and rid not in layout.rects.centres:
        return Vector3i(own[0] + across[0], own[1] + across[1], own[2])
    rect = rect_of(layout, rid)
    ex, ey = v32.end(rect)
    column = math.floor(rect[0] + 0.01 + 0.5) if dx < 0 else math.floor(ex - 0.01 + 0.5)
    row = math.floor(rect[1] + 0.01 + 0.5) if dy < 0 else math.floor(ey - 0.01 + 0.5)
    return Vector3i(column + across[0], row + across[1], own[2])


def is_bridge(layout, rid):
    return rid in layout.land.bridges


def has_elevation(layout):
    return bool(layout.land.elevation)


def built_or_dug(layout, rid):
    return terrain_of(layout, rid) in BUILT_OR_DUG


def footprint_level(layout, cell):
    name = layout.claimed.cells.get(WORLD, {}).get(cell)
    if name is None or name not in layout.frames.spaces:
        return math.nan
    return float(layout.frames.spaces[name].get("land", math.nan))


def cells_under(layout, rid):
    return rx.rect_cells(rect_of(layout, rid), storey_of(layout, rid))


def own_world_cells(layout):
    if layout._world_cells is layout.cells:
        put(layout, "_world_cells", dict(layout.cells))
    return layout._world_cells


def chain_of(layout, frame):
    return layout.frames.chain.get(frame, IDENTITY)
def _object(cls, *pairs):
    return GodotObject(cls, dict(pairs))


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
