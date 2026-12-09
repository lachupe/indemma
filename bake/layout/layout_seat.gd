class_name LayoutSeat
extends RefCounted

static func unrealise(layout: MapLayout) -> void:
	if layout.rects.realised.is_empty():
		layout.lifted.lifts.clear()
		return
	for room: String in layout.rects.realised:
		var frame: StringName = layout.rects.realised[room]
		var index: Dictionary = layout.own_world_cells() if frame == MapLayout.WORLD else layout.frames.cells.get(frame, {})
		RectIndex.leave(index, room, layout.cells_under(room))
		var authored: Dictionary = layout.rects.authored[room]
		layout.places.local[room] = authored["cell"]
		if authored["centre"] is Vector2:
			layout.rects.centres[room] = authored["centre"]
		else:
			layout.rects.centres.erase(room)
		if authored["size"] is Vector2:
			layout.rects.sizes[room] = authored["size"]
		else:
			layout.rects.sizes.erase(room)
		if not is_nan(float(authored["scale"])):
			layout.rects.scales[room] = float(authored["scale"])
		else:
			layout.rects.scales.erase(room)
	layout.rects.realised.clear()
	layout.rects.authored.clear()
	layout.lifted.reset()

static func realise(layout: MapLayout) -> void:
	unrealise(layout)
	for id: StringName in layout.frames.order:
		var record: Dictionary = layout.frames.spaces[id]
		if not layout.miniature_space(id):
			record.erase("drawn")
			continue
		var parent: StringName = record["parent"]
		var front_room: String = str(layout.front_way(id)["room"])
		var frame: StringName = layout.drawn_frame(parent)
		var into: Transform3D = RectIndex.frame_in(layout, id, frame)
		var height: float = into.basis.get_scale().y
		var front_level: int = int(record.get("front_level", 0))
		var drawn: Dictionary
		if layout.miniature_space(parent) and (layout.frames.spaces[parent] as Dictionary).has("drawn"):
			drawn = (layout.frames.spaces[parent]["drawn"] as Dictionary).duplicate()
		else:
			drawn = {"frame": frame, "storey": layout.storey_of(front_room), "ground": float(record.get("land", 0.0)) + float(record.get("relief", 0.0))}
		record["drawn"] = drawn
		if frame != MapLayout.WORLD and not layout.frames.cells.has(frame):
			layout.frames.cells[frame] = {}
		var index: Dictionary = layout.own_world_cells() if frame == MapLayout.WORLD else layout.frames.cells[frame]
		for room: String in record["members"]:
			if not layout.places.local.has(room):
				continue
			var own_scale: float = layout.scale_of(room)
			var authored: Dictionary = {"cell": layout.places.local[room], "centre": layout.rects.centres.get(room), "size": layout.rects.sizes.get(room),
				"scale": float(layout.rects.scales.get(room, NAN))}
			layout.rects.authored[room] = authored
			var rect: Rect2 = RectIndex.authored_rect(layout, room)
			var cell: Vector3i = authored["cell"]
			var middle: Vector2 = rect.get_center()
			var at: Vector3 = into * Vector3(middle.x * Grid.SIZE, cell.z * Grid.LEVEL_HEIGHT + layout.ground.entrance_lift(room),
				-middle.y * Grid.SIZE)
			var east: Vector3 = into.basis * Vector3(rect.size.x, 0.0, 0.0)
			var north: Vector3 = into.basis * Vector3(0.0, 0.0, -rect.size.y)
			var size := Vector2(absf(east.x) + absf(north.x), absf(east.z) + absf(north.z))
			var centre := Vector2(at.x / Grid.SIZE, -at.z / Grid.SIZE)
			var storey: int = drawn["storey"]
			var floor_height: float = at.y - storey * Grid.LEVEL_HEIGHT
			var scale: float = clampf(own_scale * height, 0.01, 1.0)
			var at_cell: Vector3i = RectIndex.centre_cell(centre, storey)
			layout.places.local[room] = at_cell
			if centre.is_equal_approx(Vector2(at_cell.x, at_cell.y)):
				layout.rects.centres.erase(room)
			else:
				layout.rects.centres[room] = centre
			if size.is_equal_approx(Vector2.ONE):
				layout.rects.sizes.erase(room)
			else:
				layout.rects.sizes[room] = size
			layout.rects.scales[room] = scale
			layout.rects.realised[room] = frame
			layout.lifted.lifts[room] = floor_height - float(drawn["ground"])
			layout.lifted.subs[room] = cell.z - front_level
			RectIndex.enter(index, room, layout.cells_under(room))
	Storeys.group_lifts(layout)
	Storeys.frame_hand_floors(layout)

static func seat_vertical(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay, prepared: Dictionary = {}) -> int:
	if catalogue.layout != layout:
		push_warning("LayoutSeat.seat_vertical(): not the catalogue's layout, whose rooms RoomLayout would read; left as laid out")
		return 0
	var seating: Array[StringName] = Storeys.vertical_seating(layout)
	if seating.is_empty():
		return 0
	var started: int = Time.get_ticks_usec()
	var ways: Dictionary[StringName, Dictionary] = {}
	var taken: bool = not prepared.is_empty() and Storeys.prepared_holds(layout, catalogue, overlay, prepared, seating)
	if not prepared.is_empty():
		prepared["used"] = taken
	layout.seat_took_prepared = taken
	if taken:
		ways = prepared["ways"]
	else:
		ways = Storeys.resolve_vertical(layout, catalogue, overlay, seating)
	var drawn: bool = layout.realised_any()
	if drawn:
		unrealise(layout)
	layout.claimed.vertical.clear()
	var met: int = 0
	for id: StringName in seating:
		var record: Dictionary = layout.frames.spaces[id]
		Storeys.place_vertical(layout, record, ways[id])
		LayoutPlacement.stand(layout, record, Callable())
		if bool(record["ways_meet"]):
			met += 1
	layout.frames.chain.clear()
	layout.frames.chain[MapLayout.WORLD] = Transform3D.IDENTITY
	for id: StringName in layout.frames.order:
		layout.frames.chain[id] = layout.chain_of(layout.frames.spaces[id]["parent"]) * (layout.frames.spaces[id]["transform"] as Transform3D)
	SpaceEntries.list_portals(layout, seating)
	if drawn:
		realise(layout)
	layout.version += 1
	layout.seat_ms = (Time.get_ticks_usec() - started) / 1000.0
	return met
