class_name StoreyRead
extends RefCounted
const LapSpy_storey_read = preload("res://tools/lap_spy.gd")

static func shown_storeys(layout: MapLayout, space: StringName, body: String) -> Vector2i:
	LapSpy_storey_read.lap("storey_read:5")
	var low: int = lowest_seen(layout, space)
	LapSpy_storey_read.lap("storey_read:6")
	if not layout.lifted.subs.is_empty() and layout.lifted.subs.has(body) and layout.space_of(body) == space:
		LapSpy_storey_read.lap("storey_read:7")
		var storey: int = layout.lifted.subs[body]
		LapSpy_storey_read.lap("storey_read:8")
		return Vector2i(low, storey) if storey >= 0 else Vector2i(storey, storey)
	LapSpy_storey_read.lap("storey_read:9")
	return Vector2i(low, 0)

const BELOW_SEEN: String = "seen"

static func seen_below(layout: MapLayout, space: StringName) -> bool:
	LapSpy_storey_read.lap("storey_read:14")
	if space == MapLayout.WORLD:
		LapSpy_storey_read.lap("storey_read:15")
		return false
	LapSpy_storey_read.lap("storey_read:16")
	var record: Dictionary = layout.space(space)
	LapSpy_storey_read.lap("storey_read:17")
	return str(record.get("display", "")) == "miniature" \
		and str((record.get("entry", {}) as Dictionary).get("below", "")) == BELOW_SEEN

static func lowest_seen(layout: MapLayout, space: StringName) -> int:
	LapSpy_storey_read.lap("storey_read:21")
	if layout.lifted.subs.is_empty() or not seen_below(layout, space):
		LapSpy_storey_read.lap("storey_read:22")
		return 0
	LapSpy_storey_read.lap("storey_read:23")
	var low: int = 0
	LapSpy_storey_read.lap("storey_read:24")
	for room: Variant in layout.space(space).get("members", []):
		LapSpy_storey_read.lap("storey_read:25")
		low = mini(low, int(layout.lifted.subs.get(str(room), 0)))
	LapSpy_storey_read.lap("storey_read:26")
	return low

static func see_through(layout: MapLayout, id: String, drawn: Callable = Callable()) -> bool:
	LapSpy_storey_read.lap("storey_read:29")
	if layout.lifted.subs.is_empty() or int(layout.lifted.subs.get(id, 1)) != 0:
		LapSpy_storey_read.lap("storey_read:30")
		return false
	LapSpy_storey_read.lap("storey_read:31")
	var space: StringName = layout.space_of(id)
	LapSpy_storey_read.lap("storey_read:32")
	if not seen_below(layout, space):
		LapSpy_storey_read.lap("storey_read:33")
		return false
	LapSpy_storey_read.lap("storey_read:34")
	var own: Rect2 = layout.rect_of(id)
	LapSpy_storey_read.lap("storey_read:35")
	for room: Variant in layout.space(space).get("members", []):
		LapSpy_storey_read.lap("storey_read:36")
		if int(layout.lifted.subs.get(str(room), 0)) < 0 and own.intersects(layout.rect_of(str(room))) \
				and (not drawn.is_valid() or bool(drawn.call(str(room)))):
			LapSpy_storey_read.lap("storey_read:38")
			return true
	LapSpy_storey_read.lap("storey_read:39")
	return false

static func drawn_with(layout: MapLayout, id: String, body: String) -> bool:
	LapSpy_storey_read.lap("storey_read:42")
	if layout.lifted.subs.is_empty():
		LapSpy_storey_read.lap("storey_read:43")
		return true
	LapSpy_storey_read.lap("storey_read:44")
	var room: String = id
	LapSpy_storey_read.lap("storey_read:45")
	var steps: int = 0
	LapSpy_storey_read.lap("storey_read:46")
	while layout.lifted.subs.has(room) and steps < 16:
		LapSpy_storey_read.lap("storey_read:47")
		var space: StringName = layout.space_of(room)
		LapSpy_storey_read.lap("storey_read:48")
		var shown: Vector2i = shown_storeys(layout, space, body)
		LapSpy_storey_read.lap("storey_read:49")
		var storey: int = layout.lifted.subs[room]
		LapSpy_storey_read.lap("storey_read:50")
		if storey < shown.x or storey > shown.y:
			LapSpy_storey_read.lap("storey_read:51")
			return false
		LapSpy_storey_read.lap("storey_read:52")
		room = str(layout.front_way(space).get("room", ""))
		LapSpy_storey_read.lap("storey_read:53")
		steps += 1
	LapSpy_storey_read.lap("storey_read:54")
	return true

const BELOW_SHOWN: String = "shown"

static func below_shown(layout: MapLayout, frame: StringName) -> bool:
	LapSpy_storey_read.lap("storey_read:59")
	if frame == MapLayout.WORLD:
		LapSpy_storey_read.lap("storey_read:60")
		return false
	LapSpy_storey_read.lap("storey_read:61")
	return str((layout.space(frame).get("entry", {}) as Dictionary).get("below", "")) == BELOW_SHOWN

static func hill_storey(layout: MapLayout, id: String) -> int:
	LapSpy_storey_read.lap("storey_read:64")
	var storey: int = layout.storey_of(id)
	LapSpy_storey_read.lap("storey_read:65")
	return maxi(storey, int(standing_hill(layout, id).get("storey", storey)))

static func standing_hill(layout: MapLayout, id: String) -> Dictionary:
	LapSpy_storey_read.lap("storey_read:68")
	var entry: Dictionary = TypedRead.dict_of(layout.space(layout.frame_of(id)).get("entry", {}))
	LapSpy_storey_read.lap("storey_read:69")
	var hill: Dictionary = TypedRead.dict_of(entry.get("hillside", {}))
	LapSpy_storey_read.lap("storey_read:70")
	if hill.is_empty():
		LapSpy_storey_read.lap("storey_read:71")
		return {}
	LapSpy_storey_read.lap("storey_read:72")
	var standing: Array = TypedRead.arr_of(hill.get("rooms", [])) + TypedRead.dict_of(hill.get("ramps", {})).keys()
	LapSpy_storey_read.lap("storey_read:73")
	for key: String in RoomKey.every_key(layout.catalogue(), id):
		LapSpy_storey_read.lap("storey_read:74")
		if key in standing:
			LapSpy_storey_read.lap("storey_read:75")
			return hill
	LapSpy_storey_read.lap("storey_read:76")
	return {}

static func open_above(layout: MapLayout, id: String) -> bool:
	LapSpy_storey_read.lap("storey_read:79")
	var frame: StringName = layout.frame_of(id)
	LapSpy_storey_read.lap("storey_read:80")
	if not below_shown(layout, frame):
		LapSpy_storey_read.lap("storey_read:81")
		return false
	LapSpy_storey_read.lap("storey_read:82")
	var top: int = highest_storey(layout, frame)
	LapSpy_storey_read.lap("storey_read:83")
	for cell: Vector3i in layout.cells_under(id):
		LapSpy_storey_read.lap("storey_read:84")
		var falls: int = 0
		LapSpy_storey_read.lap("storey_read:85")
		for storey: int in range(cell.z + 1, top + 1):
			LapSpy_storey_read.lap("storey_read:86")
			for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
				LapSpy_storey_read.lap("storey_read:87")
				if not layout.undrawn(str(other)):
					LapSpy_storey_read.lap("storey_read:88")
					return false
				LapSpy_storey_read.lap("storey_read:89")
				falls += 1
		LapSpy_storey_read.lap("storey_read:90")
		if falls == 0:
			LapSpy_storey_read.lap("storey_read:91")
			return false
	LapSpy_storey_read.lap("storey_read:92")
	return true

static func shaft_cells(layout: MapLayout, frame: StringName, storey: int) -> Array[Vector2i]:
	LapSpy_storey_read.lap("storey_read:95")
	if not below_shown(layout, frame):
		LapSpy_storey_read.lap("storey_read:96")
		return []
	LapSpy_storey_read.lap("storey_read:97")
	var falls: Dictionary[String, Array] = {}
	LapSpy_storey_read.lap("storey_read:98")
	var floors: Dictionary[Vector3i, bool] = {}
	LapSpy_storey_read.lap("storey_read:99")
	falls_and_floors(layout, frame, falls, floors)
	LapSpy_storey_read.lap("storey_read:100")
	return open_columns(falls.values(), floors, storey)

static func falls_and_floors(layout: MapLayout, frame: StringName, falls: Dictionary[String, Array], floors: Dictionary[Vector3i, bool]) -> void:
	LapSpy_storey_read.lap("storey_read:103")
	var catalogue: MapCatalogue = layout.catalogue()
	LapSpy_storey_read.lap("storey_read:104")
	var index: Dictionary = layout.index_of(frame)
	LapSpy_storey_read.lap("storey_read:105")
	for cell: Vector3i in index:
		LapSpy_storey_read.lap("storey_read:106")
		for other: Variant in index[cell]:
			LapSpy_storey_read.lap("storey_read:107")
			var id: String = str(other)
			LapSpy_storey_read.lap("storey_read:108")
			if not layout.undrawn(id) or TileStore.of(catalogue).owns(id):
				LapSpy_storey_read.lap("storey_read:109")
				floors[cell] = true
			elif BakedRooms.look_sky(catalogue, id) == BakedRooms.UNDERGROUND:
				LapSpy_storey_read.lap("storey_read:111")
				falls[id] = layout.cells_under(id)

static func floor_height(layout: MapLayout, frame: StringName, cell: Vector3i) -> float:
	LapSpy_storey_read.lap("storey_read:114")
	var lowest: float = INF
	LapSpy_storey_read.lap("storey_read:115")
	for other: Variant in layout.rooms_at(frame, cell):
		LapSpy_storey_read.lap("storey_read:116")
		if not layout.undrawn(str(other)):
			LapSpy_storey_read.lap("storey_read:117")
			lowest = minf(lowest, layout.ground.stand_height(str(other)))
	LapSpy_storey_read.lap("storey_read:118")
	return lowest

static func shaft_side_top(layout: MapLayout, frame: StringName, beside: Vector2i, end: Vector2) -> float:
	LapSpy_storey_read.lap("storey_read:121")
	var highest: float = -INF
	LapSpy_storey_read.lap("storey_read:122")
	var falling: bool = false
	LapSpy_storey_read.lap("storey_read:123")
	for storey: int in range(lowest_storey(layout, frame), highest_storey(layout, frame) + 1):
		LapSpy_storey_read.lap("storey_read:124")
		var cell := Vector3i(beside.x, beside.y, storey)
		LapSpy_storey_read.lap("storey_read:125")
		falling = falling or layout.rooms_at(frame, cell).any(func(other: Variant) -> bool: return layout.undrawn(str(other)))
		LapSpy_storey_read.lap("storey_read:126")
		var height: float = floor_height(layout, frame, cell)
		LapSpy_storey_read.lap("storey_read:127")
		if height < end.x:
			LapSpy_storey_read.lap("storey_read:128")
			highest = maxf(highest, height)
	LapSpy_storey_read.lap("storey_read:129")
	return highest if falling and highest > end.y else end.x

static func open_columns(falls: Array, floors: Dictionary[Vector3i, bool], storey: int) -> Array[Vector2i]:
	LapSpy_storey_read.lap("storey_read:132")
	var open: Dictionary[Vector2i, bool] = {}
	LapSpy_storey_read.lap("storey_read:133")
	for cells: Array in falls:
		LapSpy_storey_read.lap("storey_read:134")
		var caught: bool = cells.any(func(cell: Vector3i) -> bool:
			return range(storey, cell.z).any(func(level: int) -> bool: return floors.has(Vector3i(cell.x, cell.y, level))))
		LapSpy_storey_read.lap("storey_read:136")
		for cell: Vector3i in cells:
			LapSpy_storey_read.lap("storey_read:137")
			if cell.z >= storey and not caught:
				LapSpy_storey_read.lap("storey_read:138")
				open[Vector2i(cell.x, cell.y)] = true
	LapSpy_storey_read.lap("storey_read:139")
	var columns: Array[Vector2i] = []
	LapSpy_storey_read.lap("storey_read:140")
	columns.assign(open.keys())
	LapSpy_storey_read.lap("storey_read:141")
	return columns

static func highest_storey(layout: MapLayout, frame: StringName) -> int:
	LapSpy_storey_read.lap("storey_read:144")
	var highest: int = 0
	LapSpy_storey_read.lap("storey_read:145")
	var first: bool = true
	LapSpy_storey_read.lap("storey_read:146")
	for cell: Vector3i in layout.index_of(frame):
		LapSpy_storey_read.lap("storey_read:147")
		if first or cell.z > highest:
			LapSpy_storey_read.lap("storey_read:148")
			highest = cell.z
			LapSpy_storey_read.lap("storey_read:149")
			first = false
	LapSpy_storey_read.lap("storey_read:150")
	return highest

const SHAFT_HEADROOM: float = 5.0

const SHAFT_OVERLAP: float = 1.5

const SHAFT_LEAST: float = 0.75

static func shaft_span(layout: MapLayout, id: String, side: int) -> Vector2:
	LapSpy_storey_read.lap("storey_read:159")
	var frame: StringName = layout.frame_of(id)
	LapSpy_storey_read.lap("storey_read:160")
	if not below_shown(layout, frame) or layout.undrawn(id) or not MapLayout.unit_room(layout, id):
		LapSpy_storey_read.lap("storey_read:161")
		return Vector2.ZERO
	LapSpy_storey_read.lap("storey_read:162")
	var across: Array = layout.beside(id, side)
	LapSpy_storey_read.lap("storey_read:163")
	if across.is_empty():
		LapSpy_storey_read.lap("storey_read:164")
		return Vector2.ZERO
	LapSpy_storey_read.lap("storey_read:165")
	var top: float = -INF
	LapSpy_storey_read.lap("storey_read:166")
	for other: Variant in across:
		LapSpy_storey_read.lap("storey_read:167")
		if not layout.undrawn(str(other)):
			LapSpy_storey_read.lap("storey_read:168")
			return Vector2.ZERO
		LapSpy_storey_read.lap("storey_read:169")
		top = maxf(top, layout.ground.stand_height(str(other)))
	LapSpy_storey_read.lap("storey_read:170")
	top = minf(top + SHAFT_OVERLAP, layout.ground.stand_height(id))
	LapSpy_storey_read.lap("storey_read:171")
	var foot: float = shaft_floor(layout, str(across[0]))
	LapSpy_storey_read.lap("storey_read:172")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_storey_read.lap("storey_read:173")
	for storey: int in range(cell.z - 1, lowest_storey(layout, frame) - 1, -1):
		LapSpy_storey_read.lap("storey_read:174")
		var under: String = ""
		LapSpy_storey_read.lap("storey_read:175")
		for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
			LapSpy_storey_read.lap("storey_read:176")
			if not layout.undrawn(str(other)):
				LapSpy_storey_read.lap("storey_read:177")
				under = str(other)
				LapSpy_storey_read.lap("storey_read:178")
				break
		LapSpy_storey_read.lap("storey_read:179")
		if not under.is_empty():
			LapSpy_storey_read.lap("storey_read:180")
			foot = maxf(foot, layout.ground.stand_height(under) + SHAFT_HEADROOM)
			LapSpy_storey_read.lap("storey_read:181")
			break
	LapSpy_storey_read.lap("storey_read:182")
	return Vector2(top, foot) if top - foot >= SHAFT_LEAST else Vector2.ZERO

static func fall_across(layout: MapLayout, id: String, other: String) -> bool:
	LapSpy_storey_read.lap("storey_read:185")
	if other.is_empty() or not layout.undrawn(other) or layout.undrawn(id):
		LapSpy_storey_read.lap("storey_read:186")
		return false
	LapSpy_storey_read.lap("storey_read:187")
	return below_shown(layout, layout.frame_of(id))

static func shaft_floor(layout: MapLayout, fall: String) -> float:
	LapSpy_storey_read.lap("storey_read:190")
	var frame: StringName = layout.frame_of(fall)
	LapSpy_storey_read.lap("storey_read:191")
	var lowest: int = lowest_storey(layout, frame)
	LapSpy_storey_read.lap("storey_read:192")
	var found: float = INF
	LapSpy_storey_read.lap("storey_read:193")
	for cell: Vector3i in layout.cells_under(fall):
		LapSpy_storey_read.lap("storey_read:194")
		for storey: int in range(cell.z - 1, lowest - 1, -1):
			LapSpy_storey_read.lap("storey_read:195")
			var floor_here: float = INF
			LapSpy_storey_read.lap("storey_read:196")
			for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
				LapSpy_storey_read.lap("storey_read:197")
				if not layout.undrawn(str(other)):
					LapSpy_storey_read.lap("storey_read:198")
					floor_here = minf(floor_here, layout.ground.stand_height(str(other)))
			LapSpy_storey_read.lap("storey_read:199")
			if floor_here < INF:
				LapSpy_storey_read.lap("storey_read:200")
				found = minf(found, floor_here)
				LapSpy_storey_read.lap("storey_read:201")
				break
	LapSpy_storey_read.lap("storey_read:202")
	if found < INF:
		LapSpy_storey_read.lap("storey_read:203")
		return found
	LapSpy_storey_read.lap("storey_read:204")
	var index: Dictionary = layout.index_of(frame)
	LapSpy_storey_read.lap("storey_read:205")
	for cell: Vector3i in index:
		LapSpy_storey_read.lap("storey_read:206")
		for other: Variant in index[cell]:
			LapSpy_storey_read.lap("storey_read:207")
			if not layout.undrawn(str(other)):
				LapSpy_storey_read.lap("storey_read:208")
				found = minf(found, layout.ground.stand_height(str(other)))
	LapSpy_storey_read.lap("storey_read:209")
	return found if found < INF else 0.0

static func lowest_storey(layout: MapLayout, frame: StringName) -> int:
	LapSpy_storey_read.lap("storey_read:212")
	var lowest: int = 0
	LapSpy_storey_read.lap("storey_read:213")
	var first: bool = true
	LapSpy_storey_read.lap("storey_read:214")
	for cell: Vector3i in layout.index_of(frame):
		LapSpy_storey_read.lap("storey_read:215")
		if first or cell.z < lowest:
			LapSpy_storey_read.lap("storey_read:216")
			lowest = cell.z
			LapSpy_storey_read.lap("storey_read:217")
			first = false
	LapSpy_storey_read.lap("storey_read:218")
	return lowest

static func town_base(layout: MapLayout, frame: StringName, storey: int) -> int:
	LapSpy_storey_read.lap("storey_read:221")
	if below_shown(layout, frame):
		LapSpy_storey_read.lap("storey_read:222")
		return mini(storey, lowest_storey(layout, frame))
	LapSpy_storey_read.lap("storey_read:223")
	return int(_storey(layout, frame, storey).get("b", storey))

static func bank_rooms(layout: MapLayout, frame: StringName, storey: int) -> Dictionary:
	LapSpy_storey_read.lap("storey_read:226")
	var found: Dictionary = {}
	LapSpy_storey_read.lap("storey_read:227")
	for room: Variant in _storey(layout, frame, storey).get("k", []):
		LapSpy_storey_read.lap("storey_read:228")
		found[str(room)] = true
	LapSpy_storey_read.lap("storey_read:229")
	return found

static func _storey(layout: MapLayout, frame: StringName, storey: int) -> Dictionary:
	LapSpy_storey_read.lap("storey_read:232")
	var held: Variant = (layout.storeys.get(str(frame), {}) as Dictionary).get(str(storey))
	LapSpy_storey_read.lap("storey_read:233")
	return held if held is Dictionary else {}
