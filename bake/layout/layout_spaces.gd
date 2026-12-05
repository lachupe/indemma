class_name LayoutSpaces
extends RefCounted


static func apply_spaces(layout: MapLayout, section: Dictionary, rules: SpaceRules = null, positions: Dictionary = {}) -> void:
	var started: int = Time.get_ticks_usec()
	mark_falls(layout)
	var reshaped: bool = not layout.frames.spaces.is_empty() or not layout.places.local.is_empty()
	layout.frames.reset()
	layout.rects.reset()
	layout.lifted.reset()
	layout.places.reset(positions)
	layout.claimed.reset()
	layout.doors.reset()
	layout.land.under.clear()
	layout.frames.order.clear()
	GroundChoice.drop_elevation(layout)
	layout._world_cells = layout.cells
	layout.warnings.clear()
	layout.superseded.clear()
	layout.rejected.clear()
	layout.in_world.clear()
	layout.version += 1
	layout.derived = {}
	layout.rules_census = {}
	layout.rules_dropped = []
	layout.rules_source = ""
	if rules != null:
		layout.derived = SpaceEntries.rules_entries(rules.entries)
		layout.rules_census = rules.census
		layout.rules_dropped = rules.dropped
		layout.rules_source = rules.source
	var names: Dictionary[String, bool] = {}
	for id: StringName in layout.derived:
		names[str(id)] = true
	for key: Variant in section:
		if section[key] is Dictionary:
			names[str(key)] = true
	var keys: Array = names.keys()
	keys.sort()
	var candidates: Array[Dictionary] = []
	for key: Variant in keys:
		var id := StringName(str(key))
		var hand: Dictionary = section.get(str(key), {}) if section.get(str(key), {}) is Dictionary else {}
		var record: Dictionary = SpaceEntries.resolve_entry(layout, id, hand, layout.derived.get(id, {}))
		if not record.is_empty():
			candidates.append(record)
	candidates = SpaceEntries.give_way(layout, candidates)
	var groups: Array[Dictionary] = []
	for record: Dictionary in candidates:
		if str((record["entry"] as Dictionary).get("display", "")) == "group":
			groups.append(record)
	for record: Dictionary in groups:
		candidates.erase(record)
	var resolved_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var size_a: int = (a["claimed"] as Array).size()
		var size_b: int = (b["claimed"] as Array).size()
		return size_a < size_b or (size_a == size_b and str(a["id"]) < str(b["id"])))
	var holder: Dictionary[String, StringName] = {}
	for attempt: int in range(candidates.size() + 1):
		holder.clear()
		var by_id: Dictionary[StringName, Dictionary] = {}
		for record: Dictionary in candidates:
			by_id[record["id"]] = record
			var own: Array[String] = []
			for room: String in record["claimed"]:
				if not holder.has(room):
					holder[room] = record["id"]
					own.append(room)
			record["members"] = own
		var dropped: Array[Dictionary] = []
		var unsettled: Dictionary[StringName, bool] = {}
		for record: Dictionary in candidates:
			if not SpaceEntries.settle_front(layout, record, holder):
				dropped.append(record)
				unsettled[record["id"]] = true
		for record: Dictionary in candidates:
			record["parent"] = SpaceEntries.parent_of(layout, record, holder, by_id)
		for record: Dictionary in candidates:
			if unsettled.has(record["id"]):
				continue
			var seen: Dictionary[StringName, bool] = {record["id"]: true}
			var up: StringName = record["parent"]
			var circular: bool = false
			while up != MapLayout.WORLD:
				if seen.has(up):
					circular = true
					break
				seen[up] = true
				up = StringName(str((by_id.get(up, {}) as Dictionary).get("parent", MapLayout.WORLD)))
			if circular:
				layout.warnings.append("Space %s is entered from inside itself" % record["id"])
				dropped.append(record)
		for record: Dictionary in candidates:
			if not unsettled.has(record["id"]) and not record in dropped and LayoutPlacement.stands_in_world(layout, record, holder):
				dropped.append(record)
				layout.in_world.append(record["id"])
		if dropped.is_empty():
			break
		for record: Dictionary in dropped:
			candidates.erase(record)
	for record: Dictionary in candidates:
		layout.frames.spaces[record["id"]] = record
		layout.doors.set_front_way(record["id"], record["front"])
		record["frame"] = LayoutPlacement.frame_numbers(layout, record)
	settle_groups(layout, groups, holder)
	var settled_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	if layout.frames.spaces.is_empty():
		RoomPositions.place_by_hand(layout)
		if rules != null:
			RoomPositions.place_detached(layout)
		RoomPositions.apply_world_sizes(layout)
		LayoutLand.place_under_bridges(layout)
		SpaceNesting.warn_shared_cells(layout, MapLayout.WORLD, layout._world_cells)
		layout.surface_version += 1
		if rules != null and layout.story != null:
			StoryStoreys.settle_storeys(layout.story, layout)
		layout.apply_ms = {"resolve": snappedf(resolved_ms, 0.1), "total": snappedf(settled_ms, 0.1)}
		return
	layout._world_cells = layout.cells.duplicate()
	var emptied: Dictionary[Vector3i, bool] = {}
	for room: String in holder:
		emptied[layout.mmapper_cell(room)] = true
	for cell: Vector3i in emptied:
		var left: Array = []
		for room: String in layout.cells.get(cell, []):
			if not holder.has(room):
				left.append(room)
		if left.is_empty():
			layout._world_cells.erase(cell)
		else:
			layout._world_cells[cell] = left
	for id: StringName in layout.frames.spaces:
		var record: Dictionary = layout.frames.spaces[id]
		LayoutPlacement.lay_out(layout, record)
		for room: String in record["members"]:
			layout.frames.frame_of[room] = id
	RoomPositions.place_by_hand(layout)
	if rules != null:
		RoomPositions.place_detached(layout)
	RoomPositions.apply_world_sizes(layout)
	LayoutLand.place_under_bridges(layout)
	SpaceNesting.warn_shared_cells(layout, MapLayout.WORLD, layout._world_cells)
	var laid_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	layout.surface_version += 1
	LayoutPlacement.place_spaces(layout)
	if rules != null and layout.story != null:
		StoryStoreys.settle_storeys(layout.story, layout)
	var total_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	layout.apply_ms = {"resolve": snappedf(resolved_ms, 0.1), "settle": snappedf(settled_ms - resolved_ms, 0.1),
		"lay_out": snappedf(laid_ms - settled_ms, 0.1), "place": snappedf(total_ms - laid_ms, 0.1), "total": snappedf(total_ms, 0.1)}

static func settle_groups(layout: MapLayout, groups: Array[Dictionary], holder: Dictionary[String, StringName]) -> void:
	groups.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var size_a: int = (a["claimed"] as Array).size()
		var size_b: int = (b["claimed"] as Array).size()
		return size_a < size_b or (size_a == size_b and str(a["id"]) < str(b["id"])))
	for record: Dictionary in groups:
		var stored: Variant = (record.get("entry", {}) as Dictionary).get("parent")
		var parent: StringName = StringName(str(stored)) if stored is String else holder.get(SpaceEntries.front_into(record), MapLayout.WORLD)
		var members: Array[String] = []
		var names: Dictionary[String, int] = {}
		for room: String in record["claimed"]:
			if holder.get(room, MapLayout.WORLD) == parent and not layout.frames.group_of.has(room):
				members.append(room)
				var name: String = str(layout.rooms[room].get("name", ""))
				names[name] = names.get(name, 0) + 1
		if members.is_empty():
			layout.warnings.append("Group %s: every room it names is another group's or another space's" % record["id"])
			continue
		record["members"] = members
		record["parent"] = parent
		record["display"] = "group"
		record["display_by"] = "hand"
		record["name"] = str((record["entry"] as Dictionary).get("name", LayoutPlacement.most_common(names)))
		layout.frames.groups[record["id"]] = record
		for room: String in members:
			layout.frames.group_of[room] = record["id"]

static func stored_moves(catalogue: MapCatalogue, overlay: MapOverlay, rules: SpaceRules, live_edits: bool = false) -> Dictionary:
	var found: Dictionary = overlay.found if overlay != null else {}
	var held: Dictionary = RoomPositions.found_holds(found)
	if not str(held["state"]).is_empty():
		return held
	var spaces_state: String = str(rules.found_state.get("state", "")) if rules != null else ""
	if spaces_state == "live area":
		return {"state": "live", "why": "a hand's statement moved the spaces (a live area)", "warn": false}
	if not spaces_state in ["stored", "rules changed", "layers changed"]:
		return {"state": "computed", "why": "the spaces are not found.json's (%s)" % spaces_state, "warn": false}
	if live_edits and RoomPositions.inputs_fingerprint(overlay.data) != RoomPositions.inputs_fingerprint(overlay.base):
		return {"state": "live", "why": "the edited layer states positions, sizes or spaces: the rule's moves are worked out", "warn": false}
	var detached: Array = []
	var under: Dictionary = {}
	var rooms: Dictionary = found.get("rooms", {})
	var room: Callable = func(key: Variant) -> String: return OverlayKeys.found_room(str(key), catalogue)
	for id: Variant in rooms:
		var entry: Dictionary = rooms[id] if rooms[id] is Dictionary else {}
		var position: Dictionary = entry.get("position", {}) if entry.get("position") is Dictionary else {}
		var facts: Dictionary = entry.get("found", {}) if entry.get("found") is Dictionary else {}
		var rule: String = str(position.get("rule", ""))
		if rule.is_empty():
			continue
		var incomplete: Dictionary = {"state": "computed", "why": "found.json's move of %s is incomplete" % id, "warn": true}
		if not catalogue.rooms.has(str(id)) or not position.get("at") is Array or not position.get("was") is Array:
			return incomplete
		var at: Vector3i = RoomPositions.cell_of_list(position["at"])
		var was: Vector3i = RoomPositions.cell_of_list(position["was"])
		if rule == RoomPositions.DETACHED_RULE:
			var move: Dictionary = facts.get("move", {}) if facts.get("move") is Dictionary else {}
			var anchor: String = room.call(move.get("anchor", ""))
			var start: String = room.call(move.get("start", ""))
			var way: String = str(move.get("way", ""))
			if not catalogue.rooms.has(anchor) or not catalogue.rooms.has(start) or not move.has("how"):
				return incomplete
			var exits: Dictionary = catalogue.rooms[anchor].get("exits", {})
			var outgoing: Array = (exits.get(way, {}) as Dictionary).get("outgoing", [])
			detached.append([anchor, exits.keys().find(way), outgoing.find(start), int(move.get("n", 0)), str(id), at,
				{"by": "rule", "rule": str(move["how"]), "evidence": str(position.get("evidence", "")), "from": was, "anchor": anchor}])
		elif rule == RoomPositions.UNDER_RULE:
			var said: Dictionary = facts.get("under", {}) if facts.get("under") is Dictionary else {}
			var course: Array = said.get("course", []) if said.get("course") is Array else []
			if course.size() != 2 or not said.has("bridge"):
				return incomplete
			under[str(id)] = [room.call(said["bridge"]), room.call(course[0]), room.call(course[1])]
	detached.sort_custom(func(a: Array, b: Array) -> bool:
		for index: int in range(4):
			if a[index] != b[index]:
				return a[index] < b[index]
		return false)
	var moves: Array = []
	for move: Array in detached:
		moves.append([move[4], move[5], move[6]])
	var ordered: Dictionary = {}
	if not under.is_empty():
		for id: String in catalogue.rooms:
			if under.has(id):
				ordered[id] = under[id]
	return {"state": "stored", "why": "", "warn": false, "detached": moves, "under": ordered}

static func mark_falls(layout: MapLayout) -> void:
	layout.falls.clear()
	for id: String in layout.rooms:
		if layout.deathtrap(id) and SpaceRulesMap.death_kind(layout.death_words(id)) == "fall":
			layout.falls[id] = true
