class_name BakedEdges
extends RefCounted

const NAME: String = BakeFolder.EDGES
const HELD: StringName = &"baked_edges"
const SIDE_DIRS: Array[String] = ["west", "north", "east", "south"]
const VERTICAL: Array[String] = ["up", "down"]
const PIECE_COURSE: String = "course"
const PIECE_SIDE: String = "side"
const WHOLE_SIDE: String = "*"

const EDGES: String = "edges"
const EXIT_DOORS: String = "exit_doors"
const KEPT: int = 4096
const FORNOST_CROWNS_PATH: String = "res://data/house_kit/fornost_crowns.json"

var rows: WorldRows = null
var refused: String = ""
var doors: EdgeDoors = EdgeDoors.new()
var bake_pieces: Object = null
var hung: Dictionary = {}
var _catalogue: WeakRef = null
var _secret_sides: Dictionary[String, int] = {}
var _secret_sides_read: bool = false
var _ways: Dictionary[int, EdgeWay] = {}
var _lock: Mutex = Mutex.new()

static func crown_groups() -> Dictionary:
	var doc: Dictionary = JsonFile.fixed(FORNOST_CROWNS_PATH)
	var crowns := TypedRead.dict(doc, "crowns")
	var groups := {}
	for anchor: String in crowns:
		var rooms := TypedRead.arr(TypedRead.dict(crowns, anchor), "rooms")
		if rooms.size() > 1:
			groups[anchor] = rooms
	return groups

static func of(catalogue: MapCatalogue) -> BakedEdges:
	if catalogue == null:
		return null
	if not catalogue.has_meta(HELD):
		var made := BakedEdges.new()
		made.attach(catalogue)
		made.read(MapBake.in_map(catalogue, NAME))
		catalogue.set_meta(HELD, made)
	var held: Object = catalogue.get_meta(HELD)
	return held as BakedEdges

static func stands(catalogue: MapCatalogue) -> bool:
	return catalogue.has_meta(HELD) or WorldPack.exists(MapBake.in_map(catalogue, NAME))

static func install(catalogue: MapCatalogue, table: WorldRows) -> BakedEdges:
	var made := BakedEdges.new()
	made.attach(catalogue)
	made.take(table)
	catalogue.set_meta(HELD, made)
	return made

func attach(catalogue: MapCatalogue) -> void:
	_catalogue = weakref(catalogue)

func catalogue_of() -> MapCatalogue:
	if _catalogue == null:
		return null
	var held: Object = _catalogue.get_ref()
	return held as MapCatalogue

func read(path: String) -> bool:
	var catalogue: MapCatalogue = catalogue_of()
	if catalogue == null:
		return false
	if not WorldPack.exists(path):
		refused = "BakedEdges: no edge table at %s: run the bake (a made-up map: BakedFixture.ways())" % path
		push_error(refused)
		return false
	var table: WorldRows = WorldRows.read(WorldPack.twin_of(path))
	if not table.error.is_empty():
		refused = table.error
		push_error(refused)
		return false
	if TypedRead.int_val(table.head("rooms")) != catalogue.rooms.size():
		refused = "BakedEdges: the edge table at %s holds %d rooms, the map %d: bake again" % [path, TypedRead.int_val(table.head("rooms")), catalogue.rooms.size()]
		push_error(refused)
		return false
	take(table)
	return true

func take(table: WorldRows) -> void:
	_lock.lock()
	rows = table
	doors = EdgeDoors.of_rows(table) if table != null else EdgeDoors.new()
	_ways.clear()
	_secret_sides.clear()
	_secret_sides_read = false
	_lock.unlock()
	bake_pieces = null

static func exit_door_value(catalogue: MapCatalogue, id: String, direction: String, field: String) -> Variant:
	var ways: BakedEdges = of(catalogue)
	return ways.rows.value(EXIT_DOORS, id + ":" + direction, field) if ways != null and ways.rows != null else null

static func exit_door_named_from(catalogue: MapCatalogue, id: String, direction: String) -> Array:
	var ways: BakedEdges = of(catalogue)
	return TypedRead.arr(ways.rows.row(EXIT_DOORS, id + ":" + direction), "name_from") if ways != null and ways.rows != null else []

static func secret_exit(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return TypedRead.flag_of(exit_door_value(catalogue, id, direction, "secret"))

func secret_sides() -> Dictionary[String, int]:
	if rows != null and not _secret_sides_read:
		_secret_sides_read = true
		for key: String in rows.keys(EXIT_DOORS):
			var side: int = SIDE_DIRS.find(key.get_slice(":", 1))
			if side >= 0 and TypedRead.flag_of(rows.value(EXIT_DOORS, key, "secret")):
				_secret_sides[key] = side
	return _secret_sides

static func seamless(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return TypedRead.flag_of(exit_door_value(catalogue, id, direction, "seamless"))

static func delayed(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return TypedRead.flag_of(exit_door_value(catalogue, id, direction, "delayed"))

static func label(catalogue: MapCatalogue, id: String, direction: String) -> String:
	var held: Variant = exit_door_value(catalogue, id, direction, "label")
	return str(held) if held != null else ""

func loaded() -> bool:
	return rows != null and rows.count(EDGES) > 0

func record(id: String, direction: String) -> EdgeWay:
	if rows == null:
		return null
	var at: int = rows.number(EDGES, id + ":" + direction)
	if at < 0:
		return null
	_lock.lock()
	var kept: EdgeWay = _ways.get(at)
	_lock.unlock()
	if kept != null:
		return kept
	var made: EdgeWay = EdgeWay.from_dict(rows.row_at(EDGES, at), rows.defaults(EdgeWay.DEFAULTS))
	_lock.lock()
	while _ways.size() >= KEPT:
		for oldest: int in _ways:
			_ways.erase(oldest)
			break
	_ways[at] = made
	_lock.unlock()
	return made

func kind_of(id: String, direction: String) -> String:
	if rows == null:
		return ""
	var at: int = rows.number(EDGES, id + ":" + direction)
	if at < 0:
		return ""
	var kinds: PackedByteArray = rows.head("kinds")
	var names: Array = rows.head("kind_names")
	return str(names[kinds[at]])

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

static func closure_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	var edge: EdgeWay = ways.record_at(id, side) if ways != null else null
	return OPEN_SIDE.merged(edge.closure_of(id), true) if edge != null else OPEN_SIDE.duplicate()

static func model_on(catalogue: MapCatalogue, room: String) -> String:
	var ways: BakedEdges = of(catalogue)
	return str(TypedRead.dict_of(ways.rows.head("models")).get(room, "")) if ways != null and ways.rows != null else ""

static func plans_plots(catalogue: MapCatalogue) -> bool:
	var ways: BakedEdges = of(catalogue)
	return ways != null and ways.rows != null and ways.rows.has_head("plots")

static func plots_on(catalogue: MapCatalogue) -> Array:
	if catalogue == null or not (catalogue.has_meta(HELD) or WorldPack.exists(MapBake.in_map(catalogue, NAME))):
		return []
	var ways: BakedEdges = of(catalogue)
	return TypedRead.arr_of(ways.rows.head("plots")) if ways.rows != null and ways.rows.has_head("plots") else []

static func door_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.door_at(id, side) if ways != null else {}

static func lid_on(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.door(id, direction) if ways != null and direction in VERTICAL else {}

static func portal_on(catalogue: MapCatalogue, id: String, direction: String, space: String = "") -> Dictionary:
	var ways: BakedEdges = of(catalogue)
	return ways.portal(id, direction, space) if ways != null else {}
