class_name OpsMembership
extends RefCounted

# Which rooms a space holds: making a space of rooms (snew, ssquash, sinto), taking rooms in and out (sadd, sremove),
# handing their positions back to the frame round it when they leave, moved out of GeometryOps
# (docs/current/architecture.md, "Split files"; docs/current/editor-and-map-edits.md, "The commands"). GeometryOps holds
# the state; everything here is a static function given the ops, keeping nothing between calls. Callers call them here
# directly: GeometryOps' forwarders went in FEAT.83 step 6 (R8).

## A space's entry once it is dissolved: a hand's own space written only in the edited file goes; one the rules
## find, or one a layer under the file names -- a hand's space that ships with the project -- is turned down,
## since taking the edited file's line out would only bring the layer's back.
static func dissolved(ops: GeometryOps, id: StringName) -> Dictionary:
	if ops.layout.derived.has(id) or not ops.overlay.space_under(str(id)).is_empty():
		return {"state": SpaceIds.REJECTED}
	return {}

## Where a space's own layout -- its storeys stacked from MMapper's cells (MapLayout.lay_out()) -- stands each
## of `members` once it holds them, by map id, with no hand's position: what a position written into that frame
## is measured against, its `was`. Laid out on a layout of its own, which leaves the one in use alone, by the frame's
## numbers (LayoutPlacement.frame_numbers()): the space's own, or `frame` for one not laid out yet.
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

## Hands rooms leaving a space back to the space round it: named there, and standing on the free cell of its
## frame nearest where they were drawn -- the cell the space's footprint took, where the space goes with them --
## with the cell that space's own layout gives them as its `was`. Into the world they go back to their own
## cells, as ever. The changes are added to `spaces_changed` and `rooms_changed`, each [before, after].
static func hand_back(ops: GeometryOps, id: StringName, leaving: Array[String], going: bool, spaces_changed: Dictionary[StringName, Array], rooms_changed: Dictionary[String, Array]) -> void:
	var record: Dictionary = ops.layout.space(id)
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	if record.is_empty() or parent == MapLayout.WORLD or leaving.is_empty():
		return
	# Named in the space round it: its own list, or its rules' list with the hand's additions.
	var before: Dictionary = spaces_changed[parent][0] if spaces_changed.has(parent) else ops.overlay.space_entry(str(parent))
	var after: Dictionary = (spaces_changed[parent][1] if spaces_changed.has(parent) else before).duplicate(true)
	var own_list: bool = after.has("rooms") or not ops.layout.derived.has(parent)
	var named: Dictionary[String, bool] = {}
	for room: String in ops.layout.space(parent).get("claimed", []):
		named[room] = true
	var listed: Array = (after.get("rooms" if own_list else "add", []) as Array).duplicate()
	var removed: Array = (after.get("remove", []) as Array).duplicate()
	for room: String in leaving:
		var key: String = SpaceNesting.key_of(ops.layout, room)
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
	# The cells the space round them stacks them on, once it holds them.
	var members: Array[String] = SpaceNesting.members_of(ops.layout, parent)
	for room: String in leaving:
		if not room in members:
			members.append(room)
	var stacked: Dictionary = stacked_cells(ops, parent, members)
	# Where each stands: the nearest cell of the parent's frame to where it was drawn that no room of the
	# parent, no other footprint and no room handed back before it takes.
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
				var claim: Variant = SpaceNesting.footprints(ops.layout, parent).get(cell)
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

## Puts rooms into a space: `add` over a rule's list, `rooms` for a hand's own space. The smallest space that
## names a room holds it, so a room of a town put into a house of the town goes to the house.
static func add_rooms_to_space(ops: GeometryOps, group: Array[String], id: StringName, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	var not_laid: GeometryOps.OpResult = ops.unlaid(id, sel)
	if not_laid != null:
		return not_laid
	var record: Dictionary = ops.layout.space(id)
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	# A room of another space stands for that space: it goes in whole, nested, by the room it is entered from,
	# and keeps its rooms. A click on an instance's model picks its entrance, and taken room by room the smaller
	# of the two spaces would have taken them from the other. "Is it not possible to add instance to the new
	# miniature?"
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
	# The room its main way leaves from may go in too (FEAT.83: no room is the space's): the space is then entered by
	# another way into its rooms, chosen once here and written as its main way, its Portals staying where they stand.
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
	# Where a hand put a room in the frame it leaves is kept, unapplied while it is in the space (mwhere lists
	# it): taken out again it stands there once more.
	for room: String in group:
		var key: String = SpaceNesting.key_of(ops.layout, room)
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
	var staying: Array[String] = SpaceNesting.members_of(ops.layout, id)
	var joined: Array[String] = staying.duplicate()
	for room: String in group:
		if not room in joined:
			joined.append(room)
	var spaces_changed: Dictionary[StringName, Array] = {id: [before, with_frame(ops, id, after)]}
	reparent(ops, group, id, spaces_changed)
	return ops.written(label, pin_others(ops, id, staying, joined), spaces_changed, sel)

## Whether a frame is a space nested in `id`, however deep: its parent's parent, and so on out.
static func nested_in(ops: GeometryOps, frame: StringName, id: StringName) -> bool:
	var up: StringName = frame
	for depth: int in range(16):
		if up == MapLayout.WORLD or up.is_empty():
			return false
		up = ops.layout.space(up).get("parent", MapLayout.WORLD)
		if up == id:
			return true
	return false

## The way into the rooms `held` (a set) a space is entered by, chosen once when it is made or its main way's room joins
## it, as [the room outside, the direction, the room it leads into], or [] where none leads in: across a side before up
## or down; a way from a room of `frame` (the space it will stand in) before others, where `frame` is given; then into
## `into`; then from the room the body stands in or the one looked at; then the first in SpaceEntries.way_in_of()'s order
## (the lower room id outside). No room of it is kept as the space's: the frame's numbers are seeded once (seed_entry()).
static func way_in(ops: GeometryOps, held: Dictionary[String, bool], sel: GeometryOps.Selection, frame: Variant = null, into: String = "") -> Array:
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

## A way (way_in()) as a hand's entry names its main way (overlay schema 4, SpaceSchema): {"key": its `front`, "<room
## outside> <direction>", "into": the room inside, only where the map would give another (the way's room on the frame's
## base cell `base` else the member there, SpaceIds.way_into(), among `held`), else ""}. A space made from the way
## seeds its frame from that room, so names none.
static func front_of(ops: GeometryOps, way: Array, held: Dictionary = {}, base: Variant = null) -> Dictionary:
	var front: Dictionary = {"key": SpaceIds.way_key(SpaceNesting.key_of(ops.layout, str(way[0])), str(way[1])), "into": ""}
	if base is Vector3i and not held.is_empty():
		var ordered: Array = held.keys()
		ordered.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
		var cell_of: Callable = func(room: String) -> Variant: return ops.layout.mmapper_cell(room) if ops.layout.rooms.has(room) else null
		if SpaceIds.way_into(ExitRule.of_room(ops.layout.rooms, str(way[0]), str(way[1])), held, ordered, base, cell_of) != str(way[2]):
			front["into"] = SpaceNesting.key_of(ops.layout, str(way[2]))
	return front

## A new space's entry entered by the way `front` (front_of()): its `front`, and `into` where it names the room inside.
static func put_front(entry: Dictionary, front: Dictionary) -> void:
	entry["front"] = front["key"]
	if not str(front["into"]).is_empty():
		entry["into"] = front["into"]

## The space a new space stands in, derived once (DESIGN 2.5): the one holding the rooms outside most of its ways in, a
## tie to the shallower, then the lower id; the world for a space no way leads into.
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

## How deep a frame is nested: 0 for the world.
static func depth_of(ops: GeometryOps, frame: StringName) -> int:
	var depth: int = 0
	var up: StringName = frame
	while up != MapLayout.WORLD and not up.is_empty() and depth < 16:
		up = ops.layout.space(up).get("parent", MapLayout.WORLD)
		depth += 1
	return depth

## Takes rooms out of the spaces they are in, back into the frames those spaces are entered from: out of a space
## nested in another into that one, standing where they were drawn (hand_back()), out of one in the world into
## the world. Any room may go, the one its way in leads into too (FEAT.83, the user's decision A): the space stays,
## entered by another way where one leads in (SpaceEntries.settle_front()), its other rooms where they stood
## (pin_others()); taking out its last room dissolves it.
static func take_rooms_out(ops: GeometryOps, group: Array[String], sel: GeometryOps.Selection) -> GeometryOps.OpResult:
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
		var members: Array[String] = SpaceNesting.members_of(ops.layout, id)
		var whole: bool = leaving.size() >= members.size()
		var before: Dictionary = ops.overlay.space_entry(str(id))
		var after: Dictionary = dissolved(ops, id)
		if not whole:
			# The room its way in led into may go too, and any other: the space keeps its frame's numbers and its parent,
			# and every room staying stands where it stood (pin_others()).
			after = with_frame(ops, id, without_rooms(ops, id, before, leaving))
			var staying: Array[String] = []
			staying.assign(members.filter(func(room: String) -> bool: return not room in leaving))
			rooms_changed.merge(pin_others(ops, id, members, staying))
		spaces_changed[id] = [before, after]
		hand_back(ops, id, leaving, whole, spaces_changed, rooms_changed)
		reparent(ops, leaving, ops.layout.space(id).get("parent", MapLayout.WORLD), spaces_changed)
		taken.append(("%s, the last of %s, dissolving it" if whole else "%s out of %s") % [ops.label_of(leaving), ops.space_name(id)])
	return ops.written("Take " + "; ".join(taken), rooms_changed, spaces_changed, sel)

## A space's entry `entry` with `leaving` no longer its rooms: out of a hand's own list, or out of the hand's additions
## and named in `remove` over a rule's list.
static func without_rooms(ops: GeometryOps, id: StringName, entry: Dictionary, leaving: Array[String]) -> Dictionary:
	var after: Dictionary = entry.duplicate(true)
	var own_list: bool = after.has("rooms") or not ops.layout.derived.has(id)
	for room: String in leaving:
		var key: String = SpaceNesting.key_of(ops.layout, room)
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

## A space's entry `entry` with `joining` among its rooms: in a hand's own list, or in the hand's additions over a rule's
## list and out of its `remove`.
static func with_rooms(ops: GeometryOps, id: StringName, entry: Dictionary, joining: Array[String]) -> Dictionary:
	var after: Dictionary = entry.duplicate(true)
	var own_list: bool = after.has("rooms") or not ops.layout.derived.has(id)
	var keys: Array = (after.get("rooms", layout_keys(ops, id)) as Array).duplicate() if own_list else (after.get("add", []) as Array).duplicate()
	var removed: Array = (after.get("remove", []) as Array).duplicate()
	for room: String in joining:
		var key: String = SpaceNesting.key_of(ops.layout, room)
		removed.erase(key)
		if not key in keys:
			keys.append(key)
	after["rooms" if own_list else "add"] = keys
	if removed.is_empty():
		after.erase("remove")
	else:
		after["remove"] = removed
	return after

## A room's entry with its place and size in space `from` made its place and size in space `to` (smerge): its `local`
## of `from` (SpaceSchema.repoint_room()); `was` the cell `to`'s own layout gives it, where it has a place.
static func reframed(entry: Dictionary, from: StringName, to: StringName, was: Variant) -> Dictionary:
	var after: Dictionary = entry.duplicate(true)
	if SpaceSchema.repoint_room(after, str(from), str(to)) and was is Vector3i and SpaceSchema.place_in(after, str(to)).has("at"):
		after["local"]["was"] = [was.x, was.y, was.z]
	return after

## smerge (FEAT.84, DESIGN 2.9): the rooms of space `gone` join space `id` as they are arranged in it, and `gone` goes
## with its Portals. Both frames are MMapper's cells (storey 0 at its rooms' own cells, LayoutPlacement.lay_out()), so a
## room keeps the cell it has in `gone`: a hand's place in it carries over as it is, and a room `id`'s own layout would
## stand elsewhere is pinned there as its `local`; every room of `id` stays where it stood (pin_others()). The ways into
## `gone` from outside `id` are ways into `id` now, its Portals derived as ever; the spaces standing in `gone` stand in `id`.
static func merge_spaces(ops: GeometryOps, id: StringName, gone: StringName, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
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
	var staying: Array[String] = SpaceNesting.members_of(ops.layout, id)
	var joining: Array[String] = SpaceNesting.members_of(ops.layout, gone)
	var joined: Array[String] = staying.duplicate()
	for room: String in joining:
		if not room in joined:
			joined.append(room)
	var before: Dictionary = ops.overlay.space_entry(str(id))
	var spaces_changed: Dictionary[StringName, Array] = {id: [before, with_frame(ops, id, with_rooms(ops, id, before, joining))]}
	spaces_changed[gone] = [ops.overlay.space_entry(str(gone)), dissolved(ops, gone)]
	# The spaces that stood in `gone`, by a stored parent, stand in `id`; one whose parent is derived follows its way's room.
	for space: StringName in ops.layout.frames.spaces:
		if space == gone or space == id or ops.layout.space(space).get("parent", MapLayout.WORLD) != gone:
			continue
		var entry: Dictionary = ops.overlay.space_entry(str(space))
		if entry.has("parent") or (ops.layout.space(space).get("found", {}) as Dictionary).has("parent"):
			var moved: Dictionary = entry.duplicate(true)
			moved["parent"] = str(id)
			spaces_changed[space] = [entry, moved]
	# Every room of both where it stood: `id`'s pinned as ever, `gone`'s at its cell in `gone`.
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

## ssplit (FEAT.84, DESIGN 2.9): the rooms `group`, all of one space, leave it as a new space of the same family and
## display, named `given` (else the most common of their names), arranged as they stand in it: a room the new space's own
## layout would stand elsewhere keeps its cell as its place there (positions_in()). Its main way, frame's numbers and
## parent are chosen and seeded once, as snew's (way_in(), seed_entry(), derived_parent()): none of its rooms is the
## space's, and any may be taken out, moved or gone right after. Every room staying in the old space stands where it
## stood (pin_others()). Its Portals are derived from its ways in, and the new space is selected to show them.
static func split_space(ops: GeometryOps, group: Array[String], given: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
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
	var members: Array[String] = SpaceNesting.members_of(ops.layout, old)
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
		keys.append(SpaceNesting.key_of(ops.layout, room))
	var record: Dictionary = ops.layout.space(old)
	var family: String = str(record.get("family", EDITOR_FAMILY))
	var entry: Dictionary = {"rooms": keys, "family": family if not family.is_empty() else EDITOR_FAMILY, "origin": "hand", "name": title,
		"evidence": "split from %s in the editor, %d rooms" % [ops.space_name(old), group.size()]}
	var display: String = str(record.get("display", ""))
	if display in ["portal", "miniature", "hidden", LayoutPlacement.LEGEND_HOME]:
		# As a layer says it (overlay schema 4): an instance, a legend's home's front Portal a door (set with its way below).
		entry["display"] = SpaceSchema.written_display(display)
	var id: StringName = minted_id(ops, title)
	# The way in is chosen with the old space's rooms outside it: its parent is derived from them as from any other.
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
		if display == LayoutPlacement.LEGEND_HOME:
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

## A space's entry with the numbers of its frame and its parent stored where it has neither (FEAT.83, DESIGN 2.3 and
## 2.5): as the layout has them now, seeded once, so that no room it holds or held decides them again.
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

## Seeds a new space's entry once (snew, ssquash, sinto): its frame's numbers from the room `seed` of `rooms` (the room
## its way in leads into; LayoutPlacement.seed_frame()) and its parent, `parent`, the frame of the room it is entered
## from. Neither is read from a room again.
static func seed_entry(ops: GeometryOps, entry: Dictionary, rooms: Array[String], seed: String, parent: StringName) -> void:
	entry["frame"] = LayoutPlacement.stored_frame(LayoutPlacement.seed_frame(ops.layout, {"members": rooms}, seed))
	entry["parent"] = str(parent)
	if not entry.has("number"):
		entry["number"] = next_number(ops)

## The number a new space takes (FEAT.106, SpaceSchema.number_of()): one past the highest any laid out space or the
## overlay's spaces store; minted once, never changed after.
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

## Every room of space `id` staying in it (`after` of `before`) that its own layout would stand elsewhere once it holds
## `after` and not `before` -- a storey that lost the way it was stacked by, a new storey 0 -- pinned where it stands
## now: its `local` (OverlaySchema), the cell `before` gives it, `was` the cell `after` would. A room a hand placed in
## the space stands where the hand put it either way. Each pinned room's [entry before, after] (FEAT.83, DESIGN 2.3:
## deleting, removing or moving any room of a space leaves every other where it is).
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

## The spaces entered from `rooms` (SpaceNesting.fronts_from()) whose entry stores a parent, stored as `to` now that
## those rooms stand in it: a space's parent is stored, not read from the room it is entered from (FEAT.83 step 2), so a
## step that moves that room from one frame to another moves the space with it. Added to `spaces_changed`.
static func reparent(ops: GeometryOps, rooms: Array[String], to: StringName, spaces_changed: Dictionary[StringName, Array]) -> void:
	for room: String in rooms:
		for space: StringName in SpaceNesting.fronts_from(ops.layout, room):
			if space == to:
				continue
			var before: Dictionary = spaces_changed[space][0] if spaces_changed.has(space) else ops.overlay.space_entry(str(space))
			var after: Dictionary = (spaces_changed[space][1] if spaces_changed.has(space) else before).duplicate(true)
			if not after.has("parent") or str(after["parent"]) == str(to):
				continue
			after["parent"] = str(to)
			spaces_changed[space] = [before, after]

## The keys of every room a space holds now, for a hand's own list.
static func layout_keys(ops: GeometryOps, id: StringName) -> Array:
	var keys: Array = []
	for room: String in SpaceNesting.members_of(ops.layout, id):
		keys.append(SpaceNesting.key_of(ops.layout, room))
	return keys

## The family of a space a hand makes in the editor (FEAT.83), stored in its entry and the word its id is minted with.
const EDITOR_FAMILY: String = "space"

## The id of a new space named `title` (FEAT.83, DESIGN 2.4): `space:<slug>` of the name, `-2`, `-3` ... on it where a
## space of that id is laid out, named in the overlay or found by the rules already (SpaceIds.mint()). Never changed
## after: sname changes the name only.
static func minted_id(ops: GeometryOps, title: String) -> StringName:
	var taken: Dictionary = {}
	for id: StringName in ops.layout.frames.spaces:
		taken[str(id)] = true
	for id: Variant in ops.layout.derived:
		taken[str(id)] = true
	for id: Variant in ops.overlay.spaces():
		taken[str(id)] = true
	return StringName(SpaceIds.mint(title, taken))

## Makes a local space of the rooms (FEAT.83, DESIGN 2.9): a hand's entry of them, its id minted from its name (`snew NAME`,
## else the most common of their names), its main way the way into them way_in() chooses, its frame's numbers and its
## parent seeded once (seed_entry(), derived_parent()): none of its rooms is the space's, and any may be taken out, moved
## or gone from the map right after. Its other ways in are its Portals, as the map gives them. Where no room outside them
## leads in, it is hidden: drawn only from inside.
static func make_space(ops: GeometryOps, group: Array[String], given: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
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
		keys.append(SpaceNesting.key_of(ops.layout, room))
	var entry: Dictionary = {"rooms": keys, "family": EDITOR_FAMILY, "origin": "hand", "name": title, "evidence": "made in the editor from %d rooms" % group.size()}
	var id: StringName = minted_id(ops, title)
	var parent: StringName = derived_parent(ops, held)
	# The main way: from a room of the space it stands in, the room stood in or looked at among ways alike.
	var chosen: Array = way_in(ops, held, sel, parent)
	if chosen.is_empty():
		entry["display"] = "hidden"
		entry["evidence"] += ", no room outside them leading in"
		seed_entry(ops, entry, group, group[0], MapLayout.WORLD)
		var made: GeometryOps.OpResult = ops.written("Make %s a hidden space: no room outside them leads in, so it is drawn only from inside" % title, {}, {id: [{}, entry]}, sel)
		if not GeometryOps.diff_empty(made.diff):
			made.selection.space = id
		return made
	put_front(entry, front_of(ops, chosen))
	seed_entry(ops, entry, group, str(chosen[2]), parent)
	var spaces_changed: Dictionary[StringName, Array] = {id: [{}, entry]}
	reparent(ops, group, id, spaces_changed)
	var result: GeometryOps.OpResult = ops.written("Make %s a local space" % title, {}, spaces_changed, sel)
	if not GeometryOps.diff_empty(result.diff):
		result.selection.space = id
	return result

## Positions for rooms going into a new space, drawn where they stand now in the frame they leave: where the new
## space's own layout would not stand them anyway, its `local` {"space", "at", "was"}, `was` that layout's cell
## (stacked_cells(), by the frame numbers `entry` was seeded with, seed_entry()). Each room's [before, after].
static func positions_in(ops: GeometryOps, id: StringName, rooms: Array[String], entry: Dictionary) -> Dictionary[String, Array]:
	var stacked: Dictionary = stacked_cells(ops, id, rooms, LayoutPlacement.frame_numbers(ops.layout, {"entry": entry, "members": rooms}))
	var changed: Dictionary[String, Array] = {}
	for room: String in rooms:
		var before: Dictionary = ops.overlay.room_entry(room)
		var after: Dictionary = before.duplicate(true)
		var cell: Vector3i = RectIndex.authored_cell(ops.layout, room)
		var base: Vector3i = stacked.get(room, ops.layout.mmapper_cell(room))
		SpaceSchema.put_place(after, str(id), {} if cell == base else {"at": [cell.x, cell.y, cell.z], "was": [base.x, base.y, base.z]})
		after = ops.tidy(room, after)
		if not OverlayIO.same(before, after):
			changed[room] = [before, after]
	return changed

## Squashes rooms into the cell of the first of them: a miniature of them all filling exactly that cell, its front Portal
## the window there (DESIGN 2.9), the cells of the others left free. They keep the arrangement they are drawn in now,
## side by side as they stand, not MMapper's; its main way is a way into them from a room of their frame, across into the
## first where one leads so. "take this two rooms A and B, and squash them together where room A is. Take exactly one room
## slot".
static func squash_rooms(ops: GeometryOps, group: Array[String], given: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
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
		keys.append(SpaceNesting.key_of(ops.layout, room))
	var title: String = given.strip_edges() if not given.strip_edges().is_empty() else str(ops.catalogue.rooms[first]["name"])
	var id: StringName = minted_id(ops, title)
	# The window: the first room's cell, absolute in their frame (the front Portal's `at`, OpsPortals).
	var entry: Dictionary = {"rooms": keys, "family": EDITOR_FAMILY, "display": "miniature", "origin": "hand", "name": title,
		"evidence": "squashed into the cell of %s in the editor, %d rooms" % [ops.label_of([first]), group.size()]}
	put_front(entry, front_of(ops, best))
	entry["portals"] = {entry["front"]: {"at": [at_first.x, at_first.y], "size": [1.0, 1.0]}}
	seed_entry(ops, entry, group, str(best[2]), frame)
	# Drawn as they stand now: a room off the cell the new space's own layout gives it keeps where it stands. A space
	# entered from one of them stands in the new one now (its stored parent, reparent()).
	var spaces_changed: Dictionary[StringName, Array] = {id: [{}, entry]}
	reparent(ops, group, id, spaces_changed)
	var result: GeometryOps.OpResult = ops.written("Squash %s into the cell of %s" % [ops.label_of(group), ops.label_of([first])], positions_in(ops, id, group, entry), spaces_changed, sel)
	if not GeometryOps.diff_empty(result.diff):
		result.selection.space = id
	return result

## Squashes rooms into a part of another: the first stays a room of its frame, and the rest become a miniature whose
## window (its front Portal) stands inside it against the side of it they lie on -- the side its way across into them
## crosses -- the whole width of that side and half its depth, joined as they are and drawn as they stand. That way is
## its main way. "take rooms A B and C, squash B and C together and place in As northern part".
static func squash_into(ops: GeometryOps, group: Array[String], given: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if group.size() < 2:
		return GeometryOps.refused(&"nothing_selected", "select the room to squash into first, then the rooms to stand in its front (Ctrl+click, or mselect A B C).", group, sel)
	var host: String = group[0]
	var rest: Array[String] = []
	rest.assign(group.slice(1))
	var frame: StringName = ops.layout.space_of(host)
	for room: String in rest:
		if ops.layout.space_of(room) != frame:
			return GeometryOps.refused(&"not_in_frame", "%s and %s are drawn in different frames; squash rooms of one frame." % [ops.label_of([host]), ops.label_of([room])], [host, room], sel)
	# The side of the first they stand against: its way across into one of them.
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
		keys.append(SpaceNesting.key_of(ops.layout, room))
	var normal: Vector3i = Grid.OFFSETS[side]
	var size: Vector2 = Vector2(Grid.SIZE, GeometryOps.FRONT_DEPTH) if normal.x == 0 else Vector2(GeometryOps.FRONT_DEPTH, Grid.SIZE)
	# The window's middle, absolute in their frame: the host's middle, out to the side half a front's depth short of it.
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
