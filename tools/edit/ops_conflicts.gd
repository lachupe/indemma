class_name OpsConflicts
extends RefCounted

const SAID_MOST: int = 120


static func laid_out(ops: GeometryOps) -> GeometryOps:
	return GeometryOps.new(ops.catalogue, ops.overlay, ops.fresh_layout(), ops.land)

static func held(ops: GeometryOps) -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for clash: Dictionary in OpsClashes.find(ops):
		var pair: Array[String] = []
		pair.assign(clash["rooms"] as Array)
		pair.sort()
		found["clash %s %s" % [pair[0], pair[1]]] = "%s stand in one place; %s; %s" % [OpsClashes.clash_line(ops, clash), placed_by(ops, pair[0]), placed_by(ops, pair[1])]
	var known: Dictionary[String, String] = OpsWhere.known_lost_rooms(ops)
	for item: Dictionary in OpsWhere.lost(ops):
		var room: String = str(item["room"])
		if not known.has(room):
			found["lost %s" % room] = "%s lost its hand place: %s; %s" % [ops.label_of([room]), item["reason"], placed_by(ops, room)]
	return found

static func placed_by(ops: GeometryOps, room: String) -> String:
	var entry: Dictionary = ops.overlay.room_entry(room)
	for field: String in ["local", "position", "size"]:
		var line: Variant = entry.get(field)
		if line is Dictionary and not str((line as Dictionary).get("evidence", "")).is_empty():
			return "%s was placed by %s" % [room, str((line as Dictionary)["evidence"]).right(SAID_MOST)]
	return "%s stands where the map has it" % room if entry.is_empty() else "%s was placed by a line with no evidence" % room

static func made(before: GeometryOps, after: GeometryOps) -> Array[String]:
	var found: Array[String] = []
	var now: Dictionary[String, String] = held(after)
	if now.is_empty():
		return found
	var already: Dictionary[String, String] = held(laid_out(before))
	for conflict: String in now:
		if not already.has(conflict):
			found.append(now[conflict])
	return found
