class_name FloorLook
extends RefCounted
const LapSpy_floor_look = preload("res://tools/lap_spy.gd")

const FLOOR_KINDS_PATH: String = "res://data/floor_kinds.json"
const CULTURE_FLOORS_PATH: String = "res://data/culture_floors.json"
const WEATHERED: String = "weathered"
const FLOOR_KIND: String = "floor_kind"
const SMOOTH_ROCK: String = "smooth_rock"
const CULTURE_FLOOR: String = "culture_floor"

static func weathered(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_floor_look.lap("floor_look:12")
	return catalogue != null and catalogue.layout != null and catalogue.room_table.has(id) and BakedRooms.sky(catalogue, id) == BakedRooms.OPEN \
		and not BakedRooms.flag(catalogue, id, "bridge") and not BakedRooms.flag(catalogue, id, "aloft")

static func kind_of_floor(floor: String) -> int:
	LapSpy_floor_look.lap("floor_look:16")
	return TypedRead.int_of(TypedRead.dict(TypedRead.dict_of(JsonFile.cached(FLOOR_KINDS_PATH)), "kinds"), floor)

static func street_kind(room_floor: RoomFloor, patch: Dictionary, drawn_terrain: int) -> int:
	LapSpy_floor_look.lap("floor_look:19")
	if room_floor.sky != BakedRooms.OPEN or room_floor.terrain != "CITY" or drawn_terrain != GroundKinds.TYPES["CITY"]:
		LapSpy_floor_look.lap("floor_look:20")
		return 0
	LapSpy_floor_look.lap("floor_look:21")
	return kind_of_floor(str(patch.get("street_floor", "")))

static func kind_of(room_floor: RoomFloor, patch: Dictionary, floor_name: String, drawn_terrain: int) -> int:
	LapSpy_floor_look.lap("floor_look:24")
	if not floor_name.is_empty():
		LapSpy_floor_look.lap("floor_look:25")
		return kind_of_floor(floor_name)
	LapSpy_floor_look.lap("floor_look:26")
	return street_kind(room_floor, patch, drawn_terrain)

static func culture_table() -> Dictionary:
	LapSpy_floor_look.lap("floor_look:29")
	return TypedRead.dict_of(JsonFile.cached(CULTURE_FLOORS_PATH))

static func culture_row(culture: String, variant: String = "") -> Dictionary:
	LapSpy_floor_look.lap("floor_look:32")
	var table: Dictionary = culture_table()
	LapSpy_floor_look.lap("floor_look:33")
	var named: Dictionary = TypedRead.dict(table, "named")
	LapSpy_floor_look.lap("floor_look:34")
	if named.has(variant):
		LapSpy_floor_look.lap("floor_look:35")
		return named[variant] as Dictionary
	LapSpy_floor_look.lap("floor_look:36")
	var rows: Dictionary = TypedRead.dict(TypedRead.dict(table, "looks"), culture)
	LapSpy_floor_look.lap("floor_look:37")
	return TypedRead.dict(rows, variant) if rows.has(variant) else TypedRead.dict(rows, str(table.get("default", "common")))

static func culture_look_of(culture: String, variant: String = "") -> int:
	LapSpy_floor_look.lap("floor_look:40")
	return int(culture_row(culture, variant).get("look", 0))

static func named_floors() -> Array:
	LapSpy_floor_look.lap("floor_look:43")
	return TypedRead.dict(culture_table(), "named").keys()

static func culture_look(room_floor: RoomFloor, patch: Dictionary) -> int:
	LapSpy_floor_look.lap("floor_look:46")
	var said: Variant = patch.get("materials")
	LapSpy_floor_look.lap("floor_look:47")
	var variant: String = str((said as Dictionary).get("floor_look", "")) if said is Dictionary else ""
	LapSpy_floor_look.lap("floor_look:48")
	return culture_look_of(RoomFloors.on_ground(room_floor.catalogue, room_floor.id, BakedRooms.word(room_floor.catalogue, room_floor.id, "culture")), variant)

static func culture_floor(room_floor: RoomFloor, patch: Dictionary, kind: int, drawn_terrain: int) -> int:
	LapSpy_floor_look.lap("floor_look:51")
	if kind != 0 or drawn_terrain != GroundKinds.TYPES["CITY"]:
		LapSpy_floor_look.lap("floor_look:52")
		return 0
	LapSpy_floor_look.lap("floor_look:53")
	return culture_look(room_floor, patch)

static func smooth_rock(patch: Dictionary) -> bool:
	LapSpy_floor_look.lap("floor_look:56")
	return TypedRead.text(TypedRead.dict(patch, "materials"), "floor_finish") == "smooth"

static func numbers_of(room_floor: RoomFloor, floor_name: String, drawn_terrain: int) -> Dictionary:
	LapSpy_floor_look.lap("floor_look:59")
	var out: Dictionary = {}
	LapSpy_floor_look.lap("floor_look:60")
	if weathered(room_floor.catalogue, room_floor.id):
		LapSpy_floor_look.lap("floor_look:61")
		out[WEATHERED] = true
	LapSpy_floor_look.lap("floor_look:62")
	var patch: Dictionary = room_floor.overlay.resolve(room_floor.catalogue, room_floor.id) if room_floor.overlay != null else {}
	LapSpy_floor_look.lap("floor_look:63")
	var kind: int = kind_of(room_floor, patch, floor_name, drawn_terrain)
	LapSpy_floor_look.lap("floor_look:64")
	if kind != 0:
		LapSpy_floor_look.lap("floor_look:65")
		out[FLOOR_KIND] = kind
	LapSpy_floor_look.lap("floor_look:66")
	if floor_name == "rock" and smooth_rock(patch):
		LapSpy_floor_look.lap("floor_look:67")
		out[SMOOTH_ROCK] = true
	LapSpy_floor_look.lap("floor_look:68")
	var look: int = culture_floor(room_floor, patch, kind, drawn_terrain)
	LapSpy_floor_look.lap("floor_look:69")
	if look != 0:
		LapSpy_floor_look.lap("floor_look:70")
		out[CULTURE_FLOOR] = look
	LapSpy_floor_look.lap("floor_look:71")
	return out
