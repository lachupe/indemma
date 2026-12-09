"""One room's record, the `room_fact` piece (RoomFactRules.room_of): everything about the room, its four sides and its exits."""
from __future__ import annotations

from bake.room_facts import look, presentation as p, water, ways, words
from bake.sides import boundary, door_models, side_records

DIRECTIONS = ("west", "north", "east", "south", "up", "down")
SPIRAL_NAMES = ("The Endless Stair",)


def spiral(w, rid):
    c = w.catalogue
    name = c.name(rid)
    if SPIRAL_NAMES and name not in SPIRAL_NAMES:
        return False
    if "stair" not in name.lower() or not words.rx("spiral_stair.NAME_WORDS").search(name):
        return False
    exits = c.exits_of(rid)
    along = sum(1 for d, e in exits.items() if p.visible_exit(e) and d in p.SIDES)
    if along > 1 or not p.visible_exit(exits.get("up", {})) or not p.visible_exit(exits.get("down", {})):
        return False
    return words.rx("spiral_stair.WORDS").search(words.joined(c, rid)) is not None


def exit_of(w, rid, direction, entry):
    c = w.catalogue
    ranked = p.ranked_targets(w, rid, direction)
    target = ranked[0] if ranked else ""
    targets = c.targets(rid, direction)
    return {
        "visible": p.visible_exit(entry),
        "door_name": p.door_name(w, rid, direction),
        "name_from": p.name_from(w, rid, direction),
        "target": target,
        "tied": p.step_tied(w, rid, direction),
        "manner": p.exit_manner(entry),
        "climb_way": p.climb_way(w, rid, direction),
        "into_noride": bool(target) and p.rides_into_noride(w, rid, target),
        "far_end": p.far_end(w, rid, direction),
        "road": p.road(w, rid, direction),
        "flag_words": p.flag_words(entry),
        "targets": targets,
        "one_way": {t: p.one_way(w, rid, direction, t) for t in targets},
        "back_unmapped": {t: p.back_unmapped(w, direction, t) for t in targets},
        "said": {t: p.says_one_way(w, rid, direction, t) for t in targets},
        "shifting": p.shifting_exit(entry),
        "way": ways.way_of(w, rid, direction) if direction in ("up", "down") else {},
        "derived_kind": str(ways.derived_way(w, rid, direction).get("kind", "stairs")) if direction in ("up", "down") else "",
    }


INDOOR_LOOKS = {"hobbit": "timber", "silvan": "timber", "trollish": "rough"}
BUILT_SPACES = ("house", "compact", "keep", "village", "quarter", "stack", "tower")


def room_kit(w, rid, patch, family):
    t = w.catalogue.field(rid, "terrain", "FIELD")
    roofed = look.roofed(t, patch) or w.sky.look_sky(rid) != "open"
    kit = str(patch.get("wall_kit", ""))
    if roofed:
        kit = look.under_roof(kit)
    wall = look.wall_look(patch.get("materials"))
    culture = w.people.kit_culture(rid)
    stated = ""
    if family == "worked" and not kit and not wall:
        stated = w.layout.space_walls(rid)
        if stated == "dungeon":
            kit, wall = "", ""
        elif culture in INDOOR_LOOKS:
            kit, wall = "", INDOOR_LOOKS[culture]
        else:
            kit, wall = (look.under_roof("mannish") if roofed else "mannish"), ""
    return {"kit": kit, "look": wall, "roofed": roofed, "walls": stated, "culture": culture}


def natural_ground(w, rid, terrain):
    if terrain in ("CITY", "INDOORS"):
        return False
    return w.layout.family_of(w.layout.space_of(rid)) not in BUILT_SPACES


def colour(value):
    return list(value) + [1.0]


def room_of(w, rid):
    c = w.catalogue
    patch = w.resolve(rid)
    terrain = c.field(rid, "terrain", "FIELD")
    own = c.rooms[rid]["exits"]
    exits = {d: exit_of(w, rid, d, own[d]) for d in DIRECTIONS if d in own}
    floor_terrain = w.floors.terrain_of(rid)
    materials = patch.get("materials")
    family = str(patch.get("masonry", look.default_family(terrain)))
    wears = room_kit(w, rid, patch, family)
    facts = {
        "look": patch,
        "kit": wears["kit"],
        "kit_roofed": wears["roofed"],
        "natural_ground": natural_ground(w, rid, floor_terrain),
        "masonry": str(patch.get("masonry", look.default_family(terrain))),
        "cave": look.cave(terrain),
        "under_rock": w.sky.under_rock(rid),
        "floor_terrain": floor_terrain,
        "natural_terrain": w.floors.natural_terrain(rid),
        "indoor": p.is_indoor(w, rid),
        "sky": w.sky.sky(rid),
        "look_sky": w.sky.look_sky(rid),
        "deathtrap": c.deathtrap(rid),
        "built": p.built_room(w, rid),
        "house_inside": p.house_inside(w, [rid]),
        "exits": exits,
        "closed": p.closed_kind(w, rid),
        "wall_top": p.wall_top(w, rid),
        "earth_wall_top": p.earth_wall_top(w, rid),
        "watch_platform": p.watch_platform(w, rid),
        "wharf": p.wharf(w, rid),
        "waterfront": p.waterfront(w, rid),
        "waterfront_deck": p.waterfront_deck(w, rid),
        "inside_landing": p.inside_landing(w, rid),
        "natural_city": p.natural_city(w, rid),
        "roofed_city": p.roofed_city(w, rid),
        "street_like": p.street_like(w, rid),
        "many_buildings": p.many_buildings(w, rid),
        "over_lava": p.over_lava(w, rid),
        "over_water": p.over_water(w, rid),
        "bridge": p.is_bridge(w, rid),
        "water_under": p.water_under(w, rid),
        "water_kind": p.water_kind(w, rid),
        "water_kinds": p.water_kinds(w, rid),
        "water_edges": p.water_edges(w, rid),
        "water_beside": p.water_edges(w, rid, False),
        "keepers": p.keeper_roles(w, rid),
        "services": p.services(w, rid),
        "guild": p.guild_kind(w, rid),
        "text": p.text(w, rid),
        "biome_density": p.biome_density(w, rid, floor_terrain),
        "encloses": w.encloses(rid),
        "stops_eave": w.encloses(rid) or p.stands_aloft(w, rid),
        "mark_rooms": p.mark_rooms(w, rid),
        "path_rooms": p.path_rooms(w, rid),
        "roads": p.roads(w, rid),
        "path_arms": p.path_arms(w, rid),
        "course_kinds": water.course_kinds(w, rid),
        "waded": water.waded(w, rid),
        "pool": water.pool_shape(w, rid),
        "maze": w.maze.is_maze(rid),
        "shire": p.region_around(w, [rid]) in p.SMIAL_REGIONS,
        "watery": terrain in p.WATERY,
        "wall_look": look.wall_look(materials),
        "wall_tint": colour(look.wall_tint(materials, "")),
        "tint_by_culture": look.tint_by_culture(materials),
        "aloft": p.stands_aloft(w, rid),
        "canopy": p.canopy(w, rid),
        "gnarled": p.gnarled(w, rid),
        "one_tree": p.one_tree(w, rid),
        "culture": w.people.kit_culture(rid),
        "read_culture": w.people.read_culture(rid),
        "people": w.people.of(rid),
        "people_by": w.people.by(rid),
        "house_model": door_models.building_model(w, rid),
        "open_water": p.open_water(w, rid),
        "sea_words": p.sea_words(c.name(rid), c.field(rid, "description")),
        "ceiling_art": p.ceiling_only(c.field(rid, "description")),
        "rock": p.cave_masonry(w, rid, 0, []),
        "spiral": spiral(w, rid),
        "smial": p.is_smial(w, [rid]),
        "home": p.is_home(w, [rid]),
        "culture_tint": colour(look.wall_tint({}, w.people.read_culture(rid))),
        "sea_cliff": [p.sea_cliff(w, rid, s) for s in range(4)],
        "sea_edge": [p.sea_edge(w, rid, s) for s in range(4)],
        "stated": [p.stated_boundary(w, rid, s) for s in range(4)],
        "climb": [p.climb_side(w, rid, s) for s in range(4)],
        "inlaid": [p.inlaid_door(patch, s) for s in range(4)],
        "quay_sides": boundary.quay_sides(w, rid),
        "edge_styles": boundary.edge_styles(w, rid),
        "sides": side_records.side_records(w, rid),
    }
    facts.update(w.layout.land(rid))
    return facts
