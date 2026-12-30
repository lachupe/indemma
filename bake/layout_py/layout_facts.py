"""LayoutFacts.fill (tools/found_gd/layout/layout_facts.gd): what the layout stores of itself after the seat (layer 9f), each record one owner's,
in GDScript's order: the ground records (ground_records.records), the spaces' grounds (ground_records.space_records), the storeys
(Storeys.records), the buildings (map_buildings.records), the space facts (SpaceFacts.records), the forest seeds (ForestSeeds.records),
the water flow (water_flow.field), the sea levels (SeaLevel.records) and the room rows (ground_model.room_rows). `Facts` holds what
they read: the room rules' World `w` over the live layout, the rule views `reads`, the catalogue, overlay and layout state."""
from __future__ import annotations

import math

from bake.layout_py import godot_math as gm
from bake.layout_py import ground_edges, ground_model, ground_records, map_buildings, map_elevation, rect_index, space_nesting, space_schema, water_flow
from bake.layout_py import storeys as storeys_mod
from bake.layout_py import map_layout as ml
from bake.layout_py.godot_values import Vector2i
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import look, presentation, sky as sky_mod, wear
from bake.room_rules.side_records import boundary
from bake.shared import grid, vocab

FOREST_VOTERS = ("FIELD", "HILLS", "MOUNTAINS", "CITY")
DEFAULT_SEEDS = ("FOREST", "BRUSH")
SEA_SIDES = ("north", "east", "south", "west")
SEA_DROP = 1.2
SHIP_STOREYS = 3
UNDER_SURFACE = grid.LEVEL_HEIGHT * 0.86
TOWN_GROUND = ("CITY", "ROAD")
OVER_TOWN_CELLS = 2.0
BANK_TOUCH = 0.5
DEFAULT_FAMILY = "worked"


class Facts:
    def __init__(self, reads, w, catalogue, overlay, layout):
        self.reads, self.w, self.catalogue, self.overlay, self.layout = reads, w, catalogue, overlay, layout

    def terrain(self, rid):
        return self.reads.catalogue.field(rid, "terrain", "")

    def sky(self, rid):
        return self.w.sky.sky(rid)


def coordinate(catalogue, rid):
    p = catalogue.rooms[rid]["map_position_enu"]
    return int(p[0]), int(p[1]), int(p[2])


def forest(f):
    layout = f.layout
    specs = {}
    for region, entry in (f.w.overlay.data.get("regions") or {}).items():
        if isinstance(entry, dict) and isinstance(entry.get("filler"), dict):
            specs[str(region)] = entry["filler"]
    seeds, voters, hills = {}, {}, {}
    for rid in f.catalogue.rooms:
        at = ml.cell_of(layout, rid) if ml.frame_of(layout, rid) == ml.WORLD else coordinate(f.catalogue, rid)
        cell = Vector2i(at[0], at[1])
        terrain = f.terrain(rid)
        region = f.w.overlay.region_of(f.w.catalogue, rid)
        spec = specs.get(region, {})
        if spec and terrain in spec.get("seeds", DEFAULT_SEEDS) and not presentation.is_indoor(f.w, rid):
            if cell not in seeds:
                seeds[cell] = [region, at[2], []]
            seeds[cell][2].append(rid)
            continue
        if terrain == "HILLS" and spec:
            for dy in range(-1, 2):
                for dx in range(-1, 2):
                    hills[Vector2i(cell[0] + dx, cell[1] + dy)] = True
        if terrain in FOREST_VOTERS and (terrain != "CITY" or not presentation.is_indoor(f.w, rid)):
            voters[cell] = True
    for cell in seeds:
        voters.pop(cell, None)
    return {"seeds": seeds, "voters": list(voters), "hills": list(hills)}


def ships_by_parent(layout):
    ships = {}
    for other in space_nesting.space_ids(layout):
        if space_nesting.is_ship(layout, other) and not space_nesting.is_wreck(layout, other):
            ships.setdefault(str(ml.space(layout, other).get("parent", "")), []).append(other)
    return ships


def sea_level(f, space, storey, ships):
    layout = f.layout
    water, fronts = [], []
    for rid in storeys_mod.members_at(layout, space, storey):
        floor_y = space_nesting.floor_in_frame(layout, rid, space)
        if presentation.open_water(f.w, rid):
            water.append(floor_y)
        elif presentation.sea_sides(f.w.resolve(rid)) and f.sky(rid) == sky_mod.OPEN:
            fronts.append(floor_y)
    for ship in ships.get(space, ()):
        anchor = str(ml.front_way(layout, ship).get("room", ""))
        if ml.frame_of(layout, anchor) == space and rect_index.authored_cell(layout, anchor)[2] == storey:
            fronts.append(space_nesting.floor_in_frame(layout, anchor, space))
    level = math.nan
    if water:
        water.sort()
        level = water[len(water) // 2]
    if fronts:
        fronts.sort()
        under = fronts[len(fronts) // 2] - SEA_DROP
        level = under if math.isnan(level) else min(level, under)
    if math.isnan(level) and space_nesting.is_wreck(layout, space):
        floors = sorted(space_nesting.floor_in_frame(layout, rid, space) for rid in storeys_mod.members_at(layout, space, storey))
        if floors:
            return floors[len(floors) // 2] + UNDER_SURFACE
    if math.isnan(level) and space_nesting.is_ship(layout, space):
        for up in range(storey + 1, storey + SHIP_STOREYS + 1):
            if storeys_mod.members_at(layout, space, up):
                return sea_level(f, space, up, ships)
    return level


def sea_levels(f):
    found, ships = {}, ships_by_parent(f.layout)
    for space in space_nesting.space_ids(f.layout):
        storeys = {}
        for rid in space_nesting.members_of(f.layout, space):
            storey = rect_index.authored_cell(f.layout, rid)[2]
            if str(storey) not in storeys:
                storeys[str(storey)] = sea_level(f, space, storey, ships)
        storeys = {key: level for key, level in storeys.items() if not math.isnan(level)}
        if storeys:
            found[space] = storeys
    return found


def below_shown(layout, frame):
    return frame != ml.WORLD and str(ml.space(layout, frame).get("entry", {}).get("below", "")) == "shown"


def storey_span(layout, frame):
    levels = [cell[2] for cell in ml.index_of(layout, frame)]
    return (min(levels), max(levels)) if levels else (0, 0)


def street(f, rid):
    if ml.terrain_of(f.layout, rid) in TOWN_GROUND:
        return True
    if rid not in f.catalogue.rooms:
        return False
    for entry in (f.catalogue.rooms[rid].get("exits") or {}).values():
        if isinstance(entry, dict) and "ROAD" in (entry.get("flags") or []):
            return True
    return False


def town_under(f, rid, offset=1):
    layout = f.layout
    return [other for other in rect_index.near_point(layout, ml.centre_of(layout, rid), OVER_TOWN_CELLS, ml.frame_of(layout, rid), ml.storey_of(layout, rid) - offset)
            if not ml.realised(layout, other) and street(f, other) and f.sky(other) == sky_mod.OPEN]


def storey_rooms(layout, frame, storey):
    asked = {}
    for cell, rooms in ml.index_of(layout, frame).items():
        if cell[2] != storey:
            continue
        for rid in rooms:
            if rid not in asked:
                asked[rid] = True
                yield rid


def over_town(f, frame, storey, depth=0):
    if frame == ml.WORLD:
        return False
    layout = f.layout
    over_below = -1
    for rid in storey_rooms(layout, frame, storey):
        if ml.realised(layout, rid) or ml.undrawn(layout, rid) or f.sky(rid) == sky_mod.UNDERGROUND:
            continue
        if town_under(f, rid):
            return True
        for foot in ml.of_room(layout, rid, "down"):
            if ml.frame_of(layout, foot) != frame or ml.storey_of(layout, foot) != storey - 1:
                continue
            if ml.realised(layout, foot) or ml.undrawn(layout, foot) or f.sky(foot) == sky_mod.UNDERGROUND:
                continue
            if rid in ml.of_room(layout, foot, "up") and town_under(f, foot, offset=0):
                return True
        for under in rect_index.below(layout, rid):
            lower = str(under)
            if ml.realised(layout, lower) or f.sky(lower) == sky_mod.UNDERGROUND:
                continue
            if town_under(f, lower):
                return True
            if depth < 8:
                if over_below < 0:
                    over_below = 1 if over_town(f, frame, storey - 1, depth + 1) else 0
                if over_below == 1:
                    return True
    return False


def town_base(f, frame, storey):
    if below_shown(f.layout, frame):
        return min(storey, storey_span(f.layout, frame)[0])
    base, steps = storey, 0
    while steps < 16 and over_town(f, frame, base):
        base -= 1
        steps += 1
    return base


def banks_of(f, rid):
    layout = f.layout
    own = gm.rect_grow(ml.rect_of(layout, rid), BANK_TOUCH)
    reach = max(own[2], own[3]) * 0.5
    found = []
    for other in rect_index.near_point(layout, gm.rect_center(own), reach, ml.frame_of(layout, rid), ml.storey_of(layout, rid) + 1):
        if ml.realised(layout, other) or ml.undrawn(layout, other) or not gm.rect_intersects(own, ml.rect_of(layout, other)):
            continue
        if f.sky(other) == sky_mod.OPEN:
            found.append(other)
    return found


def bank_rooms(f, frame, storey):
    found = {}
    layout = f.layout
    if frame == ml.WORLD or below_shown(layout, frame):
        return found
    water = vocab.terrain("water")
    for rid in storey_rooms(layout, frame, storey):
        if ml.realised(layout, rid) or ml.undrawn(layout, rid) or ml.terrain_of(layout, rid) not in water or f.sky(rid) != sky_mod.OPEN:
            continue
        if banks_of(f, rid):
            found[rid] = True
    return found


def storeys(f):
    found = {}
    for frame in f.layout.frames.cells:
        if frame == ml.WORLD:
            continue
        low, high = storey_span(f.layout, frame)
        here = {}
        for storey in range(low, high + 1):
            base = town_base(f, frame, storey)
            banks = list(bank_rooms(f, frame, storey))
            if base != storey or banks:
                here[str(storey)] = {"b": base, "k": banks}
        if here:
            found[str(frame)] = here
    return found


def town_culture(f, rid):
    if not rid or rid not in f.catalogue.rooms:
        return ""
    frame = ml.frame_of(f.layout, rid)
    if frame == ml.WORLD:
        return ""
    for member in ml.space(f.layout, frame).get("members", []):
        found = f.w.people.kit_culture(str(member)) if str(member) in f.catalogue.rooms else ""
        if found:
            return found
    return ""


def legend_house(f, record):
    entrance = space_schema.front_into(record)
    front = space_schema.front_room(record)
    known = entrance in f.catalogue.rooms
    inside = f.w.resolve(entrance) if known else {}
    terrain = ml.terrain_of(f.layout, entrance) if known else "INDOORS"
    family = look.family_of(inside, terrain, f.w.up_a_tree(entrance)) if known else DEFAULT_FAMILY
    culture = f.w.people.kit_culture(front) if front in f.catalogue.rooms else ""
    if not culture:
        culture = town_culture(f, front)
    own_kit = str(inside.get("wall_kit", ""))
    kit = look.under_roof(own_kit if own_kit else look.kit_for(culture, "", family, True))
    if not kit and family == "worked":
        kit = look.built_of(culture, True)[0]
    placed = wear.placed(f.w, entrance, inside, family, kit, culture) if known else ""
    wood = bool(placed) and wear.stands_in_wood(f.w, entrance, inside, family)
    if front in f.catalogue.rooms and family == "worked":
        side = record["front"]["dir"]
        outside = f.w.resolve(front)
        shell = (outside.get("wall_kits_by_side") or {}).get(side)
        if shell:
            placed = look.under_roof(shell)
            wood = False
    anchor = front if front else entrance
    kit, wall = placed or kit, "timber" if wood else ""
    if known:
        kit, wall, _ = wear.renewal(f.w, entrance, wear.in_group(f.w, entrance, inside, family)["from"], family, kit, wall, culture)
    else:
        kit, wall, _ = wall_kits.renewed(family, kit, wall, None, culture)
    return {"culture": culture, "kit": kit, "look": wall,
            "roof": map_buildings.roof_facts(f.w, f.layout.rooms, [entrance], [gm.ZERO3I], [entrance, anchor])}


def space_facts(f):
    found = {}
    for space in space_nesting.space_ids(f.layout):
        record = ml.space(f.layout, space)
        facts = {}
        settled = f.w.layout.space(space)
        if boundary.palisaded_space(f.w, settled):
            members = space_nesting.members_of(f.layout, space)
            facts["p"] = True
            facts["c"] = boundary.settlement_culture(f.w, members)
            facts["g"] = boundary.ring_gate(f.w, settled)
        members = space_nesting.members_of(f.layout, space)
        if members and presentation.is_smial(f.w, members):
            facts["sm"] = True
        if members and presentation.is_home(f.w, members):
            facts["hm"] = True
        if space_schema.legend_house(record):
            facts["lh"] = legend_house(f, record)
        if facts:
            found[space] = facts
    return found


def space_grounds(f):
    return ground_edges.space_records(f.w, f.reads.catalogue, f.layout)


def buildings(f):
    return map_buildings.records(f.w, f.layout, f.catalogue.rooms, map_elevation.shelled(f.reads.catalogue))


FILLS = {"space_grounds": space_grounds, "storeys": storeys, "buildings": buildings, "space_facts": space_facts, "forest": forest, "sea_levels": sea_levels,
         "room_rows": ground_model.room_rows}
BEFORE_WATER = ("space_grounds", "storeys", "buildings", "space_facts", "forest")


def neighbours(f):
    return {rid: f.w.layout.rooms[rid]["beside"] for rid in f.catalogue.rooms}


def fill(f, asks, grounds=None):
    """LayoutFacts.fill over `f`: the ground records first (ground_records.records, the way keys asked of `asks`), each record of FILLS in
    GDScript's order, the water flow solved into the layout's meta between the forest and the sea levels, the room rows last."""
    layout = f.layout
    ml.put(layout, "grounds", ground_records.records(f.reads, layout, f.w, asks, grounds))
    ml.put(layout, "ground_rows", None)
    for name in BEFORE_WATER:
        ml.put(layout, name, FILLS[name](f))
    water_flow.field(f.catalogue, layout)
    ml.put(layout, "sea_levels", sea_levels(f))
    ml.put(layout, "room_rows", FILLS["room_rows"](f))
    ml.put(layout, "neighbours", neighbours(f))
