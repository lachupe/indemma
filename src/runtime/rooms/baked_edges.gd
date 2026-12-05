class_name BakedEdges
extends RefCounted

const NAME: String = "edges.json.gz"
const HELD: StringName = &"baked_edges"
const SIDE_DIRS: Array[String] = ["west", "north", "east", "south"]
const VERTICAL: Array[String] = ["up", "down"]
const PIECE_COURSE: String = "course"
const WHOLE_SIDE: String = "*"

var records: Dictionary[String, EdgeWay] = {}
var doors: Dictionary = {}
var bake_pieces: Object = null
var hung: Dictionary = {}
var _catalogue: WeakRef = null

static func of(catalogue: MapCatalogue) -> BakedEdges:
	if catalogue == null:
		return null
	if not catalogue.has_meta(HELD):
		var made := BakedEdges.new()
		made._catalogue = weakref(catalogue)
		made.read(BakeFolder.named(NAME))
		catalogue.set_meta(HELD, made)
	return catalogue.get_meta(HELD) as BakedEdges

static func install(catalogue: MapCatalogue, table: Dictionary) -> BakedEdges:
	var made := BakedEdges.new()
	made._catalogue = weakref(catalogue)
	made.take(table)
	catalogue.set_meta(HELD, made)
	return made

func catalogue_of() -> MapCatalogue:
	return _catalogue.get_ref() as MapCatalogue if _catalogue != null else null

func read(path: String) -> bool:
	var catalogue: MapCatalogue = catalogue_of()
	if catalogue == null or not FileAccess.file_exists(path):
		return false
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if path.ends_with(".gz"):
		bytes = bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if not parsed is Dictionary or int((parsed as Dictionary).get("rooms", -1)) != catalogue.rooms.size():
		return false
	take(parsed)
	return true

func take(table: Dictionary) -> void:
	records.clear()
	for raw: Variant in table.get("edges", []):
		var edge: EdgeWay = EdgeWay.from_dict(raw as Dictionary)
		records[edge.a + ":" + edge.dir_a] = edge
		if not edge.b.is_empty():
			records[edge.b + ":" + edge.dir_b] = edge
	doors = table.get("doors", {})
	bake_pieces = null

func loaded() -> bool:
	return not records.is_empty()

func record(id: String, direction: String) -> EdgeWay:
	return records.get(id + ":" + direction, null)

func record_at(id: String, side: int) -> EdgeWay:
	return record(id, SIDE_DIRS[side]) if side >= 0 and side < SIDE_DIRS.size() else null

func door(id: String, direction: String) -> Dictionary:
	var face: String = id + ":" + direction
	if doors.has(face):
		return doors[face]
	if direction in VERTICAL:
		var edge: EdgeWay = record(id, direction)
		return edge.door if edge != null else {}
	return {}

func door_at(id: String, side: int) -> Dictionary:
	return door(id, SIDE_DIRS[side]) if side >= 0 and side < SIDE_DIRS.size() else {}

func described(id: String, direction: String) -> bool:
	return bool(door(id, direction).get("described", false))

func portal(id: String, direction: String, space: String = "") -> Dictionary:
	var edge: EdgeWay = record(id, direction)
	if edge == null:
		return {}
	return edge.portal.merged((edge.portal.get("by_space", {}) as Dictionary).get(space, {}), true)

func in_course(id: String, direction: String) -> bool:
	return str(portal(id, direction).get("piece", "")) == PIECE_COURSE

const OPEN_SIDE: Dictionary = {"kind": "none", "opening": false, "door": false, "mouth": false, "named": false}

func closure(id: String, side: int) -> Dictionary:
	var edge: EdgeWay = record_at(id, side)
	if edge == null:
		return OPEN_SIDE.duplicate()
	var said: Dictionary = edge.closure_of(id)
	var unfound: Dictionary = (edge.runs_of(id, SIDE_DIRS[side]).get(WHOLE_SIDE, {}) as Dictionary).get("hidden", {})
	var catalogue: MapCatalogue = catalogue_of()
	if not unfound.is_empty() and catalogue != null and _secret_unknown(catalogue, id, side, catalogue.layout.beside(id, side)):
		said = unfound
	return OPEN_SIDE.merged(said, true)

## The baked closure of the run of room `id`'s side `side` with `rooms` across it, `own_way` whether the room's own way out leads across the
## run: the found or the unfound version as the character knows the secret exits on it. A run the bake did not write reads as the face's.
func run_closure(id: String, side: int, rooms: Array, own_way: bool) -> Dictionary:
	var edge: EdgeWay = record_at(id, side)
	if edge == null:
		return OPEN_SIDE.duplicate()
	var runs: Dictionary = edge.runs_of(id, SIDE_DIRS[side])
	var names: PackedStringArray = []
	for room: Variant in rooms:
		names.append(str(room))
	var run: Dictionary = runs.get(",".join(names), {})
	if run.is_empty():
		return closure(id, side)
	var catalogue: MapCatalogue = catalogue_of()
	var hidden: bool = catalogue != null and _secret_unknown(catalogue, id, side, rooms)
	var said: Dictionary = run["way"] if own_way else run.get("still", run["way"])
	if hidden:
		said = run.get("hidden" if own_way else "hidden_still", said)
	return OPEN_SIDE.merged(said, true)

static func _secret_unknown(catalogue: MapCatalogue, id: String, side: int, rooms: Array) -> bool:
	if catalogue.discovery.secret_unknown(catalogue, id, SIDE_DIRS[side]):
		return true
	var back: String = SIDE_DIRS[(side + 2) % 4]
	for room: Variant in rooms:
		if catalogue.discovery.secret_unknown(catalogue, str(room), back):
			return true
	return false

static func run_closure_on(catalogue: MapCatalogue, id: String, side: int, rooms: Array, own_way: bool) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.run_closure(id, side, rooms, own_way) if ways != null else OPEN_SIDE.duplicate()

func of_room(id: String) -> Dictionary[String, EdgeWay]:
	var found: Dictionary[String, EdgeWay] = {}
	for direction: String in SIDE_DIRS + VERTICAL:
		var edge: EdgeWay = record(id, direction)
		if edge != null and not edge.far_of(id).is_empty():
			found[direction] = edge
	return found

static func door_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.door_at(id, side) if ways != null else {}

static func lid_on(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.door(id, direction) if ways != null and direction in VERTICAL else {}

static func portal_on(catalogue: MapCatalogue, id: String, direction: String, space: String = "") -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.portal(id, direction, space) if ways != null else {}

static func closure_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.closure(id, side) if ways != null else OPEN_SIDE.duplicate()
