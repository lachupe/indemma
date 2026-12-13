"""LandRead (src/shared/map/land_read.gd) over the layout state: the bridges, the border ways and the ledges the elevation wrote, the
climbs a ledge room's border ways give (with RoomFacts.climb_side, bake/rooms/room_facts.gd), and the land cells of a land step."""
from __future__ import annotations

from bake.layout_py import map_layout


def under_bridge(layout, rid):
    under = layout.land.under
    return str(under[rid][0]) if rid in under else ""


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


def cell_facts(layout):
    if not map_layout.has_land(layout):
        return None
    return layout.ground.land.cells


def cell_land(layout, cell):
    facts = cell_facts(layout)
    return facts is not None and facts.land(cell[0], cell[1])
