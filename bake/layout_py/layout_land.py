from __future__ import annotations

import copy

from bake.layout_py import ground_choice, layout_placement, layout_seat, map_layout
from bake.layout_py.map_layout import put
from bake.layout_py.space_elevation import snappedf
from bake.room_rules.room_facts import words
from bake.ways import kinds


def clear_elevation(layout):
    land = layout.land
    for name in ("elevation", "elevation_records", "border_ways", "ledge_rooms"):
        land.props[name].clear()
    layout.elevation_groups.clear()
    put(layout, "elevation_counts", {})
    put(layout, "elevation_version", layout.elevation_version + 1)


def bank_side(layout, rid):
    entry = layout.land.under[rid]
    run = map_layout.cell_minus(map_layout.cell_of(layout, str(entry[2])), map_layout.cell_of(layout, str(entry[1])))
    candidates = [1, 3]
    if run.x == 0:
        candidates = [0, 2]
    ends = [side for side in range(4) if map_layout.of_room(layout, str(entry[0]), map_layout.HORIZONTAL[side])]
    if not ends:
        return candidates[0]
    sides = [side for side in ends if side in candidates]
    if not sides:
        sides = ends
    land = layout.land
    if land.bank_words is None:
        put(land, "bank_words", words.settings_rx("bank_words"))
    if land.way_words is None:
        put(land, "way_words", words.settings_rx("way_words"))
    for room in (rid, str(entry[0])):
        said = layout.rooms[room].get("fields", {}).get("description", []) if room in layout.rooms else []
        text = str(said[0]) if said else ""
        for sentence in kinds.sentences(text):
            lowered = words.normalize(sentence)
            if land.way_words.search(lowered) is None:
                continue
            for found in land.bank_words.finditer(lowered):
                name = found.group(1).lower()
                named = map_layout.HORIZONTAL.index(name) if name in map_layout.HORIZONTAL else -1
                if named in sides:
                    return named
    return sides[0]


def bridge_ways(layout):
    result = {}
    for rid in layout.land.under:
        bridge = str(layout.land.under[rid][0])
        if bridge not in layout.rooms:
            continue
        side = bank_side(layout, rid)
        rise = snappedf(ground_choice.room_floor(layout, bridge) - ground_choice.room_floor(layout, rid), 0.01)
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
