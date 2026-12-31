class_name DrawnPlace
extends RefCounted

const DRAWN_AS: Dictionary = {"miniature": "Miniature", "portal": "Instance", "hidden": "Hidden", "group": "Group", "legendhome": "Legend home"}

# Where a room is drawn, for the room panel's place line and the dossier (FIX.72): the space that holds it and the
# group it is in. Moved out of the retired geometry editor (FEAT.364).

## [kind, MMapper's cell, Indemma's cell, the spaces round it (innermost first), space_words()] for a room.
static func place_of(layout_now: MapLayout, room: String) -> Array:
	# The space that holds it, a miniature's rooms being rectangles of the frame round it (MapLayout.realise()).
	var frame: StringName = layout_now.space_of(room)
	var kind: String = "World"
	var names: PackedStringArray = []
	if frame != MapLayout.WORLD:
		kind = str(DRAWN_AS.get(str(layout_now.space(frame).get("display", "")), "Space"))
		var up: StringName = frame
		while up != MapLayout.WORLD and names.size() < 8:
			var record: Dictionary = layout_now.space(up)
			if record.is_empty():
				break
			names.append(str(record.get("name", up)))
			up = record.get("parent", MapLayout.WORLD)
	# The group it is in (R4), which draws it nowhere else: named first, the frame's kind kept.
	var group: StringName = layout_now.group_of(room)
	if group != MapLayout.WORLD:
		names.insert(0, "%s (group)" % str(layout_now.space(group).get("name", group)))
	return [kind, layout_now.mmapper_cell(room), RectIndex.authored_cell(layout_now, room), ", ".join(names),
		space_words(layout_now, frame, room)]

static func about(layout_now: MapLayout, room: String, visited: Dictionary[String, bool], discovering: bool) -> PackedStringArray:
	var frame: StringName = layout_now.space_of(room)
	if frame == MapLayout.WORLD:
		return PackedStringArray()
	var record: Dictionary = layout_now.space(frame)
	var named: String = str(record.get("name", ""))
	var rooms: int = 0
	var been: int = 0
	var storeys: Dictionary[int, bool] = {}
	for member: Variant in TypedRead.arr(record, "members"):
		var id: String = str(member)
		rooms += 1
		if visited.has(id):
			been += 1
		if not discovering or visited.has(id):
			storeys[layout_now.storey_of(id)] = true
	var high: String = "%d storeys" % storeys.size() if storeys.size() > 1 else ""
	var told := PackedStringArray(["" if named == str(frame) else named])
	if discovering:
		if been > 0:
			told.append("You have been in %d of its rooms%s" % [been, ", on " + high if not high.is_empty() else ""])
		return told
	told.append("%d %s%s" % [rooms, "room" if rooms == 1 else "rooms", " on " + high if not high.is_empty() else ""])
	if been > 0:
		told.append("You have been in %d of them" % been)
	return told

## The space a room is drawn in, for the developer's place column (FIX.72; the user, 2026-10-04: "may be add instance
## name in the room info for developer"): its id, what it is drawn as, who made it (a hand entry, or the rules) and
## the room's storey, its storey in the space where that differs: "house:mume:14405000 · miniature · hand · storey 0,
## +1 in it". "" for a room of the world.
static func space_words(layout_now: MapLayout, frame: StringName, room: String) -> String:
	if frame == MapLayout.WORLD:
		return ""
	var record: Dictionary = layout_now.space(frame)
	var parts: PackedStringArray = [str(frame), str(record.get("display", "space"))]
	# `hand` is the hand entry that made the space (an overlay record), absent or empty where the rules did.
	var hand: Variant = record.get("hand")
	var by_hand: bool = hand != null and not (hand is bool and not hand) and not (hand is Dictionary and (hand as Dictionary).is_empty()) \
		and not (hand is String and (hand as String).is_empty())
	parts.append("hand" if by_hand else "rule")
	var storey: String = "storey %d" % layout_now.storey_of(room)
	var inner: int = layout_now.storey_in_space(room)
	if inner != 0:
		storey += ", %+d in it" % inner
	parts.append(storey)
	return " · ".join(parts)
