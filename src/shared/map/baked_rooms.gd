class_name BakedRooms
extends RefCounted
const LapSpy_baked_rooms = preload("res://tools/lap_spy.gd")

const NAME: String = BakeFolder.ROOMS
const HELD: StringName = &"baked_rooms"
const SIDES: Array[String] = ["west", "north", "east", "south"]
const OFFSETS: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0)]
const OPEN: String = "open"
const ROOFED: String = "roofed"
const UNDERGROUND: String = "underground"
const WHOLE: String = "whole"
const VESSEL: String = "vessel"
const TIMBER: String = "timber"
const ROUGH: String = "rough"
const EARTH: String = "earth"
const CANVAS: String = "canvas"
const LEATHER: String = "leather"
const LOGS: String = "logs"
const PIECE_LOOKS: Array[String] = [TIMBER, ROUGH, EARTH, CANVAS, LEATHER, LOGS]
const COURSE_WET: Array[int] = [4, 5, 6]
const FOUR_ZERO: Array = [0.0, 0.0, 0.0, 0.0]
const TABLE: String = "rooms"
const EXITS: String = "exits"
const KEPT: int = 4096

var rows: WorldRows = null
var refused: String = ""
var _unbaked_told: bool = false

static func of(catalogue: MapCatalogue) -> BakedRooms:
	LapSpy_baked_rooms.lap("baked_rooms:31")
	if catalogue == null:
		LapSpy_baked_rooms.lap("baked_rooms:32")
		return null
	LapSpy_baked_rooms.lap("baked_rooms:33")
	if not catalogue.has_meta(HELD):
		LapSpy_baked_rooms.lap("baked_rooms:34")
		var made := BakedRooms.new()
		LapSpy_baked_rooms.lap("baked_rooms:35")
		var path: String = MapBake.in_map(catalogue, NAME)
		LapSpy_baked_rooms.lap("baked_rooms:36")
		if WorldPack.exists(path):
			LapSpy_baked_rooms.lap("baked_rooms:37")
			made.read(WorldPack.twin_of(path))
		LapSpy_baked_rooms.lap("baked_rooms:38")
		hold(catalogue, made)
	LapSpy_baked_rooms.lap("baked_rooms:39")
	var kept: Object = catalogue.get_meta(HELD)
	LapSpy_baked_rooms.lap("baked_rooms:40")
	return kept as BakedRooms

static func install(catalogue: MapCatalogue, table: WorldRows) -> BakedRooms:
	LapSpy_baked_rooms.lap("baked_rooms:43")
	var made := BakedRooms.new()
	LapSpy_baked_rooms.lap("baked_rooms:44")
	made.take(table)
	LapSpy_baked_rooms.lap("baked_rooms:45")
	hold(catalogue, made)
	LapSpy_baked_rooms.lap("baked_rooms:46")
	return made

static func hold(catalogue: MapCatalogue, made: BakedRooms) -> void:
	LapSpy_baked_rooms.lap("baked_rooms:49")
	catalogue.set_meta(HELD, made)

func read(file_path: String) -> void:
	LapSpy_baked_rooms.lap("baked_rooms:52")
	var table: WorldRows = WorldRows.read(file_path, "", true)
	LapSpy_baked_rooms.lap("baked_rooms:53")
	if table.error.is_empty():
		LapSpy_baked_rooms.lap("baked_rooms:54")
		take(table)
	else:
		LapSpy_baked_rooms.lap("baked_rooms:56")
		refused = table.error
		LapSpy_baked_rooms.lap("baked_rooms:57")
		push_error(refused)

func take(table: WorldRows) -> void:
	LapSpy_baked_rooms.lap("baked_rooms:60")
	rows = table
	LapSpy_baked_rooms.lap("baked_rooms:61")
	if rows != null:
		LapSpy_baked_rooms.lap("baked_rooms:62")
		rows.keep(TABLE, KEPT)

static func holds(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:65")
	var held: BakedRooms = of(catalogue)
	LapSpy_baked_rooms.lap("baked_rooms:66")
	return held != null and held.rows != null and held.rows.has(TABLE, id)

func look(id: String) -> Dictionary:
	LapSpy_baked_rooms.lap("baked_rooms:69")
	return TypedRead.dict_of(rows.value(TABLE, id, "look")) if rows != null else {}

static func looks(catalogue: MapCatalogue) -> Callable:
	LapSpy_baked_rooms.lap("baked_rooms:72")
	var held: BakedRooms = of(catalogue)
	LapSpy_baked_rooms.lap("baked_rooms:73")
	return held.look if held != null and held.rows != null else Callable()

func baked(catalogue: MapCatalogue) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:76")
	if rows != null:
		LapSpy_baked_rooms.lap("baked_rooms:77")
		return true
	LapSpy_baked_rooms.lap("baked_rooms:78")
	if not _unbaked_told and not catalogue.room_table.is_empty():
		LapSpy_baked_rooms.lap("baked_rooms:79")
		_unbaked_told = true
		LapSpy_baked_rooms.lap("baked_rooms:80")
		push_error("BakedRooms: the map holds no baked room rows (rooms.json.gz): run the bake (a made-up map: BakedFixture.rooms()); every room fact answers its type's empty value")
	LapSpy_baked_rooms.lap("baked_rooms:81")
	return false

static func value(catalogue: MapCatalogue, id: String, key: String) -> Variant:
	LapSpy_baked_rooms.lap("baked_rooms:84")
	var held: BakedRooms = of(catalogue)
	LapSpy_baked_rooms.lap("baked_rooms:85")
	return held.rows.value(TABLE, id, key) if held != null and held.baked(catalogue) else null

static func exit_value(catalogue: MapCatalogue, id: String, direction: String, key: String) -> Variant:
	LapSpy_baked_rooms.lap("baked_rooms:88")
	var held: BakedRooms = of(catalogue)
	LapSpy_baked_rooms.lap("baked_rooms:89")
	return held.rows.nested_value(TABLE, id, EXITS, direction, key) if held != null and held.baked(catalogue) else null

static func indoor(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:92")
	return flag(catalogue, id, "indoor")

static func sky(catalogue: MapCatalogue, id: String) -> String:
	LapSpy_baked_rooms.lap("baked_rooms:95")
	return word(catalogue, id, "sky")

static func look_sky(catalogue: MapCatalogue, id: String) -> String:
	LapSpy_baked_rooms.lap("baked_rooms:98")
	return word(catalogue, id, "look_sky")

static func roof_state(catalogue: MapCatalogue, id: String) -> String:
	LapSpy_baked_rooms.lap("baked_rooms:101")
	var held: BakedRooms = of(catalogue)
	LapSpy_baked_rooms.lap("baked_rooms:102")
	if held == null or not held.baked(catalogue) or not held.rows.knows(TABLE, "roof_state"):
		LapSpy_baked_rooms.lap("baked_rooms:103")
		return ""
	LapSpy_baked_rooms.lap("baked_rooms:104")
	return word(catalogue, id, "roof_state")

static func roof_open_side(catalogue: MapCatalogue, id: String) -> String:
	LapSpy_baked_rooms.lap("baked_rooms:107")
	var held: BakedRooms = of(catalogue)
	LapSpy_baked_rooms.lap("baked_rooms:108")
	if held == null or not held.baked(catalogue) or not held.rows.knows(TABLE, "roof_open_side"):
		LapSpy_baked_rooms.lap("baked_rooms:109")
		return ""
	LapSpy_baked_rooms.lap("baked_rooms:110")
	return word(catalogue, id, "roof_open_side")

static func deathtrap(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:113")
	return flag(catalogue, id, "deathtrap")

static func maze(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:116")
	return flag(catalogue, id, "maze")

static func built(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:119")
	return flag(catalogue, id, "built")

static func kit(catalogue: MapCatalogue, id: String) -> Dictionary:
	LapSpy_baked_rooms.lap("baked_rooms:122")
	return {"kit": word(catalogue, id, "kit"), "roofed": flag(catalogue, id, "kit_roofed")}

static func visible(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:125")
	return exit_flag(catalogue, id, direction, "visible")

static func exit_word(catalogue: MapCatalogue, id: String, direction: String, key: String) -> String:
	LapSpy_baked_rooms.lap("baked_rooms:128")
	return TypedRead.text_of(exit_value(catalogue, id, direction, key))

static func exit_flag(catalogue: MapCatalogue, id: String, direction: String, key: String) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:131")
	return TypedRead.flag_of(exit_value(catalogue, id, direction, key))

static func exit_record(catalogue: MapCatalogue, id: String, direction: String, key: String) -> Dictionary:
	LapSpy_baked_rooms.lap("baked_rooms:134")
	return TypedRead.dict_of(exit_value(catalogue, id, direction, key))

static func opposite(direction: String) -> String:
	LapSpy_baked_rooms.lap("baked_rooms:137")
	return {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}.get(direction, "")

static func flag(catalogue: MapCatalogue, id: String, key: String) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:140")
	return TypedRead.flag_of(value(catalogue, id, key))

static func word(catalogue: MapCatalogue, id: String, key: String) -> String:
	LapSpy_baked_rooms.lap("baked_rooms:143")
	return TypedRead.text_of(value(catalogue, id, key))

static func water_terrain(catalogue: MapCatalogue, id: String, fallback: String = "") -> String:
	LapSpy_baked_rooms.lap("baked_rooms:146")
	var own: String = catalogue.field(id, "terrain", fallback)
	LapSpy_baked_rooms.lap("baked_rooms:147")
	var laid: String = word(catalogue, id, "floor_terrain")
	LapSpy_baked_rooms.lap("baked_rooms:148")
	if laid in Vocab.terrain("water"):
		LapSpy_baked_rooms.lap("baked_rooms:149")
		return laid
	LapSpy_baked_rooms.lap("baked_rooms:150")
	if own != "CITY" and not own in Vocab.terrain("water"):
		LapSpy_baked_rooms.lap("baked_rooms:151")
		return own
	LapSpy_baked_rooms.lap("baked_rooms:152")
	var natural: String = word(catalogue, id, "natural_terrain")
	LapSpy_baked_rooms.lap("baked_rooms:153")
	return own if natural.is_empty() else natural

static func number(catalogue: MapCatalogue, id: String, key: String) -> float:
	LapSpy_baked_rooms.lap("baked_rooms:156")
	return TypedRead.num_of(value(catalogue, id, key))

static func whole(catalogue: MapCatalogue, id: String, key: String) -> int:
	LapSpy_baked_rooms.lap("baked_rooms:159")
	return TypedRead.int_val(value(catalogue, id, key))

static func items(catalogue: MapCatalogue, id: String, key: String) -> Array:
	LapSpy_baked_rooms.lap("baked_rooms:162")
	return TypedRead.arr_of(value(catalogue, id, key))

static func record(catalogue: MapCatalogue, id: String, key: String) -> Dictionary:
	LapSpy_baked_rooms.lap("baked_rooms:165")
	return TypedRead.dict_of(value(catalogue, id, key))

static func ids(catalogue: MapCatalogue, id: String, key: String) -> Array[String]:
	LapSpy_baked_rooms.lap("baked_rooms:168")
	var out: Array[String] = []
	LapSpy_baked_rooms.lap("baked_rooms:169")
	for item: Variant in TypedRead.arr_of(value(catalogue, id, key)):
		LapSpy_baked_rooms.lap("baked_rooms:170")
		out.append(str(item))
	LapSpy_baked_rooms.lap("baked_rooms:171")
	return out

static func vector(catalogue: MapCatalogue, id: String, key: String) -> Vector4:
	LapSpy_baked_rooms.lap("baked_rooms:174")
	var held: Array = four(catalogue, id, key)
	LapSpy_baked_rooms.lap("baked_rooms:175")
	return Vector4(TypedRead.num_of(held[0]), TypedRead.num_of(held[1]), TypedRead.num_of(held[2]), TypedRead.num_of(held[3]))

static func four(catalogue: MapCatalogue, id: String, key: String) -> Array:
	LapSpy_baked_rooms.lap("baked_rooms:178")
	var held: Array = TypedRead.arr_of(value(catalogue, id, key))
	LapSpy_baked_rooms.lap("baked_rooms:179")
	return held if held.size() == 4 else FOUR_ZERO

static func on_side(catalogue: MapCatalogue, id: String, key: String, side: int) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:182")
	return TypedRead.flag_of(four(catalogue, id, key)[side])

static func sides(catalogue: MapCatalogue, id: String, key: String) -> Array[int]:
	LapSpy_baked_rooms.lap("baked_rooms:185")
	var out: Array[int] = []
	LapSpy_baked_rooms.lap("baked_rooms:186")
	for item: Variant in TypedRead.arr_of(value(catalogue, id, key)):
		LapSpy_baked_rooms.lap("baked_rooms:187")
		out.append(TypedRead.int_val(item))
	LapSpy_baked_rooms.lap("baked_rooms:188")
	return out

static func kinds(catalogue: MapCatalogue, id: String, key: String) -> PackedInt32Array:
	LapSpy_baked_rooms.lap("baked_rooms:191")
	var out := PackedInt32Array()
	LapSpy_baked_rooms.lap("baked_rooms:192")
	for item: Variant in TypedRead.arr_of(value(catalogue, id, key)):
		LapSpy_baked_rooms.lap("baked_rooms:193")
		out.append(TypedRead.int_val(item))
	LapSpy_baked_rooms.lap("baked_rooms:194")
	return out

static func marks(catalogue: MapCatalogue, id: String) -> Dictionary[String, bool]:
	LapSpy_baked_rooms.lap("baked_rooms:197")
	var out: Dictionary[String, bool] = {}
	LapSpy_baked_rooms.lap("baked_rooms:198")
	for other: String in ids(catalogue, id, "mark_rooms"):
		LapSpy_baked_rooms.lap("baked_rooms:199")
		out[other] = true
	LapSpy_baked_rooms.lap("baked_rooms:200")
	return out

static func water_bank_shown(catalogue: MapCatalogue, water: String, water_open: bool, land: String, land_open: bool) -> bool:
	LapSpy_baked_rooms.lap("baked_rooms:203")
	return not water_open and land_open and flag(catalogue, water, "watery") and not flag(catalogue, land, "watery")

static func tint(catalogue: MapCatalogue, id: String, key: String) -> Color:
	LapSpy_baked_rooms.lap("baked_rooms:206")
	var held: Array = four(catalogue, id, key)
	LapSpy_baked_rooms.lap("baked_rooms:207")
	return Color(TypedRead.num_of(held[0]), TypedRead.num_of(held[1]), TypedRead.num_of(held[2]), TypedRead.num_of(held[3]))

static func canopy(catalogue: MapCatalogue, id: String) -> StringName:
	LapSpy_baked_rooms.lap("baked_rooms:210")
	return StringName(word(catalogue, id, "canopy"))

static func cave_masonry(catalogue: MapCatalogue, id: String, side: int, across: Variant = null) -> String:
	LapSpy_baked_rooms.lap("baked_rooms:213")
	var own: String = word(catalogue, id, "rock")
	LapSpy_baked_rooms.lap("baked_rooms:214")
	if not own.is_empty():
		LapSpy_baked_rooms.lap("baked_rooms:215")
		return own
	LapSpy_baked_rooms.lap("baked_rooms:216")
	for neighbor: Variant in (across if across is Array else catalogue.layout.beside(id, side)):
		LapSpy_baked_rooms.lap("baked_rooms:217")
		var theirs: String = word(catalogue, str(neighbor), "rock")
		LapSpy_baked_rooms.lap("baked_rooms:218")
		if not theirs.is_empty():
			LapSpy_baked_rooms.lap("baked_rooms:219")
			return theirs
	LapSpy_baked_rooms.lap("baked_rooms:220")
	return ""

static func side_secrets(catalogue: MapCatalogue, id: String, side: int) -> Array:
	LapSpy_baked_rooms.lap("baked_rooms:223")
	var held: Dictionary = record(catalogue, id, "sides")
	LapSpy_baked_rooms.lap("baked_rooms:224")
	return [] if held.is_empty() else TypedRead.arr_of(TypedRead.arr(held, "secrets")[side])

static func all_side_facts(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	LapSpy_baked_rooms.lap("baked_rooms:227")
	return side_facts(catalogue, id, [true, true, true, true])

static func side_facts(catalogue: MapCatalogue, id: String, known: Array[bool]) -> Array[Dictionary]:
	LapSpy_baked_rooms.lap("baked_rooms:230")
	var layout: MapLayout = catalogue.layout
	LapSpy_baked_rooms.lap("baked_rooms:231")
	var held: Dictionary = record(catalogue, id, "sides")
	LapSpy_baked_rooms.lap("baked_rooms:232")
	var lists: Array = []
	LapSpy_baked_rooms.lap("baked_rooms:233")
	for side: int in range(4):
		LapSpy_baked_rooms.lap("baked_rooms:234")
		lists.append(layout.beside(id, side))
	LapSpy_baked_rooms.lap("baked_rooms:235")
	var facts: Array[Dictionary] = []
	LapSpy_baked_rooms.lap("baked_rooms:236")
	for side: int in range(4):
		LapSpy_baked_rooms.lap("baked_rooms:237")
		var pick: Dictionary = {}
		LapSpy_baked_rooms.lap("baked_rooms:238")
		if not held.is_empty():
			LapSpy_baked_rooms.lap("baked_rooms:239")
			pick = TypedRead.dict_of(TypedRead.arr(held, "found" if known[side] else "hidden")[side])
		LapSpy_baked_rooms.lap("baked_rooms:240")
		var targets: Array = TypedRead.arr(pick, "targets")
		LapSpy_baked_rooms.lap("baked_rooms:241")
		var span: Vector2 = RoomSpots.side_span(layout.rect_of(id), side)
		LapSpy_baked_rooms.lap("baked_rooms:242")
		var along: float = TypedRead.num(pick, "along", (span.x + span.y) * 0.5)
		LapSpy_baked_rooms.lap("baked_rooms:243")
		facts.append({"beside": lists[side], "lists": lists, "targets": targets, "partner": TypedRead.text(pick, "partner"),
			"along": along, "toward": RoomSpots.toward_at(layout, id, side, along)})
	LapSpy_baked_rooms.lap("baked_rooms:245")
	return facts
