class_name RoomPositions
extends RefCounted


static func hand_size(layout: MapLayout, id: String, frame: StringName) -> Vector2:
	var size: Dictionary = hand_size_line(layout, id, frame)
	if size.is_empty():
		return Vector2.ONE
	var cells: Array = size["cells"]
	return Vector2(clampf(float(cells[0]), MapLayout.ROOM_SIZE_MIN, MapLayout.ROOM_SIZE_MAX), clampf(float(cells[1]), MapLayout.ROOM_SIZE_MIN, MapLayout.ROOM_SIZE_MAX))

static func hand_size_line(layout: MapLayout, id: String, frame: StringName) -> Dictionary:
	var entry: Variant = layout.places.hand.get(id)
	var size: Variant = (entry as Dictionary).get("size") if entry is Dictionary else null
	if not size is Dictionary or not (size as Dictionary).get("cells") is Array or ((size as Dictionary)["cells"] as Array).size() != 2:
		return {}
	if SpaceSchema.size_frame(entry) != ("" if frame == MapLayout.WORLD else str(frame)):
		return {}
	return size

static func hand_exit_at(layout: MapLayout, id: String, direction: String) -> Variant:
	var entry: Variant = layout.places.hand.get(id)
	var exits: Variant = (entry as Dictionary).get("exits_at") if entry is Dictionary else null
	return (exits as Dictionary).get(direction) if exits is Dictionary else null

static func hand_shift(layout: MapLayout, id: String, frame: StringName) -> Vector2:
	var size: Dictionary = hand_size_line(layout, id, frame)
	if size.is_empty() or str(size.get("grow", "")) != "ne":
		return Vector2.ZERO
	return (hand_size(layout, id, frame) - Vector2.ONE) * 0.5

static func hand_scale(layout: MapLayout, id: String) -> float:
	var entry: Variant = layout.places.hand.get(id)
	var scale: Variant = (entry as Dictionary).get("scale") if entry is Dictionary else null
	if (scale is float or scale is int) and float(scale) > 0.0 and float(scale) <= 1.0:
		return float(scale)
	return NAN

static func covered_cells(layout: MapLayout, id: String) -> Array[Vector3i]:
	return layout.cells_under(id)

const BUILDING_TERRAIN: String = "INDOORS"
const MEET_SIDES: Array[int] = [1, 2]

static func meet_neighbours(layout: MapLayout, members: Array, held: Dictionary[String, bool]) -> void:
	var by_cell: Dictionary[Vector3i, Array] = {}
	var built: Array[String] = []
	var placed: Array[String] = []
	for room: Variant in members:
		var id: String = str(room)
		if not layout.rooms.has(id) or layout.rects.realised.has(id):
			continue
		placed.append(id)
		if layout.terrain_of(id) != BUILDING_TERRAIN:
			continue
		built.append(id)
		var cell: Vector3i = layout.cell_of(id)
		if not by_cell.has(cell):
			by_cell[cell] = []
		by_cell[cell].append(id)
	for id: String in built:
		for side: int in MEET_SIDES:
			for other: Variant in by_cell.get(layout.cell_of(id) + Grid.OFFSETS[side], []):
				meet(layout, id, str(other), side, placed, held)

static func meet(layout: MapLayout, low: String, high: String, side: int, placed: Array[String], held: Dictionary[String, bool]) -> void:
	if held.has(low) and held.has(high):
		return
	var axis: int = 0 if side == 2 else 1
	var across: int = 1 - axis
	var low_rect: Rect2 = layout.rect_of(low)
	var high_rect: Rect2 = layout.rect_of(high)
	if minf(low_rect.end[across], high_rect.end[across]) - maxf(low_rect.position[across], high_rect.position[across]) <= MapLayout.RECT_EPSILON:
		return
	var near: float = low_rect.end[axis]
	var far: float = high_rect.position[axis]
	if far - near <= MapLayout.RECT_EPSILON:
		return
	var line: float = float(layout.cell_of(low)[axis]) + 0.5
	var low_to: float = near
	var high_from: float = far
	if held.has(low):
		high_from = near
	elif held.has(high):
		low_to = far
	elif near >= line - MapLayout.RECT_EPSILON:
		low_to = far
	elif far <= line + MapLayout.RECT_EPSILON:
		high_from = near
	else:
		low_to = line
		high_from = line
	var grown_low: Rect2 = stretched(low_rect, axis, low_rect.position[axis], low_to)
	var grown_high: Rect2 = stretched(high_rect, axis, high_from, high_rect.end[axis])
	if not keeps_cell(layout, low, grown_low) or not keeps_cell(layout, high, grown_high):
		return
	var storey: int = layout.storey_of(low)
	for other: String in placed:
		if other == low or other == high or layout.storey_of(other) != storey:
			continue
		var there: Rect2 = layout.rect_of(other)
		if RectIndex.rects_overlap(grown_low, there) or RectIndex.rects_overlap(grown_high, there):
			return
	take_rect(layout, low, grown_low)
	take_rect(layout, high, grown_high)

static func stretched(rect: Rect2, axis: int, from: float, to: float) -> Rect2:
	var start: Vector2 = rect.position
	var end: Vector2 = rect.end
	start[axis] = from
	end[axis] = to
	return Rect2(start, end - start)

static func keeps_cell(layout: MapLayout, id: String, rect: Rect2) -> bool:
	var cell: Vector3i = layout.cell_of(id)
	return RectIndex.centre_cell(rect.get_center(), cell.z) == cell

static func take_rect(layout: MapLayout, id: String, rect: Rect2) -> void:
	var cell: Vector3i = layout.cell_of(id)
	var centre: Vector2 = rect.get_center()
	if rect.size.is_equal_approx(Vector2.ONE):
		layout.rects.sizes.erase(id)
	else:
		layout.rects.sizes[id] = rect.size
	if centre.is_equal_approx(Vector2(cell.x, cell.y)):
		layout.rects.centres.erase(id)
	else:
		layout.rects.centres[id] = centre

static func take_hand_rect(layout: MapLayout, id: String, frame: StringName, cell: Vector3i, exact: Variant) -> Vector3i:
	var size: Vector2 = hand_size(layout, id, frame)
	if size != Vector2.ONE:
		layout.rects.sizes[id] = size
	var scale: float = hand_scale(layout, id)
	if not is_nan(scale):
		layout.rects.scales[id] = scale
	var centre: Vector2 = (Vector2(exact.x, exact.y) if exact is Vector3 else Vector2(cell.x, cell.y)) + hand_shift(layout, id, frame)
	var at: Vector3i = RectIndex.centre_cell(centre, cell.z)
	if centre.is_equal_approx(Vector2(at.x, at.y)):
		layout.rects.centres.erase(id)
	else:
		layout.rects.centres[id] = centre
	return at

static func apply_world_sizes(layout: MapLayout) -> void:
	for key: Variant in layout.places.hand:
		var id: String = str(key)
		if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD:
			continue
		var size: Vector2 = hand_size(layout, id, MapLayout.WORLD)
		var scale: float = hand_scale(layout, id)
		if not is_nan(scale):
			layout.rects.scales[id] = scale
		var shift: Vector2 = hand_shift(layout, id, MapLayout.WORLD)
		if size == Vector2.ONE and shift == Vector2.ZERO:
			continue
		var before: Array[Vector3i] = layout.cells_under(id)
		layout.rects.sizes[id] = size
		if shift != Vector2.ZERO:
			var centre: Vector2 = layout.centre_of(id) + shift
			var at: Vector3i = RectIndex.centre_cell(centre, layout.storey_of(id))
			if at != layout.cell_of(id):
				layout.places.local[id] = at
			layout.rects.centres[id] = centre
		var cells: Dictionary = layout.own_world_cells()
		var now: Array[Vector3i] = layout.cells_under(id)
		RectIndex.leave(cells, id, before.filter(func(cell: Vector3i) -> bool: return not cell in now))
		RectIndex.enter(cells, id, now)

static func base_cell(layout: MapLayout, id: String) -> Vector3i:
	if layout.space_of(id) == MapLayout.WORLD:
		return layout.mmapper_cell(id)
	if layout.places.stacked.has(id):
		return layout.places.stacked[id]
	if layout.places.moved.has(id):
		return layout.places.moved[id]["from"]
	return RectIndex.authored_cell(layout, id)

static func stale_entry(layout: MapLayout, id: String, hand: Dictionary, reason: String, now: Vector3i, now_in: StringName) -> Dictionary:
	var entry: Dictionary = {"room": id, "frame": str(hand["frame"]), "reason": reason, "was": hand["was"], "now": now,
		"in": str(now_in), "entry": layout.places.hand[id]}
	if str(hand.get("field", "")) == "local":
		entry["field"] = "local"
	entry["text"] = stale_text(entry)
	return entry

static func note_stale(layout: MapLayout, id: String, hand: Dictionary, reason: String, now: Vector3i, now_in: StringName) -> void:
	if not seed_answered(layout.places.hand.get(id), str(hand.get("field", "position")), reason):
		layout.places.stale.append(stale_entry(layout, id, hand, reason, now, now_in))

static func seed_answered(entry: Variant, field: String, reason: String) -> bool:
	if reason != "frame_rejected" or not entry is Dictionary:
		return false
	var line: Variant = (entry as Dictionary).get(field)
	return line is Dictionary and str((line as Dictionary).get("origin", "")) == LINE_SEED

const LINE_SEED: String = "pandora"

static func frame_reason(layout: MapLayout, frame: String) -> String:
	if frame.is_empty():
		return "room_not_in_frame"
	if StringName(frame) in layout.rejected:
		return "frame_rejected"
	if layout.space(StringName(frame)).is_empty():
		return "frame_undefined"
	return "room_not_in_frame"

static func stale_text(entry: Dictionary) -> String:
	var frame: String = str(entry.get("frame", ""))
	var named: String = "the world" if frame.is_empty() else frame
	var now_in: String = "the world" if str(entry.get("in", "")).is_empty() else str(entry.get("in", ""))
	var line: String = {"size": "size", "local": "place in its space"}.get(str(entry.get("field", "position")), "position")
	match str(entry.get("reason", "")):
		"frame_rejected":
			return "its %s was made in %s, which is turned down; it is in %s now" % [line, named, now_in]
		"frame_undefined":
			return "its %s was made in %s, which no layer or rule makes now; it is in %s now" % [line, named, now_in]
		"room_not_in_frame":
			return "its %s was made in %s; it is in %s now" % [line, named, now_in]
		"moved_by_map":
			return "the base of the room moved from %s to %s in %s; the hand's position still applies" % [entry.get("was"), entry.get("now"), now_in]
	return "its %s no longer matches" % line

static func place_by_hand(layout: MapLayout) -> void:
	var ids: Array = layout.places.hand.keys()
	ids.sort()
	for key: Variant in ids:
		var id: String = str(key)
		if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD:
			continue
		var local: Dictionary = layout.hand_local(id)
		if not local.is_empty():
			note_stale(layout, id, local, frame_reason(layout, str(local["frame"])), layout.mmapper_cell(id), MapLayout.WORLD)
		var hand: Dictionary = layout.hand_position(id)
		if hand.is_empty() or bool(hand["keep"]):
			continue
		var base: Vector3i = layout.mmapper_cell(id)
		if hand["was"] != null and hand["was"] != base:
			layout.places.base_moved.append(stale_entry(layout, id, hand, "moved_by_map", base, MapLayout.WORLD))
		if (hand["exact"] as Vector3).is_equal_approx(Vector3(base)):
			continue
		move_world_room(layout, id, hand["at"], {"by": "hand", "rule": "", "evidence": "put here by hand", "from": base, "anchor": ""},
			Vector2((hand["exact"] as Vector3).x, (hand["exact"] as Vector3).y))

static func move_world_room(layout: MapLayout, id: String, to: Vector3i, why: Dictionary, centre: Vector2 = Vector2.INF) -> void:
	var cells: Dictionary = layout.own_world_cells()
	RectIndex.leave(cells, id, layout.cells_under(id))
	layout.places.local[id] = to
	if centre == Vector2.INF or centre.is_equal_approx(Vector2(to.x, to.y)):
		layout.rects.centres.erase(id)
	else:
		layout.rects.centres[id] = centre
	RectIndex.enter(cells, id, layout.cells_under(id))
	layout.places.moved[id] = why

static func place_detached(layout: MapLayout) -> void:
	var stored: Variant = layout.found_moves.get("detached")
	if stored is Array:
		if stored_detached_holds(layout, stored):
			for move: Array in stored:
				move_world_room(layout, move[0], move[1], (move[2] as Dictionary).duplicate())
			place_cellars(layout)
			place_treetops(layout)
			return
		layout.found_moves["refused"] = "detached"
	var reserved: Dictionary[Vector3i, bool] = {}
	var incoming_ready: bool = false
	for exit: Array in misplaced_exits(layout):
		var anchor: String = exit[0]
		var direction: String = exit[1]
		var target: String = exit[2]
		var side: int = MapLayout.HORIZONTAL.find(direction)
		var vertical: bool = side < 0
		if layout.frame_of(anchor) != MapLayout.WORLD or layout.frame_of(target) != MapLayout.WORLD:
			continue
		var step: Vector3i = layout.cell_of(target) - layout.cell_of(anchor)
		if vertical:
			var rise: int = 1 if direction == "up" else -1
			if step == Vector3i(0, 0, rise):
				continue
			if step.z == 0 and maxi(absi(step.x), absi(step.y)) <= RuleSettings.of(layout).raised_reach:
				continue
		elif step == Grid.OFFSETS[side]:
			continue
		if layout.places.moved.has(target) or layout.kept(target) or layout.deathtrap(target) or layout.deathtrap(anchor):
			continue
		var wanted: Array[Vector3i] = belongs_at(layout, anchor, direction, target)
		if wanted.is_empty():
			continue
		if not incoming_ready:
			layout.build_incoming()
			incoming_ready = true
		var group: Array[String] = detached_group(layout, target, anchor)
		if group.is_empty():
			continue
		if not detached_group(layout, anchor, target, group.size()).is_empty():
			continue
		var own: Dictionary[String, bool] = {}
		for room: String in group:
			own[room] = true
		for cell: Vector3i in wanted:
			var offset: Vector3i = cell - layout.cell_of(target)
			if not group_fits(layout, group, own, offset, reserved):
				continue
			var stacked: bool = cell.z != layout.cell_of(anchor).z
			var rule: String = "across the side it opens onto"
			if vertical:
				rule = ("over its way up" if direction == "up" else "under its way down") if stacked \
					else ("beside its way up, raised" if direction == "up" else "beside its way down, sunk")
			var distance: int = absi(offset.x) + absi(offset.y) + absi(offset.z)
			var evidence: String = "%s (%s) leads %s to %s, which MMapper drew %d cell%s from there" % [
				str(layout.rooms[anchor].get("name", "")), anchor, direction, "it" if group.size() == 1 else "this group of %d" % group.size(),
				distance, "" if distance == 1 else "s"]
			var starts: Dictionary[String, Vector3i] = {}
			for room: String in group:
				starts[room] = layout.cell_of(room)
			for room: String in group:
				move_world_room(layout, room, starts[room] + offset, {"by": "rule", "rule": rule, "evidence": evidence,
					"from": starts[room], "anchor": anchor})
				reserved[starts[room] + offset] = true
			break
	place_cellars(layout)
	place_treetops(layout)

static func place_cellars(layout: MapLayout) -> void:
	var ids: Array = layout.rooms.keys()
	ids.sort()
	for key: Variant in ids:
		var room: String = str(key)
		var anchor: String = cellar_anchor(layout, room)
		if anchor.is_empty():
			continue
		var exits: Dictionary = layout.rooms[room]["exits"]
		var rise: int = -1 if exits.has("up") else 1
		var to: Vector3i = layout.cell_of(anchor) + Vector3i(0, 0, rise)
		var from: Vector3i = layout.cell_of(room)
		if to == from:
			continue
		var taken: bool = false
		for other: Variant in layout.rooms_at(MapLayout.WORLD, to):
			taken = taken or str(other) != room
		if taken:
			continue
		move_world_room(layout, room, to, {"by": "rule", "rule": "under its way up" if rise < 0 else "over its way down",
			"evidence": "%s (%s) is INDOORS and leads only %s, to %s (%s): a cellar or a hollow %s it" % [
				str(layout.rooms[room].get("name", "")), room, "up" if rise < 0 else "down",
				str(layout.rooms[anchor].get("name", "")), anchor, "under" if rise < 0 else "over"],
			"from": from, "anchor": anchor})

static func cellar_anchor(layout: MapLayout, room: String) -> String:
	if layout.terrain_of(room) != "INDOORS":
		return ""
	return only_way_anchor(layout, room)


static func place_treetops(layout: MapLayout) -> void:
	var words: RegEx = WordLists.rx("room_positions.TREETOP_WORDS")
	var ids: Array = layout.rooms.keys()
	ids.sort()
	for key: Variant in ids:
		var room: String = str(key)
		var exits: Dictionary = layout.rooms[room]["exits"]
		if not exits.has("down") or not treetop_words(layout, room, words):
			continue
		var anchor: String = only_way_anchor(layout, room)
		if anchor.is_empty():
			continue
		var to: Vector3i = layout.cell_of(anchor) + Vector3i(0, 0, 1)
		var from: Vector3i = layout.cell_of(room)
		if to == from:
			continue
		var taken: bool = false
		for other: Variant in layout.rooms_at(MapLayout.WORLD, to):
			taken = taken or str(other) != room
		if taken:
			continue
		move_world_room(layout, room, to, {"by": "rule", "rule": "over its way down, up its tree",
			"evidence": "%s (%s) leads only down, to %s (%s), and its words put it up a tree: the tree's crown over its foot" % [
				str(layout.rooms[room].get("name", "")), room, str(layout.rooms[anchor].get("name", "")), anchor],
			"from": from, "anchor": anchor})

static func treetop_words(layout: MapLayout, room: String, words: RegEx) -> bool:
	var text: String = str(layout.rooms[room].get("name", ""))
	var fields: Dictionary = layout.rooms[room].get("fields", {})
	if fields.has("description") and not (fields["description"] as Array).is_empty():
		text += " " + str(fields["description"][0])
	return words.search(text) != null

static func only_way_anchor(layout: MapLayout, room: String) -> String:
	if layout.frame_of(room) != MapLayout.WORLD or layout.places.moved.has(room) or layout.kept(room) or layout.deathtrap(room):
		return ""
	var exits: Dictionary = layout.rooms[room]["exits"]
	var anchor: String = ""
	var ways: int = 0
	for direction: String in exits:
		var entry: Dictionary = exits[direction]
		if not (entry["flags"] as Array).has("EXIT"):
			continue
		if not direction in MapLayout.VERTICAL:
			return ""
		ways += 1
		for target: String in entry["outgoing"]:
			if target == room or not layout.rooms.has(target):
				continue
			if not anchor.is_empty() and anchor != target:
				return ""
			anchor = target
	if anchor.is_empty() or ways != 1 or layout.frame_of(anchor) != MapLayout.WORLD or layout.deathtrap(anchor):
		return ""
	layout.build_incoming()
	for other: Variant in layout.frames.incoming.get(room, []):
		if str(other) != anchor and str(other) != room:
			return ""
	return anchor

static func misplaced_exits(layout: MapLayout) -> Array[Array]:
	if layout.places.misplaced_rooms == layout.rooms.size():
		return layout.places.misplaced
	layout.places.misplaced = []
	layout.places.misplaced_rooms = layout.rooms.size()
	var ids: Array = layout.rooms.keys()
	ids.sort()
	for key: Variant in ids:
		var anchor: String = str(key)
		var room: Dictionary = layout.rooms[anchor]
		var here: Array = room["map_position_enu"]
		var exits: Dictionary = room["exits"]
		for direction: String in exits:
			var side: int = MapLayout.HORIZONTAL.find(direction)
			if side < 0 and direction != "up" and direction != "down":
				continue
			var entry: Dictionary = exits[direction]
			if not (entry["flags"] as Array).has("EXIT"):
				continue
			var offset: Vector3i = Grid.OFFSETS[side] if side >= 0 else Vector3i(0, 0, 1 if direction == "up" else -1)
			for target: String in entry["outgoing"]:
				if target == anchor or not layout.rooms.has(target):
					continue
				var there: Array = layout.rooms[target]["map_position_enu"]
				if int(there[0]) - int(here[0]) != offset.x or int(there[1]) - int(here[1]) != offset.y or int(there[2]) - int(here[2]) != offset.z:
					layout.places.misplaced.append([anchor, direction, target])
	return layout.places.misplaced

static func group_fits(layout: MapLayout, group: Array[String], own: Dictionary[String, bool], offset: Vector3i, reserved: Dictionary[Vector3i, bool]) -> bool:
	for room: String in group:
		var to: Vector3i = layout.cell_of(room) + offset
		if reserved.has(to):
			return false
		for other: Variant in layout.rooms_at(MapLayout.WORLD, to):
			if not own.has(str(other)):
				return false
	return true

static func belongs_at(layout: MapLayout, anchor: String, direction: String, target: String) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	var from: Vector3i = layout.cell_of(anchor)
	var there: Vector3i = layout.cell_of(target)
	if direction in MapLayout.VERTICAL:
		if RuleSettings.stacks(layout, target):
			found.append(from + Vector3i(0, 0, 1 if direction == "up" else -1))
			return found
		var toward := Vector2(there.x - from.x, there.y - from.y)
		var sides: Array[int] = [0, 1, 2, 3]
		sides.sort_custom(func(a: int, b: int) -> bool:
			var da: float = Vector2(Grid.OFFSETS[a].x, Grid.OFFSETS[a].y).dot(toward)
			var db: float = Vector2(Grid.OFFSETS[b].x, Grid.OFFSETS[b].y).dot(toward)
			return da > db or (is_equal_approx(da, db) and a < b))
		for side: int in sides:
			var beside_cell: Vector3i = from + Grid.OFFSETS[side]
			var through: bool = false
			for other: String in ExitRule.of_room(layout.rooms, anchor, MapLayout.HORIZONTAL[side]):
				through = through or other != target
			if not through:
				found.append(beside_cell)
		return found
	var side: int = MapLayout.HORIZONTAL.find(direction)
	for back: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
		if anchor in ExitRule.of_room(layout.rooms, target, back) and back != MapPresentation.opposite(direction):
			return found
	found.append(from + Grid.OFFSETS[side])
	return found

static func detached_group(layout: MapLayout, start: String, anchor: String, most: int = -1) -> Array[String]:
	if most < 0:
		most = RuleSettings.of(layout).detached_rooms
	var group: Array[String] = [start]
	var seen: Dictionary[String, bool] = {start: true, anchor: true}
	var head: int = 0
	while head < group.size():
		var room: String = group[head]
		head += 1
		if layout.water(room) or layout.places.moved.has(room) or layout.kept(room):
			return []
		var near_rooms: Array[String] = []
		for direction: String in layout.rooms[room]["exits"]:
			for other: String in ExitRule.of_room(layout.rooms, room, direction):
				near_rooms.append(other)
		for other: Variant in layout.frames.incoming.get(room, []):
			near_rooms.append(str(other))
		for other: String in near_rooms:
			if seen.has(other) or layout.frame_of(other) != MapLayout.WORLD:
				continue
			seen[other] = true
			if layout.deathtrap(other):
				continue
			group.append(other)
			if group.size() > most:
				return []
	return group


const DETACHED_RULE: String = "L-4"
const UNDER_RULE: String = "L-2b"

static func found_holds(found: Dictionary) -> Dictionary:
	var check: Dictionary = FoundLayer.check(found)
	if check["state"] == "missing":
		return {"state": "computed", "why": "no found.json", "warn": false}
	var steps: String = str((found["found"] as Dictionary).get("steps", ""))
	var last: String = steps.get_slice("-", steps.get_slice_count("-") - 1)
	if not last.is_valid_int() or int(last) < 5:
		return {"state": "computed", "why": "found.json holds no rule moves (steps %s): run tools/found.gd" % steps, "warn": true}
	return {"state": ""}

static func inputs_fingerprint(data: Dictionary) -> String:
	var lines: PackedStringArray = []
	var rooms: Dictionary = data.get("rooms", {})
	for id: Variant in rooms:
		if not rooms[id] is Dictionary:
			continue
		for field: String in ["position", "local", "size", "scale"]:
			if (rooms[id] as Dictionary).has(field):
				lines.append("r|%s|%s=%s" % [id, field, JSON.stringify(rooms[id][field], "", true)])
	var spaces: Dictionary = data.get("spaces", {})
	for id: Variant in spaces:
		lines.append("s|%s=%s" % [id, JSON.stringify(spaces[id], "", true)])
	lines.sort()
	return "|".join(lines).md5_text().left(12)

static func cell_of_list(at: Array) -> Vector3i:
	return Vector3i(int(at[0]), int(at[1]) if at.size() > 1 else 0, int(at[2]) if at.size() > 2 else 0)

static func stored_detached_holds(layout: MapLayout, stored: Array) -> bool:
	var seen: Dictionary[String, bool] = {}
	var cells: Dictionary[Vector3i, bool] = {}
	for move: Variant in stored:
		if not move is Array or (move as Array).size() != 3:
			return false
		var room: String = str(move[0])
		var why: Dictionary = move[2]
		var anchor: String = str(why.get("anchor", ""))
		if seen.has(room) or cells.has(move[1]) or not layout.rooms.has(room) or not layout.rooms.has(anchor):
			return false
		seen[room] = true
		cells[move[1]] = true
		if layout.frame_of(room) != MapLayout.WORLD or layout.frame_of(anchor) != MapLayout.WORLD or layout.places.moved.has(room) \
				or layout.kept(room) or layout.deathtrap(room) or layout.cell_of(room) != why["from"]:
			return false
	return true

static func detached_moves_of(layout: MapLayout) -> Array[Dictionary]:
	var groups: Array[Array] = []
	var last: String = ""
	for room: String in layout.places.moved:
		var why: Dictionary = layout.places.moved[room]
		if str(why.get("by", "")) != "rule" or str(why.get("rule", "")) == "storeys":
			continue
		var group: String = "%s|%s" % [why.get("anchor", ""), why.get("evidence", "")]
		if group != last:
			groups.append([])
			last = group
		(groups[groups.size() - 1] as Array).append(room)
	var result: Array[Dictionary] = []
	for group: Array in groups:
		var start: String = str(group[0])
		var anchor: String = str(layout.places.moved[start]["anchor"])
		var way: String = ""
		for direction: String in layout.rooms[anchor]["exits"]:
			if way.is_empty() and start in (layout.rooms[anchor]["exits"][direction] as Dictionary).get("outgoing", []):
				way = direction
		for n: int in range(group.size()):
			var room: String = str(group[n])
			var why: Dictionary = layout.places.moved[room]
			result.append({"room": room, "at": layout.cell_of(room), "from": why["from"], "how": str(why["rule"]),
				"evidence": str(why["evidence"]), "anchor": anchor, "way": way, "start": start, "n": n})
	return result

const DEAD_NAMED: int = 12

static func dead_notice(dead: Array[Dictionary]) -> String:
	var counts: Dictionary[String, int] = {}
	var positions: int = 0
	var sizes: int = 0
	for line: Dictionary in dead:
		if str(line.get("field", "position")) == "size":
			sizes += 1
			continue
		positions += 1
		counts[str(line["reason"])] = counts.get(str(line["reason"]), 0) + 1
	var said: PackedStringArray = []
	if positions > 0:
		var parts: PackedStringArray = []
		for reason: String in MapOverlay.DEAD_REASONS:
			if counts.has(reason):
				parts.append("%d %s" % [counts[reason], reason])
		said.append("%d hand position%s no longer match%s (%s)" % [positions, "" if positions == 1 else "s",
			"es" if positions == 1 else "", ", ".join(parts)])
	if sizes > 0:
		said.append("%d hand size%s name%s a space the room is not in" % [sizes, "" if sizes == 1 else "s", "s" if sizes == 1 else ""])
	if said.is_empty():
		return ""
	var named: PackedStringArray = []
	for line: Dictionary in dead.slice(0, DEAD_NAMED):
		named.append("%s (%s): %s" % [line["room"], line.get("field", "position"), line.get("text", line["reason"])])
	var more: String = "" if dead.size() <= DEAD_NAMED else "; and %d more (tools/map_report.gd lists them)" % (dead.size() - DEAD_NAMED)
	return "%s: %s%s. Point each line at the space that holds the room now, or take it out where a later space stands in for it." % [
		"; ".join(said), "; ".join(named), more]
