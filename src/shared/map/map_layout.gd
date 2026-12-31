class_name MapLayout
extends RefCounted
const LapSpy_map_layout = preload("res://tools/lap_spy.gd")

const WORLD: StringName = &""

const DISPLAYS: Array[String] = ["portal", "miniature", "hidden", "group", "legendhome"]
const ICONS: Array[String] = ["tower", "gate", "cave", "house", "stair", "shaft", "door", "hut", "dark_tower", "path",
	"town", "village", "ship", "thicket", "chapel"]
const RULES: Array[String] = ["displaced"]
const VERTICAL: Array[String] = ["up", "down"]
const BEARINGS: Array[float] = [270.0, 0.0, 90.0, 180.0]
const HORIZONTAL: Array[String] = ["west", "north", "east", "south"]
const NOBODY: Array = []
const TOWN_TERRAIN: Array[String] = ["CITY", "INDOORS", "ROAD"]

var room_table: RoomTable
var _world_cells: Dictionary[Vector3i, Array]:
	get:
		return _laid_cells if _cells_laid else _unlaid_cells()
	set(value):
		_laid_cells = value
		_cells_laid = true
var _laid_cells: Dictionary[Vector3i, Array] = {}
var _cells_laid: bool = false
var _table_cells: Dictionary[Vector3i, Array] = {}
var _table_cells_for: int = -1
var frames: LayoutFrames = LayoutFrames.new()
var claimed: SpaceClaims = SpaceClaims.new()
var places: RoomPlaces = RoomPlaces.new()
var lifted: RoomLifts = RoomLifts.new()
var land: LandState = LandState.new()
var rects: RoomRects = RoomRects.new()
const ROOM_SIZE_MAX: int = 6
const ROOM_SIZE_MIN: float = 0.25
var derived: Dictionary[StringName, Dictionary] = {}
var rules_census: Dictionary = {}
var rules_dropped: Array[Dictionary] = []
var rules_source: String = ""
var found_moves: Dictionary = {}
var story: HeightStory = null
var fit_answers: Dictionary[StringName, Dictionary] = {}
var superseded: Dictionary[StringName, StringName] = {}
var rejected: Array[StringName] = []
var falls: Dictionary[String, bool] = {}
var framed_sides: Dictionary[String, int] = {}
var in_world: Array[StringName] = []
var apply_ms: Dictionary = {}
var seat_ms: float = 0.0
var seat_took_prepared: bool = false
var warnings: Array[String] = []
var version: int = 0
const GROUND_TABLE: String = "grounds"
const GROUND_ROWS_KEPT: int = 4096
const NO_RECORD: Dictionary = {}
var ground: GroundHeight
var grounds: Dictionary = {}
var ground_rows: WorldRows = null
var space_grounds: Dictionary = {}
var room_rows: RoomRowsFile = RoomRowsFile.new()
var storeys: Dictionary = {}
var storey_rule: Dictionary = {}
var buildings: Dictionary = {}
var space_facts: Dictionary = {}
var forest: Dictionary = {}
var sea_levels: Dictionary = {}
var edge_ways: RefCounted = null
var surface_version: int = 0
var elevation_groups: Array[Dictionary] = []
var elevation_counts: Dictionary = {}
var elevation_version: int = 0

var settings: RefCounted = null

var paths: Dictionary[String, PathRecord] = {}:
	set(value):
		paths = value
		_path_rooms.clear()
		register_paths(self)
var paths_drawn: bool = true
var _path_rooms: Dictionary[String, Array] = {}

func path_of(room: String, direction: String) -> PathRecord:
	LapSpy_map_layout.lap("map_layout:83")
	return paths.get(room + "|" + direction)

func paths_touching(room: String) -> Array:
	LapSpy_map_layout.lap("map_layout:86")
	if _path_rooms.is_empty() and not paths.is_empty():
		LapSpy_map_layout.lap("map_layout:87")
		for record: PathRecord in paths.values():
			LapSpy_map_layout.lap("map_layout:88")
			for id: String in [record.from, record.to, record.pivot]:
				LapSpy_map_layout.lap("map_layout:89")
				if id.is_empty():
					LapSpy_map_layout.lap("map_layout:90")
					continue
				LapSpy_map_layout.lap("map_layout:91")
				if not _path_rooms.has(id):
					LapSpy_map_layout.lap("map_layout:92")
					_path_rooms[id] = []
				LapSpy_map_layout.lap("map_layout:93")
				if not record in _path_rooms[id]:
					LapSpy_map_layout.lap("map_layout:94")
					_path_rooms[id].append(record)
	LapSpy_map_layout.lap("map_layout:95")
	return _path_rooms.get(room, [])

func _init(map: MapCatalogue) -> void:
	LapSpy_map_layout.lap("map_layout:98")
	_catalogue_ref = weakref(map) if map != null else null
	LapSpy_map_layout.lap("map_layout:99")
	room_table = map.room_table
	LapSpy_map_layout.lap("map_layout:100")
	ground = GroundHeight.new(self)

func read_grounds_from(rows: WorldRows) -> void:
	LapSpy_map_layout.lap("map_layout:103")
	neighbours = null
	LapSpy_map_layout.lap("map_layout:104")
	ground_rows = rows
	LapSpy_map_layout.lap("map_layout:105")
	grounds = {}
	LapSpy_map_layout.lap("map_layout:106")
	if rows != null:
		LapSpy_map_layout.lap("map_layout:107")
		rows.keep(GROUND_TABLE, GROUND_ROWS_KEPT)
		LapSpy_map_layout.lap("map_layout:108")
		rows.seal(GROUND_TABLE)

func take_grounds(made: Dictionary) -> void:
	LapSpy_map_layout.lap("map_layout:111")
	neighbours = null
	LapSpy_map_layout.lap("map_layout:112")
	grounds = made
	LapSpy_map_layout.lap("map_layout:113")
	ground_rows = null

func ground_record(id: String) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:116")
	if ground_rows != null:
		LapSpy_map_layout.lap("map_layout:117")
		return ground_rows.row(GROUND_TABLE, id)
	LapSpy_map_layout.lap("map_layout:118")
	var made: Variant = grounds.get(id)
	LapSpy_map_layout.lap("map_layout:119")
	return made if made is Dictionary else NO_RECORD

func has_ground_record(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:122")
	return ground_rows.has(GROUND_TABLE, id) if ground_rows != null else grounds.has(id)

func has_ground_records() -> bool:
	LapSpy_map_layout.lap("map_layout:125")
	return ground_rows.count(GROUND_TABLE) > 0 if ground_rows != null else not grounds.is_empty()

func frame_of(id: String) -> StringName:
	LapSpy_map_layout.lap("map_layout:128")
	if not BuildClock.on:
		LapSpy_map_layout.lap("map_layout:129")
		return _frame_of_body(id)
	LapSpy_map_layout.lap("map_layout:130")
	var clock_at: int = BuildClock.enter()
	LapSpy_map_layout.lap("map_layout:131")
	var result: StringName = _frame_of_body(id)
	LapSpy_map_layout.lap("map_layout:132")
	BuildClock.leave(&"layout.frame_of", clock_at)
	LapSpy_map_layout.lap("map_layout:133")
	return result

func _frame_of_body(id: String) -> StringName:
	LapSpy_map_layout.lap("map_layout:136")
	if frames.frame_of.is_empty():
		LapSpy_map_layout.lap("map_layout:137")
		return WORLD
	LapSpy_map_layout.lap("map_layout:138")
	if not rects.realised.is_empty() and rects.realised.has(id):
		LapSpy_map_layout.lap("map_layout:139")
		return rects.realised[id]
	LapSpy_map_layout.lap("map_layout:140")
	return frames.frame_of.get(id, WORLD)

func space_of(id: String) -> StringName:
	LapSpy_map_layout.lap("map_layout:143")
	if frames.frame_of.is_empty():
		LapSpy_map_layout.lap("map_layout:144")
		return WORLD
	LapSpy_map_layout.lap("map_layout:145")
	return frames.frame_of.get(id, WORLD)

func group_of(id: String) -> StringName:
	LapSpy_map_layout.lap("map_layout:148")
	return frames.group_of.get(id, WORLD) if not frames.group_of.is_empty() else WORLD

func is_group(id: StringName) -> bool:
	LapSpy_map_layout.lap("map_layout:151")
	return frames.groups.has(id)

func group_ids() -> Array[StringName]:
	LapSpy_map_layout.lap("map_layout:154")
	var ids: Array[StringName] = []
	LapSpy_map_layout.lap("map_layout:155")
	ids.assign(frames.groups.keys())
	LapSpy_map_layout.lap("map_layout:156")
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	LapSpy_map_layout.lap("map_layout:157")
	return ids

func editing_space_of(id: String) -> StringName:
	LapSpy_map_layout.lap("map_layout:160")
	var group: StringName = group_of(id)
	LapSpy_map_layout.lap("map_layout:161")
	return group if group != WORLD else space_of(id)

func realised(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:164")
	return not rects.realised.is_empty() and rects.realised.has(id)

func local_position(id: String) -> Vector3:
	LapSpy_map_layout.lap("map_layout:167")
	return Vector3(cell_of(id)) + Vector3(0.0, 0.0, ground.room_floor(id) / Grid.LEVEL_HEIGHT)

func cell_of(id: String) -> Vector3i:
	LapSpy_map_layout.lap("map_layout:170")
	if not BuildClock.on:
		LapSpy_map_layout.lap("map_layout:171")
		return _cell_of_body(id)
	LapSpy_map_layout.lap("map_layout:172")
	var clock_at: int = BuildClock.enter()
	LapSpy_map_layout.lap("map_layout:173")
	var result: Vector3i = _cell_of_body(id)
	LapSpy_map_layout.lap("map_layout:174")
	BuildClock.leave(&"layout.cell_of", clock_at)
	LapSpy_map_layout.lap("map_layout:175")
	return result

func _cell_of_body(id: String) -> Vector3i:
	LapSpy_map_layout.lap("map_layout:178")
	if not places.local.is_empty() and places.local.has(id):
		LapSpy_map_layout.lap("map_layout:179")
		return places.local[id]
	LapSpy_map_layout.lap("map_layout:180")
	return room_table.coordinate(id)

func rooms_at(frame: StringName, cell: Vector3i) -> Array:
	LapSpy_map_layout.lap("map_layout:183")
	if frame == WORLD:
		LapSpy_map_layout.lap("map_layout:184")
		if not _cells_laid:
			LapSpy_map_layout.lap("map_layout:185")
			return room_table.rooms_at(cell)
		LapSpy_map_layout.lap("map_layout:186")
		return _laid_cells[cell] if _laid_cells.has(cell) else NOBODY
	LapSpy_map_layout.lap("map_layout:187")
	if not frames.cells.has(frame):
		LapSpy_map_layout.lap("map_layout:188")
		return NOBODY
	LapSpy_map_layout.lap("map_layout:189")
	var here: Dictionary = frames.cells[frame]
	LapSpy_map_layout.lap("map_layout:190")
	return here[cell] if here.has(cell) else NOBODY

const BESIDE_GAP: float = 0.02
const BESIDE_OVERLAP: float = 0.25

func index_of(frame: StringName) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:196")
	if frame == WORLD:
		LapSpy_map_layout.lap("map_layout:197")
		return _world_cells
	LapSpy_map_layout.lap("map_layout:198")
	return frames.cells.get(frame, {})

func _unlaid_cells() -> Dictionary[Vector3i, Array]:
	LapSpy_map_layout.lap("map_layout:201")
	if _table_cells_for != room_table.revision:
		LapSpy_map_layout.lap("map_layout:202")
		_table_cells = room_table.cell_index()
		LapSpy_map_layout.lap("map_layout:203")
		_table_cells_for = room_table.revision
	LapSpy_map_layout.lap("map_layout:204")
	return _table_cells

const RECT_EPSILON: float = 0.001

func rect_of(id: String) -> Rect2:
	LapSpy_map_layout.lap("map_layout:209")
	var size: Vector2 = dims_of(id)
	LapSpy_map_layout.lap("map_layout:210")
	return Rect2(centre_of(id) - size * 0.5, size)

func rect_in(id: String, frame: StringName) -> Rect2:
	LapSpy_map_layout.lap("map_layout:213")
	if not rects.realised.is_empty() and rects.realised.has(id) and frame != rects.realised[id]:
		LapSpy_map_layout.lap("map_layout:214")
		return RectIndex.authored_rect(self, id)
	LapSpy_map_layout.lap("map_layout:215")
	return rect_of(id)

func centre_of(id: String) -> Vector2:
	LapSpy_map_layout.lap("map_layout:218")
	if rects.centres.has(id):
		LapSpy_map_layout.lap("map_layout:219")
		return rects.centres[id]
	LapSpy_map_layout.lap("map_layout:220")
	var cell: Vector3i = cell_of(id)
	LapSpy_map_layout.lap("map_layout:221")
	return Vector2(cell.x, cell.y)

func dims_of(id: String) -> Vector2:
	LapSpy_map_layout.lap("map_layout:224")
	return rects.sizes.get(id, Vector2.ONE)

func hand_built_floor(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:227")
	var entry: Variant = places.hand.get(id)
	LapSpy_map_layout.lap("map_layout:228")
	return entry is Dictionary and bool((entry as Dictionary).get("built_floor", false))

func scale_of(id: String) -> float:
	LapSpy_map_layout.lap("map_layout:231")
	if rects.scales.has(id):
		LapSpy_map_layout.lap("map_layout:232")
		return rects.scales[id]
	LapSpy_map_layout.lap("map_layout:233")
	if inside_instance(id):
		LapSpy_map_layout.lap("map_layout:234")
		return 1.0
	LapSpy_map_layout.lap("map_layout:235")
	var size: Vector2 = dims_of(id)
	LapSpy_map_layout.lap("map_layout:236")
	return minf(1.0, sqrt(size.x * size.y))

func inside_instance(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:239")
	var space: StringName = space_of(id)
	LapSpy_map_layout.lap("map_layout:240")
	return space != WORLD and not rects.realised.has(id) and not miniature_space(space)

func storey_of(id: String) -> int:
	LapSpy_map_layout.lap("map_layout:243")
	return cell_of(id).z

func cells_under(id: String) -> Array[Vector3i]:
	LapSpy_map_layout.lap("map_layout:246")
	return RectIndex.rect_cells(rect_of(id), storey_of(id))

func taken_by(rect: Rect2, frame: StringName, storey: int, except: Array = [], lift: float = NAN) -> Array[String]:
	LapSpy_map_layout.lap("map_layout:249")
	var found: Array[String] = []
	LapSpy_map_layout.lap("map_layout:250")
	var index: Dictionary = index_of(frame)
	LapSpy_map_layout.lap("map_layout:251")
	if index.is_empty():
		LapSpy_map_layout.lap("map_layout:252")
		return found
	LapSpy_map_layout.lap("map_layout:253")
	for cell: Vector3i in RectIndex.rect_cells(rect, storey):
		LapSpy_map_layout.lap("map_layout:254")
		if not index.has(cell):
			LapSpy_map_layout.lap("map_layout:255")
			continue
		LapSpy_map_layout.lap("map_layout:256")
		for room: String in index[cell]:
			LapSpy_map_layout.lap("map_layout:257")
			if not found.has(room) and not except.has(room) and RectIndex.rects_overlap(rect_in(room, frame), rect) \
					and (is_nan(lift) or RectIndex.same_band(ground.raise_of(room), lift)):
				LapSpy_map_layout.lap("map_layout:259")
				found.append(room)
	LapSpy_map_layout.lap("map_layout:260")
	return found

func is_free(rect: Rect2, frame: StringName, storey: int, except: Array = [], lift: float = NAN) -> bool:
	LapSpy_map_layout.lap("map_layout:263")
	var index: Dictionary = index_of(frame)
	LapSpy_map_layout.lap("map_layout:264")
	if index.is_empty():
		LapSpy_map_layout.lap("map_layout:265")
		return true
	LapSpy_map_layout.lap("map_layout:266")
	for cell: Vector3i in RectIndex.rect_cells(rect, storey):
		LapSpy_map_layout.lap("map_layout:267")
		if not index.has(cell):
			LapSpy_map_layout.lap("map_layout:268")
			continue
		LapSpy_map_layout.lap("map_layout:269")
		for room: String in index[cell]:
			LapSpy_map_layout.lap("map_layout:270")
			if not except.has(room) and RectIndex.rects_overlap(rect_in(room, frame), rect) and (is_nan(lift) or RectIndex.same_band(ground.raise_of(room), lift)):
				LapSpy_map_layout.lap("map_layout:271")
				return false
	LapSpy_map_layout.lap("map_layout:272")
	return true

func index_world_without(held: Dictionary[String, StringName]) -> void:
	LapSpy_map_layout.lap("map_layout:275")
	neighbours = null
	LapSpy_map_layout.lap("map_layout:276")
	if held.is_empty():
		LapSpy_map_layout.lap("map_layout:277")
		_laid_cells = {}
		LapSpy_map_layout.lap("map_layout:278")
		_cells_laid = false
		LapSpy_map_layout.lap("map_layout:279")
		return
	LapSpy_map_layout.lap("map_layout:280")
	_world_cells = room_table.cell_index()
	LapSpy_map_layout.lap("map_layout:281")
	var emptied: Dictionary[Vector3i, bool] = {}
	LapSpy_map_layout.lap("map_layout:282")
	for room: String in held:
		LapSpy_map_layout.lap("map_layout:283")
		emptied[mmapper_cell(room)] = true
	LapSpy_map_layout.lap("map_layout:284")
	for cell: Vector3i in emptied:
		LapSpy_map_layout.lap("map_layout:285")
		var left: Array = []
		LapSpy_map_layout.lap("map_layout:286")
		for room: String in room_table.rooms_at(cell):
			LapSpy_map_layout.lap("map_layout:287")
			if not held.has(room):
				LapSpy_map_layout.lap("map_layout:288")
				left.append(room)
		LapSpy_map_layout.lap("map_layout:289")
		if left.is_empty():
			LapSpy_map_layout.lap("map_layout:290")
			_laid_cells.erase(cell)
		else:
			LapSpy_map_layout.lap("map_layout:292")
			_laid_cells[cell] = left

func own_world_cells() -> Dictionary:
	LapSpy_map_layout.lap("map_layout:295")
	neighbours = null
	LapSpy_map_layout.lap("map_layout:296")
	if not _cells_laid:
		LapSpy_map_layout.lap("map_layout:297")
		_world_cells = room_table.cell_index()
	LapSpy_map_layout.lap("map_layout:298")
	return _world_cells

func frame_transform(frame: StringName) -> Transform3D:
	LapSpy_map_layout.lap("map_layout:301")
	var record: Dictionary = frames.spaces.get(frame, {})
	LapSpy_map_layout.lap("map_layout:302")
	return record.get("transform", Transform3D.IDENTITY)

func chain_of(frame: StringName) -> Transform3D:
	LapSpy_map_layout.lap("map_layout:305")
	return frames.chain.get(frame, Transform3D.IDENTITY)

class Neighbours:
	var starts: PackedInt32Array
	var rooms: PackedInt32Array
	var table: RoomTable
	var revision: int
	var layout_version: int
	var places_version: int

	func _init(layout: MapLayout, offsets: PackedInt32Array, targets: PackedInt32Array) -> void:
		starts = offsets
		rooms = targets
		table = layout.room_table
		revision = table.revision
		layout_version = layout.version
		places_version = layout.places.version

	func beside(row: int, side: int) -> Array[String]:
		var at: int = row * 4 + side
		var found: Array[String] = []
		for slot: int in range(starts[at], starts[at + 1]):
			found.append(table.id_at(rooms[slot]))
		return found

var neighbours: Neighbours

func has_neighbours() -> bool:
	LapSpy_map_layout.lap("map_layout:333")
	return neighbours != null and neighbours.layout_version == version and neighbours.places_version == places.version \
		and neighbours.table == room_table and neighbours.revision == room_table.revision

func beside(id: String, side: int) -> Array:
	LapSpy_map_layout.lap("map_layout:337")
	if not BuildClock.on:
		LapSpy_map_layout.lap("map_layout:338")
		return _beside_body(id, side)
	LapSpy_map_layout.lap("map_layout:339")
	var clock_at: int = BuildClock.enter()
	LapSpy_map_layout.lap("map_layout:340")
	var result: Array = _beside_body(id, side)
	LapSpy_map_layout.lap("map_layout:341")
	BuildClock.leave(&"layout.beside", clock_at)
	LapSpy_map_layout.lap("map_layout:342")
	return result

const ABOVE_STOREYS: int = 2
const ABOVE_REACH: float = 2.5

func floor_height(id: String) -> float:
	LapSpy_map_layout.lap("map_layout:348")
	return local_position(id).z * Grid.LEVEL_HEIGHT

func stands_over_reach(id: String, side: int, depth: float, except: Array, low_extra: float, high_extra: float) -> bool:
	LapSpy_map_layout.lap("map_layout:351")
	var index: Dictionary = index_of(frame_of(id))
	LapSpy_map_layout.lap("map_layout:352")
	if index.is_empty():
		LapSpy_map_layout.lap("map_layout:353")
		return false
	LapSpy_map_layout.lap("map_layout:354")
	var region: Rect2 = RectIndex.reach_strip(rect_of(id), side, depth, low_extra, high_extra)
	LapSpy_map_layout.lap("map_layout:355")
	var storey: int = storey_of(id)
	LapSpy_map_layout.lap("map_layout:356")
	var scale: float = scale_of(id)
	LapSpy_map_layout.lap("map_layout:357")
	var floor_here: float = floor_height(id)
	LapSpy_map_layout.lap("map_layout:358")
	var seen: Dictionary[String, bool] = {}
	LapSpy_map_layout.lap("map_layout:359")
	for up: int in range(ABOVE_STOREYS + 1):
		LapSpy_map_layout.lap("map_layout:360")
		for cell: Vector3i in RectIndex.rect_cells(region, storey + up):
			LapSpy_map_layout.lap("map_layout:361")
			for room: String in index.get(cell, NOBODY):
				LapSpy_map_layout.lap("map_layout:362")
				if room == id or seen.has(room) or except.has(room):
					LapSpy_map_layout.lap("map_layout:363")
					continue
				LapSpy_map_layout.lap("map_layout:364")
				seen[room] = true
				LapSpy_map_layout.lap("map_layout:365")
				if RectIndex.rects_overlap(region, rect_of(room)):
					LapSpy_map_layout.lap("map_layout:366")
					var gap: float = floor_height(room) - floor_here
					LapSpy_map_layout.lap("map_layout:367")
					if gap >= Grid.LEVEL_HEIGHT * 0.5 * scale and gap < Grid.LEVEL_HEIGHT * ABOVE_REACH * scale:
						LapSpy_map_layout.lap("map_layout:368")
						return true
	LapSpy_map_layout.lap("map_layout:369")
	return false

func _beside_body(id: String, side: int) -> Array:
	LapSpy_map_layout.lap("map_layout:372")
	if frames.frame_of.is_empty() and places.local.is_empty() and rects.sizes.is_empty() and rects.centres.is_empty():
		LapSpy_map_layout.lap("map_layout:373")
		return room_table.rooms_at(room_table.coordinate(id) + Grid.OFFSETS[side])
	LapSpy_map_layout.lap("map_layout:374")
	if has_neighbours() and side >= 0 and side < 4:
		LapSpy_map_layout.lap("map_layout:375")
		var row: int = room_table.number_of(id)
		LapSpy_map_layout.lap("map_layout:376")
		if row >= 0:
			LapSpy_map_layout.lap("map_layout:377")
			return neighbours.beside(row, side)
	LapSpy_map_layout.lap("map_layout:378")
	return _beside_geometry(id, side)

func _beside_geometry(id: String, side: int) -> Array:
	LapSpy_map_layout.lap("map_layout:381")
	var frame: StringName = frame_of(id)
	LapSpy_map_layout.lap("map_layout:382")
	if frame != WORLD:
		LapSpy_map_layout.lap("map_layout:383")
		var on_hill: Array = ground_record(id).get("hb", [])
		LapSpy_map_layout.lap("map_layout:384")
		if on_hill.size() == 4:
			LapSpy_map_layout.lap("map_layout:385")
			return (on_hill[side] as Array).duplicate()
	LapSpy_map_layout.lap("map_layout:386")
	var index: Dictionary = index_of(frame)
	LapSpy_map_layout.lap("map_layout:387")
	var rect: Rect2 = rect_of(id)
	LapSpy_map_layout.lap("map_layout:388")
	var found: Array = []
	LapSpy_map_layout.lap("map_layout:389")
	var banded: bool = not lifted.lifts.is_empty()
	LapSpy_map_layout.lap("map_layout:390")
	for cell: Vector3i in RectIndex.rect_cells(RectIndex.side_strip(rect, side), storey_of(id)):
		LapSpy_map_layout.lap("map_layout:391")
		if not index.has(cell):
			LapSpy_map_layout.lap("map_layout:392")
			continue
		LapSpy_map_layout.lap("map_layout:393")
		for room: String in index[cell]:
			LapSpy_map_layout.lap("map_layout:394")
			var other: Rect2 = rect_of(room)
			LapSpy_map_layout.lap("map_layout:395")
			if room != id and not found.has(room) and RectIndex.stands_across(rect, other, side) and (not banded or ground.same_band(id, room)) \
					and (not banded or not RectIndex.rects_overlap(rect, other)):
				LapSpy_map_layout.lap("map_layout:397")
				found.append(room)
	LapSpy_map_layout.lap("map_layout:398")
	return found

func edge_cells(id: String, side: int) -> Array[Vector3i]:
	LapSpy_map_layout.lap("map_layout:401")
	if not rects.sizes.has(id) and not rects.centres.has(id):
		LapSpy_map_layout.lap("map_layout:402")
		return [cell_of(id) + Grid.OFFSETS[side]]
	LapSpy_map_layout.lap("map_layout:403")
	return RectIndex.rect_cells(RectIndex.side_strip(rect_of(id), side), storey_of(id))

func around_cell(id: String, dx: int, dy: int) -> Vector3i:
	LapSpy_map_layout.lap("map_layout:406")
	var own: Vector3i = cell_of(id)
	LapSpy_map_layout.lap("map_layout:407")
	if not rects.sizes.has(id) and not rects.centres.has(id):
		LapSpy_map_layout.lap("map_layout:408")
		return own + Vector3i(dx, dy, 0)
	LapSpy_map_layout.lap("map_layout:409")
	var rect: Rect2 = rect_of(id)
	LapSpy_map_layout.lap("map_layout:410")
	var middle: Vector3i = RectIndex.centre_cell(rect.get_center(), own.z)
	LapSpy_map_layout.lap("map_layout:411")
	var x: int = floori(rect.position.x - 0.01 + 0.5) if dx < 0 else floori(rect.end.x + 0.01 + 0.5) if dx > 0 else middle.x
	LapSpy_map_layout.lap("map_layout:412")
	var y: int = floori(rect.position.y - 0.01 + 0.5) if dy < 0 else floori(rect.end.y + 0.01 + 0.5) if dy > 0 else middle.y
	LapSpy_map_layout.lap("map_layout:413")
	return Vector3i(x, y, own.z)

func corner_cell(id: String, dx: int, dy: int, across: Vector2i) -> Vector3i:
	LapSpy_map_layout.lap("map_layout:416")
	var own: Vector3i = cell_of(id)
	LapSpy_map_layout.lap("map_layout:417")
	if not rects.sizes.has(id) and not rects.centres.has(id):
		LapSpy_map_layout.lap("map_layout:418")
		return own + Vector3i(across.x, across.y, 0)
	LapSpy_map_layout.lap("map_layout:419")
	var rect: Rect2 = rect_of(id)
	LapSpy_map_layout.lap("map_layout:420")
	var column: int = floori(rect.position.x + 0.01 + 0.5) if dx < 0 else floori(rect.end.x - 0.01 + 0.5)
	LapSpy_map_layout.lap("map_layout:421")
	var row: int = floori(rect.position.y + 0.01 + 0.5) if dy < 0 else floori(rect.end.y - 0.01 + 0.5)
	LapSpy_map_layout.lap("map_layout:422")
	return Vector3i(column + across.x, row + across.y, own.z)

func size_of(id: String) -> Vector2i:
	LapSpy_map_layout.lap("map_layout:425")
	if not rects.sizes.has(id):
		LapSpy_map_layout.lap("map_layout:426")
		return Vector2i.ONE
	LapSpy_map_layout.lap("map_layout:427")
	var size: Vector2 = rects.sizes[id]
	LapSpy_map_layout.lap("map_layout:428")
	return Vector2i(maxi(1, ceili(size.x - RECT_EPSILON)), maxi(1, ceili(size.y - RECT_EPSILON)))

func side_length(id: String, side: int) -> int:
	LapSpy_map_layout.lap("map_layout:431")
	var size: Vector2i = size_of(id)
	LapSpy_map_layout.lap("map_layout:432")
	return size.y if side % 2 == 0 else size.x

const NO_CROSSING := Vector2(NAN, NAN)

const CROSSING_SHIFT: float = 2.0
const CROSSING_ROOM: float = 5.8

func hand_position(id: String) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:440")
	var entry: Variant = places.hand.get(id)
	LapSpy_map_layout.lap("map_layout:441")
	if not entry is Dictionary:
		LapSpy_map_layout.lap("map_layout:442")
		return {}
	LapSpy_map_layout.lap("map_layout:443")
	var result: Dictionary = {"at": Vector3i.ZERO, "exact": Vector3.ZERO, "frame": "", "was": null, "keep": bool(entry.get("keep", false))}
	LapSpy_map_layout.lap("map_layout:444")
	var base: Vector3i = mmapper_cell(id) if room_table.has(id) else Vector3i.ZERO
	LapSpy_map_layout.lap("map_layout:445")
	if entry.get("at") is Array and (entry["at"] as Array).size() >= 2:
		LapSpy_map_layout.lap("map_layout:446")
		var at: Array = entry["at"]
		LapSpy_map_layout.lap("map_layout:447")
		var exact := Vector3(float(at[0]), float(at[1]), float(at[2]) if at.size() > 2 else float(base.z))
		LapSpy_map_layout.lap("map_layout:448")
		result["exact"] = exact
		LapSpy_map_layout.lap("map_layout:449")
		result["at"] = RectIndex.centre_cell(Vector2(exact.x, exact.y), roundi(exact.z))
	elif not bool(result["keep"]):
		LapSpy_map_layout.lap("map_layout:451")
		return {}
	LapSpy_map_layout.lap("map_layout:452")
	if entry.get("was") is Array and (entry["was"] as Array).size() >= 2:
		LapSpy_map_layout.lap("map_layout:453")
		var was: Array = entry["was"]
		LapSpy_map_layout.lap("map_layout:454")
		result["was"] = Vector3i(roundi(float(was[0])), roundi(float(was[1])), roundi(float(was[2])) if was.size() > 2 else base.z)
	LapSpy_map_layout.lap("map_layout:455")
	return result

func hand_local(id: String) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:458")
	var entry: Variant = places.hand.get(id)
	LapSpy_map_layout.lap("map_layout:459")
	var local: Variant = (entry as Dictionary).get("local") if entry is Dictionary else null
	LapSpy_map_layout.lap("map_layout:460")
	if not local is Dictionary or not (local as Dictionary).get("at") is Array or ((local as Dictionary)["at"] as Array).size() < 2:
		LapSpy_map_layout.lap("map_layout:461")
		return {}
	LapSpy_map_layout.lap("map_layout:462")
	var base: Vector3i = mmapper_cell(id) if room_table.has(id) else Vector3i.ZERO
	LapSpy_map_layout.lap("map_layout:463")
	var at: Array = local["at"]
	LapSpy_map_layout.lap("map_layout:464")
	var exact := Vector3(float(at[0]), float(at[1]), float(at[2]) if at.size() > 2 else float(base.z))
	LapSpy_map_layout.lap("map_layout:465")
	var result: Dictionary = {"at": RectIndex.centre_cell(Vector2(exact.x, exact.y), roundi(exact.z)), "exact": exact,
		"frame": str(local.get("space", "")), "was": null, "keep": false, "field": "local"}
	LapSpy_map_layout.lap("map_layout:467")
	if local.get("was") is Array and (local["was"] as Array).size() >= 2:
		LapSpy_map_layout.lap("map_layout:468")
		var was: Array = local["was"]
		LapSpy_map_layout.lap("map_layout:469")
		result["was"] = Vector3i(roundi(float(was[0])), roundi(float(was[1])), roundi(float(was[2])) if was.size() > 2 else base.z)
	LapSpy_map_layout.lap("map_layout:470")
	return result

func kept(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:473")
	var entry: Variant = places.hand.get(id)
	LapSpy_map_layout.lap("map_layout:474")
	return entry is Dictionary and bool((entry as Dictionary).get("keep", false))

func moved(id: String) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:477")
	return places.moved.get(id, {})

func moved_rooms() -> Dictionary[String, Dictionary]:
	LapSpy_map_layout.lap("map_layout:480")
	return places.moved

func share_caches(other: MapLayout) -> void:
	LapSpy_map_layout.lap("map_layout:483")
	if other == null:
		LapSpy_map_layout.lap("map_layout:484")
		return
	LapSpy_map_layout.lap("map_layout:485")
	if other.places.misplaced_rooms == room_table.size():
		LapSpy_map_layout.lap("map_layout:486")
		places.misplaced = other.places.misplaced
		LapSpy_map_layout.lap("map_layout:487")
		places.misplaced_rooms = other.places.misplaced_rooms
	LapSpy_map_layout.lap("map_layout:488")
	if not other.frames.incoming.is_empty() and other.frames.incoming_rooms == room_table.size():
		LapSpy_map_layout.lap("map_layout:489")
		frames.incoming = other.frames.incoming
		LapSpy_map_layout.lap("map_layout:490")
		frames.incoming_rooms = other.frames.incoming_rooms
	LapSpy_map_layout.lap("map_layout:491")
	version = other.version
	LapSpy_map_layout.lap("map_layout:492")
	places.version = other.places.version
	LapSpy_map_layout.lap("map_layout:493")
	surface_version = other.surface_version
	LapSpy_map_layout.lap("map_layout:494")
	elevation_version = other.elevation_version

func diff_tables() -> Dictionary:
	LapSpy_map_layout.lap("map_layout:497")
	return {"rooms": {"local": places.local, "centres": rects.centres, "sizes": rects.sizes, "scales": rects.scales, "frame_of": frames.frame_of,
		"realised": rects.realised, "subs": lifted.subs, "lifts": lifted.lifts},
		"spaces": frames.spaces, "claims": claimed.cells.get(WORLD, {}), "children": frames.children.get(WORLD, []), "fronts_from": frames.fronts_from, "side_doors": doors.side_doors}

func water(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:502")
	return terrain_of(id) in Vocab.terrain("water")

func deathtrap(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:505")
	return "DEATHTRAP" in room_table.values(id, "loadflag")

func fall_cell(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:508")
	return falls.has(id)

func undrawn(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:511")
	return deathtrap(id) and (fall_cell(id) or (room_table.name_of(id) + room_table.field(id, "description")).strip_edges().is_empty())

func death_words(id: String) -> String:
	LapSpy_map_layout.lap("map_layout:514")
	return RoomWords.normalize(room_table.name_of(id) + RoomWords.SEAM + room_table.field(id, "description"))

const WALK_REACH: float = Grid.SIZE
const WALK_FACING: float = 0.7
const WALK_SAMPLE: float = 1.0
const WALK_ASIDE: float = 0.25
const WALK_RISE: float = 2.0 * Grid.LEVEL_HEIGHT

func has_land() -> bool:
	LapSpy_map_layout.lap("map_layout:523")
	return land.sampler.is_valid()

func set_bridges(bridges: Array) -> void:
	LapSpy_map_layout.lap("map_layout:526")
	land.bridges.clear()
	LapSpy_map_layout.lap("map_layout:527")
	for id: Variant in bridges:
		LapSpy_map_layout.lap("map_layout:528")
		land.bridges[str(id)] = true

func is_bridge(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:531")
	return land.bridges.has(id)

func bridge_ids() -> Array[String]:
	LapSpy_map_layout.lap("map_layout:534")
	var ids: Array[String] = []
	LapSpy_map_layout.lap("map_layout:535")
	ids.assign(land.bridges.keys())
	LapSpy_map_layout.lap("map_layout:536")
	return ids

func deck_pairs() -> Dictionary[String, Array]:
	LapSpy_map_layout.lap("map_layout:539")
	return land.decks

func under_bridges() -> Dictionary[String, Array]:
	LapSpy_map_layout.lap("map_layout:542")
	return land.under

func set_decks(decks: Dictionary) -> void:
	LapSpy_map_layout.lap("map_layout:545")
	land.decks.clear()
	LapSpy_map_layout.lap("map_layout:546")
	for id: Variant in decks:
		LapSpy_map_layout.lap("map_layout:547")
		land.decks[str(id)] = (decks[id] as Array).duplicate()
	LapSpy_map_layout.lap("map_layout:548")
	surface_version += 1

func is_deck(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:551")
	return land.decks.has(id) and river_under(self, id).is_empty()

func deck_water(id: String) -> float:
	LapSpy_map_layout.lap("map_layout:554")
	if not is_deck(id) and not (ground.land.surface != null and ground.land.surface.water_decks.has(id)):
		LapSpy_map_layout.lap("map_layout:555")
		return NAN
	LapSpy_map_layout.lap("map_layout:556")
	var level: float = ground.deck_water_of(id)
	LapSpy_map_layout.lap("map_layout:557")
	return level if not is_nan(level) else ground.land_under(id)

func built_or_dug(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:560")
	return Vocab.has_terrain("built_or_dug", terrain_of(id))

var _catalogue_ref: WeakRef = null

func house_floor(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:565")
	return ground.house(id)

func catalogue() -> MapCatalogue:
	LapSpy_map_layout.lap("map_layout:568")
	return _catalogue_ref.get_ref() as MapCatalogue if _catalogue_ref != null else null

func on_its_ground(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:571")
	return ground.own_ground(id)

func terrain_of(id: String) -> String:
	LapSpy_map_layout.lap("map_layout:574")
	return room_table.field(id, "terrain", "FIELD")

func water_down(id: String, way: String) -> bool:
	LapSpy_map_layout.lap("map_layout:577")
	return way == "down" and room_table.has(id) and Vocab.has_terrain("water_deep_and_under", terrain_of(id))

func has_elevation() -> bool:
	LapSpy_map_layout.lap("map_layout:580")
	return not land.elevation.is_empty()

func elevation_record(id: String) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:583")
	return land.elevation_records.get(id, {})

func space(id: StringName) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:586")
	if frames.spaces.has(id):
		LapSpy_map_layout.lap("map_layout:587")
		return frames.spaces[id]
	LapSpy_map_layout.lap("map_layout:588")
	return frames.groups.get(id, {})

func family_of(id: StringName) -> String:
	LapSpy_map_layout.lap("map_layout:591")
	return str(space(id).get("family", ""))

func parent_of(frame: StringName) -> StringName:
	LapSpy_map_layout.lap("map_layout:594")
	return StringName(str(space(frame).get("parent", WORLD)))

func footprint_level(cell: Vector3i) -> float:
	LapSpy_map_layout.lap("map_layout:597")
	var space: Variant = (claimed.cells.get(WORLD, {}) as Dictionary).get(cell)
	LapSpy_map_layout.lap("map_layout:598")
	if space == null or not frames.spaces.has(space):
		LapSpy_map_layout.lap("map_layout:599")
		return NAN
	LapSpy_map_layout.lap("map_layout:600")
	return float(frames.spaces[space].get("land", NAN))

func covered(frame: StringName, cell: Vector3i) -> bool:
	LapSpy_map_layout.lap("map_layout:603")
	return (claimed.cells.get(frame, {}) as Dictionary).has(cell)

func mmapper_cell(id: String) -> Vector3i:
	LapSpy_map_layout.lap("map_layout:606")
	return room_table.coordinate(id)

var doors := SpaceDoors.new()

func portals_of(id: StringName) -> Array:
	LapSpy_map_layout.lap("map_layout:611")
	return doors.portals.get(id, [])

func portal(id: StringName, key: String) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:614")
	for found: Dictionary in portals_of(id):
		LapSpy_map_layout.lap("map_layout:615")
		if str(found["key"]) == key:
			LapSpy_map_layout.lap("map_layout:616")
			return found
	LapSpy_map_layout.lap("map_layout:617")
	return {}

func front_portal(id: StringName) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:620")
	var found: Array = portals_of(id)
	LapSpy_map_layout.lap("map_layout:621")
	return found[0] if not found.is_empty() and bool((found[0] as Dictionary)["front"]) else {}

func front_way(id: StringName) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:624")
	return doors.front_ways.get(id, {})

func portals_from(room: String) -> Array:
	LapSpy_map_layout.lap("map_layout:627")
	return doors.portals_from.get(room, [])

func window_of(id: StringName) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:630")
	var front: Dictionary = front_portal(id)
	LapSpy_map_layout.lap("map_layout:631")
	return front if str(front.get("look", "")) == "window" else {}

func side_door(id: String, side: int) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:634")
	var door: Dictionary = (doors.side_doors.get(id, {}) as Dictionary).get(side, {})
	LapSpy_map_layout.lap("map_layout:635")
	return {} if bool(door.get("marker", false)) else door

func door_only(id: String, side: int) -> StringName:
	LapSpy_map_layout.lap("map_layout:638")
	return StringName(str((doors.door_only.get(id, {}) as Dictionary).get(side, "")))

func way_door(id: String, direction: String) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:641")
	return (doors.way_doors.get(id, {}) as Dictionary).get(direction, {})

func side_doors_of(id: String) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:644")
	var found: Dictionary = {}
	LapSpy_map_layout.lap("map_layout:645")
	var at: Dictionary = doors.side_doors.get(id, {})
	LapSpy_map_layout.lap("map_layout:646")
	for side: int in at:
		LapSpy_map_layout.lap("map_layout:647")
		if not bool((at[side] as Dictionary).get("marker", false)):
			LapSpy_map_layout.lap("map_layout:648")
			found[side] = at[side]
	LapSpy_map_layout.lap("map_layout:649")
	return found

func side_models_of(id: String) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:652")
	return doors.side_doors.get(id, {})

func side_portal(id: String, side: int) -> Dictionary:
	LapSpy_map_layout.lap("map_layout:655")
	for found: Dictionary in portals_from(id):
		LapSpy_map_layout.lap("map_layout:656")
		if str(found["dir"]) == HORIZONTAL[side] and not bool(found["front"]) and str(found["look"]) == "model":
			LapSpy_map_layout.lap("map_layout:657")
			return found
	LapSpy_map_layout.lap("map_layout:658")
	return {}

func sized_portals() -> Array[Dictionary]:
	LapSpy_map_layout.lap("map_layout:661")
	var found: Array[Dictionary] = []
	LapSpy_map_layout.lap("map_layout:662")
	for room: String in doors.portals_from:
		LapSpy_map_layout.lap("map_layout:663")
		for way: Dictionary in doors.portals_from[room]:
			LapSpy_map_layout.lap("map_layout:664")
			if way.has("sized"):
				LapSpy_map_layout.lap("map_layout:665")
				found.append(way)
	LapSpy_map_layout.lap("map_layout:666")
	return found

var repointed_positions: Array[Dictionary] = []

func build_incoming() -> void:
	LapSpy_map_layout.lap("map_layout:671")
	if frames.incoming_rooms == room_table.size():
		LapSpy_map_layout.lap("map_layout:672")
		return
	LapSpy_map_layout.lap("map_layout:673")
	frames.incoming = {}
	LapSpy_map_layout.lap("map_layout:674")
	frames.incoming_rooms = room_table.size()
	LapSpy_map_layout.lap("map_layout:675")
	for number: int in room_table.size():
		LapSpy_map_layout.lap("map_layout:676")
		var room: String = room_table.id_at(number)
		LapSpy_map_layout.lap("map_layout:677")
		for direction: String in room_table.exits_at(number):
			LapSpy_map_layout.lap("map_layout:678")
			for there: int in room_table.leads_at(number, direction):
				LapSpy_map_layout.lap("map_layout:679")
				var target: String = room_table.id_at(there)
				LapSpy_map_layout.lap("map_layout:680")
				if not frames.incoming.has(target):
					LapSpy_map_layout.lap("map_layout:681")
					frames.incoming[target] = []
				LapSpy_map_layout.lap("map_layout:682")
				(frames.incoming[target] as Array).append(room)

func miniature_space(space: StringName) -> bool:
	LapSpy_map_layout.lap("map_layout:685")
	if space == WORLD or not frames.spaces.has(space):
		LapSpy_map_layout.lap("map_layout:686")
		return false
	LapSpy_map_layout.lap("map_layout:687")
	var record: Dictionary = frames.spaces[space]
	LapSpy_map_layout.lap("map_layout:688")
	var front: Dictionary = front_way(space)
	LapSpy_map_layout.lap("map_layout:689")
	return str(record.get("display", "")) == "miniature" and not str(front.get("room", "")).is_empty() \
		and not str(front.get("dir", "")) in VERTICAL

func drawn_frame(space: StringName) -> StringName:
	LapSpy_map_layout.lap("map_layout:693")
	var frame: StringName = space
	LapSpy_map_layout.lap("map_layout:694")
	var steps: int = 0
	LapSpy_map_layout.lap("map_layout:695")
	if frames.groups.has(frame):
		LapSpy_map_layout.lap("map_layout:696")
		frame = frames.groups[frame]["parent"]
	LapSpy_map_layout.lap("map_layout:697")
	while frame != WORLD and miniature_space(frame) and steps < 64:
		LapSpy_map_layout.lap("map_layout:698")
		frame = frames.spaces[frame]["parent"]
		LapSpy_map_layout.lap("map_layout:699")
		steps += 1
	LapSpy_map_layout.lap("map_layout:700")
	return frame

func realised_any() -> bool:
	LapSpy_map_layout.lap("map_layout:703")
	return not rects.realised.is_empty()

func storey_in_space(id: String) -> int:
	LapSpy_map_layout.lap("map_layout:706")
	return int(lifted.subs.get(id, 0)) if not lifted.subs.is_empty() else 0

func in_open_space(id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:709")
	var space: StringName = space_of(id)
	LapSpy_map_layout.lap("map_layout:710")
	return space != WORLD and frames.spaces.has(space) and bool(frames.spaces[space].get("open", false))

func room_name(id: String) -> String:
	LapSpy_map_layout.lap("map_layout:713")
	return "%s (%s)" % [room_table.name_of(id), id]

func in_miniature(frame: StringName, cell: Vector3i) -> bool:
	LapSpy_map_layout.lap("map_layout:716")
	if frame == WORLD or not frames.spaces.has(frame) or frames.spaces[frame].get("display", "") != "miniature":
		LapSpy_map_layout.lap("map_layout:717")
		return true
	LapSpy_map_layout.lap("map_layout:718")
	var low: Vector3i = frames.spaces[frame]["box"]["low"]
	LapSpy_map_layout.lap("map_layout:719")
	var high: Vector3i = frames.spaces[frame]["box"]["high"]
	LapSpy_map_layout.lap("map_layout:720")
	return cell.x >= low.x and cell.x <= high.x and cell.y >= low.y and cell.y <= high.y

func cell_free(frame: StringName, cell: Vector3i) -> bool:
	LapSpy_map_layout.lap("map_layout:723")
	if not is_free(RectIndex.cell_rect(cell), frame, cell.z):
		LapSpy_map_layout.lap("map_layout:724")
		return false
	LapSpy_map_layout.lap("map_layout:725")
	if doors.side_cell_taken(frame, cell):
		LapSpy_map_layout.lap("map_layout:726")
		return false
	LapSpy_map_layout.lap("map_layout:727")
	return not claimed.cells.has(frame) or not (claimed.cells[frame] as Dictionary).has(cell)

static func room_scale(layout: MapLayout, room_id: String) -> float:
	LapSpy_map_layout.lap("map_layout:730")
	return clampf(layout.scale_of(room_id), 0.01, 1.0)

static func unit_room(layout: MapLayout, room_id: String) -> bool:
	LapSpy_map_layout.lap("map_layout:733")
	var rect: Rect2 = layout.rect_of(room_id)
	LapSpy_map_layout.lap("map_layout:734")
	return rect.size.is_equal_approx(Vector2.ONE) and is_equal_approx(room_scale(layout, room_id), 1.0)

static func resolve_key(layout: MapLayout, key: String) -> String:
	LapSpy_map_layout.lap("map_layout:737")
	if key.begins_with(OverlayKeys.SERVER_PREFIX):
		LapSpy_map_layout.lap("map_layout:738")
		return layout.room_table.by_server(key.trim_prefix(OverlayKeys.SERVER_PREFIX))
	LapSpy_map_layout.lap("map_layout:739")
	return key if layout.room_table.has(key) else ""

static func spaces_over(layout: MapLayout, frame: StringName, cell: Vector3i) -> Array[StringName]:
	LapSpy_map_layout.lap("map_layout:742")
	var found: Array[StringName] = []
	LapSpy_map_layout.lap("map_layout:743")
	var claimed: Variant = (layout.claimed.cells.get(frame, {}) as Dictionary).get(cell)
	LapSpy_map_layout.lap("map_layout:744")
	if claimed != null and layout.frames.spaces.has(claimed) and layout.frames.spaces[claimed]["display"] != "hidden":
		LapSpy_map_layout.lap("map_layout:745")
		found.append(claimed)
	LapSpy_map_layout.lap("map_layout:746")
	for other: Variant in (layout.claimed.touching.get(frame, {}) as Dictionary).get(cell, []):
		LapSpy_map_layout.lap("map_layout:747")
		if not found.has(other) and layout.frames.spaces.has(other) and layout.frames.spaces[other]["display"] != "hidden":
			LapSpy_map_layout.lap("map_layout:748")
			found.append(other)
	LapSpy_map_layout.lap("map_layout:749")
	for room: String in layout.rooms_at(frame, cell):
		LapSpy_map_layout.lap("map_layout:750")
		for space: StringName in layout.frames.fronts_from.get(room, []):
			LapSpy_map_layout.lap("map_layout:751")
			if not found.has(space) and layout.frames.spaces[space]["parent"] == frame and layout.frames.spaces[space]["display"] != "hidden":
				LapSpy_map_layout.lap("map_layout:752")
				found.append(space)
	LapSpy_map_layout.lap("map_layout:753")
	return found

static func register_paths(layout: MapLayout) -> void:
	LapSpy_map_layout.lap("map_layout:756")
	layout.land.under_paths.clear()
	LapSpy_map_layout.lap("map_layout:757")
	layout.land.river_cells.clear()
	LapSpy_map_layout.lap("map_layout:758")
	for record: PathRecord in layout.paths.values():
		LapSpy_map_layout.lap("map_layout:759")
		if not record.river:
			LapSpy_map_layout.lap("map_layout:760")
			continue
		LapSpy_map_layout.lap("map_layout:761")
		if record.kind == PathRecord.UNDER:
			LapSpy_map_layout.lap("map_layout:762")
			if not record.pivot.is_empty() and river_under(layout, record.pivot).is_empty():
				LapSpy_map_layout.lap("map_layout:763")
				layout.land.under_paths[record.pivot] = [record.from, record.to]
		elif record.kind == PathRecord.W and layout.room_table.has(record.from):
			LapSpy_map_layout.lap("map_layout:765")
			var storey: int = layout.cell_of(record.from).z
			LapSpy_map_layout.lap("map_layout:766")
			for cell: Vector2i in record.cells:
				LapSpy_map_layout.lap("map_layout:767")
				layout.land.river_cells[Vector3i(cell.x, cell.y, storey)] = record.from

static func river_under(layout: MapLayout, bridge: String) -> String:
	LapSpy_map_layout.lap("map_layout:770")
	for id: String in layout.land.under:
		LapSpy_map_layout.lap("map_layout:771")
		if str(layout.land.under[id][0]) == bridge:
			LapSpy_map_layout.lap("map_layout:772")
			return id
	LapSpy_map_layout.lap("map_layout:773")
	return ""

static func waters_under(layout: MapLayout, bridge: String) -> Array:
	LapSpy_map_layout.lap("map_layout:776")
	return layout.land.under_paths.get(bridge, []) if layout.paths_drawn else []

static func river_cell(layout: MapLayout, cell: Vector3i) -> String:
	LapSpy_map_layout.lap("map_layout:779")
	return layout.land.river_cells.get(cell, "") if layout.paths_drawn else ""
