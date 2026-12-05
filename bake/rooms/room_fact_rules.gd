class_name RoomFactRules
extends RefCounted

const SCHEMA: int = 1
const DIRECTIONS: Array[String] = ["west", "north", "east", "south", "up", "down"]
const EXIT_FLAG_WORDS: Dictionary = {"CLIMB": "climb", "RANDOM": "random", "SPECIAL": "special", "FLOW": "flow",
	"NO_FLEE": "noflee", "DAMAGE": "damage", "FALL": "fall", "GUARDED": "guarded", "UNMAPPED": "unmapped"}
const DOOR_FLAG_WORDS: Dictionary = {"HIDDEN": "hidden", "NEED_KEY": "needkey", "NO_BLOCK": "noblock",
	"NO_BREAK": "nobreak", "NO_PICK": "nopick", "NO_BASH": "nobash", "DELAYED": "delayed", "ACTION": "action",
	"CALLABLE": "callable", "KNOCKABLE": "knockable", "MAGIC": "magic"}

static func all_of(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var rooms: Dictionary = {}
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		rooms[id] = room_of(catalogue, overlay, id)
	return {"schema": SCHEMA, "rooms": rooms}

static func room_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var terrain: String = str(catalogue.field(id, "terrain", "FIELD"))
	var wears: Dictionary = KitFace.room_kit(catalogue, overlay, id, patch, str(patch.get("masonry", CaveRule.default_family(terrain))))
	var exits: Dictionary = {}
	var own: Dictionary = catalogue.rooms[id].get("exits", {})
	for direction: String in DIRECTIONS:
		if own.has(direction):
			exits[direction] = exit_of(catalogue, overlay, id, direction, own[direction])
	var floor_terrain: String = PlaceFloor.terrain_of(catalogue, id)
	var sides: Dictionary = {"sea_cliff": [], "sea_edge": [], "stated": [], "climb": [], "inlaid": []}
	for side: int in range(4):
		sides["sea_cliff"].append(MapPresentation.sea_cliff(catalogue, overlay, id, side))
		sides["sea_edge"].append(MapPresentation.sea_edge(catalogue, overlay, id, side))
		sides["stated"].append(MapPresentation.stated_boundary(catalogue, overlay, id, side))
		sides["climb"].append(MapPresentation.climb_side(catalogue, id, side))
		sides["inlaid"].append(MapPresentation.inlaid_door(patch, side))
	var facts: Dictionary = {
		"look": patch,
		"masonry": str(patch.get("masonry", CaveRule.default_family(terrain))),
		"cave": CaveRule.applies_to(terrain),
		"floor_terrain": floor_terrain,
		"natural_terrain": PlaceFloor.natural_terrain(catalogue, id),
		"indoor": MapPresentation.is_indoor(catalogue, overlay, id),
		"sky": SkyRule.on(catalogue, overlay).sky(id),
		"look_sky": SkyRule.on(catalogue, overlay).look_sky(id),
		"deathtrap": MapPresentation.is_deathtrap(catalogue, id),
		"built": MapPresentation.built_room(catalogue, overlay, id),
		"house_inside": Settlements.house_inside(catalogue, overlay, [id]),
		"kit": str(wears.get("kit", "")),
		"kit_roofed": bool(wears.get("roofed", false)),
		"exits": exits,
		"closed": MapPresentation.closed_kind(catalogue, overlay, id),
		"wall_top": MapPresentation.wall_top(catalogue, overlay, id),
		"earth_wall_top": MapPresentation.earth_wall_top(catalogue, overlay, id),
		"watch_platform": MapPresentation.watch_platform(catalogue, overlay, id),
		"wharf": MapPresentation.wharf(catalogue, overlay, id),
		"waterfront": MapPresentation.waterfront(catalogue, overlay, id),
		"waterfront_deck": MapPresentation.waterfront_deck(catalogue, overlay, id),
		"inside_landing": MapPresentation.inside_landing(catalogue, overlay, id),
		"quay_sides": Array(MapPresentation.quay_sides(catalogue, overlay, id)),
		"natural_city": MapPresentation.natural_city(catalogue, id),
		"roofed_city": MapPresentation.roofed_city(catalogue, id),
		"street_like": MapPresentation.street_like(catalogue, id),
		"many_buildings": MapPresentation.many_buildings(catalogue, id),
		"over_lava": MapPresentation.over_lava(catalogue, id),
		"over_water": MapPresentation.over_water(catalogue, id),
		"water_kind": MapPresentation.water_kind(catalogue, id),
		"water_kinds": four(MapPresentation.water_kinds(catalogue, id)),
		"water_edges": four(MapPresentation.water_edges(catalogue, id, overlay)),
		"water_beside": four(MapPresentation.water_edges(catalogue, id)),
		"keepers": Array(MapPresentation.keeper_roles(catalogue, id)),
		"services": Array(MapPresentation.services(catalogue, id)),
		"guild": MapPresentation.guild_kind(catalogue, id),
		"text": MapPresentation.room_text(catalogue, id),
		"biome_density": MapPresentation.biome_density(catalogue, id, floor_terrain),
		"natural_ground": RoomWays.natural_ground(catalogue, id, floor_terrain),
		"encloses": MapBuildings.encloses(catalogue, overlay, id),
		"stops_eave": MapBuildings.stops_eave(catalogue, overlay, id),
		"mark_rooms": MapPresentation.mark_rooms(catalogue, id).keys(),
		"path_rooms": Array(MapPresentation.path_rooms(catalogue.layout, id)),
		"course_kinds": Array(WaterRooms.course_kinds(catalogue, overlay, id)),
		"waded": WaterRooms.waded(catalogue, overlay, id),
		"pool": four(WaterRooms.pool_shape(catalogue, overlay, id)),
		"roads": MapPresentation.roads(catalogue, overlay, id),
		"maze": MapPresentation.maze_room(catalogue, id),
		"shire": Settlements.region_around(catalogue, overlay, [id]) in Settlements.SMIAL_REGIONS,
		"watery": catalogue.field(id, "terrain", "") in MapPresentation.WATERY,
		"wall_look": MaterialRule.wall_look(patch.get("materials")),
		"wall_tint": colour(MaterialRule.wall_tint(patch.get("materials"), "")),
		"tint_by_culture": tint_by_culture(patch.get("materials")),
		"aloft": RoomFacts.stands_aloft(catalogue, overlay, id),
		"canopy": str(GroundCanopy.of(catalogue, overlay, id)),
		"gnarled": GroundCanopy.gnarled(catalogue, id),
		"one_tree": GroundCanopy.one_tree(catalogue, id),
		"culture": PlacePeople.kit_culture(catalogue, id),
		"read_culture": PlacePeople.read_culture(catalogue, id),
		"people": PlacePeople.of(catalogue, id),
		"people_by": PlacePeople.by(catalogue, id),
		"house_model": DoorLook.building_model(catalogue, overlay, id),
		"open_water": SeaLevel.open_water(catalogue, id, "", overlay),
		"sea_words": SeaLevel.sea_words(str(catalogue.field(id, "name", "")), str(catalogue.field(id, "description", ""))),
		"ceiling_art": RoomProps.ceiling_only(str(catalogue.field(id, "description", ""))),
		"edge_styles": edge_styles(catalogue, overlay, id),
		"rock": MapPresentation.cave_masonry(catalogue, overlay, id, 0, []),
		"sides": RoomFacts.side_records(catalogue, id),
		"spiral": SpiralStair.applies(catalogue, id),
		"smial": Settlements.is_smial(catalogue, overlay, [id]),
		"home": Settlements.is_home(catalogue, overlay, [id]),
		"culture_tint": colour(MaterialRule.wall_tint({}, PlacePeople.read_culture(catalogue, id))),
	}
	facts.merge(sides)
	return facts

static func four(value: Vector4) -> Array:
	return [value.x, value.y, value.z, value.w]

static func exit_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, entry: Dictionary) -> Dictionary:
	var ranked: Array[String] = MapPresentation.ranked_targets(catalogue, id, direction)
	var target: String = ranked[0] if not ranked.is_empty() else ""
	var targets: Array[String] = ExitRule.of_room(catalogue.rooms, id, direction)
	var one_way: Dictionary = {}
	var back_unmapped: Dictionary = {}
	var said: Dictionary = {}
	for each: String in targets:
		one_way[each] = MapPresentation.one_way(catalogue, id, direction, each)
		back_unmapped[each] = MapPresentation.back_unmapped(catalogue, direction, each)
		said[each] = MapPresentation.says_one_way(catalogue, id, direction, each)
	var named: Dictionary = MapPresentation.named_door(catalogue, id, direction, entry)
	return {
		"visible": MapPresentation.visible_exit(entry),
		"secret": MapPresentation.secret_door(entry),
		"seamless": MapPresentation.seamless_door(entry),
		"delayed": MapPresentation.delayed_door(entry),
		"label": MapPresentation.door_label(named),
		"door_name": MapPresentation.door_name(catalogue, id, direction),
		"target": target,
		"tied": MapPresentation.step_tied(catalogue, id, direction),
		"manner": MapPresentation.exit_manner(entry),
		"climb_way": MapPresentation.climb_way(catalogue, id, direction),
		"into_noride": not target.is_empty() and MapPresentation.rides_into_noride(catalogue, id, target),
		"far_end": RoomWays.far_end(catalogue, id, direction),
		"road": MapPresentation.road(catalogue, overlay, id, direction, true),
		"flag_words": flag_words(entry),
		"targets": targets,
		"one_way": one_way,
		"back_unmapped": back_unmapped,
		"said": said,
		"shifting": MapPresentation.shifting_exit(entry),
		"way": RoomWays.way_of(catalogue, overlay, id, direction) if direction in ["up", "down"] else {},
		"derived_kind": str(RoomWays.derived_way(catalogue, id, direction).get("kind", "stairs")) if direction in ["up", "down"] else "",
	}

static func flag_words(entry: Dictionary) -> Array[String]:
	var words: Array[String] = []
	var flags: Array = entry.get("flags", [])
	for flag: String in EXIT_FLAG_WORDS:
		if flag in flags:
			words.append(EXIT_FLAG_WORDS[flag])
	if "DOOR" in flags:
		for flag: String in DOOR_FLAG_WORDS:
			if flag in entry.get("door_flags", []):
				words.append(DOOR_FLAG_WORDS[flag])
	return words

static func colour(value: Color) -> Array:
	return [value.r, value.g, value.b, value.a]

static func tint_by_culture(materials: Variant) -> bool:
	if not materials is Dictionary:
		return false
	return not MaterialRule.TONE_TINTS.has(str(materials.get("tone", ""))) \
		and MaterialRule.KIND_TINTS.get(str(materials.get("walls", "")), Color.WHITE) == Color.WHITE

static func edge_styles(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Array:
	var found: Array = []
	var drawn: Array = []
	for style: Variant in MapPresentation.SIDE_STYLE_KIND:
		if not MapPresentation.SIDE_STYLE_KIND[style] in drawn:
			drawn.append(MapPresentation.SIDE_STYLE_KIND[style])
	for side: int in range(4):
		var across: Array = catalogue.layout.beside(id, side)
		var styles: Array = []
		for kind: Variant in drawn:
			var style: String = str(MapPresentation.side_style(catalogue, overlay, id, side, across, str(kind)).get("kind", ""))
			if not style.is_empty():
				styles.append(style)
		found.append(styles)
	return found
