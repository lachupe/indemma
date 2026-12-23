class_name OpsMembership
extends RefCounted


static func dissolved(ops: GeometryOps, id: StringName) -> Dictionary:
	if ops.layout.derived.has(id) or not ops.overlay.space_under(str(id)).is_empty():
		return {"state": SpaceIds.REJECTED}
	return {}

static func stacked_cells(ops: GeometryOps, id: StringName, members: Array[String], frame: Dictionary = {}) -> Dictionary:
	var record: Dictionary = ops.layout.space(id)
	var probe: Dictionary = {"id": id, "members": members.duplicate(), "entry": record.get("entry", {}), "found": record.get("found", {}),
		"claimed": members.duplicate(), "frame": frame if not frame.is_empty() else record.get("frame", {})}
	var cells: Dictionary = {}
	if members.is_empty() or (probe["frame"] as Dictionary).is_empty():
		return cells
	var scratch := MapLayout.new(ops.catalogue)
	LayoutPlacement.lay_out(scratch, probe)
	for room: String in members:
		cells[room] = scratch.cell_of(room)
	return cells

static func hand_back(ops: GeometryOps, id: StringName, leaving: Array[String], going: bool, spaces_changed: Dictionary[StringName, Array], rooms_changed: Dictionary[String, Array]) -> void:
	var record: Dictionary = ops.layout.space(id)
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	if record.is_empty() or parent == MapLayout.WORLD or leaving.is_empty():
		return
	var before: Dictionary = spaces_changed[parent][0] if spaces_changed.has(parent) else ops.overlay.space_entry(str(parent))
	var after: Dictionary = (spaces_changed[parent][1] if spaces_changed.has(parent) else before).duplicate(true)
	var own_list: bool = after.has("rooms") or not ops.layout.derived.has(parent)
	var named: Dictionary[String, bool] = {}
	for room: String in ops.layout.space(parent).get("claimed", []):
		named[room] = true
	var listed: Array = (after.get("rooms" if own_list else "add", []) as Array).duplicate()
	var removed: Array = (after.get("remove", []) as Array).duplicate()
	for room: String in leaving:
		var key: String = SpaceRead.key_of(ops.layout, room)
		removed.erase(key)
		if not named.has(room) and not key in listed:
			listed.append(key)
	after["rooms" if own_list else "add"] = listed
	if removed.is_empty():
		after.erase("remove")
	else:
		after["remove"] = removed
	if not OverlayIO.same(before, after):
		spaces_changed[parent] = [before, after]
	var members: Array[String] = SpaceRead.members_of(ops.layout, parent)
	for room: String in leaving:
		if not room in members:
			members.append(room)
	var stacked: Dictionary = stacked_cells(ops, parent, members)
	var front: String = str(ops.layout.front_way(id).get("room", ""))
	var level: int = RectIndex.authored_cell(ops.layout, front).z if not front.is_empty() else RectIndex.authored_cell(ops.layout, leaving[0]).z
	var placed: Transform3D = RectIndex.frame_in(ops.layout, id, parent)
	var chosen: Dictionary[Vector3i, bool] = {}
	for room: String in leaving:
		var drawn: Vector3 = placed * RectIndex.units(RectIndex.authored_cell(ops.layout, room))
		var near := Vector3i(roundi(drawn.x / Grid.SIZE), roundi(-drawn.z / Grid.SIZE), level)
		var best := Vector3i.MAX
		var best_distance: float = INF
		for dy: int in range(-4, 5):
			for dx: int in range(-4, 5):
				var cell: Vector3i = near + Vector3i(dx, dy, 0)
				var free: bool = not chosen.has(cell) and OpsOccupancy.authoring_rooms(ops, parent, cell).all(func(other: Variant) -> bool: return str(other) in leaving)
				var claim: Variant = SpaceRead.footprints(ops.layout, parent).get(cell)
				free = free and (claim == null or (going and claim == id))
				var distance: float = Vector2(drawn.x / Grid.SIZE - cell.x, -drawn.z / Grid.SIZE - cell.y).length()
				if free and distance < best_distance:
					best_distance = distance
					best = cell
		if best == Vector3i.MAX:
			continue
		chosen[best] = true
		var base: Vector3i = stacked.get(room, ops.layout.mmapper_cell(room))
		var entry_before: Dictionary = ops.overlay.room_entry(room)
		var entry_after: Dictionary = entry_before.duplicate(true)
		SpaceSchema.put_place(entry_after, str(parent), {} if best == base else {"at": [best.x, best.y, best.z], "was": [base.x, base.y, base.z]})
		entry_after = ops.tidy(room, entry_after)
		if not OverlayIO.same(entry_before, entry_after):
			rooms_changed[room] = [entry_before, entry_after]

static func add_rooms_to_space(ops: GeometryOps, group: Array[String], id: StringName, sel: EditSelection) -> GeometryOps.OpResult:
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	var not_laid: GeometryOps.OpResult = ops.unlaid(id, sel)
	if not_laid != null:
		return not_laid
	var record: Dictionary = ops.layout.space(id)
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	var taking: Array[String] = []
	var whole: PackedStringArray = []
	for room: String in group:
		var frame: StringName = ops.layout.space_of(room)
		var joining: String = room
		if frame == id or nested_in(ops, frame, id):
			continue
		if frame != parent:
			var outer: StringName = frame
			while outer != MapLayout.WORLD and ops.layout.space(outer).get("parent", MapLayout.WORLD) != parent:
				outer = ops.layout.space(outer).get("parent", MapLayout.WORLD)
			var door: String = str(ops.layout.front_way(outer).get("room", "")) if outer != MapLayout.WORLD else ""
			if door.is_empty() or ops.layout.space_of(door) != parent:
				return GeometryOps.refused(&"not_in_frame", "%s is in %s, which does not stand where %s does; sremove it from there first." % [
					ops.label_of([room]), ops.space_name(frame), ops.space_name(id)], [room, frame], sel)
			joining = door
			if not ops.space_name(outer) in whole:
				whole.append(ops.space_name(outer))
		if not joining in taking:
			taking.append(joining)
	group = taking
	if group.is_empty():
		return GeometryOps.said("Nothing to add: they are in %s already." % ops.space_name(id), sel)
	var before: Dictionary = ops.overlay.space_entry(str(id))
	var after: Dictionary = before.duplicate(true)
	var own_list: bool = after.has("rooms") or not ops.layout.derived.has(id)
	var keys: Array = (after.get("rooms", []) as Array).duplicate() if own_list else (after.get("add", []) as Array).duplicate()
	var removed: Array = (after.get("remove", []) as Array).duplicate()
	var added: int = 0
	var door: String = str(ops.layout.front_way(id).get("room", ""))
	if door in group:
		var held: Dictionary[String, bool] = {}
		for room: Variant in record.get("members", []):
			held[str(room)] = true
		for room: String in group:
			held[room] = true
		var way: Array = way_in(ops, held, sel, parent)
		if way.is_empty():
			return GeometryOps.refused(&"invalid_value", "%s is the room %s is entered from, and no other room leads into them; it cannot be one of its rooms (snew makes them a space of their own, hidden where no way leads in)." % [
				ops.label_of([door]), ops.space_name(id)], [door], sel)
		var stored: Variant = (record.get("frame", {}) as Dictionary).get("base") if record.get("frame") is Dictionary else null
		var front: Dictionary = front_of(ops, way, held, stored)
		SpaceSchema.move_front(after, str(front["key"]), str(front["into"]))
	for room: String in group:
		var key: String = SpaceRead.key_of(ops.layout, room)
		removed.erase(key)
		if not key in keys:
			keys.append(key)
			added += 1
	if own_list:
		after["rooms"] = keys
	else:
		after["add"] = keys
	if removed.is_empty():
		after.erase("remove")
	else:
		after["remove"] = removed
	if added == 0 and OverlayIO.same(before, after):
		return GeometryOps.said("Nothing to add.", sel)
	var label: String = "Put %s into %s" % [ops.label_of(group), ops.space_name(id)]
	if not whole.is_empty():
		label += ", %s nested in it whole by the room it is entered from" % ", ".join(whole)
	var staying: Array[String] = SpaceRead.members_of(ops.layout, id)
	var joined: Array[String] = staying.duplicate()
	for room: String in group:
		if not room in joined:
			joined.append(room)
	var spaces_changed: Dictionary[StringName, Array] = {id: [before, with_frame(ops, id, after)]}
	reparent(ops, group, id, spaces_changed)
	return ops.written(label, leaving_world(ops, group, pin_others(ops, id, staying, joined)), spaces_changed, sel)

static func nested_in(ops: GeometryOps, frame: StringName, id: StringName) -> bool:
	var up: StringName = frame
	for depth: int in range(16):
		if up == MapLayout.WORLD or up.is_empty():
			return false
		up = ops.layout.space(up).get("parent", MapLayout.WORLD)
		if up == id:
			return true
	return false

static func way_in(ops: GeometryOps, held: Dictionary[String, bool], sel: EditSelection, frame: Variant = null, into: String = "") -> Array:
	ops.layout.build_incoming()
	var outside: Dictionary[String, bool] = {}
	for room: String in held:
		for source: String in ops.layout.frames.incoming.get(room, []):
			if not held.has(source):
				outside[source] = true
	var rooms: Array[String] = outside.keys()
	rooms.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	var best: Array = []
	var best_rank: int = -1
	for room: String in rooms:
		for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
			for target: String in ExitRule.of_room(ops.layout.rooms, room, direction):
				if not held.has(target):
					continue
				var rank: int = 0
				if direction in MapLayout.HORIZONTAL:
					rank += 16
				if frame != null and ops.layout.space_of(room) == frame:
					rank += 8
				if not into.is_empty() and target == into:
					rank += 4
				if sel != null and (room == sel.body or room == sel.looked_at):
					rank += 2
				if rank > best_rank:
					best_rank = rank
					best = [room, direction, target]
	return best

static func front_of(ops: GeometryOps, way: Array, held: Dictionary = {}, base: Variant = null) -> Dictionary:
	var front: Dictionary = {"key": SpaceIds.way_key(SpaceRead.key_of(ops.layout, str(way[0])), str(way[1])), "into": ""}
	if base is Vector3i and not held.is_empty():
		var ordered: Array = held.keys()
		ordered.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
		var cell_of: Callable = func(room: String) -> Variant: return ops.layout.mmapper_cell(room) if ops.layout.rooms.has(room) else null
		if SpaceIds.way_into(ExitRule.of_room(ops.layout.rooms, str(way[0]), str(way[1])), held, ordered, base, cell_of) != str(way[2]):
			front["into"] = SpaceRead.key_of(ops.layout, str(way[2]))
	return front

static func put_front(entry: Dictionary, front: Dictionary) -> void:
	entry["front"] = front["key"]
	if not str(front["into"]).is_empty():
		entry["into"] = front["into"]

static func derived_parent(ops: GeometryOps, held: Dictionary[String, bool]) -> StringName:
	ops.layout.build_incoming()
	var counts: Dictionary[StringName, int] = {}
	for room: String in held:
		for source: String in ops.layout.frames.incoming.get(room, []):
			if not held.has(source):
				var frame: StringName = ops.layout.space_of(source)
				counts[frame] = counts.get(frame, 0) + 1
	var best: StringName = MapLayout.WORLD
	var best_key: Array = []
	for frame: StringName in counts:
		var key: Array = [-counts[frame], depth_of(ops, frame), str(frame)]
		if best_key.is_empty() or key < best_key:
			best_key = key
			best = frame
	return best

static func depth_of(ops: GeometryOps, frame: StringName) -> int:
	var depth: int = 0
	var up: StringName = frame
	while up != MapLayout.WORLD and not up.is_empty() and depth < 16:
		up = ops.layout.space(up).get("parent", MapLayout.WORLD)
		depth += 1
	return depth

static func take_rooms_out(ops: GeometryOps, group: Array[String], sel: EditSelection) -> GeometryOps.OpResult:
	var by_space: Dictionary[StringName, Array] = {}
	for room: String in group:
		var frame: StringName = ops.layout.space_of(room)
		if frame == MapLayout.WORLD:
			continue
		if not by_space.has(frame):
			by_space[frame] = []
		(by_space[frame] as Array).append(room)
	if by_space.is_empty():
		return GeometryOps.refused(&"not_in_frame", "none of %s is in a space." % ops.label_of(group), group, sel)
	var spaces_changed: Dictionary[StringName, Array] = {}
	var rooms_changed: Dictionary[String, Array] = {}
	var taken: PackedStringArray = []
	for id: StringName in by_space:
		var leaving: Array[String] = []
		leaving.assign(by_space[id])
		var members: Array[String] = SpaceRead.members_of(ops.layout, id)
		var whole: bool = leaving.size() >= members.size()
		var before: Dictionary = ops.overlay.space_entry(str(id))
		var after: Dictionary = dissolved(ops, id)
		if not whole:
			after = with_frame(ops, id, without_rooms(ops, id, before, leaving))
			var staying: Array[String] = []
			staying.assign(members.filter(func(room: String) -> bool: return not room in leaving))
			rooms_changed.merge(pin_others(ops, id, members, staying))
		spaces_changed[id] = [before, after]
		hand_back(ops, id, leaving, whole, spaces_changed, rooms_changed)
		reparent(ops, leaving, ops.layout.space(id).get("parent", MapLayout.WORLD), spaces_changed)
		taken.append(("%s, the last of %s, dissolving it" if whole else "%s out of %s") % [ops.label_of(leaving), ops.space_name(id)])
	return ops.written("Take " + "; ".join(taken), rooms_changed, spaces_changed, sel)

static func without_rooms(ops: GeometryOps, id: StringName, entry: Dictionary, leaving: Array[String]) -> Dictionary:
	var after: Dictionary = entry.duplicate(true)
	var own_list: bool = after.has("rooms") or not ops.layout.derived.has(id)
	for room: String in leaving:
		var key: String = SpaceRead.key_of(ops.layout, room)
		if own_list:
			var listed: Array = (after.get("rooms", layout_keys(ops, id)) as Array).duplicate()
			listed.erase(key)
			after["rooms"] = listed
		else:
			var added: Array = (after.get("add", []) as Array).duplicate()
			added.erase(key)
			if added.is_empty(): after.erase("add")
			else: after["add"] = added
			var removed: Array = (after.get("remove", []) as Array).duplicate()
			if not key in removed:
				removed.append(key)
			after["remove"] = removed
	return after

static func with_rooms(ops: GeometryOps, id: StringName, entry: Dictionary, joining: Array[String]) -> Dictionary:
	var after: Dictionary = entry.duplicate(true)
	var own_list: bool = after.has("rooms") or not ops.layout.derived.has(id)
	var keys: Array = (after.get("rooms", layout_keys(ops, id)) as Array).duplicate() if own_list else (after.get("add", []) as Array).duplicate()
	var removed: Array = (after.get("remove", []) as Array).duplicate()
	for room: String in joining:
		var key: String = SpaceRead.key_of(ops.layout, room)
		removed.erase(key)
		if not key in keys:
			keys.append(key)
	after["rooms" if own_list else "add"] = keys
	if removed.is_empty():
		after.erase("remove")
	else:
		after["remove"] = removed
	return after

static func reframed(entry: Dictionary, from: StringName, to: StringName, was: Variant) -> Dictionary:
	var after: Dictionary = entry.duplicate(true)
	if SpaceSchema.repoint_room(after, str(from), str(to)) and was is Vector3i and SpaceSchema.place_in(after, str(to)).has("at"):
		after["local"]["was"] = [was.x, was.y, was.z]
	return after

static func merge_spaces(ops: GeometryOps, id: StringName, gone: StringName, sel: EditSelection) -> GeometryOps.OpResult:
	if id.is_empty() or gone.is_empty():
		return GeometryOps.refused(&"bad_args", "smerge takes the space that stays and the one joining it, as smerge A B (or smerge B with A selected).", [], sel)
	for space: StringName in [id, gone]:
		var not_laid: GeometryOps.OpResult = ops.unlaid(space, sel)
		if not_laid != null:
			return not_laid
		if ops.layout.is_group(space):
			return GeometryOps.refused(&"invalid_value", "%s is a group, a set of rooms with no frame of its own; sadd its rooms instead." % ops.space_name(space), [space], sel)
	if id == gone:
		return GeometryOps.refused(&"invalid_value", "%s cannot merge into itself." % ops.space_name(id), [id], sel)
	if nested_in(ops, id, gone):
		return GeometryOps.refused(&"not_in_frame", "%s stands inside %s; merge the other way round (smerge %s %s)." % [
			ops.space_name(id), ops.space_name(gone), gone, id], [id, gone], sel)
	var staying: Array[String] = SpaceRead.members_of(ops.layout, id)
	var joining: Array[String] = SpaceRead.members_of(ops.layout, gone)
	var joined: Array[String] = staying.duplicate()
	for room: String in joining:
		if not room in joined:
			joined.append(room)
	var before: Dictionary = ops.overlay.space_entry(str(id))
	var spaces_changed: Dictionary[StringName, Array] = {id: [before, with_frame(ops, id, with_rooms(ops, id, before, joining))]}
	spaces_changed[gone] = [ops.overlay.space_entry(str(gone)), dissolved(ops, gone)]
	for space: StringName in ops.layout.frames.spaces:
		if space == gone or space == id or ops.layout.space(space).get("parent", MapLayout.WORLD) != gone:
			continue
		var entry: Dictionary = ops.overlay.space_entry(str(space))
		if entry.has("parent") or (ops.layout.space(space).get("found", {}) as Dictionary).has("parent"):
			var moved: Dictionary = entry.duplicate(true)
			moved["parent"] = str(id)
			spaces_changed[space] = [entry, moved]
	var rooms_changed: Dictionary[String, Array] = pin_others(ops, id, staying, joined)
	var stacked: Dictionary = stacked_cells(ops, id, joined)
	for room: String in joining:
		var entry_before: Dictionary = ops.overlay.room_entry(room)
		var goes: Variant = stacked.get(room)
		var entry_after: Dictionary = reframed(entry_before, gone, id, goes)
		var local: Dictionary = ops.layout.hand_local(room)
		var placed: bool = not local.is_empty() and local["frame"] == str(gone)
		var stood: Vector3i = RectIndex.authored_cell(ops.layout, room)
		if not placed and goes is Vector3i and goes != stood:
			entry_after["local"] = {"space": str(id), "at": [stood.x, stood.y, stood.z], "was": [goes.x, goes.y, goes.z]}
		entry_after = ops.tidy(room, entry_after)
		if not OverlayIO.same(entry_before, entry_after):
			rooms_changed[room] = [entry_before, entry_after]
	var gone_parent: StringName = ops.layout.space(gone).get("parent", MapLayout.WORLD)
	var id_parent: StringName = ops.layout.space(id).get("parent", MapLayout.WORLD)
	var result: GeometryOps.OpResult = ops.written("Merge %s into %s, %d rooms joining it as they stood" % [ops.space_name(gone), ops.space_name(id), joining.size()],
		rooms_changed, spaces_changed, sel)
	if result.ok and gone_parent != id_parent and gone_parent != id:
		ops.warning = "%s stood in %s and %s stands in %s: its ways in from there lead into %s now, from another frame than the one it stands in." % [
			ops.space_name(gone), ops.space_name(gone_parent), ops.space_name(id), ops.space_name(id_parent), ops.space_name(id)]
	if result.ok and not GeometryOps.diff_empty(result.diff):
		result.selection.space = id
	return result

static func split_space(ops: GeometryOps, group: Array[String], given: String, sel: EditSelection) -> GeometryOps.OpResult:
	if group.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	var old: StringName = ops.layout.space_of(group[0])
	for room: String in group:
		if ops.layout.space_of(room) != old:
			return GeometryOps.refused(&"not_in_frame", "%s and %s are in different spaces; ssplit takes rooms of one space." % [ops.label_of([group[0]]), ops.label_of([room])], [group[0], room], sel)
	if old == MapLayout.WORLD:
		return GeometryOps.refused(&"not_in_frame", "%s is in no space; snew makes rooms of the world a space." % ops.label_of(group), group, sel)
	if ops.layout.is_group(old):
		return GeometryOps.refused(&"invalid_value", "%s is a group, which has no frame to split; snew makes the rooms a space." % ops.space_name(old), [old], sel)
	var members: Array[String] = SpaceRead.members_of(ops.layout, old)
	if group.size() >= members.size():
		return GeometryOps.refused(&"invalid_value", "that is every room of %s; sname renames it." % ops.space_name(old), [old], sel)
	var held: Dictionary[String, bool] = {}
	for room: String in group:
		held[room] = true
	var names: Dictionary[String, int] = {}
	for room: String in group:
		var room_name: String = str(ops.catalogue.rooms[room]["name"])
		names[room_name] = names.get(room_name, 0) + 1
	var title: String = given.strip_edges() if not given.strip_edges().is_empty() else LayoutPlacement.most_common(names)
	var keys: Array = []
	for room: String in group:
		keys.append(SpaceRead.key_of(ops.layout, room))
	var record: Dictionary = ops.layout.space(old)
	var family: String = str(record.get("family", EDITOR_FAMILY))
	var entry: Dictionary = {"rooms": keys, "family": family if not family.is_empty() else EDITOR_FAMILY, "origin": "hand", "name": title,
		"evidence": "split from %s in the editor, %d rooms" % [ops.space_name(old), group.size()]}
	var display: String = str(record.get("display", ""))
	if display in ["portal", "miniature", "hidden", SpaceSchema.LEGEND_HOME]:
		entry["display"] = SpaceSchema.written_display(display)
	var id: StringName = minted_id(ops, title)
	var leaving: Array[String] = group.duplicate()
	var staying: Array[String] = []
	staying.assign(members.filter(func(room: String) -> bool: return not held.has(room)))
	var parent: StringName = derived_parent(ops, held)
	var chosen: Array = way_in(ops, held, sel, parent)
	if chosen.is_empty():
		entry["display"] = "hidden"
		entry["evidence"] += ", no room outside them leading in"
		seed_entry(ops, entry, group, group[0], old)
	else:
		put_front(entry, front_of(ops, chosen))
		if display == SpaceSchema.LEGEND_HOME:
			entry["portals"] = {entry["front"]: {"look": SpaceSchema.LOOK_DOOR}}
		seed_entry(ops, entry, group, str(chosen[2]), parent)
	var before: Dictionary = ops.overlay.space_entry(str(old))
	var spaces_changed: Dictionary[StringName, Array] = {old: [before, with_frame(ops, old, without_rooms(ops, old, before, leaving))], id: [{}, entry]}
	reparent(ops, group, id, spaces_changed)
	var rooms_changed: Dictionary[String, Array] = pin_others(ops, old, members, staying)
	rooms_changed.merge(positions_in(ops, id, group, entry), true)
	var result: GeometryOps.OpResult = ops.written("Split %s out of %s as %s%s" % [ops.label_of(group), ops.space_name(old), title,
		", hidden: no room outside them leads in" if chosen.is_empty() else ""], rooms_changed, spaces_changed, sel)
	if result.ok and not GeometryOps.diff_empty(result.diff):
		result.selection.space = id
	return result

static func with_frame(ops: GeometryOps, id: StringName, entry: Dictionary) -> Dictionary:
	var record: Dictionary = ops.layout.space(id)
	if record.is_empty() or entry.is_empty() or SpaceIds.is_rejected(entry):
		return entry
	var result: Dictionary = entry.duplicate(true)
	if not result.has("frame") and record.get("frame") is Dictionary and not (record["frame"] as Dictionary).is_empty():
		result["frame"] = LayoutPlacement.stored_frame(record["frame"])
	if not result.has("parent"):
		result["parent"] = str(record.get("parent", MapLayout.WORLD))
	return result

static func seed_entry(ops: GeometryOps, entry: Dictionary, rooms: Array[String], seed: String, parent: StringName) -> void:
	entry["frame"] = LayoutPlacement.stored_frame(LayoutPlacement.seed_frame(ops.layout, {"members": rooms}, seed))
	entry["parent"] = str(parent)
	if not entry.has("number"):
		entry["number"] = next_number(ops)

static func next_number(ops: GeometryOps) -> int:
	var highest: int = 0
	for id: StringName in ops.layout.frames.spaces:
		highest = maxi(highest, SpaceSchema.number_of(ops.layout, str(id)))
	var said: Dictionary = ops.overlay.spaces()
	for id: Variant in said:
		var number: Variant = (said[id] as Dictionary).get("number") if said[id] is Dictionary else null
		if number is int or number is float:
			highest = maxi(highest, int(number))
	return highest + 1

static func pin_others(ops: GeometryOps, id: StringName, before: Array[String], after: Array[String]) -> Dictionary[String, Array]:
	var changed: Dictionary[String, Array] = {}
	var was: Dictionary = stacked_cells(ops, id, before)
	var now: Dictionary = stacked_cells(ops, id, after)
	for room: String in after:
		if not before.has(room) or not was.has(room) or not now.has(room) or was[room] == now[room]:
			continue
		var local: Dictionary = ops.layout.hand_local(room)
		if not local.is_empty() and local["frame"] == str(id):
			continue
		var stood: Vector3i = was[room]
		var goes: Vector3i = now[room]
		var entry_before: Dictionary = ops.overlay.room_entry(room)
		var entry_after: Dictionary = entry_before.duplicate(true)
		entry_after["local"] = {"space": str(id), "at": [stood.x, stood.y, stood.z], "was": [goes.x, goes.y, goes.z]}
		entry_after = ops.tidy(room, entry_after)
		if not OverlayIO.same(entry_before, entry_after):
			changed[room] = [entry_before, entry_after]
	return changed

static func reparent(ops: GeometryOps, rooms: Array[String], to: StringName, spaces_changed: Dictionary[StringName, Array]) -> void:
	for room: String in rooms:
		for space: StringName in SpaceRead.fronts_from(ops.layout, room):
			if space == to:
				continue
			var before: Dictionary = spaces_changed[space][0] if spaces_changed.has(space) else ops.overlay.space_entry(str(space))
			var after: Dictionary = (spaces_changed[space][1] if spaces_changed.has(space) else before).duplicate(true)
			if not after.has("parent") or str(after["parent"]) == str(to):
				continue
			after["parent"] = str(to)
			spaces_changed[space] = [before, after]

static func layout_keys(ops: GeometryOps, id: StringName) -> Array:
	var keys: Array = []
	for room: String in SpaceRead.members_of(ops.layout, id):
		keys.append(SpaceRead.key_of(ops.layout, room))
	return keys

const EDITOR_FAMILY: String = "space"

static func minted_id(ops: GeometryOps, title: String) -> StringName:
	var taken: Dictionary = {}
	for id: StringName in ops.layout.frames.spaces:
		taken[str(id)] = true
	for id: Variant in ops.layout.derived:
		taken[str(id)] = true
	for id: Variant in ops.overlay.spaces():
		taken[str(id)] = true
	return StringName(SpaceIds.mint(title, taken))

static func make_space(ops: GeometryOps, group: Array[String], given: String, sel: EditSelection) -> GeometryOps.OpResult:
	if group.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	var held: Dictionary[String, bool] = {}
	for room: String in group:
		held[room] = true
	var names: Dictionary[String, int] = {}
	for room: String in group:
		var room_name: String = str(ops.catalogue.rooms[room]["name"])
		names[room_name] = names.get(room_name, 0) + 1
	var title: String = given.strip_edges() if not given.strip_edges().is_empty() else LayoutPlacement.most_common(names)
	var keys: Array = []
	for room: String in group:
		keys.append(SpaceRead.key_of(ops.layout, room))
	var entry: Dictionary = {"rooms": keys, "family": EDITOR_FAMILY, "origin": "hand", "name": title, "evidence": "made in the editor from %d rooms" % group.size()}
	var id: StringName = minted_id(ops, title)
	var parent: StringName = derived_parent(ops, held)
	var chosen: Array = way_in(ops, held, sel, parent)
	if chosen.is_empty():
		entry["display"] = "hidden"
		entry["evidence"] += ", no room outside them leading in"
		seed_entry(ops, entry, group, group[0], MapLayout.WORLD)
		var made: GeometryOps.OpResult = ops.written("Make %s a hidden space: no room outside them leads in, so it is drawn only from inside" % title, leaving_world(ops, group), {id: [{}, entry]}, sel)
		if not GeometryOps.diff_empty(made.diff):
			made.selection.space = id
		return made
	put_front(entry, front_of(ops, chosen))
	seed_entry(ops, entry, group, str(chosen[2]), parent)
	var spaces_changed: Dictionary[StringName, Array] = {id: [{}, entry]}
	reparent(ops, group, id, spaces_changed)
	var result: GeometryOps.OpResult = ops.written("Make %s a local space" % title, leaving_world(ops, group), spaces_changed, sel)
	if not GeometryOps.diff_empty(result.diff):
		result.selection.space = id
	return result

static func positions_in(ops: GeometryOps, id: StringName, rooms: Array[String], entry: Dictionary) -> Dictionary[String, Array]:
	var stacked: Dictionary = stacked_cells(ops, id, rooms, LayoutPlacement.frame_numbers(ops.layout, {"entry": entry, "members": rooms}))
	var changed: Dictionary[String, Array] = {}
	for room: String in rooms:
		var before: Dictionary = ops.overlay.room_entry(room)
		var after: Dictionary = before.duplicate(true)
		var cell: Vector3i = RectIndex.authored_cell(ops.layout, room)
		var base: Vector3i = stacked.get(room, ops.layout.mmapper_cell(room))
		SpaceSchema.put_place(after, str(id), {} if cell == base else {"at": [cell.x, cell.y, cell.z], "was": [base.x, base.y, base.z]})
		drop_world_lines(after)
		after = ops.tidy(room, after)
		if not OverlayIO.same(before, after):
			changed[room] = [before, after]
	return changed

static func drop_world_lines(entry: Dictionary) -> void:
	entry.erase("position")
	if entry.get("size") is Dictionary and SpaceSchema.size_frame(entry).is_empty():
		entry.erase("size")

static func leaving_world(ops: GeometryOps, rooms: Array[String], changed: Dictionary[String, Array] = {}) -> Dictionary[String, Array]:
	for room: String in rooms:
		var before: Dictionary = changed[room][0] if changed.has(room) else ops.overlay.room_entry(room)
		var after: Dictionary = (changed[room][1] if changed.has(room) else before).duplicate(true)
		drop_world_lines(after)
		after = ops.tidy(room, after)
		if not OverlayIO.same(before, after):
			changed[room] = [before, after]
	return changed

static func squash_rooms(ops: GeometryOps, group: Array[String], given: String, sel: EditSelection) -> GeometryOps.OpResult:
	if group.size() < 2:
		return GeometryOps.refused(&"nothing_selected", "select two rooms or more to squash, the first the one whose cell they take (Ctrl+click, or mselect A B).", group, sel)
	var first: String = group[0]
	var frame: StringName = ops.layout.space_of(first)
	for room: String in group:
		if ops.layout.space_of(room) != frame:
			return GeometryOps.refused(&"not_in_frame", "%s and %s are drawn in different frames; squash rooms of one frame." % [ops.label_of([first]), ops.label_of([room])], [first, room], sel)
	var held: Dictionary[String, bool] = {}
	for room: String in group:
		held[room] = true
	var at_first: Vector3i = RectIndex.authored_cell(ops.layout, first)
	var best: Array = way_in(ops, held, sel, frame, first)
	if best.is_empty() or ops.layout.space_of(str(best[0])) != frame:
		return GeometryOps.refused(&"not_in_frame", "no room of their frame leads into them, so no cell of it is theirs to squash into; snew makes them a space of their own, hidden where no way leads in.", group, sel)
	var keys: Array = []
	for room: String in group:
		keys.append(SpaceRead.key_of(ops.layout, room))
	var title: String = given.strip_edges() if not given.strip_edges().is_empty() else str(ops.catalogue.rooms[first]["name"])
	var id: StringName = minted_id(ops, title)
	var entry: Dictionary = {"rooms": keys, "family": EDITOR_FAMILY, "display": "miniature", "origin": "hand", "name": title,
		"evidence": "squashed into the cell of %s in the editor, %d rooms" % [ops.label_of([first]), group.size()]}
	put_front(entry, front_of(ops, best))
	entry["portals"] = {entry["front"]: {"at": [at_first.x, at_first.y], "size": [1.0, 1.0]}}
	seed_entry(ops, entry, group, str(best[2]), frame)
	var spaces_changed: Dictionary[StringName, Array] = {id: [{}, entry]}
	reparent(ops, group, id, spaces_changed)
	var result: GeometryOps.OpResult = ops.written("Squash %s into the cell of %s" % [ops.label_of(group), ops.label_of([first])], positions_in(ops, id, group, entry), spaces_changed, sel)
	if not GeometryOps.diff_empty(result.diff):
		result.selection.space = id
	return result

static func squash_into(ops: GeometryOps, group: Array[String], given: String, sel: EditSelection) -> GeometryOps.OpResult:
	if group.size() < 2:
		return GeometryOps.refused(&"nothing_selected", "select the room to squash into first, then the rooms to stand in its front (Ctrl+click, or mselect A B C).", group, sel)
	var host: String = group[0]
	var rest: Array[String] = []
	rest.assign(group.slice(1))
	var frame: StringName = ops.layout.space_of(host)
	for room: String in rest:
		if ops.layout.space_of(room) != frame:
			return GeometryOps.refused(&"not_in_frame", "%s and %s are drawn in different frames; squash rooms of one frame." % [ops.label_of([host]), ops.label_of([room])], [host, room], sel)
	var side: int = -1
	var entrance: String = ""
	for direction: String in MapLayout.HORIZONTAL:
		for target: String in ExitRule.of_room(ops.catalogue.rooms, host, direction):
			if side < 0 and target in rest:
				side = MapLayout.HORIZONTAL.find(direction)
				entrance = target
	if side < 0:
		return GeometryOps.refused(&"not_in_frame", "%s has no way across into %s, which would be the way into its front." % [ops.label_of([host]), ops.label_of(rest)], [host], sel)
	var keys: Array = []
	for room: String in rest:
		keys.append(SpaceRead.key_of(ops.layout, room))
	var normal: Vector3i = Grid.OFFSETS[side]
	var size: Vector2 = Vector2(Grid.SIZE, GeometryOps.FRONT_DEPTH) if normal.x == 0 else Vector2(GeometryOps.FRONT_DEPTH, Grid.SIZE)
	var centre: Vector3 = ops.centre_now(host)
	var middle: Vector2 = Vector2(centre.x, centre.y) + Vector2(normal.x, normal.y) * (0.5 - GeometryOps.FRONT_DEPTH * 0.5 / Grid.SIZE)
	var title: String = given.strip_edges() if not given.strip_edges().is_empty() else str(ops.catalogue.rooms[entrance]["name"])
	var id: StringName = minted_id(ops, title)
	var entry: Dictionary = {"rooms": keys, "family": EDITOR_FAMILY, "display": "miniature", "origin": "hand", "name": title,
		"evidence": "squashed into the %s front of %s in the editor, %d rooms" % [MapLayout.HORIZONTAL[side], ops.label_of([host]), rest.size()]}
	put_front(entry, front_of(ops, [host, MapLayout.HORIZONTAL[side], entrance]))
	entry["portals"] = {entry["front"]: {"at": [snappedf(middle.x, 0.0001), snappedf(middle.y, 0.0001)],
		"size": [snappedf(size.x / SpaceSchema.UNITS, 0.0001), snappedf(size.y / SpaceSchema.UNITS, 0.0001)]}}
	seed_entry(ops, entry, rest, entrance, frame)
	var spaces_changed: Dictionary[StringName, Array] = {id: [{}, entry]}
	reparent(ops, rest, id, spaces_changed)
	var result: GeometryOps.OpResult = ops.written("Squash %s into the %s front of %s" % [ops.label_of(rest), MapLayout.HORIZONTAL[side], ops.label_of([host])],
		positions_in(ops, id, rest, entry), spaces_changed, sel)
	if not GeometryOps.diff_empty(result.diff):
		result.selection.space = id
	return result
