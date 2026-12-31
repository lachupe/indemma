class_name BakedEdges
extends RefCounted
const LapSpy_baked_edges = preload("res://tools/lap_spy.gd")

const NAME: String = BakeFolder.EDGES
const HELD: StringName = &"baked_edges"
const SIDE_DIRS: Array[String] = ["west", "north", "east", "south"]
const VERTICAL: Array[String] = ["up", "down"]
const PIECE_COURSE: String = "course"
const PIECE_SIDE: String = "side"
const WHOLE_SIDE: String = "*"
const UNFOUND_OPEN: String = "open"
const UNFOUND_CLOSED: String = "closed"
const UNFOUND_UNNAMED: String = "unnamed"

const EDGES: String = "edges"
const EXIT_DOORS: String = "exit_doors"
const KEPT: int = 4096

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

static func of(catalogue: MapCatalogue) -> BakedEdges:
	LapSpy_baked_edges.lap("baked_edges:31")
	if catalogue == null:
		LapSpy_baked_edges.lap("baked_edges:32")
		return null
	LapSpy_baked_edges.lap("baked_edges:33")
	if not catalogue.has_meta(HELD):
		LapSpy_baked_edges.lap("baked_edges:34")
		var made := BakedEdges.new()
		LapSpy_baked_edges.lap("baked_edges:35")
		made.attach(catalogue)
		LapSpy_baked_edges.lap("baked_edges:36")
		made.read(MapBake.in_map(catalogue, NAME))
		LapSpy_baked_edges.lap("baked_edges:37")
		catalogue.set_meta(HELD, made)
	LapSpy_baked_edges.lap("baked_edges:38")
	var held: Object = catalogue.get_meta(HELD)
	LapSpy_baked_edges.lap("baked_edges:39")
	return held as BakedEdges

static func stands(catalogue: MapCatalogue) -> bool:
	LapSpy_baked_edges.lap("baked_edges:42")
	return catalogue.has_meta(HELD) or WorldPack.exists(MapBake.in_map(catalogue, NAME))

static func unfound_word(catalogue: MapCatalogue, id: String, direction: String) -> String:
	LapSpy_baked_edges.lap("baked_edges:45")
	if direction.is_empty() or not stands(catalogue):
		LapSpy_baked_edges.lap("baked_edges:46")
		return ""
	LapSpy_baked_edges.lap("baked_edges:47")
	return TypedRead.text(of(catalogue).door(id, direction), "unfound")

static func install(catalogue: MapCatalogue, table: WorldRows) -> BakedEdges:
	LapSpy_baked_edges.lap("baked_edges:50")
	var made := BakedEdges.new()
	LapSpy_baked_edges.lap("baked_edges:51")
	made.attach(catalogue)
	LapSpy_baked_edges.lap("baked_edges:52")
	made.take(table)
	LapSpy_baked_edges.lap("baked_edges:53")
	catalogue.set_meta(HELD, made)
	LapSpy_baked_edges.lap("baked_edges:54")
	return made

func attach(catalogue: MapCatalogue) -> void:
	LapSpy_baked_edges.lap("baked_edges:57")
	_catalogue = weakref(catalogue)

func catalogue_of() -> MapCatalogue:
	LapSpy_baked_edges.lap("baked_edges:60")
	if _catalogue == null:
		LapSpy_baked_edges.lap("baked_edges:61")
		return null
	LapSpy_baked_edges.lap("baked_edges:62")
	var held: Object = _catalogue.get_ref()
	LapSpy_baked_edges.lap("baked_edges:63")
	return held as MapCatalogue

func read(path: String) -> bool:
	LapSpy_baked_edges.lap("baked_edges:66")
	var catalogue: MapCatalogue = catalogue_of()
	LapSpy_baked_edges.lap("baked_edges:67")
	if catalogue == null:
		LapSpy_baked_edges.lap("baked_edges:68")
		return false
	LapSpy_baked_edges.lap("baked_edges:69")
	if not WorldPack.exists(path):
		LapSpy_baked_edges.lap("baked_edges:70")
		refused = "BakedEdges: no edge table at %s: run the bake (a made-up map: BakedFixture.ways())" % path
		LapSpy_baked_edges.lap("baked_edges:71")
		push_error(refused)
		LapSpy_baked_edges.lap("baked_edges:72")
		return false
	LapSpy_baked_edges.lap("baked_edges:73")
	var table: WorldRows = WorldRows.read(WorldPack.twin_of(path))
	LapSpy_baked_edges.lap("baked_edges:74")
	if not table.error.is_empty():
		LapSpy_baked_edges.lap("baked_edges:75")
		refused = table.error
		LapSpy_baked_edges.lap("baked_edges:76")
		push_error(refused)
		LapSpy_baked_edges.lap("baked_edges:77")
		return false
	LapSpy_baked_edges.lap("baked_edges:78")
	if TypedRead.int_val(table.head("rooms")) != catalogue.room_table.size():
		LapSpy_baked_edges.lap("baked_edges:79")
		refused = "BakedEdges: the edge table at %s holds %d rooms, the map %d: bake again" % [path, TypedRead.int_val(table.head("rooms")), catalogue.room_table.size()]
		LapSpy_baked_edges.lap("baked_edges:80")
		push_error(refused)
		LapSpy_baked_edges.lap("baked_edges:81")
		return false
	LapSpy_baked_edges.lap("baked_edges:82")
	take(table)
	LapSpy_baked_edges.lap("baked_edges:83")
	return true

func take(table: WorldRows) -> void:
	LapSpy_baked_edges.lap("baked_edges:86")
	_lock.lock()
	LapSpy_baked_edges.lap("baked_edges:87")
	rows = table
	LapSpy_baked_edges.lap("baked_edges:88")
	doors = EdgeDoors.of_rows(table) if table != null else EdgeDoors.new()
	LapSpy_baked_edges.lap("baked_edges:89")
	_ways.clear()
	LapSpy_baked_edges.lap("baked_edges:90")
	_secret_sides.clear()
	LapSpy_baked_edges.lap("baked_edges:91")
	_secret_sides_read = false
	LapSpy_baked_edges.lap("baked_edges:92")
	_lock.unlock()
	LapSpy_baked_edges.lap("baked_edges:93")
	bake_pieces = null

static func exit_door_value(catalogue: MapCatalogue, id: String, direction: String, field: String) -> Variant:
	LapSpy_baked_edges.lap("baked_edges:96")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:97")
	return ways.rows.value(EXIT_DOORS, id + ":" + direction, field) if ways != null and ways.rows != null else null

static func exit_door_named_from(catalogue: MapCatalogue, id: String, direction: String) -> Array:
	LapSpy_baked_edges.lap("baked_edges:100")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:101")
	return TypedRead.arr(ways.rows.row(EXIT_DOORS, id + ":" + direction), "name_from") if ways != null and ways.rows != null else []

static func secret_exit(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_baked_edges.lap("baked_edges:104")
	return TypedRead.flag_of(exit_door_value(catalogue, id, direction, "secret"))

func secret_sides() -> Dictionary[String, int]:
	LapSpy_baked_edges.lap("baked_edges:107")
	if rows != null and not _secret_sides_read:
		LapSpy_baked_edges.lap("baked_edges:108")
		_secret_sides_read = true
		LapSpy_baked_edges.lap("baked_edges:109")
		for key: String in rows.keys(EXIT_DOORS):
			LapSpy_baked_edges.lap("baked_edges:110")
			var side: int = SIDE_DIRS.find(key.get_slice(":", 1))
			LapSpy_baked_edges.lap("baked_edges:111")
			if side >= 0 and TypedRead.flag_of(rows.value(EXIT_DOORS, key, "secret")):
				LapSpy_baked_edges.lap("baked_edges:112")
				_secret_sides[key] = side
	LapSpy_baked_edges.lap("baked_edges:113")
	return _secret_sides

static func seamless(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_baked_edges.lap("baked_edges:116")
	return TypedRead.flag_of(exit_door_value(catalogue, id, direction, "seamless"))

static func delayed(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_baked_edges.lap("baked_edges:119")
	return TypedRead.flag_of(exit_door_value(catalogue, id, direction, "delayed"))

static func label(catalogue: MapCatalogue, id: String, direction: String) -> String:
	LapSpy_baked_edges.lap("baked_edges:122")
	var held: Variant = exit_door_value(catalogue, id, direction, "label")
	LapSpy_baked_edges.lap("baked_edges:123")
	return str(held) if held != null else ""

func loaded() -> bool:
	LapSpy_baked_edges.lap("baked_edges:126")
	return rows != null and rows.count(EDGES) > 0

func record(id: String, direction: String) -> EdgeWay:
	LapSpy_baked_edges.lap("baked_edges:129")
	if rows == null:
		LapSpy_baked_edges.lap("baked_edges:130")
		return null
	LapSpy_baked_edges.lap("baked_edges:131")
	var at: int = rows.number(EDGES, id + ":" + direction)
	LapSpy_baked_edges.lap("baked_edges:132")
	if at < 0:
		LapSpy_baked_edges.lap("baked_edges:133")
		return null
	LapSpy_baked_edges.lap("baked_edges:134")
	_lock.lock()
	LapSpy_baked_edges.lap("baked_edges:135")
	var kept: EdgeWay = _ways.get(at)
	LapSpy_baked_edges.lap("baked_edges:136")
	_lock.unlock()
	LapSpy_baked_edges.lap("baked_edges:137")
	if kept != null:
		LapSpy_baked_edges.lap("baked_edges:138")
		return kept
	LapSpy_baked_edges.lap("baked_edges:139")
	var made: EdgeWay = EdgeWay.from_dict(rows.row_at(EDGES, at), rows.defaults(EdgeWay.DEFAULTS))
	LapSpy_baked_edges.lap("baked_edges:140")
	_lock.lock()
	LapSpy_baked_edges.lap("baked_edges:141")
	while _ways.size() >= KEPT:
		LapSpy_baked_edges.lap("baked_edges:142")
		for oldest: int in _ways:
			LapSpy_baked_edges.lap("baked_edges:143")
			_ways.erase(oldest)
			LapSpy_baked_edges.lap("baked_edges:144")
			break
	LapSpy_baked_edges.lap("baked_edges:145")
	_ways[at] = made
	LapSpy_baked_edges.lap("baked_edges:146")
	_lock.unlock()
	LapSpy_baked_edges.lap("baked_edges:147")
	return made

func kind_of(id: String, direction: String) -> String:
	LapSpy_baked_edges.lap("baked_edges:150")
	if rows == null:
		LapSpy_baked_edges.lap("baked_edges:151")
		return ""
	LapSpy_baked_edges.lap("baked_edges:152")
	var at: int = rows.number(EDGES, id + ":" + direction)
	LapSpy_baked_edges.lap("baked_edges:153")
	if at < 0:
		LapSpy_baked_edges.lap("baked_edges:154")
		return ""
	LapSpy_baked_edges.lap("baked_edges:155")
	var kinds: PackedByteArray = rows.head("kinds")
	LapSpy_baked_edges.lap("baked_edges:156")
	var names: Array = rows.head("kind_names")
	LapSpy_baked_edges.lap("baked_edges:157")
	return str(names[kinds[at]])

func record_at(id: String, side: int) -> EdgeWay:
	LapSpy_baked_edges.lap("baked_edges:160")
	return record(id, SIDE_DIRS[side]) if side >= 0 and side < SIDE_DIRS.size() else null

func door(id: String, direction: String) -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:163")
	if doors.has(id, direction):
		LapSpy_baked_edges.lap("baked_edges:164")
		return doors.door(id, direction)
	LapSpy_baked_edges.lap("baked_edges:165")
	if direction in VERTICAL:
		LapSpy_baked_edges.lap("baked_edges:166")
		var edge: EdgeWay = record(id, direction)
		LapSpy_baked_edges.lap("baked_edges:167")
		return edge.door if edge != null else {}
	LapSpy_baked_edges.lap("baked_edges:168")
	return {}

func door_at(id: String, side: int) -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:171")
	return door(id, SIDE_DIRS[side]) if side >= 0 and side < SIDE_DIRS.size() else {}

func described(id: String, direction: String) -> bool:
	LapSpy_baked_edges.lap("baked_edges:174")
	return TypedRead.flag(door(id, direction), "described")

func portal(id: String, direction: String, space: String = "") -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:177")
	var edge: EdgeWay = record(id, direction)
	LapSpy_baked_edges.lap("baked_edges:178")
	if edge == null:
		LapSpy_baked_edges.lap("baked_edges:179")
		return {}
	LapSpy_baked_edges.lap("baked_edges:180")
	return edge.portal.merged(TypedRead.dict(TypedRead.dict(edge.portal, "by_space"), space), true)

func in_course(id: String, direction: String) -> bool:
	LapSpy_baked_edges.lap("baked_edges:183")
	return str(portal(id, direction).get("piece", "")) == PIECE_COURSE

const OPEN_SIDE: Dictionary = {"kind": "none", "opening": false, "door": false, "mouth": false, "named": false}

func run_of(id: String, side: int, rooms: Array) -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:188")
	var edge: EdgeWay = record_at(id, side)
	LapSpy_baked_edges.lap("baked_edges:189")
	if edge == null:
		LapSpy_baked_edges.lap("baked_edges:190")
		return {}
	LapSpy_baked_edges.lap("baked_edges:191")
	var names: PackedStringArray = []
	LapSpy_baked_edges.lap("baked_edges:192")
	for room: Variant in rooms:
		LapSpy_baked_edges.lap("baked_edges:193")
		names.append(str(room))
	LapSpy_baked_edges.lap("baked_edges:194")
	return TypedRead.dict(edge.runs_of(id, SIDE_DIRS[side]), ",".join(names))

const STYLE_CLASSES: Array[String] = ["rock", "hedge", "stone"]

func side_facts(id: String, side: int, rooms: Array) -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:199")
	var edge: EdgeWay = record_at(id, side)
	LapSpy_baked_edges.lap("baked_edges:200")
	if edge == null:
		LapSpy_baked_edges.lap("baked_edges:201")
		return {}
	LapSpy_baked_edges.lap("baked_edges:202")
	var runs: Dictionary = edge.runs_of(id, SIDE_DIRS[side])
	LapSpy_baked_edges.lap("baked_edges:203")
	var names: PackedStringArray = []
	LapSpy_baked_edges.lap("baked_edges:204")
	for room: Variant in rooms:
		LapSpy_baked_edges.lap("baked_edges:205")
		names.append(str(room))
	LapSpy_baked_edges.lap("baked_edges:206")
	var run: Dictionary = runs.get(",".join(names), runs.get(WHOLE_SIDE, {}))
	LapSpy_baked_edges.lap("baked_edges:207")
	return run.get("side", {})

static func side_facts_on(catalogue: MapCatalogue, id: String, side: int, rooms: Array) -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:210")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:211")
	return ways.side_facts(id, side, rooms) if ways != null else {}

static func side_style_of(facts: Dictionary, kind: String) -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:214")
	return TypedRead.dict(TypedRead.dict(facts, "style"), kind) if kind in STYLE_CLASSES else {}

static func accent_of(facts: Dictionary, kind: String, drop: bool) -> String:
	LapSpy_baked_edges.lap("baked_edges:217")
	var held: String = kind if kind in STYLE_CLASSES else STYLE_CLASSES[2]
	LapSpy_baked_edges.lap("baked_edges:218")
	if drop and TypedRead.dict(facts, "lip").has(held):
		LapSpy_baked_edges.lap("baked_edges:219")
		return TypedRead.text(TypedRead.dict(facts, "lip"), held)
	LapSpy_baked_edges.lap("baked_edges:220")
	return TypedRead.text(TypedRead.dict(facts, "accent"), held)

static func class_in(facts: Dictionary, field: String, kind: String) -> bool:
	LapSpy_baked_edges.lap("baked_edges:223")
	return (kind if kind in STYLE_CLASSES else STYLE_CLASSES[2]) in facts.get(field, [])

func of_room(id: String) -> Dictionary[String, EdgeWay]:
	LapSpy_baked_edges.lap("baked_edges:226")
	var found: Dictionary[String, EdgeWay] = {}
	LapSpy_baked_edges.lap("baked_edges:227")
	for direction: String in SIDE_DIRS + VERTICAL:
		LapSpy_baked_edges.lap("baked_edges:228")
		var edge: EdgeWay = record(id, direction)
		LapSpy_baked_edges.lap("baked_edges:229")
		if edge != null and not edge.far_of(id).is_empty():
			LapSpy_baked_edges.lap("baked_edges:230")
			found[direction] = edge
	LapSpy_baked_edges.lap("baked_edges:231")
	return found

static func entry_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:234")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:235")
	return TypedRead.dict(ways.door_at(id, side), "entry") if ways != null else {}

static func closure_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:238")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:239")
	var edge: EdgeWay = ways.record_at(id, side) if ways != null else null
	LapSpy_baked_edges.lap("baked_edges:240")
	return OPEN_SIDE.merged(edge.closure_of(id), true) if edge != null else OPEN_SIDE.duplicate()

static func model_on(catalogue: MapCatalogue, room: String) -> String:
	LapSpy_baked_edges.lap("baked_edges:243")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:244")
	return str(TypedRead.dict_of(ways.rows.head("models")).get(room, "")) if ways != null and ways.rows != null else ""

static func plans_plots(catalogue: MapCatalogue) -> bool:
	LapSpy_baked_edges.lap("baked_edges:247")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:248")
	return ways != null and ways.rows != null and ways.rows.has_head("plots")

static func plots_on(catalogue: MapCatalogue) -> Array:
	LapSpy_baked_edges.lap("baked_edges:251")
	if catalogue == null or not (catalogue.has_meta(HELD) or WorldPack.exists(MapBake.in_map(catalogue, NAME))):
		LapSpy_baked_edges.lap("baked_edges:252")
		return []
	LapSpy_baked_edges.lap("baked_edges:253")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:254")
	return TypedRead.arr_of(ways.rows.head("plots")) if ways.rows != null and ways.rows.has_head("plots") else []

static func door_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:257")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:258")
	return ways.door_at(id, side) if ways != null else {}

static func lid_on(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:261")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:262")
	return ways.door(id, direction) if ways != null and direction in VERTICAL else {}

static func portal_on(catalogue: MapCatalogue, id: String, direction: String, space: String = "") -> Dictionary:
	LapSpy_baked_edges.lap("baked_edges:265")
	var ways: BakedEdges = of(catalogue)
	LapSpy_baked_edges.lap("baked_edges:266")
	return ways.portal(id, direction, space) if ways != null else {}
