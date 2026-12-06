class_name OpsMacros
extends RefCounted

# The macros msquash and mpack: the selected rooms' rectangles worked out from where they stand and written through
# place_rects(), moved out of GeometryOps (docs/current/architecture.md, "Split files"; docs/current/editor-and-map-
# edits.md, "The commands"). GeometryOps holds the state; everything here is a static function given the ops, keeping
# nothing between calls. Callers call them here directly: GeometryOps' forwarders went in FEAT.83 step 6 (R8).

## The evidence a macro writes on its lines: the command as it would be typed in a script, rooms by their keys.
static func macro_evidence(ops: GeometryOps, verb: String, group: Array[String], side_word: String = "") -> String:
	var words: PackedStringArray = [verb]
	for room: String in group:
		words.append(SpaceNesting.key_of(ops.layout, room))
	if not side_word.is_empty():
		words.append(side_word)
	return " ".join(words)

## Refused where the rooms are not of one frame, their lines written in two (MapLayout.space_of(): a group's rooms
## are the frame's round it); null where they are.
static func one_frame(ops: GeometryOps, group: Array[String], sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var frame: StringName = ops.layout.space_of(group[0])
	for room: String in group:
		if ops.layout.space_of(room) != frame:
			return GeometryOps.refused(&"not_in_frame", "%s and %s are drawn in different frames; a macro lays out rooms of one frame." % [ops.label_of([group[0]]), ops.label_of([room])],
				[group[0], room], sel)
		if ops.layout.in_open_space(room):
			return GeometryOps.refused(&"not_in_frame", "%s is in an open space, which the rule for a perch and its foot lays out." % ops.label_of([room]), [room], sel)
	return null

## The side of `a` whose way across leads to `b`, or else the side `b`'s way across into `a` leaves by, opposite; -1
## where no way across joins them.
static func side_between(ops: GeometryOps, a: String, b: String) -> int:
	for direction: String in MapLayout.HORIZONTAL:
		if b in ExitRule.of_room(ops.catalogue.rooms, a, direction):
			return MapLayout.HORIZONTAL.find(direction)
	for direction: String in MapLayout.HORIZONTAL:
		if a in ExitRule.of_room(ops.catalogue.rooms, b, direction):
			return (MapLayout.HORIZONTAL.find(direction) + 2) % 4
	return -1

## `rect` cut in two across the axis of `side`: [the half away from it, the half toward it].
static func halves(rect: Rect2, side: int) -> Array[Rect2]:
	var normal: Vector3i = Grid.OFFSETS[side]
	var low: Rect2
	var high: Rect2
	if normal.x != 0:
		low = Rect2(rect.position, Vector2(rect.size.x * 0.5, rect.size.y))
		high = Rect2(rect.position + Vector2(rect.size.x * 0.5, 0.0), Vector2(rect.size.x * 0.5, rect.size.y))
	else:
		low = Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.5))
		high = Rect2(rect.position + Vector2(0.0, rect.size.y * 0.5), Vector2(rect.size.x, rect.size.y * 0.5))
	var cut: Array[Rect2] = [low, high]
	if normal.x + normal.y < 0:
		cut = [high, low]
	return cut

## msquash A B: A and B side by side in A's rectangle, each half of it, B on the side of A their way across leaves
## by. msquash A B C side: A keeps the half away from `side`, and B and C share the half toward it, B at its west or
## south end. One step; A's storey for all; refused writing nothing where no way across says the side, where the
## rooms are not of one frame, or where a room not among them stands in A's rectangle (place_rects()).
static func squash_macro(ops: GeometryOps, group: Array[String], side_word: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var wanted_count: int = 2 if side_word.is_empty() else 3
	if group.size() != wanted_count:
		return GeometryOps.refused(&"nothing_selected", "msquash takes two rooms, A and B, or three and a side, A B C north: %d given." % group.size(), group, sel)
	var not_one: GeometryOps.OpResult = one_frame(ops, group, sel)
	if not_one != null:
		return not_one
	var host: String = group[0]
	var rect: Rect2 = ops.rect_now(host)
	var storey: int = ops.cell_now(host).z
	var wanted: Dictionary = {}
	var side: int = MapLayout.HORIZONTAL.find(side_word)
	if side_word.is_empty():
		side = side_between(ops, host, group[1])
		if side < 0:
			return GeometryOps.refused(&"not_in_frame", "no way across joins %s and %s to say which side of it %s stands on; msquash A B C north names the side." % [
				ops.label_of([host]), ops.label_of([group[1]]), ops.label_of([group[1]])], [host, group[1]], sel)
		var cut: Array[Rect2] = halves(rect, side)
		wanted[host] = [cut[0], storey]
		wanted[group[1]] = [cut[1], storey]
	else:
		var cut: Array[Rect2] = halves(rect, side)
		wanted[host] = [cut[0], storey]
		# The half toward the side, cut again across the other axis: B west or south, C east or north.
		var across: Array[Rect2] = halves(cut[1], (side + 1) % 4)
		var low_first: bool = Grid.OFFSETS[(side + 1) % 4].x + Grid.OFFSETS[(side + 1) % 4].y > 0
		wanted[group[1]] = [across[0] if low_first else across[1], storey]
		wanted[group[2]] = [across[1] if low_first else across[0], storey]
	var evidence: String = macro_evidence(ops, "msquash", group, side_word)
	return OpsRooms.place_rects(ops, wanted, "Squash %s into the rectangle of %s" % [ops.label_of(group.slice(1)), ops.label_of([host])], sel, evidence)

## mpack A B C ...: the rooms in a row in A's rectangle, in the order given, from its west edge, each 1/n of its width
## and all its depth, on A's storey. One step; refused writing nothing where one would be narrower than a quarter
## of a cell, where the rooms are not of one frame, or where a room not among them stands in A's rectangle.
static func pack_macro(ops: GeometryOps, group: Array[String], sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if group.size() < 2:
		return GeometryOps.refused(&"nothing_selected", "mpack takes two rooms or more, the first the one whose rectangle they share: %d given." % group.size(), group, sel)
	var not_one: GeometryOps.OpResult = one_frame(ops, group, sel)
	if not_one != null:
		return not_one
	var rect: Rect2 = ops.rect_now(group[0])
	var storey: int = ops.cell_now(group[0]).z
	var width: float = rect.size.x / group.size()
	var wanted: Dictionary = {}
	for index: int in range(group.size()):
		wanted[group[index]] = [Rect2(rect.position + Vector2(width * index, 0.0), Vector2(width, rect.size.y)), storey]
	return OpsRooms.place_rects(ops, wanted, "Pack %s in a row in the rectangle of %s" % [ops.label_of(group), ops.label_of([group[0]])], sel, macro_evidence(ops, "mpack", group))
