class_name BakedRooms
extends RefCounted

const NAME: String = "rooms.json.gz"
const HELD: StringName = &"baked_rooms"
const SIDES: Array[String] = ["west", "north", "east", "south"]
const OFFSETS: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0)]
const OPEN: String = "open"
const ROOFED: String = "roofed"
const UNDERGROUND: String = "underground"
const VESSEL: String = "vessel"
const TIMBER: String = "timber"
const ROUGH: String = "rough"
const EARTH: String = "earth"
const CANVAS: String = "canvas"
const LEATHER: String = "leather"
const PIECE_LOOKS: Array[String] = [TIMBER, ROUGH, EARTH, CANVAS, LEATHER]
const COURSE_WET: Array[int] = [4, 5, 6]
const FOUR_FALSE: Array = [false, false, false, false]
const FOUR_ZERO: Array = [0.0, 0.0, 0.0, 0.0]
const PLAIN: Dictionary = {"look": {}, "masonry": "natural", "cave": false, "floor_terrain": "FIELD", "natural_terrain": "", "indoor": false, "sky": OPEN, "look_sky": OPEN, "deathtrap": false, "built": false, "house_inside": false,
	"kit": "", "kit_roofed": false, "exits": {}, "closed": "", "wall_top": false, "earth_wall_top": false, "watch_platform": false,
	"wharf": false, "waterfront": {}, "waterfront_deck": {}, "inside_landing": {}, "quay_sides": [], "natural_city": false,
	"roofed_city": false, "street_like": false, "many_buildings": false, "over_lava": false, "over_water": false, "water_kind": "",
	"water_kinds": FOUR_ZERO, "water_edges": FOUR_ZERO, "water_beside": FOUR_ZERO, "keepers": [], "services": [], "guild": "",
	"text": "", "biome_density": 0.0, "natural_ground": false, "encloses": false, "stops_eave": false, "mark_rooms": [],
	"path_rooms": [], "course_kinds": [], "waded": false, "pool": FOUR_ZERO, "roads": {}, "sea_cliff": FOUR_FALSE, "sea_edge": FOUR_FALSE,
	"stated": FOUR_FALSE, "climb": FOUR_FALSE, "inlaid": FOUR_FALSE, "maze": false, "watery": false, "shire": false,
	"wall_look": "", "wall_tint": [1.0, 1.0, 1.0, 1.0], "tint_by_culture": false, "culture_tint": [1.0, 1.0, 1.0, 1.0],
	"aloft": false, "canopy": "", "gnarled": false, "one_tree": false, "culture": "", "read_culture": "", "people": "", "people_by": "",
	"house_model": "", "smial": false, "home": false, "open_water": false, "sea_words": 0, "spiral": false, "rock": "", "ceiling_art": false, "edge_styles": [[], [], [], []], "sides": {}}
const NO_EXIT: Dictionary = {"visible": false, "secret": false, "seamless": false, "delayed": false, "label": "", "door_name": "",
	"target": "", "tied": false, "manner": "", "climb_way": "", "into_noride": false, "far_end": "", "road": {}, "flag_words": [],
	"targets": [], "one_way": {}, "back_unmapped": {}, "said": {}, "shifting": false, "way": {}, "derived_kind": "stairs"}

var rooms: Dictionary = {}

static func of(catalogue: MapCatalogue) -> BakedRooms:
	if catalogue == null:
		return null
	if not catalogue.has_meta(HELD):
		var made := BakedRooms.new()
		var parsed: Variant = WorldPack.cached(BakeFolder.named(NAME))
		if parsed is Dictionary:
			made.rooms = (parsed as Dictionary).get("rooms", {})
		hold(catalogue, made)
	return catalogue.get_meta(HELD) as BakedRooms

static func install(catalogue: MapCatalogue, table: Dictionary) -> BakedRooms:
	var made := BakedRooms.new()
	made.rooms = table.get("rooms", {})
	hold(catalogue, made)
	return made

static func hold(catalogue: MapCatalogue, made: BakedRooms) -> void:
	var hidden: Dictionary = {}
	for id: Variant in made.rooms:
		var exits: Dictionary = (made.rooms[id] as Dictionary).get("exits", {})
		for direction: Variant in exits:
			if bool((exits[direction] as Dictionary).get("secret", false)):
				if not hidden.has(id):
					hidden[id] = {}
				hidden[id][direction] = true
	catalogue.discovery.hidden = hidden
	catalogue.set_meta(HELD, made)

static func looks(catalogue: MapCatalogue) -> Dictionary:
	var made: Dictionary = {}
	for key: Variant in catalogue.rooms:
		made[str(key)] = record(catalogue, str(key), "look")
	return made

static func room(catalogue: MapCatalogue, id: String) -> Dictionary:
	var held: BakedRooms = of(catalogue)
	return held.rooms.get(id, PLAIN) if held != null else PLAIN

static func exit(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	return (room(catalogue, id)["exits"] as Dictionary).get(direction, NO_EXIT)

static func indoor(catalogue: MapCatalogue, id: String) -> bool:
	return bool(room(catalogue, id)["indoor"])

static func sky(catalogue: MapCatalogue, id: String) -> String:
	return str(room(catalogue, id)["sky"])

static func look_sky(catalogue: MapCatalogue, id: String) -> String:
	return str(room(catalogue, id)["look_sky"])

static func deathtrap(catalogue: MapCatalogue, id: String) -> bool:
	return bool(room(catalogue, id)["deathtrap"])

static func maze(catalogue: MapCatalogue, id: String) -> bool:
	return flag(catalogue, id, "maze")

static func built(catalogue: MapCatalogue, id: String) -> bool:
	return bool(room(catalogue, id)["built"])

static func house_inside(catalogue: MapCatalogue, ids: Array) -> bool:
	for id: Variant in ids:
		if bool(room(catalogue, str(id))["house_inside"]):
			return true
	return false

static func kit(catalogue: MapCatalogue, id: String) -> Dictionary:
	var held: Dictionary = room(catalogue, id)
	return {"kit": str(held["kit"]), "roofed": bool(held["kit_roofed"])}

static func visible(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return bool(exit(catalogue, id, direction)["visible"])

static func secret(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return bool(exit(catalogue, id, direction)["secret"])

static func seamless(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return bool(exit(catalogue, id, direction)["seamless"])

static func delayed(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return bool(exit(catalogue, id, direction)["delayed"])

static func label(catalogue: MapCatalogue, id: String, direction: String) -> String:
	return str(exit(catalogue, id, direction)["label"])

static func shown(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return visible(catalogue, id, direction) and not catalogue.discovery.secret_unknown(catalogue, id, direction)

static func opposite(direction: String) -> String:
	return {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}.get(direction, "")

static func secret_known(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return secret(catalogue, id, direction) and not catalogue.discovery.secret_unknown(catalogue, id, direction)

static func value(catalogue: MapCatalogue, id: String, key: String) -> Variant:
	return room(catalogue, id).get(key, PLAIN[key])

static func flag(catalogue: MapCatalogue, id: String, key: String) -> bool:
	return bool(value(catalogue, id, key))

static func word(catalogue: MapCatalogue, id: String, key: String) -> String:
	return str(value(catalogue, id, key))

static func record(catalogue: MapCatalogue, id: String, key: String) -> Dictionary:
	return value(catalogue, id, key) as Dictionary

static func ids(catalogue: MapCatalogue, id: String, key: String) -> Array[String]:
	var out: Array[String] = []
	for item: Variant in value(catalogue, id, key) as Array:
		out.append(str(item))
	return out

static func vector(catalogue: MapCatalogue, id: String, key: String) -> Vector4:
	var held: Array = value(catalogue, id, key) as Array
	return Vector4(float(held[0]), float(held[1]), float(held[2]), float(held[3]))

static func on_side(catalogue: MapCatalogue, id: String, key: String, side: int) -> bool:
	return bool((value(catalogue, id, key) as Array)[side])

static func exit_value(catalogue: MapCatalogue, id: String, direction: String, key: String) -> Variant:
	return exit(catalogue, id, direction).get(key, NO_EXIT[key])

static func target(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if catalogue.discovery.secret_unknown(catalogue, id, direction):
		return ""
	return str(exit_value(catalogue, id, direction, "target"))

static func door_name(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if catalogue.discovery.secret_unknown(catalogue, id, direction):
		return ""
	return str(exit_value(catalogue, id, direction, "door_name"))

static func road(catalogue: MapCatalogue, id: String, direction: String, whole: bool = false) -> Dictionary:
	if not whole and catalogue.discovery.secret_unknown(catalogue, id, direction):
		return {}
	return exit_value(catalogue, id, direction, "road") as Dictionary

static func roads(catalogue: MapCatalogue, id: String) -> Dictionary:
	var out: Dictionary = {}
	var held: Dictionary = record(catalogue, id, "roads")
	for direction: Variant in held:
		if not catalogue.discovery.secret_unknown(catalogue, id, str(direction)):
			out[direction] = held[direction]
	return out

static func far_end(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if catalogue.discovery.secret_unknown(catalogue, id, direction):
		return ""
	return str(exit_value(catalogue, id, direction, "far_end"))

static func sides(catalogue: MapCatalogue, id: String, key: String) -> Array[int]:
	var out: Array[int] = []
	for item: Variant in value(catalogue, id, key) as Array:
		out.append(int(item))
	return out

static func kinds(catalogue: MapCatalogue, id: String, key: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for item: Variant in value(catalogue, id, key) as Array:
		out.append(int(item))
	return out

static func marks(catalogue: MapCatalogue, id: String) -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for other: String in ids(catalogue, id, "mark_rooms"):
		out[other] = true
	return out

static func named(catalogue: MapCatalogue, id: String, direction: String, entry: Dictionary) -> Dictionary:
	var name: String = door_name(catalogue, id, direction)
	if entry.is_empty() or not str(entry.get("door_name", "")).is_empty() or name.is_empty():
		return entry
	var copy: Dictionary = entry.duplicate()
	copy["door_name"] = name
	return copy

static func water_bank_shown(catalogue: MapCatalogue, water: String, water_open: bool, land: String, land_open: bool) -> bool:
	return not water_open and land_open and flag(catalogue, water, "watery") and not flag(catalogue, land, "watery")

static func tint(catalogue: MapCatalogue, id: String, key: String) -> Color:
	var held: Array = value(catalogue, id, key) as Array
	return Color(float(held[0]), float(held[1]), float(held[2]), float(held[3]))

static func canopy(catalogue: MapCatalogue, id: String) -> StringName:
	return StringName(word(catalogue, id, "canopy"))

static func gloom(catalogue: MapCatalogue, id: String) -> float:
	return Canopy.gloom_of(canopy(catalogue, id), catalogue.field(id, "light", "") == "DARK")

static func cave_masonry(catalogue: MapCatalogue, id: String, side: int, across: Variant = null) -> String:
	var own: String = word(catalogue, id, "rock")
	if not own.is_empty():
		return own
	for neighbor: Variant in (across if across is Array else catalogue.layout.beside(id, side)):
		var theirs: String = word(catalogue, str(neighbor), "rock")
		if not theirs.is_empty():
			return theirs
	return ""

static func side_facts(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var held: Dictionary = value(catalogue, id, "sides")
	var lists: Array = []
	for side: int in range(4):
		lists.append(layout.beside(id, side))
	var facts: Array[Dictionary] = []
	for side: int in range(4):
		var pick: Dictionary = {}
		if not held.is_empty():
			var known: bool = (held["secrets"][side] as Array).all(func(pair: Variant) -> bool:
				return catalogue.discovery == null or not catalogue.discovery.secret_unknown(catalogue, str(pair[0]), str(pair[1])))
			pick = held["found" if known else "hidden"][side]
		var targets: Array = pick.get("targets", [])
		var span: Vector2 = RoomSpots.side_span(layout.rect_of(id), side)
		var along: float = float(pick.get("along", (span.x + span.y) * 0.5))
		facts.append({"beside": lists[side], "lists": lists, "targets": targets, "partner": str(pick.get("partner", "")),
			"along": along, "toward": RoomSpots.toward_at(layout, id, side, along)})
	return facts
