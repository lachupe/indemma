from __future__ import annotations

import copy
import math

from bake.layout_py import godot_math as gm
from bake.layout_py import ground_choice, land_read, layout_placement, layout_seat, map_layout, rect_index
from bake.layout_py import map_layout as ml
from bake.layout_py.map_layout import put
from bake.shared import vec32 as v32
from bake.room_rules.room_facts import words


def clear_elevation(layout):
    land = layout.land
    for name in ("elevation", "elevation_records", "border_ways", "ledge_rooms", "hand_stands"):
        land.props[name].clear()
    layout.elevation_groups.clear()
    put(layout, "elevation_counts", {})
    put(layout, "elevation_version", layout.elevation_version + 1)


def place_under_bridges(layout):
    under = layout.land.under
    for id in under:
        layout.places.local.pop(id, None)
    under.clear()
    stored = layout.found_moves.get("under")
    if isinstance(stored, dict) and stored_under_holds(layout, stored) and not hand_bridge_missed(layout, stored):
        moved = dict(stored)
    else:
        if isinstance(stored, dict):
            layout.found_moves["refused"] = "under"
        moved = rivers_under(layout)
    if not moved:
        return
    cells = ml.own_world_cells(layout)
    for id, entry in moved.items():
        bridge = entry[0]
        to = ml.cell_of(layout, bridge)
        rect_index.leave(cells, id, ml.cells_under(layout, id))
        layout.places.local[id] = to
        layout.rects.centres.pop(id, None)
        rect_index.enter(cells, id, ml.cells_under(layout, id))
        under[id] = entry
    layout.props["version"] = layout.version + 1


def _moved_by(layout, id):
    return str(layout.places.moved.get(id, {}).get("by", ""))


def hand_bridge_missed(layout, stored):
    for id in layout.places.moved:
        if id not in stored and hand_river_under(layout, id, {}):
            return True
        if over_by_hand(layout, id) and ml.frame_of(layout, id) == ml.WORLD:
            for room in ml.rooms_at(layout, ml.WORLD, ml.cell_of(layout, id)):
                if room != id and room not in stored and room not in layout.places.moved and not ml.water(layout, room):
                    return True
        if _moved_by(layout, id) != "hand" or id not in layout.rooms or ml.frame_of(layout, id) != ml.WORLD \
                or ml.water(layout, id) or ml.deathtrap(layout, id):
            continue
        for room in ml.rooms_at(layout, ml.WORLD, ml.cell_of(layout, id)):
            if room != id and ml.water(layout, room) and room not in stored and room not in layout.places.moved \
                    and across(layout, room, waters_of(layout, room)):
                return True
    return False


def over_by_hand(layout, id):
    if _moved_by(layout, id) != "hand" or ml.water(layout, id) or ml.deathtrap(layout, id):
        return False
    entry = layout.places.hand.get(id)
    return isinstance(entry, dict) and bool(entry.get("over", False))


def afloat_by_hand(layout, id):
    if _moved_by(layout, id) != "hand" or ml.water(layout, id):
        return False
    entry = layout.places.hand.get(id)
    return isinstance(entry, dict) and bool(entry.get("afloat", False))


def rivers_under(layout):
    moved = {}
    taken = {}
    for id in layout.rooms:
        if ml.frame_of(layout, id) != ml.WORLD or id in layout.places.moved or ml.kept(layout, id):
            continue
        river = ml.water(layout, id)
        waters = waters_of(layout, id)
        found = []
        for a in waters:
            for b in waters:
                if a >= b or found:
                    continue
                start = ml.cell_of(layout, a)
                to = ml.cell_of(layout, b)
                step = gm.sub3i(to, start)
                if step[2] != 0 or not ((abs(step[0]) == 2 and step[1] == 0) or (abs(step[1]) == 2 and step[0] == 0)):
                    continue
                middle = gm.add3i(start, gm.div3i(step, 2))
                if ml.cell_of(layout, id) == middle or rect_index.joined(layout, a, b):
                    continue
                for room in ml.rooms_at(layout, ml.WORLD, middle):
                    if not ml.water(layout, room) and not ml.deathtrap(layout, room) and room not in taken \
                            and (river or room in ml.of_room(layout, id, "up")):
                        found = [room, a, b]
                        break
        if not found and not river:
            cell = ml.cell_of(layout, id)
            for room in ml.rooms_at(layout, ml.WORLD, cell):
                if room == id or room in taken or not over_by_hand(layout, room) or ml.cell_of(layout, room) != cell:
                    continue
                sides = []
                for direction in ml.HORIZONTAL:
                    for other in ml.of_room(layout, id, direction):
                        if other != room and other != id and ml.frame_of(layout, other) == ml.WORLD \
                                and gm.distance_squared3i(ml.cell_of(layout, other), cell) == 1 and other not in sides:
                            sides.append(other)
                for a in sides:
                    for b in sides:
                        if not found and a < b and gm.add3i(ml.cell_of(layout, a), ml.cell_of(layout, b)) == gm.mul3i(cell, 2):
                            found = [room, a, b]
        pair = across(layout, id, waters) if not found and river else []
        if pair:
            for room in ml.rooms_at(layout, ml.WORLD, ml.cell_of(layout, id)):
                if room != id and not ml.water(layout, room) and not ml.deathtrap(layout, room) and room not in taken \
                        and _moved_by(layout, room) == "hand":
                    found = [room, pair[0], pair[1]]
                    break
        if found:
            moved[id] = found
            taken[str(found[0])] = True
    for id in layout.places.moved:
        if id in moved:
            continue
        under = hand_river_under(layout, id, taken)
        if under:
            moved[id] = under
            taken[str(under[0])] = True
    return moved


def waters_of(layout, id):
    waters = []
    for direction in ml.HORIZONTAL + ml.VERTICAL:
        for other in ml.of_room(layout, id, direction):
            if other != id and other not in waters and ml.frame_of(layout, other) == ml.WORLD and ml.water(layout, other):
                waters.append(other)
    return waters


def across(layout, id, waters):
    here = ml.cell_of(layout, id)
    for a in waters:
        for b in waters:
            if a < b and gm.add3i(ml.cell_of(layout, a), ml.cell_of(layout, b)) == gm.mul3i(here, 2) \
                    and gm.distance_squared3i(ml.cell_of(layout, a), here) == 1:
                return [a, b]
    return []


def hand_river_under(layout, id, taken):
    if _moved_by(layout, id) != "hand" or id not in layout.rooms or ml.frame_of(layout, id) != ml.WORLD \
            or not ml.water(layout, id) or ml.deathtrap(layout, id):
        return []
    cell = ml.cell_of(layout, id)
    bridge = ""
    for room in ml.rooms_at(layout, ml.WORLD, cell):
        if room != id and ml.is_bridge(layout, room) and not ml.water(layout, room) and not ml.deathtrap(layout, room) and room not in taken:
            bridge = room
            break
    if bridge == "":
        return []
    waters = []
    for direction in ml.HORIZONTAL:
        for other in ml.of_room(layout, id, direction):
            if other != id and other not in waters and ml.frame_of(layout, other) == ml.WORLD and ml.water(layout, other) \
                    and gm.distance_squared3i(ml.cell_of(layout, other), cell) == 1:
                waters.append(other)
    if not waters:
        return []
    return [bridge, waters[0], waters[1] if len(waters) > 1 else waters[0]]


def stored_under_holds(layout, stored):
    taken = {}
    for id, entry in stored.items():
        river = str(id)
        if len(entry) < 3 or river not in layout.rooms:
            return False
        bridge = str(entry[0])
        by_hand = river in layout.places.moved and gm.text(hand_river_under(layout, river, {})) == gm.text(entry[0:3])
        if bridge in taken or ml.frame_of(layout, river) != ml.WORLD or (river in layout.places.moved and not by_hand) \
                or ml.kept(layout, river):
            return False
        taken[bridge] = True
        for other in entry[0:3]:
            if str(other) not in layout.rooms or ml.frame_of(layout, str(other)) != ml.WORLD:
                return False
        if ml.water(layout, bridge) or ml.deathtrap(layout, bridge):
            return False
    return True


def deck_bank(layout, rid):
    entry = layout.land.under[rid]
    run = gm.sub3i(map_layout.cell_of(layout, str(entry[2])), map_layout.cell_of(layout, str(entry[1])))
    ends = [side for side in range(4) if map_layout.of_room(layout, str(entry[0]), map_layout.HORIZONTAL[side])]
    descriptions = []
    for room in (rid, str(entry[0])):
        said = layout.rooms[room].get("fields", {}).get("description", []) if room in layout.rooms else []
        descriptions.append(str(said[0]) if said else "")
    return words.bank_named(run.x, ends, descriptions)


def bridge_ways(layout):
    result = {}
    for rid in layout.land.under:
        bridge = str(layout.land.under[rid][0])
        if bridge not in layout.rooms:
            continue
        side = deck_bank(layout, rid)
        rise = gm.snappedf(ground_choice.room_floor(layout, bridge) - ground_choice.room_floor(layout, rid), 0.01)
        up = bridge in map_layout.of_room(layout, rid, "up")
        if up:
            result[rid + ":up"] = {"side": side, "to": bridge, "rise": rise, "joined": True, "up": True}
        if rid in map_layout.of_room(layout, bridge, "down"):
            result[bridge + ":down"] = {"side": side, "to": rid, "rise": -rise, "joined": True, "up": up}
    return result


def apply_elevation(layout, solved):
    land = layout.land
    land.elevation.clear()
    land.elevation.update(solved.get("heights", {}))
    land.elevation_records.clear()
    land.elevation_records.update(solved.get("records", {}))
    land.border_ways.clear()
    land.border_ways.update(solved.get("ways", {}))
    for key, value in bridge_ways(layout).items():
        if key not in land.border_ways:
            land.border_ways[key] = value
    land.hand_stands.clear()
    land.hand_stands.update(solved.get("hand_stands", {}))
    land.ledge_rooms.clear()
    for key in land.border_ways:
        if bool(land.border_ways[key].get("ledge", False)) or bool(land.border_ways[key].get("eased", False)):
            land.ledge_rooms[key.split(":", 1)[0]] = True
    layout.elevation_groups[:] = solved.get("groups", [])
    put(layout, "elevation_counts", copy.deepcopy(solved.get("counts", {})))
    put(layout, "elevation_version", layout.elevation_version + 1)
    if not layout.frames.spaces:
        return
    layout_placement.stand_spaces(layout, solved.get("ground"))
    layout_seat.realise(layout)
    put(layout, "version", layout.version + 1)
    layout.apply_ms["stand"] = 0.0


def use_land(layout, sampler):
    map_layout.put(layout.land, "sampler", sampler)
    land_read.sync_ground(layout)


def set_land(layout, sampler):
    land_read.take_land(layout, sampler)


UNDER_LAND = ("TUNNEL", "CAVERN", "UNDERWATER")
LAND_ROOM_SCALE = 0.3


def _fine_surface(layout):
    land = layout.ground.land
    return land.surface if land.surface is not None and land.source == ground_choice.FINE else None


def baked_level(layout, rid):
    surface = _fine_surface(layout)
    if surface is None:
        return math.nan
    entry = surface.room_heights.get(rid)
    return float(entry["level"]) if isinstance(entry, dict) and "level" in entry else math.nan


def space_level(layout, sid):
    surface = _fine_surface(layout)
    if surface is None:
        return math.nan
    entry = surface.space_heights.get(str(sid))
    return float(entry["level"]) if isinstance(entry, dict) and "level" in entry else math.nan


def space_meets(layout, sid):
    surface = _fine_surface(layout)
    if surface is None:
        return []
    entry = surface.space_heights.get(str(sid))
    return entry.get("meets", []) if isinstance(entry, dict) and isinstance(entry.get("meets"), list) else []


def baked_floor(layout, rid):
    if not map_layout.realised(layout, rid) or math.isnan(baked_level(layout, rid)):
        return math.nan
    entry = layout.ground.land.surface.room_heights[rid]
    return float(entry.get("stand", entry["floor"]))


def miniature_on_land(layout, space):
    from bake.layout_py import space_nesting, space_schema, storeys
    if not map_layout.miniature_space(layout, space):
        return False
    if map_layout.frame_of(layout, space_schema.front_room(map_layout.space(layout, space))) != map_layout.WORLD:
        return False
    nested = [space]
    k = 0
    while k < len(nested):
        here = nested[k]
        k += 1
        if storeys.members_at(layout, here, int(map_layout.space(layout, here).get("front_level", 0)) - 1):
            return False
        for other in space_nesting.nested_in(layout, here):
            if other not in nested:
                nested.append(other)
    return True


def ground_cells(layout, space, cells):
    if str(map_layout.space(layout, space).get("display", "")) != "miniature":
        return list(cells)
    return cells_taken(cells, room_rects(layout, space))


def cells_taken(cells, rects):
    taken = {}
    for rect in rects:
        for cell in rect_index.rect_cells(rect, 0):
            taken[(cell[0], cell[1])] = True
    return [cell for cell in cells if (cell[0], cell[1]) in taken]


def room_rects(layout, space):
    from bake.layout_py import space_nesting
    rects = []
    nested = [space]
    k = 0
    while k < len(nested):
        here = nested[k]
        k += 1
        placed = map_layout.space(layout, here).get("transform", gm.IDENTITY)
        for rid in map_layout.space(layout, here).get("members", []):
            rid = str(rid)
            if rid not in layout.rooms:
                continue
            if map_layout.realised(layout, rid):
                rects.append(map_layout.rect_of(layout, rid))
                continue
            if here != space:
                continue
            authored = rect_index.authored_rect(layout, rid)
            end = v32.end(authored)
            low, high = (math.inf, math.inf), (-math.inf, -math.inf)
            for corner in ((authored[0], authored[1]), end, (authored[0], end[1]), (end[0], authored[1])):
                at = gm.transform_xform(placed, v32.v3(corner[0] * ground_choice.SIZE, 0.0, -corner[1] * ground_choice.SIZE))
                flat = v32.div(v32.v2(at[0], -at[2]), ground_choice.SIZE)
                low = (min(low[0], flat[0]), min(low[1], flat[1]))
                high = (max(high[0], flat[0]), max(high[1], flat[1]))
            rects.append(gm.rect2(low, v32.sub(high, low)))
        for other in space_nesting.nested_in(layout, here):
            if other not in nested:
                nested.append(other)
    return rects


def land_rooms(layout, space):
    record = map_layout.space(layout, space)
    said = str(record.get("entry", {}).get("land", ""))
    if said == "rooms":
        return True
    if said == "seat" or not record:
        return False
    if "land_rooms_by_rule" not in record:
        record["land_rooms_by_rule"] = land_rooms_by_rule(layout, space)
    return bool(record["land_rooms_by_rule"])


def land_rooms_by_rule(layout, space):
    record = map_layout.space(layout, space)
    if float(record.get("scale", 1.0)) < LAND_ROOM_SCALE or "model" in record:
        return False
    if record.get("parent", map_layout.WORLD) != map_layout.WORLD or bool(record.get("inside", False)) \
            or str(record.get("level", {}).get("floor", "")) != "cells" or not miniature_on_land(layout, space):
        return False
    members = record.get("members", [])
    rects = []
    for member in members:
        room = str(member)
        if map_layout.terrain_of(layout, room) in UNDER_LAND or map_layout.frame_of(layout, room) != map_layout.WORLD \
                or map_layout.storey_of(layout, room) != 0:
            return False
        rect = v32.grow(map_layout.rect_of(layout, room), -0.01)
        for other in rects:
            if v32.intersects(other, rect):
                return False
        if not map_layout.is_free(layout, rect, map_layout.WORLD, 0, members):
            return False
        rects.append(rect)
    return bool(rects)


def miniature_ground(layout, record):
    from bake.shared import vocab
    stated = str(record.get("entry", {}).get("ground", ""))
    if stated:
        return stated
    counts = {}
    best = "FIELD"
    for member in record.get("members", []):
        rid = str(member)
        if rid not in layout.rooms:
            continue
        terrain = map_layout.terrain_of(layout, rid)
        if terrain in map_layout.BUILT_OR_DUG or terrain in vocab.terrain("water"):
            continue
        counts[terrain] = counts.get(terrain, 0) + 1
        if counts[terrain] > counts.get(best, 0):
            best = terrain
    return best


def land_across(layout, rid, direction):
    for other in map_layout.of_room(layout, rid, direction):
        if other != rid and not map_layout.water(layout, other) and not map_layout.deathtrap(layout, other):
            return other
    return ""


def bank_pairs(layout):
    result = {}
    for rid in layout.rooms:
        if not map_layout.water(layout, rid) or map_layout.deathtrap(layout, rid):
            continue
        pairs = []
        for side in (0, 1):
            one = land_across(layout, rid, map_layout.HORIZONTAL[side])
            other = land_across(layout, rid, map_layout.HORIZONTAL[side + 2])
            if not one or not other:
                continue
            roads = 0
            for direction in (map_layout.HORIZONTAL[side], map_layout.HORIZONTAL[side + 2]):
                if "ROAD" in layout.rooms[rid]["exits"].get(direction, {}).get("flags", []):
                    roads += 1
            pairs.append([one, other, roads])
        if pairs:
            result[rid] = pairs
    return result


UNDER_DECK_LEAST = 1.2


def deck_over(layout, rid):
    river = land_read.under_bridge(layout, rid)
    if river:
        return river
    if rid not in layout.rooms:
        return ""
    frame = ml.frame_of(layout, rid)
    for other in ml.rooms_at(layout, frame, ml.cell_of(layout, rid)):
        if other != rid and (other in layout.land.decks or "bridge" in ml.room_name(layout, other).lower()) \
                and ground_choice.room_floor(layout, other) > ground_choice.room_floor(layout, rid) + UNDER_DECK_LEAST \
                and rect_index.rects_overlap(ml.rect_of(layout, rid), ml.rect_of(layout, other)):
            return other
    return ""


def standing_miniatures(layout):
    from bake.layout_py import foot_read, ground_choice, space_nesting
    found = []
    if not layout.frames.spaces:
        return found
    rivers = {str(entry[0]): True for entry in layout.land.under.values()}
    for space in space_nesting.space_ids(layout):
        if not miniature_on_land(layout, space):
            continue
        record = map_layout.space(layout, space)
        dry = False
        for member in record.get("members", []):
            rid = str(member)
            if rid not in layout.rooms or map_layout.frame_of(layout, rid) != map_layout.WORLD or map_layout.cell_of(layout, rid)[2] != 0:
                continue
            if abs(ground_choice.band_lift(layout, rid)) > 0.01 or map_layout.terrain_of(layout, rid) in UNDER_LAND:
                continue
            if map_layout.is_deck(layout, rid) or rid in rivers or map_layout.water(layout, rid):
                continue
            dry = True
            break
        if dry:
            found.append({"space": space, "rect": foot_read.footprint_rect(layout, space), "terrain": miniature_ground(layout, record)})
    return found
