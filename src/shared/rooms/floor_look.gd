class_name FloorLook
extends RefCounted

const FLOOR_KINDS_PATH: String = "res://data/floor_kinds.json"
const CULTURE_FLOORS_PATH: String = "res://data/culture_floors.json"
const WEATHERED: String = "weathered"
const FLOOR_KIND: String = "floor_kind"
const SMOOTH_ROCK: String = "smooth_rock"
const CULTURE_FLOOR: String = "culture_floor"

static func weathered(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue != null and catalogue.layout != null and catalogue.room_table.has(id) and BakedRooms.sky(catalogue, id) == BakedRooms.OPEN \
		and not BakedRooms.flag(catalogue, id, "bridge") and not BakedRooms.flag(catalogue, id, "aloft")

static func kind_of_floor(floor: String) -> int:
	return TypedRead.int_of(TypedRead.dict(TypedRead.dict_of(JsonFile.cached(FLOOR_KINDS_PATH)), "kinds"), floor)

static func street_kind(room_floor: RoomFloor, patch: Dictionary, drawn_terrain: int) -> int:
	if room_floor.sky != BakedRooms.OPEN or room_floor.terrain != "CITY" or drawn_terrain != GroundKinds.TYPES["CITY"]:
		return 0
	return kind_of_floor(str(patch.get("street_floor", "")))

static func kind_of(room_floor: RoomFloor, patch: Dictionary, floor_name: String, drawn_terrain: int) -> int:
	if not floor_name.is_empty():
		return kind_of_floor(floor_name)
	return street_kind(room_floor, patch, drawn_terrain)

static func culture_table() -> Dictionary:
	return TypedRead.dict_of(JsonFile.cached(CULTURE_FLOORS_PATH))

static func culture_row(culture: String, variant: String = "") -> Dictionary:
	var table: Dictionary = culture_table()
	var named: Dictionary = TypedRead.dict(table, "named")
	if named.has(variant):
		return named[variant] as Dictionary
	var rows: Dictionary = TypedRead.dict(TypedRead.dict(table, "looks"), culture)
	return TypedRead.dict(rows, variant) if rows.has(variant) else TypedRead.dict(rows, str(table.get("default", "common")))

static func culture_look_of(culture: String, variant: String = "") -> int:
	return int(culture_row(culture, variant).get("look", 0))

static func named_floors() -> Array:
	return TypedRead.dict(culture_table(), "named").keys()

static func culture_look(room_floor: RoomFloor, patch: Dictionary) -> int:
	var said: Variant = patch.get("materials")
	var variant: String = str((said as Dictionary).get("floor_look", "")) if said is Dictionary else ""
	return culture_look_of(RoomFloors.on_ground(room_floor.catalogue, room_floor.id, BakedRooms.word(room_floor.catalogue, room_floor.id, "culture")), variant)

static func culture_floor(room_floor: RoomFloor, patch: Dictionary, kind: int, drawn_terrain: int) -> int:
	if kind != 0 or drawn_terrain != GroundKinds.TYPES["CITY"]:
		return 0
	return culture_look(room_floor, patch)

static func smooth_rock(patch: Dictionary) -> bool:
	return TypedRead.text(TypedRead.dict(patch, "materials"), "floor_finish") == "smooth"

static func numbers_of(room_floor: RoomFloor, floor_name: String, drawn_terrain: int) -> Dictionary:
	var out: Dictionary = {}
	if weathered(room_floor.catalogue, room_floor.id):
		out[WEATHERED] = true
	var patch: Dictionary = room_floor.overlay.resolve(room_floor.catalogue, room_floor.id) if room_floor.overlay != null else {}
	var kind: int = kind_of(room_floor, patch, floor_name, drawn_terrain)
	if kind != 0:
		out[FLOOR_KIND] = kind
	if floor_name == "rock" and smooth_rock(patch):
		out[SMOOTH_ROCK] = true
	var look: int = culture_floor(room_floor, patch, kind, drawn_terrain)
	if look != 0:
		out[CULTURE_FLOOR] = look
	return out
