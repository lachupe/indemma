class_name SpaceRead
extends RefCounted
const LapSpy_space_claims_read = preload("res://tools/lap_spy.gd")

static func space_ids(layout: MapLayout) -> Array[StringName]:
	LapSpy_space_claims_read.lap("space_claims_read:5")
	var ids: Array[StringName] = []
	LapSpy_space_claims_read.lap("space_claims_read:6")
	ids.assign(layout.frames.spaces.keys())
	LapSpy_space_claims_read.lap("space_claims_read:7")
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	LapSpy_space_claims_read.lap("space_claims_read:8")
	return ids

static func members_of(layout: MapLayout, frame: StringName) -> Array[String]:
	LapSpy_space_claims_read.lap("space_claims_read:11")
	var found: Array[String] = []
	LapSpy_space_claims_read.lap("space_claims_read:12")
	found.assign(layout.space(frame).get("members", []))
	LapSpy_space_claims_read.lap("space_claims_read:13")
	return found

static func members_at(layout: MapLayout, frame: StringName, level: int) -> Array[String]:
	LapSpy_space_claims_read.lap("space_claims_read:16")
	var found: Array[String] = []
	LapSpy_space_claims_read.lap("space_claims_read:17")
	for room: String in members_of(layout, frame):
		LapSpy_space_claims_read.lap("space_claims_read:18")
		if RectIndex.authored_cell(layout, room).z == level:
			LapSpy_space_claims_read.lap("space_claims_read:19")
			found.append(room)
	LapSpy_space_claims_read.lap("space_claims_read:20")
	return found

static func fronts_from(layout: MapLayout, id: String) -> Array[StringName]:
	LapSpy_space_claims_read.lap("space_claims_read:23")
	var found: Array[StringName] = []
	LapSpy_space_claims_read.lap("space_claims_read:24")
	found.assign(layout.frames.fronts_from.get(id, []))
	LapSpy_space_claims_read.lap("space_claims_read:25")
	return found

static func house_model(layout: MapLayout, space: StringName) -> bool:
	LapSpy_space_claims_read.lap("space_claims_read:28")
	var record: Variant = layout.frames.spaces.get(space)
	LapSpy_space_claims_read.lap("space_claims_read:29")
	return record is Dictionary and bool(((record as Dictionary).get("entry", {}) as Dictionary).get("house_model", false))

static func key_of(layout: MapLayout, id: String) -> String:
	LapSpy_space_claims_read.lap("space_claims_read:32")
	return RoomKey.memory(layout.room_table.server_of(id) if layout.room_table.has(id) else "", id)

static func footprints(layout: MapLayout, frame: StringName) -> Dictionary:
	LapSpy_space_claims_read.lap("space_claims_read:35")
	return layout.claimed.cells.get(frame, {})

static func within(layout: MapLayout, inner: StringName, outer: StringName) -> bool:
	LapSpy_space_claims_read.lap("space_claims_read:38")
	var space: StringName = inner
	LapSpy_space_claims_read.lap("space_claims_read:39")
	var steps: int = 0
	LapSpy_space_claims_read.lap("space_claims_read:40")
	while space != MapLayout.WORLD and layout.frames.spaces.has(space) and steps < 64:
		LapSpy_space_claims_read.lap("space_claims_read:41")
		if space == outer:
			LapSpy_space_claims_read.lap("space_claims_read:42")
			return true
		LapSpy_space_claims_read.lap("space_claims_read:43")
		space = layout.frames.spaces[space]["parent"]
		LapSpy_space_claims_read.lap("space_claims_read:44")
		steps += 1
	LapSpy_space_claims_read.lap("space_claims_read:45")
	return false

static func claim_rects(layout: MapLayout, frame: StringName) -> Array:
	LapSpy_space_claims_read.lap("space_claims_read:48")
	return layout.claimed.rects.get(frame, [])

static func spaces_held_by(layout: MapLayout, frame: StringName) -> Dictionary:
	LapSpy_space_claims_read.lap("space_claims_read:51")
	if layout.claimed.held_by_version != layout.version:
		LapSpy_space_claims_read.lap("space_claims_read:52")
		layout.claimed.held_by.clear()
		LapSpy_space_claims_read.lap("space_claims_read:53")
		layout.claimed.held_by_version = layout.version
	LapSpy_space_claims_read.lap("space_claims_read:54")
	if layout.claimed.held_by.has(frame):
		LapSpy_space_claims_read.lap("space_claims_read:55")
		return layout.claimed.held_by[frame]
	LapSpy_space_claims_read.lap("space_claims_read:56")
	var order: Dictionary[StringName, int] = {}
	LapSpy_space_claims_read.lap("space_claims_read:57")
	var by_room: Dictionary[String, Array] = {}
	LapSpy_space_claims_read.lap("space_claims_read:58")
	var queue: Array[StringName] = RectIndex.spaces_in(layout, frame)
	LapSpy_space_claims_read.lap("space_claims_read:59")
	var head: int = 0
	LapSpy_space_claims_read.lap("space_claims_read:60")
	while head < queue.size():
		LapSpy_space_claims_read.lap("space_claims_read:61")
		var id: StringName = queue[head]
		LapSpy_space_claims_read.lap("space_claims_read:62")
		head += 1
		LapSpy_space_claims_read.lap("space_claims_read:63")
		if order.has(id):
			LapSpy_space_claims_read.lap("space_claims_read:64")
			continue
		LapSpy_space_claims_read.lap("space_claims_read:65")
		order[id] = order.size()
		LapSpy_space_claims_read.lap("space_claims_read:66")
		var rooms: Array[String] = [str(layout.front_way(id).get("room", ""))]
		LapSpy_space_claims_read.lap("space_claims_read:67")
		for portal: Dictionary in layout.portals_of(id):
			LapSpy_space_claims_read.lap("space_claims_read:68")
			rooms.append(str(portal["room"]))
		LapSpy_space_claims_read.lap("space_claims_read:69")
		if layout.miniature_space(id):
			LapSpy_space_claims_read.lap("space_claims_read:70")
			queue.append_array(RectIndex.spaces_in(layout, id))
			LapSpy_space_claims_read.lap("space_claims_read:71")
			rooms.append_array(members_of(layout, id))
		LapSpy_space_claims_read.lap("space_claims_read:72")
		for room: String in rooms:
			LapSpy_space_claims_read.lap("space_claims_read:73")
			if room.is_empty():
				LapSpy_space_claims_read.lap("space_claims_read:74")
				continue
			LapSpy_space_claims_read.lap("space_claims_read:75")
			if not by_room.has(room):
				LapSpy_space_claims_read.lap("space_claims_read:76")
				by_room[room] = []
			LapSpy_space_claims_read.lap("space_claims_read:77")
			if not (by_room[room] as Array).has(id):
				LapSpy_space_claims_read.lap("space_claims_read:78")
				(by_room[room] as Array).append(id)
	LapSpy_space_claims_read.lap("space_claims_read:79")
	var index: Dictionary = {"order": order, "by_room": by_room}
	LapSpy_space_claims_read.lap("space_claims_read:80")
	layout.claimed.held_by[frame] = index
	LapSpy_space_claims_read.lap("space_claims_read:81")
	return index

static func is_ship(layout: MapLayout, id: StringName) -> bool:
	LapSpy_space_claims_read.lap("space_claims_read:84")
	return str(layout.space(id).get("icon", "")) == "ship"

static func is_wreck(layout: MapLayout, id: StringName) -> bool:
	LapSpy_space_claims_read.lap("space_claims_read:87")
	return is_ship(layout, id) and str(layout.space(id).get("kind", "")) == "wreck"

static func floor_in_frame(layout: MapLayout, id: String, space: StringName) -> float:
	LapSpy_space_claims_read.lap("space_claims_read:90")
	return RectIndex.room_transform(layout, id, space, Vector3i.ZERO).origin.y

static func world_floor(layout: MapLayout, id: String) -> float:
	LapSpy_space_claims_read.lap("space_claims_read:93")
	return layout.ground.room_floor(id)

static func inner_footprint(layout: MapLayout, id: String, side: int) -> Dictionary:
	LapSpy_space_claims_read.lap("space_claims_read:96")
	if not layout.frames.fronts_from.has(id):
		LapSpy_space_claims_read.lap("space_claims_read:97")
		return {}
	LapSpy_space_claims_read.lap("space_claims_read:98")
	for space: StringName in SpaceRead.fronts_from(layout, id):
		LapSpy_space_claims_read.lap("space_claims_read:99")
		var record: Dictionary = layout.frames.spaces[space]
		LapSpy_space_claims_read.lap("space_claims_read:100")
		if SpaceSchema.front_side(record) == side and bool(record.get("inside", false)) and record["display"] != "hidden" and not SpaceSchema.door_only(record):
			LapSpy_space_claims_read.lap("space_claims_read:101")
			var parent := StringName(str(record.get("parent", "")))
			LapSpy_space_claims_read.lap("space_claims_read:102")
			if parent.is_empty():
				LapSpy_space_claims_read.lap("space_claims_read:103")
				parent = MapLayout.WORLD
			LapSpy_space_claims_read.lap("space_claims_read:104")
			var fit: Dictionary = record["front_fit"]
			LapSpy_space_claims_read.lap("space_claims_read:105")
			var sized: Vector3 = RectIndex.size_basis(layout, id).get_scale()
			LapSpy_space_claims_read.lap("space_claims_read:106")
			var found: Dictionary = in_room_units(RectIndex.frame_in(layout, parent, layout.frame_of(id)), layout.centre_of(id), Vector2(sized.x, sized.z), fit["at"], fit["size"])
			LapSpy_space_claims_read.lap("space_claims_read:107")
			found["space"] = space
			LapSpy_space_claims_read.lap("space_claims_read:108")
			return found
	LapSpy_space_claims_read.lap("space_claims_read:109")
	return {}

static func in_room_units(into: Transform3D, centre: Vector2, own: Vector2, at: Vector2, size: Vector2) -> Dictionary:
	LapSpy_space_claims_read.lap("space_claims_read:112")
	var placed: Vector3 = into * (Vector3(at.x, 0.0, -at.y) * Grid.SIZE)
	LapSpy_space_claims_read.lap("space_claims_read:113")
	var east: Vector3 = into.basis * Vector3(size.x, 0.0, 0.0)
	LapSpy_space_claims_read.lap("space_claims_read:114")
	var north: Vector3 = into.basis * Vector3(0.0, 0.0, -size.y)
	LapSpy_space_claims_read.lap("space_claims_read:115")
	return {"at": (Vector2(placed.x, -placed.z) - centre * Grid.SIZE) / own,
		"size": Vector2(absf(east.x) + absf(north.x), absf(east.z) + absf(north.z)) * Grid.SIZE / own}

static func house_front(layout: MapLayout, id: String, side: int) -> Dictionary:
	LapSpy_space_claims_read.lap("space_claims_read:119")
	var inner: Dictionary = inner_footprint(layout, id, side)
	LapSpy_space_claims_read.lap("space_claims_read:120")
	if not inner.is_empty():
		LapSpy_space_claims_read.lap("space_claims_read:121")
		return inner
	LapSpy_space_claims_read.lap("space_claims_read:122")
	return (layout.doors.way_fronts.get(id, {}) as Dictionary).get(side, {})

static func building_beside(layout: MapLayout, id: String, side: int) -> bool:
	LapSpy_space_claims_read.lap("space_claims_read:125")
	if layout.frames.spaces.is_empty():
		LapSpy_space_claims_read.lap("space_claims_read:126")
		return false
	LapSpy_space_claims_read.lap("space_claims_read:127")
	var frame: StringName = layout.frame_of(id)
	LapSpy_space_claims_read.lap("space_claims_read:128")
	var cell: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
	LapSpy_space_claims_read.lap("space_claims_read:129")
	for room: Variant in layout.rooms_at(frame, cell):
		LapSpy_space_claims_read.lap("space_claims_read:130")
		if not layout.rects.realised.has(str(room)):
			LapSpy_space_claims_read.lap("space_claims_read:131")
			return false
	LapSpy_space_claims_read.lap("space_claims_read:132")
	return layout.covered(frame, cell) or holes(layout, frame).has(cell)

static func crossings_of(layout: MapLayout, frame: StringName) -> Array[Array]:
	LapSpy_space_claims_read.lap("space_claims_read:135")
	var found: Array[Array] = []
	LapSpy_space_claims_read.lap("space_claims_read:136")
	var record: Dictionary = layout.frames.spaces.get(frame, {})
	LapSpy_space_claims_read.lap("space_claims_read:137")
	if record.is_empty():
		LapSpy_space_claims_read.lap("space_claims_read:138")
		return found
	LapSpy_space_claims_read.lap("space_claims_read:139")
	layout.build_incoming()
	LapSpy_space_claims_read.lap("space_claims_read:140")
	var own: Dictionary[String, bool] = {}
	LapSpy_space_claims_read.lap("space_claims_read:141")
	for room: String in record["claimed"]:
		LapSpy_space_claims_read.lap("space_claims_read:142")
		own[room] = true
	LapSpy_space_claims_read.lap("space_claims_read:143")
	for room: String in record["members"]:
		LapSpy_space_claims_read.lap("space_claims_read:144")
		for direction: String in layout.room_table.exits(room):
			LapSpy_space_claims_read.lap("space_claims_read:145")
			for target: String in layout.room_table.leads(room, direction):
				LapSpy_space_claims_read.lap("space_claims_read:146")
				if not own.has(target):
					LapSpy_space_claims_read.lap("space_claims_read:147")
					found.append([room, direction, target])
		LapSpy_space_claims_read.lap("space_claims_read:148")
		for source: String in layout.frames.incoming.get(room, []):
			LapSpy_space_claims_read.lap("space_claims_read:149")
			if own.has(source):
				LapSpy_space_claims_read.lap("space_claims_read:150")
				continue
			LapSpy_space_claims_read.lap("space_claims_read:151")
			for direction: String in layout.room_table.exits(source):
				LapSpy_space_claims_read.lap("space_claims_read:152")
				if room in layout.room_table.leads(source, direction):
					LapSpy_space_claims_read.lap("space_claims_read:153")
					found.append([source, direction, room])
	LapSpy_space_claims_read.lap("space_claims_read:154")
	found.sort_custom(func(a: Array, b: Array) -> bool:
		var main_a: bool = a[0] == SpaceSchema.front_room(record) and a[2] == SpaceSchema.front_into(record)
		var main_b: bool = b[0] == SpaceSchema.front_room(record) and b[2] == SpaceSchema.front_into(record)
		if main_a != main_b:
			return main_a
		return str(a) < str(b))
	LapSpy_space_claims_read.lap("space_claims_read:160")
	return found

static func hole_key(cell: Vector3i) -> String:
	LapSpy_space_claims_read.lap("space_claims_read:163")
	return "hole:%d:%d:%d" % [cell.x, cell.y, cell.z]

static func holes(layout: MapLayout, frame: StringName) -> Array[Vector3i]:
	LapSpy_space_claims_read.lap("space_claims_read:166")
	var kept: Array[Vector3i] = []
	LapSpy_space_claims_read.lap("space_claims_read:167")
	kept.assign(layout.claimed.holes.get(frame, []))
	LapSpy_space_claims_read.lap("space_claims_read:168")
	return kept
