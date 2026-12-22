"""LandRead (src/shared/map/land_read.gd) over the layout state: the land the layout stands on (the sampler, the ground's land and
its cell facts and side banks), the bridges, the border ways and the ledges the elevation wrote, and the climbs a ledge room's border
ways give (with RoomFacts.climb_side, tools/found_gd/rooms/room_facts.gd)."""
from __future__ import annotations

from bake.layout_py import ground_choice, map_layout, rect_index
from bake.layout_py import world_surface as ws
from bake.layout_py.godot_values import Color

SIDE_BANKS = "side_banks.json"
BANKS = "banks"
NO_KIND = Color(0.0, 0.0, 0.0, 0.0)


class ClassesUnread(NotImplementedError):
    pass


def land_kind(layout, cell):
    surface = layout.land.sampler.get_object() if map_layout.has_land(layout) else None
    if surface is None or not hasattr(surface, "class_at"):
        if isinstance(surface, ws.WorldSurface):
            raise ClassesUnread("LandRead.land_kind reads the classes image, which world_surface.py does not read (drawn only)")
        return NO_KIND
    return surface.class_at(cell[0], cell[1])


def cell_facts(layout):
    if not ground_choice.has_land(layout):
        return None
    return layout.ground.land.land_cells


def cell_sea(layout, cell):
    facts = cell_facts(layout)
    return facts is not None and facts.sea(cell[0], cell[1])


def cell_land(layout, cell):
    facts = cell_facts(layout)
    return facts is not None and facts.land(cell[0], cell[1])


def side_bank(layout, rid, side):
    if not ground_choice.has_land(layout):
        return ""
    banks = layout.ground.land.side_banks
    if banks is None or not banks.has(BANKS, rid):
        return ""
    return str(banks.value(BANKS, rid, "sides")[side])


def land_sampler(layout):
    return layout.land.sampler


def sync_ground(layout):
    sampler = layout.land.sampler
    held = sampler.get_object() if map_layout.has_land(layout) else None
    if isinstance(held, ws.WorldSurface):
        ground_choice.attach(layout, held)
    else:
        ground_choice.attach_sampler(layout, sampler)


def take_land(layout, sampler):
    map_layout.put(layout.land, "sampler", sampler)
    sync_ground(layout)
    map_layout.put(layout, "surface_version", layout.surface_version + 1)


def deck_banks(layout, rid):
    if not map_layout.is_deck(layout, rid):
        return []
    banks = layout.land.decks[rid][0]
    return [str(banks[0]), str(banks[1])]


def under_bridge(layout, rid):
    under = layout.land.under
    return str(under[rid][0]) if rid in under else ""


def pier_over(layout, dry, water, dry_rect, water_rect):
    return not map_layout.water(layout, dry) and map_layout.water(layout, water) \
        and water in map_layout.of_room(layout, dry, "down") and rect_index.smaller_inside(dry_rect, water_rect)


def shares_by_design(layout, a, b, a_rect, b_rect):
    return any(map_layout.is_bridge(layout, rid) or map_layout.is_deck(layout, rid) for rid in (a, b)) \
        or under_bridge(layout, a) == b or under_bridge(layout, b) == a \
        or pier_over(layout, a, b, a_rect, b_rect) or pier_over(layout, b, a, b_rect, a_rect)


def facing_in(layout, asker, there):
    under = layout.land.under
    for room in there:
        rid = str(room)
        if rid not in under or str(under[rid][0]) not in there:
            continue
        entry = under[rid]
        if not asker or asker == str(entry[1]) or asker == str(entry[2]):
            return rid
        return str(entry[0])
    if layout.paths_drawn and layout.land.under_paths:
        for room in there:
            waters = layout.land.under_paths.get(str(room), [])
            if not waters:
                continue
            if not asker or asker == str(waters[1]):
                return str(waters[0])
            if asker == str(waters[0]):
                return str(waters[1])
            return str(room)
    return str(there[0]) if there else ""


def border_way(layout, rid, direction):
    ways = layout.land.border_ways
    if not ways:
        return {}
    return ways.get(rid + ":" + direction, {})


def has_ledge(layout, rid):
    return rid in layout.land.ledge_rooms


def climbs_of(layout, rid):
    found = []
    if not has_ledge(layout, rid):
        return found
    for direction in ("up", "down"):
        way = border_way(layout, rid, direction)
        if bool(way.get("ledge", False)):
            found.append({"side": int(way["side"]), "to": str(way["to"]), "rise": float(way["rise"]),
                          "run": float(way.get("run", 0.0)), "along": float(way.get("along", 0.0)), "flank": int(way.get("flank", -1)),
                          "kind": str(way.get("kind", "path")), "by": str(way.get("by", "")), "why": str(way.get("why", "")),
                          "lay": str(way.get("lay", "flank")), "lanes": int(way.get("lanes", 1))})
    return found


def climb_side(layout, rid):
    if not has_ledge(layout, rid):
        return -1
    found = climbs_of(layout, rid)
    return int(found[0].get("side", -1)) if found else -1

