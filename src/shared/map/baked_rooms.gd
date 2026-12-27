class_name BakedRooms
extends RefCounted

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
	if catalogue == null:
		return null
	if not catalogue.has_meta(HELD):
		var made := BakedRooms.new()
		var path: String = MapBake.in_map(catalogue, NAME)
		if WorldPack.exists(path):
			made.read(WorldPack.twin_of(path))
		hold(catalogue, made)
	var kept: Object = catalogue.get_meta(HELD)
	return kept as BakedRooms

static func install(catalogue: MapCatalogue, table: WorldRows) -> BakedRooms:
	var made := BakedRooms.new()
	made.take(table)
	hold(catalogue, made)
	return made

static func hold(catalogue: MapCatalogue, made: BakedRooms) -> void:
	catalogue.set_meta(HELD, made)

func read(file_path: String) -> void:
	var table: WorldRows = WorldRows.read(file_path)
	if table.error.is_empty():
		take(table)
	else:
		refused = table.error
		push_error(refused)

func take(table: WorldRows) -> void:
	rows = table
	if rows != null:
		rows.keep(TABLE, KEPT)

static func holds(catalogue: MapCatalogue, id: String) -> bool:
	var held: BakedRooms = of(catalogue)
	return held != null and held.rows != null and held.rows.has(TABLE, id)

func look(id: String) -> Dictionary:
	return TypedRead.dict_of(rows.value(TABLE, id, "look")) if rows != null else {}

static func looks(catalogue: MapCatalogue) -> Callable:
	var held: BakedRooms = of(catalogue)
	return held.look if held != null and held.rows != null else Callable()

func baked(catalogue: MapCatalogue) -> bool:
	if rows != null:
		return true
	if not _unbaked_told and not catalogue.room_table.is_empty():
		_unbaked_told = true
		push_error("BakedRooms: the map holds no baked room rows (rooms.json.gz): run the bake (a made-up map: BakedFixture.rooms()); every room fact answers its type's empty value")
	return false

static func value(catalogue: MapCatalogue, id: String, key: String) -> Variant:
	var held: BakedRooms = of(catalogue)
	return held.rows.value(TABLE, id, key) if held != null and held.baked(catalogue) else null

static func exit_value(catalogue: MapCatalogue, id: String, direction: String, key: String) -> Variant:
	var held: BakedRooms = of(catalogue)
	return held.rows.nested_value(TABLE, id, EXITS, direction, key) if held != null and held.baked(catalogue) else null

static func indoor(catalogue: MapCatalogue, id: String) -> bool:
	return flag(catalogue, id, "indoor")

static func sky(catalogue: MapCatalogue, id: String) -> String:
	return word(catalogue, id, "sky")

static func look_sky(catalogue: MapCatalogue, id: String) -> String:
	return word(catalogue, id, "look_sky")

static func leads_outdoors(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	if direction == "down" or WayRecords.side_concealed(catalogue, id, direction):
		return false
	var here: StringName = catalogue.layout.frame_of(id)
	for far: String in catalogue.known_targets(id, direction):
		if catalogue.room_table.has(far) and catalogue.layout.frame_of(far) != here and not deathtrap(catalogue, far) \
				and look_sky(catalogue, far) == OPEN:
			return true
	return false

static func sky_would_show_behind(catalogue: MapCatalogue, id: String) -> bool:
	for direction: String in ["west", "north", "east", "south", "up", "down"]:
		if WayRecords.side_concealed(catalogue, id, direction) or leads_outdoors(catalogue, id, direction):
			continue
		for far: String in catalogue.known_targets(id, direction):
			if far != id and catalogue.room_table.has(far) and not stands_beside(catalogue, id, direction, far):
				return true
	return false

static func stands_beside(catalogue: MapCatalogue, id: String, direction: String, far: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(far) != layout.frame_of(id) or not catalogue.drawn(far) or deathtrap(catalogue, far):
		return false
	var side: int = Grid.SIDES.find(direction)
	return side < 0 or (layout.beside(id, side).has(far) and absf(layout.ground.floor_gap(far, id)) < Grid.LEVEL_HEIGHT)

static func roof_state(catalogue: MapCatalogue, id: String) -> String:
	var held: BakedRooms = of(catalogue)
	if held == null or not held.baked(catalogue) or not held.rows.knows(TABLE, "roof_state"):
		return ""
	return word(catalogue, id, "roof_state")

static func deathtrap(catalogue: MapCatalogue, id: String) -> bool:
	return flag(catalogue, id, "deathtrap")

static func maze(catalogue: MapCatalogue, id: String) -> bool:
	return flag(catalogue, id, "maze")

static func built(catalogue: MapCatalogue, id: String) -> bool:
	return flag(catalogue, id, "built")

static func kit(catalogue: MapCatalogue, id: String) -> Dictionary:
	return {"kit": word(catalogue, id, "kit"), "roofed": flag(catalogue, id, "kit_roofed")}

static func visible(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return exit_flag(catalogue, id, direction, "visible")

static func exit_word(catalogue: MapCatalogue, id: String, direction: String, key: String) -> String:
	return TypedRead.text_of(exit_value(catalogue, id, direction, key))

static func exit_flag(catalogue: MapCatalogue, id: String, direction: String, key: String) -> bool:
	return TypedRead.flag_of(exit_value(catalogue, id, direction, key))

static func exit_record(catalogue: MapCatalogue, id: String, direction: String, key: String) -> Dictionary:
	return TypedRead.dict_of(exit_value(catalogue, id, direction, key))

static func opposite(direction: String) -> String:
	return {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}.get(direction, "")

static func flag(catalogue: MapCatalogue, id: String, key: String) -> bool:
	return TypedRead.flag_of(value(catalogue, id, key))

static func word(catalogue: MapCatalogue, id: String, key: String) -> String:
	return TypedRead.text_of(value(catalogue, id, key))

static func water_terrain(catalogue: MapCatalogue, id: String, fallback: String = "") -> String:
	var own: String = catalogue.field(id, "terrain", fallback)
	if own != "CITY" and not own in Vocab.terrain("water"):
		return own
	var natural: String = word(catalogue, id, "natural_terrain")
	return own if natural.is_empty() else natural

static func number(catalogue: MapCatalogue, id: String, key: String) -> float:
	return TypedRead.num_of(value(catalogue, id, key))

static func whole(catalogue: MapCatalogue, id: String, key: String) -> int:
	return TypedRead.int_val(value(catalogue, id, key))

static func items(catalogue: MapCatalogue, id: String, key: String) -> Array:
	return TypedRead.arr_of(value(catalogue, id, key))

static func record(catalogue: MapCatalogue, id: String, key: String) -> Dictionary:
	return TypedRead.dict_of(value(catalogue, id, key))

static func ids(catalogue: MapCatalogue, id: String, key: String) -> Array[String]:
	var out: Array[String] = []
	for item: Variant in TypedRead.arr_of(value(catalogue, id, key)):
		out.append(str(item))
	return out

static func vector(catalogue: MapCatalogue, id: String, key: String) -> Vector4:
	var held: Array = four(catalogue, id, key)
	return Vector4(TypedRead.num_of(held[0]), TypedRead.num_of(held[1]), TypedRead.num_of(held[2]), TypedRead.num_of(held[3]))

static func four(catalogue: MapCatalogue, id: String, key: String) -> Array:
	var held: Array = TypedRead.arr_of(value(catalogue, id, key))
	return held if held.size() == 4 else FOUR_ZERO

static func on_side(catalogue: MapCatalogue, id: String, key: String, side: int) -> bool:
	return TypedRead.flag_of(four(catalogue, id, key)[side])

static func sides(catalogue: MapCatalogue, id: String, key: String) -> Array[int]:
	var out: Array[int] = []
	for item: Variant in TypedRead.arr_of(value(catalogue, id, key)):
		out.append(TypedRead.int_val(item))
	return out

static func kinds(catalogue: MapCatalogue, id: String, key: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for item: Variant in TypedRead.arr_of(value(catalogue, id, key)):
		out.append(TypedRead.int_val(item))
	return out

static func marks(catalogue: MapCatalogue, id: String) -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for other: String in ids(catalogue, id, "mark_rooms"):
		out[other] = true
	return out

static func water_bank_shown(catalogue: MapCatalogue, water: String, water_open: bool, land: String, land_open: bool) -> bool:
	return not water_open and land_open and flag(catalogue, water, "watery") and not flag(catalogue, land, "watery")

static func tint(catalogue: MapCatalogue, id: String, key: String) -> Color:
	var held: Array = four(catalogue, id, key)
	return Color(TypedRead.num_of(held[0]), TypedRead.num_of(held[1]), TypedRead.num_of(held[2]), TypedRead.num_of(held[3]))

static func canopy(catalogue: MapCatalogue, id: String) -> StringName:
	return StringName(word(catalogue, id, "canopy"))

static func cave_masonry(catalogue: MapCatalogue, id: String, side: int, across: Variant = null) -> String:
	var own: String = word(catalogue, id, "rock")
	if not own.is_empty():
		return own
	for neighbor: Variant in (across if across is Array else catalogue.layout.beside(id, side)):
		var theirs: String = word(catalogue, str(neighbor), "rock")
		if not theirs.is_empty():
			return theirs
	return ""

static func side_secrets(catalogue: MapCatalogue, id: String, side: int) -> Array:
	var held: Dictionary = record(catalogue, id, "sides")
	return [] if held.is_empty() else TypedRead.arr_of(TypedRead.arr(held, "secrets")[side])

static func all_side_facts(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	return side_facts(catalogue, id, [true, true, true, true])

static func side_facts(catalogue: MapCatalogue, id: String, known: Array[bool]) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var held: Dictionary = record(catalogue, id, "sides")
	var lists: Array = []
	for side: int in range(4):
		lists.append(layout.beside(id, side))
	var facts: Array[Dictionary] = []
	for side: int in range(4):
		var pick: Dictionary = {}
		if not held.is_empty():
			pick = TypedRead.dict_of(TypedRead.arr(held, "found" if known[side] else "hidden")[side])
		var targets: Array = TypedRead.arr(pick, "targets")
		var span: Vector2 = RoomSpots.side_span(layout.rect_of(id), side)
		var along: float = TypedRead.num(pick, "along", (span.x + span.y) * 0.5)
		facts.append({"beside": lists[side], "lists": lists, "targets": targets, "partner": TypedRead.text(pick, "partner"),
			"along": along, "toward": RoomSpots.toward_at(layout, id, side, along)})
	return facts
