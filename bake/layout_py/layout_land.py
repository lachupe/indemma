from __future__ import annotations

from bake.layout_py import godot_math as gm
from bake.layout_py import map_layout as ml
from bake.layout_py import rect_index
from bake.layout_py.map_layout import put


def clear_elevation(layout):
    land = layout.land
    for name in ("elevation", "elevation_records", "border_ways", "ledge_rooms"):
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
