extends RefCounted


static func failures(layout: MapLayout, map: MapCatalogue, visuals: MapOverlay) -> Array[String]:
	var said: Array[String] = []
	if not layout.warnings.is_empty():
		said.append("The spaces apply without warnings: %s" % [layout.warnings.slice(0, 5)])
	var holder: Dictionary[String, StringName] = {}
	var twice: Array[String] = []
	var doorless: Array[StringName] = []
	var not_entered: Array[StringName] = []
	var off_stair: Array[StringName] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		for room: String in SpaceNesting.members_of(layout, id):
			if holder.has(room) or layout.space_of(room) != id or (layout.frame_of(room) != id) != layout.miniature_space(id) \
					or (layout.miniature_space(id) and layout.frame_of(room) != layout.drawn_frame(id)):
				twice.append(room)
			holder[room] = id
		var front: Dictionary = layout.front_way(id)
		if not str(front.get("to", "")) in record["members"]:
			doorless.append(id)
		if record["display"] != "hidden":
			var entering: Dictionary = RectIndex.crossing(layout, str(front.get("room", "")), str(front.get("to", "")))
			if layout.miniature_space(id):
				if str(front.get("room", "")).is_empty() or not entering.is_empty() or not layout.realised(str(front.get("to", ""))):
					not_entered.append(id)
			elif str(front.get("room", "")).is_empty() or not bool(entering.get("entering", false)) or entering.get("space") != id:
				not_entered.append(id)
		if not at_stairwell(layout, map, visuals, id, record):
			off_stair.append(id)
	if not twice.is_empty():
		said.append("No room is in two frames: %s" % [twice.slice(0, 5)])
	if not doorless.is_empty():
		said.append("Every space has its entrance among its own rooms: %s" % [doorless.slice(0, 5)])
	if not not_entered.is_empty():
		said.append("Every space drawn is entered from its anchor into its entrance: %s" % [not_entered.slice(0, 5)])
	if not off_stair.is_empty():
		said.append("Every space entered by a way up or down stands at its anchor's stairwell as a stair head or a shaft: %s" % [off_stair.slice(0, 5)])
	var traces: Array[String] = stray_holes(layout)
	if not traces.is_empty():
		said.append("Every hole of every frame is a cell a room drawn in another frame left: %s" % [traces.slice(0, 10)])
	return said


static func at_stairwell(layout: MapLayout, map: MapCatalogue, visuals: MapOverlay, id: StringName, record: Dictionary) -> bool:
	var way: String = SpaceEntries.front_stair(record)
	if way.is_empty() or str(record["display"]) == LayoutPlacement.LEGEND_HOME or not BankMouth.way_of(map, id, record, layout.front_way(id)).is_empty():
		return true
	var spot: Array = RoomLayout.EXITS[way]["at"]
	var seated: bool = bool(record.get("seated", false))
	var by_hand: bool = record["footprint_by"] == "hand"
	var standing: bool = (record["footprint_by"] == "stairwell" or by_hand) and bool(record["inside"]) and SpaceEntries.front_side(record) == -1 \
		and (by_hand or seated or (LayoutPlacement.fit_in_units(record)["at"] as Vector2).is_equal_approx(Vector2(float(spot[0]), float(spot[1])))) \
		and (record["icon"] in ["stair", "shaft"] or record["icon_by"] == "hand"
			or LocalSpaceRoot.stairwell_model_of(map, visuals, record) in ["stair", "shaft"])
	if standing and record["display"] == "miniature":
		var entrance: Vector3 = RectIndex.room_transform(layout, SpaceEntries.front_into(record), record["parent"]).origin
		var centre: Vector3 = record["footprint_centre"]
		var reach: Vector2 = (record.get("reach", Vector2.ZERO) as Vector2) * float(record["scale"]) if seated else Vector2.ZERO
		var middle := Vector2(centre.x - reach.x, centre.z + reach.y)
		standing = Vector2(entrance.x, entrance.z).is_equal_approx(middle) \
			and is_equal_approx(entrance.y, centre.y + (1.0 if way == "up" else -1.0) * Grid.LEVEL_HEIGHT)
	return standing


static func stray_holes(layout: MapLayout) -> Array[String]:
	var frames_at: Dictionary[Vector3i, Dictionary] = {}
	for room: String in layout.rooms:
		var cell: Vector3i = layout.mmapper_cell(room)
		if not frames_at.has(cell):
			frames_at[cell] = {}
		frames_at[cell][layout.frame_of(room)] = true
	var traces: Array[String] = []
	for frame: StringName in [MapLayout.WORLD] + layout.frames.spaces.keys():
		for cell: Vector3i in SpaceNesting.holes(layout, frame):
			var there: Dictionary = frames_at.get(cell, {})
			if there.is_empty() or (there.size() == 1 and there.has(frame)):
				traces.append("%s %s" % [frame, cell])
	return traces
