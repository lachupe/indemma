class_name OverlaySchema
extends RefCounted


const SCHEMA: int = 4
const FOUND_LAYER: String = "res://data/overlays/found.json"

static func house_designs() -> Dictionary:
	return TypedRead.dict_of(JsonFile.fixed("res://data/house_kit/standing.json"))

static func plain_designs() -> Dictionary:
	return TypedRead.dict_of(TypedRead.dict_of(JsonFile.fixed("res://data/model_doors.json")).get("models"))

static func is_found(candidate: Dictionary) -> bool:
	return candidate.get("found") is Dictionary
const SCHEMA_V3: int = 3

const PANDORA_SEED_LAYER: String = "res://data/overlays/pandora_seed.json"
const RELIEF_CLIMBS_LAYER: String = "res://data/overlays/relief_climbs.json"
const RELIEF_SCALE_LAYER: String = "res://data/overlays/relief_scale.json"
const GAME_OVERLAY: String = "res://data/world_overlay.json"
const READINGS_CLIMBS_LAYER: String = "res://data/overlays/readings_climbs.json"
const READINGS_SIDES_LAYER: String = "res://data/overlays/readings_sides.json"
const PROPS_FILE: String = "props.json.gz"
const READINGS_WATER_LAYER: String = "res://data/overlays/readings_water.json"
const READINGS_SKIES_LAYER: String = "res://data/overlays/readings_skies.json"
const READINGS_CEILINGS_LAYER: String = "res://data/overlays/readings_ceilings.json"
const PLACES_ENVELOPES_LAYER: String = "res://data/overlays/places_envelopes.json"
const READINGS_PLACES_LAYER: String = "res://data/overlays/readings_places.json"
const READINGS_PLACES_OVER_LAYER: String = "res://data/overlays/readings_places_over.json"
const READINGS_LIGHT_LAYER: String = "res://data/overlays/readings_light.json"
const READINGS_MIST_LAYER: String = "res://data/overlays/readings_mist.json"
const READINGS_GROUND_LAYER: String = "res://data/overlays/readings_ground.json"
const READINGS_PLACE_LAYER: String = "res://data/overlays/readings_place.json"
const READINGS_MATERIALS_LAYER: String = "res://data/overlays/readings_materials.json"
const HOUSE_CENSUS_LAYER: String = "res://data/overlays/house_census.json"

const GROUPS: Array[String] = ["terrain", "regions", "areas", "rooms", "spaces"]

const ROOM_HALF: float = 8.0
const PLACEMENT_KEYS: Array[String] = ["at", "facing", "scale"]
const WAY_PLACEMENT_KEYS: Array[String] = ["at", "facing", "scale", "reach", "size", "drawn_by"]
const WAY_DRAWERS: Array[String] = ["city"]
const PLACED_KEYS: Array[String] = ["prop", "at", "facing", "scale", "origin", "evidence", "n", "where", "amount"]
const ORIGINS: Array[String] = ["words", "reading", "hand", "seeded", "flag"]
const DOOR_LOOK_INLAY: String = "inlay"
const DOOR_LOOK_ROCKDOOR: String = "rockdoor"
const INLAID_LOOKS: Array[String] = [DOOR_LOOK_INLAY, DOOR_LOOK_ROCKDOOR]
const DOOR_LOOKS: Array[String] = ["growth", "rock", "ground", "fence", "wall", "stone", DOOR_LOOK_INLAY, DOOR_LOOK_ROCKDOOR]
const DOOR_SIZE_RANGE := Vector2(0.25, 2.0)
const KEYED_FIELDS: Array[String] = ["boundaries", "door_leaves", "door_looks", "door_sizes", "doorway_kits", "wall_kits_by_side", "one_sided_doors", "side_kinds", "place", "fingerprints", "portals"]
const ITEM_KINDS: Array[String] = ["baked", "reading", "list", "hand", "seed", "exit", "spot", "slot"]

const WATER_DRY: Array[String] = ["land", "bed", "water"]

const TERRAINS: Array[String] = [
	"FIELD", "FOREST", "HILLS", "WATER", "ROAD", "MOUNTAINS", "INDOORS", "CITY",
	"BRUSH", "SHALLOW", "TUNNEL", "CAVERN", "UNDERWATER", "RAPIDS",
]

const FIELDS: Dictionary = {
	"region": "name",
	"biome": "name",
	"masonry": "masonry",
	"wall_kit": "name",
	"wall_kits_by_side": "wall_kits_by_side",
	"dressed": "flag",
	"culture": "culture",
	"ground_color": "color",
	"palette": "color",
	"saturation": "scale",
	"environment": "environment",
	"sky": "sky",
	"look_sky": "sky",
	"building": "flag",
	"road_style": "road_style",
	"streets": "streets",
	"complex": "flag",
	"boundaries": "boundaries",
	"town_edge": "town_edge",
	"elven_roof": "elven_roof",
	"door_leaves": "door_leaves",
	"door_looks": "door_looks",
	"door_sizes": "door_sizes",
	"one_sided_doors": "one_sided_doors",
	"doorway_kits": "doorway_kits",
	"side_kinds": "side_kinds",
	"tree_scale": "scale",
	"vegetation": "scale",
	"variant": "variant",
	"canopy": "scale",
	"tree_height": "span",
	"dead_trees": "scale",
	"cobwebs": "variant",
	"eyes": "scale",
	"gloom": "scale",
	"filler": "filler",
	"snow": "scale",
	"land": "land",
	"suppress": "names",
	"accents": "names",
	"props": "props",
	"add": "props",
	"baked_props": "baked_props",
	"hand": "hand_props",
	"remove": "removals",
	"place": "places",
	"fingerprints": "fingerprints",
	"curated": "flag",
	"landmark": "landmark",
	"note": "text",
	"server_id": "text",
	"ways": "ways",
	"elevation": "elevation",
	"instance_grade": "instance_grade",
	"climb": "climb",
	"position": "position",
	"local": "local",
	"size": "size",
	"scale": "room_scale",
	"relief_scale": "relief_scale",
	"water_pace": "water_pace",
	"water_dry": "water_dry",
	"waterfall": "waterfall",
	"mist": "mist",
	"lamp": "lamp",
	"open_over_water": "flag",
	"waterfront": "waterfront",
	"stands_on": "stands_on",
	"particles": "reading_kind",
	"ground_cover": "reading_kind",
	"materials": "materials",
	"looks_out": "looks_out",
	"up_a_tree": "flag",
	"way_models": "way_models",
	"built_floor": "built_floor",
	"house_model": "house_model", "by": "text", "house_group": "text", "house_inside": "flag", "house_stands": "flag",
	"house_in_place": "house_in_place",
	"ceiling_rise": "rise",
	"ceiling_hall": "text",
	"ceiling_unseen": "flag",
	"dome": "flag",
	"roof_state": "roof_state",
	"roof_open_side": "roof_side",
	"daylight": "flag",
	"house_words": "house_words",
	"envelope": "envelope",
	"path_course": "path_course", "trodden": "trodden", "way_stands": "way_stands",
}

const MASONRY: Array[String] = ["natural", "worked", "hewn"]
const MATERIAL_WALLS: Array[String] = ["dressed_stone", "rough_stone", "hewn_rock", "living_rock", "marble", "brick",
	"timber", "wattle", "earth", "hide", "living_wood"]
const MATERIAL_FLOORS: Array[String] = ["flagstones", "cobbles", "tiles", "marble", "planks", "earth", "rushes", "carpet",
	"rock", "sand", "gravel", "broken"]
const MATERIAL_TONES: Array[String] = ["pale", "dark", "grey", "red", "warm", "green"]
const MATERIAL_CULTURES: Array[String] = ["dwarven", "numenorean", "elven", "silvan", "mannish", "dunlending", "hobbit",
	"orcish", "trollish"]
const MATERIAL_STATES: Array[String] = ["ruined", "forgotten", "abandoned", "neglected", "worn", "defiled"]
const MATERIAL_BASES: Array[String] = ["stated", "implied", "lore", "desc", "building", "region", "road", "named"]
const MATERIAL_ROOFS: Array[String] = ["timber", "stone", "hide"]
const MATERIAL_ROOF_STONES: Array[String] = ["slate", "dark_slate"]
const ENVIRONMENTS: Array[String] = ["interior", "outdoor"]
const SKY_NAMES: Array[String] = ["open", "roofed", "underground"]
const ROAD_STYLES: Array[String] = ["trail", "dirt", "gravel", "paved"]
const STREET_FLOORS: Array[String] = ["earth", "sand", "gravel", "cobbles", "broken", "paved"]
const BOUNDARY_SIDES: Array[String] = ["west", "north", "east", "south"]
const PATH_COURSES: Array[String] = ["straight"]
const BOUNDARY_KINDS: Array[String] = ["stone", "rock", "hedge", "none"]
const TOWN_EDGE_KINDS: Array[String] = ["stone", "rock", "hedge", "none", "fence", "low_wall", "town_wall"]
const ELVEN_ROOFS: Array[String] = ["white_tile", "weathered_shingle"]
const ROOF_STATES: Array[String] = ["whole", "holed", "half", "gone", "unknown"]
const ROOF_SIDES: Array[String] = ["west", "north", "east", "south"]
const SIDE_KINDS: Array[String] = ["sea_edge", "open_water", "cliff", "crag", "scree", "ruin_wall", "thorns", "wood_edge", "brush", "fence",
	"bank", "hedge", "parapet", "low_wall", "earth_wall", "palisade", "town_wall", "railing"]
const RAIL_MAKES: Array[String] = ["rivendell_rail", "havens_rail", "havens_barricade", "rivendell_wood_rail", "rivendell_dark_rail", "lorien_rail", "lorien_screen", "orc_rail", "rivendell_trellis"]
const SIDE_HEIGHTS: Array[String] = ["low", "high"]
const SIDE_ALONG: Array[String] = ["west half", "east half", "north half", "south half", "west end", "east end",
	"north end", "south end"]
const SLOTS: Array[String] = [
	"floor_nw", "floor_ne", "floor_sw", "floor_se", "floor_center", "edge_north",
	"edge_south", "edge_east", "edge_west",
]

static func empty() -> Dictionary:
	return {"schema": SCHEMA, "world": "mume", "terrain": {}, "regions": {}, "areas": {}, "rooms": {}, "spaces": {}}

const SPACE_FIELDS: Dictionary = {
	"name": "name", "family": "family", "rooms": "keys", "add": "keys", "remove": "keys", "house_join": "keys", "rule": "rule", "seed": "key",
	"front": "way", "into": "key", "portals": "portals", "display": "display", "icon": "icon", "scale": "space_scale",
	"origin": "space_origin", "evidence": "text", "state": "state", "note": "text", "by": "text", "ground": "terrain",
	"floor": "floor", "heights": "heights", "layout": "layout", "kind": "space_kind", "taken_by": "space_ids",
	"model": "model", "below": "below",
	"model_height": "model_height",
	"model_scale": "model_scale",
	"model_shift": "model_shift",
	"stairwell_model": "model",
	"footing": "space_footing",
	"model_rim": "model_rim",
	"model_ruins": "space_flag", "house_model": "space_flag", "house_under": "space_flag", "house_apart": "space_flag", "one_roof": "one_roof",
	"town_gate": "town_gate",
	"earthworks": "earthworks",
	"hillside": "hillside",
	"ring_course": "ring_course",
	"wood_round": "wood_round",
	"frame": "frame", "parent": "space_parent",
	"number": "space_number",
	"aliases": "aliases",
	"walls": "space_walls",
	"members": "keys",
	"land": "space_land",
}
const MODEL_PREFIX: String = "res://"
const MODEL_SUFFIX: String = ".glb"
const SHELL_PLANS: String = "res://data/house_kit/shells/"
const MODEL_BUILT: String = "built"
const HEIGHTS: Array[String] = ["stated"]
const FOOTINGS: Array[String] = ["cut", "draped"]
const TOWN_GATES: Array[String] = ["great"]
const RING_COURSE_KINDS: Array[String] = ["stone", "palisade", "open"]
const RING_EPS: float = 0.000001
const RING_COURSE_KEYS: Array[String] = ["parts", "towers", "open"]
const RING_COURSE_FIELDS: Array[String] = ["kind", "points", "reason", "rise", "assembly", "beyond"]
const HILLSIDE_FIELDS: Array[String] = ["storey", "area", "lines", "rooms", "ramps", "over", "groves", "evidence"]
const HILLSIDE_HIGHEST: float = 10.0 * Grid.LEVEL_HEIGHT
const RIDGE_HIGHEST: float = 40.0 * Grid.LEVEL_HEIGHT
const TOWN_HEDGE_SIZES: Dictionary[String, Vector2] = {
	"height": Vector2(1.0, 9.0),
	"width": Vector2(0.5, 9.0),
	"bank": Vector2(0.0, 2.0),
	"gap": Vector2(2.0, 16.0),
}
const ENVELOPE_PRESETS: Array[String] = ["cavern", "hall", "chasm"]
const ENVELOPE_EDGES: Array[String] = ["dark", "rock", "drop"]
const ENVELOPE_DRESSING: Array[String] = ["stalagmite", "boulder", "rubble", "pillar_row", "water"]
const ENVELOPE_GLOW_AT: Array[String] = ["middle", "north", "east", "south", "west", "northeast", "northwest", "southeast",
	"southwest", "below"]
const ENVELOPE_ORIGINS: Array[String] = ["reading", "hand"]
const ENVELOPE_REACH := Vector2(4.0, 96.0)
const ENVELOPE_PITCH := Vector2(4.0, 32.0)
const ENVELOPE_STRENGTH_MOST: float = 2.0
const ENVELOPE_SIDE_EDGES: Array[String] = ["wall", "rim", "drop", "open"]
const ENVELOPE_RECESSES_MOST: int = 6
const ENVELOPE_DOORS: Array[String] = ["boulder"]
const LAMP_KINDS: Array[String] = ["torch", "fire", "campfire", "lamp", "fungus", "lava", "glow", "wall_torches", "great_fire"]
const LAMP_FROM: Array[String] = ["north", "east", "south", "west", "northeast", "northwest", "southeast", "southwest",
	"above", "below"]
const SPACE_KINDS: Array[String] = ["dark tower", "tower", "gate", "keep", "temple", "barrow", "mine", "cave", "inn", "hut",
	"house", "stair", "shaft", "door", "path", "town", "village", "wreck"]
const FLOORS: Array[String] = ["cave", "rooms"]
const BELOW: Array[String] = ["shown", "hidden", "seen"]
const LAYOUT_NAMED: String = "named"
const LAYOUT_OVER: String = "over"
const LAYOUTS: Array[String] = ["held", LAYOUT_NAMED, LAYOUT_OVER]
const SPACE_ORIGINS: Array[String] = ["rule", "hand", "pandora"]
const SPACE_WALLS: Array[String] = ["dungeon"]
const SPACE_STATES: Array[String] = [SpaceIds.REJECTED, SpaceSchema.ACCEPTED]
const AUTO: String = "auto"
const AUTO_FIELDS: Array[String] = ["display", "icon", "scale"]

static func without_auto(entry: Dictionary) -> Dictionary:
	var result: Dictionary = entry
	for field: String in AUTO_FIELDS:
		var value: Variant = entry.get(field)
		if value is String and value == AUTO:
			if is_same(result, entry):
				result = entry.duplicate(true)
			result.erase(field)
	return result
const FOOTPRINT_REACH: float = 256.0
const PORTAL_LOOKS: Array[String] = ["none", "door", "model", "unseen"]

static func space_error(patch: Dictionary) -> String:
	if patch.has("members") and not SpaceIds.is_rejected(patch):
		return "'members' only lists the rooms a rejection (\"state\": \"rejected\") turns down; a hand's space lists its rooms as 'rooms'"
	for key: String in patch:
		if not SPACE_FIELDS.has(key):
			return "Unknown field '%s'" % key
		if not valid_space_value(str(SPACE_FIELDS[key]), patch[key]):
			if key == "model":
				return "Invalid value for 'model': %s is not the res:// path of an existing .glb or shell plan" % str(patch[key])
			return "Invalid value for '%s'" % key
	return ""

static func valid_way(key: Variant) -> bool:
	if not key is String:
		return false
	var way: PackedStringArray = SpaceIds.way_of(str(key))
	return valid_room_key(way[0]) and (way[1] in BOUNDARY_SIDES or way[1] in MapLayout.VERTICAL)

static func valid_portals(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: Variant in value:
		if not (key is String and key == SpaceSchema.MAIN_WAY) and not valid_way(key):
			return false
		if not value[key] is Dictionary:
			return false
		var said: Dictionary = value[key]
		var across: bool = str(key) == SpaceSchema.MAIN_WAY or SpaceIds.way_of(str(key))[1] in BOUNDARY_SIDES
		for field: Variant in said:
			var given: Variant = said[field]
			match str(field):
				"at":
					if not given is Array or (given as Array).size() != 2 or not finite_number(given[0]) or not finite_number(given[1]):
						return false
				"size":
					if not given is Array or (given as Array).size() != 2:
						return false
					for axis: Variant in given:
						if not finite_number(axis) or float(axis) <= 0.0 or float(axis) * SpaceSchema.UNITS > FOOTPRINT_REACH:
							return false
				"offset":
					if not given is Array or (given as Array).size() != 2:
						return false
					for axis: Variant in given:
						if not finite_number(axis) or absf(float(axis)) > FOOTPRINT_REACH:
							return false
				"facing":
					if not finite_number(given):
						return false
				"own":
					if not given is bool:
						return false
				"claim":
					if not (given is bool and given and said.has("size")):
						return false
				"over_line":
					if not across or not finite_number(given) or float(given) <= 0.0 or float(given) > FOOTPRINT_REACH or not said.has("size"):
						return false
				"look":
					if not given in PORTAL_LOOKS or (str(given) == SpaceSchema.LOOK_UNSEEN and not across):
						return false
				"stands":
					if not (given is String and given == "room"):
						return false
				"icon":
					if not given in MapLayout.ICONS or not across:
						return false
				"model":
					if not valid_model(given) or not across:
						return false
				"evidence":
					if not given is String:
						return false
				"sized":
					if not across or not finite_number(given) or float(given) < 2.0 or float(given) > 32.0:
						return false
				"sized_front":
					if not finite_number(given) or float(given) < 0.0 or float(given) > 1.0 or not said.has("sized"):
						return false
				"sink":
					if not finite_number(given) or float(given) < 0.0 or float(given) > 4.0 or not said.has("sized"):
						return false
				_:
					return false
	return true

static func entrance_display(entrance: Dictionary) -> String:
	if entrance.has("display"):
		return str(entrance["display"])
	if entrance.has("icon") or entrance.has("model"):
		return "portal"
	return "rule" if entrance.has("at") or entrance.has("facing") else "plain"

const ENTRANCE_DISPLAYS: Array[String] = ["portal", "plain", "rule"]

static func valid_model(value: Variant) -> bool:
	if not value is String:
		return false
	var path: String = value
	if path == MODEL_BUILT:
		return true
	if path.begins_with(SHELL_PLANS) and path.ends_with(".json"):
		return FileAccess.file_exists(path)
	return path.begins_with(MODEL_PREFIX) and path.to_lower().ends_with(MODEL_SUFFIX) and ResourceLoader.exists(path)

static func valid_room_groups(value: Variant) -> bool:
	if not value is Array or (value as Array).is_empty():
		return false
	for group: Variant in value:
		if not group is Array or (group as Array).size() < 2:
			return false
		var named: Dictionary = {}
		for key: Variant in group:
			if not valid_room_key(key):
				return false
			named[str(key)] = true
		if named.size() != (group as Array).size():
			return false
	return true

static func valid_space_value(kind: String, value: Variant) -> bool:
	if kind in ["display", "icon", "space_scale"] and value is String and value == AUTO:
		return true
	match kind:
		"name":
			return value is String and not (value as String).strip_edges().is_empty()
		"text":
			return value is String
		"key":
			return valid_room_key(value)
		"keys":
			if not value is Array:
				return false
			for key: Variant in value:
				if not valid_room_key(key):
					return false
			return true
		"rule":
			return value in MapLayout.RULES
		"display":
			return value in SpaceSchema.DISPLAYS.values()
		"icon":
			return value in MapLayout.ICONS
		"space_origin":
			return value in SPACE_ORIGINS
		"terrain":
			return value in TERRAINS
		"state":
			return value in SPACE_STATES
		"space_kind":
			return value in SPACE_KINDS
		"family":
			return value is String and (value as String).is_valid_ascii_identifier() and value == (value as String).to_lower()
		"aliases":
			if not value is Array:
				return false
			for alias: Variant in value:
				if not alias is String or (alias as String).strip_edges().is_empty():
					return false
			return true
		"floor":
			return value in FLOORS
		"heights":
			return value in HEIGHTS
		"below":
			return value is String and value in BELOW
		"layout":
			return value in LAYOUTS
		"space_ids":
			if not value is Array:
				return false
			for id: Variant in value:
				if not id is String or (id as String).strip_edges().is_empty():
					return false
			return true
		"frame":
			return SpaceIds.valid_frame(value)
		"space_parent":
			return value is String
		"space_scale":
			return finite_number(value) and float(value) > 0.0 and float(value) <= 1.0
		"space_number":
			return finite_number(value) and float(value) >= 0.0 and float(value) == floorf(float(value))
		"space_land":
			return value is String and value in ["rooms", "seat"]
		"space_footing":
			return value is String and value in FOOTINGS
		"town_gate":
			return value is String and value in TOWN_GATES
		"space_flag":
			return value is bool
		"one_roof":
			return value is bool or valid_room_groups(value)
		"space_walls":
			return value in SPACE_WALLS
		"model_rim":
			return finite_number(value) and float(value) >= 0.0 and float(value) <= 1.0
		"model":
			return valid_model(value)
		"model_height":
			return finite_number(value) and float(value) > 0.0
		"model_scale":
			return finite_number(value) and float(value) > 0.0 and float(value) <= 3.0
		"model_shift":
			return value is Array and (value as Array).size() == 2 and finite_number(value[0]) and finite_number(value[1])
		"earthworks":
			return valid_earthworks(value)
		"hillside":
			return valid_hillside(value)
		"ring_course":
			return valid_ring_courses(value)
		"wood_round":
			return valid_wood_round(value)
		"way":
			return valid_way(value)
		"portals":
			return valid_portals(value)
	return false

static func valid_room_key(value: Variant) -> bool:
	if not value is String:
		return false
	var key: String = value
	if key.begins_with(MapCatalogue.LINEAGE_PREFIX):
		key = key.trim_prefix(MapCatalogue.LINEAGE_PREFIX)
	elif key.begins_with(OverlayKeys.SERVER_PREFIX):
		key = key.trim_prefix(OverlayKeys.SERVER_PREFIX)
	return key.is_valid_int() and int(key) >= 0 and str(int(key)) == key

static func patch_error(patch: Dictionary, measured: bool = false) -> String:
	for key: String in patch:
		if not FIELDS.has(key):
			return "Unknown field '%s'" % key
		if str(FIELDS[key]) == "hand_props":
			var problem: String = hand_error(patch[key], measured)
			if not problem.is_empty():
				return "Invalid value for '%s': %s" % [key, problem]
		elif not valid_value(str(FIELDS[key]), patch[key]):
			return "Invalid value for '%s'" % key
	return ""

static func per_side(value: Variant, ok: Callable) -> bool:
	return value is Dictionary and (value as Dictionary).keys().all(func(side: Variant) -> bool: return side is String \
			and side in BOUNDARY_SIDES and ok.call(value[side]))

static func valid_way_stand(said: Variant) -> bool:
	if not said is Dictionary or not (said as Dictionary).get("stands") is String:
		return false
	var row: Dictionary = said
	if str(row["stands"]).is_empty():
		return row.size() == 1
	return row.size() == 3 and row.get("quote") is String and not str(row["quote"]).is_empty() and row.get("opening") is bool

static func valid_value(kind: String, value: Variant) -> bool:
	match kind:
		"way_stands":
			return value is Dictionary and (value as Dictionary).keys().all(func(side: Variant) -> bool: return side in BOUNDARY_SIDES and valid_way_stand(value[side]))
		"color":
			return value is String and Color.html_is_valid(value)
		"environment":
			return value in ENVIRONMENTS
		"sky":
			return value in SKY_NAMES
		"looks_out":
			if not value is Dictionary or not str((value as Dictionary).get("side", "")) in ["north", "east", "south", "west", "all"]:
				return false
			for part: Variant in value:
				if not part in ["side", "note", "sees"]:
					return false
			if (value as Dictionary).has("sees"):
				if not value["sees"] is Array or (value["sees"] as Array).is_empty():
					return false
				for each: Variant in value["sees"]:
					if not each is String or (each as String).is_empty():
						return false
			return not (value as Dictionary).has("note") or value["note"] is String
		"masonry":
			return value in MASONRY
		"boundary_kind":
			return value is String and value in BOUNDARY_KINDS
		"town_edge":
			return value is String and value in TOWN_EDGE_KINDS
		"elven_roof":
			return value is String and value in ELVEN_ROOFS
		"roof_state":
			return value is String and value in ROOF_STATES
		"roof_side":
			return value is String and value in ROOF_SIDES
		"culture":
			return value is String and value in MATERIAL_CULTURES
		"road_style":
			return value in ROAD_STYLES
		"streets":
			return value is String and value in STREET_FLOORS
		"name":
			return value is String and not (value as String).strip_edges().is_empty()
		"text":
			return value is String
		"rise":
			return (value is float or value is int) and float(value) >= 0.0 and float(value) <= 20.0
		"scale":
			if not (value is float or value is int):
				return false
			var number: float = float(value)
			return is_finite(number) and number >= 0.0 and number <= 4.0
		"variant":
			return (value is int or value is float) and int(value) >= 0 and int(value) < 64
		"span":
			if not value is Array or (value as Array).size() != 2:
				return false
			for number: Variant in value:
				if not (number is float or number is int) or float(number) < 0.5 or float(number) > 40.0:
					return false
			return float(value[0]) <= float(value[1])
		"names":
			if not value is Array:
				return false
			for entry: Variant in value:
				if not entry is String:
					return false
			return true
		"flag": return value is bool
		"house_words":
			return valid_house_words(value)
		"filler":
			return valid_filler(value)
		"land":
			return valid_land(value)
		"props":
			if not value is Array:
				return false
			for entry: Variant in value:
				if not valid_prop(entry):
					return false
			return true
		"hand_props":
			return hand_error(value).is_empty()
		"baked_props":
			if not value is Array:
				return false
			for entry: Variant in value:
				if not valid_baked(entry):
					return false
			return true
		"removals":
			if not value is Array:
				return false
			for item: Variant in value:
				if not item is String or not valid_item_id(item) or not str(item).get_slice(":", 0) in ["baked", "reading", "seed"]:
					return false
			return true
		"fingerprints":
			if not value is Dictionary:
				return false
			for item: Variant in value:
				if not item is String or not valid_item_id(item) or not str(item).get_slice(":", 0) in ["baked", "reading", "seed"]:
					return false
				if not value[item] is String or (value[item] as String).is_empty():
					return false
			return true
		"places":
			if not value is Dictionary:
				return false
			for item: Variant in value:
				if not item is String or not valid_item_id(item) or str(item).get_slice(":", 0) in ["list", "hand"]:
					return false
				var way: bool = item in ["exit:up", "exit:down"]
				if not value[item] is Dictionary or not valid_placement(value[item], WAY_PLACEMENT_KEYS if way else PLACEMENT_KEYS):
					return false
				if way and (value[item] as Dictionary).has("size"):
					var dimensions: Variant = value[item]["size"]
					if not dimensions is Array or (dimensions as Array).size() != 2:
						return false
					for axis: Variant in dimensions:
						if not finite_number(axis) or float(axis) < 1.0 or float(axis) > 2.0 * ROOM_HALF:
							return false
				if way and (value[item] as Dictionary).has("reach") and not (finite_number(value[item]["reach"])
						and float(value[item]["reach"]) > 0.0 and float(value[item]["reach"]) <= 2.0 * Grid.LEVEL_HEIGHT):
					return false
			return true
		"boundaries":
			return per_side(value, func(word: Variant) -> bool: return word is String and word in BOUNDARY_KINDS)
		"trodden": return per_side(value, func(style: Variant) -> bool: return style is String and style in ROAD_STYLES)
		"door_looks":
			return per_side(value, func(word: Variant) -> bool: return word is String and word in DOOR_LOOKS)
		"door_sizes":
			return per_side(value, func(scale: Variant) -> bool: return finite_number(scale) \
					and float(scale) >= DOOR_SIZE_RANGE.x and float(scale) <= DOOR_SIZE_RANGE.y)
		"door_leaves", "one_sided_doors", "doorway_kits", "wall_kits_by_side":
			return per_side(value, func(word: Variant) -> bool: return word is String and not (word as String).strip_edges().is_empty())
		"side_kinds":
			if not value is Dictionary:
				return false
			for side: Variant in value:
				var entry: Variant = value[side]
				if not side is String or not side in BOUNDARY_SIDES or not entry is Dictionary or not entry.get("kind") is String or not entry.get("kind") in SIDE_KINDS:
					return false
				for part: Variant in entry:
					if not part in ["kind", "height", "evidence", "along", "gate", "cliff", "seen", "make", "end_gaps"]:
						return false
				if entry.has("height") and not finite_number(entry["height"]) and not (entry["height"] is String and entry["height"] in SIDE_HEIGHTS):
					return false
				if entry.has("along") and not (entry["along"] is String and entry["along"] in SIDE_ALONG):
					return false
				if entry.has("gate") and not (entry["gate"] is bool and entry.get("kind") in ["fence", "hedge"]):
					return false
				if entry.has("seen") and not (entry["seen"] is bool and bool(entry.get("gate", false))):
					return false
				if entry.has("cliff") and not (entry["cliff"] is bool and entry.get("kind") == "sea_edge"):
					return false
				if entry.has("make") != (entry.get("kind") == "railing") or (entry.has("make") and not (entry["make"] is String and entry["make"] in RAIL_MAKES)):
					return false
				if entry.has("end_gaps"):
					var gaps: Variant = entry["end_gaps"]
					if entry.get("kind") != "railing" or not gaps is Dictionary or (gaps as Dictionary).is_empty():
						return false
					for rail_end: Variant in gaps:
						if not rail_end is String or not rail_end in BOUNDARY_SIDES or ((side in ["north", "south"]) == (rail_end in ["north", "south"])):
							return false
						var width: Variant = gaps[rail_end]
						if not finite_number(width) or TypedRead.num_of(width) <= 0.0:
							return false
				if not entry.get("evidence", "") is String:
					return false
			return true
		"ways": return WayShape.valid_ways(value)
		"house_model":
			if not value is String or not str(value).begins_with("res://"):
				return false
			var path := str(value)
			if path.begins_with("res://src/runtime/houses/") and path.ends_with(".tscn"):
				return house_designs().has(path) and ResourceLoader.exists(path, "PackedScene")
			if path.begins_with("res://data/house_kit/plain/") or path.begins_with("res://data/house_kit/hobbit/"):
				return path.ends_with(".json") and plain_designs().has(path) and FileAccess.file_exists(path)
			return path.ends_with(".glb") and ResourceLoader.exists(path)
		"house_in_place":
			return value is Dictionary and str((value as Dictionary).get("icon", "")) in IN_PLACE_ICONS \
				and not str((value as Dictionary).get("with", "")).is_empty() and (value as Dictionary).size() == 2
		"built_floor":
			if value == null or value is bool:
				return true
			if not value is Dictionary:
				return false
			for key: Variant in value:
				if not str(key) in ["origin", "evidence"] or not value[key] is String:
					return false
			return true
		"way_models":
			if not value is Dictionary:
				return false
			for direction: Variant in value:
				if not direction in ["up", "down"] or not value[direction] is String or str(value[direction]).is_empty():
					return false
			return true
		"path_course":
			if not value is Dictionary or (value as Dictionary).is_empty():
				return false
			for side: Variant in value:
				if str(side) == "up":
					if not valid_hill_course(value[side]):
						return false
					continue
				if not side in BOUNDARY_SIDES:
					return false
				if value[side] is Array:
					if (value[side] as Array).is_empty():
						return false
					for cell: Variant in value[side]:
						if not cell is Array or (cell as Array).size() != 2:
							return false
				elif not value[side] is String or not value[side] in PATH_COURSES:
					return false
			return true
		"instance_grade":
			return finite_number(value) and absf(float(value)) <= Grid.LEVEL_HEIGHT
		"elevation":
			return value == null or (finite_number(value) and absf(float(value)) <= 9.2)
		"climb":
			return value == null or valid_climb(value)
		"position":
			return valid_position(value)
		"local":
			return valid_local(value)
		"size":
			return valid_size(value)
		"room_scale":
			return finite_number(value) and float(value) > 0.0 and float(value) <= 1.0
		"relief_scale":
			return finite_number(value) and float(value) >= 0.7 and float(value) <= 1.0
		"waterfront":
			if not value is Dictionary or not value.get("kind") in ["pier", "jetty", "dock", "landing", "quay", "vessel"] \
					or not value.get("deck", "planks") in ["planks", "logs", "stone"] or not value.get("ruined", false) is bool \
					or not value.get("hull", "ship") in ["ship", "ferry"]:
				return false
			for side: Variant in value.get("water_sides", []):
				if not side in BOUNDARY_SIDES:
					return false
			for part: Variant in value:
				if not part in ["kind", "deck", "water_sides", "ruined", "evidence", "hull"]:
					return false
			return value.get("evidence", "") is String
		"stands_on":
			if not value is Dictionary or not value.get("on") in ["building", "tree", "ship"]:
				return false
			for part: Variant in value:
				if not part in ["on", "evidence"]:
					return false
			return value.get("evidence", "") is String
		"reading_kind":
			if not value is Dictionary or not value.get("kind") is String or (value["kind"] as String).is_empty():
				return false
			for part: Variant in value:
				if not part in ["kind", "amount", "family", "origin", "evidence"] or not value[part] is String:
					return false
			return true
		"mist":
			if not value is Dictionary or not finite_number(value.get("density")) \
					or float(value["density"]) < 0.0 or float(value["density"]) > 0.5:
				return false
			var sides: Variant = value.get("sides", "all")
			if sides is String:
				if not sides in ["all", "water"]:
					return false
			elif sides is Array:
				for side: Variant in sides:
					if not side in BOUNDARY_SIDES:
						return false
			else:
				return false
			for part: Variant in value:
				if not part in ["density", "sides", "origin", "evidence"] or (part in ["origin", "evidence"] and not value[part] is String):
					return false
			return true
		"materials":
			return valid_materials(value)
		"waterfall":
			if not value is Dictionary or not value.get("side", "") in ["", "west", "north", "east", "south"] \
					or not value.get("partner", "across") in ["across", "down", "up", "wall"] \
					or not value.get("role", "") in ["", "top", "foot"]:
				return false
			if value.get("partner", "across") != "across" and str(value.get("side", "")).is_empty():
				return false
			if value.has("corner"):
				var side: int = BOUNDARY_SIDES.find(str(value.get("side", "")))
				var corner: int = BOUNDARY_SIDES.find(str(value["corner"]))
				if side < 0 or corner < 0 or side % 2 == corner % 2 or value.get("partner", "across") != "across":
					return false
			if value.has("behind") and value["behind"] != "opening":
				return false
			if value.has("drop") and value.has("hole"):
				return false
			if value.has("cascade") and (not value.has("drop") or not value["cascade"] is String or TypedRead.text(value, "cascade").strip_edges().is_empty()):
				return false
			var height := "drop" if value.has("drop") else "hole"
			var limit := Grid.SIZE * (4.0 if value.has("cascade") and value.has("basin") else 1.0)
			if value.has(height) and (value.get("partner", "across") != "wall" or not finite_number(value[height])
					or TypedRead.num(value, height) < 1.0 or TypedRead.num(value, height) > limit):
				return false
			if value.has("basin") and (not value.has("drop") or value.has("behind") or not finite_number(value["basin"])
					or TypedRead.num(value, "basin") < 1.0 or TypedRead.num(value, "basin") > Grid.SIZE):
				return false
			if value.has("hole_high") and (not value.has("hole") or not finite_number(value["hole_high"])
					or float(value["hole_high"]) < 1.0 or float(value["hole_high"]) > Grid.SIZE):
				return false
			for part: Variant in value:
				if part in [height, "hole_high", "basin"]:
					continue
				if part in ["width", "along"]:
					if not finite_number(value[part]) or (part == "width" and (float(value[part]) <= 0.0 or float(value[part]) > Grid.SIZE)) \
							or (part == "along" and absf(float(value[part])) > 0.5):
						return false
					continue
				if not part in ["side", "partner", "role", "basis", "origin", "evidence", "corner", "behind", "cascade"] or not value[part] is String:
					return false
			return true
		"envelope":
			return valid_envelope(value)
		"lamp":
			if not value is Dictionary or not str((value as Dictionary).get("kind", "")) in LAMP_KINDS:
				return false
			for part: Variant in value:
				if not part in ["kind", "from", "dark", "night", "tint", "origin", "evidence"] \
						or (part == "from" and not str(value[part]) in LAMP_FROM) \
						or (part == "tint" and not (value[part] is String and str(value[part]).length() == 7 and str(value[part]).begins_with("#") \
							and Color.html_is_valid(value[part]))) \
						or (part in ["dark", "night"] and not value[part] is bool) \
						or (part in ["origin", "evidence"] and not value[part] is String):
					return false
			return true
		"water_pace":
			if value is Dictionary:
				for part: Variant in value:
					if not part in ["pace", "origin", "evidence"] or (part != "pace" and not value[part] is String):
						return false
				value = (value as Dictionary).get("pace")
			return finite_number(value) and float(value) >= 0.0 and float(value) <= 4.0
		"water_dry":
			if not value is Dictionary or not (value as Dictionary).get("ground") is String or not (value as Dictionary)["ground"] in WATER_DRY:
				return false
			for part: Variant in value:
				if not part in ["ground", "origin", "evidence"] or not value[part] is String:
					return false
			return true
		"landmark":
			if not value is Dictionary or not value.get("family") is String:
				return false
			return not value.has("slot") or value["slot"] in SLOTS
	return false

static func valid_envelope(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var envelope: Dictionary = value
	for part: Variant in envelope:
		if not part in ["place", "preset", "reach", "edge", "dressing", "glow", "pitch", "mist", "sides", "origin", "evidence"]:
			return false
	if not envelope.get("place") is String or str(envelope["place"]).is_empty() \
			or not envelope.get("preset") in ENVELOPE_PRESETS or not envelope.get("edge") in ENVELOPE_EDGES \
			or not envelope.get("origin") in ENVELOPE_ORIGINS \
			or not envelope.get("evidence") is String or str(envelope["evidence"]).is_empty():
		return false
	if not finite_number(envelope.get("reach")) or float(envelope["reach"]) < ENVELOPE_REACH.x \
			or float(envelope["reach"]) > ENVELOPE_REACH.y:
		return false
	if not envelope.get("dressing", []) is Array:
		return false
	for item: Variant in envelope.get("dressing", []):
		if not item in ENVELOPE_DRESSING:
			return false
	if envelope.has("pitch") and (not finite_number(envelope["pitch"]) or float(envelope["pitch"]) < ENVELOPE_PITCH.x
			or float(envelope["pitch"]) > ENVELOPE_PITCH.y):
		return false
	if envelope.has("mist") and not envelope["mist"] is bool:
		return false
	if envelope.has("sides"):
		if not envelope["sides"] is Dictionary:
			return false
		for side: Variant in envelope["sides"]:
			if not side in BOUNDARY_SIDES or not valid_envelope_side(envelope["sides"][side]):
				return false
	if envelope.has("glow"):
		if not envelope["glow"] is Dictionary:
			return false
		var glow: Dictionary = envelope["glow"]
		for part: Variant in glow:
			if not part in ["color", "strength", "at"]:
				return false
		if not glow.get("color") is String or str(glow["color"]).length() != 6 or not str(glow["color"]).is_valid_hex_number():
			return false
		var strength: Variant = glow.get("strength", 1.0)
		if not finite_number(strength) or float(strength) <= 0.0 or float(strength) > ENVELOPE_STRENGTH_MOST:
			return false
		if not glow.get("at", "middle") in ENVELOPE_GLOW_AT:
			return false
	return true

static func valid_envelope_side(value: Variant) -> bool:
	if not value is Dictionary or not (value as Dictionary).get("edge") in ENVELOPE_SIDE_EDGES:
		return false
	for part: Variant in value:
		match str(part):
			"edge":
				pass
			"recesses":
				if not finite_number(value[part]) or float(value[part]) != floorf(float(value[part])) \
						or float(value[part]) < 0.0 or float(value[part]) > ENVELOPE_RECESSES_MOST:
					return false
			"door":
				if not value[part] in ENVELOPE_DOORS:
					return false
			"origin":
				if not value[part] in ENVELOPE_ORIGINS:
					return false
			"evidence":
				if not value[part] is String or str(value[part]).is_empty():
					return false
			_:
				return false
	return true

static func valid_materials(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	if (value as Dictionary).has("floor_finish") and (value as Dictionary).get("floor") != "rock":
		return false
	var lists: Dictionary = {"walls": MATERIAL_WALLS, "floor": MATERIAL_FLOORS, "family": MASONRY, "tone": MATERIAL_TONES,
		"culture": MATERIAL_CULTURES, "state": MATERIAL_STATES, "roof": MATERIAL_ROOFS, "roof_stone": MATERIAL_ROOF_STONES,
		"floor_finish": ["smooth"],
		"floor_look": ["grand", "common", "ruby", "homes", "shrine", "market", "temple", "temple_panels"]}
	for part: Variant in value:
		if lists.has(part):
			if not value[part] in lists[part]:
				return false
		elif part in ["rug", "evidence"]:
			if not value[part] is String:
				return false
		elif part == "how":
			if not value[part] is Dictionary:
				return false
			for field: Variant in value[part]:
				if not field in ["walls", "floor", "culture", "state", "roof"] or not value.has(field) \
						or not value[part][field] in MATERIAL_BASES:
					return false
		else:
			return false
	return true

const POSITION_REACH: float = 100000.0
const POSITION_STOREYS: float = SpaceIds.POSITION_STOREYS

const LINE_ORIGINS: Array[String] = ["hand", "macro", "relax", "pandora", "relief", "reading"]

static func valid_provenance(key: String, value: Variant) -> bool:
	if key == "origin":
		return value in LINE_ORIGINS
	return value is String

const CLIMB_RISE: Vector2 = Vector2(0.3, 13.8)
const CLIMB_RUN: Vector2 = Vector2(3.0, 12.5)
const CLIMB_ALONG: float = 6.5
const CLIMB_KINDS: Array[String] = ["path", "stairs", "slope", "bank"]
const CLIMB_LAYS: Array[String] = ["flank", "face"]
const CLIMB_LANES: int = 3
const CLIMB_SEEDS: int = 9973

static func valid_climb(value: Variant) -> bool:
	if not value is Dictionary or not finite_number((value as Dictionary).get("rise")):
		return false
	var entry: Dictionary = value
	for key: Variant in entry:
		match str(key):
			"rise":
				if float(entry[key]) < CLIMB_RISE.x or float(entry[key]) > CLIMB_RISE.y:
					return false
			"run":
				if not finite_number(entry[key]) or float(entry[key]) < CLIMB_RUN.x or float(entry[key]) > CLIMB_RUN.y:
					return false
			"along":
				if not finite_number(entry[key]) or absf(float(entry[key])) > CLIMB_ALONG:
					return false
			"kind":
				if not entry[key] in CLIMB_KINDS:
					return false
			"lay":
				if not entry[key] in CLIMB_LAYS:
					return false
			"lanes":
				if not finite_number(entry[key]) or float(entry[key]) != floorf(float(entry[key])) or float(entry[key]) < 1.0 or float(entry[key]) > CLIMB_LANES:
					return false
			"seed":
				if not finite_number(entry[key]) or float(entry[key]) != floorf(float(entry[key])) or float(entry[key]) < 0.0 or float(entry[key]) >= CLIMB_SEEDS:
					return false
			"origin", "evidence":
				if not valid_provenance(str(key), entry[key]):
					return false
			_:
				return false
	return true

static func valid_local(value: Variant) -> bool:
	if not value is Dictionary or not (value as Dictionary).get("space") is String or str(value["space"]).strip_edges().is_empty():
		return false
	var position: Dictionary = (value as Dictionary).duplicate()
	position.erase("space")
	return position.is_empty() or (position.has("at") and not position.has("keep") and valid_position(position))

static func valid_position(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var entry: Dictionary = value
	for key: Variant in entry:
		match str(key):
			"at", "was":
				var at: Variant = entry[key]
				if not at is Array or (at as Array).size() < 2 or (at as Array).size() > 3:
					return false
				for index: int in range((at as Array).size()):
					var axis: Variant = at[index]
					if not finite_number(axis) or absf(float(axis)) > (POSITION_STOREYS if index == 2 else POSITION_REACH):
						return false
			"keep", "over", "afloat":
				if not entry[key] is bool:
					return false
			"origin", "evidence":
				if not valid_provenance(str(key), entry[key]):
					return false
			_:
				return false
	return entry.has("at") or bool(entry.get("keep", false))

static func valid_size(value: Variant) -> bool:
	if not value is Dictionary or not (value as Dictionary).get("cells") is Array:
		return false
	for key: Variant in value:
		if str(key) in ["origin", "evidence"]:
			if not valid_provenance(str(key), value[key]):
				return false
		elif not str(key) in ["cells", "in", "grow"]:
			return false
	if (value as Dictionary).has("in") and value["in"] != "local":
		return false
	if (value as Dictionary).has("grow") and value["grow"] != "ne":
		return false
	var cells: Array = value["cells"]
	if cells.size() != 2:
		return false
	for axis: Variant in cells:
		if not finite_number(axis) or float(axis) < MapLayout.ROOM_SIZE_MIN - 0.0001 or float(axis) > MapLayout.ROOM_SIZE_MAX + 0.0001:
			return false
	return true

const LAND_FORM: Dictionary = {"ridge": Vector2(0.0, 2.0), "spires": Vector2(0.0, 2.0), "knolls": Vector2(0.0, 2.0), "terrace": Vector2(0.0, 1.0), "relief": Vector2(0.0, 1.0)}

static func valid_land(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: Variant in value:
		match str(key):
			"rock":
				if not (value[key] is String and Color.html_is_valid(value[key])):
					return false
			"strata_dip":
				if not finite_number(value[key]) or float(value[key]) < 0.0 or float(value[key]) > 2.0:
					return false
			"form":
				if not value[key] is Dictionary:
					return false
				for knob: Variant in value[key]:
					var span: Variant = LAND_FORM.get(str(knob))
					if span == null or not finite_number(value[key][knob]) or float(value[key][knob]) < (span as Vector2).x \
							or float(value[key][knob]) > (span as Vector2).y:
						return false
			"evidence":
				if not value[key] is String:
					return false
			_:
				return false
	return true

static func valid_house_words(value: Variant) -> bool:
	const SAID: Dictionary = {"walls": ["timber", "dressed_stone", "brick"], "roof": ["half", "holed"]}
	if not value is Dictionary or str((value as Dictionary).get("from", "")).strip_edges().is_empty():
		return false
	var row: Dictionary = value
	for key: Variant in row:
		if key != "from" and not str(key).trim_suffix("_quote") in SAID:
			return false
	var parts: int = 0
	for part: String in SAID:
		if not row.has(part) and not row.has(part + "_quote"):
			continue
		if not row.get(part, "") in SAID[part] or str(row.get(part + "_quote", "")).strip_edges().is_empty():
			return false
		parts += 1
	return parts > 0

static func valid_filler(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: Variant in value:
		var part: Variant = value[key]
		match str(key):
			"band":
				if not (part is int or part is float) or int(part) < 1 or int(part) > 5:
					return false
			"keep":
				if not part is Array or (part as Array).is_empty():
					return false
				for share: Variant in part:
					if not (share is int or share is float) or float(share) < 0.0 or float(share) > 1.0:
						return false
			"seeds", "kinds":
				if not valid_value("names", part) or (part as Array).is_empty():
					return false
			"height":
				if not valid_value("span", part):
					return false
			"dead":
				if not valid_value("scale", part) or float(part) > 1.0:
					return false
			"canopy":
				if not part is bool:
					return false
			_:
				return false
	return true

static func valid_prop(entry: Variant) -> bool:
	if entry is String:
		return PropNames.has_kind(PropNames.kind_of(entry))
	if not entry is Dictionary:
		return false
	var placed: Dictionary = entry
	if not placed.get("prop") is String or not PropNames.has_kind(PropNames.kind_of(placed["prop"])):
		return false
	if placed.has("origin") and not placed["origin"] in ORIGINS:
		return false
	if placed.has("evidence") and not placed["evidence"] is String:
		return false
	if placed.has("n") and (not finite_number(placed["n"]) or float(placed["n"]) < 1.0 or float(placed["n"]) > 99.0):
		return false
	if placed.has("where") and not placed["where"] is String:
		return false
	if placed.has("amount") and not placed["amount"] in AMOUNT_WORDS:
		return false
	return valid_placement(placed, PLACED_KEYS)

static func hand_error(value: Variant, measured: bool = false) -> String:
	if not value is Array:
		return "a hand list is a list"
	var index: int = -1
	for entry: Variant in value:
		index += 1
		if entry is Dictionary and (entry as Dictionary).has("anchor"):
			var problem: String = exact_hand_error(entry, measured)
			if not problem.is_empty():
				return "hand line %d: %s" % [index, problem]
		elif not valid_prop(entry):
			return "hand line %d is not a valid prop" % index
	return ""

const EXACT_HAND_COMMON: Array[String] = ["prop", "pieces", "anchor", "facing", "height", "tint", "evidence"]
const EXACT_HAND_ANCHORS: Dictionary = {"wall": ["side", "along", "off", "up"], "floor": ["at"], "ceiling": ["at", "drop"]}
const EXACT_HAND_SIDES: Array[String] = ["north", "east", "south", "west"]
const EXACT_HAND_TALLEST: float = 40.0
const EXACT_HAND_STATES: Array[String] = ["whole", "worn", "ruined", "broken", "out", "empty"]
const IN_PLACE_ICONS: Array[String] = ["house", "hut", "tower", "chapel"]

static func exact_hand_error(line: Dictionary, measured: bool = false) -> String:
	var anchor: Variant = line.get("anchor")
	if not anchor is String or not EXACT_HAND_ANCHORS.has(anchor):
		return "anchor must be one of %s" % [EXACT_HAND_ANCHORS.keys()]
	if line.has("n"):
		return "an exact line is one item: no `n`"
	var wanted: Array[String] = EXACT_HAND_COMMON.duplicate()
	for key: Variant in EXACT_HAND_ANCHORS[anchor]:
		wanted.append(str(key))
	for key: String in wanted:
		if not line.has(key):
			return "missing `%s`" % key
	for key: Variant in line:
		if not str(key) in wanted and str(key) != "state":
			return "`%s` is not a field of a %s line" % [key, anchor]
	if line.has("state") and not line["state"] in EXACT_HAND_STATES:
		return "`state` is one of %s" % [EXACT_HAND_STATES]
	if not line["prop"] is String or not PropNames.has_kind(PropNames.kind_of(line["prop"])):
		return "`prop` names no known kind"
	var pieces: Variant = line["pieces"]
	if not pieces is Array or (pieces as Array).is_empty():
		return "`pieces` is a non-empty list of catalogue keys"
	for piece: Variant in pieces:
		if not piece is String or not ImportedPieces.has(piece):
			return "piece %s is not in data/props/imported_pieces.json" % [piece]
	if not finite_number(line["facing"]) or absf(float(line["facing"])) > 360.0:
		return "`facing` is degrees, -360..360"
	if not finite_number(line["height"]) or float(line["height"]) <= 0.0 or float(line["height"]) > EXACT_HAND_TALLEST:
		return "`height` is metres over 0"
	var tint: Variant = line["tint"]
	if not tint is String or not (tint == "none" or (str(tint).length() == 7 and str(tint).begins_with("#") and str(tint).substr(1).is_valid_hex_number() and not str(tint)[1] in ["+", "-"])):
		return "`tint` is \"none\" or \"#rrggbb\""
	if not line["evidence"] is String or str(line["evidence"]).strip_edges().is_empty():
		return "`evidence` is a non-empty text"
	match str(anchor):
		"wall":
			if not line["side"] in EXACT_HAND_SIDES:
				return "`side` is one of %s" % [EXACT_HAND_SIDES]
			if not finite_number(line["along"]) or float(line["along"]) < 0.0 or float(line["along"]) > 1.0:
				return "`along` is 0..1"
			if not finite_number(line["off"]) or float(line["off"]) < 0.0 or float(line["off"]) > ROOM_HALF * 2.0:
				return "`off` is metres into the room, 0..%.0f" % (ROOM_HALF * 2.0)
			if not finite_number(line["up"]) or float(line["up"]) < -float(line["height"]) or float(line["up"]) > EXACT_HAND_TALLEST:
				return "`up` is metres over the floor, or under it by the item's height at the most"
		_:
			var at: Variant = line["at"]
			if not at is Array or (at as Array).size() != 2:
				return "`at` is [east, north]"
			for axis: Variant in at:
				if not finite_number(axis) or (not measured and absf(float(axis)) > ROOM_HALF):
					return "`at` lies within %.0f of the room's middle" % ROOM_HALF
			if anchor == "ceiling" and (not finite_number(line["drop"]) or float(line["drop"]) < 0.0 or float(line["drop"]) > EXACT_HAND_TALLEST):
				return "`drop` is metres down from the ceiling"
	return ""

const BAKED_KEYS: Array[String] = ["prop", "origin", "evidence", "n", "where", "builder", "source", "rule", "material", "make",
	"size", "state", "also", "amount", "on", "faded", "few"]
const AMOUNT_WORDS: Array[String] = ["one", "few", "many", "covers", "littered"]

static func valid_baked(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	var baked: Dictionary = entry
	if not baked.get("prop") is String or not PropNames.has_kind(PropNames.kind_of(baked["prop"])):
		return false
	for key: Variant in baked:
		if not key in BAKED_KEYS:
			return false
	if baked.has("origin") and not baked["origin"] in ORIGINS:
		return false
	if baked.has("amount") and not str(baked["amount"]) in AMOUNT_WORDS:
		return false
	if baked.has("on") and (not baked["on"] is String or not PropNames.has_kind(PropNames.kind_of(str(baked["on"])))):
		return false
	if ["faded", "few"].any(func(key: String) -> bool: return baked.has(key) and not baked[key] is bool):
		return false
	return not baked.has("n") or (finite_number(baked["n"]) and float(baked["n"]) >= 1.0 and float(baked["n"]) <= 99.0)

static func valid_placement(placed: Dictionary, allowed: Array[String]) -> bool:
	for key: Variant in placed:
		if not key in allowed:
			return false
	if placed.has("at"):
		var at: Variant = placed["at"]
		if not at is Array or not (at as Array).size() in [2, 3]:
			return false
		for axis: Variant in at:
			if not finite_number(axis) or absf(float(axis)) > ROOM_HALF:
				return false
	if placed.has("facing") and not finite_number(placed["facing"]):
		return false
	if placed.has("drawn_by") and not placed["drawn_by"] in WAY_DRAWERS:
		return false
	if placed.has("scale"):
		if not finite_number(placed["scale"]) or float(placed["scale"]) <= 0.0 or float(placed["scale"]) > 4.0:
			return false
	return true

static func item_name(item: String) -> String:
	var rest: String = item.substr(item.find(":") + 1)
	var mark: int = rest.rfind("#")
	return rest.substr(0, mark) if mark >= 0 else rest

static func valid_item_id(item: String) -> bool:
	var kind: String = item.get_slice(":", 0)
	var rest: String = item.substr(kind.length() + 1)
	if not item.contains(":") or not kind in ITEM_KINDS or rest.is_empty():
		return false
	match kind:
		"exit":
			return rest in ["up", "down"] or rest in BOUNDARY_SIDES
		"spot", "slot":
			return rest.strip_edges() == rest and not rest.contains(" ")
	var ordinal: String = rest.get_slice("#", 1)
	return rest.contains("#") and ordinal.is_valid_int() and int(ordinal) >= 0 and not rest.get_slice("#", 0).is_empty()

static func valid_wood_round(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var said: Dictionary = value
	for key: Variant in said:
		if not str(key) in ["clear", "band", "evidence"]:
			return false
	for part: Array in [["clear", 0, 3], ["band", 1, 5]]:
		var number: Variant = said.get(part[0])
		if not finite_number(number) or not is_equal_approx(float(number), roundf(float(number))) or float(number) < part[1] or float(number) > part[2]:
			return false
	return int(said["clear"]) + int(said["band"]) <= 5 and said.get("evidence") is String and not str(said["evidence"]).strip_edges().is_empty()

static func valid_earthworks(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var works: Dictionary = value
	for key: Variant in works:
		if not str(key) in ["storey", "bank", "fosse", "spans", "landings", "hedge", "evidence"]:
			return false
	if works.has("storey") and not (finite_number(works["storey"]) and is_equal_approx(float(works["storey"]), roundf(float(works["storey"])))):
		return false
	if not works.has("bank") and not works.has("fosse"):
		return false
	for part: String in ["bank", "fosse"]:
		if not works.has(part):
			continue
		var said: Variant = works[part]
		var measure: String = "top" if part == "bank" else "depth"
		if not said is Dictionary or not (said as Dictionary).get("line") is Array or not finite_number((said as Dictionary).get(measure)) \
				or float(said[measure]) <= 0.0 or float(said[measure]) > 2.0 * Grid.LEVEL_HEIGHT:
			return false
		var line: Array = said["line"]
		if line.size() < 2:
			return false
		for point: Variant in line:
			if not point is Array or (point as Array).size() != 2 or not finite_number(point[0]) or not finite_number(point[1]):
				return false
	if works.has("landings"):
		if not works["landings"] is Array:
			return false
		for box: Variant in works["landings"]:
			if not box is Array or (box as Array).size() != 4 or not (box as Array).all(finite_number):
				return false
			if float(box[0]) >= float(box[2]) or float(box[1]) >= float(box[3]):
				return false
	if works.has("hedge") and not valid_town_hedge(works["hedge"]):
		return false
	if works.has("spans"):
		if not works["spans"] is Array:
			return false
		for key: Variant in works["spans"]:
			if not valid_room_key(key):
				return false
	return true

static func valid_hillside(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var hill: Dictionary = value
	for key: Variant in hill:
		if not str(key) in HILLSIDE_FIELDS:
			return false
	if not finite_number(hill.get("storey")) or not is_equal_approx(float(hill["storey"]), roundf(float(hill["storey"]))):
		return false
	if not hill.get("evidence") is String or str(hill["evidence"]).strip_edges().is_empty():
		return false
	if not hill.get("area") is Array or (hill["area"] as Array).size() != 4 or not (hill["area"] as Array).all(finite_number):
		return false
	var area: Array = hill["area"]
	if float(area[0]) >= float(area[2]) or float(area[1]) >= float(area[3]):
		return false
	if not hill.get("lines") is Array or (hill["lines"] as Array).is_empty() or not (hill["lines"] as Array).all(valid_hill_line):
		return false
	var lines: Array = hill["lines"]
	for next: int in range(1, lines.size()):
		if float(lines[next - 1]["x"]) >= float(lines[next]["x"]):
			return false
	var groves: Variant = hill.get("groves", [])
	return groves is Array and (groves as Array).all(valid_grove) and valid_hill_rooms(hill)

static func valid_grove(value: Variant) -> bool:
	if not value is Array:
		return false
	var row: Array = value
	return row.size() == 5 and row.slice(0, 4).all(finite_number) and minf(float(row[2]), float(row[3])) > 0.0 and row[4] in ["pine", "oak", "beech"]

static func valid_hill_rooms(hill: Dictionary) -> bool:
	if not hill.get("ramps", {}) is Dictionary or not hill.get("rooms") is Array or not hill.get("over", []) is Array:
		return false
	var ramps: Dictionary = hill.get("ramps", {})
	if (hill["rooms"] as Array).is_empty() or not ramps.values().all(valid_hill_ramp):
		return false
	var seen: Dictionary[String, bool] = {}
	for key: Variant in (hill["rooms"] as Array) + ramps.keys() + (hill.get("over", []) as Array):
		if not valid_room_key(key) or seen.has(str(key)):
			return false
		seen[str(key)] = true
	return true

static func valid_hill_line(value: Variant) -> bool:
	return value is Dictionary and (value as Dictionary).size() == 2 and finite_number((value as Dictionary).get("x")) \
			and valid_hill_profile((value as Dictionary).get("points"), RIDGE_HIGHEST)

static func valid_hill_ramp(value: Variant) -> bool:
	if not value is Array or (value as Array).is_empty() or not (value as Array)[0] is Dictionary:
		return valid_hill_profile(value)
	var lines: Array = value
	if lines.size() < 2:
		return false
	var before: float = -INF
	for line: Variant in lines:
		if not line is Dictionary or (line as Dictionary).size() != 2 or not finite_number((line as Dictionary).get("x")) \
				or not valid_hill_profile((line as Dictionary).get("points")) or float(line["x"]) <= before:
			return false
		before = float(line["x"])
	return true

static func valid_hill_profile(value: Variant, highest: float = HILLSIDE_HIGHEST) -> bool:
	if not value is Array or (value as Array).size() < 2:
		return false
	var before: float = -INF
	for point: Variant in value:
		if not point is Array or (point as Array).size() != 2 or not finite_number(point[0]) or not finite_number(point[1]):
			return false
		if float(point[0]) <= before or absf(float(point[1])) > highest:
			return false
		before = float(point[0])
	return true

static func valid_town_hedge(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var hedge: Dictionary = value
	if not hedge.has_all(TOWN_HEDGE_SIZES.keys() + ["pieces", "lines"]) or hedge.size() != TOWN_HEDGE_SIZES.size() + 2:
		return false
	for key: String in TOWN_HEDGE_SIZES:
		var span: Vector2 = TOWN_HEDGE_SIZES[key]
		if not finite_number(hedge[key]) or float(hedge[key]) < span.x or float(hedge[key]) > span.y:
			return false
	if not hedge["pieces"] is Array or (hedge["pieces"] as Array).is_empty() or not hedge["lines"] is Array or (hedge["lines"] as Array).is_empty():
		return false
	for name: Variant in hedge["pieces"]:
		if not name is String or str(name).is_empty():
			return false
	for line: Variant in hedge["lines"]:
		if not line is Array or (line as Array).size() < 2:
			return false
		for point: Variant in line:
			if not point is Array or (point as Array).size() != 2 or not finite_number(point[0]) or not finite_number(point[1]):
				return false
	return true

static func valid_ring_courses(value: Variant) -> bool:
	return value is Array and not (value as Array).is_empty() and (value as Array).all(valid_ring_course)

static func valid_ring_course(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var course: Dictionary = value
	for key: Variant in course:
		if not str(key) in RING_COURSE_KEYS:
			return false
	if course.has("open") and not is_same(course["open"], true):
		return false
	var closes: bool = not course.has("open")
	if not course.get("parts") is Array or (course["parts"] as Array).is_empty():
		return false
	var parts: Array = course["parts"]
	var made: Array = []
	var has_wall := false
	for part: Variant in parts:
		if not part is Dictionary:
			return false
		var entry: Dictionary = part
		for key: Variant in entry:
			if not str(key) in RING_COURSE_FIELDS:
				return false
		if not entry.get("kind") is String or not str(entry["kind"]) in RING_COURSE_KINDS:
			return false
		if str(entry["kind"]) != "open":
			has_wall = true
		if entry.has("rise") and (str(entry["kind"]) != "open" or not finite_number(entry["rise"]) or float(entry["rise"]) <= 0.0):
			return false
		if not valid_wall_fields(entry):
			return false
		if not entry.get("reason") is String or (entry["reason"] as String).strip_edges().is_empty():
			return false
		if not entry.get("points") is Array or (entry["points"] as Array).size() < 2:
			return false
		var points: Array = entry["points"]
		for point: Variant in points:
			if not point is Array or (point as Array).size() != 2 or not finite_number(point[0]) or not finite_number(point[1]):
				return false
		for index: int in range(points.size() - 1):
			var a: Array = points[index]
			var b: Array = points[index + 1]
			if ring_same_point(a, b) or not ring_axis_side(a, b):
				return false
		made.append(points)
	if not has_wall:
		return false
	for index: int in range(made.size() - 1):
		if not ring_same_point((made[index] as Array).back(), (made[index + 1] as Array).front()):
			return false
	if ring_same_point((made.back() as Array).back(), (made.front() as Array).front()) != closes:
		return false
	if closes and ring_turning(made) > -RING_EPS:
		return false
	if course.has("towers"):
		if not course["towers"] is Array:
			return false
		for tower: Variant in course["towers"]:
			if not tower is Dictionary:
				return false
			var tower_row: Dictionary = tower
			for key: Variant in tower_row:
				if not str(key) in ["at", "reason"]:
					return false
			if not tower_row.get("at") is Array or (tower_row["at"] as Array).size() != 2 or not finite_number(tower_row["at"][0]) or not finite_number(tower_row["at"][1]):
				return false
			if not tower_row.get("reason") is String or (tower_row["reason"] as String).strip_edges().is_empty():
				return false
	return true

static func ring_turning(chains: Array) -> float:
	var walk: Array = []
	for chain: Array in chains:
		walk.append_array(chain)
	var around: float = 0.0
	for index: int in range(walk.size()):
		var a: Array = walk[index]
		var b: Array = walk[(index + 1) % walk.size()]
		around += float(a[0]) * float(b[1]) - float(b[0]) * float(a[1])
	return around

static func valid_wall_fields(entry: Dictionary) -> bool:
	var kind: String = str(entry["kind"])
	if kind == "open" or (kind == "stone" and not entry.has("assembly")):
		return not entry.has("assembly") and not entry.has("beyond")
	if not entry.get("assembly") is String or (entry["assembly"] as String).is_empty():
		return false
	return not entry.has("beyond") or kind == "palisade" and SpaceIds.names_space(entry["beyond"])

static func ring_same_point(a: Array, b: Array) -> bool:
	return absf(float(a[0]) - float(b[0])) <= RING_EPS and absf(float(a[1]) - float(b[1])) <= RING_EPS

static func ring_axis_side(a: Array, b: Array) -> bool:
	return (absf(float(a[0]) - float(b[0])) <= RING_EPS) != (absf(float(a[1]) - float(b[1])) <= RING_EPS)

const HILL_COURSE_WIDTH := Vector2(1.6, 8.0)

static func valid_hill_course(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var course: Dictionary = value
	for key: Variant in course:
		if not str(key) in ["points", "width", "stairs"]:
			return false
	if not course.get("points") is Array or not course.get("stairs", []) is Array or not finite_number(course.get("width")):
		return false
	var points: Array = course["points"]
	if points.size() < 2 or float(course["width"]) < HILL_COURSE_WIDTH.x or float(course["width"]) > HILL_COURSE_WIDTH.y:
		return false
	for i: int in points.size():
		if not points[i] is Array or (points[i] as Array).size() != 2 or not finite_number(points[i][0]) or not finite_number(points[i][1]):
			return false
		if i > 0 and points[i] == points[i - 1]:
			return false
	var last: float = -1.0
	for at: Variant in course.get("stairs", []):
		if not finite_number(at) or float(at) != floorf(float(at)) or float(at) <= last or float(at) >= points.size() - 1:
			return false
		last = float(at)
	return true

static func finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

const FOUND_SPACE_FIELDS: Dictionary = {
	"rule": "text", "rule_id": "text", "rules": "texts", "kind": "text", "dark": "bool", "flags": "texts",
	"parent": "text", "name_by": "text", "way": "text", "open": "bool", "notes": "list", "depth": "number",
	"skies": "object", "scores": "object", "placed": "object", "own": "keys",
	"number": "number",
	"front": "text",
	"into": "key",
}
const FOUND_ROOM_FIELDS: Array[String] = ["position", "found"]

static func found_space_error(patch: Dictionary) -> String:
	for key: String in patch:
		var kind: String = str(FOUND_SPACE_FIELDS.get(key, SPACE_FIELDS.get(key, "")))
		if kind.is_empty():
			return "Unknown field '%s'" % key
		var valid: bool = false
		match kind:
			"texts":
				valid = patch[key] is Array and (patch[key] as Array).all(func(item: Variant) -> bool: return item is String)
			"bool":
				valid = patch[key] is bool
			"list":
				valid = patch[key] is Array
			"object":
				valid = patch[key] is Dictionary
			"number":
				valid = finite_number(patch[key])
			_:
				valid = valid_space_value(kind, patch[key])
		if not valid:
			return "Invalid value for '%s'" % key
	return ""

static func found_room_error(patch: Dictionary) -> String:
	for key: String in patch:
		if not key in FOUND_ROOM_FIELDS:
			return "Unknown field '%s'" % key
		if not patch[key] is Dictionary:
			return "Invalid value for '%s'" % key
	if patch.has("position"):
		var position: Dictionary = (patch["position"] as Dictionary).duplicate()
		if str(position.get("origin", "rule")) != "rule" or not position.get("rule", "") is String:
			return "Invalid value for 'position'"
		position.erase("origin")
		position.erase("rule")
		if not valid_position(position):
			return "Invalid value for 'position'"
	return ""
