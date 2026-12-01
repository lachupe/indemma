class_name OpsLift
extends RefCounted

# mlift and mput (FEAT.80, docs/tasks/archive/space-model/DESIGN.md 2.9): a selection taken up with its arrangement -- the rooms'
# places relative to each other, their sizes, the rooms over and under them where mcarry says -- and put down in another
# frame, the world, a space or a miniature, every position rewritten there: a `position` in the world, a `local` in a
# space, which the rooms join, leaving the spaces they were in. Every frame counts MMapper's cells (a space's storey 0 at
# its rooms' own cells, LayoutPlacement.lay_out()), so an arrangement carries over by a plain shift. `mput front` puts it
# down in front of a space's front Portal, in the frame that Portal stands in.
#
# GeometryOps holds what is lifted (`lifted`, as it holds `carry`); everything here is a static function given the ops,
# keeping nothing between calls.

## How many cells out from a front Portal mput front looks for a free place.
const FRONT_REACH: int = 8

## mlift: takes up the rooms, the rooms over and under them with them where mcarry says, as they stand once the steps not
## laid out yet are (centre_now(), dims_now()), all of one frame. Writes nothing: mput puts them down.
static func lift(ops: GeometryOps, group: Array[String], sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if group.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	var rooms: Array[String] = OpsRooms.with_carried(ops, group)
	var frame: StringName = ops.layout.space_of(rooms[0])
	var centres: Dictionary = {}
	var dims: Dictionary = {}
	for room: String in rooms:
		if ops.layout.space_of(room) != frame:
			return GeometryOps.refused(&"not_in_frame", "%s and %s stand in different frames; lift rooms of one frame." % [ops.label_of([rooms[0]]), ops.label_of([room])], [rooms[0], room], sel)
		if ops.layout.in_open_space(room):
			return GeometryOps.refused(&"not_in_frame", "%s is in an open space, which the rule for a perch and its foot lays out." % ops.label_of([room]), [room], sel)
		centres[room] = ops.centre_now(room)
		dims[room] = ops.dims_now(room)
	ops.lifted = {"frame": frame, "rooms": rooms, "centres": centres, "dims": dims}
	var carried: int = rooms.size() - group.size()
	return GeometryOps.done("lifted %s from %s%s; mput X Y [Z] [in SPACE|world] or mput front [SPACE] puts them down." % [ops.label_of(group),
		"the world" if frame == MapLayout.WORLD else ops.space_name(frame), ", with %d over and under them" % carried if carried > 0 else ""], sel)

## The rooms lifted that the map still has, in the order lifted (the first is the one mput X Y puts at X, Y).
static func lifted_rooms(ops: GeometryOps) -> Array[String]:
	var rooms: Array[String] = []
	for room: Variant in ops.lifted.get("rooms", []):
		if ops.catalogue.rooms.has(str(room)):
			rooms.append(str(room))
	return rooms

## mput X Y [Z] [in SPACE|world]: the rooms lifted put down in `frame`, the first with its centre at `at` (x, y and, where
## given, the storey z; null: every room at the numbers it had when lifted), the rest where they stood beside it.
static func put(ops: GeometryOps, frame: StringName, at: Variant, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var rooms: Array[String] = lifted_rooms(ops)
	if rooms.is_empty():
		return GeometryOps.refused(&"nothing_selected", "nothing is lifted: select the rooms and mlift them first.", [], sel)
	var delta := Vector3.ZERO
	if at is Vector3:
		var first: Vector3 = ops.lifted["centres"][rooms[0]]
		delta = (at as Vector3) - first
		delta.z = float(roundi(delta.z))
	var shown: Array = GeometryOps.cell_array((ops.lifted["centres"][rooms[0]] as Vector3) + delta)
	return put_by(ops, rooms, frame, delta, "Put %s into %s, %s at %s, %s, %s" % [ops.label_of(rooms), frame_name(ops, frame),
		ops.label_of([rooms[0]]), shown[0], shown[1], shown[2]], sel)

## mput front [SPACE]: the rooms lifted put down in front of the space's front Portal, in the frame it stands in (the
## space's parent): beside the Portal on the side its way comes from -- the room outside, or against the way's direction
## where the Portal stands on that room -- centred on it, the nearest place within FRONT_REACH cells where nothing stands,
## shifted by whole cells so they keep their places on the grid, the first on the storey of the room outside.
static func put_front(ops: GeometryOps, id: StringName, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var rooms: Array[String] = lifted_rooms(ops)
	if rooms.is_empty():
		return GeometryOps.refused(&"nothing_selected", "nothing is lifted: select the rooms and mlift them first.", [], sel)
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": mput front SPACE, or sselect it.", [], sel)
	var not_laid: GeometryOps.OpResult = ops.unlaid(id, sel)
	if not_laid != null:
		return not_laid
	if ops.layout.is_group(id):
		return GeometryOps.refused(&"invalid_value", "%s is a group, which has no Portal; mput X Y puts rooms beside its rooms." % ops.space_name(id), [id], sel)
	var way: Dictionary = ops.layout.front_way(id)
	var outside: String = str(way.get("room", ""))
	if outside.is_empty() or not ops.catalogue.rooms.has(outside):
		return GeometryOps.refused(&"invalid_value", "%s has no way in, so no front Portal to put rooms in front of." % ops.space_name(id), [id], sel)
	var parent: StringName = ops.layout.space(id).get("parent", MapLayout.WORLD)
	var footprint: Dictionary = OpsPortals.footprint_now(ops, id)
	var origin: Vector2 = OpsPortals.origin_now(ops, id)
	var middle: Vector2 = origin + (footprint["at"] as Vector2) / Grid.SIZE
	var half: Vector2 = (footprint["size"] as Vector2) / Grid.SIZE * 0.5
	var facing: float = fposmod(float(footprint["facing"]), 180.0)
	if facing > 45.0 and facing < 135.0:
		half = Vector2(half.y, half.x)
	var out: Vector2 = outward(origin - middle, str(way.get("dir", "")), float(footprint["facing"]))
	var bounds: Rect2 = lifted_bounds(ops, rooms)
	var storey: int = ops.authored_now(outside).z
	var lift_z: float = (ops.lifted["centres"][rooms[0]] as Vector3).z
	for step: int in range(FRONT_REACH + 1):
		# The middle of the rooms' box: its near side on the Portal's far side `step` cells out, centred across.
		var reach: float = (half.x if out.x != 0.0 else half.y) + float(step) + (bounds.size.x if out.x != 0.0 else bounds.size.y) * 0.5
		var goal: Vector2 = middle + out * reach
		var shift: Vector2 = goal - bounds.get_center()
		var delta := Vector3(roundf(shift.x), roundf(shift.y), float(storey) - roundf(lift_z))
		if blocker(ops, rooms, parent, delta).is_empty():
			return put_by(ops, rooms, parent, delta, "Put %s in front of %s, in %s" % [ops.label_of(rooms), ops.space_name(id), frame_name(ops, parent)], sel)
	return GeometryOps.refused(&"cell_taken", "no free place for %s within %d cells in front of %s's front Portal; mput X Y puts them down where you say." % [
		ops.label_of(rooms), FRONT_REACH, ops.space_name(id)], [str(id)], sel)

## The side of a front Portal its way comes from, as a step east or north: toward the room outside (`toward`, from the
## Portal's middle), else against the way's direction `dir`, else from the bearing it faces.
static func outward(toward: Vector2, dir: String, facing: float) -> Vector2:
	var side: Vector2 = toward
	if side.length() < 0.25 and dir in MapLayout.HORIZONTAL:
		var step: Vector3i = Grid.OFFSETS[MapLayout.HORIZONTAL.find(dir)]
		side = -Vector2(step.x, step.y)
	elif side.length() < 0.25:
		side = Vector2(sin(deg_to_rad(facing)), cos(deg_to_rad(facing)))
	if absf(side.x) >= absf(side.y):
		return Vector2(signf(side.x), 0.0)
	return Vector2(0.0, signf(side.y))

## The box round the rooms lifted, as they stood when lifted, in cells of the frame they were lifted from.
static func lifted_bounds(ops: GeometryOps, rooms: Array[String]) -> Rect2:
	var bounds := Rect2()
	for index: int in range(rooms.size()):
		var centre: Vector3 = ops.lifted["centres"][rooms[index]]
		var size: Vector2 = ops.lifted["dims"][rooms[index]]
		var rect := Rect2(Vector2(centre.x, centre.y) - size * 0.5, size)
		bounds = rect if index == 0 else bounds.merge(rect)
	return bounds

## What stands where the rooms lifted would go in `frame`, shifted by `delta` (rect_blocker()); {} where nothing does.
## `rough`: a room there is no hindrance, the drop making a Clash (FEAT.78); a footprint or a side way's model still is.
static func blocker(ops: GeometryOps, rooms: Array[String], frame: StringName, delta: Vector3, rough: bool = false) -> Dictionary:
	var moving: Dictionary = {}
	for room: String in rooms:
		moving[room] = true
	for room: String in rooms:
		var centre: Vector3 = (ops.lifted["centres"][room] as Vector3) + delta
		var size: Vector2 = ops.lifted["dims"][room]
		var what: Dictionary = OpsOccupancy.rect_blocker(ops, frame, Rect2(Vector2(centre.x, centre.y) - size * 0.5, size), roundi(centre.z), moving,
			ops.layout.ground.raise_of(room), rough)
		if not what.is_empty():
			return what
	return {}

static func frame_name(ops: GeometryOps, frame: StringName) -> String:
	return "the world" if frame == MapLayout.WORLD else ops.space_name(frame)

## The spaces naming `room` among their rooms that it leaves for `frame`: every one but `frame` and the spaces `frame`
## stands in (where the smallest holding it is `frame` all the same); groups are no frames and keep it.
static func leaving(ops: GeometryOps, room: String, frame: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in ops.layout.frames.spaces:
		if id == frame or ops.layout.is_group(id) or OpsMembership.nested_in(ops, frame, id):
			continue
		if room in (ops.layout.space(id).get("claimed", []) as Array):
			found.append(id)
	return found

## The rooms `rooms` put down in `frame`, each at the centre it was lifted at shifted by `delta`, as one step: they leave
## the spaces they were in (OpsMembership.without_rooms(), the last of one dissolving it) and join `frame`
## (with_rooms()), every other room of those spaces standing where it stood (pin_others()); each room's place is written
## in `frame` -- its `local` in a space, its `position` in the world, nothing where `frame`'s own layout stands it there
## anyway -- and a size made in the frame it leaves is made in `frame`. Put down in the frame they were lifted from, they
## move as mset moves rooms. Refused where something stands where one would go (blocker()); a rough drop
## (GeometryOps.rough) may stand them on rooms, each a Clash to resolve.
static func put_by(ops: GeometryOps, rooms: Array[String], frame: StringName, delta: Vector3, label: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if frame != MapLayout.WORLD:
		var not_laid: GeometryOps.OpResult = ops.unlaid(frame, sel)
		if not_laid != null:
			return not_laid
		if ops.layout.is_group(frame):
			return GeometryOps.refused(&"invalid_value", "%s is a group, a set of rooms with no frame of its own; put them in the frame round it." % ops.space_name(frame), [frame], sel)
		var door: String = str(ops.layout.front_way(frame).get("room", ""))
		if door in rooms:
			return GeometryOps.refused(&"invalid_value", "%s is the room %s is entered from; sfront another way in first, or put the rest without it." % [
				ops.label_of([door]), ops.space_name(frame)], [door], sel)
	var moving_frames: bool = false
	var moved: bool = false
	var wanted: Dictionary[String, Vector3] = {}
	for room: String in rooms:
		var at: Vector3 = (ops.lifted["centres"][room] as Vector3) + delta
		wanted[room] = Vector3(snappedf(at.x, 0.001), snappedf(at.y, 0.001), float(roundi(at.z)))
		moving_frames = moving_frames or ops.layout.space_of(room) != frame
		moved = moved or not wanted[room].is_equal_approx(ops.centre_now(room))
	if not moving_frames and not moved:
		return GeometryOps.said("Nothing to change: %s." % label.to_lower(), sel)
	var what: Dictionary = blocker(ops, rooms, frame, delta, ops.rough)
	if not what.is_empty():
		return GeometryOps.refused(what["code"], "%s; nothing put down." % what["why"], what["ids"], sel)
	var result: GeometryOps.OpResult
	if not moving_frames:
		result = OpsRooms.apply_centres(ops, wanted, label, sel)
	else:
		var changed: Array = across(ops, rooms, frame, wanted)
		result = ops.written(label, changed[0], changed[1], sel)
	if result.ok:
		result.selection.rooms = rooms.duplicate()
	return result

## The entries put_by() writes for rooms going into another frame: [rooms changed, spaces changed], each entry
## [before, after].
static func across(ops: GeometryOps, rooms: Array[String], frame: StringName, wanted: Dictionary[String, Vector3]) -> Array:
	var spaces_changed: Dictionary[StringName, Array] = {}
	var rooms_changed: Dictionary[String, Array] = {}
	# Out of the spaces they leave.
	var going: Dictionary[StringName, Array] = {}
	for room: String in rooms:
		for id: StringName in leaving(ops, room, frame):
			if not going.has(id):
				going[id] = []
			(going[id] as Array).append(room)
	for id: StringName in going:
		var out: Array[String] = []
		out.assign(going[id])
		var members: Array[String] = SpaceNesting.members_of(ops.layout, id)
		var staying: Array[String] = []
		staying.assign(members.filter(func(room: String) -> bool: return not room in out))
		var before: Dictionary = ops.overlay.space_entry(str(id))
		if staying.is_empty():
			spaces_changed[id] = [before, OpsMembership.dissolved(ops, id)]
		else:
			spaces_changed[id] = [before, OpsMembership.with_frame(ops, id, OpsMembership.without_rooms(ops, id, before, out))]
			rooms_changed.merge(OpsMembership.pin_others(ops, id, members, staying))
	# Into the space they go to, its own rooms standing where they stood.
	var stacked: Dictionary = {}
	if frame != MapLayout.WORLD:
		var members: Array[String] = SpaceNesting.members_of(ops.layout, frame)
		var joined: Array[String] = members.duplicate()
		var joining: Array[String] = []
		for room: String in rooms:
			if not room in joined:
				joined.append(room)
			if not room in (ops.layout.space(frame).get("claimed", []) as Array):
				joining.append(room)
		if not joining.is_empty():
			var before: Dictionary = ops.overlay.space_entry(str(frame))
			spaces_changed[frame] = [before, OpsMembership.with_frame(ops, frame, OpsMembership.with_rooms(ops, frame, before, joining))]
		rooms_changed.merge(OpsMembership.pin_others(ops, frame, members, joined), true)
		stacked = OpsMembership.stacked_cells(ops, frame, joined)
	OpsMembership.reparent(ops, rooms, frame, spaces_changed)
	# Each room's place written in the frame it goes to.
	var word: String = "" if frame == MapLayout.WORLD else str(frame)
	var from: String = "" if ops.layout.space_of(rooms[0]) == MapLayout.WORLD else str(ops.layout.space_of(rooms[0]))
	for room: String in rooms:
		var before: Dictionary = rooms_changed[room][1] if rooms_changed.has(room) else ops.overlay.room_entry(room)
		var after: Dictionary = placed_in(before, from, word, wanted[room], stacked.get(room, ops.layout.mmapper_cell(room)))
		var first: Dictionary = rooms_changed[room][0] if rooms_changed.has(room) else ops.overlay.room_entry(room)
		rooms_changed[room] = [first, ops.tidy(room, after)]
	return [rooms_changed, spaces_changed]

## A room's entry with its place written in the frame `to` ("" the world) at the centre `at`, `base` the cell `to`'s own
## layout gives it (`was`): a `local` in a space, a `position` in the world, neither where it stands on `base` anyway
## (SpaceSchema.put_place()). Its `local`, of the space it leaves `from` or of any other, goes; its world `position` stays
## while it is in a space, for when it leaves. A size made in `from` is made in `to`; one made in another space goes.
static func placed_in(entry: Dictionary, from: String, to: String, at: Vector3, base: Vector3i) -> Dictionary:
	var after: Dictionary = entry.duplicate(true)
	var on_base: bool = at.is_equal_approx(Vector3(base))
	var line: Dictionary = {"at": GeometryOps.cell_array(at), "was": [base.x, base.y, base.z]}
	var size: Variant = (after["size"] as Dictionary).duplicate(true) if after.get("size") is Dictionary else null
	var size_moves: bool = size != null and SpaceSchema.size_frame(after) == from
	after.erase("local")
	if size != null and (size_moves or str((size as Dictionary).get("in", "")) == "local"):
		after.erase("size")
	if to.is_empty():
		SpaceSchema.put_place(after, "", {} if on_base else line)
	elif not on_base:
		SpaceSchema.put_place(after, to, line)
	if size_moves:
		SpaceSchema.put_size(after, to, size)
	return after
