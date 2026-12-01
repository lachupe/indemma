class_name OpsHeights
extends RefCounted

# The world's heights in words (FEAT.81; FEAT.76 Q25): the bake owns the heights of the world's frame
# (docs/tasks/archive/height-field/SPEC.md section 5), so the editor says them as the hand's height statements in
# data/overlays/heights_hand.json, which the next bake reads, and lists each as "needs bake" until a bake has seen it
# (data/world/heights.json `statements`).
#
#   mstorey N                       the room is on storey N (MMapper's is wrong): its `position` on that storey, drawn there
#                                   now, and a statement {kind "storey", storey N} for the bake to sort the land by
#   mheight above B [by U]          the room is higher ground than room B, by at least U (the bake's default 2.0)
#   mheight level B                 the room's floor is level with room B's
#   mheight at U                    the room's floor is at U, in the world's units
#   mheight off                     the statements of those kinds the room is the first of, taken out
#   mheight                         the room's statements, each with what the bake made of it or "needs bake"
#   ... -- WORDS                    after any of them: the statement's reason (else the line typed)
#
# Only for rooms of the world's frame: a space's heights are its own (mraise). Each statement is one step, undone as the
# others (the diff's "heights": the file's statements before and after, GeometryOps.write()). Everything here is a
# static function given the ops, keeping nothing between calls but the file.

## The kinds the editor writes and mheight off takes out.
const KINDS: Array[String] = ["above", "level", "at"]

## The file's whole text as parsed: {"schema", "_comment", "statements"}; held in GeometryOps.heights where the ops
## write no file (a plan's copy, a test), else read from GeometryOps.heights_path.
## The file is read again only when its time on disk changes (the panel asks on every refresh); what store() writes is
## kept as read.
static func document(ops: GeometryOps) -> Dictionary:
	if ops.heights_path.is_empty():
		return ops.heights
	var stamp: int = FileAccess.get_modified_time(ops.heights_path) if FileAccess.file_exists(ops.heights_path) else -1
	if stamp != ops.heights_stamp or ops.heights.is_empty():
		var parsed: Variant = JsonFile.read_if_exists(ops.heights_path)
		ops.heights = parsed if parsed is Dictionary else {"schema": 1, "statements": []}
		ops.heights_stamp = stamp
	return ops.heights

## The statements, as the file has them.
static func statements(ops: GeometryOps) -> Array:
	return (document(ops).get("statements", []) as Array).duplicate(true)

## Writes `list` as the file's statements (GeometryOps.write()): the rest of the file kept as it was, tabs as it is laid
## out, or held in memory where the ops write no file.
static func store(ops: GeometryOps, list: Array) -> void:
	var doc: Dictionary = document(ops).duplicate(true)
	doc["statements"] = list.duplicate(true)
	ops.heights = doc
	if ops.heights_path.is_empty():
		return
	JsonFile.write(ops.heights_path, doc, JsonFile.Style.TAB_KEPT)
	ops.heights_stamp = FileAccess.get_modified_time(ops.heights_path)

## The ids of the statements the last bake saw (heights.json `statements`; a set_in's rows are "<id>/...").
static func baked_ids(ops: GeometryOps) -> Dictionary[String, bool]:
	var seen: Dictionary[String, bool] = {}
	var story: HeightStory = ops.layout.story if ops.layout != null else null
	if story == null:
		return seen
	for row: Variant in story.data.get("statements", []):
		if row is Dictionary:
			seen[str((row as Dictionary).get("id", "")).get_slice("/", 0)] = true
	return seen

## The statements no bake has seen yet: the editor's since the last bake, "needs bake".
static func needs_bake(ops: GeometryOps) -> Array[Dictionary]:
	var seen: Dictionary[String, bool] = baked_ids(ops)
	var found: Array[Dictionary] = []
	for statement: Variant in statements(ops):
		if statement is Dictionary and not seen.has(str((statement as Dictionary).get("id", ""))):
			found.append(statement)
	return found

## The next free id, HS.n one over the highest.
static func next_id(list: Array) -> int:
	var top: int = 0
	for statement: Variant in list:
		if statement is Dictionary:
			var id: String = str((statement as Dictionary).get("id", ""))
			if id.begins_with("HS.") and id.trim_prefix("HS.").is_valid_int():
				top = maxi(top, int(id.trim_prefix("HS.")))
	return top + 1

## A statement as the file lays one out: id, kind, rooms, the kind's numbers, reason, author, made, the line typed.
static func made(id: int, kind: String, rooms: Array[String], numbers: Dictionary, reason: String, line: String) -> Dictionary:
	var statement: Dictionary = {"id": "HS.%d" % id, "kind": kind, "rooms": rooms}
	statement.merge(numbers)
	statement.merge({"reason": reason, "author": "the user", "made": Time.get_date_string_from_system(), "evidence": line})
	return statement

## The rooms of `group` not in the world's frame, refused: the bake owns only the world's heights.
static func outside_world(ops: GeometryOps, group: Array[String]) -> Array[String]:
	var outside: Array[String] = []
	for room: String in group:
		if ops.layout.space_of(room) != MapLayout.WORLD:
			outside.append(room)
	return outside

## mstorey N: each room's storey (msetz's write: the `position` on that storey, drawn there now) and a storey statement
## per room for the bake, an earlier storey statement of the room replaced.
static func storey(ops: GeometryOps, group: Array[String], value: int, reason: String, line: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if group.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	var outside: Array[String] = outside_world(ops, group)
	if not outside.is_empty():
		return GeometryOps.refused(&"not_in_frame", "mstorey is for rooms of the world, whose storeys the bake sorts; in a space msetz moves a room's storey.", Array(outside), sel)
	var moved: GeometryOps.OpResult = OpsRooms.set_axis(ops, group, 2, float(value), sel)
	if not moved.ok:
		return moved
	var before: Array = statements(ops)
	var after: Array = []
	for statement: Variant in before:
		if statement is Dictionary and str((statement as Dictionary).get("kind", "")) == "storey" and str(((statement as Dictionary).get("rooms", [""]) as Array)[0]) in group:
			continue
		after.append(statement)
	var id: int = next_id(before)
	for room: String in group:
		var rooms: Array[String] = [room]
		after.append(made(id, "storey", rooms, {"storey": value}, reason, line))
		id += 1
	var label: String = "Put %s on storey %d (needs bake)" % [ops.label_of(group), value]
	var result: GeometryOps.OpResult = moved if not GeometryOps.diff_empty(moved.diff) else GeometryOps.said("Done: %s." % label, sel)
	result.message = "Done: %s." % label
	EditStep.with_heights(result.diff, before, after)
	return result

## mheight above B [by U] | level B | at U: one statement per room of `group`, an earlier one of the same kind of that
## room (and B) replaced; the room's storey kept.
static func state(ops: GeometryOps, group: Array[String], kind: String, other: String, amount: Variant, reason: String, line: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if group.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	var checked: Array[String] = group.duplicate()
	if not other.is_empty():
		checked.append(other)
		if other in group:
			return GeometryOps.refused(&"invalid_value", "a room is not %s itself." % ("above" if kind == "above" else "level with"), [other], sel)
	var outside: Array[String] = outside_world(ops, checked)
	if not outside.is_empty():
		return GeometryOps.refused(&"not_in_frame", "mheight is for rooms of the world, whose heights the bake owns; in a space mraise raises a room.", Array(outside), sel)
	var before: Array = statements(ops)
	var after: Array = []
	for statement: Variant in before:
		var rooms: Array = (statement as Dictionary).get("rooms", []) if statement is Dictionary else []
		if str((statement as Dictionary).get("kind", "")) == kind and not rooms.is_empty() and str(rooms[0]) in group \
				and (other.is_empty() or (rooms.size() > 1 and str(rooms[1]) == other)):
			continue
		after.append(statement)
	var id: int = next_id(before)
	for room: String in group:
		var rooms: Array[String] = [room]
		if not other.is_empty():
			rooms.append(other)
		var numbers: Dictionary = {}
		if kind == "above":
			if amount != null:
				numbers["by_at_least"] = amount
			numbers["storey"] = false
		elif kind == "at":
			numbers["height"] = amount
		after.append(made(id, kind, rooms, numbers, reason, line))
		id += 1
	var what: String = {"above": "%s higher than %s" % [ops.label_of(group), ops.label_of([other]) if not other.is_empty() else ""],
		"level": "%s level with %s" % [ops.label_of(group), ops.label_of([other]) if not other.is_empty() else ""],
		"at": "%s's floor at %s" % [ops.label_of(group), str(amount)]}[kind]
	var result: GeometryOps.OpResult = GeometryOps.said("Done: State %s (needs bake)." % what, sel)
	result.diff = {"rooms": {}, "spaces": {}, "heights": {"before": before, "after": after}}
	return result

## mheight off: the above, level and at statements each room of `group` is the first of, taken out.
static func clear(ops: GeometryOps, group: Array[String], sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var before: Array = statements(ops)
	var after: Array = []
	for statement: Variant in before:
		var rooms: Array = (statement as Dictionary).get("rooms", []) if statement is Dictionary else []
		if str((statement as Dictionary).get("kind", "")) in KINDS and not rooms.is_empty() and str(rooms[0]) in group:
			continue
		after.append(statement)
	if after.size() == before.size():
		return GeometryOps.said("Nothing to change: %s states no height of its own." % ops.label_of(group), sel)
	var result: GeometryOps.OpResult = GeometryOps.said("Done: Take %s's height statements out (needs bake)." % ops.label_of(group), sel)
	result.diff = {"rooms": {}, "spaces": {}, "heights": {"before": before, "after": after}}
	return result

## mheight alone: each statement naming the rooms, with what the bake made of it, or "needs bake".
static func report(ops: GeometryOps, group: Array[String]) -> String:
	var seen: Dictionary[String, bool] = baked_ids(ops)
	var held: Dictionary[String, String] = {}
	var story: HeightStory = ops.layout.story if ops.layout != null else null
	if story != null:
		for row: Variant in story.data.get("statements", []):
			if row is Dictionary:
				held[str((row as Dictionary).get("id", ""))] = "held" if bool((row as Dictionary).get("held", false)) else "not held: %s" % str((row as Dictionary).get("why", ""))
	var lines: PackedStringArray = []
	for statement: Variant in statements(ops):
		if not statement is Dictionary:
			continue
		var rooms: Array = (statement as Dictionary).get("rooms", [])
		var named: bool = false
		for room: String in group:
			named = named or room in rooms
		if not named:
			continue
		var id: String = str(statement.get("id", ""))
		lines.append("%s %s %s: %s (%s)" % [id, statement.get("kind", ""), " ".join(PackedStringArray(rooms)), statement.get("reason", ""),
			held.get(id, "baked") if seen.has(id) else "needs bake"])
	var waiting: int = needs_bake(ops).size()
	if lines.is_empty():
		return "%s states no height: mheight above B [by U], level B or at U states one, mstorey N its storey.%s" % [ops.label_of(group),
			" %d statements of the map need a bake." % waiting if waiting > 0 else ""]
	return "%s:\n%s%s" % [ops.label_of(group), "\n".join(lines), "\n%d statements of the map need a bake." % waiting if waiting > 0 else ""]
