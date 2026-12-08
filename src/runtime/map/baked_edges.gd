class_name BakedEdges
extends RefCounted

const NAME: String = "edges.json.gz"
const HELD: StringName = &"baked_edges"
const SIDE_DIRS: Array[String] = ["west", "north", "east", "south"]
const VERTICAL: Array[String] = ["up", "down"]
const PIECE_COURSE: String = "course"
const WHOLE_SIDE: String = "*"

var records: Dictionary[String, EdgeWay] = {}
var doors: EdgeDoors = EdgeDoors.new()
var exit_doors: Dictionary = {}
var models: Dictionary = {}
var bake_pieces: Object = null
var hung: Dictionary = {}
var folder: String = ""
var _catalogue: WeakRef = null

static func of(catalogue: MapCatalogue) -> BakedEdges:
	if catalogue == null:
		return null
	if not catalogue.has_meta(HELD):
		var made := BakedEdges.new()
		made.attach(catalogue)
		made.folder = BakeFolder.folder()
		made.read(made.beside(NAME))
		catalogue.set_meta(HELD, made)
	var held: Object = catalogue.get_meta(HELD)
	return held as BakedEdges

static func install(catalogue: MapCatalogue, table: Dictionary, bake: String) -> BakedEdges:
	var made := BakedEdges.new()
	made.attach(catalogue)
	made.folder = bake
	made.take(table)
	catalogue.set_meta(HELD, made)
	return made

func beside(file: String) -> String:
	return BakeFolder.named_in(folder, file)

func attach(catalogue: MapCatalogue) -> void:
	_catalogue = weakref(catalogue)

func catalogue_of() -> MapCatalogue:
	if _catalogue == null:
		return null
	var held: Object = _catalogue.get_ref()
	return held as MapCatalogue

func read(path: String) -> bool:
	var catalogue: MapCatalogue = catalogue_of()
	if catalogue == null or not WorldPack.exists(path):
		return false
	var parsed: Variant = WorldPack.read(path)
	var table: Dictionary = TypedRead.dict_of(parsed)
	if not parsed is Dictionary or TypedRead.int_of(table, "rooms", -1) != catalogue.rooms.size():
		return false
	take(table)
	return true

func take(table: Dictionary) -> void:
	records.clear()
	for raw: Variant in table.get("edges", []):
		var edge: EdgeWay = EdgeWay.from_dict(TypedRead.dict_of(raw))
		records[edge.a + ":" + edge.dir_a] = edge
		if not edge.b.is_empty():
			records[edge.b + ":" + edge.dir_b] = edge
	doors = EdgeDoors.of_table(table)
	exit_doors = TypedRead.dict(table, "exit_doors")
	models = TypedRead.dict(table, "models")
	bake_pieces = null

const NO_DOOR: Dictionary = {"secret": false, "seamless": false, "delayed": false, "label": ""}

static func exit_door(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return TypedRead.dict_of(ways.exit_doors.get(id + ":" + direction, NO_DOOR)) if ways != null else NO_DOOR

static func secret(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return TypedRead.flag(exit_door(catalogue, id, direction), "secret")

static func seamless(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return TypedRead.flag(exit_door(catalogue, id, direction), "seamless")

static func delayed(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return TypedRead.flag(exit_door(catalogue, id, direction), "delayed")

static func label(catalogue: MapCatalogue, id: String, direction: String) -> String:
	return str(exit_door(catalogue, id, direction)["label"])

func loaded() -> bool:
	return not records.is_empty()

func record(id: String, direction: String) -> EdgeWay:
	return records.get(id + ":" + direction, null)

func record_at(id: String, side: int) -> EdgeWay:
	return record(id, SIDE_DIRS[side]) if side >= 0 and side < SIDE_DIRS.size() else null

func door(id: String, direction: String) -> Dictionary:
	if doors.has(id, direction):
		return doors.door(id, direction)
	if direction in VERTICAL:
		var edge: EdgeWay = record(id, direction)
		return edge.door if edge != null else {}
	return {}

func door_at(id: String, side: int) -> Dictionary:
	return door(id, SIDE_DIRS[side]) if side >= 0 and side < SIDE_DIRS.size() else {}

func described(id: String, direction: String) -> bool:
	return TypedRead.flag(door(id, direction), "described")

func portal(id: String, direction: String, space: String = "") -> Dictionary:
	var edge: EdgeWay = record(id, direction)
	if edge == null:
		return {}
	return edge.portal.merged(TypedRead.dict(TypedRead.dict(edge.portal, "by_space"), space), true)

func in_course(id: String, direction: String) -> bool:
	return str(portal(id, direction).get("piece", "")) == PIECE_COURSE

const OPEN_SIDE: Dictionary = {"kind": "none", "opening": false, "door": false, "mouth": false, "named": false}

func run_of(id: String, side: int, rooms: Array) -> Dictionary:
	var edge: EdgeWay = record_at(id, side)
	if edge == null:
		return {}
	var names: PackedStringArray = []
	for room: Variant in rooms:
		names.append(str(room))
	return TypedRead.dict(edge.runs_of(id, SIDE_DIRS[side]), ",".join(names))

const STYLE_CLASSES: Array[String] = ["rock", "hedge", "stone"]

func side_facts(id: String, side: int, rooms: Array) -> Dictionary:
	var edge: EdgeWay = record_at(id, side)
	if edge == null:
		return {}
	var runs: Dictionary = edge.runs_of(id, SIDE_DIRS[side])
	var names: PackedStringArray = []
	for room: Variant in rooms:
		names.append(str(room))
	var run: Dictionary = runs.get(",".join(names), runs.get(WHOLE_SIDE, {}))
	return run.get("side", {})

static func side_facts_on(catalogue: MapCatalogue, id: String, side: int, rooms: Array) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.side_facts(id, side, rooms) if ways != null else {}

static func side_style_of(facts: Dictionary, kind: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(facts, "style"), kind) if kind in STYLE_CLASSES else {}

static func accent_of(facts: Dictionary, kind: String, drop: bool) -> String:
	var held: String = kind if kind in STYLE_CLASSES else STYLE_CLASSES[2]
	if drop and TypedRead.dict(facts, "lip").has(held):
		return TypedRead.text(TypedRead.dict(facts, "lip"), held)
	return TypedRead.text(TypedRead.dict(facts, "accent"), held)

static func class_in(facts: Dictionary, field: String, kind: String) -> bool:
	return (kind if kind in STYLE_CLASSES else STYLE_CLASSES[2]) in facts.get(field, [])

func of_room(id: String) -> Dictionary[String, EdgeWay]:
	var found: Dictionary[String, EdgeWay] = {}
	for direction: String in SIDE_DIRS + VERTICAL:
		var edge: EdgeWay = record(id, direction)
		if edge != null and not edge.far_of(id).is_empty():
			found[direction] = edge
	return found

static func entry_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return TypedRead.dict(ways.door_at(id, side), "entry") if ways != null else {}

static func model_on(catalogue: MapCatalogue, room: String) -> String:
	var ways: BakedEdges = of(catalogue)
	return str(ways.models.get(room, "")) if ways != null else ""

static func door_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.door_at(id, side) if ways != null else {}

static func lid_on(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.door(id, direction) if ways != null and direction in VERTICAL else {}

static func portal_on(catalogue: MapCatalogue, id: String, direction: String, space: String = "") -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.portal(id, direction, space) if ways != null else {}
