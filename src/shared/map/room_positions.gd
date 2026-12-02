class_name RoomPositions
extends RefCounted

# Where a hand or a rule moved a room, moved out of MapLayout (docs/current/architecture.md, "Split files"): a hand's
# `position` and `size` read and applied, the positions that no longer hold and why, and the rule that moves a small
# group MMapper drew away from the room it opens onto to where its exits say it stands. MapLayout holds the state
# (places.hand, places.moved, places.local, rects.centres, rects.sizes ...) and the small questions that read it (moved(), kept(),
# hand_position(), stacks()); what works something out is here, as static functions given the layout. Nothing here is
# kept between calls, so any thread that may ask its layout may ask these. The state is `layout.places` (RoomPlaces).

## The size a hand gave a room in `frame`: its `size`, where it was given in that frame (no frame for the
## world), each side kept from ROOM_SIZE_MIN to ROOM_SIZE_MAX; Vector2.ONE where none.
static func hand_size(layout: MapLayout, id: String, frame: StringName) -> Vector2:
	var size: Dictionary = hand_size_line(layout, id, frame)
	if size.is_empty():
		return Vector2.ONE
	var cells: Array = size["cells"]
	return Vector2(clampf(float(cells[0]), MapLayout.ROOM_SIZE_MIN, MapLayout.ROOM_SIZE_MAX), clampf(float(cells[1]), MapLayout.ROOM_SIZE_MIN, MapLayout.ROOM_SIZE_MAX))

## A room's `size` line where it was given in `frame`, else {}.
static func hand_size_line(layout: MapLayout, id: String, frame: StringName) -> Dictionary:
	var entry: Variant = layout.places.hand.get(id)
	var size: Variant = (entry as Dictionary).get("size") if entry is Dictionary else null
	if not size is Dictionary or not (size as Dictionary).get("cells") is Array or ((size as Dictionary)["cells"] as Array).size() != 2:
		return {}
	if SpaceSchema.size_frame(entry) != ("" if frame == MapLayout.WORLD else str(frame)):
		return {}
	return size

## Where a hand stood room `id`'s way across side `direction` in the room (its `place` "exit:<side>" `at`, MapOverlay.room_positions()
## `exits_at`): units round the room's middle (x east, y north), or null where it said none. The one reader: the Portal's `hand_front`
## (SpaceEntries.list_portals()), which the game stands the model at and the bake lays its pocket at (FIX.555).
static func hand_exit_at(layout: MapLayout, id: String, direction: String) -> Variant:
	var entry: Variant = layout.places.hand.get(id)
	var exits: Variant = (entry as Dictionary).get("exits_at") if entry is Dictionary else null
	return (exits as Dictionary).get(direction) if exits is Dictionary else null

## How far a room's centre stands from the point its position or its cell gives, in cells: for a size a
## schema-2 line gave (`"grow": "ne"`, MapOverlay.convert_v2()), half of what it adds east and north, as that
## schema grew a room from its cell; zero otherwise, a rectangle being centred on its `at`.
static func hand_shift(layout: MapLayout, id: String, frame: StringName) -> Vector2:
	var size: Dictionary = hand_size_line(layout, id, frame)
	if size.is_empty() or str(size.get("grow", "")) != "ne":
		return Vector2.ZERO
	return (hand_size(layout, id, frame) - Vector2.ONE) * 0.5

## The `scale` a hand gave a room's contents, or NAN.
static func hand_scale(layout: MapLayout, id: String) -> float:
	var entry: Variant = layout.places.hand.get(id)
	var scale: Variant = (entry as Dictionary).get("scale") if entry is Dictionary else null
	if (scale is float or scale is int) and float(scale) > 0.0 and float(scale) <= 1.0:
		return float(scale)
	return NAN

## Every cell of its frame a room covers: its own, and east and north of it as far as its size reaches.
static func covered_cells(layout: MapLayout, id: String) -> Array[Vector3i]:
	return layout.cells_under(id)

## Takes the size, the scale and the centre a hand gave a room of `frame` (hand_size(), hand_scale(),
## hand_shift()), `exact` the centre its position gives or null for its cell: sets rects.sizes, rects.scales and
## rects.centres, and returns the centre's cell (centre_cell()), `cell` where the room's centre is its cell.
static func take_hand_rect(layout: MapLayout, id: String, frame: StringName, cell: Vector3i, exact: Variant) -> Vector3i:
	var size: Vector2 = hand_size(layout, id, frame)
	if size != Vector2.ONE:
		layout.rects.sizes[id] = size
	var scale: float = hand_scale(layout, id)
	if not is_nan(scale):
		layout.rects.scales[id] = scale
	var centre: Vector2 = (Vector2(exact.x, exact.y) if exact is Vector3 else Vector2(cell.x, cell.y)) + hand_shift(layout, id, frame)
	var at: Vector3i = RectIndex.centre_cell(centre, cell.z)
	if centre.is_equal_approx(Vector2(at.x, at.y)):
		layout.rects.centres.erase(id)
	else:
		layout.rects.centres[id] = centre
	return at

## Stands the rooms of the world a hand sized over the cells east and north of their own as well
## (hand_size()), so that whatever looks for a room there finds it: a wall, a way, a click, a footprint's fit,
## the land giving way (WorldTerrain). "Native, without miniatures".
static func apply_world_sizes(layout: MapLayout) -> void:
	for key: Variant in layout.places.hand:
		var id: String = str(key)
		if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD:
			continue
		var size: Vector2 = hand_size(layout, id, MapLayout.WORLD)
		var scale: float = hand_scale(layout, id)
		if not is_nan(scale):
			layout.rects.scales[id] = scale
		var shift: Vector2 = hand_shift(layout, id, MapLayout.WORLD)
		if size == Vector2.ONE and shift == Vector2.ZERO:
			continue
		# Entered again by its rectangle, in the cells it covers now (enter()): its own first, as before.
		var before: Array[Vector3i] = layout.cells_under(id)
		layout.rects.sizes[id] = size
		if shift != Vector2.ZERO:
			var centre: Vector2 = layout.centre_of(id) + shift
			var at: Vector3i = RectIndex.centre_cell(centre, layout.storey_of(id))
			if at != layout.cell_of(id):
				layout.places.local[id] = at
			layout.rects.centres[id] = centre
		var cells: Dictionary = layout.own_world_cells()
		var now: Array[Vector3i] = layout.cells_under(id)
		RectIndex.leave(cells, id, before.filter(func(cell: Vector3i) -> bool: return not cell in now))
		RectIndex.enter(cells, id, now)

## Where a room would stand without a hand's position or a rule's move: MMapper's cell in the world, the
## stacked cell in a space. What a hand's `was` is compared with.
static func base_cell(layout: MapLayout, id: String) -> Vector3i:
	# A room of a miniature: in its miniature's own frame, where its lines are read (realise()).
	if layout.space_of(id) == MapLayout.WORLD:
		return layout.mmapper_cell(id)
	if layout.places.stacked.has(id):
		return layout.places.stacked[id]
	if layout.places.moved.has(id):
		return layout.places.moved[id]["from"]
	return RectIndex.authored_cell(layout, id)

## A hand's position that is not applied, as `places.stale` keeps it: {"room", "frame", "reason",
## "was", "now", "in", "entry", "text"} -- the room's map id; the frame the position was made in, "" for
## the world; why (frame_reason(), or "moved_by_map" where its frame holds the room but MMapper's map or
## the local layout no longer puts it where the hand found it: the position is then applied all the same and the
## entry goes to MapLayout.base_moved); where the hand found it (`was`, a Vector3i
## or null) and where the layout puts it now (`now`), in cells of `in`, the frame the room is in now; the
## overlay's position itself; and the same in words. Enough for a panel to offer moving it with the map
## (`at` shifted by now - was), keeping it where it is (`was` set to now) or dropping it
## (MapOverlay.dead_positions() adds the sizes and a layer's refusals).
static func stale_entry(layout: MapLayout, id: String, hand: Dictionary, reason: String, now: Vector3i, now_in: StringName) -> Dictionary:
	var entry: Dictionary = {"room": id, "frame": str(hand["frame"]), "reason": reason, "was": hand["was"], "now": now,
		"in": str(now_in), "entry": layout.places.hand[id]}
	# A room's `local` (MapLayout.hand_local()) rather than its `position`.
	if str(hand.get("field", "")) == "local":
		entry["field"] = "local"
	entry["text"] = stale_text(entry)
	return entry

## Records a hand's position that is not applied (stale_entry()) in `places.stale`, unless the Pandora seed made it in a
## space since turned down (seed_answered()).
static func note_stale(layout: MapLayout, id: String, hand: Dictionary, reason: String, now: Vector3i, now_in: StringName) -> void:
	if not seed_answered(layout.places.hand.get(id), str(hand.get("field", "position")), reason):
		layout.places.stale.append(stale_entry(layout, id, hand, reason, now, now_in))

## Whether the line `field` of a room's merged entry `entry` is the Pandora seed's (origin "pandora", data/overlays/
## pandora_seed.json, which only seeds places) made in a frame turned down (`reason` "frame_rejected"): the turning down
## answers it, so it is no lost hand place (FIX.593: MAPEDIT.322 turned down space:mountain-stream, and the seed's
## places of its seven rooms in it were listed lost, though the hand had put the rooms back in the world).
static func seed_answered(entry: Variant, field: String, reason: String) -> bool:
	if reason != "frame_rejected" or not entry is Dictionary:
		return false
	var line: Variant = (entry as Dictionary).get(field)
	return line is Dictionary and str((line as Dictionary).get("origin", "")) == LINE_SEED

## The origin of a line the Pandora seed wrote (OverlaySchema.LINE_ORIGINS).
const LINE_SEED: String = "pandora"

## Why a position made in `frame` does not hold for a room that is not in it: the frame turned down
## ("frame_rejected"), no space by that id laid out ("frame_undefined"), or a space laid out that holds
## other rooms, or the world, which the room has left for a space ("room_not_in_frame").
static func frame_reason(layout: MapLayout, frame: String) -> String:
	if frame.is_empty():
		return "room_not_in_frame"
	if StringName(frame) in layout.rejected:
		return "frame_rejected"
	if layout.space(StringName(frame)).is_empty():
		return "frame_undefined"
	return "room_not_in_frame"

## A stale position or size (stale_entry(), MapOverlay.dead_positions()) in words.
static func stale_text(entry: Dictionary) -> String:
	var frame: String = str(entry.get("frame", ""))
	var named: String = "the world" if frame.is_empty() else frame
	var now_in: String = "the world" if str(entry.get("in", "")).is_empty() else str(entry.get("in", ""))
	var line: String = {"size": "size", "local": "place in its space"}.get(str(entry.get("field", "position")), "position")
	match str(entry.get("reason", "")):
		"frame_rejected":
			return "its %s was made in %s, which is turned down; it is in %s now" % [line, named, now_in]
		"frame_undefined":
			return "its %s was made in %s, which no layer or rule makes now; it is in %s now" % [line, named, now_in]
		"room_not_in_frame":
			return "its %s was made in %s; it is in %s now" % [line, named, now_in]
		"moved_by_map":
			return "the base of the room moved from %s to %s in %s; the hand's position still applies" % [entry.get("was"), entry.get("now"), now_in]
	return "its %s no longer matches" % line

## Puts the rooms of the world where a hand's `position` says. A room of a space is placed by lay_out().
## A place made in a space (`local`) is not applied and is reported in `places.stale` (stale_entry()); a position
## made against a cell MMapper's map no longer gives the room is applied and noted in `base_moved`.
static func place_by_hand(layout: MapLayout) -> void:
	var ids: Array = layout.places.hand.keys()
	ids.sort()
	for key: Variant in ids:
		var id: String = str(key)
		if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD:
			continue
		# Its place in a space that does not hold it now: not applied, and said.
		var local: Dictionary = layout.hand_local(id)
		if not local.is_empty():
			note_stale(layout, id, local, frame_reason(layout, str(local["frame"])), layout.mmapper_cell(id), MapLayout.WORLD)
		var hand: Dictionary = layout.hand_position(id)
		if hand.is_empty() or bool(hand["keep"]):
			continue
		var base: Vector3i = layout.mmapper_cell(id)
		# The hand wins: a `was` the map no longer agrees with is noted (MapLayout.base_moved), and applied (TODO 2.22).
		if hand["was"] != null and hand["was"] != base:
			layout.places.base_moved.append(stale_entry(layout, id, hand, "moved_by_map", base, MapLayout.WORLD))
		if (hand["exact"] as Vector3).is_equal_approx(Vector3(base)):
			continue
		move_world_room(layout, id, hand["at"], {"by": "hand", "rule": "", "evidence": "put here by hand", "from": base, "anchor": ""},
			Vector2((hand["exact"] as Vector3).x, (hand["exact"] as Vector3).y))

## Moves a room of the world to another cell of the world's frame, and says why; `centre` the centre of its
## rectangle there where it is not the cell's middle (a hand's position between cells).
static func move_world_room(layout: MapLayout, id: String, to: Vector3i, why: Dictionary, centre: Vector2 = Vector2.INF) -> void:
	# The world's cells are the catalogue's until a space takes a room: copied before they change, and
	# a cell's list replaced rather than changed, since the copy shares the lists.
	var cells: Dictionary = layout.own_world_cells()
	RectIndex.leave(cells, id, layout.cells_under(id))
	layout.places.local[id] = to
	if centre == Vector2.INF or centre.is_equal_approx(Vector2(to.x, to.y)):
		layout.rects.centres.erase(id)
	else:
		layout.rects.centres[id] = centre
	RectIndex.enter(cells, id, layout.cells_under(id))
	layout.places.moved[id] = why

## Puts small groups of rooms of the world that MMapper drew away from the room they open onto where
## their exits say they stand. The group is the rooms reached from the room across the exit without
## coming back through the room it leaves from: at most DETACHED_ROOMS, joined to nothing else of the
## world, no water standing in for a river (rivers have their own rule). It moves as a whole, and only
## onto free cells:
##
##   a way up or down drawn anywhere but straight over or under -- further than RAISED_REACH cells
##   away on its own level, which the raised rooms lift instead, or on another level off the column.
##   What stands over or under its way -- a platform in a tree, a loft, a wall walk, a cellar, the
##   bottom of a lake -- moves so that the room the way leads to stands right over (or under) the room
##   it leaves from, one storey up (or down): "exit up? Place it above". Open country -- a peak, an
##   outlook, a dip in a valley -- moves beside it on its own level, on the side facing where MMapper
##   drew it, and the raised rooms lift it there as they lift a scarp's edge over its foot;
##
##   an exit along the ground to a room drawn anywhere but across that side: the group moves so that
##   the room stands across it, where its own way back, if it has one, says the same.
##
## A room a hand placed or kept is never moved, and a room moved once stays.
##
## Where found.json keeps the rule's answer (R.4 landing 5, MapLayout.found_moves["detached"]), the groups are moved
## where it says, in the order the rule moves them, instead of searched for; a stored move that no longer starts where
## the rule found its room has the whole rule worked out again.
static func place_detached(layout: MapLayout) -> void:
	var stored: Variant = layout.found_moves.get("detached")
	if stored is Array:
		if stored_detached_holds(layout, stored):
			for move: Array in stored:
				move_world_room(layout, move[0], move[1], (move[2] as Dictionary).duplicate())
			place_cellars(layout)
			place_treetops(layout)
			return
		# Said where a test or a tool looks (LayoutPipeline's moves stage): the rule works the moves out after all.
		layout.found_moves["refused"] = "detached"
	var reserved: Dictionary[Vector3i, bool] = {}
	var incoming_ready: bool = false
	for exit: Array in misplaced_exits(layout):
		var anchor: String = exit[0]
		var direction: String = exit[1]
		var target: String = exit[2]
		var side: int = MapLayout.HORIZONTAL.find(direction)
		var vertical: bool = side < 0
		if layout.frame_of(anchor) != MapLayout.WORLD or layout.frame_of(target) != MapLayout.WORLD:
			continue
		# A hand or an earlier move may have put it where it belongs already.
		var step: Vector3i = layout.cell_of(target) - layout.cell_of(anchor)
		if vertical:
			var rise: int = 1 if direction == "up" else -1
			if step == Vector3i(0, 0, rise):
				continue
			if step.z == 0 and maxi(absi(step.x), absi(step.y)) <= layout.settings.raised_reach:
				continue
		elif step == Grid.OFFSETS[side]:
			continue
		if layout.places.moved.has(target) or layout.kept(target) or layout.deathtrap(target) or layout.deathtrap(anchor):
			continue
		var wanted: Array[Vector3i] = belongs_at(layout, anchor, direction, target)
		if wanted.is_empty():
			continue
		if not incoming_ready:
			layout.build_incoming()
			incoming_ready = true
		var group: Array[String] = detached_group(layout, target, anchor)
		if group.is_empty():
			continue
		# The smaller side of the exit moves: where the anchor's own side is no larger, the pair is
		# the anchor's to be moved, when the exit back is looked at.
		if not detached_group(layout, anchor, target, group.size()).is_empty():
			continue
		var own: Dictionary[String, bool] = {}
		for room: String in group:
			own[room] = true
		for cell: Vector3i in wanted:
			var offset: Vector3i = cell - layout.cell_of(target)
			if not group_fits(layout, group, own, offset, reserved):
				continue
			var stacked: bool = cell.z != layout.cell_of(anchor).z
			var rule: String = "across the side it opens onto"
			if vertical:
				rule = ("over its way up" if direction == "up" else "under its way down") if stacked \
					else ("beside its way up, raised" if direction == "up" else "beside its way down, sunk")
			var distance: int = absi(offset.x) + absi(offset.y) + absi(offset.z)
			var evidence: String = "%s (%s) leads %s to %s, which MMapper drew %d cell%s from there" % [
				str(layout.rooms[anchor].get("name", "")), anchor, direction, "it" if group.size() == 1 else "this group of %d" % group.size(),
				distance, "" if distance == 1 else "s"]
			var starts: Dictionary[String, Vector3i] = {}
			for room: String in group:
				starts[room] = layout.cell_of(room)
			for room: String in group:
				move_world_room(layout, room, starts[room] + offset, {"by": "rule", "rule": rule, "evidence": evidence,
					"from": starts[room], "anchor": anchor})
				reserved[starts[room] + offset] = true
			break
	place_cellars(layout)
	place_treetops(layout)

## Puts an INDOORS room of the world whose only ways out are up (or down), all to one room, under (or over) that room,
## in its cell, a storey down (up): a cellar or a hollow below the land, not a room of the open grid beside it (the user,
## 2026-10-18, of 761 Dank Grove, whose one exit is up to 610 Humid Forest: "i guess the room should be UNDER its exit up
## instead"). place_detached() leaves such a pair drawn within RAISED_REACH cells on one level to the raised rooms, as it
## does for open country; this is the class it must not. Only onto a free cell; a room a hand placed or kept, a moved one
## (a stored move already did it) or a deathtrap stays. Run after place_detached()'s moves, stored or searched.
static func place_cellars(layout: MapLayout) -> void:
	var ids: Array = layout.rooms.keys()
	ids.sort()
	for key: Variant in ids:
		var room: String = str(key)
		var anchor: String = cellar_anchor(layout, room)
		if anchor.is_empty():
			continue
		var exits: Dictionary = layout.rooms[room]["exits"]
		var rise: int = -1 if exits.has("up") else 1
		var to: Vector3i = layout.cell_of(anchor) + Vector3i(0, 0, rise)
		var from: Vector3i = layout.cell_of(room)
		if to == from:
			continue
		var taken: bool = false
		for other: Variant in layout.rooms_at(MapLayout.WORLD, to):
			taken = taken or str(other) != room
		if taken:
			continue
		move_world_room(layout, room, to, {"by": "rule", "rule": "under its way up" if rise < 0 else "over its way down",
			"evidence": "%s (%s) is INDOORS and leads only %s, to %s (%s): a cellar or a hollow %s it" % [
				str(layout.rooms[room].get("name", "")), room, "up" if rise < 0 else "down",
				str(layout.rooms[anchor].get("name", "")), anchor, "under" if rise < 0 else "over"],
			"from": from, "anchor": anchor})

## The room an INDOORS room of the world's frame leads to by its only ways out, up or down (place_cellars(), only_way_anchor()), or "".
static func cellar_anchor(layout: MapLayout, room: String) -> String:
	if layout.terrain_of(room) != "INDOORS":
		return ""
	return only_way_anchor(layout, room)

# Words that put a room up in a tree (place_treetops()): its crown, its top, its branches, the canopy; not "treetops" (the view
# from a mountain, 20806 High Ridge: "treetops march down the slopes"). Built where asked:
# no static state (architecture_smoke).
# (the list: data/vocab/room_words.json, "room_positions.TREETOP_WORDS")

## Puts a room of the world whose only way out is down, to one room, and whose words put it up a tree (TREETOP_WORDS, in its name
## or description) over that room, in its cell, a storey up: the tree's crown over its foot, not a room of the open grid beside it
## (review point E9; MAPEDIT.63 item 8, the user, 2026-10-18: "106254 mmust be above it's parent room", "107233 must be storey up
## the parent room"). The sibling of place_cellars(), with its limits: only onto a free cell; a room a hand placed or kept, a
## moved one or a deathtrap stays. Run after place_cellars().
static func place_treetops(layout: MapLayout) -> void:
	var words: RegEx = WordLists.rx("room_positions.TREETOP_WORDS")
	var ids: Array = layout.rooms.keys()
	ids.sort()
	for key: Variant in ids:
		var room: String = str(key)
		var exits: Dictionary = layout.rooms[room]["exits"]
		if not exits.has("down") or not treetop_words(layout, room, words):
			continue
		var anchor: String = only_way_anchor(layout, room)
		if anchor.is_empty():
			continue
		var to: Vector3i = layout.cell_of(anchor) + Vector3i(0, 0, 1)
		var from: Vector3i = layout.cell_of(room)
		if to == from:
			continue
		var taken: bool = false
		for other: Variant in layout.rooms_at(MapLayout.WORLD, to):
			taken = taken or str(other) != room
		if taken:
			continue
		move_world_room(layout, room, to, {"by": "rule", "rule": "over its way down, up its tree",
			"evidence": "%s (%s) leads only down, to %s (%s), and its words put it up a tree: the tree's crown over its foot" % [
				str(layout.rooms[room].get("name", "")), room, str(layout.rooms[anchor].get("name", "")), anchor],
			"from": from, "anchor": anchor})

## Whether a room's name or description says it is up a tree (place_treetops()).
static func treetop_words(layout: MapLayout, room: String, words: RegEx) -> bool:
	var text: String = str(layout.rooms[room].get("name", ""))
	var fields: Dictionary = layout.rooms[room].get("fields", {})
	if fields.has("description") and not (fields["description"] as Array).is_empty():
		text += " " + str(fields["description"][0])
	return words.search(text) != null

## The room a room of the world's frame leads to by its only ways out, up or down (place_cellars(), place_treetops()), or "": every
## exit of it up or down (never both), to one room of the world, nothing else leading in but that room, neither a deathtrap, kept or
## moved.
static func only_way_anchor(layout: MapLayout, room: String) -> String:
	if layout.frame_of(room) != MapLayout.WORLD or layout.places.moved.has(room) or layout.kept(room) or layout.deathtrap(room):
		return ""
	var exits: Dictionary = layout.rooms[room]["exits"]
	var anchor: String = ""
	var ways: int = 0
	for direction: String in exits:
		var entry: Dictionary = exits[direction]
		if not (entry["flags"] as Array).has("EXIT"):
			continue
		if not direction in MapLayout.VERTICAL:
			return ""
		ways += 1
		for target: String in entry["outgoing"]:
			if target == room or not layout.rooms.has(target):
				continue
			if not anchor.is_empty() and anchor != target:
				return ""
			anchor = target
	if anchor.is_empty() or ways != 1 or layout.frame_of(anchor) != MapLayout.WORLD or layout.deathtrap(anchor):
		return ""
	layout.build_incoming()
	for other: Variant in layout.frames.incoming.get(room, []):
		if str(other) != anchor and str(other) != room:
			return ""
	return anchor

static func misplaced_exits(layout: MapLayout) -> Array[Array]:
	if layout.places.misplaced_rooms == layout.rooms.size():
		return layout.places.misplaced
	# A new list, not the old one emptied: another layout of the map may share it (share_caches()).
	layout.places.misplaced = []
	layout.places.misplaced_rooms = layout.rooms.size()
	var ids: Array = layout.rooms.keys()
	ids.sort()
	for key: Variant in ids:
		var anchor: String = str(key)
		var room: Dictionary = layout.rooms[anchor]
		var here: Array = room["map_position_enu"]
		var exits: Dictionary = room["exits"]
		for direction: String in exits:
			var side: int = MapLayout.HORIZONTAL.find(direction)
			if side < 0 and direction != "up" and direction != "down":
				continue
			var entry: Dictionary = exits[direction]
			if not (entry["flags"] as Array).has("EXIT"):
				continue
			var offset: Vector3i = Grid.OFFSETS[side] if side >= 0 else Vector3i(0, 0, 1 if direction == "up" else -1)
			for target: String in entry["outgoing"]:
				if target == anchor or not layout.rooms.has(target):
					continue
				var there: Array = layout.rooms[target]["map_position_enu"]
				if int(there[0]) - int(here[0]) != offset.x or int(there[1]) - int(here[1]) != offset.y or int(there[2]) - int(here[2]) != offset.z:
					layout.places.misplaced.append([anchor, direction, target])
	return layout.places.misplaced

## Whether a group moved by `offset` lands on cells of the world no other room stands in, and no room
## moved before it in the same pass was put in.
static func group_fits(layout: MapLayout, group: Array[String], own: Dictionary[String, bool], offset: Vector3i, reserved: Dictionary[Vector3i, bool]) -> bool:
	for room: String in group:
		var to: Vector3i = layout.cell_of(room) + offset
		if reserved.has(to):
			return false
		for other: Variant in layout.rooms_at(MapLayout.WORLD, to):
			if not own.has(str(other)):
				return false
	return true

## Where the room `target` belongs, reached from `anchor` by the exit `direction`: the cells to try, the
## best first, or none where it stands there already or the raised rooms take the pair. Over or under
## the anchor for a way up or down to what stands over or under it, else beside it on its own level on
## the sides facing where MMapper drew it; across the anchor's side for an exit along the ground whose
## way back, if any, agrees.
static func belongs_at(layout: MapLayout, anchor: String, direction: String, target: String) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	var from: Vector3i = layout.cell_of(anchor)
	var there: Vector3i = layout.cell_of(target)
	if direction in MapLayout.VERTICAL:
		if layout.stacks(target):
			found.append(from + Vector3i(0, 0, 1 if direction == "up" else -1))
			return found
		# Open country: beside the anchor, the sides facing where the mappers drew it first.
		var toward := Vector2(there.x - from.x, there.y - from.y)
		var sides: Array[int] = [0, 1, 2, 3]
		sides.sort_custom(func(a: int, b: int) -> bool:
			var da: float = Vector2(Grid.OFFSETS[a].x, Grid.OFFSETS[a].y).dot(toward)
			var db: float = Vector2(Grid.OFFSETS[b].x, Grid.OFFSETS[b].y).dot(toward)
			return da > db or (is_equal_approx(da, db) and a < b))
		for side: int in sides:
			var beside_cell: Vector3i = from + Grid.OFFSETS[side]
			# Across a side the anchor has an exit through, a room of its own belongs: not this one.
			var through: bool = false
			for other: String in layout.targets(anchor, MapLayout.HORIZONTAL[side]):
				through = through or other != target
			if not through:
				found.append(beside_cell)
		return found
	var side: int = MapLayout.HORIZONTAL.find(direction)
	# Its own way back must lead the other way, or be missing: a room whose exit back to the anchor runs
	# another way is bent by the mappers for a reason of their own.
	for back: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
		if anchor in layout.targets(target, back) and back != MapPresentation.opposite(direction):
			return found
	found.append(from + Grid.OFFSETS[side])
	return found

## The rooms reached from `start` by exits either way without coming back through `anchor`, all in
## the world's frame, at most DETACHED_ROOMS and none of them water or moved: the group a rule may move
## as a whole. Empty where it is larger, joined to anything else of the world, or not to be moved.
static func detached_group(layout: MapLayout, start: String, anchor: String, most: int = -1) -> Array[String]:
	if most < 0:
		most = layout.settings.detached_rooms
	var group: Array[String] = [start]
	var seen: Dictionary[String, bool] = {start: true, anchor: true}
	var head: int = 0
	while head < group.size():
		var room: String = group[head]
		head += 1
		if layout.water(room) or layout.places.moved.has(room) or layout.kept(room):
			return []
		var near_rooms: Array[String] = []
		for direction: String in layout.rooms[room]["exits"]:
			for other: String in layout.targets(room, direction):
				near_rooms.append(other)
		for other: Variant in layout.frames.incoming.get(room, []):
			near_rooms.append(str(other))
		for other: String in near_rooms:
			if seen.has(other) or layout.frame_of(other) != MapLayout.WORLD:
				continue
			seen[other] = true
			if layout.deathtrap(other):
				continue
			group.append(other)
			if group.size() > most:
				return []
	return group

# --- The rule's moves kept in found.json (R.4 landing 5, docs/current/map-knowledge.md, "The found layer") ------------------

## The rule ids (docs/current/map-knowledge.md, "The dynamic rules") of the moves found.json keeps as positions: L-4's detached groups, and L-2's
## rivers under their bridges (LayoutLand.place_under_bridges()).
const DETACHED_RULE: String = "L-4"
const UNDER_RULE: String = "L-2b"

## Whether found.json holds the rule's moves for `catalogue` at all: made from this map (FoundLayer.check(); made by
## other rules, it holds, as the spaces do, with their warning) and by a run that took step 5. {"state": ""} where it
## does; else {"state": "computed", "why", "warn"}, `warn` where a load should say so aloud.
static func found_holds(found: Dictionary, catalogue: MapCatalogue) -> Dictionary:
	var check: Dictionary = FoundLayer.check(found, catalogue)
	if check["state"] == "missing":
		return {"state": "computed", "why": "no found.json", "warn": false}
	if check["state"] == "other map":
		return {"state": "computed", "why": str(check["why"]), "warn": true}
	var steps: String = str((found["found"] as Dictionary).get("steps", ""))
	var last: String = steps.get_slice("-", steps.get_slice_count("-") - 1)
	if not last.is_valid_int() or int(last) < 5:
		return {"state": "computed", "why": "found.json holds no rule moves (steps %s): run tools/found.gd" % steps, "warn": true}
	return {"state": ""}

## What the rule's moves read of an overlay's statements, as a short hash: every room's `position`, `local`, `size` and `scale`
## (where a hand stood, sized or kept a room, which the moves go round or keep) and every space entry of the layers
## (which rooms stand in the world). found.json keeps the shipped layers' as `layers.layout_inputs`; a load whose
## layers state otherwise works the moves out (stored_moves()). `data` is a MapOverlay's `data` or `base`.
static func inputs_fingerprint(data: Dictionary) -> String:
	var lines: PackedStringArray = []
	var rooms: Dictionary = data.get("rooms", {})
	for id: Variant in rooms:
		if not rooms[id] is Dictionary:
			continue
		for field: String in ["position", "local", "size", "scale"]:
			if (rooms[id] as Dictionary).has(field):
				lines.append("r|%s|%s=%s" % [id, field, JSON.stringify(rooms[id][field], "", true)])
	var spaces: Dictionary = data.get("spaces", {})
	for id: Variant in spaces:
		lines.append("s|%s=%s" % [id, JSON.stringify(spaces[id], "", true)])
	lines.sort()
	return "|".join(lines).md5_text().left(12)

## The rule's moves found.json keeps, for a load of `catalogue` with `overlay` whose spaces came from `rules`
## (SpaceRulesLoad.for_load()), as MapLayout.found_moves takes them: {"state", "why", "warn", "detached", "under"}, the
## state one of
##   "stored"    found.json holds them for this map and the spaces are its own: `detached` [[room, cell, why] in the
##               rule's order] and `under` {river: [bridge, water, water]} in the map's order, bound to map ids. Read
##               whatever the layers state since the run (TODO 2.22: found.json is frozen base data); each move is
##               still checked against the layout by its `from` (stored_detached_holds()), one space at a time;
##   "live"      with `live_edits` (the editor's relayout), the edited layer states positions, sizes or spaces otherwise,
##               or a hand's sky moved the spaces (a live area): the rule works the moves out, for the whole map;
##   "computed"  found.json does not hold them (none, another map, no step 5, the spaces not its own, an incomplete
##               record): the rule works them out, said aloud where `warn`.
## Exact by construction: what the rule reads (the map, which rooms stand in the world, where the hand stood them) is
## then what it read when found.json was made.
static func stored_moves(catalogue: MapCatalogue, overlay: MapOverlay, rules: SpaceRules, live_edits: bool = false) -> Dictionary:
	var found: Dictionary = overlay.found if overlay != null else {}
	var held: Dictionary = found_holds(found, catalogue)
	if not str(held["state"]).is_empty():
		return held
	var spaces_state: String = str(rules.found_state.get("state", "")) if rules != null else ""
	if spaces_state == "live area":
		return {"state": "live", "why": "a hand's statement moved the spaces (a live area)", "warn": false}
	if not spaces_state in ["stored", "rules changed", "layers changed"]:
		return {"state": "computed", "why": "the spaces are not found.json's (%s)" % spaces_state, "warn": false}
	if live_edits and inputs_fingerprint(overlay.data) != inputs_fingerprint(overlay.base):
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
		var at: Vector3i = cell_of_list(position["at"])
		var was: Vector3i = cell_of_list(position["was"])
		if rule == DETACHED_RULE:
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
		elif rule == UNDER_RULE:
			var said: Dictionary = facts.get("under", {}) if facts.get("under") is Dictionary else {}
			var course: Array = said.get("course", []) if said.get("course") is Array else []
			if course.size() != 2 or not said.has("bridge"):
				return incomplete
			under[str(id)] = [room.call(said["bridge"]), room.call(course[0]), room.call(course[1])]
	# The order the rule makes them in (place_detached(), misplaced_exits()): by the anchor's id, its exit, the room the
	# exit leads to, and the group's own order.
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

## [x, y, z] (found.json's `at` and `was`) as a cell; a missing z is level 0.
static func cell_of_list(at: Array) -> Vector3i:
	return Vector3i(int(at[0]), int(at[1]) if at.size() > 1 else 0, int(at[2]) if at.size() > 2 else 0)

## Whether L-4's moves found.json keeps (`stored`, [room, cell, why] each) may be made in this layout as the rule would
## make them: every room and anchor of the world, the room not moved, kept nor a deathtrap and standing where the rule
## found it (`from`), no room moved twice and no cell taken twice. Under LayoutPipeline's condition it always holds;
## it is the guard against moves that do not belong to the layout, which then has the rule worked out again.
static func stored_detached_holds(layout: MapLayout, stored: Array) -> bool:
	var seen: Dictionary[String, bool] = {}
	var cells: Dictionary[Vector3i, bool] = {}
	for move: Variant in stored:
		if not move is Array or (move as Array).size() != 3:
			return false
		var room: String = str(move[0])
		var why: Dictionary = move[2]
		var anchor: String = str(why.get("anchor", ""))
		if seen.has(room) or cells.has(move[1]) or not layout.rooms.has(room) or not layout.rooms.has(anchor):
			return false
		seen[room] = true
		cells[move[1]] = true
		if layout.frame_of(room) != MapLayout.WORLD or layout.frame_of(anchor) != MapLayout.WORLD or layout.places.moved.has(room) \
				or layout.kept(room) or layout.deathtrap(room) or layout.cell_of(room) != why["from"]:
			return false
	return true

## L-4's moves in a laid-out layout, as found.json keeps them (the found tool's step 5): every room the rule moved, in
## the order it moved them, each {"room", "at", "from", "how", "evidence", "anchor", "way", "start", "n"} -- where it
## stands, where it stood, the rule's words, the anchor, the anchor's exit and the room it leads to that the group
## grew from, and the room's place in its group.
static func detached_moves_of(layout: MapLayout) -> Array[Dictionary]:
	var groups: Array[Array] = []
	var last: String = ""
	for room: String in layout.places.moved:
		var why: Dictionary = layout.places.moved[room]
		# (a room heights.json put back on storey 0, HeightStory: the bake's, with no anchor, not one of L-4's)
		if str(why.get("by", "")) != "rule" or str(why.get("rule", "")) == "storeys":
			continue
		var group: String = "%s|%s" % [why.get("anchor", ""), why.get("evidence", "")]
		if group != last:
			groups.append([])
			last = group
		(groups[groups.size() - 1] as Array).append(room)
	var result: Array[Dictionary] = []
	for group: Array in groups:
		var start: String = str(group[0])
		var anchor: String = str(layout.places.moved[start]["anchor"])
		var way: String = ""
		for direction: String in layout.rooms[anchor]["exits"]:
			if way.is_empty() and start in (layout.rooms[anchor]["exits"][direction] as Dictionary).get("outgoing", []):
				way = direction
		for n: int in range(group.size()):
			var room: String = str(group[n])
			var why: Dictionary = layout.places.moved[room]
			result.append({"room": room, "at": layout.cell_of(room), "from": why["from"], "how": str(why["rule"]),
				"evidence": str(why["evidence"]), "anchor": anchor, "way": way, "start": start, "n": n})
	return result

## How many of dead_notice()'s lines it names; the rest it counts.
const DEAD_NAMED: int = 12

## The notice for dead_positions() when a map or an overlay is opened: "11 hand positions no longer
## match (7 frame_rejected, 4 frame_undefined)", with the sizes after, then the lines by room and what each says,
## and the fix; "" where there are none.
static func dead_notice(dead: Array[Dictionary]) -> String:
	var counts: Dictionary[String, int] = {}
	var positions: int = 0
	var sizes: int = 0
	for line: Dictionary in dead:
		if str(line.get("field", "position")) == "size":
			sizes += 1
			continue
		positions += 1
		counts[str(line["reason"])] = counts.get(str(line["reason"]), 0) + 1
	var said: PackedStringArray = []
	if positions > 0:
		var parts: PackedStringArray = []
		for reason: String in MapOverlay.DEAD_REASONS:
			if counts.has(reason):
				parts.append("%d %s" % [counts[reason], reason])
		said.append("%d hand position%s no longer match%s (%s)" % [positions, "" if positions == 1 else "s",
			"es" if positions == 1 else "", ", ".join(parts)])
	if sizes > 0:
		said.append("%d hand size%s name%s a space the room is not in" % [sizes, "" if sizes == 1 else "s", "s" if sizes == 1 else ""])
	if said.is_empty():
		return ""
	var named: PackedStringArray = []
	for line: Dictionary in dead.slice(0, DEAD_NAMED):
		named.append("%s (%s): %s" % [line["room"], line.get("field", "position"), line.get("text", line["reason"])])
	var more: String = "" if dead.size() <= DEAD_NAMED else "; and %d more (tools/map_report.gd lists them)" % (dead.size() - DEAD_NAMED)
	return "%s: %s%s. Point each line at the space that holds the room now, or take it out where a later space stands in for it." % [
		"; ".join(said), "; ".join(named), more]
