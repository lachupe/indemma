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
	return RoomKey.memory(layout.room_table.server_of(id) if layout.room_table.has(id) else "", id)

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

static func inner_footprint(layout: MapLayout, id: String, side: int) -> Dictionary:
	if not layout.frames.fronts_from.has(id):
		return {}
	for space: StringName in SpaceRead.fronts_from(layout, id):
		var record: Dictionary = layout.frames.spaces[space]
		if SpaceSchema.front_side(record) == side and bool(record.get("inside", false)) and record["display"] != "hidden" and not SpaceSchema.door_only(record):
			var parent := StringName(str(record.get("parent", "")))
			if parent.is_empty():
				parent = MapLayout.WORLD
			var fit: Dictionary = record["front_fit"]
			var sized: Vector3 = RectIndex.size_basis(layout, id).get_scale()
			var found: Dictionary = in_room_units(RectIndex.frame_in(layout, parent, layout.frame_of(id)), layout.centre_of(id), Vector2(sized.x, sized.z), fit["at"], fit["size"])
			found["space"] = space
			return found
	return {}

static func in_room_units(into: Transform3D, centre: Vector2, own: Vector2, at: Vector2, size: Vector2) -> Dictionary:
	var placed: Vector3 = into * (Vector3(at.x, 0.0, -at.y) * Grid.SIZE)
	var east: Vector3 = into.basis * Vector3(size.x, 0.0, 0.0)
	var north: Vector3 = into.basis * Vector3(0.0, 0.0, -size.y)
	return {"at": (Vector2(placed.x, -placed.z) - centre * Grid.SIZE) / own,
		"size": Vector2(absf(east.x) + absf(north.x), absf(east.z) + absf(north.z)) * Grid.SIZE / own}

static func house_front(layout: MapLayout, id: String, side: int) -> Dictionary:
	var inner: Dictionary = inner_footprint(layout, id, side)
	if not inner.is_empty():
		return inner
	return (layout.doors.way_fronts.get(id, {}) as Dictionary).get(side, {})

const HOUSE_CLEAR: float = 0.3

static func front_reach(layout: MapLayout, id: String, side: int) -> float:
	var house: Dictionary = house_front(layout, id, side)
	if house.is_empty():
		return INF
	var towards: Vector3i = Grid.OFFSETS[side]
	var at: Vector2 = house["at"]
	var size: Vector2 = house["size"]
	return at.x * towards.x + at.y * towards.y - (size.x if towards.x != 0 else size.y) * 0.5

static func way_reach(catalogue: MapCatalogue, id: String, side: int, free: float) -> float:
	if catalogue.layout == null:
		return free
	var near: float = front_reach(catalogue.layout, id, side) - HOUSE_CLEAR
	if near >= free or near < -Grid.SIZE * 0.5 or WayRecords.side_concealed(catalogue, id, Grid.SIDES[side]):
		return free
	return near

static func building_beside(layout: MapLayout, id: String, side: int) -> bool:
	if layout.frames.spaces.is_empty():
		return false
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
	for room: Variant in layout.rooms_at(frame, cell):
		if not layout.rects.realised.has(str(room)):
			return false
	return layout.covered(frame, cell) or holes(layout, frame).has(cell)

static func crossings_of(layout: MapLayout, frame: StringName) -> Array[Array]:
	var found: Array[Array] = []
	var record: Dictionary = layout.frames.spaces.get(frame, {})
	if record.is_empty():
		return found
	layout.build_incoming()
	var own: Dictionary[String, bool] = {}
	for room: String in record["claimed"]:
		own[room] = true
	for room: String in record["members"]:
		for direction: String in layout.room_table.exits(room):
			for target: String in layout.room_table.leads(room, direction):
				if not own.has(target):
					found.append([room, direction, target])
		for source: String in layout.frames.incoming.get(room, []):
			if own.has(source):
				continue
			for direction: String in layout.room_table.exits(source):
				if room in layout.room_table.leads(source, direction):
					found.append([source, direction, room])
	found.sort_custom(func(a: Array, b: Array) -> bool:
		var main_a: bool = a[0] == SpaceSchema.front_room(record) and a[2] == SpaceSchema.front_into(record)
		var main_b: bool = b[0] == SpaceSchema.front_room(record) and b[2] == SpaceSchema.front_into(record)
		if main_a != main_b:
			return main_a
		return str(a) < str(b))
	return found

static func hole_key(cell: Vector3i) -> String:
	return "hole:%d:%d:%d" % [cell.x, cell.y, cell.z]

static func holes(layout: MapLayout, frame: StringName) -> Array[Vector3i]:
	var kept: Array[Vector3i] = []
	kept.assign(layout.claimed.holes.get(frame, []))
	return kept
