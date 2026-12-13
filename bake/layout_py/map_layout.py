from __future__ import annotations

import math

from bake.layout_py import godot_math as gm
from bake.layout_py import rect_index
from bake.layout_py.godot_values import GodotObject, Vector2, Vector3i
from bake.room_rules.room_facts import death_kind
from bake.shared import exit_rule, keys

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

BEARINGS = (270.0, 0.0, 90.0, 180.0)
TOWN_TERRAIN = ("CITY", "INDOORS", "ROAD")
ROOM_SIZE_MAX = 6
ROOM_SIZE_MIN = 0.25
BESIDE_GAP = 0.02
BESIDE_OVERLAP = 0.25
RECT_EPSILON = 0.001
NOBODY = ()
SIZE = 16.0
LEVEL_HEIGHT = 4.6
WATER_TERRAIN = None


def frame_of(layout, id):
    frames = layout.frames
    if not frames.frame_of:
        return WORLD
    realised = layout.rects.realised
    if realised and id in realised:
        return realised[id]
    return frames.frame_of.get(id, WORLD)


def space_of(layout, id):
    frame_of_table = layout.frames.frame_of
    if not frame_of_table:
        return WORLD
    return frame_of_table.get(id, WORLD)


def realised(layout, id):
    return id in layout.rects.realised


def cell_of(layout, id):
    local = layout.places.local
    if local and id in local:
        return local[id]
    return mmapper_cell(layout, id)


def storey_of(layout, id):
    return cell_of(layout, id)[2]


def rooms_at(layout, frame, cell):
    if frame == WORLD:
        return layout._world_cells.get(cell, NOBODY)
    here = layout.frames.cells.get(frame)
    if here is None:
        return NOBODY
    return here.get(cell, NOBODY)


def index_of(layout, frame):
    if frame == WORLD:
        return layout._world_cells
    return layout.frames.cells.get(frame, {})


def centre_of(layout, id):
    centres = layout.rects.centres
    if id in centres:
        return centres[id]
    cell = cell_of(layout, id)
    return Vector2(float(cell[0]), float(cell[1]))


def dims_of(layout, id):
    return layout.rects.sizes.get(id, gm.ONE2)


def rect_of(layout, id):
    size = dims_of(layout, id)
    return gm.rect2(gm.sub2(centre_of(layout, id), gm.mul2(size, 0.5)), size)


def rect_in(layout, id, frame):
    realised_table = layout.rects.realised
    if realised_table and id in realised_table and frame != realised_table[id]:
        return rect_index.authored_rect(layout, id)
    return rect_of(layout, id)


def miniature_space(layout, space):
    spaces = layout.frames.spaces
    if space == WORLD or space not in spaces:
        return False
    record = spaces[space]
    front = front_way(layout, space)
    return str(record.get("display", "")) == "miniature" and str(front.get("room", "")) != "" and str(front.get("dir", "")) not in VERTICAL


def inside_instance(layout, id):
    space = space_of(layout, id)
    return space != WORLD and id not in layout.rects.realised and not miniature_space(layout, space)


def scale_of(layout, id):
    scales = layout.rects.scales
    if id in scales:
        return scales[id]
    if inside_instance(layout, id):
        return 1.0
    size = dims_of(layout, id)
    return min(1.0, math.sqrt(size[0] * size[1]))


def cells_under(layout, id):
    return rect_index.rect_cells(rect_of(layout, id), storey_of(layout, id))


def is_free(layout, rect, frame, storey, except_=(), lift=None):
    index = index_of(layout, frame)
    if not index:
        return True
    from bake.layout_py import ground
    for cell in rect_index.rect_cells(rect, storey):
        there = index.get(cell)
        if there is None:
            continue
        for room in there:
            if room not in except_ and rect_index.rects_overlap(rect_in(layout, room, frame), rect) \
                    and (lift is None or rect_index.same_band(ground.raise_of(layout, room), lift)):
                return False
    return True


def taken_by(layout, rect, frame, storey, except_=()):
    found = []
    index = index_of(layout, frame)
    if not index:
        return found
    for cell in rect_index.rect_cells(rect, storey):
        there = index.get(cell)
        if there is None:
            continue
        for room in there:
            if room not in found and room not in except_ and rect_index.rects_overlap(rect_in(layout, room, frame), rect):
                found.append(room)
    return found


def own_world_cells(layout):
    if layout._world_cells is layout.cells:
        layout.props["_world_cells"] = dict(layout.cells)
    return layout._world_cells


def chain_of(layout, frame):
    return layout.frames.chain.get(frame, gm.IDENTITY)


def front_way(layout, id):
    return layout.doors.front_ways.get(id, {})


def space(layout, id):
    spaces = layout.frames.spaces
    if id in spaces:
        return spaces[id]
    return layout.frames.groups.get(id, {})


def drawn_frame(layout, space_id):
    frame = space_id
    steps = 0
    groups = layout.frames.groups
    if frame in groups:
        frame = groups[frame]["parent"]
    while frame != WORLD and miniature_space(layout, frame) and steps < 64:
        frame = layout.frames.spaces[frame]["parent"]
        steps += 1
    return frame


def in_open_space(layout, id):
    space_id = space_of(layout, id)
    spaces = layout.frames.spaces
    return space_id != WORLD and space_id in spaces and bool(spaces[space_id].get("open", False))


def in_miniature(layout, frame, cell):
    spaces = layout.frames.spaces
    if frame == WORLD or frame not in spaces or spaces[frame].get("display", "") != "miniature":
        return True
    low = spaces[frame]["box"]["low"]
    high = spaces[frame]["box"]["high"]
    return low[0] <= cell[0] <= high[0] and low[1] <= cell[1] <= high[1]


def cell_free(layout, frame, cell):
    if not is_free(layout, rect_index.cell_rect(cell), frame, cell[2]):
        return False
    side_cells = layout.doors.side_cells
    if frame in side_cells and cell in side_cells[frame]:
        return False
    claimed = layout.claimed.cells
    return frame not in claimed or cell not in claimed[frame]


def covered(layout, frame, cell):
    return cell in layout.claimed.cells.get(frame, {})


def hand_position(layout, id):
    entry = layout.places.hand.get(id)
    if not isinstance(entry, dict):
        return {}
    result = {"at": gm.ZERO3I, "exact": gm.ZERO3, "frame": "", "was": None, "keep": bool(entry.get("keep", False))}
    base = mmapper_cell(layout, id) if id in layout.rooms else gm.ZERO3I
    at = entry.get("at")
    if isinstance(at, list) and len(at) >= 2:
        exact = gm.v3(float(at[0]), float(at[1]), float(at[2]) if len(at) > 2 else float(base[2]))
        result["exact"] = exact
        result["at"] = rect_index.centre_cell(Vector2(exact[0], exact[1]), gm.roundi(exact[2]))
    elif not result["keep"]:
        return {}
    was = entry.get("was")
    if isinstance(was, list) and len(was) >= 2:
        result["was"] = Vector3i(gm.roundi(float(was[0])), gm.roundi(float(was[1])), gm.roundi(float(was[2])) if len(was) > 2 else base[2])
    return result


def hand_local(layout, id):
    entry = layout.places.hand.get(id)
    local = entry.get("local") if isinstance(entry, dict) else None
    if not isinstance(local, dict) or not isinstance(local.get("at"), list) or len(local["at"]) < 2:
        return {}
    base = mmapper_cell(layout, id) if id in layout.rooms else gm.ZERO3I
    at = local["at"]
    exact = gm.v3(float(at[0]), float(at[1]), float(at[2]) if len(at) > 2 else float(base[2]))
    result = {"at": rect_index.centre_cell(Vector2(exact[0], exact[1]), gm.roundi(exact[2])), "exact": exact,
              "frame": str(local.get("space", "")), "was": None, "keep": False, "field": "local"}
    was = local.get("was")
    if isinstance(was, list) and len(was) >= 2:
        result["was"] = Vector3i(gm.roundi(float(was[0])), gm.roundi(float(was[1])), gm.roundi(float(was[2])) if len(was) > 2 else base[2])
    return result


def kept(layout, id):
    entry = layout.places.hand.get(id)
    return isinstance(entry, dict) and bool(entry.get("keep", False))


def terrain_of(layout, id):
    fields = layout.rooms[id].get("fields", {})
    return str(fields["terrain"][0]) if "terrain" in fields else "FIELD"


def water(layout, id):
    from bake.shared import vocab
    global WATER_TERRAIN
    if WATER_TERRAIN is None:
        WATER_TERRAIN = vocab.terrain("water")
    return terrain_of(layout, id) in WATER_TERRAIN


def room_name(layout, id):
    return "%s (%s)" % (str(layout.rooms[id].get("name", "")), id)


def is_bridge(layout, id):
    return id in layout.land.bridges


def elevation_record(layout, id):
    return layout.land.elevation_records.get(id, {})


def portals_of(layout, id):
    return layout.doors.portals.get(id, [])


def side_models_of(layout, id):
    return layout.doors.side_doors.get(id, {})


def door_only(layout, id, side):
    return str(layout.doors.door_only.get(id, {}).get(side, ""))


def way_door(layout, id, direction):
    return layout.doors.way_doors.get(id, {}).get(direction, {})


def beside(layout, id, side):
    frames = layout.frames
    rects = layout.rects
    if not frames.frame_of and not layout.places.local and not rects.sizes and not rects.centres:
        p = layout.rooms[id]["map_position_enu"]
        return layout.cells.get(gm.add3i(Vector3i(int(p[0]), int(p[1]), int(p[2])), OFFSETS[side]), [])
    from bake.layout_py import ground
    index = index_of(layout, frame_of(layout, id))
    rect = rect_of(layout, id)
    found = []
    banded = bool(layout.lifted.lifts)
    for cell in rect_index.rect_cells(rect_index.side_strip(rect, side), storey_of(layout, id)):
        there = index.get(cell)
        if there is None:
            continue
        for room in there:
            other = rect_of(layout, room)
            if room != id and room not in found and rect_index.stands_across(rect, other, side) \
                    and (not banded or ground.same_band(layout, id, room)) and (not banded or not rect_index.rects_overlap(rect, other)):
                found.append(room)
    return found
