class_name OpsWhere
extends RefCounted


static func where_text(ops: GeometryOps, room: String) -> String:
	var mm: Vector3i = ops.layout.mmapper_cell(room)
	var ours: Vector3i = ops.cell_now(room)
	var frame: StringName = ops.layout.space_of(room)
	var text: String = "%s (%s): MMapper %d, %d, %d" % [ops.catalogue.room_table.name_of(room), room, mm.x, mm.y, mm.z]
	if ours != mm or frame != MapLayout.WORLD:
		text += "; Indemma %d, %d, %d in %s" % [ours.x, ours.y, ours.z, "the world" if frame == MapLayout.WORLD else "%s (%s)" % [ops.space_name(frame), ops.drawn_word(frame)]]
	var size: Vector2i = ops.size_now(room)
	if size != Vector2i.ONE:
		text += ", %d by %d cells" % [size.x, size.y]
	if ops.pending_room(room):
		text += " -- written, and drawn there once the map is laid out again"
	else:
		var why: Dictionary = ops.layout.moved(room)
		if not why.is_empty():
			text += " -- %s" % ("put there by hand" if why["by"] == "hand" else "%s: %s" % [why["rule"], why["evidence"]])
		elif ops.layout.kept(room):
			text += " -- kept where the map has it by hand"
	var line: Dictionary = off_line(ops, room)
	if not line.is_empty():
		text += "; its hand position %s %s: %s" % [str(line["frame"]) if not str(line["frame"]).is_empty() else "in the world",
			"applies over a base that moved" if bool(line.get("applied", false)) else "is not applied", line["reason"]]
	return text

static func where_report(ops: GeometryOps, group: Array[String]) -> String:
	var lines: PackedStringArray = []
	for room: String in group:
		lines.append(where_text(ops, room))
	var off: Dictionary = off_lines(ops)
	var listed: Array[Dictionary] = []
	listed.append_array(off["stale"])
	listed.append_array(off["dead"])
	if not listed.is_empty():
		lines.append("%s the layout does not apply, or applies over a base that moved; mstale move, keep or drop answers them:" % positions_word(listed.size()))
		for item: Dictionary in listed.slice(0, 24):
			lines.append("  %s: %s" % [ops.label_of([str(item["room"])]), item["reason"]])
		if listed.size() > 24:
			lines.append("  and %d more" % (listed.size() - 24))
	var kept: Array = off["kept"]
	if not kept.is_empty():
		var names: PackedStringArray = []
		for item: Dictionary in kept.slice(0, 8):
			names.append(ops.label_of([str(item["room"])]))
		lines.append("%s kept for a frame the room is not in now, applied once it is back there: %s%s" % [positions_word(kept.size()),
			", ".join(names), " and %d more" % (kept.size() - 8) if kept.size() > 8 else ""])
	return "\n".join(lines)

static func positions_word(count: int) -> String:
	return "1 hand position" if count == 1 else "%d hand positions" % count

static func off_lines(ops: GeometryOps) -> Dictionary:
	var key: Array = [ops.layout, ops.layout.version, ops._edits, ops.overlay]
	if not ops._off.is_empty() and ops._off_key == key:
		return ops._off
	var found: Dictionary[String, Array] = {"stale": [], "dead": [], "kept": []}
	var seen: Dictionary[String, bool] = {}
	if ops.overlay.has_method("dead_positions"):
		var dead: Variant = ops.overlay.call("dead_positions", ops.layout)
		if dead is Array:
			for item: Variant in dead:
				if not item is Dictionary or not ops.catalogue.room_table.has(str((item as Dictionary).get("room", ""))):
					continue
				var room: String = str(item["room"])
				if seen.has(room):
					continue
				if str((item as Dictionary).get("reason", "")) == "moved_by_map":
					continue
				seen[room] = true
				(found["dead"] as Array).append({"room": room, "frame": str(item.get("frame", "")),
					"reason": str(item.get("reason", "the space it was put in is gone")), "was": null, "now": null,
					"field": str(item.get("field", "position"))})
	for item: Dictionary in ops.layout.places.stale + ops.layout.places.base_moved:
		var room: String = str(item.get("room", ""))
		if seen.has(room) or not ops.catalogue.room_table.has(room):
			continue
		seen[room] = true
		var entry: Dictionary = item["entry"] if item.get("entry") is Dictionary else {}
		if entry.is_empty() and ops.overlay.room_entry(room).get("position") is Dictionary:
			entry = ops.overlay.room_entry(room)["position"]
		var frame: String = str(item.get("frame", entry.get("frame", "")))
		var here: String = "" if ops.layout.space_of(room) == MapLayout.WORLD else str(ops.layout.space_of(room))
		var line: Dictionary = {"room": room, "frame": frame, "reason": str(item.get("text", item.get("reason", ""))), "was": null, "now": null,
			"applied": str(item.get("reason", "")) == "moved_by_map", "field": str(item.get("field", "position"))}
		var level: int = ops.layout.mmapper_cell(room).z
		if frame == here:
			line["was"] = GeometryOps.cell_from(item.get("was", entry.get("was")), level)
			line["now"] = GeometryOps.cell_from(item["now"], level) if item.has("now") else RoomPositions.base_cell(ops.layout, room)
			(found["stale"] as Array).append(line)
		elif frame.is_empty() or not ops.layout.space(StringName(frame)).is_empty():
			(found["kept"] as Array).append(line)
		else:
			(found["dead"] as Array).append(line)
	for kind: String in found:
		(found[kind] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["room"]).naturalnocasecmp_to(str(b["room"])) < 0)
	ops._off = found
	ops._off_key = key
	return ops._off

static func lost(ops: GeometryOps) -> Array[Dictionary]:
	var off: Dictionary = off_lines(ops)
	var found: Array[Dictionary] = []
	found.append_array(off["stale"])
	found.append_array(off["dead"])
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["room"]).naturalnocasecmp_to(str(b["room"])) < 0)
	return found

const KNOWN_LOST_PATH: String = "res://data/lost_places_known.json"

static func known_lost() -> Dictionary:
	var parsed: Variant = JsonFile.read_if_exists(KNOWN_LOST_PATH)
	return (parsed as Dictionary).get("rooms", {}) if parsed is Dictionary else {}

static func known_lost_rooms(ops: GeometryOps) -> Dictionary[String, String]:
	var rooms: Dictionary[String, String] = {}
	for stored: Variant in known_lost():
		var key: String = str(stored)
		var id: String = ""
		if ops.catalogue.room_table.has(key):
			id = key
		elif key.begins_with(OverlayKeys.SERVER_PREFIX):
			id = MapLayout.resolve_key(ops.layout, key)
		else:
			id = ops.catalogue.room_of_key(key)
		if not id.is_empty():
			rooms[id] = key
	return rooms

static func lost_line(ops: GeometryOps, item: Dictionary) -> String:
	var room: String = str(item["room"])
	var after: String = str(ops.lost_after.get(room, ""))
	return "%s: %s%s" % [ops.label_of([room]), item["reason"], ", lost after: %s" % after if not after.is_empty() else ""]

static func lost_report(ops: GeometryOps) -> String:
	var found: Array[Dictionary] = lost(ops)
	if found.is_empty():
		return "No lost hand places: the layout applies every hand position where the hand put it."
	var lines: PackedStringArray = ["%d lost hand place%s, each to answer before the pack closes (mstale move, keep or drop, for all or the rooms named):" % [
		found.size(), "" if found.size() == 1 else "s"]]
	for index: int in range(found.size()):
		lines.append("%d. %s" % [index + 1, lost_line(ops, found[index])])
	return "\n".join(lines)

static func off_line(ops: GeometryOps, room: String) -> Dictionary:
	var off: Dictionary = off_lines(ops)
	for kind: String in ["stale", "dead", "kept"]:
		for item: Dictionary in off[kind]:
			if str(item["room"]) == room:
				return item
	return {}

static func answer_off(ops: GeometryOps, answer: String, only: Array[String], sel: EditSelection) -> GeometryOps.OpResult:
	var off: Dictionary = off_lines(ops)
	var chosen: Array[Dictionary] = []
	var gone: PackedStringArray = []
	var listed: Array[Dictionary] = []
	listed.append_array(off["stale"])
	listed.append_array(off["dead"])
	for item: Dictionary in listed:
		if not only.is_empty() and not str(item["room"]) in only:
			continue
		if answer != "drop" and (item["was"] == null or item["now"] == null):
			gone.append(str(item["room"]))
			continue
		chosen.append(item)
	if chosen.is_empty():
		if not gone.is_empty():
			return GeometryOps.refused(&"not_in_frame", "the spaces those hand positions were put in are gone, so there is no map to move them with or keep them by; mstale drop takes them out.", Array(gone), sel)
		return GeometryOps.refused(&"nothing_selected", "no hand position%s is out of step with the map; mwhere lists them." % (" of those rooms" if not only.is_empty() else ""), only, sel)
	var entries: Dictionary = {}
	var answered: Array[String] = []
	for item: Dictionary in chosen:
		var room: String = str(item["room"])
		answered.append(room)
		var before: Dictionary = ops.overlay.room_entry(room)
		var after: Dictionary = before.duplicate(true)
		var field: String = "local" if str(item.get("field", "position")) == "local" else "position"
		if answer == "drop" or not after.get(field) is Dictionary:
			if field == "local":
				SpaceSchema.drop_local_place(after)
			else:
				after.erase(field)
		else:
			var position: Dictionary = (after[field] as Dictionary).duplicate(true)
			var was: Vector3i = item["was"]
			var now: Vector3i = item["now"]
			if answer == "move" and position.get("at") is Array and (position["at"] as Array).size() >= 2:
				var at: Array = position["at"]
				var point := Vector3(float(at[0]), float(at[1]), float(at[2]) if at.size() > 2 else float(was.z))
				position["at"] = GeometryOps.cell_array(point + Vector3(now - was))
			position["was"] = [now.x, now.y, now.z]
			after[field] = position
		entries[room] = [before, ops.tidy(room, after)]
	var label: String = {"move": "Move the hand positions of %s with the map", "keep": "Keep the hand positions of %s where they were put",
		"drop": "Drop the hand positions of %s"}[answer] % ops.label_of(answered)
	return ops.written(label, entries, {}, sel)
