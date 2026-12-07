class_name FrontStairs
extends RefCounted

const NAME: String = "front_stairs.json"
const SCHEMA: int = 1
const HELD: StringName = &"front_stairs"

static func asked_of(layout: MapLayout) -> Dictionary:
	var asked: Dictionary = {}
	for space: StringName in Storeys.vertical_seating(layout):
		var front: Dictionary = layout.front_way(space)
		var room: String = str(front.get("room", ""))
		var way: String = str(front.get("dir", ""))
		_ask(asked, room, way)
		var entrance: String = str(front.get("to", ""))
		var back: String = "down" if way == "up" else "up"
		if layout.rooms.has(entrance) and room in ExitRule.of_room(layout.rooms, entrance, back):
			_ask(asked, entrance, back)
	return asked

static func _ask(asked: Dictionary, room: String, way: String) -> void:
	if not asked.has(room):
		asked[room] = []
	if not way in (asked[room] as Array):
		(asked[room] as Array).append(way)

static func made(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var asked: Dictionary = asked_of(layout)
	var cache: Dictionary = {}
	var rooms: Dictionary = {}
	for room: String in asked:
		var own: Dictionary = room_records(catalogue, overlay, room, asked[room], cache)
		if not own.is_empty():
			rooms[room] = own
	return {"schema": SCHEMA, "rooms": rooms}

static func room_records(catalogue: MapCatalogue, overlay: MapOverlay, id: String, fronts: Array, cache: Dictionary) -> Dictionary:
	var exits: Dictionary = catalogue.exits_of(id)
	var shown: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache)
	var own: Dictionary = {}
	for direction: String in ["up", "down"]:
		if not direction in fronts:
			continue
		var anchor: Dictionary = shown.get(direction, {})
		if anchor.is_empty():
			var alone: Array[String] = [direction]
			anchor = (RoomLayout.placed_ways(catalogue, overlay, id, alone, cache) as Dictionary).get(direction, {})
		if anchor.is_empty():
			continue
		var record: Dictionary = WayRecords.encode(direction, anchor)
		record["room_name"] = str(catalogue.rooms[id].get("name", ""))
		record["far"] = RoomWays.far_end(catalogue, id, direction)
		record["keep_spot"] = true
		own[direction] = inside_block(record, direction, catalogue.layout.rect_of(id).size, minf(catalogue.layout.scale_of(id), 1.0))
	return own

static func inside_block(record: Dictionary, direction: String, dims: Vector2, scale: float) -> Dictionary:
	var box: Rect2 = WayRecords.stand_box(record, direction, dims, scale)
	if box.size == Vector2.ZERO or bool(record.get("hand", false)) or at_a_face(record):
		return record
	var half: Vector2 = dims * Grid.SIZE * 0.5
	var shift := Vector2(_shift(box.position.x - RoomGround.HOLE_MARGIN, box.end.x + RoomGround.HOLE_MARGIN, half.x),
		_shift(box.position.y - RoomGround.HOLE_MARGIN, box.end.y + RoomGround.HOLE_MARGIN, half.y))
	if shift == Vector2.ZERO:
		return record
	var at: Array = record["at"]
	var result: Dictionary = record.duplicate(true)
	result["at"] = [_inward(float(at[0]) + shift.x / dims.x, shift.x), _inward(float(at[1]) + shift.y / dims.y, shift.y)] + at.slice(2)
	return result

static func at_a_face(record: Dictionary) -> bool:
	var support: Variant = record.get("support")
	return support is Dictionary and (support as Dictionary).has("at")

static func _shift(low: float, high: float, half: float) -> float:
	if high - low > 2.0 * half:
		return -(low + high) * 0.5
	if low < -half:
		return -half - low
	if high > half:
		return half - high
	return 0.0

static func _inward(value: float, shift: float) -> float:
	if shift > 0.0:
		return ceilf(value * 100.0 - 0.0001) / 100.0
	if shift < 0.0:
		return floorf(value * 100.0 + 0.0001) / 100.0
	return value

static func held(catalogue: Object) -> Dictionary:
	if catalogue == null:
		return {}
	if not catalogue.has_meta(HELD):
		var parsed: Variant = WorldPack.cached(BakeFolder.named(NAME))
		var rooms: Dictionary = {}
		if parsed is Dictionary and int((parsed as Dictionary).get("schema", 0)) == SCHEMA and (parsed as Dictionary).get("rooms") is Dictionary:
			rooms = (parsed as Dictionary)["rooms"]
		catalogue.set_meta(HELD, rooms)
	return catalogue.get_meta(HELD) as Dictionary

static func records_of(catalogue: MapCatalogue, id: String) -> Dictionary:
	if catalogue == null or not catalogue.has_meta(WayRecords.LAID_MAP) or not catalogue.rooms.has(id):
		return {}
	var own: Dictionary = held(catalogue).get(id, {})
	if own.is_empty() or str((own.values()[0] as Dictionary).get("room_name", "")) != str(catalogue.rooms[id].get("name", "")):
		return {}
	return own

static func holds(catalogue: MapCatalogue, id: String) -> bool:
	return not records_of(catalogue, id).is_empty()

static func ends(catalogue: MapCatalogue, id: String, asked: Array[String]) -> Dictionary:
	var own: Dictionary = records_of(catalogue, id)
	var exits: Dictionary = catalogue.exits_of(id)
	var result: Dictionary = {}
	for direction: String in ["down", "up"]:
		if own.has(direction) and (MapPresentation.visible_exit(exits.get(direction, {})) or direction in asked):
			result[direction] = WayRecords.decode(own[direction], direction)
	return result
