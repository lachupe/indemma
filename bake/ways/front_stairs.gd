class_name FrontStairs
extends RefCounted

static func asked_of(layout: MapLayout) -> Dictionary:
	var asked: Dictionary = {}
	for space: StringName in Storeys.vertical_seating(layout):
		var front: Dictionary = layout.front_way(space)
		var room: String = str(front.get("room", ""))
		var way: String = str(front.get("dir", ""))
		if not layout.rooms.has(room) or not ExitRule.exit_of(TypedRead.dict(TypedRead.dict(layout.rooms[room], "exits"), way)):
			continue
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

static func made(catalogue: MapCatalogue, overlay: MapOverlay, margin: float) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var asked: Dictionary = asked_of(layout)
	var cache: Dictionary = {}
	var rooms: Dictionary = {}
	for room: String in asked:
		var own: Dictionary = room_records(catalogue, overlay, room, asked[room], cache, margin)
		if not own.is_empty():
			rooms[room] = own
	return {"schema": FrontStairsRead.SCHEMA, "rooms": rooms}

static func room_records(catalogue: MapCatalogue, overlay: MapOverlay, id: String, fronts: Array, cache: Dictionary, margin: float) -> Dictionary:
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
		own[direction] = inside_block(record, direction, catalogue.layout.rect_of(id).size, minf(catalogue.layout.scale_of(id), 1.0), margin)
	return own

static func inside_block(record: Dictionary, direction: String, dims: Vector2, scale: float, margin: float) -> Dictionary:
	var box: Rect2 = WayRecords.stand_box(record, direction, dims, scale)
	if box.size == Vector2.ZERO or bool(record.get("hand", false)) or at_a_face(record):
		return record
	var half: Vector2 = dims * Grid.SIZE * 0.5
	var shift := Vector2(_shift(box.position.x - margin, box.end.x + margin, half.x),
		_shift(box.position.y - margin, box.end.y + margin, half.y))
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
