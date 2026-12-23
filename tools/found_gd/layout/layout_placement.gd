class_name LayoutPlacement
extends RefCounted


static func place_spaces(layout: MapLayout) -> void:
	layout.frames.order = placing_order(layout)
	layout.fit_answers.clear()
	for id: StringName in layout.frames.order:
		var record: Dictionary = layout.frames.spaces[id]
		describe(layout, record)
		place(layout, record)
		legend_placed(record)
		legend_garden(layout, record)
		take_kind(record, str(record.get("display", "")))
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
	LayoutSeat.realise(layout)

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
		return SpaceSchema.precedes(layout, str(a), str(b)))
	return order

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

static func nested_in(layout: MapLayout, inner: StringName, outer: StringName) -> bool:
	var seen: Dictionary[StringName, bool] = {}
	var up: StringName = inner
	while up != MapLayout.WORLD and not seen.has(up) and layout.frames.spaces.has(up):
		seen[up] = true
		up = StringName(str((layout.frames.spaces[up] as Dictionary).get("parent", MapLayout.WORLD)))
		if up == outer:
			return true
	return false

static func footprint_stated(entry: Dictionary) -> bool:
	var said: Dictionary = SpaceSchema.said_fit(entry)
	return said.has("cell_at") or said.has("size") or bool(said.get("own", false))

static func stated_fit(layout: MapLayout, entry: Dictionary, front_room: String) -> Dictionary:
	var stated: Dictionary = SpaceSchema.said_fit(entry)
	if not stated.has("cell_at"):
		return stated
	var at: Array = stated["cell_at"]
	stated.erase("cell_at")
	if stated.has("at"):
		return stated
	if layout.rooms.has(front_room):
		var centre: Vector2 = layout.centre_of(front_room)
		stated["at"] = [(float(at[0]) - float(centre.x)) * Grid.SIZE, (float(at[1]) - float(centre.y)) * Grid.SIZE]
	return stated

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

static func far_cells(layout: MapLayout, room: String, normal: Vector3i) -> int:
	var centre: Vector2 = layout.centre_of(room)
	var cell: Vector3i = layout.cell_of(room)
	var extent: float = layout.dims_of(room).x if normal.y == 0 else layout.dims_of(room).y
	var edge: float = centre.x * normal.x + centre.y * normal.y + extent * 0.5
	var first_beyond: int = ceili(edge + 0.5 - 0.0001)
	return maxi(0, first_beyond - 1 - (cell.x * normal.x + cell.y * normal.y))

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

static func put_fit(record: Dictionary, origin: Vector2, at: Vector2, size: Vector2, facing: float) -> void:
	record["front_fit"] = {"at": origin + at / Grid.SIZE, "size": size / Grid.SIZE, "facing": facing, "toward": -at}

static func fit_in_units(record: Dictionary, missing: Vector2 = Vector2.ONE * Grid.SIZE) -> Dictionary:
	var fit: Dictionary = record.get("front_fit", {}) if record.get("front_fit") is Dictionary else {}
	return {"at": -(fit.get("toward", Vector2.ZERO) as Vector2), "size": SpaceSchema.fit_units(record, missing), "facing": SpaceSchema.fit_facing(record)}

static func stand_spaces(layout: MapLayout, ground: Callable) -> void:
	layout.frames.chain.clear()
	layout.frames.chain[MapLayout.WORLD] = Transform3D.IDENTITY
	for id: StringName in layout.frames.order:
		var record: Dictionary = layout.frames.spaces[id]
		stand(layout, record, ground)
		layout.frames.chain[id] = layout.chain_of(record["parent"]) * (record["transform"] as Transform3D)

static func stand(layout: MapLayout, record: Dictionary, ground: Callable) -> void:
	var level: Dictionary = record.get("level", {})
	if level.is_empty():
		return
	var front_room: String = str(layout.front_way(record["id"]).get("room", ""))
	var land: float = 0.0
	var meets: Array = []
	if record["parent"] == MapLayout.WORLD:
		var baked: float = LayoutLand.space_level(layout.ground, record["id"])
		land = baked if not is_nan(baked) else 0.0
		meets = LayoutLand.space_meets(layout.ground, record["id"])
	elif not layout.miniature_space(record["parent"]):
		land = layout.ground.room_floor(front_room)
	var relief: float = 0.0
	if bool(level["on_ground"]) and ground.is_valid() and not layout.miniature_space(record["parent"]):
		relief = float(ground.call(front_room, -((record["front_fit"] as Dictionary)["toward"] as Vector2)))
	record["land"] = land
	record["meets"] = meets
	record["relief"] = relief
	var lift := Transform3D(Basis.IDENTITY, Vector3.UP * (land + relief))
	record["transform"] = lift * (level["transform"] as Transform3D)
	record["placement"] = lift * (level["placement"] as Transform3D)
	record["footprint_centre"] = (level["centre"] as Vector3) + Vector3.UP * (land + relief)

static func lay_out(layout: MapLayout, record: Dictionary) -> void:
	var members: Array[String] = []
	members.assign(record["members"])
	var counted: Array[String] = counted_rooms(layout, record)
	record["open"] = perch(record)
	if bool(record["open"]):
		lay_out_perch(layout, record, members)
		return
	var own: Dictionary[String, bool] = {}
	for room: String in counted:
		own[room] = true
	var level_links: Dictionary[String, Array] = {}
	var ways: Array[Array] = []
	for room: String in counted:
		var exits: Dictionary = layout.rooms[room]["exits"]
		for direction: String in exits:
			var entry: Dictionary = exits[direction]
			if not (entry["flags"] as Array).has("EXIT"):
				continue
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
	var first: int = base_storey(layout, storeys, record["frame"]["base"])
	if first > 0:
		var moved: Array = storeys.pop_at(first)
		storeys.push_front(moved)
		for index: int in range(storeys.size()):
			for room: String in storeys[index]:
				storey_of[room] = index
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
					var fallback: Vector3i = Storeys.free_offset(layout, storeys[next], taken,
						Storeys.storey_level(layout, storeys[next], cells, joins.get(next, []), offset.z),
						Storeys.storey_bounds(layout, storeys[next], cells, joins.get(next, [])))
					put.call(next, fallback)
					fallbacks.append({"rooms": (storeys[next] as Array).duplicate(), "reason": reason, "level": fallback.z})
				queue.append(next)
	if first >= 0:
		put.call(0, Vector3i.ZERO)
		stack_from.call(0)
	for index: int in range(storeys.size()):
		if placed.has(index):
			continue
		put.call(index, Storeys.free_offset(layout, storeys[index], taken))
		fallbacks.append({"rooms": (storeys[index] as Array).duplicate(),
			"reason": "no way inside the space joins it to the entrance's storey"})
		stack_from.call(index)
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
		layout.places.held[room] = true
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
		var cell: Vector3i = RoomPositions.take_hand_rect(layout, room, record["id"], cells[room], exacts.get(room))
		cells[room] = cell
		layout.places.local[room] = cell
	RoomPositions.meet_neighbours(layout, members, layout.places.held)
	for room: String in members:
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
	var front_to: String = str(layout.front_way(record["id"]).get("to", ""))
	record["front_level"] = cells[front_to].z if cells.has(front_to) and members.has(front_to) else (record["frame"]["base"] as Vector3i).z
	record["storeys"] = storeys.size()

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

static func perch(record: Dictionary) -> bool:
	return bool((record.get("found", {}) as Dictionary).get("open", false)) \
		and str((record.get("entry", {}) as Dictionary).get("layout", "")) != OverlaySchema.LAYOUT_OVER

static func frame_numbers(layout: MapLayout, record: Dictionary) -> Dictionary:
	var stored: Variant = (record.get("entry", {}) as Dictionary).get("frame")
	if stored is Dictionary and SpaceIds.valid_frame(stored):
		var frame: Dictionary = {"base": cell_from(stored["base"])}
		if perch(record):
			frame["toward"] = cell_from((stored as Dictionary).get("toward", [1, 0, 0]))
		return frame
	var seed: String = str(record.get("frame_seed", ""))
	return seed_frame(layout, record, seed if layout.rooms.has(seed) else SpaceSchema.front_into(record))

static func cell_from(value: Array) -> Vector3i:
	return Vector3i(int(value[0]), int(value[1]), int(value[2]))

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

static func stored_frame(frame: Dictionary) -> Dictionary:
	var base: Vector3i = frame.get("base", Vector3i.ZERO)
	var stored: Dictionary = {"base": [base.x, base.y, base.z]}
	if frame.has("toward"):
		var toward: Vector3i = frame["toward"]
		stored["toward"] = [toward.x, toward.y, toward.z]
	return stored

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
	var icon: String = "house"
	if levels.size() >= 3 and widest <= 2:
		icon = "tower"
	elif underground * 2 > members:
		icon = "cave"
	elif members >= 12:
		icon = "gate"
	record["icon_guess"] = icon
	var found: Dictionary = record.get("found", {})
	record["forest_way"] = false
	forest_entrance(layout, record, underground * 2 > members, take_kind(record, ""))
	if entry.has("model"):
		record["model"] = str(entry["model"])
	else:
		record.erase("model")
	if entry.has("model_height"):
		record["model_height"] = float(entry["model_height"])
	else:
		record.erase("model_height")
	if entry.has("model_scale"):
		record["model_scale"] = float(entry["model_scale"])
	else:
		record.erase("model_scale")
	if entry.has("model_shift"):
		record["model_shift"] = Vector2(float(entry["model_shift"][0]), float(entry["model_shift"][1]))
	else:
		record.erase("model_shift")
	for key: String in ["footing", "model_rim", "model_ruins", "town_gate"]:
		if entry.has(key):
			record[key] = entry[key]
		else:
			record.erase(key)
	if entry.has("stairwell_model"):
		record["stairwell_model"] = str(entry["stairwell_model"])
	else:
		record.erase("stairwell_model")
	if SpaceSchema.said_stands(entry):
		record["stands"] = "room"
	else:
		record.erase("stands")
	if SpaceSchema.said_nothing_outside(entry) or SpaceSchema.door_only(record):
		record["outside"] = "none"
	else:
		record.erase("outside")
	if SpaceSchema.door_only(record):
		record["door_look"] = "garden" if forest_says(WordLists.rx("layout_placement.GARDEN_WORDS"), " . ".join(PackedStringArray((record["members"] as Array).map(
			func(room: Variant) -> String: return str((layout.rooms.get(str(room), {}) as Dictionary).get("name", ""))))).to_lower()) else "house"
	else:
		record.erase("door_look")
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
		record["dark"] = false


const LEGEND_HOUSE: float = 1.0

static func legend_placed(record: Dictionary) -> void:
	if not SpaceSchema.door_only(record):
		return
	record["display"] = SpaceSchema.LEGEND_HOME
	record["display_by"] = "hand"
	if SpaceSchema.legend_house(record):
		record.erase("outside")
		return
	var fit: Dictionary = (record.get("front_fit", {}) as Dictionary).duplicate()
	fit["size"] = Vector2.ZERO
	record["front_fit"] = fit
	record["footprint_by"] = "none"
	record["inside"] = true

const PLOT_HOUSES: String = "res://data/house_kit/plot_houses.json"

static func towns() -> Dictionary:
	var doc: Variant = JsonFile.fixed(PLOT_HOUSES)
	return TypedRead.dict(TypedRead.dict_of(doc), "towns")

static func legend_garden(layout: MapLayout, record: Dictionary) -> void:
	record.erase("legend_garden")
	if not SpaceSchema.legend_house(record) or str(record.get("door_look", "")) != "garden":
		return
	var front: String = SpaceSchema.front_room(record)
	var parent: String = str(layout.frame_of(front)) if not front.is_empty() else str(record.get("parent", MapLayout.WORLD))
	if towns().has(parent):
		record["legend_garden"] = true

const FOREST_GROUND: Array[String] = ["FOREST", "BRUSH"]

static func take_kind(record: Dictionary, display: String) -> Dictionary:
	var entry: Dictionary = record["entry"]
	var found: Dictionary = record.get("found", {})
	var path: bool = not entry.has("model") and ((str(record.get("family", "")) == "path" and str(record.get("origin", "")) == "hand")
		or str(entry.get("kind", "")) == "path")
	var said: String = str(entry.get("kind", found.get("kind", "")))
	var kind_of: Dictionary = SpaceKind.of(record.get("hand", entry), found, str(record["name"]), str(record.get("icon_guess", "house")),
		{"legend": SpaceSchema.door_only(record), "path": path, "forest": bool(record.get("forest_way", false)), "display": display, "said": said})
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

static func space_words(layout: MapLayout, members: Array) -> String:
	var parts: PackedStringArray = []
	for room: Variant in members:
		var data: Dictionary = layout.rooms.get(str(room), {})
		parts.append(str(data.get("name", "")))
		var fields: Dictionary = data.get("fields", {})
		if fields.has("description") and not (fields["description"] as Array).is_empty():
			parts.append(str(fields["description"][0]))
	return " . ".join(parts).to_lower()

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

static func place(layout: MapLayout, record: Dictionary) -> void:
	var entry: Dictionary = record["entry"]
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
	var turned: bool = posmod(roundi((facing_default - MapLayout.BEARINGS[door]) / 90.0), 2) == 1
	var wide: float = float(span.y if turned else span.x)
	var deep: float = float(span.x if turned else span.y)
	var along: float = wide if normal.x == 0 else deep
	var depth: float = deep if normal.x == 0 else wide
	var deepest: int = mini(RuleSettings.of(layout).fit_reach, ceili(depth - 0.0001))
	var widest: int = mini(RuleSettings.of(layout).fit_reach, ceili(along - 0.0001))
	var reach: Dictionary[int, int] = {}
	var legend: bool = SpaceSchema.door_only(record)
	var beyond: int = far_cells(layout, front_room, normal) if legend else 0
	var edge_cell: Vector3i = front_cell + normal * beyond
	reach[0] = Storeys.column_reach(layout, parent, edge_cell, normal, tangent, 0, deepest)
	var best_scale: float = 0.0
	var best: Array[int] = []
	var best_area: int = 0
	var best_free: int = 0
	var stored: Array = [] if legend else stored_fit(layout, record, reach[0], widest, deepest)
	if stored.size() == 4:
		best.assign([stored[0], stored[1], stored[2]])
		best_free = stored[3]
		best_scale = minf(minf((best[0] + best[1] + 1) / along, best_free / depth), 1.0)
	var shallow_left: int = RuleSettings.of(layout).fit_reach if stored.is_empty() else 0
	for left: int in range(widest + 1 if stored.is_empty() and not legend else 0):
		if not reach.has(-left):
			reach[-left] = Storeys.column_reach(layout, parent, front_cell, normal, tangent, -left, deepest)
		shallow_left = mini(shallow_left, reach[-left])
		if shallow_left <= 0:
			break
		var shallow_right: int = RuleSettings.of(layout).fit_reach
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
	var at := Vector2.ZERO
	var size := Vector2.ZERO
	var by: String = ""
	if not best.is_empty() and best_scale >= RuleSettings.of(layout).miniature_floor:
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
		at = Vector2(normal.x, normal.y) * (Grid.SIZE * 0.5 - RuleSettings.of(layout).inside_spot * 0.5)
		size = Vector2.ONE * RuleSettings.of(layout).inside_spot
		by = "inside"
	var stated: Dictionary = hand_footprint(fit, {"at": at, "size": size, "facing": facing_default})
	at = stated["at"]
	size = stated["size"]
	var facing: float = stated["facing"]
	if bool(stated["by_hand"]):
		by = "hand"
	if not SpaceSchema.door_only(record) and face_taken(layout, front_room, side, at, size, fit.has("at")):
		at = Vector2(normal.x, normal.y) * (Grid.SIZE * 0.5 - RuleSettings.of(layout).inside_spot * 0.5)
		size = Vector2.ONE * RuleSettings.of(layout).inside_spot
		by = "inside"
	record.erase("legend_house")
	if SpaceSchema.door_only(record):
		var house: Vector2 = Vector2(normal.x, normal.y) * (Grid.SIZE * (0.5 + LEGEND_HOUSE * 0.5 + beyond))
		var house_size: Vector2 = Vector2.ONE * (Grid.SIZE * LEGEND_HOUSE)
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
	var stated_at: bool = fit.has("at")
	var origin := Vector2(front_cell.x, front_cell.y)
	if stated_at or bool(record["inside"]):
		origin = layout.centre_of(front_room)
	var rotation: float = facing - MapLayout.BEARINGS[door]
	var quarter: bool = posmod(roundi(rotation / 90.0), 2) == 1
	var east_span: float = float(span.y if quarter else span.x)
	var north_span: float = float(span.x if quarter else span.y)
	var scale: float = minf(minf(size.x / Grid.SIZE / east_span, size.y / Grid.SIZE / north_span), 1.0)
	if entry.has("scale"):
		scale = clampf(float(entry["scale"]), 0.01, 1.0)
	if legend:
		scale = 1.0
	record["scale"] = scale
	if SpaceSchema.says_display(entry):
		record["display"] = SpaceSchema.said_display(entry)
		record["display_by"] = "hand"
	else:
		var squeeze_floor: float = RuleSettings.of(layout).inside_floor if by == "inside" else RuleSettings.of(layout).miniature_floor
		var shown: String = auto_display(scale, squeeze_floor, false, laid_storeys(record), in_instance(layout, record), by == "hand" or entry.has("scale"))
		record["display"] = "portal" if shown == "portal" or by not in ["fit", "hand"] else "miniature"
		record["display_by"] = "fit"
		if by == "inside" and shown != "portal" and (record["members"] as Array).size() <= RuleSettings.of(layout).inside_rooms \
				and not RectIndex.delving(record):
			record["display"] = "miniature"
			record["display_by"] = "a small building"
		if record["display"] == "miniature" and stacked(layout, record):
			record["display"] = "portal"
			record["display_by"] = STACKED
		if record["display"] == "miniature" and RectIndex.delving(record):
			record["display"] = "portal"
			record["display_by"] = "a delving"
		if record["display"] == "miniature" and str((record.get("found", {}) as Dictionary).get("rule", "")) == "enclosed":
			record["display"] = "portal"
			record["display_by"] = "behind a door"
		if by == "fit" and str(record["display_by"]) in ["a delving", "behind a door"] and best.size() == 3 \
				and best_scale >= 1.0 - 0.0001 and best[0] + best[1] + 1 <= RuleSettings.of(layout).model_cells and best[2] <= RuleSettings.of(layout).model_cells:
			record["display"] = "miniature"
			record["display_by"] = "in place"
		if record["display"] == "miniature" and by == "fit" and best_scale >= 1.0 - 0.0001 and parent == MapLayout.WORLD \
				and tried_in_world(record):
			record["display"] = "portal"
			record["display_by"] = "a cave" if cave(record) else "not on its own cells"
		if by == "fit" and str(record["display_by"]) in ["a delving", "behind a door", "a cave", "not on its own cells"] and best.size() == 3:
			var deep_cells: int = mini(best[2], RuleSettings.of(layout).model_cells)
			var right: int = mini(best[1], RuleSettings.of(layout).model_cells - 1)
			var left: int = mini(best[0], RuleSettings.of(layout).model_cells - 1 - right)
			var middle: Vector2 = Vector2(normal.x, normal.y) * (1.0 + deep_cells) / 2.0 + Vector2(tangent.x, tangent.y) * (right - left) / 2.0
			at = middle * Grid.SIZE
			var across_units: float = (left + right + 1) * Grid.SIZE
			var deep_units: float = deep_cells * Grid.SIZE
			size = Vector2(across_units, deep_units) if normal.x == 0 else Vector2(deep_units, across_units)
			record["footprint_by"] = "fit, cut to a model's"
		if shown == OVER_STOREYS and record["display"] == "miniature" and str(record["display_by"]) in ["fit", "a small building"]:
			record["display"] = "portal"
			record["display_by"] = OVER_STOREYS
	var stated_turn: bool = fit.has("facing")
	if record["display"] == "miniature" and posmod(roundi(rotation / 90.0), 4) != 0 and not stated_turn and not entry.has("scale"):
		var flat: float = minf(minf(size.x / Grid.SIZE / span.x, size.y / Grid.SIZE / span.y), 1.0)
		if flat >= maxf(RuleSettings.of(layout).miniature_floor, scale * 0.5):
			facing = MapLayout.BEARINGS[door]
			rotation = 0.0
			quarter = false
			east_span = float(span.x)
			north_span = float(span.y)
			scale = flat
			record["scale"] = scale
	put_fit(record, origin, at, size, facing)
	if not bool(record["inside"]) and SpaceEntries.front_look(record) != "none":
		var centre_cells: Vector2 = origin + at / Grid.SIZE
		var half: Vector2 = size / Grid.SIZE * 0.5
		var covered_claims: Dictionary[StringName, Array] = SpaceNesting.claim(layout, parent, record["id"], centre_cells, half, front_cell.z)
		for other: StringName in covered_claims:
			layout.warnings.append("Space %s: its footprint%s covers %s's in %s" % [record["id"], " (stated by hand)" if by == "hand" else "",
				other, ", ".join(PackedStringArray((covered_claims[other] as Array).map(func(cell: Vector3i) -> String: return str(cell))))])
	var front_units: Vector3 = RectIndex.units(front_cell)
	var floor_by: String = "none"
	if record["parent"] == MapLayout.WORLD:
		floor_by = "room"
		if not bool(record["inside"]):
			var cells: int = 0
			for cell: Vector3i in layout.claimed.cells.get(parent, {}):
				if layout.claimed.cells[parent][cell] == record["id"]:
					cells += 1
			if cells > 0 and str(record.get("stands", "")) != "room":
				floor_by = "cells"
	var centre: Vector3 = Vector3(origin.x * Grid.SIZE, front_units.y, -origin.y * Grid.SIZE) + Vector3(at.x, 0.0, -at.y)
	var turn := Basis(Vector3.UP, -deg_to_rad(rotation))
	var stretch := Vector2.ONE
	if str(record.get("display", "")) == "miniature" and not entry.has("scale"):
		var east: float = minf(size.x / Grid.SIZE / east_span, 1.0)
		var north: float = minf(size.y / Grid.SIZE / north_span, 1.0)
		stretch = Vector2(clampf((north if quarter else east) / scale, 1.0, RuleSettings.of(layout).max_stretch),
			clampf((east if quarter else north) / scale, 1.0, RuleSettings.of(layout).max_stretch))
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
	var doorway := Vector3(layout.centre_of(front_room).x * Grid.SIZE, front_units.y, -layout.centre_of(front_room).y * Grid.SIZE)
	var sideways: float = doorway.dot(t) - door_turned.dot(t)
	var least: float = centre.dot(t) - foot_along * 0.5 - near_along
	var most: float = centre.dot(t) + foot_along * 0.5 - far_along
	sideways = clampf(sideways, least, most) if least <= most else centre.dot(t) - (near_along + far_along) * 0.5
	var standing: Vector3 = n * into + t * sideways + Vector3(0.0, front_units.y, 0.0)
	record["level"] = {"floor": floor_by, "on_ground": bool(record["inside"]),
		"transform": Transform3D(basis, standing - basis * box_centre),
		"placement": Transform3D(Basis(Vector3.UP, -deg_to_rad(facing)), centre), "centre": centre}

static func set_door(layout: MapLayout, record: Dictionary, door: int) -> void:
	record["door"] = door
	var front: Dictionary = layout.front_way(record["id"])
	if not front.is_empty():
		front["door"] = door

static func stored_fit(layout: MapLayout, record: Dictionary, across: int, widest: int, deepest: int) -> Array:
	var placed: Variant = (layout.found_placed.get("fits", {}) as Dictionary).get(StringName(str(record["id"])))
	if not placed is Dictionary or not FoundMatch.placed_holds(layout, record, placed):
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

const STACKED: String = "stacked storeys"
const OVER_STOREYS: String = "over storeys"
const FULL_FIT: float = 1.0 - 0.0001

static func auto_display(scale: float, squeeze_floor: float, vertical: bool, storeys: int, inside_instance: bool, hand_size: bool) -> String:
	if scale >= FULL_FIT:
		return "miniature"
	if scale < squeeze_floor:
		return "portal"
	if (vertical or storeys > 1) and not inside_instance and not hand_size:
		return OVER_STOREYS
	return "miniature"

static func under_instance(ancestor_displays: Array) -> bool:
	for display: Variant in ancestor_displays:
		if SpaceSchema.DISPLAYS.get(str(display), str(display)) == "instance":
			return true
	return false

static func in_instance(layout: MapLayout, record: Dictionary) -> bool:
	var displays: Array = []
	var seen: Dictionary = {}
	var parent: StringName = record["parent"]
	while parent != MapLayout.WORLD and layout.frames.spaces.has(parent) and not seen.has(parent):
		seen[parent] = true
		var space: Dictionary = layout.frames.spaces[parent]
		displays.append(str(space.get("display", "")))
		parent = StringName(str(space.get("parent", MapLayout.WORLD)))
	return under_instance(displays)

static func laid_storeys(record: Dictionary) -> int:
	var box: Dictionary = record["box"]
	return (box["high"] as Vector3i).z - (box["low"] as Vector3i).z + 1

static func stacked(layout: MapLayout, record: Dictionary) -> bool:
	var box: Dictionary = record["box"]
	var span: Vector3i = (box["high"] as Vector3i) - (box["low"] as Vector3i) + Vector3i.ONE
	var cells: int = RuleSettings.of(layout).tower_cells
	return span.x <= cells and span.y <= cells and span.z >= RuleSettings.of(layout).stacked_storeys

static func place_in_own_cells(layout: MapLayout, record: Dictionary, front: Dictionary) -> bool:
	var entry: Dictionary = record["entry"]
	if (SpaceSchema.said_display(entry) if SpaceSchema.says_display(entry) else "miniature") != "miniature":
		return false
	if not SpaceSchema.says_display(entry) and stacked(layout, record):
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
	var land: float = 0.0
	if parent == MapLayout.WORLD:
		for cell: Vector3i in cells:
			land += layout.ground.at_cell(cell)
		land /= cells.size()
	var front_units: Vector3 = RectIndex.units(front_cell)
	var centre: Vector3 = front_units + Vector3(at.x, 0.0, -at.y)
	var moved: Vector3 = RectIndex.units(shift) + Vector3(0.0, front_units.y - level * Grid.LEVEL_HEIGHT, 0.0)
	record["level"] = {"floor": "cells" if parent == MapLayout.WORLD else "none", "land": land, "on_ground": false,
		"transform": Transform3D(Basis.IDENTITY, moved), "placement": Transform3D(Basis(Vector3.UP, -deg_to_rad(facing)), centre),
		"centre": centre}
	return true

const IN_WORLD_RULES: Array[String] = ["cave", "house", "enclosed"]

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
		if layout.places.hand.has(room):
			return false
		if cell.z != storey or taken.has(cell) or (layout.cells.get(cell, []) as Array).size() != 1:
			return false
		taken[cell] = true
		for side: int in range(4):
			for target: Variant in ExitRule.of_room(layout.rooms, room, MapLayout.HORIZONTAL[side]):
				if mine.has(str(target)) and layout.mmapper_cell(str(target)) != cell + Grid.OFFSETS[side]:
					return false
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
	if str(record.get("rule", "")) == "enclosed" and (high.x - low.x >= RuleSettings.of(layout).model_cells or high.y - low.y >= RuleSettings.of(layout).model_cells):
		return false
	for x: int in range(low.x, high.x + 1):
		for y: int in range(low.y, high.y + 1):
			for other: Variant in layout.cells.get(Vector3i(x, y, storey), []):
				if not mine.has(str(other)):
					return false
	return not cave(record)

static func tried_in_world(record: Dictionary) -> bool:
	var entry: Dictionary = record["entry"]
	return str(record.get("origin", "")) == "rule" and str(record.get("rule", "")) in IN_WORLD_RULES \
		and not SpaceSchema.says_display(entry) and not entry.has("scale") and not footprint_stated(entry)

static func cave(record: Dictionary) -> bool:
	return RectIndex.delving(record) or str(record.get("rule", "")) == "cave"
