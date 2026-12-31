class_name StoreyRead
extends RefCounted

const NO_ROCK: int = 1 << 20

class Sight extends RefCounted:
	var body: String
	var up: bool
	var rock: int

	func _init(from: String, looks_up: bool = false, rock_over: int = NO_ROCK) -> void:
		body = from
		up = looks_up
		rock = rock_over

	func shows(layout: MapLayout, room: String) -> bool:
		return StoreyRead.drawn_with(layout, room, body, up) and not in_rock(layout, room)

	func in_rock(layout: MapLayout, room: String) -> bool:
		return up and layout.storey_of(room) > rock and BakedRooms.look_sky(layout.catalogue(), room) == BakedRooms.UNDERGROUND

static func looks_up(layout: MapLayout, body: String) -> bool:
	return BakedRooms.look_sky(layout.catalogue(), body) != BakedRooms.UNDERGROUND

static func shown_storeys(layout: MapLayout, space: StringName, body: String, up: bool = false) -> Vector2i:
	var low: int = lowest_seen(layout, space)
	var top: int = 0
	if not layout.lifted.subs.is_empty() and layout.lifted.subs.has(body) and layout.space_of(body) == space:
		top = layout.lifted.subs[body]
		if top < 0:
			return Vector2i(top, top)
	return Vector2i(low, maxi(top, highest_member(layout, space)) if up else top)

static func highest_member(layout: MapLayout, space: StringName) -> int:
	var top: int = 0
	if not layout.lifted.subs.is_empty():
		for room: Variant in layout.space(space).get("members", []):
			top = maxi(top, int(layout.lifted.subs.get(str(room), 0)))
	return top

const BELOW_SEEN: String = "seen"

static func seen_below(layout: MapLayout, space: StringName) -> bool:
	if space == MapLayout.WORLD:
		return false
	var record: Dictionary = layout.space(space)
	return str(record.get("display", "")) == "miniature" \
		and str((record.get("entry", {}) as Dictionary).get("below", "")) == BELOW_SEEN

static func lowest_seen(layout: MapLayout, space: StringName) -> int:
	if layout.lifted.subs.is_empty() or not seen_below(layout, space):
		return 0
	var low: int = 0
	for room: Variant in layout.space(space).get("members", []):
		low = mini(low, int(layout.lifted.subs.get(str(room), 0)))
	return low

static func see_through(layout: MapLayout, id: String, drawn: Callable = Callable()) -> bool:
	if layout.lifted.subs.is_empty() or int(layout.lifted.subs.get(id, 1)) != 0:
		return false
	var space: StringName = layout.space_of(id)
	if not seen_below(layout, space):
		return false
	var own: Rect2 = layout.rect_of(id)
	for room: Variant in layout.space(space).get("members", []):
		if int(layout.lifted.subs.get(str(room), 0)) < 0 and own.intersects(layout.rect_of(str(room))) \
				and (not drawn.is_valid() or bool(drawn.call(str(room)))):
			return true
	return false

static func drawn_with(layout: MapLayout, id: String, body: String, up: bool = false) -> bool:
	if layout.lifted.subs.is_empty():
		return true
	var room: String = id
	var steps: int = 0
	while layout.lifted.subs.has(room) and steps < 16:
		var space: StringName = layout.space_of(room)
		var shown: Vector2i = shown_storeys(layout, space, body)
		var storey: int = layout.lifted.subs[room]
		if storey < shown.x:
			return false
		if storey > shown.y and (not up or shown.y < 0 or BakedRooms.look_sky(layout.catalogue(), room) == BakedRooms.UNDERGROUND):
			return false
		room = str(layout.front_way(space).get("room", ""))
		steps += 1
	return true

const BELOW_SHOWN: String = "shown"

static func below_shown(layout: MapLayout, frame: StringName) -> bool:
	if frame == MapLayout.WORLD:
		return false
	return str((layout.space(frame).get("entry", {}) as Dictionary).get("below", "")) == BELOW_SHOWN

static func hill_storey(layout: MapLayout, id: String) -> int:
	var storey: int = layout.storey_of(id)
	return maxi(storey, int(standing_hill(layout, id).get("storey", storey)))

static func standing_hill(layout: MapLayout, id: String) -> Dictionary:
	var entry: Dictionary = TypedRead.dict_of(layout.space(layout.frame_of(id)).get("entry", {}))
	var hill: Dictionary = TypedRead.dict_of(entry.get("hillside", {}))
	if hill.is_empty():
		return {}
	var standing: Array = TypedRead.arr_of(hill.get("rooms", [])) + TypedRead.dict_of(hill.get("ramps", {})).keys()
	for key: String in RoomKey.every_key(layout.catalogue(), id):
		if key in standing:
			return hill
	return {}

static func open_above(layout: MapLayout, id: String) -> bool:
	var frame: StringName = layout.frame_of(id)
	if not below_shown(layout, frame):
		return false
	var top: int = highest_storey(layout, frame)
	for cell: Vector3i in layout.cells_under(id):
		var falls: int = 0
		for storey: int in range(cell.z + 1, top + 1):
			for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
				if not layout.undrawn(str(other)):
					return false
				falls += 1
		if falls == 0:
			return false
	return true

static func shaft_cells(layout: MapLayout, frame: StringName, storey: int) -> Array[Vector2i]:
	if not below_shown(layout, frame):
		return []
	var falls: Dictionary[String, Array] = {}
	var floors: Dictionary[Vector3i, bool] = {}
	falls_and_floors(layout, frame, falls, floors)
	return open_columns(falls.values(), floors, storey)

static func falls_and_floors(layout: MapLayout, frame: StringName, falls: Dictionary[String, Array], floors: Dictionary[Vector3i, bool]) -> void:
	var catalogue: MapCatalogue = layout.catalogue()
	var index: Dictionary = layout.index_of(frame)
	for cell: Vector3i in index:
		for other: Variant in index[cell]:
			var id: String = str(other)
			if not layout.undrawn(id) or TileStore.of(catalogue).owns(id):
				floors[cell] = true
			elif BakedRooms.look_sky(catalogue, id) == BakedRooms.UNDERGROUND:
				falls[id] = layout.cells_under(id)

static func floor_height(layout: MapLayout, frame: StringName, cell: Vector3i) -> float:
	var lowest: float = INF
	for other: Variant in layout.rooms_at(frame, cell):
		if not layout.undrawn(str(other)):
			lowest = minf(lowest, layout.ground.stand_height(str(other)))
	return lowest

static func shaft_side_top(layout: MapLayout, frame: StringName, beside: Vector2i, end: Vector2) -> float:
	var highest: float = -INF
	var falling: bool = false
	for storey: int in range(lowest_storey(layout, frame), highest_storey(layout, frame) + 1):
		var cell := Vector3i(beside.x, beside.y, storey)
		falling = falling or layout.rooms_at(frame, cell).any(func(other: Variant) -> bool: return layout.undrawn(str(other)))
		var height: float = floor_height(layout, frame, cell)
		if height < end.x:
			highest = maxf(highest, height)
	return highest if falling and highest > end.y else end.x

static func open_columns(falls: Array, floors: Dictionary[Vector3i, bool], storey: int) -> Array[Vector2i]:
	var open: Dictionary[Vector2i, bool] = {}
	for cells: Array in falls:
		var caught: bool = cells.any(func(cell: Vector3i) -> bool:
			return range(storey, cell.z).any(func(level: int) -> bool: return floors.has(Vector3i(cell.x, cell.y, level))))
		for cell: Vector3i in cells:
			if cell.z >= storey and not caught:
				open[Vector2i(cell.x, cell.y)] = true
	var columns: Array[Vector2i] = []
	columns.assign(open.keys())
	return columns

static func highest_storey(layout: MapLayout, frame: StringName) -> int:
	var highest: int = 0
	var first: bool = true
	for cell: Vector3i in layout.index_of(frame):
		if first or cell.z > highest:
			highest = cell.z
			first = false
	return highest

const SHAFT_HEADROOM: float = 5.0

const SHAFT_OVERLAP: float = 1.5

const SHAFT_LEAST: float = 0.75

static func shaft_span(layout: MapLayout, id: String, side: int) -> Vector2:
	var frame: StringName = layout.frame_of(id)
	if not below_shown(layout, frame) or layout.undrawn(id) or not MapLayout.unit_room(layout, id):
		return Vector2.ZERO
	var across: Array = layout.beside(id, side)
	if across.is_empty():
		return Vector2.ZERO
	var top: float = -INF
	for other: Variant in across:
		if not layout.undrawn(str(other)):
			return Vector2.ZERO
		top = maxf(top, layout.ground.stand_height(str(other)))
	top = minf(top + SHAFT_OVERLAP, layout.ground.stand_height(id))
	var foot: float = shaft_floor(layout, str(across[0]))
	var cell: Vector3i = layout.cell_of(id)
	for storey: int in range(cell.z - 1, lowest_storey(layout, frame) - 1, -1):
		var under: String = ""
		for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
			if not layout.undrawn(str(other)):
				under = str(other)
				break
		if not under.is_empty():
			foot = maxf(foot, layout.ground.stand_height(under) + SHAFT_HEADROOM)
			break
	return Vector2(top, foot) if top - foot >= SHAFT_LEAST else Vector2.ZERO

static func fall_across(layout: MapLayout, id: String, other: String) -> bool:
	if other.is_empty() or not layout.undrawn(other) or layout.undrawn(id):
		return false
	return below_shown(layout, layout.frame_of(id))

static func shaft_floor(layout: MapLayout, fall: String) -> float:
	var frame: StringName = layout.frame_of(fall)
	var lowest: int = lowest_storey(layout, frame)
	var found: float = INF
	for cell: Vector3i in layout.cells_under(fall):
		for storey: int in range(cell.z - 1, lowest - 1, -1):
			var floor_here: float = INF
			for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
				if not layout.undrawn(str(other)):
					floor_here = minf(floor_here, layout.ground.stand_height(str(other)))
			if floor_here < INF:
				found = minf(found, floor_here)
				break
	if found < INF:
		return found
	var index: Dictionary = layout.index_of(frame)
	for cell: Vector3i in index:
		for other: Variant in index[cell]:
			if not layout.undrawn(str(other)):
				found = minf(found, layout.ground.stand_height(str(other)))
	return found if found < INF else 0.0

static func lowest_storey(layout: MapLayout, frame: StringName) -> int:
	var lowest: int = 0
	var first: bool = true
	for cell: Vector3i in layout.index_of(frame):
		if first or cell.z < lowest:
			lowest = cell.z
			first = false
	return lowest

static func town_base(layout: MapLayout, frame: StringName, storey: int) -> int:
	if below_shown(layout, frame):
		return mini(storey, lowest_storey(layout, frame))
	return int(_storey(layout, frame, storey).get("b", storey))

static func bank_rooms(layout: MapLayout, frame: StringName, storey: int) -> Dictionary:
	var found: Dictionary = {}
	for room: Variant in _storey(layout, frame, storey).get("k", []):
		found[str(room)] = true
	return found

static func _storey(layout: MapLayout, frame: StringName, storey: int) -> Dictionary:
	var held: Variant = (layout.storeys.get(str(frame), {}) as Dictionary).get(str(storey))
	return held if held is Dictionary else {}
