class_name SpaceRead
extends RefCounted

static func space_ids(layout: MapLayout) -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(layout.frames.spaces.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	return ids

static func members_of(layout: MapLayout, frame: StringName) -> Array[String]:
	var found: Array[String] = []
	found.assign(layout.space(frame).get("members", []))
	return found

static func members_at(layout: MapLayout, frame: StringName, level: int) -> Array[String]:
	var found: Array[String] = []
	for room: String in members_of(layout, frame):
		if RectIndex.authored_cell(layout, room).z == level:
			found.append(room)
	return found

static func fronts_from(layout: MapLayout, id: String) -> Array[StringName]:
	var found: Array[StringName] = []
	found.assign(layout.frames.fronts_from.get(id, []))
	return found

static func house_model(layout: MapLayout, space: StringName) -> bool:
	var record: Variant = layout.frames.spaces.get(space)
	return record is Dictionary and bool(((record as Dictionary).get("entry", {}) as Dictionary).get("house_model", false))

static func key_of(layout: MapLayout, id: String) -> String:
	return RoomKey.memory(str(layout.rooms[id].get("server_id", "")) if layout.rooms.has(id) else "", id)

static func footprints(layout: MapLayout, frame: StringName) -> Dictionary:
	return layout.claimed.cells.get(frame, {})

static func within(layout: MapLayout, inner: StringName, outer: StringName) -> bool:
	var space: StringName = inner
	var steps: int = 0
	while space != MapLayout.WORLD and layout.frames.spaces.has(space) and steps < 64:
		if space == outer:
			return true
		space = layout.frames.spaces[space]["parent"]
		steps += 1
	return false

static func claim_rects(layout: MapLayout, frame: StringName) -> Array:
	return layout.claimed.rects.get(frame, [])

static func spaces_held_by(layout: MapLayout, frame: StringName) -> Dictionary:
	if layout.claimed.held_by_version != layout.version:
		layout.claimed.held_by.clear()
		layout.claimed.held_by_version = layout.version
	if layout.claimed.held_by.has(frame):
		return layout.claimed.held_by[frame]
	var order: Dictionary[StringName, int] = {}
	var by_room: Dictionary[String, Array] = {}
	var queue: Array[StringName] = RectIndex.spaces_in(layout, frame)
	var head: int = 0
	while head < queue.size():
		var id: StringName = queue[head]
		head += 1
		if order.has(id):
			continue
		order[id] = order.size()
		var rooms: Array[String] = [str(layout.front_way(id).get("room", ""))]
		for portal: Dictionary in layout.portals_of(id):
			rooms.append(str(portal["room"]))
		if layout.miniature_space(id):
			queue.append_array(RectIndex.spaces_in(layout, id))
			rooms.append_array(members_of(layout, id))
		for room: String in rooms:
			if room.is_empty():
				continue
			if not by_room.has(room):
				by_room[room] = []
			if not (by_room[room] as Array).has(id):
				(by_room[room] as Array).append(id)
	var index: Dictionary = {"order": order, "by_room": by_room}
	layout.claimed.held_by[frame] = index
	return index

static func is_ship(layout: MapLayout, id: StringName) -> bool:
	return str(layout.space(id).get("icon", "")) == "ship"

static func is_wreck(layout: MapLayout, id: StringName) -> bool:
	return is_ship(layout, id) and str(layout.space(id).get("kind", "")) == "wreck"

static func floor_in_frame(layout: MapLayout, id: String, space: StringName) -> float:
	return RectIndex.room_transform(layout, id, space, Vector3i.ZERO).origin.y

static func world_floor(layout: MapLayout, id: String) -> float:
	return layout.ground.room_floor(id)
