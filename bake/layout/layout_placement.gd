class_name LayoutPlacement
extends RefCounted

# How the local spaces are placed, moved out of MapLayout (docs/current/architecture.md, "Split files"): each space's own layout (lay_out(), lay_out_perch()), what it is (describe()), where it stands in its
# parent and how it is drawn there (place(), place_in_own_cells()), the order the spaces are placed in
# (place_spaces(), placing_order()) and how high each stands (stand_spaces(), stand()). MapLayout holds the state
# (_spaces, places.local, _frame_cells, _order, _chain, _fronts_from, _children ...) and the small questions that read it
# (frame_of(), cell_of(), rect_of(), cell_free(), in_miniature() ...), and keeps realise() and seat_vertical(), the
# passes LayoutPipeline orders; everything here is a static function given the layout, keeping nothing between
# calls, run on whichever thread lays the layout out, as before.

## Places every space in placing_order(): what it is (describe()), where it stands on its front room's level
## and how it is drawn (place()), the spaces entered from each room and drawn in each frame; then stands
## each on its floor (stand_spaces()), and the models at portals' other ways in (place_side_doors()).
static func place_spaces(layout: MapLayout) -> void:
	layout.frames.order = placing_order(layout)
	layout.fit_answers.clear()
	for id: StringName in layout.frames.order:
		var record: Dictionary = layout.frames.spaces[id]
		describe(layout, record)
		place(layout, record)
		legend_placed(record)
		take_kind(record, str(record.get("display", "")))   # placed: a forest's way in only for a portal (SpaceKind's forest rung)
		var from: String = str(layout.front_way(id).get("room", ""))
		if not from.is_empty():
			if not layout.frames.fronts_from.has(from):
				layout.frames.fronts_from[from] = []
			(layout.frames.fronts_from[from] as Array).append(id)
			if record["display"] != "hidden":
				if not layout.frames.children.has(record["parent"]):
					layout.frames.children[record["parent"]] = []
				(layout.frames.children[record["parent"]] as Array).append(id)
	for frame: StringName in layout.frames.children:
		(layout.frames.children[frame] as Array).sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	stand_spaces(layout, Callable())
	SpaceEntries.place_side_doors(layout)
	# The miniatures' rooms as rectangles of the frames they are entered from, now that every space stands
	# where it is drawn. A position a hand gave a room of a miniature is read in the miniature's own frame, as
	# before (lay_out()); one given in the frame it is drawn in does not hold, as before.
	layout.realise()

## The order the spaces are placed in, which is the order they meet each other's footprints in: outermost
## first, since a space nested in another is fitted in that one's frame; then, among the spaces of one
## depth, those whose footprint a hand stated (footprint_stated()), which are not fitted and take their
## cells, so that the rest are fitted round them; then the spaces of more rooms before those of fewer,
## which have more ways to fit; and the id only to settle a tie. Placed by id alone, `cave:` took the free
## cells `house:` wanted and `patch:` those `village:` wanted, and renaming a space moved its neighbours.
static func placing_order(layout: MapLayout) -> Array[StringName]:
	var depths: Dictionary[StringName, int] = {}
	var stated: Dictionary[StringName, bool] = {}
	var rooms: Dictionary[StringName, int] = {}
	for id: StringName in layout.frames.spaces:
		depths[id] = SpaceNesting.depth_of(layout, id)
		stated[id] = footprint_stated(layout.frames.spaces[id]["entry"])
		rooms[id] = (layout.frames.spaces[id]["members"] as Array).size()
	var order: Array[StringName] = []
	order.assign(layout.frames.spaces.keys())
	order.sort_custom(func(a: StringName, b: StringName) -> bool:
		if depths[a] != depths[b]:
			return depths[a] < depths[b]
		if stated[a] != stated[b]:
			return stated[a]
		if rooms[a] != rooms[b]:
			return rooms[a] > rooms[b]
		# By the spaces' stored numbers (FEAT.106), minted in the order the ids settled it before.
		return SpaceSchema.precedes(layout, str(a), str(b)))
	return order

## The rooms a space's local layout, its box and so its fit count (lay_out()): the rooms it holds, or, where its entry
## says `"layout": "named"` (OverlaySchema.LAYOUT_NAMED), the rooms another space took from it too: every room it names
## that a space outside it holds, and those held by the spaces nested in it that its `taken_by` names. A space that gave
## rooms to another is otherwise stacked, boxed and fitted anew by the rooms left, and these stand elsewhere though
## nobody moved them: the Trollshaws' caves moved 60 units when the Troll Warrens' rooms left their space for one of
## their own (tools/pandora_place.py, `place.leaves`). The rooms the other spaces nested in it hold are not counted,
## as they are not without the taker: Tharbad's Inner Yard and its Warehouse, which spaces of their own hold in the
## town, widened the town's box by two cells west and one south, and the town stood a cell east at 1/30 for 1/28 when
## the dungeons' space took its rooms (FIX.60).
static func counted_rooms(layout: MapLayout, record: Dictionary) -> Array[String]:
	var counted: Array[String] = []
	var entry: Dictionary = record["entry"]
	if str(entry.get("layout", "")) != OverlaySchema.LAYOUT_NAMED:
		counted.assign(record["members"])
		return counted
	var takers: Dictionary[StringName, bool] = {}
	for id: Variant in entry.get("taken_by", []):
		takers[StringName(str(id))] = true
	var held: Dictionary[String, bool] = {}
	for room: String in record["members"]:
		held[room] = true
	# Who holds each room it names and does not hold: read from the spaces' members, settled before any layout
	# (space_of() is filled as the spaces are laid out, so not yet for all of them).
	var away: Dictionary[String, StringName] = {}
	for room: String in record["claimed"]:
		if not held.has(room):
			away[room] = MapLayout.WORLD
	if not away.is_empty():
		for id: StringName in layout.frames.spaces:
			if id == record["id"]:
				continue
			for room: String in (layout.frames.spaces[id] as Dictionary).get("members", []):
				if away.has(room):
					away[room] = id
	for room: String in record["claimed"]:
		if held.has(room) or takers.has(away[room]) or not nested_in(layout, away[room], record["id"]):
			counted.append(room)
	return counted

## Whether the space `inner` stands inside `outer`, at any depth (by the spaces' parents, settled before any layout).
static func nested_in(layout: MapLayout, inner: StringName, outer: StringName) -> bool:
	var seen: Dictionary[StringName, bool] = {}
	var up: StringName = inner
	while up != MapLayout.WORLD and not seen.has(up) and layout.frames.spaces.has(up):
		seen[up] = true
		up = StringName(str((layout.frames.spaces[up] as Dictionary).get("parent", MapLayout.WORLD)))
		if up == outer:
			return true
	return false

## Whether a hand stated where a space's footprint stands or how large it is, or that it stands in its own
## rooms' cells (place_in_own_cells()): a footprint that is not fitted to the free cells round its front room.
static func footprint_stated(entry: Dictionary) -> bool:
	var said: Dictionary = SpaceSchema.said_fit(entry)
	return said.has("cell_at") or said.has("size") or bool(said.get("own", false))

## What a hand stated of its front Portal (SpaceSchema.said_fit()) as place() reads it: its absolute centre made `at`,
## in room units from the middle of the room outside, `front room`, where the layout has that room (else no `at`); `size`
## in room units, `facing` and `own` as said. {} where it states none.
static func stated_fit(layout: MapLayout, entry: Dictionary, front_room: String) -> Dictionary:
	var stated: Dictionary = SpaceSchema.said_fit(entry)
	if not stated.has("cell_at"):
		return stated
	var at: Array = stated["cell_at"]
	stated.erase("cell_at")
	# A layer of schema 3 that says where it stands round the room outside (SpaceSchema.OFFSET) says where it stands now.
	if stated.has("at"):
		return stated
	if layout.rooms.has(front_room):
		var centre: Vector2 = layout.centre_of(front_room)
		stated["at"] = [(float(at[0]) - float(centre.x)) * Grid.SIZE, (float(at[1]) - float(centre.y)) * Grid.SIZE]
	return stated

## A space's footprint with a hand's over it: `found` is where the layout would stand it, {"at": Vector2,
## "size": Vector2, "facing": float}, and each of the three that the hand's fit `stated` (stated_fit()) states replaces
## the layout's. `by_hand` says whether the hand states a fit at all.
static func hand_footprint(stated: Dictionary, found: Dictionary) -> Dictionary:
	var result: Dictionary = found.duplicate()
	if stated.has("at"):
		result["at"] = Vector2(float(stated["at"][0]), float(stated["at"][1]))
	if stated.has("size"):
		result["size"] = Vector2(float(stated["size"][0]), float(stated["size"][1]))
	if stated.has("facing"):
		result["facing"] = float(stated["facing"])
	result["by_hand"] = not stated.is_empty()
	return result

## Whether a footprint (`at`, `size` in room units round the front room's middle where `round_middle`, else round its
## cell's) takes the cell across `side` of `front_room` while a room standing there is the front room's way up (its
## `up` leads there, or that room's `down` leads back): the side is then a face rising to that room (place()).
static func face_taken(layout: MapLayout, front_room: String, side: int, at: Vector2, size: Vector2, round_middle: bool) -> bool:
	if side < 0 or size.x <= 0.0 or size.y <= 0.0:
		return false
	var front_cell: Vector3i = layout.cell_of(front_room)
	var across: Vector3i = front_cell + Grid.OFFSETS[side]
	var climbed: bool = false
	for room: Variant in layout.rooms_at(layout.frame_of(front_room), across):
		var id: String = str(room)
		if id != front_room and (id in ExitRule.of_room(layout.rooms, front_room, "up") or front_room in ExitRule.of_room(layout.rooms, id, "down")):
			climbed = true
	if not climbed:
		return false
	var base: Vector2 = layout.centre_of(front_room) if round_middle else Vector2(front_cell.x, front_cell.y)
	var middle: Vector2 = base + at / Grid.SIZE
	var half: Vector2 = size / Grid.SIZE * 0.5
	var cell := Rect2(Vector2(across.x, across.y) - Vector2(0.5, 0.5), Vector2.ONE)
	return Rect2(middle - half, half * 2.0).grow(-0.01).intersects(cell)

## The front Portal's fit as place() found it (record["front_fit"], what SpaceEntries.list_portals() gives the front
## Portal): `at` its rectangle's middle and `size` in cells of the parent's frame, `facing` a bearing, and `toward` the
## point of the outside room it was measured from (its cell's middle for a rectangle fitted to the free cells round it,
## its rectangle's middle for one a hand placed, one inside the room and one at its stairwell), in room units from the
## rectangle's middle: where the way in stands along a model's front (PortalIcon.front_aside()). Worked out from the
## placer's own numbers -- `origin` that point, `at` and `size` in room units round it -- as they always were.
static func put_fit(record: Dictionary, origin: Vector2, at: Vector2, size: Vector2, facing: float) -> void:
	record["front_fit"] = {"at": origin + at / Grid.SIZE, "size": size / Grid.SIZE, "facing": facing, "toward": -at}

## A fit to draw a model on that stands at `at` round the middle of the room it is entered from, `size` and `at` in
## room units (a side door's, a stair head's: LocalSpaceRoot.configure_portal()), in front_fit's terms but its `at`,
## which only the layout's own fits have.
static func spot_fit(at: Vector2, size: Vector2, facing: float) -> Dictionary:
	return {"size": size / Grid.SIZE, "facing": facing, "toward": -at}

## The size of a record's front fit (put_fit(), spot_fit()) in room units, `missing` where it has none.
static func fit_units(record: Dictionary, missing: Vector2) -> Vector2:
	var fit: Variant = record.get("front_fit")
	return ((fit as Dictionary)["size"] as Vector2) * Grid.SIZE if fit is Dictionary and (fit as Dictionary).has("size") else missing

## A record's front fit (put_fit()) as place() measured it: {"at", "size"} in room units round the point of the outside
## room it was measured from (its `toward` turned back), and "facing"; `missing` the size where it has none. The editor's
## steps on the front Portal work in these (OpsPortals.footprint_now()).
static func fit_in_units(record: Dictionary, missing: Vector2 = Vector2.ONE * Grid.SIZE) -> Dictionary:
	var fit: Dictionary = record.get("front_fit", {}) if record.get("front_fit") is Dictionary else {}
	return {"at": -(fit.get("toward", Vector2.ZERO) as Vector2), "size": fit_units(record, missing), "facing": fit_facing(record)}

## The bearing a record's front fit faces (put_fit()), 0 where it has none.
static func fit_facing(record: Dictionary) -> float:
	var fit: Variant = record.get("front_fit")
	return float((fit as Dictionary).get("facing", 0.0)) if fit is Dictionary else 0.0

## Stands every space on the floor it has now, in the order they were placed, and places each frame in
## the world through the frames between (chain_of()). place() worked out where a space stands on its
## front room's level; this says how high: on the land its footprint takes, or on its front room's floor --
## the land under that room and its raising (floor_of()) -- and, for one standing inside its front room
## in a frame the window draws as its own, on that room's ground at its spot. `ground` says how high that
## is, as (room, spot east and north of the room's middle in room units) -> height off the room's floor,
## the ground LocalSpaceRoot used to add to the transform itself; without it the spot is level. Done by
## apply_spaces() before the raised rooms are known, and by apply_elevation() once they are, so that
## every transform, footprint centre and land stands on the floor the rooms are drawn on.
static func stand_spaces(layout: MapLayout, ground: Callable) -> void:
	layout.frames.chain.clear()
	layout.frames.chain[MapLayout.WORLD] = Transform3D.IDENTITY
	for id: StringName in layout.frames.order:
		var record: Dictionary = layout.frames.spaces[id]
		stand(layout, record, ground)
		layout.frames.chain[id] = layout.chain_of(record["parent"]) * (record["transform"] as Transform3D)

## Stands one space on its floor (stand_spaces()): its `land`, the ground at its spot inside its front room
## room (`relief`), its transforms and its footprint's centre, lifted from where place() stood it on its
## front room's level (`level`). A space with no way in keeps the identity.
static func stand(layout: MapLayout, record: Dictionary, ground: Callable) -> void:
	var level: Dictionary = record.get("level", {})
	if level.is_empty():
		return
	var front_room: String = str(layout.front_way(record["id"]).get("room", ""))
	# The ground it stands on is the bake's (heights.json `level` of its rooms, LayoutLand.space_level(), FIX.366): the front room's
	# floor, the land under its cells. A space nested in a miniature stands on its parent's ground and adds nothing.
	var land: float = 0.0
	if record["parent"] == MapLayout.WORLD:
		var baked: float = LayoutLand.space_level(layout.ground, record["id"])
		land = baked if not is_nan(baked) else SpaceGround.unbaked(layout, record, front_room)
	elif not layout.miniature_space(record["parent"]):
		# Inside a town's frame (an instance) a building stands on the floor of the street its door opens onto: the
		# front room's floor in that frame, hand or solved, not the frame's level.
		land = layout.ground.room_floor(front_room)
	var relief: float = 0.0
	# A miniature's rooms' floors are level: a space standing inside one of its rooms stands on that floor.
	if bool(level["on_ground"]) and ground.is_valid() and not layout.miniature_space(record["parent"]):
		relief = float(ground.call(front_room, -((record["front_fit"] as Dictionary)["toward"] as Vector2)))
	record["land"] = land
	record["relief"] = relief
	var lift := Transform3D(Basis.IDENTITY, Vector3.UP * (land + relief))
	record["transform"] = lift * (level["transform"] as Transform3D)
	record["placement"] = lift * (level["placement"] as Transform3D)
	record["footprint_centre"] = (level["centre"] as Vector3) + Vector3.UP * (land + relief)

## The local layout of one space (docs/current/map-layout.md, "The layout of one map"): the rooms joined by
## exits along the ground are a storey, storey 0 -- the largest storey with a room on the MMapper level its frame's
## numbers say (`frame.base`, frame_numbers()) -- stays at its MMapper cells, and each
## storey an up or down exit reaches is placed so that the room it leads to stands directly over or
## under the room it leaves from. A storey that would share a cell with one already placed, or whose
## ways up and down disagree with where the storeys they reach stand, keeps the level its ways give it
## (storey_level(); the nearest free one) at its MMapper cells across, and the reason and that level
## are kept. A storey no way inside reaches stands at its MMapper cells, and is kept too.
static func lay_out(layout: MapLayout, record: Dictionary) -> void:
	var members: Array[String] = []
	members.assign(record["members"])
	# The rooms the stacking and the box count: the members, and with `"layout": "named"` the rooms the space names
	# that another holds as well (counted_rooms()). Those take their cells in the stacking and widen the box, and
	# are no rooms of the frame: no cell of it holds them, and a storey of theirs alone is no fallback of it.
	var counted: Array[String] = counted_rooms(layout, record)
	record["open"] = perch(record)
	if bool(record["open"]):
		lay_out_perch(layout, record, members)
		return
	var own: Dictionary[String, bool] = {}
	for room: String in counted:
		own[room] = true
	# Storeys: joined along the ground, either way.
	var level_links: Dictionary[String, Array] = {}
	var ways: Array[Array] = []
	for room: String in counted:
		var exits: Dictionary = layout.rooms[room]["exits"]
		for direction: String in exits:
			var entry: Dictionary = exits[direction]
			if not (entry["flags"] as Array).has("EXIT"):
				continue
			# The exit's targets, read in place: own rooms are rooms of the map.
			for target: String in entry["outgoing"]:
				if not own.has(target) or target == room:
					continue
				if direction in MapLayout.HORIZONTAL:
					if not level_links.has(room): level_links[room] = []
					if not level_links.has(target): level_links[target] = []
					(level_links[room] as Array).append(target)
					(level_links[target] as Array).append(room)
				elif direction == "up" or direction == "down":
					ways.append([room, target, 1 if direction == "up" else -1])
	var storey_of: Dictionary[String, int] = {}
	var storeys: Array[Array] = []
	for room: String in counted:
		if storey_of.has(room):
			continue
		var index: int = storeys.size()
		var group: Array[String] = [room]
		storey_of[room] = index
		var head: int = 0
		while head < group.size():
			if level_links.has(group[head]):
				for other: String in level_links[group[head]]:
					if not storey_of.has(other):
						storey_of[other] = index
						group.append(other)
			head += 1
		storeys.append(group)
	# Storey 0 first, the others in the order their first rooms come: the frame's numbers say which (base_storey()), no
	# room of it does. With none on the frame's level, every storey stands as one no way joins.
	var first: int = base_storey(layout, storeys, record["frame"]["base"])
	if first > 0:
		var moved: Array = storeys.pop_at(first)
		storeys.push_front(moved)
		for index: int in range(storeys.size()):
			for room: String in storeys[index]:
				storey_of[room] = index
	# The ways between storeys, by storey, each as [from, to, rise]; a way within a storey is a ramp
	# and joins nothing.
	var joins: Dictionary[int, Array] = {}
	for way: Array in ways:
		var low: int = storey_of[str(way[0])]
		var high: int = storey_of[str(way[1])]
		if low == high:
			continue
		for index: int in [low, high]:
			if not joins.has(index): joins[index] = []
			(joins[index] as Array).append(way)
	var cells: Dictionary[String, Vector3i] = {}
	var taken: Dictionary[Vector3i, String] = {}
	var placed: Dictionary[int, bool] = {}
	var fallbacks: Array[Dictionary] = []
	var put := func(index: int, offset: Vector3i) -> void:
		placed[index] = true
		for room: String in storeys[index]:
			var cell: Vector3i = layout.mmapper_cell(room) + offset
			cells[room] = cell
			if not taken.has(cell):
				taken[cell] = room
	# From a storey in place, the storeys ways up or down join to it, stacked over or under it where they fit and
	# beside the rest where they do not, and on from each.
	var stack_from := func(start: int) -> void:
		var queue: Array[int] = [start]
		var head: int = 0
		while head < queue.size():
			var here: int = queue[head]
			head += 1
			if not joins.has(here):
				continue
			for way: Array in joins[here]:
				var from: String = way[0]
				var to: String = way[1]
				var rise: int = way[2]
				var next: int = storey_of[to] if storey_of[from] == here else storey_of[from]
				if placed.has(next):
					continue
				var offset: Vector3i
				if storey_of[from] == here:
					offset = cells[from] + Vector3i(0, 0, rise) - layout.mmapper_cell(to)
				else:
					offset = cells[to] - Vector3i(0, 0, rise) - layout.mmapper_cell(from)
				var reason: String = Storeys.storey_misfit(layout, storeys[next], offset, taken, cells, joins.get(next, []))
				if reason.is_empty():
					put.call(next, offset)
				else:
					# It keeps the level its ways give it, the nearest free one to it, and gives up standing over or
					# under: MMapper's cells across, the ways' lines draw the stairs (Moria's storeys, TODO 1.18).
					var fallback: Vector3i = Storeys.free_offset(layout, storeys[next], taken,
						Storeys.storey_level(layout, storeys[next], cells, joins.get(next, []), offset.z),
						Storeys.storey_bounds(layout, storeys[next], cells, joins.get(next, [])))
					put.call(next, fallback)
					fallbacks.append({"rooms": (storeys[next] as Array).duplicate(), "reason": reason, "level": fallback.z})
				queue.append(next)
	if first >= 0:
		put.call(0, Vector3i.ZERO)
		stack_from.call(0)
	# A storey no way inside the space joins to the entrance's stands beside the rest, and the storeys joined to
	# it are stacked on it as on the entrance's: Fornost's castle towers stood flat beside it (TODO 1.18).
	for index: int in range(storeys.size()):
		if placed.has(index):
			continue
		put.call(index, Storeys.free_offset(layout, storeys[index], taken))
		fallbacks.append({"rooms": (storeys[index] as Array).duplicate(),
			"reason": "no way inside the space joins it to the entrance's storey"})
		stack_from.call(index)
	# Where a hand put a member, over the stacking: its final place in the frame, and its centre there. Its `local` where
	# that names this space (MapLayout.hand_local()), else its `position`; a `local` naming another space is stale.
	var exacts: Dictionary[String, Vector3] = {}
	for room: String in members:
		var hand: Dictionary = layout.hand_position(room)
		var local: Dictionary = layout.hand_local(room)
		if not local.is_empty():
			if local["frame"] == str(record["id"]):
				hand = local
			else:
				RoomPositions.note_stale(layout, room, local, RoomPositions.frame_reason(layout, str(local["frame"])), cells[room], record["id"])
		if hand.is_empty() or bool(hand["keep"]):
			continue
		if hand["frame"] != str(record["id"]):
			RoomPositions.note_stale(layout, room, hand, RoomPositions.frame_reason(layout, str(hand["frame"])), cells[room], record["id"])
			continue
		# The hand wins over a stacking that moved since it was made: noted, and applied (TODO 2.22).
		if hand["was"] != null and hand["was"] != cells[room]:
			layout.places.base_moved.append(RoomPositions.stale_entry(layout, room, hand, "moved_by_map", cells[room], record["id"]))
		if (hand["exact"] as Vector3).is_equal_approx(Vector3(cells[room])):
			continue
		layout.places.stacked[room] = cells[room]
		layout.places.moved[room] = {"by": "hand", "rule": "", "evidence": "put here by hand", "from": cells[room], "anchor": ""}
		exacts[room] = hand["exact"]
		cells[room] = hand["at"]
	var frame_cells: Dictionary[Vector3i, Array] = {}
	var low := Vector3i(1 << 30, 1 << 30, 1 << 30)
	var high := -low
	for room: String in members:
		# Its rectangle (take_hand_rect()): centred where a hand put it, as wide as a hand sized it; entered in
		# every cell of the frame it overlaps, its own first.
		var cell: Vector3i = RoomPositions.take_hand_rect(layout, room, record["id"], cells[room], exacts.get(room))
		cells[room] = cell
		layout.places.local[room] = cell
		for part: Vector3i in layout.cells_under(room):
			if not frame_cells.has(part):
				frame_cells[part] = []
			(frame_cells[part] as Array).append(room)
			low = low.min(part)
			high = high.max(part)
	if counted.size() != members.size():
		var held: Dictionary[String, bool] = {}
		for room: String in members:
			held[room] = true
		for room: String in counted:
			if not held.has(room):
				low = low.min(cells[room])
				high = high.max(cells[room])
		fallbacks = fallbacks.filter(func(row: Dictionary) -> bool:
			return (row["rooms"] as Array).any(func(room: String) -> bool: return held.has(room)))
	SpaceNesting.warn_shared_cells(layout, record["id"], frame_cells)
	layout.frames.cells[record["id"]] = frame_cells
	record["fallbacks"] = fallbacks
	record["box"] = {"low": low, "high": high}
	# The level of its frame its main way comes in at (MapLayout.front_way()): what the front Portal's placement stands
	# on its outside room's level (place(), Storeys.place_vertical()), and what its storeys are counted from as drawn.
	var front_to: String = str(layout.front_way(record["id"]).get("to", ""))
	record["front_level"] = cells[front_to].z if cells.has(front_to) and members.has(front_to) else (record["frame"]["base"] as Vector3i).z
	record["storeys"] = storeys.size()

## Which of `storeys` (each a list of rooms joined along the ground) is storey 0, by the frame's `base` (frame_numbers(),
## an MMapper cell, no room): the storey with a room on that cell, the largest where several have; where none has, the
## storey with a room nearest it on its level, then the larger, then the one holding the lower MMapper cell; -1 where
## no storey has a room on that level.
static func base_storey(layout: MapLayout, storeys: Array[Array], base: Vector3i) -> int:
	var best: int = -1
	var best_rank: Array = []
	for index: int in range(storeys.size()):
		var nearest: float = INF
		var low := Vector3i.MAX
		for room: String in storeys[index]:
			var cell: Vector3i = layout.mmapper_cell(room)
			if cell.z == base.z:
				nearest = minf(nearest, Vector2(cell.x - base.x, cell.y - base.y).length())
			if cell < low:
				low = cell
		if nearest == INF:
			continue
		# Smaller is better, field by field: the distance, the size (negated), the lowest cell.
		var rank: Array = [nearest, -(storeys[index] as Array).size(), low]
		if best < 0 or rank_before(rank, best_rank):
			best = index
			best_rank = rank
	return best

static func rank_before(a: Array, b: Array) -> bool:
	for index: int in range(a.size()):
		if a[index] != b[index]:
			return a[index] < b[index]
	return false

## Whether a space is laid out as a perch and its foot (lay_out_perch()): only the rules make a space open (SpaceRules'
## perches; the overlay has no such field for a hand to write, MapOverlay.SPACE_FIELDS), and a perch a layer says
## stands over its foot (`"layout": "over"`) is stacked as any miniature's storeys are.
static func perch(record: Dictionary) -> bool:
	return bool((record.get("found", {}) as Dictionary).get("open", false)) \
		and str((record.get("entry", {}) as Dictionary).get("layout", "")) != OverlaySchema.LAYOUT_OVER

## The numbers a space's frame is laid out by (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 2.3, the user's decision A), no
## room: {"base": Vector3i}, the MMapper cell its storey 0 is chosen by (base_storey(); a perch's foot's cell,
## lay_out_perch()), and for a perch "toward", the way its row runs. A hand's stored `frame` where it has one (written
## when the space was made or its rooms changed, OpsMembership); else seeded from the room its records' way leads into,
## the migration identity of a space whose records store no frame yet (step 2; the rekey stores them, step 3).
static func frame_numbers(layout: MapLayout, record: Dictionary) -> Dictionary:
	var stored: Variant = (record.get("entry", {}) as Dictionary).get("frame")
	if stored is Dictionary and SpaceIds.valid_frame(stored):
		var frame: Dictionary = {"base": cell_from(stored["base"])}
		if perch(record):
			frame["toward"] = cell_from((stored as Dictionary).get("toward", [1, 0, 0]))
		return frame
	# The room the records' way leads into (SpaceEntries.resolve_entry()), where MMapper has it even once it left the
	# space; else the room the space is entered by now (settle_front()).
	var seed: String = str(record.get("frame_seed", ""))
	return seed_frame(layout, record, seed if layout.rooms.has(seed) else SpaceEntries.front_into(record))

static func cell_from(value: Array) -> Vector3i:
	return Vector3i(int(value[0]), int(value[1]), int(value[2]))

## The numbers a space's frame is seeded with, once, from the room `room` (a room of it; its first room where `room` is
## none of the map's): `base` that room's MMapper cell, and for a perch `toward`, from it to the first other room of the
## space as MMapper drew them, east, west, north or south.
static func seed_frame(layout: MapLayout, record: Dictionary, room: String) -> Dictionary:
	var members: Array = record.get("members", [])
	if not layout.rooms.has(room):
		if members.is_empty():
			return {"base": Vector3i.ZERO}
		room = str(members[0])
	var base: Vector3i = layout.mmapper_cell(room)
	if not perch(record):
		return {"base": base}
	var toward := Vector3i(1, 0, 0)
	for other: Variant in members:
		if str(other) == room:
			continue
		var offset: Vector3i = layout.mmapper_cell(str(other)) - base
		if absi(offset.y) > absi(offset.x):
			toward = Vector3i(0, 1 if offset.y > 0 else -1, 0)
		elif offset.x != 0:
			toward = Vector3i(1 if offset.x > 0 else -1, 0, 0)
		break
	return {"base": base, "toward": toward}

## A space's frame numbers (frame_numbers()) as a layer stores them (OverlaySchema `frame`).
static func stored_frame(frame: Dictionary) -> Dictionary:
	var base: Vector3i = frame.get("base", Vector3i.ZERO)
	var stored: Dictionary = {"base": [base.x, base.y, base.z]}
	if frame.has("toward"):
		var toward: Vector3i = frame["toward"]
		stored["toward"] = [toward.x, toward.y, toward.z]
	return stored

## An open space's layout -- a perch and its foot (SpaceRules): every room on the foot's storey, the
## foot where MMapper has it and the perch's rooms in a row beside it, towards where MMapper drew them, as the frame's
## numbers say (frame_numbers(): the foot's cell, `base`, and `toward`). The foot is the room on that cell; where none
## is, the row stands as it would beside it. MapElevation then raises a perch over its foot as it raises any room beside
## another that a way up or down joins, and the miniature draws both, one higher than the other.
static func lay_out_perch(layout: MapLayout, record: Dictionary, members: Array[String]) -> void:
	var frame: Dictionary = record["frame"]
	var base: Vector3i = frame["base"]
	var toward: Vector3i = frame.get("toward", Vector3i(1, 0, 0))
	var foot: String = ""
	for room: String in members:
		if layout.mmapper_cell(room) == base:
			foot = room
			break
	var others: Array[String] = []
	for room: String in members:
		if room != foot:
			others.append(room)
	var cells: Dictionary[String, Vector3i] = {}
	if not foot.is_empty():
		cells[foot] = base
	for index: int in range(others.size()):
		cells[others[index]] = base + toward * (index + 1)
	var frame_cells: Dictionary[Vector3i, Array] = {}
	var low := Vector3i(1 << 30, 1 << 30, 1 << 30)
	var high := -low
	for room: String in members:
		var cell: Vector3i = cells[room]
		layout.places.local[room] = cell
		frame_cells[cell] = [room]
		low = low.min(cell)
		high = high.max(cell)
	layout.frames.cells[record["id"]] = frame_cells
	record["fallbacks"] = []
	record["box"] = {"low": low, "high": high}
	record["front_level"] = base.z
	record["storeys"] = 1

## What a space is, from its rooms, where the overlay does not say: its name, its main terrain,
## what a portal of it is drawn as, and whether that is dark.
static func describe(layout: MapLayout, record: Dictionary) -> void:
	var entry: Dictionary = record["entry"]
	var names: Dictionary[String, int] = {}
	var terrains: Dictionary[String, int] = {}
	var levels: Dictionary[int, int] = {}
	var underground: int = 0
	var dark: bool = false
	for room: String in record["members"]:
		var name: String = str(layout.rooms[room].get("name", ""))
		names[name] = names.get(name, 0) + 1
		var fields: Dictionary = layout.rooms[room]["fields"]
		var terrain: String = str(fields["terrain"][0]) if fields.has("terrain") else "FIELD"
		terrains[terrain] = terrains.get(terrain, 0) + 1
		if terrain in ["TUNNEL", "CAVERN"]:
			underground += 1
		var level: int = layout.places.local[room].z
		levels[level] = levels.get(level, 0) + 1
		if fields.has("align") and str(fields["align"][0]) == "EVIL":
			dark = true
	record["name"] = str(entry.get("name", most_common(names)))
	record["terrain"] = most_common(terrains)
	var lowered: String = str(record["name"]).to_lower()
	record["dark"] = dark or "dark" in lowered or "black" in lowered
	var widest: int = 0
	for level: int in levels:
		widest = maxi(widest, levels[level])
	var members: int = (record["members"] as Array).size()
	# The rooms' guess (SpaceKind's rooms rung): a narrow stack of three levels a tower, mostly under the ground a cave, a dozen rooms
	# a gate, else a house.
	var icon: String = "house"
	if levels.size() >= 3 and widest <= 2:
		icon = "tower"
	elif underground * 2 > members:
		icon = "cave"
	elif members >= 12:
		icon = "gate"
	record["icon_guess"] = icon
	# What it is drawn as: the one kind of a place (SpaceKind.of(), FIX.797), stored by take_kind() alone; asked again once place()
	# has said how it is drawn (a legend's home, a hand's path, a hand's icon, a hand's settlement family, the rules', the rooms', a
	# forest's way in).
	var found: Dictionary = record.get("found", {})
	record["forest_way"] = false
	forest_entrance(layout, record, underground * 2 > members, take_kind(record, ""))
	# A model file a hand gave its outside, drawn instead of the icon's own shape (PortalIcon.build_model()).
	if entry.has("model"):
		record["model"] = str(entry["model"])
	else:
		record.erase("model")
	# How tall it stands at most (LocalSpaceRoot.build_shell()).
	if entry.has("model_height"):
		record["model_height"] = float(entry["model_height"])
	else:
		record.erase("model_height")
	# How much larger than its footprint it is drawn (LocalSpaceRoot.build_shell()).
	if entry.has("model_scale"):
		record["model_scale"] = float(entry["model_scale"])
	else:
		record.erase("model_scale")
	# Where it stands off the middle of its footprint, [x, z] in the place's own frame (LocalSpaceRoot.build_shell()).
	if entry.has("model_shift"):
		record["model_shift"] = Vector2(float(entry["model_shift"][0]), float(entry["model_shift"][1]))
	else:
		record.erase("model_shift")
	# How a hand's model meets the land: "cut", the land cut away under its footprint and the model sunk till its banks meet
	# the land round it (ModelFooting.seat(), FIX.308: Rivendell's valley).
	# A hand's `model_ruins` (the model in a ruin's ring) and `town_gate` (a town's main gate drawn great): PortalIcon.build().
	for key: String in ["footing", "model_rim", "model_ruins", "town_gate"]:
		if entry.has(key):
			record[key] = entry[key]
		else:
			record.erase(key)
	# A model a hand stands at the stairwell of a space entered by a way up or down (LocalSpaceRoot.configure()).
	if entry.has("stairwell_model"):
		record["stairwell_model"] = str(entry["stairwell_model"])
	else:
		record.erase("stairwell_model")
	# A hand that stands it on its front way's outside room's floor (its front Portal's `stands`: "room", place()'s
	# `floor_by`).
	if SpaceSchema.said_stands(entry):
		record["stands"] = "room"
	else:
		record.erase("stands")
	# A hand that wants nothing of the place drawn at its way in (its front Portal's `look`: "none",
	# LocalSpaceRoot.configure()), and a legend's home (door_only()), which is that and a door.
	if SpaceSchema.said_nothing_outside(entry) or door_only(record):
		record["outside"] = "none"
	else:
		record.erase("outside")
	# What a legend's home's door is (MapPresentation.local_boundary(), RoomSides): a garden's gate where its rooms' words
	# say a garden, a grove or a yard, else a house's door.
	if door_only(record):
		record["door_look"] = "garden" if forest_says(WordLists.rx("layout_placement.GARDEN_WORDS"), " . ".join(PackedStringArray((record["members"] as Array).map(
			func(room: Variant) -> String: return str((layout.rooms.get(str(room), {}) as Dictionary).get("name", ""))))).to_lower()) else "house"
	else:
		record.erase("door_look")
	# The other ways in a hand gave it beside its main way (its other Portals, SpaceSchema.said_ways();
	# SpaceEntries.place_side_doors()).
	var hand_ways: Array = SpaceSchema.said_ways(entry)
	if not hand_ways.is_empty():
		record["hand_ways"] = hand_ways
	else:
		record.erase("hand_ways")
	if found.has("dark"):
		record["dark"] = bool(found["dark"])
	if record["icon"] == "dark_tower":
		record["dark"] = true
	elif record["icon"] == "tower" and record["icon_by"] == "hand":
		# A hand that says "tower" over the rules' dark one wants it white.
		record["dark"] = false

## A legend's home (the user, 2026-10-18: "For legendhomes there will be just a door, no other representation for the
## actual instance. Just a door in that direction where the instance is and thats it"; then "add a whole new room or
## instance type if you can - legendhome"): a space whose `display` is "legendhome" (MapLayout.DISPLAYS), the one word
## that decides it. Inside it is an instance's frame of its own; outside nothing of it is drawn (`outside`: "none"), it
## takes no cell of its parent and keeps no footprint (place(), legend_placed()) -- but where the cell across its main way's
## side is free, the town's own roofed house stands there (legend_house(), the user, 2026-10-25) --, and each room it is entered from has a
## door in its side towards it (SpaceEntries.place_side_doors(), MapLayout.door_only()): the side's own door where the
## room has a wall, else a doorway standing free on the land, a garden's gate in a short hedge where its rooms' names say
## a garden (GARDEN_WORDS); a way up or down into it a small hatch at the stair (PortalIcon LEGEND_DOOR).
const LEGEND_HOME: String = "legendhome"
## The model a legend's home's way up or down shows at the stair (PortalIcon.build_hatch()): the space's internal icon,
## not a hand's (MapLayout.ICONS has it not).
const LEGEND_DOOR: String = SpaceKind.LEGEND_DOOR

## How wide and deep a legend's home's house stands, in cells (legend_house()): the whole free cell across the side of the
## room it is entered from, as a house of the town fills its cell (LegendHouse; the user, 2026-10-25: "I mean the normal
## city roofed houses").
const LEGEND_HOUSE: float = 1.0

## Whether a legend's home stands as the town's roofed house in the free cell across its front room's side (place(): the user,
## 2026-10-25, "Just one "house" icon would be fully enough"), its door still the room's side's (SpaceEntries
## .place_side_doors()); one with no free cell there, or entered by a way up or down, is a door or a hatch alone.
static func legend_house(record: Dictionary) -> bool:
	return door_only(record) and bool(record.get("legend_house", false))

static func door_only(record: Dictionary) -> bool:
	return str(record.get("display", "")) == LEGEND_HOME or SpaceSchema.said_display(record.get("entry", {})) == LEGEND_HOME

## What place() leaves of a legend's home's footprint: none (its size nought, `footprint_by` "none"), once its transforms
## are worked out from the spot it was given; and its display, the word, whatever a fit said.
static func legend_placed(record: Dictionary) -> void:
	if not door_only(record):
		return
	record["display"] = LEGEND_HOME
	record["display_by"] = "hand"
	# One with a house beside its way in (legend_house()) keeps the house's footprint; the house is the town's own
	# (LegendHouse, LocalSpaceRoot.configure()), no icon of the space's.
	if legend_house(record):
		record.erase("outside")
		return
	var fit: Dictionary = (record.get("front_fit", {}) as Dictionary).duplicate()
	fit["size"] = Vector2.ZERO
	record["front_fit"] = fit
	record["footprint_by"] = "none"
	record["inside"] = true

## The terrains of a space's own rooms that make it a place of the wood itself (a cottage the forest took, an avenue of
## willows, a bower), not a building standing in it; and of the room such a place may be entered from. A space under
## the ground takes a forest's way in only from a FOREST room.
const FOREST_GROUND: Array[String] = ["FOREST", "BRUSH"]
# The words of a space's rooms (their names, then their descriptions) that pick a forest way in's variant
# (forest_variant()).
# (the list: data/vocab/room_words.json, "layout_placement.WEB_WORDS")
# The words that keep a cave entered from a wood a stone mouth: its way in is in rock or a hill, not among roots.
# (the list: data/vocab/room_words.json, "layout_placement.STONE_WORDS")
# The words of a built place, in the space's name, or its entrance's name or description, that keep the icon its
# rooms gave it: an orcs' outpost behind a palisade is entered by its gate, not through a thicket.
# (the list: data/vocab/room_words.json, "layout_placement.BUILT_WORDS")
# The words that put the ruin of a building behind the thicket (PortalIcon.build_thicket()).
# (the list: data/vocab/room_words.json, "layout_placement.RUIN_WORDS")

## The one writer of a space record's icon (facts row space.kind): SpaceKind.of() asked with what the record knows -- the hand's
## line, the rules' stored space, the name, the rooms' guess (`icon_guess`, describe()), whether it is a legend's home (door_only()),
## a hand's path with no model, entered among the wood (`forest_way`, forest_entrance()) -- and `display`, how it is drawn ("" before
## place()). Stores `icon`, `icon_by`, `icon_rung`, `kind` and `icon_rooms` (the icon a forest's way in replaced); a space that is
## no forest's way in drops the forest's `variant` and `ruin`. Returns of()'s answer.
static func take_kind(record: Dictionary, display: String) -> Dictionary:
	var entry: Dictionary = record["entry"]
	var found: Dictionary = record.get("found", {})
	# An open-air instance -- a hand's space of the `path` family, or one whose kind a hand says is a path -- is a path marker
	# (the user, 2026-10-17, review 17: "this house as instance entrance makes no sense"; PortalIcon.build_trail()).
	var path: bool = not entry.has("model") and ((str(record.get("family", "")) == "path" and str(record.get("origin", "")) == "hand")
		or str(entry.get("kind", "")) == "path")
	var said: String = str(entry.get("kind", found.get("kind", "")))
	var kind_of: Dictionary = SpaceKind.of(record.get("hand", entry), found, str(record["name"]), str(record.get("icon_guess", "house")),
		{"legend": door_only(record), "path": path, "forest": bool(record.get("forest_way", false)), "display": display, "said": said})
	record["icon"] = str(kind_of["icon"])
	record["icon_by"] = str(kind_of["by"])
	record["icon_rung"] = str(kind_of["rung"])
	record["kind"] = str(kind_of["kind"])
	if str(kind_of["rung"]) == "forest":
		record["icon_rooms"] = str(kind_of["under"])
	else:
		record.erase("icon_rooms")
		if not (str(kind_of["rung"]) == "hand" and str(kind_of["icon"]) == "thicket"):
			record.erase("variant")
			record.erase("ruin")
	return kind_of

## A forest's way in (the user, 2026-10-18, MAPEDIT.63, of the Decomposed Cottage: "Needs some forest-instance type
## of entrance"): a space entered from a room of the wood (FOREST, or BRUSH for one of the wood's own rooms) across a
## side, whose rooms are the wood's own (FOREST_GROUND), or are under it with webs, roots or living wood in their words,
## is drawn as a "thicket" (PortalIcon.build_thicket()) in place of the house's door or the stone cave mouth its rooms
## or the rules guessed (SpaceKind's forest rung, which says which icons it replaces and that a hand's wins), with the
## variant its words pick (forest_variant()). Not a built place (BUILT_WORDS), nor a space entered by a way up or down
## (its stair's head or its shaft's rim); one drawn other than as a portal keeps its icon (take_kind() once placed). A
## hand's "thicket" takes its variant from the words all the same. `kind_of`: SpaceKind.of()'s answer without the wood.
## Sets the record's `forest_way` (asking take_kind() again where it is one), `variant` and `ruin` (whether a ruin's walls
## show behind it).
static func forest_entrance(layout: MapLayout, record: Dictionary, underground: bool, kind_of: Dictionary) -> void:
	record.erase("variant")
	record.erase("ruin")
	var hand_thicket: bool = str(kind_of["rung"]) == "hand" and str(kind_of["icon"]) == "thicket"
	var members: Array = record["members"]
	if not hand_thicket:
		var front: Dictionary = layout.front_way(record["id"])
		if str(kind_of["rung"]) in ["legend", "path"] or not SpaceKind.wood_takes(kind_of) or str(front.get("dir", "")) in MapLayout.VERTICAL:
			return
		var front_room: String = str(front.get("room", ""))
		if front_room.is_empty() or not layout.rooms.has(front_room):
			return
		if not layout.terrain_of(front_room) in (["FOREST"] if underground else FOREST_GROUND):
			return
		var entrance: String = str(front.get("to", ""))
		var built: String = RoomWords.normalize(RoomWords.SEAM.join(PackedStringArray([str(record.get("name", "")), space_words(layout, [entrance] if layout.rooms.has(entrance) else [])])))
		if forest_says(WordLists.rx("layout_placement.BUILT_WORDS"), built):
			return
	var names: PackedStringArray = []
	for room: Variant in members:
		names.append(str((layout.rooms.get(str(room), {}) as Dictionary).get("name", "")))
	var words: String = space_words(layout, members)
	var variant: String = forest_variant(str(record.get("terrain", "")), underground, words, " . ".join(names).to_lower())
	if variant.is_empty():
		if not hand_thicket:
			return
		variant = "thicket"
	if not hand_thicket:
		record["forest_way"] = true
		take_kind(record, "")
	record["variant"] = variant
	record["ruin"] = variant in ["thicket", "fallen_trunk"] and forest_says(WordLists.rx("layout_placement.RUIN_WORDS"), words)

## The variant of a forest's way in for a space whose rooms' main terrain is `terrain`, `underground` where most of them
## are TUNNEL or CAVERN, the names and descriptions of its rooms `words` and their names alone `names` (lower case): ""
## where it is no place of the wood (a building's rooms, a cave whose words put its way in among rock). What the rooms'
## names say comes first (an avenue of willows is willows whatever spiders its description mentions); then, under the ground:
## - web: a spider's lair, a web-hung opening between the trunks (cobwebs, webs, spiders);
## - bower: a dark bower of living wood (bower, arbour, living wood);
## - a stone mouth ("") where the words say rock, a hill, a cliff or a cave's mouth;
## - roots: a tunnel's mouth in the forest floor among roots (roots, beneath the forest); else "" (a stone mouth);
## and above it, only for rooms of the wood (FOREST_GROUND), the growth before the creatures:
## - bower; willows (an opening in the willows); fallen_trunk (a gap under a fallen trunk); web; else thicket (a gap in a thicket).
## First, above ground whatever the terrain: lean_to where the names say a shelter (SHELTER_WORDS, LeanTo; MAPEDIT.639/640).
static func forest_variant(terrain: String, underground: bool, words: String, names: String = "") -> String:
	if not underground and forest_says(WordLists.rx("layout_placement.SHELTER_WORDS"), names): return "lean_to"
	if not underground and not terrain in FOREST_GROUND:
		return ""
	var order: Array = [["web", WordLists.rx("layout_placement.WEB_WORDS")], ["bower", WordLists.rx("layout_placement.BOWER_WORDS")], ["roots", WordLists.rx("layout_placement.ROOT_WORDS")]] if underground \
		else [["bower", WordLists.rx("layout_placement.BOWER_WORDS")], ["willows", WordLists.rx("layout_placement.WILLOW_WORDS")], ["fallen_trunk", WordLists.rx("layout_placement.TRUNK_WORDS")], ["web", WordLists.rx("layout_placement.WEB_WORDS")]]
	for each: Array in order:
		if forest_says(each[1] as RegEx, names):
			return str(each[0])
	for each: Array in order:
		if underground and str(each[0]) == "roots" and forest_says(WordLists.rx("layout_placement.STONE_WORDS"), words):
			return ""
		if forest_says(each[1] as RegEx, words):
			return str(each[0])
	return "" if underground else "thicket"

## The names and descriptions of rooms `members`, lower case, one text.
static func space_words(layout: MapLayout, members: Array) -> String:
	var parts: PackedStringArray = []
	for room: Variant in members:
		var data: Dictionary = layout.rooms.get(str(room), {})
		parts.append(str(data.get("name", "")))
		var fields: Dictionary = data.get("fields", {})
		if fields.has("description") and not (fields["description"] as Array).is_empty():
			parts.append(str(fields["description"][0]))
	return " . ".join(parts).to_lower()

## Only the spaces entered from a wood ask. The list is WordLists' own RegEx, made at class load (the layout is laid out on
## whichever thread).
static func forest_says(pattern: RegEx, words: String) -> bool:
	return pattern.search(words) != null

static func most_common(counts: Dictionary) -> String:
	var best: String = ""
	var most: int = -1
	var keys: Array = counts.keys()
	keys.sort()
	for key: Variant in keys:
		if int(counts[key]) > most:
			best = str(key)
			most = int(counts[key])
	return best

## Where a space stands in its parent and how it is drawn there: the fit check, the footprint, the
## scale, the display and the transforms (docs/current/map-layout.md, "The layout of one map"). A space with no
## front room has no way in from anywhere and is hidden, drawn only from inside, at identity. The transforms
## are worked out standing on the front room's level (`level`); stand() lifts them onto the floor the space
## stands on, which is known only once the raised rooms are (apply_elevation()).
static func place(layout: MapLayout, record: Dictionary) -> void:
	var entry: Dictionary = record["entry"]
	# The front Portal's way (MapLayout.front_way()): the room outside it is taken from, its direction and the room inside.
	var front: Dictionary = layout.front_way(record["id"])
	var front_room: String = str(front["room"])
	record["fit"] = 0.0
	record["scale"] = 1.0
	record["inside"] = false
	record.erase("level")
	record.erase("cells")
	record.erase("legend_house")
	if front_room.is_empty():
		set_door(layout, record, -1)
		put_fit(record, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0)
		record["footprint_by"] = "none"
		record["footprint_centre"] = Vector3.INF
		record["display"] = SpaceSchema.said_display(entry) if SpaceSchema.says_display(entry) else "hidden"
		record["display_by"] = "hand" if SpaceSchema.says_display(entry) else "no way in"
		record["transform"] = Transform3D.IDENTITY
		record["placement"] = Transform3D.IDENTITY
		return
	if str(front["dir"]) in MapLayout.VERTICAL:
		Storeys.place_vertical(layout, record)
		return
	var fit: Dictionary = stated_fit(layout, entry, front_room)
	var side: int = MapLayout.HORIZONTAL.find(str(front["dir"]))
	var parent: StringName = record["parent"]
	var entrance: String = str(front["to"])
	# The entrance's side that faces the front room: its own way back, else the side towards it.
	var door: int = (side + 2) % 4
	for direction: String in MapLayout.HORIZONTAL:
		if front_room in ExitRule.of_room(layout.rooms, entrance, direction):
			door = MapLayout.HORIZONTAL.find(direction)
			break
	set_door(layout, record, door)
	var box: Dictionary = record["box"]
	var span: Vector3i = (box["high"] as Vector3i) - (box["low"] as Vector3i) + Vector3i.ONE
	var front_cell: Vector3i = layout.cell_of(front_room)
	var normal: Vector3i = Grid.OFFSETS[side]
	var tangent := Vector3i(absi(normal.y), absi(normal.x), 0)
	var facing_default: float = MapLayout.BEARINGS[(side + 2) % 4]
	if bool(fit.get("own", false)) and place_in_own_cells(layout, record, front):
		return
	# The fit check: the widest scale a rectangle of empty cells grown out from the front room's side
	# holds the space at, its door towards the front room. Cells the space's own rooms left empty are
	# empty; a room of the parent, or a footprint already standing, is not.
	var turned: bool = posmod(roundi((facing_default - MapLayout.BEARINGS[door]) / 90.0), 2) == 1
	var wide: float = float(span.y if turned else span.x)
	var deep: float = float(span.x if turned else span.y)
	var along: float = wide if normal.x == 0 else deep
	var depth: float = deep if normal.x == 0 else wide
	# How far each column of cells beside the front room is free, measured as it is needed and no further
	# than the space is deep, nor more columns either way than it is wide: a deeper or a wider
	# rectangle never holds it at a larger scale, and the smaller of two holding it alike is kept.
	var deepest: int = mini(layout.settings.fit_reach, ceili(depth - 0.0001))
	var widest: int = mini(layout.settings.fit_reach, ceili(along - 0.0001))
	var reach: Dictionary[int, int] = {}
	reach[0] = Storeys.column_reach(layout, parent, front_cell, normal, tangent, 0, deepest)
	var best_scale: float = 0.0
	var best: Array[int] = []
	var best_area: int = 0
	var best_free: int = 0
	# The answer found.json keeps for this space (R.4 landing 6), where it holds: the search is skipped, and the scale
	# worked out from the rectangle and its free depth as the search works it out.
	# A legend's home takes no cells of its parent (door_only()): nothing is searched or kept for it.
	var legend: bool = door_only(record)
	var stored: Array = [] if legend else stored_fit(layout, record, reach[0], widest, deepest)
	if stored.size() == 4:
		best.assign([stored[0], stored[1], stored[2]])
		best_free = stored[3]
		best_scale = minf(minf((best[0] + best[1] + 1) / along, best_free / depth), 1.0)
	var shallow_left: int = layout.settings.fit_reach if stored.is_empty() else 0
	for left: int in range(widest + 1 if stored.is_empty() and not legend else 0):
		if not reach.has(-left):
			reach[-left] = Storeys.column_reach(layout, parent, front_cell, normal, tangent, -left, deepest)
		shallow_left = mini(shallow_left, reach[-left])
		if shallow_left <= 0:
			break
		var shallow_right: int = layout.settings.fit_reach
		for right: int in range(widest + 1):
			if not reach.has(right):
				reach[right] = Storeys.column_reach(layout, parent, front_cell, normal, tangent, right, deepest)
			shallow_right = mini(shallow_right, reach[right])
			if shallow_right <= 0:
				break
			var free_depth: int = mini(shallow_left, shallow_right)
			var width: int = left + right + 1
			var scale: float = minf(minf(width / along, free_depth / depth), 1.0)
			var needed: int = clampi(ceili(scale * depth - 0.0001), 1, free_depth)
			var area: int = width * needed
			var better: bool = best.is_empty() or scale > best_scale + 0.0001 \
				or (absf(scale - best_scale) <= 0.0001 and (area < best_area \
					or (area == best_area and absi(right - left) < absi(best[1] - best[0]))))
			if better:
				best_scale = scale
				best.assign([left, right, needed])
				best_area = area
				best_free = free_depth
	record["fit"] = best_scale
	if not legend:
		layout.fit_answers[StringName(str(record["id"]))] = {"fit": [] if best.is_empty() else [best[0], best[1], best[2], best_free], "scale": best_scale}
	# The footprint: the rectangle the fit found where the space fits there, else the cell across
	# the front room's side where it is empty, else a spot inside the front room against that side.
	var at := Vector2.ZERO
	var size := Vector2.ZERO
	var by: String = ""
	if not best.is_empty() and best_scale >= layout.settings.miniature_floor:
		var middle: Vector2 = Vector2(normal.x, normal.y) * (1.0 + best[2]) / 2.0 \
			+ Vector2(tangent.x, tangent.y) * (best[1] - best[0]) / 2.0
		at = middle * Grid.SIZE
		var width_units: float = (best[0] + best[1] + 1) * Grid.SIZE
		var depth_units: float = best[2] * Grid.SIZE
		size = Vector2(width_units, depth_units) if normal.x == 0 else Vector2(depth_units, width_units)
		by = "fit"
	elif reach[0] >= 1:
		at = Vector2(normal.x, normal.y) * Grid.SIZE
		size = Vector2.ONE * Grid.SIZE
		by = "across"
	else:
		at = Vector2(normal.x, normal.y) * (Grid.SIZE * 0.5 - layout.settings.inside_spot * 0.5)
		size = Vector2.ONE * layout.settings.inside_spot
		by = "inside"
	var stated: Dictionary = hand_footprint(fit, {"at": at, "size": size, "facing": facing_default})
	at = stated["at"]
	size = stated["size"]
	var facing: float = stated["facing"]
	if bool(stated["by_hand"]):
		by = "hand"
	# A way in at a face (MAPEDIT.90 round 2, the user at Treacherous Cliff 8988: "The up and instance here fail"): where
	# the room across the front room's side is the one the front room climbs up to, that side is a face rising to it,
	# and the way in is a mouth set in the face at the front room's floor (ModelFooting: INTO_FACE) -- a spot inside the
	# front room against that side -- never a model standing on the higher room's own cell, whoever stated it.
	if not door_only(record) and face_taken(layout, front_room, side, at, size, fit.has("at")):
		at = Vector2(normal.x, normal.y) * (Grid.SIZE * 0.5 - layout.settings.inside_spot * 0.5)
		size = Vector2.ONE * layout.settings.inside_spot
		by = "inside"
	# A legend's home (the user, 2026-10-25: "just doors looks dull, when there IS place for the houses ... Just one "house"
	# icon would be fully enough. It may still be an instance. Also the same applies to rivendell."): where the cell across
	# its front room's side is free, the town's own roofed house stands in it, its door the room's (legend_house(), LegendHouse);
	# else it takes no ground beside its front room: a spot of a unit inside the room at its side, which claims no cell.
	record.erase("legend_house")
	if door_only(record):
		var house: Vector2 = Vector2(normal.x, normal.y) * (Grid.SIZE * (0.5 + LEGEND_HOUSE * 0.5))
		var house_size: Vector2 = Vector2.ONE * (Grid.SIZE * LEGEND_HOUSE)
		# Not in a miniature's frame, whose rooms are drawn as rectangles of the frame round it (realise()): a house among
		# them would stand in nobody's cell.
		var in_miniature: bool = parent != MapLayout.WORLD and str((layout.frames.spaces.get(parent, {}) as Dictionary).get("display", "")) == "miniature"
		if reach[0] >= 1 and not in_miniature and not bool(stated["by_hand"]) and not face_taken(layout, front_room, side, house, house_size, false):
			at = house
			size = house_size
			by = "house"
			record["legend_house"] = true
		else:
			at = Vector2(normal.x, normal.y) * (Grid.SIZE * 0.5 - 0.5)
			size = Vector2.ONE
			by = "door"
	record["footprint_by"] = by
	record["inside"] = absf(at.x) < Grid.SIZE * 0.5 and absf(at.y) < Grid.SIZE * 0.5
	# Where the footprint is measured from, in cells of the parent (put_fit()): the front room's cell
	# for one fitted to the free cells round it, and the middle of the front room's rectangle for one a hand placed
	# or one standing inside the room, so that a room moved a quarter of a cell carries them a quarter with it,
	# not a whole cell as its middle's cell changes (White Square, 2420: R3).
	var stated_at: bool = fit.has("at")
	var origin := Vector2(front_cell.x, front_cell.y)
	if stated_at or bool(record["inside"]):
		origin = layout.centre_of(front_room)
	# The scale the footprint holds the space at, turned the way it faces.
	var rotation: float = facing - MapLayout.BEARINGS[door]
	var quarter: bool = posmod(roundi(rotation / 90.0), 2) == 1
	var east_span: float = float(span.y if quarter else span.x)
	var north_span: float = float(span.x if quarter else span.y)
	var scale: float = minf(minf(size.x / Grid.SIZE / east_span, size.y / Grid.SIZE / north_span), 1.0)
	if entry.has("scale"):
		scale = clampf(float(entry["scale"]), 0.01, 1.0)
	# A legend's home is drawn at full size in its own frame (an instance's), whatever its spot.
	if legend:
		scale = 1.0
	record["scale"] = scale
	if SpaceSchema.says_display(entry):
		record["display"] = SpaceSchema.said_display(entry)
		record["display_by"] = "hand"
	else:
		record["display"] = "miniature" if scale >= layout.settings.miniature_floor and by in ["fit", "hand"] else "portal"
		record["display_by"] = "fit"
		# A small building with no room for it beyond its front room's side stands inside the front room,
		# against that side, as a little building of its own rooms: a hut, a house, not a wall with a
		# door standing in the field (docs/current/map-layout.md, "The layout of one map").
		if by == "inside" and scale >= layout.settings.inside_floor and (record["members"] as Array).size() <= layout.settings.inside_rooms \
				and not RectIndex.delving(record):
			record["display"] = "miniature"
			record["display_by"] = "a small building"
		# A tower is drawn as a tower: its storeys stacked into a cell or two would show outside only as
		# the ground floor under a lid, which is a hut. It stands as the model of a tower on the
		# footprint the fit found. A dark tower is one as the rules name its kind ("dark tower") and as a
		# hand's model names it ("dark_tower", the kind of a space the rules did not find).
		if record["display"] == "miniature" and str(record.get("kind", "")) in ["tower", "dark tower", "dark_tower"] \
				and span.x <= layout.settings.tower_cells and span.y <= layout.settings.tower_cells and span.z >= 3:
			record["display"] = "portal"
			record["display_by"] = "a tower"
		# A delving -- a cave, a mine, a warren -- is in the rock, not on the land: it is drawn from
		# outside as its mouth. A miniature of its rooms stood on the ground under a slab of rock that
		# never fitted the land round it.
		if record["display"] == "miniature" and RectIndex.delving(record):
			record["display"] = "portal"
			record["display_by"] = "a delving"
		# A place the world reaches only through doors is a locked-down area of its own, living in its own
		# part of the map: an instance, entered through its model (SpaceRules.find_enclosed()).
		if record["display"] == "miniature" and str((record.get("found", {}) as Dictionary).get("rule", "")) == "enclosed":
			record["display"] = "portal"
			record["display_by"] = "behind a door"
		# But a place no larger than the model that would stand for it is drawn as itself: where its rooms
		# fit at full size in at most MODEL_CELLS by MODEL_CELLS cells beside the front room -- a cave of two
		# rooms, a house behind its door -- they are drawn there, and walked into, rather than a mouth
		# or a door standing on the same cells ("The house actually IS two rooms place").
		if by == "fit" and str(record["display_by"]) in ["a delving", "behind a door"] and best.size() == 3 \
				and best_scale >= 1.0 - 0.0001 and best[0] + best[1] + 1 <= layout.settings.model_cells and best[2] <= layout.settings.model_cells:
			record["display"] = "miniature"
			record["display_by"] = "in place"
		# A place the rules try as rooms of the world (FEAT.119, tried_in_world()) that MapLayout.apply_spaces() left a space and the
		# fit holds at full size is an instance: a cave (the user, 2026-10-27: "Caves become instances") or one whose rooms are not on
		# their own cells ("If they dont fit, make them an instance"), its mouth or door cut to a model's footprint below.
		if record["display"] == "miniature" and by == "fit" and best_scale >= 1.0 - 0.0001 and parent == MapLayout.WORLD \
				and tried_in_world(record):
			record["display"] = "portal"
			record["display_by"] = "a cave" if cave(record) else "not on its own cells"
		# A mouth or a door stands on at most MODEL_CELLS by MODEL_CELLS cells against the front room's side:
		# the rectangle the fit found for a miniature of its rooms can run a dozen cells out into the
		# country, and the model's level ground stood there as a slab -- the Trollshaws' cave mouth on five
		# by twelve cells over the Troll Warrens'.
		if by == "fit" and str(record["display_by"]) in ["a delving", "behind a door", "a cave", "not on its own cells"] and best.size() == 3:
			var deep_cells: int = mini(best[2], layout.settings.model_cells)
			var right: int = mini(best[1], layout.settings.model_cells - 1)
			var left: int = mini(best[0], layout.settings.model_cells - 1 - right)
			var middle: Vector2 = Vector2(normal.x, normal.y) * (1.0 + deep_cells) / 2.0 + Vector2(tangent.x, tangent.y) * (right - left) / 2.0
			at = middle * Grid.SIZE
			var across_units: float = (left + right + 1) * Grid.SIZE
			var deep_units: float = deep_cells * Grid.SIZE
			size = Vector2(across_units, deep_units) if normal.x == 0 else Vector2(deep_units, across_units)
			record["footprint_by"] = "fit, cut to a model's"
	# A miniature stands unturned (R3): its rooms are rectangles of the frame round it, which have no turn, and
	# turned, its exits would no longer run across the sides they leave by (14 jumps in three spaces of the real
	# map). Where the fit turned one to face its door to its front room, it stands unturned in the same footprint --
	# its door walked through all the same (main_door()) -- unless that holds it at less than half the scale
	# turned, or under MINIATURE_FLOOR. A facing or a scale a hand gave is kept.
	var stated_turn: bool = fit.has("facing")
	if record["display"] == "miniature" and posmod(roundi(rotation / 90.0), 4) != 0 and not stated_turn and not entry.has("scale"):
		var flat: float = minf(minf(size.x / Grid.SIZE / span.x, size.y / Grid.SIZE / span.y), 1.0)
		if flat >= maxf(layout.settings.miniature_floor, scale * 0.5):
			facing = MapLayout.BEARINGS[door]
			rotation = 0.0
			quarter = false
			east_span = float(span.x)
			north_span = float(span.y)
			scale = flat
			record["scale"] = scale
	put_fit(record, origin, at, size, facing)
	# The cells the footprint takes, which no later space may stand in (none for a way in drawn as nothing, FIX.593: the
	# Razed Village on the Small Village's mark). A fitted footprint takes only free cells; one a hand stated takes its cells
	# whatever stands there, and where it overlaps a footprint placed before it, rather than meeting it inside a cell, warns.
	if not bool(record["inside"]) and SpaceEntries.front_look(record) != "none":
		var centre_cells: Vector2 = origin + at / Grid.SIZE
		var half: Vector2 = size / Grid.SIZE * 0.5
		var covered_claims: Dictionary[StringName, Array] = SpaceNesting.claim(layout, parent, record["id"], centre_cells, half, front_cell.z)
		for other: StringName in covered_claims:
			layout.warnings.append("Space %s: its footprint%s covers %s's in %s" % [record["id"], " (stated by hand)" if by == "hand" else "",
				other, ", ".join(PackedStringArray((covered_claims[other] as Array).map(func(cell: Vector3i) -> String: return str(cell))))])
	# The transforms. A miniature's box, turned and scaled, stands in its footprint pushed against the
	# side facing the front room, with the entrance's door as near the front room's doorway as the footprint
	# lets it. They are worked out on the front room's level, and stand() lifts them onto the floor.
	var front_units: Vector3 = RectIndex.units(front_cell)
	# A space standing in the world stands on the ground under it (the world surface): the land of the
	# cells its footprint takes, which tools/world_bake.py lays level, or the floor of its front room
	# where it stands inside that room, and there on the room's ground at its spot. At the land of the
	# front room alone, a cave mouth against a side of a room on a slope, or a house in its own cells below the
	# street it is entered from, stood in the air over the ground or sank into it.
	var floor_by: String = "none"
	if record["parent"] == MapLayout.WORLD:
		floor_by = "room"
		if not bool(record["inside"]):
			var cells: int = 0
			for cell: Vector3i in layout.claimed.cells.get(parent, {}):
				if layout.claimed.cells[parent][cell] == record["id"]:
					cells += 1
			# Unless a hand stands it on its front way's outside room's floor (`stands`: "room", the front Portal's): its
			# way in is level with that room, though the land of its own cells lies far off it (LocalSpaceRoot.build_foot()).
			if cells > 0 and str(record.get("stands", "")) != "room":
				floor_by = "cells"
	var centre: Vector3 = Vector3(origin.x * Grid.SIZE, front_units.y, -origin.y * Grid.SIZE) + Vector3(at.x, 0.0, -at.y)
	var turn := Basis(Vector3.UP, -deg_to_rad(rotation))
	# A miniature fills its footprint: where the footprint is longer one way than its rooms at the scale
	# are, they are drawn longer that way, up to MAX_STRETCH times their width, rather than leave the rest
	# of the footprint bare -- "A | B ... should take all space available, even non square". Their height,
	# and the shapes of whatever stands in them (LocalSpaceRoot.unstretch_by()), keep the scale. Not where a
	# hand gave the scale.
	var stretch := Vector2.ONE
	if str(record.get("display", "")) == "miniature" and not entry.has("scale"):
		var east: float = minf(size.x / Grid.SIZE / east_span, 1.0)
		var north: float = minf(size.y / Grid.SIZE / north_span, 1.0)
		stretch = Vector2(clampf((north if quarter else east) / scale, 1.0, layout.settings.max_stretch),
			clampf((east if quarter else north) / scale, 1.0, layout.settings.max_stretch))
	var basis: Basis = turn * Basis.from_scale(Vector3(scale * stretch.x, scale, scale * stretch.y))
	var low: Vector3i = box["low"]
	var high: Vector3i = box["high"]
	var box_centre := Vector3((low.x + high.x) * 0.5 * Grid.SIZE,
		int(record["front_level"]) * Grid.LEVEL_HEIGHT, -(low.y + high.y) * 0.5 * Grid.SIZE)
	var n := Vector3(normal.x, 0.0, -normal.y)
	var t := Vector3(tangent.x, 0.0, -tangent.y)
	var half_x: float = span.x * Grid.SIZE * 0.5
	var half_z: float = span.y * Grid.SIZE * 0.5
	var near_depth: float = INF
	var far_depth: float = -INF
	var near_along: float = INF
	var far_along: float = -INF
	for corner: Vector3 in [Vector3(-half_x, 0.0, -half_z), Vector3(half_x, 0.0, -half_z), Vector3(half_x, 0.0, half_z),
			Vector3(-half_x, 0.0, half_z)]:
		var turned_corner: Vector3 = basis * corner
		near_depth = minf(near_depth, turned_corner.dot(n))
		far_depth = maxf(far_depth, turned_corner.dot(n))
		near_along = minf(near_along, turned_corner.dot(t))
		far_along = maxf(far_along, turned_corner.dot(t))
	var door_units: Vector3 = RectIndex.units(layout.places.local[entrance]) + Vector3(Grid.OFFSETS[door].x, 0.0, -Grid.OFFSETS[door].y) \
		* Grid.SIZE * 0.5
	var door_turned: Vector3 = basis * (door_units - box_centre)
	var foot_depth: float = size.x if normal.x != 0 else size.y
	var foot_along: float = size.y if normal.x != 0 else size.x
	var into: float = centre.dot(n) - foot_depth * 0.5 - near_depth
	# The front room's doorway is on its rectangle, wherever a hand moved it.
	var doorway := Vector3(layout.centre_of(front_room).x * Grid.SIZE, front_units.y, -layout.centre_of(front_room).y * Grid.SIZE)
	var sideways: float = doorway.dot(t) - door_turned.dot(t)
	var least: float = centre.dot(t) - foot_along * 0.5 - near_along
	var most: float = centre.dot(t) + foot_along * 0.5 - far_along
	sideways = clampf(sideways, least, most) if least <= most else centre.dot(t) - (near_along + far_along) * 0.5
	var standing: Vector3 = n * into + t * sideways + Vector3(0.0, front_units.y, 0.0)
	# A space inside its front room stands on that room's ground at its spot, which slopes up or down to
	# the rooms beside it (`on_ground`, stand()).
	record["level"] = {"floor": floor_by, "on_ground": bool(record["inside"]),
		"transform": Transform3D(basis, standing - basis * box_centre),
		"placement": Transform3D(Basis(Vector3.UP, -deg_to_rad(facing)), centre), "centre": centre}

## The side of the room its main way leads into that its door is drawn on (-1 for none): the record's `door` and its
## front way's (MapLayout.front_way()).
static func set_door(layout: MapLayout, record: Dictionary, door: int) -> void:
	record["door"] = door
	var front: Dictionary = layout.front_way(record["id"])
	if not front.is_empty():
		front["door"] = door

## The fit found.json keeps for a space entered across a side (FoundLayer.stored_placements(), R.4 landing 6), as
## place()'s search would answer it: [left, right, deep, free] (the rectangle's columns either side of the front room's, its
## depth and the free depth its scale is worked out from), [0] where no column beside the front room is free (`across`, the
## free reach of the front room's own column, says none is), [] where none is kept or it does not hold: the space's `was`
## differs (FoundLayer.placed_holds()), or the answer lies outside what the search could have answered (`widest`
## columns either side, `deepest` cells out).
static func stored_fit(layout: MapLayout, record: Dictionary, across: int, widest: int, deepest: int) -> Array:
	var placed: Variant = (layout.found_placed.get("fits", {}) as Dictionary).get(StringName(str(record["id"])))
	if not placed is Dictionary or not FoundLayer.placed_holds(layout, record, placed):
		return []
	var fit: Variant = (placed as Dictionary).get("fit")
	if not fit is Array:
		return []
	if (fit as Array).is_empty():
		return [0] if across <= 0 else []
	if (fit as Array).size() != 4 or not (fit as Array).all(func(value: Variant) -> bool: return OverlaySchema.finite_number(value)) \
			or across <= 0:
		return []
	var left: int = int(fit[0])
	var right: int = int(fit[1])
	var deep: int = int(fit[2])
	var free: int = int(fit[3])
	if left < 0 or right < 0 or left > widest or right > widest or deep < 1 or deep > free or free > deepest:
		return []
	return [left, right, deep, free]

## Stands a space in its own rooms' cells, at full size and unturned, where a hand asks for it
## (its front Portal's `own`): the rooms of its entrance's storey where its layout has them, moved
## all together so that the entrance stands across the front room's side, each on a cell of the parent
## that no room of the parent and no other footprint takes. A place a rectangle cannot hold at full
## size -- Scary's fields and their barn, in an L round the lane and the village -- stands where the
## map has it, rooms and all, rather than squeezed into the one row of cells a rectangle finds. Its
## footprint is the rectangle round those cells, and the cells themselves are its `cells`: only they
## are claimed, laid with its ground, drawn as its tiles on the distant map and picked as it. False,
## and nothing set, where the rooms do not fit so or the entrance does not face the front room.
static func place_in_own_cells(layout: MapLayout, record: Dictionary, front: Dictionary) -> bool:
	var entry: Dictionary = record["entry"]
	if (SpaceSchema.said_display(entry) if SpaceSchema.says_display(entry) else "miniature") != "miniature":
		return false
	var front_room: String = str(front["room"])
	var entrance: String = str(front["to"])
	var parent: StringName = record["parent"]
	var side: int = MapLayout.HORIZONTAL.find(str(front["dir"]))
	var door: int = int(front["door"])
	if side < 0 or side > 3 or door != (side + 2) % 4 or not layout.places.local.has(entrance):
		return false
	var front_cell: Vector3i = layout.cell_of(front_room)
	var level: int = int(record["front_level"])
	var shift: Vector3i = front_cell + Grid.OFFSETS[side] - layout.places.local[entrance]
	shift.z = 0
	var cells: Array[Vector3i] = []
	for id: String in record["members"]:
		var local: Vector3i = layout.places.local[id]
		if local.z != level:
			continue
		# Every cell a room a hand sized covers (size_of()).
		for part: Vector3i in RoomPositions.covered_cells(layout, id):
			var cell := Vector3i(part.x + shift.x, part.y + shift.y, front_cell.z)
			if cell in cells:
				continue
			if not layout.cell_free(parent, cell) or not layout.in_miniature(parent, cell):
				return false
			cells.append(cell)
	if cells.is_empty():
		return false
	var low := Vector2i(cells[0].x, cells[0].y)
	var high := low
	for cell: Vector3i in cells:
		low = low.min(Vector2i(cell.x, cell.y))
		high = high.max(Vector2i(cell.x, cell.y))
	var at: Vector2 = (Vector2(low + high) * 0.5 - Vector2(front_cell.x, front_cell.y)) * Grid.SIZE
	var size: Vector2 = Vector2(high - low + Vector2i.ONE) * Grid.SIZE
	var facing: float = MapLayout.BEARINGS[door]
	record["fit"] = 1.0
	record["scale"] = 1.0
	record["inside"] = false
	put_fit(record, Vector2(front_cell.x, front_cell.y), at, size, facing)
	record["footprint_by"] = "own cells"
	record["cells"] = cells
	record["display"] = "miniature"
	record["display_by"] = "hand" if SpaceSchema.says_display(entry) else "own cells"
	for cell: Vector3i in cells:
		SpaceNesting.claim(layout, parent, record["id"], Vector2(cell.x, cell.y), Vector2(0.5, 0.5), front_cell.z)
	# On the land of the cells it takes, as a footprint stands (place(), stand()).
	var land: float = 0.0
	if parent == MapLayout.WORLD:
		for cell: Vector3i in cells:
			land += layout.ground.at_cell(cell)
		land /= cells.size()
	var front_units: Vector3 = RectIndex.units(front_cell)
	var centre: Vector3 = front_units + Vector3(at.x, 0.0, -at.y)
	# Moved, not turned or scaled: the entrance's storey on the front room's, at the height it stands at.
	var moved: Vector3 = RectIndex.units(shift) + Vector3(0.0, front_units.y - level * Grid.LEVEL_HEIGHT, 0.0)
	record["level"] = {"floor": "cells" if parent == MapLayout.WORLD else "none", "land": land, "on_ground": false,
		"transform": Transform3D(Basis.IDENTITY, moved), "placement": Transform3D(Basis(Vector3.UP, -deg_to_rad(facing)), centre),
		"centre": centre}
	return true

## The rules' kinds of place whose rooms are tried as rooms of the world (stands_in_world(), FEAT.119): caves, houses and
## places behind a door.
const IN_WORLD_RULES: Array[String] = ["cave", "house", "enclosed"]

## Whether the rules' space `record` (its rooms and parent settled, `holder` room -> space) is left rooms of the world, no
## space (MapLayout.apply_spaces(); FEAT.119, the user, 2026-10-26: "If we do not have to make a room a miniature to draw its
## roof, there is no reason to make it one"): a house or a place behind a door the world holds, entered across a side of a
## room of the world into the room MMapper draws across that side, every room of it alone on its own MMapper cell on that
## room's storey, its ways across a side between its rooms as drawn (a loft or cellar the world's rules stack), and the cells round them free of
## other rooms, as place() draws it at full size. Not a
## cave (cave()): that is an instance. A hand keeps a space by its display, scale or footprint, or a position of one of its rooms.
static func stands_in_world(layout: MapLayout, record: Dictionary, holder: Dictionary[String, StringName]) -> bool:
	if not tried_in_world(record) or record.get("parent", MapLayout.WORLD) != MapLayout.WORLD:
		return false
	var members: Array = record["members"]
	if members.is_empty() or members.size() != (record["claimed"] as Array).size():
		return false
	var front: Dictionary = record["front"]
	var front_room: String = str(front.get("room", ""))
	if front_room.is_empty() or holder.has(front_room) or not str(front.get("dir", "")) in MapLayout.HORIZONTAL:
		return false
	var storey: int = layout.mmapper_cell(front_room).z
	# Its way in across the front room's side as MMapper draws both, so that the rule moving the world's detached groups
	# (RoomPositions.place_detached()) leaves its rooms where they are.
	var entrance: String = str(front.get("to", ""))
	if not (record["members"] as Array).has(entrance) \
			or layout.mmapper_cell(entrance) != layout.mmapper_cell(front_room) + Grid.OFFSETS[MapLayout.HORIZONTAL.find(str(front["dir"]))]:
		return false
	var mine: Dictionary[String, bool] = {}
	for room: Variant in members:
		mine[str(room)] = true
	var taken: Dictionary[Vector3i, bool] = {}
	for room: String in mine:
		var cell: Vector3i = layout.mmapper_cell(room)
		# A room a hand placed keeps its place a space: the hand placed it in the space's frame, or stacked it there.
		if layout.places.hand.has(room):
			return false
		if cell.z != storey or taken.has(cell) or (layout.cells.get(cell, []) as Array).size() != 1:
			return false
		taken[cell] = true
		# Its ways across a side between its own rooms as MMapper draws them. A loft or a cellar reached up or down the world's
		# rules stand over or under its way (RoomPositions.place_detached(), place_cellars(); the user, 2026-10-27: "the loft
		# stacked over its way as the world's cellar rule places it").
		for side: int in range(4):
			for target: Variant in ExitRule.of_room(layout.rooms, room, MapLayout.HORIZONTAL[side]):
				if mine.has(str(target)) and layout.mmapper_cell(str(target)) != cell + Grid.OFFSETS[side]:
					return false
	# Drawn at full size by place(): the cells round its ground rooms are free of other rooms, so the fit holds it at 1; a place
	# behind a door at most MODEL_CELLS by MODEL_CELLS cells ("in place"), else an instance anyway.
	# Its ground: the rooms reached from its way in across sides; a loft or a cellar the world's rules stack is not.
	var ground: Dictionary[String, bool] = {entrance: true}
	var reach: Array[String] = [entrance]
	while not reach.is_empty():
		var at: String = reach.pop_back()
		for direction: String in MapLayout.HORIZONTAL:
			for target: Variant in ExitRule.of_room(layout.rooms, at, direction):
				if mine.has(str(target)) and not ground.has(str(target)):
					ground[str(target)] = true
					reach.append(str(target))
	var low := Vector2i(1 << 30, 1 << 30)
	var high := -low
	for room: String in ground:
		var cell: Vector3i = layout.mmapper_cell(room)
		low = low.min(Vector2i(cell.x, cell.y))
		high = high.max(Vector2i(cell.x, cell.y))
	if str(record.get("rule", "")) == "enclosed" and (high.x - low.x >= layout.settings.model_cells or high.y - low.y >= layout.settings.model_cells):
		return false
	for x: int in range(low.x, high.x + 1):
		for y: int in range(low.y, high.y + 1):
			for other: Variant in layout.cells.get(Vector3i(x, y, storey), []):
				if not mine.has(str(other)):
					return false
	return not cave(record)

## Whether `record` is one of the places the rules try as rooms of the world (IN_WORLD_RULES), as the rules found it: no
## hand's display, scale or footprint over it.
static func tried_in_world(record: Dictionary) -> bool:
	var entry: Dictionary = record["entry"]
	return str(record.get("origin", "")) == "rule" and str(record.get("rule", "")) in IN_WORLD_RULES \
		and not SpaceSchema.says_display(entry) and not entry.has("scale") and not footprint_stated(entry)

## A cave (the user, 2026-10-27: "If they don't fit, or its a cave in a mountain - then make it an instance", then, shown a cave
## drawn as a room of the world without the rock a miniature puts over it, "Caves become instances"): a delving
## (RectIndex.delving()) or the rules' cave, which stands_in_world() never leaves rooms of the world.
static func cave(record: Dictionary) -> bool:
	return RectIndex.delving(record) or str(record.get("rule", "")) == "cave"
