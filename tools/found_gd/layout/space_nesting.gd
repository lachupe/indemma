class_name SpaceNesting
extends RefCounted


static func nested_in(layout: MapLayout, frame: StringName) -> Array:
	if layout.claimed.nested_version != layout.version or layout.claimed.nested_count != layout.frames.spaces.size():
		var index: Dictionary[StringName, Array] = {}
		for id: StringName in SpaceRead.space_ids(layout):
			var parent := StringName(str(layout.frames.spaces[id].get("parent", "")))
			if not index.has(parent):
				index[parent] = []
			(index[parent] as Array).append(id)
		layout.claimed.nested = index
		layout.claimed.nested_version = layout.version
		layout.claimed.nested_count = layout.frames.spaces.size()
	return layout.claimed.nested.get(frame, [])

static func outer_portal(layout: MapLayout, id: String, side: int) -> StringName:
	for space: StringName in SpaceRead.fronts_from(layout, id):
		var record: Dictionary = layout.frames.spaces[space]
		if SpaceSchema.front_side(record) == side and not bool(record.get("inside", false)) and record["display"] == "portal" \
				and SpaceSchema.front_stair(record).is_empty() and not SpaceSchema.door_only(record) \
				and str(record.get("outside", "")) != "none":
			return space
	return &""

static func house_apart(layout: MapLayout, space: StringName) -> bool:
	var record: Variant = layout.frames.spaces.get(space)
	return record is Dictionary and bool(((record as Dictionary).get("entry", {}) as Dictionary).get("house_apart", false))

static func one_roof(layout: MapLayout, space: StringName, room: String, other: String) -> bool:
	var record: Variant = layout.frames.spaces.get(space)
	if not record is Dictionary:
		return false
	var said: Variant = ((record as Dictionary).get("entry", {}) as Dictionary).get("one_roof", false)
	if not said is Array:
		return bool(said)
	return (said as Array).any(func(group: Array) -> bool: return room in group and other in group)

static func holes(layout: MapLayout, frame: StringName) -> Array[Vector3i]:
	if layout.claimed.holes.has(frame):
		var kept: Array[Vector3i] = []
		kept.assign(layout.claimed.holes[frame])
		return kept
	var candidates: Dictionary[Vector3i, bool] = {}
	if frame != MapLayout.WORLD and str((layout.frames.spaces.get(frame, {}) as Dictionary).get("icon", "")) == "ship":
		var none: Array[Vector3i] = []
		layout.claimed.holes[frame] = none
		return none
	if frame == MapLayout.WORLD:
		for space: StringName in layout.frames.spaces:
			if layout.frames.spaces[space]["parent"] == MapLayout.WORLD and not SpaceRead.house_model(layout, space):
				for room: String in layout.frames.spaces[space]["claimed"]:
					if left_for_another_frame(layout, frame, room):
						candidates[layout.mmapper_cell(room)] = true
	elif layout.frames.spaces.has(frame) and not SpaceRead.house_model(layout, frame):
		for room: String in layout.frames.spaces[frame]["claimed"]:
			if left_for_another_frame(layout, frame, room):
				candidates[layout.mmapper_cell(room)] = true
	var packed: Array[Rect2] = []
	var packed_storeys: Array[int] = []
	for group: StringName in layout.frames.groups:
		if layout.drawn_frame(group) != frame:
			continue
		var members: Array = layout.frames.groups[group]["members"]
		if members.is_empty():
			continue
		var bounds: Rect2 = layout.rect_of(str(members[0]))
		for room: Variant in members:
			bounds = bounds.merge(layout.rect_of(str(room)))
		packed.append(bounds)
		packed_storeys.append(layout.storey_of(str(members[0])))
	var found: Array[Vector3i] = []
	for cell: Vector3i in candidates:
		if not layout.rooms_at(frame, cell).is_empty() or layout.covered(frame, cell) or street_ascent(layout, frame, cell):
			continue
		var in_group: bool = false
		for index: int in range(packed.size()):
			in_group = in_group or (packed_storeys[index] == cell.z and packed[index].has_point(Vector2(cell.x, cell.y)))
		if in_group:
			continue
		var flanks: int = 0
		for side: int in range(4):
			var beyond: Vector3i = cell + Grid.OFFSETS[side]
			if layout.covered(frame, beyond):
				flanks += 1
				continue
			for room: String in layout.rooms_at(frame, beyond):
				if layout.room_table.field(room, "terrain") in MapLayout.TOWN_TERRAIN:
					flanks += 1
					break
		if flanks >= 2 and not under_ground(layout, frame, cell) and Settlement.settled(layout, cell, frame):
			found.append(cell)
	found.sort()
	layout.claimed.holes[frame] = found
	return found.duplicate()

static func street_ascent(layout: MapLayout, frame: StringName, cell: Vector3i) -> bool:
	for room: String in layout.rooms_at(frame, cell - Vector3i(0, 0, 1)):
		if layout.terrain_of(room) not in ["CITY", "ROAD"]:
			continue
		for above: String in layout.room_table.leads(room, "up"):
			if layout.terrain_of(above) not in ["CITY", "ROAD"]:
				continue
			for side: int in range(4):
				if above in layout.rooms_at(frame, cell + Grid.OFFSETS[side]):
					return true
	return false

static func left_for_another_frame(layout: MapLayout, frame: StringName, room: String) -> bool:
	var space: StringName = layout.space_of(room)
	if space == frame:
		return false
	return layout.drawn_frame(space) != frame and layout.frame_of(room) != frame

static func under_ground(layout: MapLayout, frame: StringName, cell: Vector3i) -> bool:
	var ground: int = 0 if frame == MapLayout.WORLD else int(layout.space(frame).get("front_level", 0))
	return cell.z < ground

static func touch(layout: MapLayout, frame: StringName, cell: Vector3i, id: StringName) -> void:
	if not layout.claimed.touching.has(frame):
		layout.claimed.touching[frame] = {}
	var there: Dictionary = layout.claimed.touching[frame]
	if not there.has(cell):
		there[cell] = []
	if not (there[cell] as Array).has(id):
		(there[cell] as Array).append(id)

static func shares_by_design(layout: MapLayout, a: String, b: String, a_rect: Rect2, b_rect: Rect2) -> bool:
	return layout.is_bridge(a) or layout.is_bridge(b) or layout.is_deck(a) or layout.is_deck(b) \
		or LandRead.under_bridge(layout, a) == b or LandRead.under_bridge(layout, b) == a \
		or pier_over(layout, a, b, a_rect, b_rect) or pier_over(layout, b, a, b_rect, a_rect)

static func pier_over(layout: MapLayout, dry: String, water: String, dry_rect: Rect2, water_rect: Rect2) -> bool:
	return not layout.water(dry) and layout.water(water) and water in layout.room_table.leads(dry, "down") \
		and smaller_inside(dry_rect, water_rect)

static func smaller_inside(inner: Rect2, outer: Rect2) -> bool:
	return outer.grow(MapLayout.RECT_EPSILON).encloses(inner) and inner.get_area() < outer.get_area() - MapLayout.RECT_EPSILON

static func clash(layout: MapLayout, a: String, b: String) -> bool:
	var a_rect: Rect2 = layout.rect_of(a)
	var b_rect: Rect2 = layout.rect_of(b)
	return RectIndex.rects_overlap(a_rect, b_rect) and not shares_by_design(layout, a, b, a_rect, b_rect)

const SHARED_CELL_WORDS: String = "rooms in one cell, "

static func is_shared_cell_warning(text: String) -> bool:
	return SHARED_CELL_WORDS in text

static func warn_shared_cells(layout: MapLayout, frame: StringName, cells: Dictionary) -> void:
	for cell: Vector3i in cells:
		var there: Array = cells[cell]
		if there.size() < 2:
			continue
		var standing: PackedStringArray = []
		for room: Variant in there:
			var id: String = str(room)
			var crowded: bool = false
			for other: Variant in there:
				crowded = crowded or (str(other) != id and clash(layout, id, str(other)))
			if not crowded:
				continue
			if not layout.room_name(id) in standing:
				standing.append(layout.room_name(id))
		if standing.size() >= 2:
			layout.warnings.append("%s has %d %s%s: %s" % ["The world" if frame == MapLayout.WORLD else "Space %s" % frame,
				standing.size(), SHARED_CELL_WORDS, cell, ", ".join(standing)])

static func depth_of(layout: MapLayout, id: StringName) -> int:
	var depth: int = 0
	var up: StringName = id
	while layout.frames.spaces.has(up) and depth < 64:
		up = layout.frames.spaces[up]["parent"]
		depth += 1
	return depth

static func claim(layout: MapLayout, frame: StringName, id: StringName, centre: Vector2, half: Vector2, level: int) -> Dictionary[StringName, Array]:
	if not layout.claimed.cells.has(frame):
		layout.claimed.cells[frame] = {}
	if not layout.claimed.rects.has(frame):
		layout.claimed.rects[frame] = []
	var rect := Rect2(centre - half, half * 2.0)
	(layout.claimed.rects[frame] as Array).append({"space": id, "rect": rect, "level": level})
	var covered_claims: Dictionary[StringName, Array] = {}
	for y: int in range(floori(centre.y - half.y + 0.5), ceili(centre.y + half.y - 0.5) + 1):
		for x: int in range(floori(centre.x - half.x + 0.5), ceili(centre.x + half.x - 0.5) + 1):
			var cell := Vector3i(x, y, level)
			var before: Variant = (layout.claimed.cells[frame] as Dictionary).get(cell)
			if before != null and StringName(str(before)) != id and footprints_overlap(layout, StringName(str(before)), cell, rect):
				if not covered_claims.has(StringName(str(before))):
					covered_claims[StringName(str(before))] = []
				(covered_claims[StringName(str(before))] as Array).append(cell)
			(layout.claimed.cells[frame] as Dictionary)[cell] = id
			touch(layout, frame, cell, id)
	return covered_claims

static func footprints_overlap(layout: MapLayout, other: StringName, cell: Vector3i, rect: Rect2) -> bool:
	var square := Rect2(Vector2(cell.x - 0.5, cell.y - 0.5), Vector2.ONE)
	var theirs: Rect2 = square
	var record: Dictionary = layout.frames.spaces.get(other, {})
	if not record.has("cells") and layout.room_table.has(str((record.get("front", {}) as Dictionary).get("room", ""))):
		var fit: Dictionary = record["front_fit"]
		var half: Vector2 = (fit["size"] as Vector2) * 0.5
		theirs = Rect2((fit["at"] as Vector2) - half, half * 2.0)
	var shared: Rect2 = rect.intersection(theirs).intersection(square)
	return shared.get_area() > 0.001

static func record_rule(record: Dictionary) -> String:
	var found: Dictionary = record.get("found", {})
	if not found.is_empty():
		return str(found.get("rule", ""))
	return str(record["rule"]) if not str(record["rule"]).is_empty() else "hand"
