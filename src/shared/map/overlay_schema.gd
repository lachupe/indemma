class_name OverlaySchema
extends RefCounted
const LapSpy_overlay_schema = preload("res://tools/lap_spy.gd")


const SCHEMA: int = 4
const FOUND_LAYER: String = "res://data/overlays/found.json"

static func house_designs() -> Dictionary:
	LapSpy_overlay_schema.lap("overlay_schema:9")
	return TypedRead.dict_of(JsonFile.fixed("res://data/house_kit/standing.json"))

static func plain_designs() -> Dictionary:
	LapSpy_overlay_schema.lap("overlay_schema:12")
	return TypedRead.dict_of(TypedRead.dict_of(JsonFile.fixed("res://data/model_doors.json")).get("models"))

static func is_found(candidate: Dictionary) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:15")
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
const WAY_PLACEMENT_KEYS: Array[String] = ["at", "facing", "scale", "reach", "size"]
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
	LapSpy_overlay_schema.lap("overlay_schema:185")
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
	LapSpy_overlay_schema.lap("overlay_schema:261")
	var result: Dictionary = entry
	LapSpy_overlay_schema.lap("overlay_schema:262")
	for field: String in AUTO_FIELDS:
		LapSpy_overlay_schema.lap("overlay_schema:263")
		var value: Variant = entry.get(field)
		LapSpy_overlay_schema.lap("overlay_schema:264")
		if value is String and value == AUTO:
			LapSpy_overlay_schema.lap("overlay_schema:265")
			if is_same(result, entry):
				LapSpy_overlay_schema.lap("overlay_schema:266")
				result = entry.duplicate(true)
			LapSpy_overlay_schema.lap("overlay_schema:267")
			result.erase(field)
	LapSpy_overlay_schema.lap("overlay_schema:268")
	return result
const FOOTPRINT_REACH: float = 256.0
const PORTAL_LOOKS: Array[String] = ["none", "door", "model", "unseen"]

static func space_error(patch: Dictionary) -> String:
	LapSpy_overlay_schema.lap("overlay_schema:273")
	if patch.has("members") and not SpaceIds.is_rejected(patch):
		LapSpy_overlay_schema.lap("overlay_schema:274")
		return "'members' only lists the rooms a rejection (\"state\": \"rejected\") turns down; a hand's space lists its rooms as 'rooms'"
	LapSpy_overlay_schema.lap("overlay_schema:275")
	for key: String in patch:
		LapSpy_overlay_schema.lap("overlay_schema:276")
		if not SPACE_FIELDS.has(key):
			LapSpy_overlay_schema.lap("overlay_schema:277")
			return "Unknown field '%s'" % key
		LapSpy_overlay_schema.lap("overlay_schema:278")
		if not valid_space_value(str(SPACE_FIELDS[key]), patch[key]):
			LapSpy_overlay_schema.lap("overlay_schema:279")
			if key == "model":
				LapSpy_overlay_schema.lap("overlay_schema:280")
				return "Invalid value for 'model': %s is not the res:// path of an existing .glb or shell plan" % str(patch[key])
			LapSpy_overlay_schema.lap("overlay_schema:281")
			return "Invalid value for '%s'" % key
	LapSpy_overlay_schema.lap("overlay_schema:282")
	return ""

static func valid_way(key: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:285")
	if not key is String:
		LapSpy_overlay_schema.lap("overlay_schema:286")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:287")
	var way: PackedStringArray = SpaceIds.way_of(str(key))
	LapSpy_overlay_schema.lap("overlay_schema:288")
	return valid_room_key(way[0]) and (way[1] in BOUNDARY_SIDES or way[1] in MapLayout.VERTICAL)

static func valid_portals(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:291")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:292")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:293")
	for key: Variant in value:
		LapSpy_overlay_schema.lap("overlay_schema:294")
		if not (key is String and key == SpaceSchema.MAIN_WAY) and not valid_way(key):
			LapSpy_overlay_schema.lap("overlay_schema:295")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:296")
		if not value[key] is Dictionary:
			LapSpy_overlay_schema.lap("overlay_schema:297")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:298")
		var said: Dictionary = value[key]
		LapSpy_overlay_schema.lap("overlay_schema:299")
		var across: bool = str(key) == SpaceSchema.MAIN_WAY or SpaceIds.way_of(str(key))[1] in BOUNDARY_SIDES
		LapSpy_overlay_schema.lap("overlay_schema:300")
		for field: Variant in said:
			LapSpy_overlay_schema.lap("overlay_schema:301")
			var given: Variant = said[field]
			LapSpy_overlay_schema.lap("overlay_schema:302")
			match str(field):
				"at":
					LapSpy_overlay_schema.lap("overlay_schema:304")
					if not given is Array or (given as Array).size() != 2 or not finite_number(given[0]) or not finite_number(given[1]):
						LapSpy_overlay_schema.lap("overlay_schema:305")
						return false
				"size":
					LapSpy_overlay_schema.lap("overlay_schema:307")
					if not given is Array or (given as Array).size() != 2:
						LapSpy_overlay_schema.lap("overlay_schema:308")
						return false
					LapSpy_overlay_schema.lap("overlay_schema:309")
					for axis: Variant in given:
						LapSpy_overlay_schema.lap("overlay_schema:310")
						if not finite_number(axis) or float(axis) <= 0.0 or float(axis) * SpaceSchema.UNITS > FOOTPRINT_REACH:
							LapSpy_overlay_schema.lap("overlay_schema:311")
							return false
				"offset":
					LapSpy_overlay_schema.lap("overlay_schema:313")
					if not given is Array or (given as Array).size() != 2:
						LapSpy_overlay_schema.lap("overlay_schema:314")
						return false
					LapSpy_overlay_schema.lap("overlay_schema:315")
					for axis: Variant in given:
						LapSpy_overlay_schema.lap("overlay_schema:316")
						if not finite_number(axis) or absf(float(axis)) > FOOTPRINT_REACH:
							LapSpy_overlay_schema.lap("overlay_schema:317")
							return false
				"facing":
					LapSpy_overlay_schema.lap("overlay_schema:319")
					if not finite_number(given):
						LapSpy_overlay_schema.lap("overlay_schema:320")
						return false
				"own":
					LapSpy_overlay_schema.lap("overlay_schema:322")
					if not given is bool:
						LapSpy_overlay_schema.lap("overlay_schema:323")
						return false
				"claim":
					LapSpy_overlay_schema.lap("overlay_schema:325")
					if not (given is bool and given and said.has("size")):
						LapSpy_overlay_schema.lap("overlay_schema:326")
						return false
				"over_line":
					LapSpy_overlay_schema.lap("overlay_schema:328")
					if not across or not finite_number(given) or float(given) <= 0.0 or float(given) > FOOTPRINT_REACH or not said.has("size"):
						LapSpy_overlay_schema.lap("overlay_schema:329")
						return false
				"look":
					LapSpy_overlay_schema.lap("overlay_schema:331")
					if not given in PORTAL_LOOKS or (str(given) == SpaceSchema.LOOK_UNSEEN and not across):
						LapSpy_overlay_schema.lap("overlay_schema:332")
						return false
				"stands":
					LapSpy_overlay_schema.lap("overlay_schema:334")
					if not (given is String and given == "room"):
						LapSpy_overlay_schema.lap("overlay_schema:335")
						return false
				"icon":
					LapSpy_overlay_schema.lap("overlay_schema:337")
					if not given in MapLayout.ICONS or not across:
						LapSpy_overlay_schema.lap("overlay_schema:338")
						return false
				"model":
					LapSpy_overlay_schema.lap("overlay_schema:340")
					if not valid_model(given) or not across:
						LapSpy_overlay_schema.lap("overlay_schema:341")
						return false
				"evidence":
					LapSpy_overlay_schema.lap("overlay_schema:343")
					if not given is String:
						LapSpy_overlay_schema.lap("overlay_schema:344")
						return false
				"sized":
					LapSpy_overlay_schema.lap("overlay_schema:346")
					if not across or not finite_number(given) or float(given) < 2.0 or float(given) > 32.0:
						LapSpy_overlay_schema.lap("overlay_schema:347")
						return false
				"sized_front":
					LapSpy_overlay_schema.lap("overlay_schema:349")
					if not finite_number(given) or float(given) < 0.0 or float(given) > 1.0 or not said.has("sized"):
						LapSpy_overlay_schema.lap("overlay_schema:350")
						return false
				"sink":
					LapSpy_overlay_schema.lap("overlay_schema:352")
					if not finite_number(given) or float(given) < 0.0 or float(given) > 4.0 or not said.has("sized"):
						LapSpy_overlay_schema.lap("overlay_schema:353")
						return false
				_:
					LapSpy_overlay_schema.lap("overlay_schema:355")
					return false
	LapSpy_overlay_schema.lap("overlay_schema:356")
	return true

static func entrance_display(entrance: Dictionary) -> String:
	LapSpy_overlay_schema.lap("overlay_schema:359")
	if entrance.has("display"):
		LapSpy_overlay_schema.lap("overlay_schema:360")
		return str(entrance["display"])
	LapSpy_overlay_schema.lap("overlay_schema:361")
	if entrance.has("icon") or entrance.has("model"):
		LapSpy_overlay_schema.lap("overlay_schema:362")
		return "portal"
	LapSpy_overlay_schema.lap("overlay_schema:363")
	return "rule" if entrance.has("at") or entrance.has("facing") else "plain"

const ENTRANCE_DISPLAYS: Array[String] = ["portal", "plain", "rule"]

static func valid_model(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:368")
	if not value is String:
		LapSpy_overlay_schema.lap("overlay_schema:369")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:370")
	var path: String = value
	LapSpy_overlay_schema.lap("overlay_schema:371")
	if path == MODEL_BUILT:
		LapSpy_overlay_schema.lap("overlay_schema:372")
		return true
	LapSpy_overlay_schema.lap("overlay_schema:373")
	if path.begins_with(SHELL_PLANS) and path.ends_with(".json"):
		LapSpy_overlay_schema.lap("overlay_schema:374")
		return FileAccess.file_exists(path)
	LapSpy_overlay_schema.lap("overlay_schema:375")
	return path.begins_with(MODEL_PREFIX) and path.to_lower().ends_with(MODEL_SUFFIX) and ResourceLoader.exists(path)

static func valid_room_groups(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:378")
	if not value is Array or (value as Array).is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:379")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:380")
	for group: Variant in value:
		LapSpy_overlay_schema.lap("overlay_schema:381")
		if not group is Array or (group as Array).size() < 2:
			LapSpy_overlay_schema.lap("overlay_schema:382")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:383")
		var named: Dictionary = {}
		LapSpy_overlay_schema.lap("overlay_schema:384")
		for key: Variant in group:
			LapSpy_overlay_schema.lap("overlay_schema:385")
			if not valid_room_key(key):
				LapSpy_overlay_schema.lap("overlay_schema:386")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:387")
			named[str(key)] = true
		LapSpy_overlay_schema.lap("overlay_schema:388")
		if named.size() != (group as Array).size():
			LapSpy_overlay_schema.lap("overlay_schema:389")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:390")
	return true

static func valid_space_value(kind: String, value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:393")
	if kind in ["display", "icon", "space_scale"] and value is String and value == AUTO:
		LapSpy_overlay_schema.lap("overlay_schema:394")
		return true
	LapSpy_overlay_schema.lap("overlay_schema:395")
	match kind:
		"name":
			LapSpy_overlay_schema.lap("overlay_schema:397")
			return value is String and not (value as String).strip_edges().is_empty()
		"text":
			LapSpy_overlay_schema.lap("overlay_schema:399")
			return value is String
		"key":
			LapSpy_overlay_schema.lap("overlay_schema:401")
			return valid_room_key(value)
		"keys":
			LapSpy_overlay_schema.lap("overlay_schema:403")
			if not value is Array:
				LapSpy_overlay_schema.lap("overlay_schema:404")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:405")
			for key: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:406")
				if not valid_room_key(key):
					LapSpy_overlay_schema.lap("overlay_schema:407")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:408")
			return true
		"rule":
			LapSpy_overlay_schema.lap("overlay_schema:410")
			return value in MapLayout.RULES
		"display":
			LapSpy_overlay_schema.lap("overlay_schema:412")
			return value in SpaceSchema.DISPLAYS.values()
		"icon":
			LapSpy_overlay_schema.lap("overlay_schema:414")
			return value in MapLayout.ICONS
		"space_origin":
			LapSpy_overlay_schema.lap("overlay_schema:416")
			return value in SPACE_ORIGINS
		"terrain":
			LapSpy_overlay_schema.lap("overlay_schema:418")
			return value in TERRAINS
		"state":
			LapSpy_overlay_schema.lap("overlay_schema:420")
			return value in SPACE_STATES
		"space_kind":
			LapSpy_overlay_schema.lap("overlay_schema:422")
			return value in SPACE_KINDS
		"family":
			LapSpy_overlay_schema.lap("overlay_schema:424")
			return value is String and (value as String).is_valid_ascii_identifier() and value == (value as String).to_lower()
		"aliases":
			LapSpy_overlay_schema.lap("overlay_schema:426")
			if not value is Array:
				LapSpy_overlay_schema.lap("overlay_schema:427")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:428")
			for alias: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:429")
				if not alias is String or (alias as String).strip_edges().is_empty():
					LapSpy_overlay_schema.lap("overlay_schema:430")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:431")
			return true
		"floor":
			LapSpy_overlay_schema.lap("overlay_schema:433")
			return value in FLOORS
		"heights":
			LapSpy_overlay_schema.lap("overlay_schema:435")
			return value in HEIGHTS
		"below":
			LapSpy_overlay_schema.lap("overlay_schema:437")
			return value is String and value in BELOW
		"layout":
			LapSpy_overlay_schema.lap("overlay_schema:439")
			return value in LAYOUTS
		"space_ids":
			LapSpy_overlay_schema.lap("overlay_schema:441")
			if not value is Array:
				LapSpy_overlay_schema.lap("overlay_schema:442")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:443")
			for id: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:444")
				if not id is String or (id as String).strip_edges().is_empty():
					LapSpy_overlay_schema.lap("overlay_schema:445")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:446")
			return true
		"frame":
			LapSpy_overlay_schema.lap("overlay_schema:448")
			return SpaceIds.valid_frame(value)
		"space_parent":
			LapSpy_overlay_schema.lap("overlay_schema:450")
			return value is String
		"space_scale":
			LapSpy_overlay_schema.lap("overlay_schema:452")
			return finite_number(value) and float(value) > 0.0 and float(value) <= 1.0
		"space_number":
			LapSpy_overlay_schema.lap("overlay_schema:454")
			return finite_number(value) and float(value) >= 0.0 and float(value) == floorf(float(value))
		"space_land":
			LapSpy_overlay_schema.lap("overlay_schema:456")
			return value is String and value in ["rooms", "seat"]
		"space_footing":
			LapSpy_overlay_schema.lap("overlay_schema:458")
			return value is String and value in FOOTINGS
		"town_gate":
			LapSpy_overlay_schema.lap("overlay_schema:460")
			return value is String and value in TOWN_GATES
		"space_flag":
			LapSpy_overlay_schema.lap("overlay_schema:462")
			return value is bool
		"one_roof":
			LapSpy_overlay_schema.lap("overlay_schema:464")
			return value is bool or valid_room_groups(value)
		"space_walls":
			LapSpy_overlay_schema.lap("overlay_schema:466")
			return value in SPACE_WALLS
		"model_rim":
			LapSpy_overlay_schema.lap("overlay_schema:468")
			return finite_number(value) and float(value) >= 0.0 and float(value) <= 1.0
		"model":
			LapSpy_overlay_schema.lap("overlay_schema:470")
			return valid_model(value)
		"model_height":
			LapSpy_overlay_schema.lap("overlay_schema:472")
			return finite_number(value) and float(value) > 0.0
		"model_scale":
			LapSpy_overlay_schema.lap("overlay_schema:474")
			return finite_number(value) and float(value) > 0.0 and float(value) <= 3.0
		"model_shift":
			LapSpy_overlay_schema.lap("overlay_schema:476")
			return value is Array and (value as Array).size() == 2 and finite_number(value[0]) and finite_number(value[1])
		"earthworks":
			LapSpy_overlay_schema.lap("overlay_schema:478")
			return valid_earthworks(value)
		"hillside":
			LapSpy_overlay_schema.lap("overlay_schema:480")
			return valid_hillside(value)
		"ring_course":
			LapSpy_overlay_schema.lap("overlay_schema:482")
			return valid_ring_courses(value)
		"wood_round":
			LapSpy_overlay_schema.lap("overlay_schema:484")
			return valid_wood_round(value)
		"way":
			LapSpy_overlay_schema.lap("overlay_schema:486")
			return valid_way(value)
		"portals":
			LapSpy_overlay_schema.lap("overlay_schema:488")
			return valid_portals(value)
	LapSpy_overlay_schema.lap("overlay_schema:489")
	return false

static func valid_room_key(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:492")
	if not value is String:
		LapSpy_overlay_schema.lap("overlay_schema:493")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:494")
	var key: String = value
	LapSpy_overlay_schema.lap("overlay_schema:495")
	if key.begins_with(MapCatalogue.LINEAGE_PREFIX):
		LapSpy_overlay_schema.lap("overlay_schema:496")
		key = key.trim_prefix(MapCatalogue.LINEAGE_PREFIX)
	elif key.begins_with(OverlayKeys.SERVER_PREFIX):
		LapSpy_overlay_schema.lap("overlay_schema:498")
		key = key.trim_prefix(OverlayKeys.SERVER_PREFIX)
	LapSpy_overlay_schema.lap("overlay_schema:499")
	return key.is_valid_int() and int(key) >= 0 and str(int(key)) == key

static func patch_error(patch: Dictionary) -> String:
	LapSpy_overlay_schema.lap("overlay_schema:502")
	for key: String in patch:
		LapSpy_overlay_schema.lap("overlay_schema:503")
		if not FIELDS.has(key):
			LapSpy_overlay_schema.lap("overlay_schema:504")
			return "Unknown field '%s'" % key
		LapSpy_overlay_schema.lap("overlay_schema:505")
		if not valid_value(str(FIELDS[key]), patch[key]):
			LapSpy_overlay_schema.lap("overlay_schema:506")
			return "Invalid value for '%s'%s" % [key, (": " + hand_error(patch[key])) if str(FIELDS[key]) == "hand_props" else ""]
	LapSpy_overlay_schema.lap("overlay_schema:507")
	return ""

static func per_side(value: Variant, ok: Callable) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:510")
	return value is Dictionary and (value as Dictionary).keys().all(func(side: Variant) -> bool: return side is String \
			and side in BOUNDARY_SIDES and ok.call(value[side]))

static func valid_way_stand(said: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:514")
	if not said is Dictionary or not (said as Dictionary).get("stands") is String:
		LapSpy_overlay_schema.lap("overlay_schema:515")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:516")
	var row: Dictionary = said
	LapSpy_overlay_schema.lap("overlay_schema:517")
	if str(row["stands"]).is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:518")
		return row.size() == 1
	LapSpy_overlay_schema.lap("overlay_schema:519")
	return row.size() == 3 and row.get("quote") is String and not str(row["quote"]).is_empty() and row.get("opening") is bool

static func valid_value(kind: String, value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:522")
	match kind:
		"way_stands":
			LapSpy_overlay_schema.lap("overlay_schema:524")
			return value is Dictionary and (value as Dictionary).keys().all(func(side: Variant) -> bool: return side in BOUNDARY_SIDES and valid_way_stand(value[side]))
		"color":
			LapSpy_overlay_schema.lap("overlay_schema:526")
			return value is String and Color.html_is_valid(value)
		"environment":
			LapSpy_overlay_schema.lap("overlay_schema:528")
			return value in ENVIRONMENTS
		"sky":
			LapSpy_overlay_schema.lap("overlay_schema:530")
			return value in SKY_NAMES
		"looks_out":
			LapSpy_overlay_schema.lap("overlay_schema:532")
			if not value is Dictionary or not str((value as Dictionary).get("side", "")) in ["north", "east", "south", "west", "all"]:
				LapSpy_overlay_schema.lap("overlay_schema:533")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:534")
			for part: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:535")
				if not part in ["side", "note", "sees"]:
					LapSpy_overlay_schema.lap("overlay_schema:536")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:537")
			if (value as Dictionary).has("sees"):
				LapSpy_overlay_schema.lap("overlay_schema:538")
				if not value["sees"] is Array or (value["sees"] as Array).is_empty():
					LapSpy_overlay_schema.lap("overlay_schema:539")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:540")
				for each: Variant in value["sees"]:
					LapSpy_overlay_schema.lap("overlay_schema:541")
					if not each is String or (each as String).is_empty():
						LapSpy_overlay_schema.lap("overlay_schema:542")
						return false
			LapSpy_overlay_schema.lap("overlay_schema:543")
			return not (value as Dictionary).has("note") or value["note"] is String
		"masonry":
			LapSpy_overlay_schema.lap("overlay_schema:545")
			return value in MASONRY
		"boundary_kind":
			LapSpy_overlay_schema.lap("overlay_schema:547")
			return value is String and value in BOUNDARY_KINDS
		"town_edge":
			LapSpy_overlay_schema.lap("overlay_schema:549")
			return value is String and value in TOWN_EDGE_KINDS
		"elven_roof":
			LapSpy_overlay_schema.lap("overlay_schema:551")
			return value is String and value in ELVEN_ROOFS
		"roof_state":
			LapSpy_overlay_schema.lap("overlay_schema:553")
			return value is String and value in ROOF_STATES
		"roof_side":
			LapSpy_overlay_schema.lap("overlay_schema:555")
			return value is String and value in ROOF_SIDES
		"culture":
			LapSpy_overlay_schema.lap("overlay_schema:557")
			return value is String and value in MATERIAL_CULTURES
		"road_style":
			LapSpy_overlay_schema.lap("overlay_schema:559")
			return value in ROAD_STYLES
		"streets":
			LapSpy_overlay_schema.lap("overlay_schema:561")
			return value is String and value in STREET_FLOORS
		"name":
			LapSpy_overlay_schema.lap("overlay_schema:563")
			return value is String and not (value as String).strip_edges().is_empty()
		"text":
			LapSpy_overlay_schema.lap("overlay_schema:565")
			return value is String
		"rise":
			LapSpy_overlay_schema.lap("overlay_schema:567")
			return (value is float or value is int) and float(value) >= 0.0 and float(value) <= 20.0
		"scale":
			LapSpy_overlay_schema.lap("overlay_schema:569")
			if not (value is float or value is int):
				LapSpy_overlay_schema.lap("overlay_schema:570")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:571")
			var number: float = float(value)
			LapSpy_overlay_schema.lap("overlay_schema:572")
			return is_finite(number) and number >= 0.0 and number <= 4.0
		"variant":
			LapSpy_overlay_schema.lap("overlay_schema:574")
			return (value is int or value is float) and int(value) >= 0 and int(value) < 64
		"span":
			LapSpy_overlay_schema.lap("overlay_schema:576")
			if not value is Array or (value as Array).size() != 2:
				LapSpy_overlay_schema.lap("overlay_schema:577")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:578")
			for number: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:579")
				if not (number is float or number is int) or float(number) < 0.5 or float(number) > 40.0:
					LapSpy_overlay_schema.lap("overlay_schema:580")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:581")
			return float(value[0]) <= float(value[1])
		"names":
			LapSpy_overlay_schema.lap("overlay_schema:583")
			if not value is Array:
				LapSpy_overlay_schema.lap("overlay_schema:584")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:585")
			for entry: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:586")
				if not entry is String:
					LapSpy_overlay_schema.lap("overlay_schema:587")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:588")
			return true
		"flag": return value is bool
		"house_words":
			LapSpy_overlay_schema.lap("overlay_schema:591")
			return valid_house_words(value)
		"filler":
			LapSpy_overlay_schema.lap("overlay_schema:593")
			return valid_filler(value)
		"land":
			LapSpy_overlay_schema.lap("overlay_schema:595")
			return valid_land(value)
		"props":
			LapSpy_overlay_schema.lap("overlay_schema:597")
			if not value is Array:
				LapSpy_overlay_schema.lap("overlay_schema:598")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:599")
			for entry: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:600")
				if not valid_prop(entry):
					LapSpy_overlay_schema.lap("overlay_schema:601")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:602")
			return true
		"hand_props":
			LapSpy_overlay_schema.lap("overlay_schema:604")
			return hand_error(value).is_empty()
		"baked_props":
			LapSpy_overlay_schema.lap("overlay_schema:606")
			if not value is Array:
				LapSpy_overlay_schema.lap("overlay_schema:607")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:608")
			for entry: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:609")
				if not valid_baked(entry):
					LapSpy_overlay_schema.lap("overlay_schema:610")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:611")
			return true
		"removals":
			LapSpy_overlay_schema.lap("overlay_schema:613")
			if not value is Array:
				LapSpy_overlay_schema.lap("overlay_schema:614")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:615")
			for item: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:616")
				if not item is String or not valid_item_id(item) or not str(item).get_slice(":", 0) in ["baked", "reading", "seed"]:
					LapSpy_overlay_schema.lap("overlay_schema:617")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:618")
			return true
		"fingerprints":
			LapSpy_overlay_schema.lap("overlay_schema:620")
			if not value is Dictionary:
				LapSpy_overlay_schema.lap("overlay_schema:621")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:622")
			for item: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:623")
				if not item is String or not valid_item_id(item) or not str(item).get_slice(":", 0) in ["baked", "reading", "seed"]:
					LapSpy_overlay_schema.lap("overlay_schema:624")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:625")
				if not value[item] is String or (value[item] as String).is_empty():
					LapSpy_overlay_schema.lap("overlay_schema:626")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:627")
			return true
		"places":
			LapSpy_overlay_schema.lap("overlay_schema:629")
			if not value is Dictionary:
				LapSpy_overlay_schema.lap("overlay_schema:630")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:631")
			for item: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:632")
				if not item is String or not valid_item_id(item) or str(item).get_slice(":", 0) in ["list", "hand"]:
					LapSpy_overlay_schema.lap("overlay_schema:633")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:634")
				var way: bool = item in ["exit:up", "exit:down"]
				LapSpy_overlay_schema.lap("overlay_schema:635")
				if not value[item] is Dictionary or not valid_placement(value[item], WAY_PLACEMENT_KEYS if way else PLACEMENT_KEYS):
					LapSpy_overlay_schema.lap("overlay_schema:636")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:637")
				if way and (value[item] as Dictionary).has("size"):
					LapSpy_overlay_schema.lap("overlay_schema:638")
					var dimensions: Variant = value[item]["size"]
					LapSpy_overlay_schema.lap("overlay_schema:639")
					if not dimensions is Array or (dimensions as Array).size() != 2:
						LapSpy_overlay_schema.lap("overlay_schema:640")
						return false
					LapSpy_overlay_schema.lap("overlay_schema:641")
					for axis: Variant in dimensions:
						LapSpy_overlay_schema.lap("overlay_schema:642")
						if not finite_number(axis) or float(axis) < 1.0 or float(axis) > 2.0 * ROOM_HALF:
							LapSpy_overlay_schema.lap("overlay_schema:643")
							return false
				LapSpy_overlay_schema.lap("overlay_schema:644")
				if way and (value[item] as Dictionary).has("reach") and not (finite_number(value[item]["reach"])
						and float(value[item]["reach"]) > 0.0 and float(value[item]["reach"]) <= 2.0 * Grid.LEVEL_HEIGHT):
					LapSpy_overlay_schema.lap("overlay_schema:646")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:647")
			return true
		"boundaries":
			LapSpy_overlay_schema.lap("overlay_schema:649")
			return per_side(value, func(word: Variant) -> bool: return word is String and word in BOUNDARY_KINDS)
		"trodden": return per_side(value, func(style: Variant) -> bool: return style is String and style in ROAD_STYLES)
		"door_looks":
			LapSpy_overlay_schema.lap("overlay_schema:652")
			return per_side(value, func(word: Variant) -> bool: return word is String and word in DOOR_LOOKS)
		"door_sizes":
			LapSpy_overlay_schema.lap("overlay_schema:654")
			return per_side(value, func(scale: Variant) -> bool: return finite_number(scale) \
					and float(scale) >= DOOR_SIZE_RANGE.x and float(scale) <= DOOR_SIZE_RANGE.y)
		"door_leaves", "one_sided_doors", "doorway_kits", "wall_kits_by_side":
			LapSpy_overlay_schema.lap("overlay_schema:657")
			return per_side(value, func(word: Variant) -> bool: return word is String and not (word as String).strip_edges().is_empty())
		"side_kinds":
			LapSpy_overlay_schema.lap("overlay_schema:659")
			if not value is Dictionary:
				LapSpy_overlay_schema.lap("overlay_schema:660")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:661")
			for side: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:662")
				var entry: Variant = value[side]
				LapSpy_overlay_schema.lap("overlay_schema:663")
				if not side is String or not side in BOUNDARY_SIDES or not entry is Dictionary or not entry.get("kind") is String or not entry.get("kind") in SIDE_KINDS:
					LapSpy_overlay_schema.lap("overlay_schema:664")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:665")
				for part: Variant in entry:
					LapSpy_overlay_schema.lap("overlay_schema:666")
					if not part in ["kind", "height", "evidence", "along", "gate", "cliff", "seen", "make", "end_gaps"]:
						LapSpy_overlay_schema.lap("overlay_schema:667")
						return false
				LapSpy_overlay_schema.lap("overlay_schema:668")
				if entry.has("height") and not finite_number(entry["height"]) and not (entry["height"] is String and entry["height"] in SIDE_HEIGHTS):
					LapSpy_overlay_schema.lap("overlay_schema:669")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:670")
				if entry.has("along") and not (entry["along"] is String and entry["along"] in SIDE_ALONG):
					LapSpy_overlay_schema.lap("overlay_schema:671")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:672")
				if entry.has("gate") and not (entry["gate"] is bool and entry.get("kind") in ["fence", "hedge"]):
					LapSpy_overlay_schema.lap("overlay_schema:673")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:674")
				if entry.has("seen") and not (entry["seen"] is bool and bool(entry.get("gate", false))):
					LapSpy_overlay_schema.lap("overlay_schema:675")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:676")
				if entry.has("cliff") and not (entry["cliff"] is bool and entry.get("kind") == "sea_edge"):
					LapSpy_overlay_schema.lap("overlay_schema:677")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:678")
				if entry.has("make") != (entry.get("kind") == "railing") or (entry.has("make") and not (entry["make"] is String and entry["make"] in RAIL_MAKES)):
					LapSpy_overlay_schema.lap("overlay_schema:679")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:680")
				if entry.has("end_gaps"):
					LapSpy_overlay_schema.lap("overlay_schema:681")
					var gaps: Variant = entry["end_gaps"]
					LapSpy_overlay_schema.lap("overlay_schema:682")
					if entry.get("kind") != "railing" or not gaps is Dictionary or (gaps as Dictionary).is_empty():
						LapSpy_overlay_schema.lap("overlay_schema:683")
						return false
					LapSpy_overlay_schema.lap("overlay_schema:684")
					for rail_end: Variant in gaps:
						LapSpy_overlay_schema.lap("overlay_schema:685")
						if not rail_end is String or not rail_end in BOUNDARY_SIDES or ((side in ["north", "south"]) == (rail_end in ["north", "south"])):
							LapSpy_overlay_schema.lap("overlay_schema:686")
							return false
						LapSpy_overlay_schema.lap("overlay_schema:687")
						var width: Variant = gaps[rail_end]
						LapSpy_overlay_schema.lap("overlay_schema:688")
						if not finite_number(width) or TypedRead.num_of(width) <= 0.0:
							LapSpy_overlay_schema.lap("overlay_schema:689")
							return false
				LapSpy_overlay_schema.lap("overlay_schema:690")
				if not entry.get("evidence", "") is String:
					LapSpy_overlay_schema.lap("overlay_schema:691")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:692")
			return true
		"ways": return WayShape.valid_ways(value)
		"house_model":
			LapSpy_overlay_schema.lap("overlay_schema:695")
			if not value is String or not str(value).begins_with("res://"):
				LapSpy_overlay_schema.lap("overlay_schema:696")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:697")
			var path := str(value)
			LapSpy_overlay_schema.lap("overlay_schema:698")
			if path.begins_with("res://src/runtime/houses/") and path.ends_with(".tscn"):
				LapSpy_overlay_schema.lap("overlay_schema:699")
				return house_designs().has(path) and ResourceLoader.exists(path, "PackedScene")
			LapSpy_overlay_schema.lap("overlay_schema:700")
			if path.begins_with("res://data/house_kit/plain/") or path.begins_with("res://data/house_kit/hobbit/"):
				LapSpy_overlay_schema.lap("overlay_schema:701")
				return path.ends_with(".json") and plain_designs().has(path) and FileAccess.file_exists(path)
			LapSpy_overlay_schema.lap("overlay_schema:702")
			return path.ends_with(".glb") and ResourceLoader.exists(path)
		"house_in_place":
			LapSpy_overlay_schema.lap("overlay_schema:704")
			return value is Dictionary and str((value as Dictionary).get("icon", "")) in IN_PLACE_ICONS \
				and not str((value as Dictionary).get("with", "")).is_empty() and (value as Dictionary).size() == 2
		"built_floor":
			LapSpy_overlay_schema.lap("overlay_schema:707")
			if value == null or value is bool:
				LapSpy_overlay_schema.lap("overlay_schema:708")
				return true
			LapSpy_overlay_schema.lap("overlay_schema:709")
			if not value is Dictionary:
				LapSpy_overlay_schema.lap("overlay_schema:710")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:711")
			for key: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:712")
				if not str(key) in ["origin", "evidence"] or not value[key] is String:
					LapSpy_overlay_schema.lap("overlay_schema:713")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:714")
			return true
		"way_models":
			LapSpy_overlay_schema.lap("overlay_schema:716")
			if not value is Dictionary:
				LapSpy_overlay_schema.lap("overlay_schema:717")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:718")
			for direction: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:719")
				if not direction in ["up", "down"] or not value[direction] is String or str(value[direction]).is_empty():
					LapSpy_overlay_schema.lap("overlay_schema:720")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:721")
			return true
		"path_course":
			LapSpy_overlay_schema.lap("overlay_schema:723")
			if not value is Dictionary or (value as Dictionary).is_empty():
				LapSpy_overlay_schema.lap("overlay_schema:724")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:725")
			for side: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:726")
				if str(side) == "up":
					LapSpy_overlay_schema.lap("overlay_schema:727")
					if not valid_hill_course(value[side]):
						LapSpy_overlay_schema.lap("overlay_schema:728")
						return false
					LapSpy_overlay_schema.lap("overlay_schema:729")
					continue
				LapSpy_overlay_schema.lap("overlay_schema:730")
				if not side in BOUNDARY_SIDES:
					LapSpy_overlay_schema.lap("overlay_schema:731")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:732")
				if value[side] is Array:
					LapSpy_overlay_schema.lap("overlay_schema:733")
					if (value[side] as Array).is_empty():
						LapSpy_overlay_schema.lap("overlay_schema:734")
						return false
					LapSpy_overlay_schema.lap("overlay_schema:735")
					for cell: Variant in value[side]:
						LapSpy_overlay_schema.lap("overlay_schema:736")
						if not cell is Array or (cell as Array).size() != 2:
							LapSpy_overlay_schema.lap("overlay_schema:737")
							return false
				elif not value[side] is String or not value[side] in PATH_COURSES:
					LapSpy_overlay_schema.lap("overlay_schema:739")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:740")
			return true
		"instance_grade":
			LapSpy_overlay_schema.lap("overlay_schema:742")
			return finite_number(value) and absf(float(value)) <= Grid.LEVEL_HEIGHT
		"elevation":
			LapSpy_overlay_schema.lap("overlay_schema:744")
			return value == null or (finite_number(value) and absf(float(value)) <= 9.2)
		"climb":
			LapSpy_overlay_schema.lap("overlay_schema:746")
			return value == null or valid_climb(value)
		"position":
			LapSpy_overlay_schema.lap("overlay_schema:748")
			return valid_position(value)
		"local":
			LapSpy_overlay_schema.lap("overlay_schema:750")
			return valid_local(value)
		"size":
			LapSpy_overlay_schema.lap("overlay_schema:752")
			return valid_size(value)
		"room_scale":
			LapSpy_overlay_schema.lap("overlay_schema:754")
			return finite_number(value) and float(value) > 0.0 and float(value) <= 1.0
		"relief_scale":
			LapSpy_overlay_schema.lap("overlay_schema:756")
			return finite_number(value) and float(value) >= 0.7 and float(value) <= 1.0
		"waterfront":
			LapSpy_overlay_schema.lap("overlay_schema:758")
			if not value is Dictionary or not value.get("kind") in ["pier", "jetty", "dock", "landing", "quay", "vessel"] \
					or not value.get("deck", "planks") in ["planks", "logs", "stone"] or not value.get("ruined", false) is bool \
					or not value.get("hull", "ship") in ["ship", "ferry"]:
				LapSpy_overlay_schema.lap("overlay_schema:761")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:762")
			for side: Variant in value.get("water_sides", []):
				LapSpy_overlay_schema.lap("overlay_schema:763")
				if not side in BOUNDARY_SIDES:
					LapSpy_overlay_schema.lap("overlay_schema:764")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:765")
			for part: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:766")
				if not part in ["kind", "deck", "water_sides", "ruined", "evidence", "hull"]:
					LapSpy_overlay_schema.lap("overlay_schema:767")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:768")
			return value.get("evidence", "") is String
		"stands_on":
			LapSpy_overlay_schema.lap("overlay_schema:770")
			if not value is Dictionary or not value.get("on") in ["building", "tree", "ship"]:
				LapSpy_overlay_schema.lap("overlay_schema:771")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:772")
			for part: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:773")
				if not part in ["on", "evidence"]:
					LapSpy_overlay_schema.lap("overlay_schema:774")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:775")
			return value.get("evidence", "") is String
		"reading_kind":
			LapSpy_overlay_schema.lap("overlay_schema:777")
			if not value is Dictionary or not value.get("kind") is String or (value["kind"] as String).is_empty():
				LapSpy_overlay_schema.lap("overlay_schema:778")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:779")
			for part: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:780")
				if not part in ["kind", "amount", "family", "origin", "evidence"] or not value[part] is String:
					LapSpy_overlay_schema.lap("overlay_schema:781")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:782")
			return true
		"mist":
			LapSpy_overlay_schema.lap("overlay_schema:784")
			if not value is Dictionary or not finite_number(value.get("density")) \
					or float(value["density"]) < 0.0 or float(value["density"]) > 0.5:
				LapSpy_overlay_schema.lap("overlay_schema:786")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:787")
			var sides: Variant = value.get("sides", "all")
			LapSpy_overlay_schema.lap("overlay_schema:788")
			if sides is String:
				LapSpy_overlay_schema.lap("overlay_schema:789")
				if not sides in ["all", "water"]:
					LapSpy_overlay_schema.lap("overlay_schema:790")
					return false
			elif sides is Array:
				LapSpy_overlay_schema.lap("overlay_schema:792")
				for side: Variant in sides:
					LapSpy_overlay_schema.lap("overlay_schema:793")
					if not side in BOUNDARY_SIDES:
						LapSpy_overlay_schema.lap("overlay_schema:794")
						return false
			else:
				LapSpy_overlay_schema.lap("overlay_schema:796")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:797")
			for part: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:798")
				if not part in ["density", "sides", "origin", "evidence"] or (part in ["origin", "evidence"] and not value[part] is String):
					LapSpy_overlay_schema.lap("overlay_schema:799")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:800")
			return true
		"materials":
			LapSpy_overlay_schema.lap("overlay_schema:802")
			return valid_materials(value)
		"waterfall":
			LapSpy_overlay_schema.lap("overlay_schema:804")
			if not value is Dictionary or not value.get("side", "") in ["", "west", "north", "east", "south"] \
					or not value.get("partner", "across") in ["across", "down", "up", "wall"] \
					or not value.get("role", "") in ["", "top", "foot"]:
				LapSpy_overlay_schema.lap("overlay_schema:807")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:808")
			if value.get("partner", "across") != "across" and str(value.get("side", "")).is_empty():
				LapSpy_overlay_schema.lap("overlay_schema:809")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:810")
			if value.has("corner"):
				LapSpy_overlay_schema.lap("overlay_schema:811")
				var side: int = BOUNDARY_SIDES.find(str(value.get("side", "")))
				LapSpy_overlay_schema.lap("overlay_schema:812")
				var corner: int = BOUNDARY_SIDES.find(str(value["corner"]))
				LapSpy_overlay_schema.lap("overlay_schema:813")
				if side < 0 or corner < 0 or side % 2 == corner % 2 or value.get("partner", "across") != "across":
					LapSpy_overlay_schema.lap("overlay_schema:814")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:815")
			if value.has("behind") and value["behind"] != "opening":
				LapSpy_overlay_schema.lap("overlay_schema:816")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:817")
			if value.has("drop") and value.has("hole"):
				LapSpy_overlay_schema.lap("overlay_schema:818")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:819")
			if value.has("cascade") and (not value.has("drop") or not value["cascade"] is String or TypedRead.text(value, "cascade").strip_edges().is_empty()):
				LapSpy_overlay_schema.lap("overlay_schema:820")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:821")
			var height := "drop" if value.has("drop") else "hole"
			LapSpy_overlay_schema.lap("overlay_schema:822")
			var limit := Grid.SIZE * (4.0 if value.has("cascade") and value.has("basin") else 1.0)
			LapSpy_overlay_schema.lap("overlay_schema:823")
			if value.has(height) and (value.get("partner", "across") != "wall" or not finite_number(value[height])
					or TypedRead.num(value, height) < 1.0 or TypedRead.num(value, height) > limit):
				LapSpy_overlay_schema.lap("overlay_schema:825")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:826")
			if value.has("basin") and (not value.has("drop") or value.has("behind") or not finite_number(value["basin"])
					or TypedRead.num(value, "basin") < 1.0 or TypedRead.num(value, "basin") > Grid.SIZE):
				LapSpy_overlay_schema.lap("overlay_schema:828")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:829")
			if value.has("hole_high") and (not value.has("hole") or not finite_number(value["hole_high"])
					or float(value["hole_high"]) < 1.0 or float(value["hole_high"]) > Grid.SIZE):
				LapSpy_overlay_schema.lap("overlay_schema:831")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:832")
			for part: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:833")
				if part in [height, "hole_high", "basin"]:
					LapSpy_overlay_schema.lap("overlay_schema:834")
					continue
				LapSpy_overlay_schema.lap("overlay_schema:835")
				if part in ["width", "along"]:
					LapSpy_overlay_schema.lap("overlay_schema:836")
					if not finite_number(value[part]) or (part == "width" and (float(value[part]) <= 0.0 or float(value[part]) > Grid.SIZE)) \
							or (part == "along" and absf(float(value[part])) > 0.5):
						LapSpy_overlay_schema.lap("overlay_schema:838")
						return false
					LapSpy_overlay_schema.lap("overlay_schema:839")
					continue
				LapSpy_overlay_schema.lap("overlay_schema:840")
				if not part in ["side", "partner", "role", "basis", "origin", "evidence", "corner", "behind", "cascade"] or not value[part] is String:
					LapSpy_overlay_schema.lap("overlay_schema:841")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:842")
			return true
		"envelope":
			LapSpy_overlay_schema.lap("overlay_schema:844")
			return valid_envelope(value)
		"lamp":
			LapSpy_overlay_schema.lap("overlay_schema:846")
			if not value is Dictionary or not str((value as Dictionary).get("kind", "")) in LAMP_KINDS:
				LapSpy_overlay_schema.lap("overlay_schema:847")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:848")
			for part: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:849")
				if not part in ["kind", "from", "dark", "night", "tint", "origin", "evidence"] \
						or (part == "from" and not str(value[part]) in LAMP_FROM) \
						or (part == "tint" and not (value[part] is String and str(value[part]).length() == 7 and str(value[part]).begins_with("#") \
							and Color.html_is_valid(value[part]))) \
						or (part in ["dark", "night"] and not value[part] is bool) \
						or (part in ["origin", "evidence"] and not value[part] is String):
					LapSpy_overlay_schema.lap("overlay_schema:855")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:856")
			return true
		"water_pace":
			LapSpy_overlay_schema.lap("overlay_schema:858")
			if value is Dictionary:
				LapSpy_overlay_schema.lap("overlay_schema:859")
				for part: Variant in value:
					LapSpy_overlay_schema.lap("overlay_schema:860")
					if not part in ["pace", "origin", "evidence"] or (part != "pace" and not value[part] is String):
						LapSpy_overlay_schema.lap("overlay_schema:861")
						return false
				LapSpy_overlay_schema.lap("overlay_schema:862")
				value = (value as Dictionary).get("pace")
			LapSpy_overlay_schema.lap("overlay_schema:863")
			return finite_number(value) and float(value) >= 0.0 and float(value) <= 4.0
		"water_dry":
			LapSpy_overlay_schema.lap("overlay_schema:865")
			if not value is Dictionary or not (value as Dictionary).get("ground") is String or not (value as Dictionary)["ground"] in WATER_DRY:
				LapSpy_overlay_schema.lap("overlay_schema:866")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:867")
			for part: Variant in value:
				LapSpy_overlay_schema.lap("overlay_schema:868")
				if not part in ["ground", "origin", "evidence"] or not value[part] is String:
					LapSpy_overlay_schema.lap("overlay_schema:869")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:870")
			return true
		"landmark":
			LapSpy_overlay_schema.lap("overlay_schema:872")
			if not value is Dictionary or not value.get("family") is String:
				LapSpy_overlay_schema.lap("overlay_schema:873")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:874")
			return not value.has("slot") or value["slot"] in SLOTS
	LapSpy_overlay_schema.lap("overlay_schema:875")
	return false

static func valid_envelope(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:878")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:879")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:880")
	var envelope: Dictionary = value
	LapSpy_overlay_schema.lap("overlay_schema:881")
	for part: Variant in envelope:
		LapSpy_overlay_schema.lap("overlay_schema:882")
		if not part in ["place", "preset", "reach", "edge", "dressing", "glow", "pitch", "mist", "sides", "origin", "evidence"]:
			LapSpy_overlay_schema.lap("overlay_schema:883")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:884")
	if not envelope.get("place") is String or str(envelope["place"]).is_empty() \
			or not envelope.get("preset") in ENVELOPE_PRESETS or not envelope.get("edge") in ENVELOPE_EDGES \
			or not envelope.get("origin") in ENVELOPE_ORIGINS \
			or not envelope.get("evidence") is String or str(envelope["evidence"]).is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:888")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:889")
	if not finite_number(envelope.get("reach")) or float(envelope["reach"]) < ENVELOPE_REACH.x \
			or float(envelope["reach"]) > ENVELOPE_REACH.y:
		LapSpy_overlay_schema.lap("overlay_schema:891")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:892")
	if not envelope.get("dressing", []) is Array:
		LapSpy_overlay_schema.lap("overlay_schema:893")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:894")
	for item: Variant in envelope.get("dressing", []):
		LapSpy_overlay_schema.lap("overlay_schema:895")
		if not item in ENVELOPE_DRESSING:
			LapSpy_overlay_schema.lap("overlay_schema:896")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:897")
	if envelope.has("pitch") and (not finite_number(envelope["pitch"]) or float(envelope["pitch"]) < ENVELOPE_PITCH.x
			or float(envelope["pitch"]) > ENVELOPE_PITCH.y):
		LapSpy_overlay_schema.lap("overlay_schema:899")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:900")
	if envelope.has("mist") and not envelope["mist"] is bool:
		LapSpy_overlay_schema.lap("overlay_schema:901")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:902")
	if envelope.has("sides"):
		LapSpy_overlay_schema.lap("overlay_schema:903")
		if not envelope["sides"] is Dictionary:
			LapSpy_overlay_schema.lap("overlay_schema:904")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:905")
		for side: Variant in envelope["sides"]:
			LapSpy_overlay_schema.lap("overlay_schema:906")
			if not side in BOUNDARY_SIDES or not valid_envelope_side(envelope["sides"][side]):
				LapSpy_overlay_schema.lap("overlay_schema:907")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:908")
	if envelope.has("glow"):
		LapSpy_overlay_schema.lap("overlay_schema:909")
		if not envelope["glow"] is Dictionary:
			LapSpy_overlay_schema.lap("overlay_schema:910")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:911")
		var glow: Dictionary = envelope["glow"]
		LapSpy_overlay_schema.lap("overlay_schema:912")
		for part: Variant in glow:
			LapSpy_overlay_schema.lap("overlay_schema:913")
			if not part in ["color", "strength", "at"]:
				LapSpy_overlay_schema.lap("overlay_schema:914")
				return false
		LapSpy_overlay_schema.lap("overlay_schema:915")
		if not glow.get("color") is String or str(glow["color"]).length() != 6 or not str(glow["color"]).is_valid_hex_number():
			LapSpy_overlay_schema.lap("overlay_schema:916")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:917")
		var strength: Variant = glow.get("strength", 1.0)
		LapSpy_overlay_schema.lap("overlay_schema:918")
		if not finite_number(strength) or float(strength) <= 0.0 or float(strength) > ENVELOPE_STRENGTH_MOST:
			LapSpy_overlay_schema.lap("overlay_schema:919")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:920")
		if not glow.get("at", "middle") in ENVELOPE_GLOW_AT:
			LapSpy_overlay_schema.lap("overlay_schema:921")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:922")
	return true

static func valid_envelope_side(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:925")
	if not value is Dictionary or not (value as Dictionary).get("edge") in ENVELOPE_SIDE_EDGES:
		LapSpy_overlay_schema.lap("overlay_schema:926")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:927")
	for part: Variant in value:
		LapSpy_overlay_schema.lap("overlay_schema:928")
		match str(part):
			"edge":
				LapSpy_overlay_schema.lap("overlay_schema:930")
				pass
			"recesses":
				LapSpy_overlay_schema.lap("overlay_schema:932")
				if not finite_number(value[part]) or float(value[part]) != floorf(float(value[part])) \
						or float(value[part]) < 0.0 or float(value[part]) > ENVELOPE_RECESSES_MOST:
					LapSpy_overlay_schema.lap("overlay_schema:934")
					return false
			"door":
				LapSpy_overlay_schema.lap("overlay_schema:936")
				if not value[part] in ENVELOPE_DOORS:
					LapSpy_overlay_schema.lap("overlay_schema:937")
					return false
			"origin":
				LapSpy_overlay_schema.lap("overlay_schema:939")
				if not value[part] in ENVELOPE_ORIGINS:
					LapSpy_overlay_schema.lap("overlay_schema:940")
					return false
			"evidence":
				LapSpy_overlay_schema.lap("overlay_schema:942")
				if not value[part] is String or str(value[part]).is_empty():
					LapSpy_overlay_schema.lap("overlay_schema:943")
					return false
			_:
				LapSpy_overlay_schema.lap("overlay_schema:945")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:946")
	return true

static func valid_materials(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:949")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:950")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:951")
	if (value as Dictionary).has("floor_finish") and (value as Dictionary).get("floor") != "rock":
		LapSpy_overlay_schema.lap("overlay_schema:952")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:953")
	var lists: Dictionary = {"walls": MATERIAL_WALLS, "floor": MATERIAL_FLOORS, "family": MASONRY, "tone": MATERIAL_TONES,
		"culture": MATERIAL_CULTURES, "state": MATERIAL_STATES, "roof": MATERIAL_ROOFS, "roof_stone": MATERIAL_ROOF_STONES,
		"floor_finish": ["smooth"],
		"floor_look": ["grand", "common", "ruby", "homes", "shrine", "market", "temple", "temple_panels"]}
	LapSpy_overlay_schema.lap("overlay_schema:957")
	for part: Variant in value:
		LapSpy_overlay_schema.lap("overlay_schema:958")
		if lists.has(part):
			LapSpy_overlay_schema.lap("overlay_schema:959")
			if not value[part] in lists[part]:
				LapSpy_overlay_schema.lap("overlay_schema:960")
				return false
		elif part in ["rug", "evidence"]:
			LapSpy_overlay_schema.lap("overlay_schema:962")
			if not value[part] is String:
				LapSpy_overlay_schema.lap("overlay_schema:963")
				return false
		elif part == "how":
			LapSpy_overlay_schema.lap("overlay_schema:965")
			if not value[part] is Dictionary:
				LapSpy_overlay_schema.lap("overlay_schema:966")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:967")
			for field: Variant in value[part]:
				LapSpy_overlay_schema.lap("overlay_schema:968")
				if not field in ["walls", "floor", "culture", "state", "roof"] or not value.has(field) \
						or not value[part][field] in MATERIAL_BASES:
					LapSpy_overlay_schema.lap("overlay_schema:970")
					return false
		else:
			LapSpy_overlay_schema.lap("overlay_schema:972")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:973")
	return true

const POSITION_REACH: float = 100000.0
const POSITION_STOREYS: float = SpaceIds.POSITION_STOREYS

const LINE_ORIGINS: Array[String] = ["hand", "macro", "relax", "pandora", "relief", "reading"]

static func valid_provenance(key: String, value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:981")
	if key == "origin":
		LapSpy_overlay_schema.lap("overlay_schema:982")
		return value in LINE_ORIGINS
	LapSpy_overlay_schema.lap("overlay_schema:983")
	return value is String

const CLIMB_RISE: Vector2 = Vector2(0.3, 13.8)
const CLIMB_RUN: Vector2 = Vector2(3.0, 12.5)
const CLIMB_ALONG: float = 6.5
const CLIMB_KINDS: Array[String] = ["path", "stairs", "slope", "bank"]
const CLIMB_LAYS: Array[String] = ["flank", "face"]
const CLIMB_LANES: int = 3
const CLIMB_SEEDS: int = 9973

static func valid_climb(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:994")
	if not value is Dictionary or not finite_number((value as Dictionary).get("rise")):
		LapSpy_overlay_schema.lap("overlay_schema:995")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:996")
	var entry: Dictionary = value
	LapSpy_overlay_schema.lap("overlay_schema:997")
	for key: Variant in entry:
		LapSpy_overlay_schema.lap("overlay_schema:998")
		match str(key):
			"rise":
				LapSpy_overlay_schema.lap("overlay_schema:1000")
				if float(entry[key]) < CLIMB_RISE.x or float(entry[key]) > CLIMB_RISE.y:
					LapSpy_overlay_schema.lap("overlay_schema:1001")
					return false
			"run":
				LapSpy_overlay_schema.lap("overlay_schema:1003")
				if not finite_number(entry[key]) or float(entry[key]) < CLIMB_RUN.x or float(entry[key]) > CLIMB_RUN.y:
					LapSpy_overlay_schema.lap("overlay_schema:1004")
					return false
			"along":
				LapSpy_overlay_schema.lap("overlay_schema:1006")
				if not finite_number(entry[key]) or absf(float(entry[key])) > CLIMB_ALONG:
					LapSpy_overlay_schema.lap("overlay_schema:1007")
					return false
			"kind":
				LapSpy_overlay_schema.lap("overlay_schema:1009")
				if not entry[key] in CLIMB_KINDS:
					LapSpy_overlay_schema.lap("overlay_schema:1010")
					return false
			"lay":
				LapSpy_overlay_schema.lap("overlay_schema:1012")
				if not entry[key] in CLIMB_LAYS:
					LapSpy_overlay_schema.lap("overlay_schema:1013")
					return false
			"lanes":
				LapSpy_overlay_schema.lap("overlay_schema:1015")
				if not finite_number(entry[key]) or float(entry[key]) != floorf(float(entry[key])) or float(entry[key]) < 1.0 or float(entry[key]) > CLIMB_LANES:
					LapSpy_overlay_schema.lap("overlay_schema:1016")
					return false
			"seed":
				LapSpy_overlay_schema.lap("overlay_schema:1018")
				if not finite_number(entry[key]) or float(entry[key]) != floorf(float(entry[key])) or float(entry[key]) < 0.0 or float(entry[key]) >= CLIMB_SEEDS:
					LapSpy_overlay_schema.lap("overlay_schema:1019")
					return false
			"origin", "evidence":
				LapSpy_overlay_schema.lap("overlay_schema:1021")
				if not valid_provenance(str(key), entry[key]):
					LapSpy_overlay_schema.lap("overlay_schema:1022")
					return false
			_:
				LapSpy_overlay_schema.lap("overlay_schema:1024")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:1025")
	return true

static func valid_local(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1028")
	if not value is Dictionary or not (value as Dictionary).get("space") is String or str(value["space"]).strip_edges().is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:1029")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1030")
	var position: Dictionary = (value as Dictionary).duplicate()
	LapSpy_overlay_schema.lap("overlay_schema:1031")
	position.erase("space")
	LapSpy_overlay_schema.lap("overlay_schema:1032")
	return position.is_empty() or (position.has("at") and not position.has("keep") and valid_position(position))

static func valid_position(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1035")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1036")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1037")
	var entry: Dictionary = value
	LapSpy_overlay_schema.lap("overlay_schema:1038")
	for key: Variant in entry:
		LapSpy_overlay_schema.lap("overlay_schema:1039")
		match str(key):
			"at", "was":
				LapSpy_overlay_schema.lap("overlay_schema:1041")
				var at: Variant = entry[key]
				LapSpy_overlay_schema.lap("overlay_schema:1042")
				if not at is Array or (at as Array).size() < 2 or (at as Array).size() > 3:
					LapSpy_overlay_schema.lap("overlay_schema:1043")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:1044")
				for index: int in range((at as Array).size()):
					LapSpy_overlay_schema.lap("overlay_schema:1045")
					var axis: Variant = at[index]
					LapSpy_overlay_schema.lap("overlay_schema:1046")
					if not finite_number(axis) or absf(float(axis)) > (POSITION_STOREYS if index == 2 else POSITION_REACH):
						LapSpy_overlay_schema.lap("overlay_schema:1047")
						return false
			"keep", "over", "afloat":
				LapSpy_overlay_schema.lap("overlay_schema:1049")
				if not entry[key] is bool:
					LapSpy_overlay_schema.lap("overlay_schema:1050")
					return false
			"origin", "evidence":
				LapSpy_overlay_schema.lap("overlay_schema:1052")
				if not valid_provenance(str(key), entry[key]):
					LapSpy_overlay_schema.lap("overlay_schema:1053")
					return false
			_:
				LapSpy_overlay_schema.lap("overlay_schema:1055")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:1056")
	return entry.has("at") or bool(entry.get("keep", false))

static func valid_size(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1059")
	if not value is Dictionary or not (value as Dictionary).get("cells") is Array:
		LapSpy_overlay_schema.lap("overlay_schema:1060")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1061")
	for key: Variant in value:
		LapSpy_overlay_schema.lap("overlay_schema:1062")
		if str(key) in ["origin", "evidence"]:
			LapSpy_overlay_schema.lap("overlay_schema:1063")
			if not valid_provenance(str(key), value[key]):
				LapSpy_overlay_schema.lap("overlay_schema:1064")
				return false
		elif not str(key) in ["cells", "in", "grow"]:
			LapSpy_overlay_schema.lap("overlay_schema:1066")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1067")
	if (value as Dictionary).has("in") and value["in"] != "local":
		LapSpy_overlay_schema.lap("overlay_schema:1068")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1069")
	if (value as Dictionary).has("grow") and value["grow"] != "ne":
		LapSpy_overlay_schema.lap("overlay_schema:1070")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1071")
	var cells: Array = value["cells"]
	LapSpy_overlay_schema.lap("overlay_schema:1072")
	if cells.size() != 2:
		LapSpy_overlay_schema.lap("overlay_schema:1073")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1074")
	for axis: Variant in cells:
		LapSpy_overlay_schema.lap("overlay_schema:1075")
		if not finite_number(axis) or float(axis) < MapLayout.ROOM_SIZE_MIN - 0.0001 or float(axis) > MapLayout.ROOM_SIZE_MAX + 0.0001:
			LapSpy_overlay_schema.lap("overlay_schema:1076")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1077")
	return true

const LAND_FORM: Dictionary = {"ridge": Vector2(0.0, 2.0), "spires": Vector2(0.0, 2.0), "knolls": Vector2(0.0, 2.0), "terrace": Vector2(0.0, 1.0), "relief": Vector2(0.0, 1.0)}

static func valid_land(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1082")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1083")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1084")
	for key: Variant in value:
		LapSpy_overlay_schema.lap("overlay_schema:1085")
		match str(key):
			"rock":
				LapSpy_overlay_schema.lap("overlay_schema:1087")
				if not (value[key] is String and Color.html_is_valid(value[key])):
					LapSpy_overlay_schema.lap("overlay_schema:1088")
					return false
			"strata_dip":
				LapSpy_overlay_schema.lap("overlay_schema:1090")
				if not finite_number(value[key]) or float(value[key]) < 0.0 or float(value[key]) > 2.0:
					LapSpy_overlay_schema.lap("overlay_schema:1091")
					return false
			"form":
				LapSpy_overlay_schema.lap("overlay_schema:1093")
				if not value[key] is Dictionary:
					LapSpy_overlay_schema.lap("overlay_schema:1094")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:1095")
				for knob: Variant in value[key]:
					LapSpy_overlay_schema.lap("overlay_schema:1096")
					var span: Variant = LAND_FORM.get(str(knob))
					LapSpy_overlay_schema.lap("overlay_schema:1097")
					if span == null or not finite_number(value[key][knob]) or float(value[key][knob]) < (span as Vector2).x \
							or float(value[key][knob]) > (span as Vector2).y:
						LapSpy_overlay_schema.lap("overlay_schema:1099")
						return false
			"evidence":
				LapSpy_overlay_schema.lap("overlay_schema:1101")
				if not value[key] is String:
					LapSpy_overlay_schema.lap("overlay_schema:1102")
					return false
			_:
				LapSpy_overlay_schema.lap("overlay_schema:1104")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:1105")
	return true

static func valid_house_words(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1108")
	const SAID: Dictionary = {"walls": ["timber", "dressed_stone", "brick"], "roof": ["half", "holed"]}
	LapSpy_overlay_schema.lap("overlay_schema:1109")
	if not value is Dictionary or str((value as Dictionary).get("from", "")).strip_edges().is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:1110")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1111")
	var row: Dictionary = value
	LapSpy_overlay_schema.lap("overlay_schema:1112")
	for key: Variant in row:
		LapSpy_overlay_schema.lap("overlay_schema:1113")
		if key != "from" and not str(key).trim_suffix("_quote") in SAID:
			LapSpy_overlay_schema.lap("overlay_schema:1114")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1115")
	var parts: int = 0
	LapSpy_overlay_schema.lap("overlay_schema:1116")
	for part: String in SAID:
		LapSpy_overlay_schema.lap("overlay_schema:1117")
		if not row.has(part) and not row.has(part + "_quote"):
			LapSpy_overlay_schema.lap("overlay_schema:1118")
			continue
		LapSpy_overlay_schema.lap("overlay_schema:1119")
		if not row.get(part, "") in SAID[part] or str(row.get(part + "_quote", "")).strip_edges().is_empty():
			LapSpy_overlay_schema.lap("overlay_schema:1120")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1121")
		parts += 1
	LapSpy_overlay_schema.lap("overlay_schema:1122")
	return parts > 0

static func valid_filler(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1125")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1126")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1127")
	for key: Variant in value:
		LapSpy_overlay_schema.lap("overlay_schema:1128")
		var part: Variant = value[key]
		LapSpy_overlay_schema.lap("overlay_schema:1129")
		match str(key):
			"band":
				LapSpy_overlay_schema.lap("overlay_schema:1131")
				if not (part is int or part is float) or int(part) < 1 or int(part) > 5:
					LapSpy_overlay_schema.lap("overlay_schema:1132")
					return false
			"keep":
				LapSpy_overlay_schema.lap("overlay_schema:1134")
				if not part is Array or (part as Array).is_empty():
					LapSpy_overlay_schema.lap("overlay_schema:1135")
					return false
				LapSpy_overlay_schema.lap("overlay_schema:1136")
				for share: Variant in part:
					LapSpy_overlay_schema.lap("overlay_schema:1137")
					if not (share is int or share is float) or float(share) < 0.0 or float(share) > 1.0:
						LapSpy_overlay_schema.lap("overlay_schema:1138")
						return false
			"seeds", "kinds":
				LapSpy_overlay_schema.lap("overlay_schema:1140")
				if not valid_value("names", part) or (part as Array).is_empty():
					LapSpy_overlay_schema.lap("overlay_schema:1141")
					return false
			"height":
				LapSpy_overlay_schema.lap("overlay_schema:1143")
				if not valid_value("span", part):
					LapSpy_overlay_schema.lap("overlay_schema:1144")
					return false
			"dead":
				LapSpy_overlay_schema.lap("overlay_schema:1146")
				if not valid_value("scale", part) or float(part) > 1.0:
					LapSpy_overlay_schema.lap("overlay_schema:1147")
					return false
			"canopy":
				LapSpy_overlay_schema.lap("overlay_schema:1149")
				if not part is bool:
					LapSpy_overlay_schema.lap("overlay_schema:1150")
					return false
			_:
				LapSpy_overlay_schema.lap("overlay_schema:1152")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:1153")
	return true

static func valid_prop(entry: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1156")
	if entry is String:
		LapSpy_overlay_schema.lap("overlay_schema:1157")
		return PropNames.has_kind(PropNames.kind_of(entry))
	LapSpy_overlay_schema.lap("overlay_schema:1158")
	if not entry is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1159")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1160")
	var placed: Dictionary = entry
	LapSpy_overlay_schema.lap("overlay_schema:1161")
	if not placed.get("prop") is String or not PropNames.has_kind(PropNames.kind_of(placed["prop"])):
		LapSpy_overlay_schema.lap("overlay_schema:1162")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1163")
	if placed.has("origin") and not placed["origin"] in ORIGINS:
		LapSpy_overlay_schema.lap("overlay_schema:1164")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1165")
	if placed.has("evidence") and not placed["evidence"] is String:
		LapSpy_overlay_schema.lap("overlay_schema:1166")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1167")
	if placed.has("n") and (not finite_number(placed["n"]) or float(placed["n"]) < 1.0 or float(placed["n"]) > 99.0):
		LapSpy_overlay_schema.lap("overlay_schema:1168")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1169")
	if placed.has("where") and not placed["where"] is String:
		LapSpy_overlay_schema.lap("overlay_schema:1170")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1171")
	if placed.has("amount") and not placed["amount"] in AMOUNT_WORDS:
		LapSpy_overlay_schema.lap("overlay_schema:1172")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1173")
	return valid_placement(placed, PLACED_KEYS)

static func hand_error(value: Variant) -> String:
	LapSpy_overlay_schema.lap("overlay_schema:1176")
	if not value is Array:
		LapSpy_overlay_schema.lap("overlay_schema:1177")
		return "a hand list is a list"
	LapSpy_overlay_schema.lap("overlay_schema:1178")
	var index: int = -1
	LapSpy_overlay_schema.lap("overlay_schema:1179")
	for entry: Variant in value:
		LapSpy_overlay_schema.lap("overlay_schema:1180")
		index += 1
		LapSpy_overlay_schema.lap("overlay_schema:1181")
		if entry is Dictionary and (entry as Dictionary).has("anchor"):
			LapSpy_overlay_schema.lap("overlay_schema:1182")
			var problem: String = exact_hand_error(entry)
			LapSpy_overlay_schema.lap("overlay_schema:1183")
			if not problem.is_empty():
				LapSpy_overlay_schema.lap("overlay_schema:1184")
				return "hand line %d: %s" % [index, problem]
		elif not valid_prop(entry):
			LapSpy_overlay_schema.lap("overlay_schema:1186")
			return "hand line %d is not a valid prop" % index
	LapSpy_overlay_schema.lap("overlay_schema:1187")
	return ""

const EXACT_HAND_COMMON: Array[String] = ["prop", "pieces", "anchor", "facing", "height", "tint", "evidence"]
const EXACT_HAND_ANCHORS: Dictionary = {"wall": ["side", "along", "off", "up"], "floor": ["at"], "ceiling": ["at", "drop"]}
const EXACT_HAND_SIDES: Array[String] = ["north", "east", "south", "west"]
const EXACT_HAND_TALLEST: float = 40.0
const EXACT_HAND_STATES: Array[String] = ["whole", "worn", "ruined", "broken", "out", "empty"]
const IN_PLACE_ICONS: Array[String] = ["house", "hut", "tower", "chapel"]

static func exact_hand_error(line: Dictionary) -> String:
	LapSpy_overlay_schema.lap("overlay_schema:1197")
	var anchor: Variant = line.get("anchor")
	LapSpy_overlay_schema.lap("overlay_schema:1198")
	if not anchor is String or not EXACT_HAND_ANCHORS.has(anchor):
		LapSpy_overlay_schema.lap("overlay_schema:1199")
		return "anchor must be one of %s" % [EXACT_HAND_ANCHORS.keys()]
	LapSpy_overlay_schema.lap("overlay_schema:1200")
	if line.has("n"):
		LapSpy_overlay_schema.lap("overlay_schema:1201")
		return "an exact line is one item: no `n`"
	LapSpy_overlay_schema.lap("overlay_schema:1202")
	var wanted: Array[String] = EXACT_HAND_COMMON.duplicate()
	LapSpy_overlay_schema.lap("overlay_schema:1203")
	for key: Variant in EXACT_HAND_ANCHORS[anchor]:
		LapSpy_overlay_schema.lap("overlay_schema:1204")
		wanted.append(str(key))
	LapSpy_overlay_schema.lap("overlay_schema:1205")
	for key: String in wanted:
		LapSpy_overlay_schema.lap("overlay_schema:1206")
		if not line.has(key):
			LapSpy_overlay_schema.lap("overlay_schema:1207")
			return "missing `%s`" % key
	LapSpy_overlay_schema.lap("overlay_schema:1208")
	for key: Variant in line:
		LapSpy_overlay_schema.lap("overlay_schema:1209")
		if not str(key) in wanted and str(key) != "state":
			LapSpy_overlay_schema.lap("overlay_schema:1210")
			return "`%s` is not a field of a %s line" % [key, anchor]
	LapSpy_overlay_schema.lap("overlay_schema:1211")
	if line.has("state") and not line["state"] in EXACT_HAND_STATES:
		LapSpy_overlay_schema.lap("overlay_schema:1212")
		return "`state` is one of %s" % [EXACT_HAND_STATES]
	LapSpy_overlay_schema.lap("overlay_schema:1213")
	if not line["prop"] is String or not PropNames.has_kind(PropNames.kind_of(line["prop"])):
		LapSpy_overlay_schema.lap("overlay_schema:1214")
		return "`prop` names no known kind"
	LapSpy_overlay_schema.lap("overlay_schema:1215")
	var pieces: Variant = line["pieces"]
	LapSpy_overlay_schema.lap("overlay_schema:1216")
	if not pieces is Array or (pieces as Array).is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:1217")
		return "`pieces` is a non-empty list of catalogue keys"
	LapSpy_overlay_schema.lap("overlay_schema:1218")
	for piece: Variant in pieces:
		LapSpy_overlay_schema.lap("overlay_schema:1219")
		if not piece is String or not ImportedPieces.has(piece):
			LapSpy_overlay_schema.lap("overlay_schema:1220")
			return "piece %s is not in data/props/imported_pieces.json" % [piece]
	LapSpy_overlay_schema.lap("overlay_schema:1221")
	if not finite_number(line["facing"]) or absf(float(line["facing"])) > 360.0:
		LapSpy_overlay_schema.lap("overlay_schema:1222")
		return "`facing` is degrees, -360..360"
	LapSpy_overlay_schema.lap("overlay_schema:1223")
	if not finite_number(line["height"]) or float(line["height"]) <= 0.0 or float(line["height"]) > EXACT_HAND_TALLEST:
		LapSpy_overlay_schema.lap("overlay_schema:1224")
		return "`height` is metres over 0"
	LapSpy_overlay_schema.lap("overlay_schema:1225")
	var tint: Variant = line["tint"]
	LapSpy_overlay_schema.lap("overlay_schema:1226")
	if not tint is String or not (tint == "none" or (str(tint).length() == 7 and str(tint).begins_with("#") and str(tint).substr(1).is_valid_hex_number() and not str(tint)[1] in ["+", "-"])):
		LapSpy_overlay_schema.lap("overlay_schema:1227")
		return "`tint` is \"none\" or \"#rrggbb\""
	LapSpy_overlay_schema.lap("overlay_schema:1228")
	if not line["evidence"] is String or str(line["evidence"]).strip_edges().is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:1229")
		return "`evidence` is a non-empty text"
	LapSpy_overlay_schema.lap("overlay_schema:1230")
	match str(anchor):
		"wall":
			LapSpy_overlay_schema.lap("overlay_schema:1232")
			if not line["side"] in EXACT_HAND_SIDES:
				LapSpy_overlay_schema.lap("overlay_schema:1233")
				return "`side` is one of %s" % [EXACT_HAND_SIDES]
			LapSpy_overlay_schema.lap("overlay_schema:1234")
			if not finite_number(line["along"]) or float(line["along"]) < 0.0 or float(line["along"]) > 1.0:
				LapSpy_overlay_schema.lap("overlay_schema:1235")
				return "`along` is 0..1"
			LapSpy_overlay_schema.lap("overlay_schema:1236")
			if not finite_number(line["off"]) or float(line["off"]) < 0.0 or float(line["off"]) > ROOM_HALF * 2.0:
				LapSpy_overlay_schema.lap("overlay_schema:1237")
				return "`off` is metres into the room, 0..%.0f" % (ROOM_HALF * 2.0)
			LapSpy_overlay_schema.lap("overlay_schema:1238")
			if not finite_number(line["up"]) or float(line["up"]) < -float(line["height"]) or float(line["up"]) > EXACT_HAND_TALLEST:
				LapSpy_overlay_schema.lap("overlay_schema:1239")
				return "`up` is metres over the floor, or under it by the item's height at the most"
		_:
			LapSpy_overlay_schema.lap("overlay_schema:1241")
			var at: Variant = line["at"]
			LapSpy_overlay_schema.lap("overlay_schema:1242")
			if not at is Array or (at as Array).size() != 2:
				LapSpy_overlay_schema.lap("overlay_schema:1243")
				return "`at` is [east, north]"
			LapSpy_overlay_schema.lap("overlay_schema:1244")
			for axis: Variant in at:
				LapSpy_overlay_schema.lap("overlay_schema:1245")
				if not finite_number(axis) or absf(float(axis)) > ROOM_HALF:
					LapSpy_overlay_schema.lap("overlay_schema:1246")
					return "`at` lies within %.0f of the room's middle" % ROOM_HALF
			LapSpy_overlay_schema.lap("overlay_schema:1247")
			if anchor == "ceiling" and (not finite_number(line["drop"]) or float(line["drop"]) < 0.0 or float(line["drop"]) > EXACT_HAND_TALLEST):
				LapSpy_overlay_schema.lap("overlay_schema:1248")
				return "`drop` is metres down from the ceiling"
	LapSpy_overlay_schema.lap("overlay_schema:1249")
	return ""

const BAKED_KEYS: Array[String] = ["prop", "origin", "evidence", "n", "where", "builder", "source", "rule", "material", "make",
	"size", "state", "also", "amount", "on", "faded", "few"]
const AMOUNT_WORDS: Array[String] = ["one", "few", "many", "covers", "littered"]

static func valid_baked(entry: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1256")
	if not entry is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1257")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1258")
	var baked: Dictionary = entry
	LapSpy_overlay_schema.lap("overlay_schema:1259")
	if not baked.get("prop") is String or not PropNames.has_kind(PropNames.kind_of(baked["prop"])):
		LapSpy_overlay_schema.lap("overlay_schema:1260")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1261")
	for key: Variant in baked:
		LapSpy_overlay_schema.lap("overlay_schema:1262")
		if not key in BAKED_KEYS:
			LapSpy_overlay_schema.lap("overlay_schema:1263")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1264")
	if baked.has("origin") and not baked["origin"] in ORIGINS:
		LapSpy_overlay_schema.lap("overlay_schema:1265")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1266")
	if baked.has("amount") and not str(baked["amount"]) in AMOUNT_WORDS:
		LapSpy_overlay_schema.lap("overlay_schema:1267")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1268")
	if baked.has("on") and (not baked["on"] is String or not PropNames.has_kind(PropNames.kind_of(str(baked["on"])))):
		LapSpy_overlay_schema.lap("overlay_schema:1269")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1270")
	if ["faded", "few"].any(func(key: String) -> bool: return baked.has(key) and not baked[key] is bool):
		LapSpy_overlay_schema.lap("overlay_schema:1271")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1272")
	return not baked.has("n") or (finite_number(baked["n"]) and float(baked["n"]) >= 1.0 and float(baked["n"]) <= 99.0)

static func valid_placement(placed: Dictionary, allowed: Array[String]) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1275")
	for key: Variant in placed:
		LapSpy_overlay_schema.lap("overlay_schema:1276")
		if not key in allowed:
			LapSpy_overlay_schema.lap("overlay_schema:1277")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1278")
	if placed.has("at"):
		LapSpy_overlay_schema.lap("overlay_schema:1279")
		var at: Variant = placed["at"]
		LapSpy_overlay_schema.lap("overlay_schema:1280")
		if not at is Array or not (at as Array).size() in [2, 3]:
			LapSpy_overlay_schema.lap("overlay_schema:1281")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1282")
		for axis: Variant in at:
			LapSpy_overlay_schema.lap("overlay_schema:1283")
			if not finite_number(axis) or absf(float(axis)) > ROOM_HALF:
				LapSpy_overlay_schema.lap("overlay_schema:1284")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:1285")
	if placed.has("facing") and not finite_number(placed["facing"]):
		LapSpy_overlay_schema.lap("overlay_schema:1286")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1287")
	if placed.has("scale"):
		LapSpy_overlay_schema.lap("overlay_schema:1288")
		if not finite_number(placed["scale"]) or float(placed["scale"]) <= 0.0 or float(placed["scale"]) > 4.0:
			LapSpy_overlay_schema.lap("overlay_schema:1289")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1290")
	return true

static func item_name(item: String) -> String:
	LapSpy_overlay_schema.lap("overlay_schema:1293")
	var rest: String = item.substr(item.find(":") + 1)
	LapSpy_overlay_schema.lap("overlay_schema:1294")
	var mark: int = rest.rfind("#")
	LapSpy_overlay_schema.lap("overlay_schema:1295")
	return rest.substr(0, mark) if mark >= 0 else rest

static func valid_item_id(item: String) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1298")
	var kind: String = item.get_slice(":", 0)
	LapSpy_overlay_schema.lap("overlay_schema:1299")
	var rest: String = item.substr(kind.length() + 1)
	LapSpy_overlay_schema.lap("overlay_schema:1300")
	if not item.contains(":") or not kind in ITEM_KINDS or rest.is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:1301")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1302")
	match kind:
		"exit":
			LapSpy_overlay_schema.lap("overlay_schema:1304")
			return rest in ["up", "down"] or rest in BOUNDARY_SIDES
		"spot", "slot":
			LapSpy_overlay_schema.lap("overlay_schema:1306")
			return rest.strip_edges() == rest and not rest.contains(" ")
	LapSpy_overlay_schema.lap("overlay_schema:1307")
	var ordinal: String = rest.get_slice("#", 1)
	LapSpy_overlay_schema.lap("overlay_schema:1308")
	return rest.contains("#") and ordinal.is_valid_int() and int(ordinal) >= 0 and not rest.get_slice("#", 0).is_empty()

static func valid_wood_round(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1311")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1312")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1313")
	var said: Dictionary = value
	LapSpy_overlay_schema.lap("overlay_schema:1314")
	for key: Variant in said:
		LapSpy_overlay_schema.lap("overlay_schema:1315")
		if not str(key) in ["clear", "band", "evidence"]:
			LapSpy_overlay_schema.lap("overlay_schema:1316")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1317")
	for part: Array in [["clear", 0, 3], ["band", 1, 5]]:
		LapSpy_overlay_schema.lap("overlay_schema:1318")
		var number: Variant = said.get(part[0])
		LapSpy_overlay_schema.lap("overlay_schema:1319")
		if not finite_number(number) or not is_equal_approx(float(number), roundf(float(number))) or float(number) < part[1] or float(number) > part[2]:
			LapSpy_overlay_schema.lap("overlay_schema:1320")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1321")
	return int(said["clear"]) + int(said["band"]) <= 5 and said.get("evidence") is String and not str(said["evidence"]).strip_edges().is_empty()

static func valid_earthworks(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1324")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1325")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1326")
	var works: Dictionary = value
	LapSpy_overlay_schema.lap("overlay_schema:1327")
	for key: Variant in works:
		LapSpy_overlay_schema.lap("overlay_schema:1328")
		if not str(key) in ["storey", "bank", "fosse", "spans", "landings", "hedge", "evidence"]:
			LapSpy_overlay_schema.lap("overlay_schema:1329")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1330")
	if works.has("storey") and not (finite_number(works["storey"]) and is_equal_approx(float(works["storey"]), roundf(float(works["storey"])))):
		LapSpy_overlay_schema.lap("overlay_schema:1331")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1332")
	if not works.has("bank") and not works.has("fosse"):
		LapSpy_overlay_schema.lap("overlay_schema:1333")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1334")
	for part: String in ["bank", "fosse"]:
		LapSpy_overlay_schema.lap("overlay_schema:1335")
		if not works.has(part):
			LapSpy_overlay_schema.lap("overlay_schema:1336")
			continue
		LapSpy_overlay_schema.lap("overlay_schema:1337")
		var said: Variant = works[part]
		LapSpy_overlay_schema.lap("overlay_schema:1338")
		var measure: String = "top" if part == "bank" else "depth"
		LapSpy_overlay_schema.lap("overlay_schema:1339")
		if not said is Dictionary or not (said as Dictionary).get("line") is Array or not finite_number((said as Dictionary).get(measure)) \
				or float(said[measure]) <= 0.0 or float(said[measure]) > 2.0 * Grid.LEVEL_HEIGHT:
			LapSpy_overlay_schema.lap("overlay_schema:1341")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1342")
		var line: Array = said["line"]
		LapSpy_overlay_schema.lap("overlay_schema:1343")
		if line.size() < 2:
			LapSpy_overlay_schema.lap("overlay_schema:1344")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1345")
		for point: Variant in line:
			LapSpy_overlay_schema.lap("overlay_schema:1346")
			if not point is Array or (point as Array).size() != 2 or not finite_number(point[0]) or not finite_number(point[1]):
				LapSpy_overlay_schema.lap("overlay_schema:1347")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:1348")
	if works.has("landings"):
		LapSpy_overlay_schema.lap("overlay_schema:1349")
		if not works["landings"] is Array:
			LapSpy_overlay_schema.lap("overlay_schema:1350")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1351")
		for box: Variant in works["landings"]:
			LapSpy_overlay_schema.lap("overlay_schema:1352")
			if not box is Array or (box as Array).size() != 4 or not (box as Array).all(finite_number):
				LapSpy_overlay_schema.lap("overlay_schema:1353")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:1354")
			if float(box[0]) >= float(box[2]) or float(box[1]) >= float(box[3]):
				LapSpy_overlay_schema.lap("overlay_schema:1355")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:1356")
	if works.has("hedge") and not valid_town_hedge(works["hedge"]):
		LapSpy_overlay_schema.lap("overlay_schema:1357")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1358")
	if works.has("spans"):
		LapSpy_overlay_schema.lap("overlay_schema:1359")
		if not works["spans"] is Array:
			LapSpy_overlay_schema.lap("overlay_schema:1360")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1361")
		for key: Variant in works["spans"]:
			LapSpy_overlay_schema.lap("overlay_schema:1362")
			if not valid_room_key(key):
				LapSpy_overlay_schema.lap("overlay_schema:1363")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:1364")
	return true

static func valid_hillside(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1367")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1368")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1369")
	var hill: Dictionary = value
	LapSpy_overlay_schema.lap("overlay_schema:1370")
	for key: Variant in hill:
		LapSpy_overlay_schema.lap("overlay_schema:1371")
		if not str(key) in HILLSIDE_FIELDS:
			LapSpy_overlay_schema.lap("overlay_schema:1372")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1373")
	if not finite_number(hill.get("storey")) or not is_equal_approx(float(hill["storey"]), roundf(float(hill["storey"]))):
		LapSpy_overlay_schema.lap("overlay_schema:1374")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1375")
	if not hill.get("evidence") is String or str(hill["evidence"]).strip_edges().is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:1376")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1377")
	if not hill.get("area") is Array or (hill["area"] as Array).size() != 4 or not (hill["area"] as Array).all(finite_number):
		LapSpy_overlay_schema.lap("overlay_schema:1378")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1379")
	var area: Array = hill["area"]
	LapSpy_overlay_schema.lap("overlay_schema:1380")
	if float(area[0]) >= float(area[2]) or float(area[1]) >= float(area[3]):
		LapSpy_overlay_schema.lap("overlay_schema:1381")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1382")
	if not hill.get("lines") is Array or (hill["lines"] as Array).is_empty() or not (hill["lines"] as Array).all(valid_hill_line):
		LapSpy_overlay_schema.lap("overlay_schema:1383")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1384")
	var lines: Array = hill["lines"]
	LapSpy_overlay_schema.lap("overlay_schema:1385")
	for next: int in range(1, lines.size()):
		LapSpy_overlay_schema.lap("overlay_schema:1386")
		if float(lines[next - 1]["x"]) >= float(lines[next]["x"]):
			LapSpy_overlay_schema.lap("overlay_schema:1387")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1388")
	var groves: Variant = hill.get("groves", [])
	LapSpy_overlay_schema.lap("overlay_schema:1389")
	return groves is Array and (groves as Array).all(valid_grove) and valid_hill_rooms(hill)

static func valid_grove(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1392")
	if not value is Array:
		LapSpy_overlay_schema.lap("overlay_schema:1393")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1394")
	var row: Array = value
	LapSpy_overlay_schema.lap("overlay_schema:1395")
	return row.size() == 5 and row.slice(0, 4).all(finite_number) and minf(float(row[2]), float(row[3])) > 0.0 and row[4] in ["pine", "oak", "beech"]

static func valid_hill_rooms(hill: Dictionary) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1398")
	if not hill.get("ramps", {}) is Dictionary or not hill.get("rooms") is Array or not hill.get("over", []) is Array:
		LapSpy_overlay_schema.lap("overlay_schema:1399")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1400")
	var ramps: Dictionary = hill.get("ramps", {})
	LapSpy_overlay_schema.lap("overlay_schema:1401")
	if (hill["rooms"] as Array).is_empty() or not ramps.values().all(valid_hill_profile):
		LapSpy_overlay_schema.lap("overlay_schema:1402")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1403")
	var seen: Dictionary[String, bool] = {}
	LapSpy_overlay_schema.lap("overlay_schema:1404")
	for key: Variant in (hill["rooms"] as Array) + ramps.keys() + (hill.get("over", []) as Array):
		LapSpy_overlay_schema.lap("overlay_schema:1405")
		if not valid_room_key(key) or seen.has(str(key)):
			LapSpy_overlay_schema.lap("overlay_schema:1406")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1407")
		seen[str(key)] = true
	LapSpy_overlay_schema.lap("overlay_schema:1408")
	return true

static func valid_hill_line(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1411")
	return value is Dictionary and (value as Dictionary).size() == 2 and finite_number((value as Dictionary).get("x")) \
			and valid_hill_profile((value as Dictionary).get("points"), RIDGE_HIGHEST)

static func valid_hill_profile(value: Variant, highest: float = HILLSIDE_HIGHEST) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1415")
	if not value is Array or (value as Array).size() < 2:
		LapSpy_overlay_schema.lap("overlay_schema:1416")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1417")
	var before: float = -INF
	LapSpy_overlay_schema.lap("overlay_schema:1418")
	for point: Variant in value:
		LapSpy_overlay_schema.lap("overlay_schema:1419")
		if not point is Array or (point as Array).size() != 2 or not finite_number(point[0]) or not finite_number(point[1]):
			LapSpy_overlay_schema.lap("overlay_schema:1420")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1421")
		if float(point[0]) <= before or absf(float(point[1])) > highest:
			LapSpy_overlay_schema.lap("overlay_schema:1422")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1423")
		before = float(point[0])
	LapSpy_overlay_schema.lap("overlay_schema:1424")
	return true

static func valid_town_hedge(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1427")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1428")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1429")
	var hedge: Dictionary = value
	LapSpy_overlay_schema.lap("overlay_schema:1430")
	if not hedge.has_all(TOWN_HEDGE_SIZES.keys() + ["pieces", "lines"]) or hedge.size() != TOWN_HEDGE_SIZES.size() + 2:
		LapSpy_overlay_schema.lap("overlay_schema:1431")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1432")
	for key: String in TOWN_HEDGE_SIZES:
		LapSpy_overlay_schema.lap("overlay_schema:1433")
		var span: Vector2 = TOWN_HEDGE_SIZES[key]
		LapSpy_overlay_schema.lap("overlay_schema:1434")
		if not finite_number(hedge[key]) or float(hedge[key]) < span.x or float(hedge[key]) > span.y:
			LapSpy_overlay_schema.lap("overlay_schema:1435")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1436")
	if not hedge["pieces"] is Array or (hedge["pieces"] as Array).is_empty() or not hedge["lines"] is Array or (hedge["lines"] as Array).is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:1437")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1438")
	for name: Variant in hedge["pieces"]:
		LapSpy_overlay_schema.lap("overlay_schema:1439")
		if not name is String or str(name).is_empty():
			LapSpy_overlay_schema.lap("overlay_schema:1440")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1441")
	for line: Variant in hedge["lines"]:
		LapSpy_overlay_schema.lap("overlay_schema:1442")
		if not line is Array or (line as Array).size() < 2:
			LapSpy_overlay_schema.lap("overlay_schema:1443")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1444")
		for point: Variant in line:
			LapSpy_overlay_schema.lap("overlay_schema:1445")
			if not point is Array or (point as Array).size() != 2 or not finite_number(point[0]) or not finite_number(point[1]):
				LapSpy_overlay_schema.lap("overlay_schema:1446")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:1447")
	return true

static func valid_ring_courses(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1450")
	return value is Array and not (value as Array).is_empty() and (value as Array).all(valid_ring_course)

static func valid_ring_course(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1453")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1454")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1455")
	var course: Dictionary = value
	LapSpy_overlay_schema.lap("overlay_schema:1456")
	for key: Variant in course:
		LapSpy_overlay_schema.lap("overlay_schema:1457")
		if not str(key) in RING_COURSE_KEYS:
			LapSpy_overlay_schema.lap("overlay_schema:1458")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1459")
	if course.has("open") and not is_same(course["open"], true):
		LapSpy_overlay_schema.lap("overlay_schema:1460")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1461")
	var closes: bool = not course.has("open")
	LapSpy_overlay_schema.lap("overlay_schema:1462")
	if not course.get("parts") is Array or (course["parts"] as Array).is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:1463")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1464")
	var parts: Array = course["parts"]
	LapSpy_overlay_schema.lap("overlay_schema:1465")
	var made: Array = []
	LapSpy_overlay_schema.lap("overlay_schema:1466")
	var has_wall := false
	LapSpy_overlay_schema.lap("overlay_schema:1467")
	for part: Variant in parts:
		LapSpy_overlay_schema.lap("overlay_schema:1468")
		if not part is Dictionary:
			LapSpy_overlay_schema.lap("overlay_schema:1469")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1470")
		var entry: Dictionary = part
		LapSpy_overlay_schema.lap("overlay_schema:1471")
		for key: Variant in entry:
			LapSpy_overlay_schema.lap("overlay_schema:1472")
			if not str(key) in RING_COURSE_FIELDS:
				LapSpy_overlay_schema.lap("overlay_schema:1473")
				return false
		LapSpy_overlay_schema.lap("overlay_schema:1474")
		if not entry.get("kind") is String or not str(entry["kind"]) in RING_COURSE_KINDS:
			LapSpy_overlay_schema.lap("overlay_schema:1475")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1476")
		if str(entry["kind"]) != "open":
			LapSpy_overlay_schema.lap("overlay_schema:1477")
			has_wall = true
		LapSpy_overlay_schema.lap("overlay_schema:1478")
		if entry.has("rise") and (str(entry["kind"]) != "open" or not finite_number(entry["rise"]) or float(entry["rise"]) <= 0.0):
			LapSpy_overlay_schema.lap("overlay_schema:1479")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1480")
		if not valid_wall_fields(entry):
			LapSpy_overlay_schema.lap("overlay_schema:1481")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1482")
		if not entry.get("reason") is String or (entry["reason"] as String).strip_edges().is_empty():
			LapSpy_overlay_schema.lap("overlay_schema:1483")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1484")
		if not entry.get("points") is Array or (entry["points"] as Array).size() < 2:
			LapSpy_overlay_schema.lap("overlay_schema:1485")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1486")
		var points: Array = entry["points"]
		LapSpy_overlay_schema.lap("overlay_schema:1487")
		for point: Variant in points:
			LapSpy_overlay_schema.lap("overlay_schema:1488")
			if not point is Array or (point as Array).size() != 2 or not finite_number(point[0]) or not finite_number(point[1]):
				LapSpy_overlay_schema.lap("overlay_schema:1489")
				return false
		LapSpy_overlay_schema.lap("overlay_schema:1490")
		for index: int in range(points.size() - 1):
			LapSpy_overlay_schema.lap("overlay_schema:1491")
			var a: Array = points[index]
			LapSpy_overlay_schema.lap("overlay_schema:1492")
			var b: Array = points[index + 1]
			LapSpy_overlay_schema.lap("overlay_schema:1493")
			if ring_same_point(a, b) or not ring_axis_side(a, b):
				LapSpy_overlay_schema.lap("overlay_schema:1494")
				return false
		LapSpy_overlay_schema.lap("overlay_schema:1495")
		made.append(points)
	LapSpy_overlay_schema.lap("overlay_schema:1496")
	if not has_wall:
		LapSpy_overlay_schema.lap("overlay_schema:1497")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1498")
	for index: int in range(made.size() - 1):
		LapSpy_overlay_schema.lap("overlay_schema:1499")
		if not ring_same_point((made[index] as Array).back(), (made[index + 1] as Array).front()):
			LapSpy_overlay_schema.lap("overlay_schema:1500")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1501")
	if ring_same_point((made.back() as Array).back(), (made.front() as Array).front()) != closes:
		LapSpy_overlay_schema.lap("overlay_schema:1502")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1503")
	if closes and ring_turning(made) > -RING_EPS:
		LapSpy_overlay_schema.lap("overlay_schema:1504")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1505")
	if course.has("towers"):
		LapSpy_overlay_schema.lap("overlay_schema:1506")
		if not course["towers"] is Array:
			LapSpy_overlay_schema.lap("overlay_schema:1507")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1508")
		for tower: Variant in course["towers"]:
			LapSpy_overlay_schema.lap("overlay_schema:1509")
			if not tower is Dictionary:
				LapSpy_overlay_schema.lap("overlay_schema:1510")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:1511")
			var tower_row: Dictionary = tower
			LapSpy_overlay_schema.lap("overlay_schema:1512")
			for key: Variant in tower_row:
				LapSpy_overlay_schema.lap("overlay_schema:1513")
				if not str(key) in ["at", "reason"]:
					LapSpy_overlay_schema.lap("overlay_schema:1514")
					return false
			LapSpy_overlay_schema.lap("overlay_schema:1515")
			if not tower_row.get("at") is Array or (tower_row["at"] as Array).size() != 2 or not finite_number(tower_row["at"][0]) or not finite_number(tower_row["at"][1]):
				LapSpy_overlay_schema.lap("overlay_schema:1516")
				return false
			LapSpy_overlay_schema.lap("overlay_schema:1517")
			if not tower_row.get("reason") is String or (tower_row["reason"] as String).strip_edges().is_empty():
				LapSpy_overlay_schema.lap("overlay_schema:1518")
				return false
	LapSpy_overlay_schema.lap("overlay_schema:1519")
	return true

static func ring_turning(chains: Array) -> float:
	LapSpy_overlay_schema.lap("overlay_schema:1522")
	var walk: Array = []
	LapSpy_overlay_schema.lap("overlay_schema:1523")
	for chain: Array in chains:
		LapSpy_overlay_schema.lap("overlay_schema:1524")
		walk.append_array(chain)
	LapSpy_overlay_schema.lap("overlay_schema:1525")
	var around: float = 0.0
	LapSpy_overlay_schema.lap("overlay_schema:1526")
	for index: int in range(walk.size()):
		LapSpy_overlay_schema.lap("overlay_schema:1527")
		var a: Array = walk[index]
		LapSpy_overlay_schema.lap("overlay_schema:1528")
		var b: Array = walk[(index + 1) % walk.size()]
		LapSpy_overlay_schema.lap("overlay_schema:1529")
		around += float(a[0]) * float(b[1]) - float(b[0]) * float(a[1])
	LapSpy_overlay_schema.lap("overlay_schema:1530")
	return around

static func valid_wall_fields(entry: Dictionary) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1533")
	var kind: String = str(entry["kind"])
	LapSpy_overlay_schema.lap("overlay_schema:1534")
	if kind == "open" or (kind == "stone" and not entry.has("assembly")):
		LapSpy_overlay_schema.lap("overlay_schema:1535")
		return not entry.has("assembly") and not entry.has("beyond")
	LapSpy_overlay_schema.lap("overlay_schema:1536")
	if not entry.get("assembly") is String or (entry["assembly"] as String).is_empty():
		LapSpy_overlay_schema.lap("overlay_schema:1537")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1538")
	return not entry.has("beyond") or kind == "palisade" and SpaceIds.names_space(entry["beyond"])

static func ring_same_point(a: Array, b: Array) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1541")
	return absf(float(a[0]) - float(b[0])) <= RING_EPS and absf(float(a[1]) - float(b[1])) <= RING_EPS

static func ring_axis_side(a: Array, b: Array) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1544")
	return (absf(float(a[0]) - float(b[0])) <= RING_EPS) != (absf(float(a[1]) - float(b[1])) <= RING_EPS)

const HILL_COURSE_WIDTH := Vector2(1.6, 8.0)

static func valid_hill_course(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1549")
	if not value is Dictionary:
		LapSpy_overlay_schema.lap("overlay_schema:1550")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1551")
	var course: Dictionary = value
	LapSpy_overlay_schema.lap("overlay_schema:1552")
	for key: Variant in course:
		LapSpy_overlay_schema.lap("overlay_schema:1553")
		if not str(key) in ["points", "width", "stairs"]:
			LapSpy_overlay_schema.lap("overlay_schema:1554")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1555")
	if not course.get("points") is Array or not course.get("stairs", []) is Array or not finite_number(course.get("width")):
		LapSpy_overlay_schema.lap("overlay_schema:1556")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1557")
	var points: Array = course["points"]
	LapSpy_overlay_schema.lap("overlay_schema:1558")
	if points.size() < 2 or float(course["width"]) < HILL_COURSE_WIDTH.x or float(course["width"]) > HILL_COURSE_WIDTH.y:
		LapSpy_overlay_schema.lap("overlay_schema:1559")
		return false
	LapSpy_overlay_schema.lap("overlay_schema:1560")
	for i: int in points.size():
		LapSpy_overlay_schema.lap("overlay_schema:1561")
		if not points[i] is Array or (points[i] as Array).size() != 2 or not finite_number(points[i][0]) or not finite_number(points[i][1]):
			LapSpy_overlay_schema.lap("overlay_schema:1562")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1563")
		if i > 0 and points[i] == points[i - 1]:
			LapSpy_overlay_schema.lap("overlay_schema:1564")
			return false
	LapSpy_overlay_schema.lap("overlay_schema:1565")
	var last: float = -1.0
	LapSpy_overlay_schema.lap("overlay_schema:1566")
	for at: Variant in course.get("stairs", []):
		LapSpy_overlay_schema.lap("overlay_schema:1567")
		if not finite_number(at) or float(at) != floorf(float(at)) or float(at) <= last or float(at) >= points.size() - 1:
			LapSpy_overlay_schema.lap("overlay_schema:1568")
			return false
		LapSpy_overlay_schema.lap("overlay_schema:1569")
		last = float(at)
	LapSpy_overlay_schema.lap("overlay_schema:1570")
	return true

static func finite_number(value: Variant) -> bool:
	LapSpy_overlay_schema.lap("overlay_schema:1573")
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
	LapSpy_overlay_schema.lap("overlay_schema:1586")
	for key: String in patch:
		LapSpy_overlay_schema.lap("overlay_schema:1587")
		var kind: String = str(FOUND_SPACE_FIELDS.get(key, SPACE_FIELDS.get(key, "")))
		LapSpy_overlay_schema.lap("overlay_schema:1588")
		if kind.is_empty():
			LapSpy_overlay_schema.lap("overlay_schema:1589")
			return "Unknown field '%s'" % key
		LapSpy_overlay_schema.lap("overlay_schema:1590")
		var valid: bool = false
		LapSpy_overlay_schema.lap("overlay_schema:1591")
		match kind:
			"texts":
				LapSpy_overlay_schema.lap("overlay_schema:1593")
				valid = patch[key] is Array and (patch[key] as Array).all(func(item: Variant) -> bool: return item is String)
			"bool":
				LapSpy_overlay_schema.lap("overlay_schema:1595")
				valid = patch[key] is bool
			"list":
				LapSpy_overlay_schema.lap("overlay_schema:1597")
				valid = patch[key] is Array
			"object":
				LapSpy_overlay_schema.lap("overlay_schema:1599")
				valid = patch[key] is Dictionary
			"number":
				LapSpy_overlay_schema.lap("overlay_schema:1601")
				valid = finite_number(patch[key])
			_:
				LapSpy_overlay_schema.lap("overlay_schema:1603")
				valid = valid_space_value(kind, patch[key])
		LapSpy_overlay_schema.lap("overlay_schema:1604")
		if not valid:
			LapSpy_overlay_schema.lap("overlay_schema:1605")
			return "Invalid value for '%s'" % key
	LapSpy_overlay_schema.lap("overlay_schema:1606")
	return ""

static func found_room_error(patch: Dictionary) -> String:
	LapSpy_overlay_schema.lap("overlay_schema:1609")
	for key: String in patch:
		LapSpy_overlay_schema.lap("overlay_schema:1610")
		if not key in FOUND_ROOM_FIELDS:
			LapSpy_overlay_schema.lap("overlay_schema:1611")
			return "Unknown field '%s'" % key
		LapSpy_overlay_schema.lap("overlay_schema:1612")
		if not patch[key] is Dictionary:
			LapSpy_overlay_schema.lap("overlay_schema:1613")
			return "Invalid value for '%s'" % key
	LapSpy_overlay_schema.lap("overlay_schema:1614")
	if patch.has("position"):
		LapSpy_overlay_schema.lap("overlay_schema:1615")
		var position: Dictionary = (patch["position"] as Dictionary).duplicate()
		LapSpy_overlay_schema.lap("overlay_schema:1616")
		if str(position.get("origin", "rule")) != "rule" or not position.get("rule", "") is String:
			LapSpy_overlay_schema.lap("overlay_schema:1617")
			return "Invalid value for 'position'"
		LapSpy_overlay_schema.lap("overlay_schema:1618")
		position.erase("origin")
		LapSpy_overlay_schema.lap("overlay_schema:1619")
		position.erase("rule")
		LapSpy_overlay_schema.lap("overlay_schema:1620")
		if not valid_position(position):
			LapSpy_overlay_schema.lap("overlay_schema:1621")
			return "Invalid value for 'position'"
	LapSpy_overlay_schema.lap("overlay_schema:1622")
	return ""
