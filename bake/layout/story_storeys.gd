class_name StoryStoreys
extends RefCounted

static func apply_storeys(story: HeightStory, layout: MapLayout) -> int:
	if not story.loaded:
		return 0
	var moved: int = 0
	for entry: Variant in story.data.get("storeys_dropped", []):
		if entry is Dictionary:
			if on_rock(layout, str(entry["room"]), int(entry["was"])):
				continue
			moved += set_storey(story, layout, str(entry["room"]), 0, int(entry["was"]), "no reason for storey %d (heights.json storeys_dropped)" % int(entry["was"]))
	# A room put on storey 0 onto a cell another room holds is squeezed with it into halves (heights.json `squeezed`, round 3): the rooms
	# keep their cell, the half is their size and centre. Only where both rooms still hold the whole cell the bake saw.
	var halves: Array = []
	for entry: Variant in story.data.get("squeezed", []):
		if entry is Dictionary:
			halves.append(entry)
	for entry: Dictionary in halves:
		moved += squeeze(story, layout, str(entry["room"]), entry["rect"])
	var rooms: Variant = story.data.get("rooms", {})
	if rooms is Dictionary:
		for id: Variant in rooms:
			var baked_room: Variant = rooms[id]
			if baked_room is Dictionary and str((baked_room as Dictionary).get("origin", "")) == "hand" and (baked_room as Dictionary).has("was"):
				moved += set_storey(story, layout, str(id), int(baked_room["storey"]), int(baked_room["was"]), "%s (heights.json)" % str(baked_room.get("reason", "a hand statement")))
	return moved

static func settle_storeys(story: HeightStory, layout: MapLayout) -> int:
	var moved: int = apply_storeys(story, layout)
	if moved > 0:
		layout.surface_version += 1      # step 2b: the layout settles nothing, what is memoised from the land starts over
		if not layout.frames.spaces.is_empty():
			LayoutPlacement.stand_spaces(layout, Callable())
			LayoutSeat.realise(layout)
	return moved

static func on_rock(layout: MapLayout, id: String, was: int) -> bool:
	if was <= 0 or not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD:
		return false
	var cell: Vector3i = layout.cell_of(id)
	if cell.z != was:
		return false
	for below: int in range(was - 1, -1, -1):
		for other: Variant in layout.rooms_at(MapLayout.WORLD, Vector3i(cell.x, cell.y, below)):
			if str(other) != id and layout.terrain_of(str(other)) in ["TUNNEL", "CAVERN"]:
				return true
	return false

static func squeeze(story: HeightStory, layout: MapLayout, id: String, rect: Array) -> int:
	if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) or rect.size() < 4:
		return 0
	var size := Vector2(float(rect[2]), float(rect[3]))
	var centre := Vector2(float(rect[0]) + size.x * 0.5, float(rect[1]) + size.y * 0.5)
	if layout.dims_of(id) != Vector2.ONE or not layout.centre_of(id).is_equal_approx(Vector2(layout.cell_of(id).x, layout.cell_of(id).y)):
		return 0
	var before: Array[Vector3i] = layout.cells_under(id)
	layout.rects.sizes[id] = size
	layout.rects.centres[id] = centre
	var cells: Dictionary = layout.own_world_cells()
	var now: Array[Vector3i] = layout.cells_under(id)
	RectIndex.leave(cells, id, before.filter(func(cell: Vector3i) -> bool: return not cell in now))
	RectIndex.enter(cells, id, now)
	return 1

static func set_storey(story: HeightStory, layout: MapLayout, id: String, storey: int, was: int, evidence: String) -> int:
	if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.realised(id):
		return 0
	var cell: Vector3i = layout.cell_of(id)
	if cell.z != was or cell.z == storey:
		return 0
	RoomPositions.move_world_room(layout, id, Vector3i(cell.x, cell.y, storey),
		{"by": "rule", "rule": "storeys", "evidence": evidence, "from": cell, "anchor": ""}, layout.rects.centres.get(id, Vector2.INF))
	return 1
