class_name OpsRooms
extends RefCounted

const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")

# The room verbs: moving rooms by a step or to a value (the stacked rooms carried along), sizing, scaling, raising and
# resetting them, and place_rects(), which writes a set of rectangles the macros, the groups and mrelax work out, moved
# out of GeometryOps (docs/current/architecture.md, "Split files"; docs/current/editor-and-map-edits.md, "The
# commands"). GeometryOps holds the state; everything here is a static function given the ops, keeping nothing between
# calls. Callers call them here directly: GeometryOps' forwarders went in FEAT.83 step 6 (R8).

## The rooms stacked over and under a room in its frame and joined to it by ways up and down: what goes with
## it when it moves, with carry on. Where they stand now, or, `drawn`, where the layout draws them, which is
## what a drag moves.
static func with_carried(ops: GeometryOps, group: Array[String], drawn: bool = false) -> Array[String]:
	var result: Array[String] = group.duplicate()
	if not ops.carry:
		return result
	var head: int = 0
	while head < result.size():
		var room: String = result[head]
		head += 1
		var cell: Vector3i = RectIndex.authored_cell(ops.layout, room) if drawn else ops.cell_now(room)
		for direction: String in ["up", "down"]:
			for other: String in ExitRule.of_room(ops.catalogue.rooms, room, direction):
				var there: Vector3i = RectIndex.authored_cell(ops.layout, other) if drawn else ops.cell_now(other)
				if not other in result and ops.layout.space_of(other) == ops.layout.space_of(room) and there.x == cell.x and there.y == cell.y:
					result.append(other)
	return result

## Moves rooms by a number of cells in their frames, as one step, the rooms stacked over and under them with
## them where `carry` says: from where they stand once the steps not laid out yet are (cell_now()), or,
## `drawn`, from where the layout draws them, for a drag. Refused where a room of the frame not moving with
## them, a space's footprint or the model at a side way into a space stands in a cell they would take
## (blocker()).
static func move_by(ops: GeometryOps, group: Array[String], delta: Vector3i, label: String, sel: EditSelection, drawn: bool = false) -> GeometryOps.OpResult:
	return move_centres(ops, group, Vector3(delta), label, sel, drawn)

## move_by() by a float delta in cells: the centres of the rooms' rectangles move by it (schema 3), the storey
## by its whole part.
static func move_centres(ops: GeometryOps, group: Array[String], delta: Vector3, label: String, sel: EditSelection, drawn: bool = false) -> GeometryOps.OpResult:
	if group.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	if delta.is_zero_approx():
		return GeometryOps.said("Nothing to change: %s." % label.to_lower(), sel)
	var moving: Array[String] = with_carried(ops, group, drawn)
	var wanted: Dictionary[String, Vector3] = {}
	for room: String in moving:
		var from: Vector3 = Vector3(RectIndex.authored_centre(ops.layout, room).x, RectIndex.authored_centre(ops.layout, room).y, RectIndex.authored_storey(ops.layout, room)) if drawn else ops.centre_now(room)
		wanted[room] = from + delta
	return apply_centres(ops, wanted, label, sel)

## Sets one coordinate of the first room of a group -- x and y its rectangle's centre, floats; z its storey --
## and the rest move with it.
static func set_axis(ops: GeometryOps, group: Array[String], axis: int, value: float, sel: EditSelection) -> GeometryOps.OpResult:
	if group.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	var first: Vector3 = ops.centre_now(group[0])
	var delta := Vector3.ZERO
	delta[axis] = value - first[axis]
	return move_centres(ops, group, delta, "Set %s of %s to %s" % [["x", "y", "z"][axis], ops.label_of(group), GeometryOps.cell_array(Vector3(value, 0, 0))[0]], sel)

## The cells a room of whole `size` takes standing at `cell`: that one, and east and north of it as far as the
## size reaches, as schema 2 grew a room (the editor's outlines; the steps ask rectangles, rect_now()).
static func cells_from(cell: Vector3i, size: Vector2i) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	for dy: int in range(size.y):
		for dx: int in range(size.x):
			cells.append(cell + Vector3i(dx, dy, 0))
	return cells

## Draws rooms `size` cells of their frame across, east and north, as one step: the room's `size`
## (docs/current/map-layout.md, "The overlay"), floats from MapLayout.ROOM_SIZE_MIN to ROOM_SIZE_MAX. The rectangle's
## south-west corner stays where it is, so a room of one cell grows east and north from it as before, and its
## centre -- the position's `at` in schema 3 -- is written with the size. `keep` says which corner stays instead,
## as the editor's corner handles do: 0 or 1 on each axis, (1, 1) the north-east corner, so that the size and the
## centre are one line and one step (msize then mset typed would be two). One by one takes the size off. Where
## the room's position was made in another frame (kept for when it goes back there, add_rooms_to_space()), that
## line is left alone and the size grows from the room's cell (`"grow": "ne"`, MapLayout.hand_shift()).
## Refused where a room not being sized on the same storey band, a space's footprint or a side way's model
## stands where they would take (a room not where the sizing is rough, GeometryOps.rough: a Clash), or for a size out
## of bounds.
static func size_rooms(ops: GeometryOps, group: Array[String], size: Vector2, sel: EditSelection, keep: Vector2 = Vector2.ZERO) -> GeometryOps.OpResult:
	if group.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	if not RectIndex.valid_dims(size):
		return GeometryOps.refused(&"invalid_value", "a room is %s to %d cells either way." % [MapLayout.ROOM_SIZE_MIN, MapLayout.ROOM_SIZE_MAX], [], sel)
	var sizing: Dictionary = {}
	for room: String in group:
		sizing[room] = true
	var rects: Dictionary[String, Rect2] = {}
	var centres: Dictionary[String, Vector3] = {}
	for room: String in group:
		var frame: StringName = ops.layout.space_of(room)
		if ops.layout.in_open_space(room):
			return GeometryOps.refused(&"not_in_frame", "%s is in an open space, which the rule for a perch and its foot lays out." % ops.label_of([room]), [room], sel)
		var now: Rect2 = ops.rect_now(room)
		var rect := Rect2(now.position + (now.size - size) * keep, size)
		var storey: int = ops.cell_now(room).z
		for other: String in rects:
			if not ops.rough and ops.layout.space_of(other) == frame and roundi(centres[other].z) == storey and RectIndex.rects_overlap(rects[other], rect):
				return GeometryOps.refused(&"cell_taken", "%s and %s would both take %s." % [ops.label_of([other]), ops.label_of([room]), str(rect)], [other, room], sel)
		rects[room] = rect
		centres[room] = Vector3(rect.get_center().x, rect.get_center().y, storey)
		var what: Dictionary = OpsOccupancy.rect_blocker(ops, frame, rect, storey, sizing, ops.layout.ground.raise_of(room), ops.rough)
		if not what.is_empty():
			return GeometryOps.refused(what["code"], "%s; nothing sized." % what["why"], what["ids"], sel)
	var entries: Dictionary = {}
	for room: String in group:
		var before: Dictionary = ops.overlay.room_entry(room)
		var after: Dictionary = before.duplicate(true)
		var frame_word: String = "" if ops.layout.space_of(room) == MapLayout.WORLD else str(ops.layout.space_of(room))
		var line: Dictionary = {"cells": [OverlayIO.whole_or_float(size.x), OverlayIO.whole_or_float(size.y)]}
		# Its place made in a space it is not in (a `local` of another space; SpaceSchema.place_frame()): kept for when it
		# goes back there. A world `position` of a room in a space is its place for when it leaves (DESIGN 2.1).
		var elsewhere: bool = not SpaceSchema.place_frame(before) in ["", frame_word]
		if elsewhere:
			if keep != Vector2.ZERO:
				return GeometryOps.refused(&"not_in_frame", "%s has its position in another frame, so only its south-west corner can stay (msize W H)." % ops.label_of([room]), [room], sel)
			if size != Vector2.ONE:
				line["grow"] = "ne"
		else:
			write_centre(ops, room, after, centres[room])
		SpaceSchema.put_size(after, frame_word, {} if size == Vector2.ONE else line)
		entries[room] = [before, ops.tidy(room, after)]
	var shown: Array = [OverlayIO.whole_or_float(size.x), OverlayIO.whole_or_float(size.y)]
	return ops.written(("Draw %s over one cell" if size == Vector2.ONE else "Draw %s over %s by %s cells" % ["%s", shown[0], shown[1]]) % ops.label_of(group), entries, {}, sel)

## Sets how large the rooms' contents are drawn -- walls' height, props, the door -- as one step: the room's own
## `scale` (docs/current/map-layout.md, "Rooms as rectangles"), over 0 and up to 1; null takes it off, and the layout draws them at
## the square root of its width times its depth, up to 1 (MapLayout.scale_of()). A space's scale is sscale's.
static func scale_rooms(ops: GeometryOps, group: Array[String], value: Variant, sel: EditSelection) -> GeometryOps.OpResult:
	if group.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	var entries: Dictionary = {}
	for room: String in group:
		var before: Dictionary = ops.overlay.room_entry(room)
		var after: Dictionary = before.duplicate(true)
		if value == null:
			after.erase("scale")
		else:
			after["scale"] = OverlayIO.whole_or_float(float(value))
		entries[room] = [before, ops.tidy(room, after)]
	var label: String = ("Draw %s's contents at their own size" % ops.label_of(group)) if value == null \
		else "Draw %s's contents at %s" % [ops.label_of(group), str(OverlayIO.whole_or_float(float(value)))]
	return ops.written(label, entries, {}, sel)

## Writes where each room stands, as one step. `wanted` is each room's cell in its own frame; a room between
## cells keeps where it stands in its cell (apply_centres()).
static func apply_moves(ops: GeometryOps, wanted: Dictionary[String, Vector3i], label: String, sel: EditSelection) -> GeometryOps.OpResult:
	var centres: Dictionary[String, Vector3] = {}
	for room: String in wanted:
		var now: Vector3 = ops.centre_now(room)
		var cell: Vector3i = ops.cell_now(room)
		centres[room] = Vector3(wanted[room]) + Vector3(now.x - cell.x, now.y - cell.y, 0.0)
	return apply_centres(ops, centres, label, sel)

## Writes where each room stands, as one step: `wanted` is the centre of each room's rectangle in its own
## frame, in cells, and its storey (schema 3). Refused where a room not moving with them on the same storey
## band, a space's footprint or the model at a side way into a space stands where it would go (rect_blocker()); a
## rough move (GeometryOps.rough) may stand it on a room all the same, a Clash.
static func apply_centres(ops: GeometryOps, wanted: Dictionary[String, Vector3], label: String, sel: EditSelection) -> GeometryOps.OpResult:
	for room: String in wanted:
		var frame: StringName = ops.layout.space_of(room)
		var size: Vector2 = ops.dims_now(room)
		var at: Vector3 = wanted[room]
		var rect := Rect2(Vector2(at.x, at.y) - size * 0.5, size)
		var what: Dictionary = OpsOccupancy.rect_blocker(ops, frame, rect, roundi(at.z), wanted, ops.layout.ground.raise_of(room), ops.rough)
		if not what.is_empty():
			return GeometryOps.refused(what["code"], "%s; nothing moved." % what["why"], what["ids"], sel)
	var entries: Dictionary = {}
	for room: String in wanted:
		var before: Dictionary = ops.overlay.room_entry(room)
		var after: Dictionary = before.duplicate(true)
		write_centre(ops, room, after, wanted[room])
		entries[room] = [before, ops.tidy(room, after)]
	return ops.written(label, entries, {}, sel)

## Sets a room's position in `entry` to stand the centre of its rectangle at `at` in its frame: the line
## goes where that is its frame's own cell, unless a rule would move it away again, which a hand's keep stops.
## A size written as schema 2 grew it (`"grow": "ne"`) becomes a centred one, the centre the position's.
static func write_centre(ops: GeometryOps, room: String, entry: Dictionary, at: Vector3) -> void:
	var base: Vector3i = RoomPositions.base_cell(ops.layout, room)
	var frame: StringName = ops.layout.space_of(room)
	if entry.get("size") is Dictionary and (entry["size"] as Dictionary).has("grow"):
		var size: Dictionary = (entry["size"] as Dictionary).duplicate(true)
		size.erase("grow")
		entry["size"] = size
	# Its place in the frame it is in (SpaceSchema.put_place()): its `local` in a space, its `position` in the world; the
	# other stays the room's place there.
	var frame_word: String = "" if frame == MapLayout.WORLD else str(frame)
	if at.is_equal_approx(Vector3(base)):
		if frame_word.is_empty() and str(ops.layout.moved(room).get("by", "")) == "rule":
			SpaceSchema.put_place(entry, "", {"keep": true})
		else:
			SpaceSchema.put_place(entry, frame_word, {})
		return
	SpaceSchema.put_place(entry, frame_word, {"at": GeometryOps.cell_array(at), "was": [base.x, base.y, base.z]})

## Takes the hand's positions off rooms: back where the map and the rules put them, or, with `keep`, where
## MMapper has them with no rule moving them.
static func reset_rooms(ops: GeometryOps, group: Array[String], keep: bool, sel: EditSelection) -> GeometryOps.OpResult:
	var entries: Dictionary = {}
	for room: String in group:
		var before: Dictionary = ops.overlay.room_entry(room)
		var after: Dictionary = before.duplicate(true)
		if keep:
			SpaceSchema.put_place(after, "", {"keep": true})
		else:
			SpaceSchema.put_place(after, "", {})
		# Its place in the space holding it goes too (OverlaySchema `local`).
		if ops.layout.space_of(room) != MapLayout.WORLD:
			SpaceSchema.put_place(after, str(ops.layout.space_of(room)), {})
		entries[room] = [before, ops.tidy(room, after)]
	# Handed back to the rules, a room stands wherever they put it, which only the layout can say: written,
	# the lines typed after it wait for its layout (note_entry()).
	return ops.written(("Keep %s where the map has it" if keep else "Put %s back") % ops.label_of(group), entries, {}, sel)

static func snapped_within(value: float, limit: float) -> float:
	var step: float = snappedf(value, 0.01)
	var held: float = clampf(step, -limit, limit)
	return held if is_equal_approx(step, held) else step

static func stand_at(ops: GeometryOps, room: String, entry: Dictionary, height: float) -> bool:
	var grade: float = ElevationRead.instance_grade(ops.layout, room, entry)
	var step: float = snapped_within(height - grade, MapElevation.HAND_REACH)
	var over: float = step - signf(step) * minf(absf(step), MapElevation.HAND_REACH)
	if not is_zero_approx(over):
		grade = snapped_within(grade + over, Grid.LEVEL_HEIGHT)
		if not ElevationRead.takes_grade(ops.layout, room) or not OverlaySchema.valid_value("instance_grade", grade):
			return false
		entry["instance_grade"] = grade
		step = snapped_within(step - over, MapElevation.HAND_REACH)
	entry["elevation"] = step
	return true

static func too_high(room: String, height: float, sel: EditSelection) -> GeometryOps.OpResult:
	return GeometryOps.refused(&"invalid_value", "%s would stand %s off its level, more than its elevation and the grade of its ground hold." % [
		room, str(OverlayIO.whole_or_float(snappedf(height, 0.01)))], [room], sel)

## Stands rooms a number of room units off their level by hand -- the overlay's `elevation`, which the raised
## rooms' solve takes over what the words would say -- or, with null, keeps them on it; "auto" takes the
## hand's word out, handing the height back to the solve (MapElevation).
static func raise_rooms(ops: GeometryOps, group: Array[String], value: Variant, label: String, sel: EditSelection) -> GeometryOps.OpResult:
	var entries: Dictionary = {}
	for room: String in group:
		var before: Dictionary = ops.overlay.room_entry(room)
		var after: Dictionary = before.duplicate(true)
		if value is String and value == "auto":
			after.erase("elevation")
		elif value == null:
			after["elevation"] = null
		elif not stand_at(ops, room, after, float(value)):
			return too_high(room, float(value), sel)
		entries[room] = [before, ops.tidy(room, after)]
	return ops.written(label, entries, {}, sel)

## Stands rooms on new rectangles of their frames, as one step: `wanted` is each room's [Rect2 in cells of the frame
## its lines are written in (MapLayout.space_of()), storey]. Each room's size is written with its centre in one line
## each and one diff -- the size first, since where it may stand is asked at its new size -- with `origin` ("macro"
## for the macros msquash and mpack, "relax" for mrelax) and `evidence` on both lines where `evidence` is given; `scales` sets the contents'
## `scale` of the rooms it names. Refused, writing nothing, where a size is out of bounds, where two of them would
## overlap, or where a room not among them on the same storey band, a space's footprint or a side way's model
## stands where one would go (rect_blocker()): never rough, so the macros, the groups and mrelax make no Clash.
static func place_rects(ops: GeometryOps, wanted: Dictionary, label: String, sel: EditSelection, evidence: String = "", scales: Dictionary = {}, origin: String = "macro") -> GeometryOps.OpResult:
	if wanted.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	var moving: Dictionary = {}
	for room: Variant in wanted:
		moving[room] = true
	var placed: Array[String] = []
	for key: Variant in wanted:
		var room: String = str(key)
		var rect: Rect2 = wanted[room][0]
		var storey: int = wanted[room][1]
		if not RectIndex.valid_dims(Vector2(snappedf(rect.size.x, 0.001), snappedf(rect.size.y, 0.001))):
			return GeometryOps.refused(&"invalid_value", "%s would be %.3f by %.3f cells, and a room is %s to %d cells either way; nothing written." % [ops.label_of([room]),
				rect.size.x, rect.size.y, MapLayout.ROOM_SIZE_MIN, MapLayout.ROOM_SIZE_MAX], [room], sel)
		var frame: StringName = ops.layout.space_of(room)
		for other: String in placed:
			if ops.layout.space_of(other) == frame and int(wanted[other][1]) == storey and RectIndex.rects_overlap(wanted[other][0], rect) \
					and RectIndex.same_band(ops.layout.ground.raise_of(other), ops.layout.ground.raise_of(room)):
				return GeometryOps.refused(&"cell_taken", "%s and %s would both take %s; nothing written." % [ops.label_of([other]), ops.label_of([room]), str(rect)], [other, room], sel)
		placed.append(room)
		var what: Dictionary = OpsOccupancy.rect_blocker(ops, frame, rect, storey, moving, ops.layout.ground.raise_of(room))
		if not what.is_empty():
			return GeometryOps.refused(what["code"], "%s; nothing written." % what["why"], what["ids"], sel)
	var entries: Dictionary = {}
	for key: Variant in wanted:
		var room: String = str(key)
		var rect: Rect2 = wanted[room][0]
		var before: Dictionary = ops.overlay.room_entry(room)
		var after: Dictionary = before.duplicate(true)
		var frame: StringName = ops.layout.space_of(room)
		var size: Vector2 = Vector2(snappedf(rect.size.x, 0.001), snappedf(rect.size.y, 0.001))
		if size.is_equal_approx(Vector2.ONE):
			SpaceSchema.put_size(after, "", {})
		else:
			var line: Dictionary = {"cells": [OverlayIO.whole_or_float(size.x), OverlayIO.whole_or_float(size.y)]}
			if not evidence.is_empty():
				line["origin"] = origin
				line["evidence"] = evidence
			SpaceSchema.put_size(after, "" if frame == MapLayout.WORLD else str(frame), line)
		var centre: Vector2 = rect.get_center()
		write_centre(ops, room, after, Vector3(snappedf(centre.x, 0.001), snappedf(centre.y, 0.001), int(wanted[room][1])))
		var frame_word: String = "" if frame == MapLayout.WORLD else str(frame)
		var stood: Dictionary = SpaceSchema.place_in(after, frame_word)
		if not evidence.is_empty() and not stood.is_empty():
			stood["origin"] = origin
			stood["evidence"] = evidence
			SpaceSchema.put_place(after, frame_word, stood)
		if scales.has(room):
			after["scale"] = OverlayIO.whole_or_float(snappedf(float(scales[room]), 0.001))
		entries[room] = [before, ops.tidy(room, after)]
	return ops.written(label, entries, {}, sel)
