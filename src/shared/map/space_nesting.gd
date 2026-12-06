class_name SpaceNesting
extends RefCounted

# How the local spaces nest and where their footprints stand, moved out of MapLayout (docs/current/architecture.md, "Split files",
# package 3C): the spaces of a frame and those nested in them, their members and ways in, the holes they leave, the
# cells their footprints claim and which spaces stand over a cell. MapLayout holds the state (_spaces, and the
# claims, holes and nesting caches in SpaceClaims, layout.claimed) and the small questions that read it (space(), covered(),
# footprint_level() ...); what works something out is here, as static functions given the layout. The caches some
# of these fill (_holes, _nested, _held_by) are the layout's own, filled on whichever thread asks it, as before.
# MapLayout keeps a forwarder of the same signature for each, so no caller changes.

## Every space applied, sorted.
static func space_ids(layout: MapLayout) -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(layout.frames.spaces.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	return ids

## The spaces whose parent is `frame` (a space, or WORLD for the world's own), hidden ones too, sorted as
## space_ids() is. Read it, never change it.
static func nested_in(layout: MapLayout, frame: StringName) -> Array:
	if layout.claimed.nested_version != layout.version or layout.claimed.nested_count != layout.frames.spaces.size():
		var index: Dictionary[StringName, Array] = {}
		for id: StringName in space_ids(layout):
			var parent := StringName(str(layout.frames.spaces[id].get("parent", "")))
			if not index.has(parent):
				index[parent] = []
			(index[parent] as Array).append(id)
		layout.claimed.nested = index
		layout.claimed.nested_version = layout.version
		layout.claimed.nested_count = layout.frames.spaces.size()
	return layout.claimed.nested.get(frame, [])

## The spaces a window drawing `frame` may stand, by the rooms that stand each (_held_by). Read it, never change it.
static func spaces_held_by(layout: MapLayout, frame: StringName) -> Dictionary:
	if layout.claimed.held_by_version != layout.version:
		layout.claimed.held_by.clear()
		layout.claimed.held_by_version = layout.version
	if layout.claimed.held_by.has(frame):
		return layout.claimed.held_by[frame]
	var order: Dictionary[StringName, int] = {}
	var by_room: Dictionary[String, Array] = {}
	var queue: Array[StringName] = RectIndex.spaces_in(layout, frame)
	var head: int = 0
	while head < queue.size():
		var id: StringName = queue[head]
		head += 1
		if order.has(id):
			continue
		order[id] = order.size()
		# By its main way's room and every Portal's room outside it (FEAT.105, A11): a space a way in leads into from a
		# room the window holds stands, whichever way that is.
		var rooms: Array[String] = [str(layout.front_way(id).get("room", ""))]
		for portal: Dictionary in layout.portals_of(id):
			rooms.append(str(portal["room"]))
		if layout.miniature_space(id):
			queue.append_array(RectIndex.spaces_in(layout, id))
			rooms.append_array(members_of(layout, id))
		for room: String in rooms:
			if room.is_empty():
				continue
			if not by_room.has(room):
				by_room[room] = []
			if not (by_room[room] as Array).has(id):
				(by_room[room] as Array).append(id)
	var index: Dictionary = {"order": order, "by_room": by_room}
	layout.claimed.held_by[frame] = index
	return index

## A space's own rooms; a group's.
static func members_of(layout: MapLayout, frame: StringName) -> Array[String]:
	var found: Array[String] = []
	found.assign(layout.space(frame).get("members", []))
	return found

## A space's rooms on one level of its own frame, sorted: of a miniature's own layout, its authoring frame
## (authored_cell()).
static func members_at(layout: MapLayout, frame: StringName, level: int) -> Array[String]:
	var found: Array[String] = []
	for room: String in members_of(layout, frame):
		if RectIndex.authored_cell(layout, room).z == level:
			found.append(room)
	return found

## The spaces entered from a room by their main way (MapLayout.front_way()), a way out only too.
static func fronts_from(layout: MapLayout, id: String) -> Array[StringName]:
	var found: Array[StringName] = []
	found.assign(layout.frames.fronts_from.get(id, []))
	return found

## The space whose model stands in the cell across a room's side, entered from the room across it
## (a cave's mouth, a gate, a tower), or &"": the model has a way in of its own, and the side stands
## open to it rather than walled with a door in front of it. Never a space whose entrance model a hand turned
## off (`outside` "none", MAPEDIT.426 at 11532 north): no model stands there, so the side is the room's own,
## its wall or course with the door in it (FIX.434, the user 2026-11-10).
static func outer_portal(layout: MapLayout, id: String, side: int) -> StringName:
	for space: StringName in fronts_from(layout, id):
		var record: Dictionary = layout.frames.spaces[space]
		if SpaceEntries.front_side(record) == side and not bool(record.get("inside", false)) and record["display"] == "portal" \
				and SpaceEntries.front_stair(record).is_empty() and not LayoutPlacement.door_only(record) \
				and str(record.get("outside", "")) != "none":
			return space
	return &""

## Whether `space` is a free-standing house drawn as a model (the hand line's `house_model`, FEAT.271): a hidden way into it shows the
## model's painted shut door, with no cover before it, and its leaf moves once found (HouseDoor).
static func house_model(layout: MapLayout, space: StringName) -> bool:
	var record: Variant = layout.frames.spaces.get(space)
	return record is Dictionary and bool(((record as Dictionary).get("entry", {}) as Dictionary).get("house_model", false))

## Whether `space` is a legend home that took a house model on its front way (the hand line's `house_apart`, FEAT.271): to the land it stays
## the legend home it was (bake/steps/bake_answer.gd lays it no portal cell, so the bake never owns its footprint), and the land draws under
## its model at its own heights (GroundEdges.land_owns_foot()).
static func house_apart(layout: MapLayout, space: StringName) -> bool:
	var record: Variant = layout.frames.spaces.get(space)
	return record is Dictionary and bool(((record as Dictionary).get("entry", {}) as Dictionary).get("house_apart", false))

## A space standing inside a room against one of its sides, the model of it on the floor there, as
## {"space", "at", "size"} in room units round the room's middle; {} where there is none. The
## room's side keeps its ordinary boundary then, and a body coming out of the space stands in front
## of it.
static func inner_footprint(layout: MapLayout, id: String, side: int) -> Dictionary:
	if not layout.frames.fronts_from.has(id):
		return {}
	for space: StringName in fronts_from(layout, id):
		var record: Dictionary = layout.frames.spaces[space]
		# A legend's home stands nowhere: its side is the room's own door (LayoutPlacement.door_only()).
		if SpaceEntries.front_side(record) == side and bool(record.get("inside", false)) and record["display"] != "hidden" and not LayoutPlacement.door_only(record):
			var fit: Dictionary = record["front_fit"]
			return {"space": space, "at": -(fit["toward"] as Vector2), "size": (fit["size"] as Vector2) * Grid.SIZE}
	return {}

## The overlay's key for a room: its MUME id where it has one, else its map id.
static func key_of(layout: MapLayout, id: String) -> String:
	return RoomKey.memory(str(layout.rooms[id].get("server_id", "")) if layout.rooms.has(id) else "", id)

## The map id an overlay key names, or "" where this map has no such room.
static func resolve_key(layout: MapLayout, key: String) -> String:
	if key.begins_with(OverlayKeys.SERVER_PREFIX):
		return str(layout.server_ids.get(key.trim_prefix(OverlayKeys.SERVER_PREFIX), ""))
	return key if layout.rooms.has(key) else ""

## The cells of a frame, on any level, left empty where a room stood on MMapper's grid that was taken
## into a frame of its own (left_for_another_frame(): an instance, the building whose inside it is), that no
## footprint covers and that stand in a town: flanked on two sides at least by rooms of the frame that are
## streets or buildings, or by a space drawn there. Each is drawn as a closed building mass (MapWindow.build_mass(),
## LocalSpaceRoot.build_masses()). Anywhere else, and wherever a room was only moved within the frame that draws
## it, the cell is the frame's open ground (ADR 0187).
static func holes(layout: MapLayout, frame: StringName) -> Array[Vector3i]:
	if layout.claimed.holes.has(frame):
		var kept: Array[Vector3i] = []
		kept.assign(layout.claimed.holes[frame])
		return kept
	var candidates: Dictionary[Vector3i, bool] = {}
	# A ship at its mooring (icon "ship", TODO FIX.74/77) has the sea round its decks, not a town: a cell its rooms left
	# is water. With the White Ship's decks laid in a line, the cell Below Decks stood in on MMapper's grid, beside
	# the Foredeck and Avallone's footprint, drew a closed house with a roof on the sea beside the hull.
	if frame != MapLayout.WORLD and str((layout.frames.spaces.get(frame, {}) as Dictionary).get("icon", "")) == "ship":
		var none: Array[Vector3i] = []
		layout.claimed.holes[frame] = none
		return none
	if frame == MapLayout.WORLD:
		for space: StringName in layout.frames.spaces:
			# A house drawn as a model is the whole building: the cells its inner rooms left on MMapper's grid are land, no closed box beside it (FEAT.271).
			if layout.frames.spaces[space]["parent"] == MapLayout.WORLD and not house_model(layout, space):
				for room: String in layout.frames.spaces[space]["claimed"]:
					if left_for_another_frame(layout, frame, room):
						candidates[layout.mmapper_cell(room)] = true
	elif layout.frames.spaces.has(frame) and not house_model(layout, frame):      # (a model house's own frame has no closed box either: it stood on the land beside the model)
		for room: String in layout.frames.spaces[frame]["claimed"]:
			if left_for_another_frame(layout, frame, room):
				candidates[layout.mmapper_cell(room)] = true
	# A group's rooms stand where a hand packed them (R4): the cells round them inside the rectangle they fill are the
	# group's ground, as a miniature's footprint's were, and not holes to fill with a building's mass.
	var packed: Array[Rect2] = []
	var packed_storeys: Array[int] = []
	for group: StringName in layout.frames.groups:
		if layout.drawn_frame(group) != frame:
			continue
		var members: Array = layout.frames.groups[group]["members"]
		if members.is_empty():
			continue
		var bounds: Rect2 = layout.rect_of(str(members[0]))
		for room: Variant in members:
			bounds = bounds.merge(layout.rect_of(str(room)))
		packed.append(bounds)
		packed_storeys.append(layout.storey_of(str(members[0])))
	var found: Array[Vector3i] = []
	for cell: Vector3i in candidates:
		if not layout.rooms_at(frame, cell).is_empty() or layout.covered(frame, cell):
			continue
		var in_group: bool = false
		for index: int in range(packed.size()):
			in_group = in_group or (packed_storeys[index] == cell.z and packed[index].has_point(Vector2(cell.x, cell.y)))
		if in_group:
			continue
		var flanks: int = 0
		for side: int in range(4):
			var beyond: Vector3i = cell + Grid.OFFSETS[side]
			# A space drawn beside the hole is a building of the town as much as a room of it is.
			if layout.covered(frame, beyond):
				flanks += 1
				continue
			for room: String in layout.rooms_at(frame, beyond):
				if str(layout.rooms[room]["fields"].get("terrain", [""])[0]) in MapLayout.TOWN_TERRAIN:
					flanks += 1
					break
		# R1 (the user, 2026-10-17, "not a city, not a village, rocks and mountain"): a vacated cell is a house only inside a
		# settlement (Settlement), in the world and in every space alike; anywhere else it is land, as the cells round it. And
		# never under its frame's ground (under_ground()): there it is the earth round the rooms. FIX.652 (the user, 2026-11-25:
		# "It is just added to fill the city. But this is not a city"): a fort's, a castle's or a cave's cells stood as closed
		# houses, the Last Bridge Fortress's one among its tunnels under the land poking up through it by the Storage Room 5591.
		if flanks >= 2 and not under_ground(layout, frame, cell) and Settlement.settled(layout, cell, frame):
			found.append(cell)
	found.sort()
	layout.claimed.holes[frame] = found
	return found.duplicate()

## Whether room `room`, claimed in `frame` (its own or a space nested in it), left its MMapper cell there for a frame of its
## own: drawn in an instance, whose building the closed box at that cell stands for (holes()). The one rule for every frame,
## the world's and a space's alike (ADR 0187, the user, 2026-11-30: "The room was moved, why should there be anything at
## all?"): a room the frame itself draws elsewhere -- moved by a hand or a rule within it, or a miniature's realised into
## it -- leaves no trace, its old cell the frame's open ground. FIX.565: in a town space only the world's rule held, and
## the cell a hand moved The Old Tower Street (11545) off in Tharbad stood as a closed box house (MAPEDIT.825, 921).
static func left_for_another_frame(layout: MapLayout, frame: StringName, room: String) -> bool:
	var space: StringName = layout.space_of(room)
	if space == frame:
		return false
	return layout.drawn_frame(space) != frame and layout.frame_of(room) != frame

## Whether a cell of a frame lies under its ground: under storey 0 in the world, under its front's storey in a space
## (`front_level`). No building of the frame stands there (holes()).
static func under_ground(layout: MapLayout, frame: StringName, cell: Vector3i) -> bool:
	var ground: int = 0 if frame == MapLayout.WORLD else int(layout.space(frame).get("front_level", 0))
	return cell.z < ground

## Whether what stands across a side of a room is a building of the spaces': a space's footprint in
## the room's frame, or a hole drawn as a closed building mass. False wherever no space is near.
static func building_beside(layout: MapLayout, id: String, side: int) -> bool:
	if layout.frames.spaces.is_empty():
		return false
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
	# A room of the frame's own there, not a miniature's standing on its footprint (realise()): where its ground
	# floor leaves a part of the footprint -- its loft's, its gaps -- the footprint is still a building's.
	for room: Variant in layout.rooms_at(frame, cell):
		if not layout.rects.realised.has(str(room)):
			return false
	return layout.covered(frame, cell) or holes(layout, frame).has(cell)

## Whether a cell of a frame lies under the footprint of a space drawn there.
## The cells of a frame the footprints of the spaces drawn in it take, each with its space's id: a
## footprint's own ground stands there (LocalSpaceRoot), on the land at its space's anchor in the
## world. The dictionary is the layout's own: read it, never change it.
static func footprints(layout: MapLayout, frame: StringName) -> Dictionary:
	return layout.claimed.cells.get(frame, {})

## The spaces drawn in a frame whose footprint may hold a point on the floor of one of its cells: the
## one that claimed the cell, and those standing inside a room of the cell.
static func spaces_over(layout: MapLayout, frame: StringName, cell: Vector3i) -> Array[StringName]:
	var found: Array[StringName] = []
	var claimed: Variant = (layout.claimed.cells.get(frame, {}) as Dictionary).get(cell)
	if claimed != null and layout.frames.spaces.has(claimed) and layout.frames.spaces[claimed]["display"] != "hidden":
		found.append(claimed)
	# And any other footprint that takes a part of the cell, meeting the one that claimed it inside it.
	for other: Variant in (layout.claimed.touching.get(frame, {}) as Dictionary).get(cell, []):
		if not found.has(other) and layout.frames.spaces.has(other) and layout.frames.spaces[other]["display"] != "hidden":
			found.append(other)
	for room: String in layout.rooms_at(frame, cell):
		for space: StringName in layout.frames.fronts_from.get(room, []):
			if not found.has(space) and layout.frames.spaces[space]["parent"] == frame and layout.frames.spaces[space]["display"] != "hidden":
				found.append(space)
	return found

## Notes a space as taking a part of a cell of a frame (_touching).
static func touch(layout: MapLayout, frame: StringName, cell: Vector3i, id: StringName) -> void:
	if not layout.claimed.touching.has(frame):
		layout.claimed.touching[frame] = {}
	var there: Dictionary = layout.claimed.touching[frame]
	if not there.has(cell):
		there[cell] = []
	if not (there[cell] as Array).has(id):
		(there[cell] as Array).append(id)

## Every exit between a space's rooms and the rooms outside it, each [from, direction, to]: its
## crossings. The first is its main entrance where the map has it. The ways into the spaces nested
## in it are theirs, not its. Reads every exit of the map the first time it is asked.
static func crossings_of(layout: MapLayout, frame: StringName) -> Array[Array]:
	var found: Array[Array] = []
	var record: Dictionary = layout.frames.spaces.get(frame, {})
	if record.is_empty():
		return found
	layout.build_incoming()
	var own: Dictionary[String, bool] = {}
	for room: String in record["claimed"]:
		own[room] = true
	for room: String in record["members"]:
		for direction: String in layout.rooms[room]["exits"]:
			for target: String in ExitRule.of_room(layout.rooms, room, direction):
				if not own.has(target):
					found.append([room, direction, target])
		for source: String in layout.frames.incoming.get(room, []):
			if own.has(source):
				continue
			for direction: String in layout.rooms[source]["exits"]:
				if room in ExitRule.of_room(layout.rooms, source, direction):
					found.append([source, direction, room])
	found.sort_custom(func(a: Array, b: Array) -> bool:
		var main_a: bool = a[0] == SpaceEntries.front_room(record) and a[2] == SpaceEntries.front_into(record)
		var main_b: bool = b[0] == SpaceEntries.front_room(record) and b[2] == SpaceEntries.front_into(record)
		if main_a != main_b:
			return main_a
		return str(a) < str(b))
	return found

## Says in the warnings where two rooms of one frame stand in one cell: a hand's position or size put them
## there, or the map drew them so. A river placed under its bridge (place_under_bridges()) shares the
## bridge's cell by design, and is left out. `cells` is the frame's rooms by cell.
static func warn_shared_cells(layout: MapLayout, frame: StringName, cells: Dictionary) -> void:
	for cell: Vector3i in cells:
		var there: Array = cells[cell]
		if there.size() < 2:
			continue
		var standing: PackedStringArray = []
		for room: Variant in there:
			var id: String = str(room)
			if layout.land.under.has(id) and str(layout.land.under[id][0]) in there:
				continue
			# Rooms that share a cell side by side, a room of 0.75 and the next, do not stand in one another.
			var crowded: bool = false
			for other: Variant in there:
				# A ledge under a bridge's deck shares its cell by design (MAPEDIT.49: 8207 under 8088), as the river does; so
				# do the rooms under a causeway its words make a bridge (MAPEDIT.105: Under the Causeway 95760 under 12133).
				var under_deck: bool = layout.land.decks.has(id) or layout.land.decks.has(str(other)) \
					or layout.room_name(id).containsn("bridge") or layout.room_name(str(other)).containsn("bridge") \
					or layout.is_bridge(id) or layout.is_bridge(str(other))
				crowded = crowded or (str(other) != id and not under_deck and RectIndex.rects_overlap(layout.rect_of(id), layout.rect_of(str(other))))
			if not crowded:
				continue
			if not layout.room_name(id) in standing:
				standing.append(layout.room_name(id))
		if standing.size() >= 2:
			layout.warnings.append("%s has %d rooms in one cell, %s: %s" % ["The world" if frame == MapLayout.WORLD else "Space %s" % frame,
				standing.size(), cell, ", ".join(standing)])

## How many spaces a space is nested in.
static func depth_of(layout: MapLayout, id: StringName) -> int:
	var depth: int = 0
	var up: StringName = id
	while layout.frames.spaces.has(up) and depth < 64:
		up = layout.frames.spaces[up]["parent"]
		depth += 1
	return depth

## Whether the space `inner` is `outer` or nested in it, through the spaces between.
static func within(layout: MapLayout, inner: StringName, outer: StringName) -> bool:
	var space: StringName = inner
	var steps: int = 0
	while space != MapLayout.WORLD and layout.frames.spaces.has(space) and steps < 64:
		if space == outer:
			return true
		space = layout.frames.spaces[space]["parent"]
		steps += 1
	return false


## Claims a footprint's rectangle, `half` either way of `centre` (in cells of `frame`, round the cells' middles), on
## the storey `level`: the rectangle joins the frame's list (claim_rects()), and every cell whose middle it holds is
## the space's in claims.cells (the last claim of a cell wins) and noted in claims.touching, south to north, each row west to
## east. Gives the footprints placed before whose rectangles it overlaps inside a cell (footprints_overlap()), each
## with those cells, for place()'s warnings.
static func claim(layout: MapLayout, frame: StringName, id: StringName, centre: Vector2, half: Vector2, level: int) -> Dictionary[StringName, Array]:
	if not layout.claimed.cells.has(frame):
		layout.claimed.cells[frame] = {}
	if not layout.claimed.rects.has(frame):
		layout.claimed.rects[frame] = []
	var rect := Rect2(centre - half, half * 2.0)
	(layout.claimed.rects[frame] as Array).append({"space": id, "rect": rect, "level": level})
	var covered_claims: Dictionary[StringName, Array] = {}
	for y: int in range(floori(centre.y - half.y + 0.5), ceili(centre.y + half.y - 0.5) + 1):
		for x: int in range(floori(centre.x - half.x + 0.5), ceili(centre.x + half.x - 0.5) + 1):
			var cell := Vector3i(x, y, level)
			var before: Variant = (layout.claimed.cells[frame] as Dictionary).get(cell)
			if before != null and StringName(str(before)) != id and footprints_overlap(layout, StringName(str(before)), cell, rect):
				if not covered_claims.has(StringName(str(before))):
					covered_claims[StringName(str(before))] = []
				(covered_claims[StringName(str(before))] as Array).append(cell)
			(layout.claimed.cells[frame] as Dictionary)[cell] = id
			touch(layout, frame, cell, id)
	return covered_claims

## The footprints' rectangles of a frame (claim()), in the order they were claimed, each {"space", "rect", "level"}.
## The array is the layout's own: read it, never change it.
static func claim_rects(layout: MapLayout, frame: StringName) -> Array:
	return layout.claimed.rects.get(frame, [])

## Whether a footprint placed before, that of `other`, and the rectangle `rect` (in cells of the frame,
## round the cells' middles) overlap inside `cell` rather than meet there: a hand's footprint over a cell
## another's took. A space standing in its own rooms' cells (place_in_own_cells()) takes those whole.
static func footprints_overlap(layout: MapLayout, other: StringName, cell: Vector3i, rect: Rect2) -> bool:
	var square := Rect2(Vector2(cell.x - 0.5, cell.y - 0.5), Vector2.ONE)
	var theirs: Rect2 = square
	var record: Dictionary = layout.frames.spaces.get(other, {})
	if not record.has("cells") and layout.rooms.has(str((record.get("front", {}) as Dictionary).get("room", ""))):
		var fit: Dictionary = record["front_fit"]
		var half: Vector2 = (fit["size"] as Vector2) * 0.5
		theirs = Rect2((fit["at"] as Vector2) - half, half * 2.0)
	var shared: Rect2 = rect.intersection(theirs).intersection(square)
	return shared.get_area() > 0.001

## The rule that found a space, or "hand" for one only a hand names.
static func record_rule(record: Dictionary) -> String:
	var found: Dictionary = record.get("found", {})
	if not found.is_empty():
		return str(found.get("rule", ""))
	return str(record["rule"]) if not str(record["rule"]).is_empty() else "hand"
