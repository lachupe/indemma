class_name FrontStairs
extends RefCounted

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
	return {"schema": FrontStairsRead.SCHEMA, "rooms": rooms}

static func room_records(catalogue: MapCatalogue, overlay: MapOverlay, id: String, fronts: Array, cache: Dictionary) -> Dictionary:
	var exits: Dictionary = catalogue.exits_of(id)
	var shown: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache)
	var own: Dictionary = {}
	for direction: String in ["up", "down"]:
		if not exits.has(direction) and not direction in fronts:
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
		own[direction] = record
	return own
