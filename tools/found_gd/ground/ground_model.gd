class_name GroundModel
extends RefCounted


static func room_rows(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> RoomRowsFile:
	var roads: Dictionary = road_records(catalogue, layout)
	var behind: Dictionary[String, bool] = behind_rooms(catalogue.room_table)
	var rooms: Dictionary = {}
	var rank: int = 0
	for id: String in catalogue.room_table.ids():
		var record: Dictionary = {RoomRowsFile.RANK: rank}
		rank += 1
		if behind.has(id):
			record[RoomRowsFile.BEHIND] = true
		if layout.room_table.has(id):
			record.merge(tile_record(catalogue, overlay.data, id))
			record.merge(roads.get(id, {}))
			var storey: int = listed_storey(layout, id)
			if storey != GroundKinds.NOT_LISTED:
				record[RoomRowsFile.STOREY] = storey
				record[RoomRowsFile.RECT] = layout.rect_of(id)
		rooms[id] = record
	var made: RoomRowsFile = RoomRowsFile.of({RoomRowsFile.RANK_COUNT: rank, RoomRowsFile.PATHS_DRAWN: layout.paths_drawn,
		RoomRowsFile.ROOMS: rooms, RoomRowsFile.FEET: feet(catalogue, layout, behind)})
	made.paths = path_rows(catalogue, overlay, layout)
	return made

static func listed_storey(layout: MapLayout, id: String) -> int:
	if layout.frame_of(id) != MapLayout.WORLD or layout.deathtrap(id) or layout.storey_in_space(id) != 0:
		return GroundKinds.NOT_LISTED
	return layout.storey_of(id)

static func feet(catalogue: MapCatalogue, layout: MapLayout, behind: Dictionary[String, bool]) -> Dictionary:
	var found: Array = spaces_index(catalogue)
	var claims: Dictionary = found[0]
	var watch: Dictionary = watch_lists(found[1])
	var result: Dictionary = {}
	for space: StringName in claims:
		var cells: Array = claims[space]
		var rule: Dictionary = foot_rule(layout, space, cells)
		result[str(space)] = {"cells": cells.duplicate(), "rects": rule["rects"], "blend": rule["blend"], "paint": rule["paint"],
			"colour": rule["colour"], "kind": rule["kind"], "watch": watch.get(space, PackedStringArray()),
			"beside": FootRead.beside_rooms(layout, cells)}
		if foot_hidden(catalogue, layout, space, behind):
			result[str(space)][RoomRowsFile.HIDDEN] = true
	return result

static func foot_hidden(catalogue: MapCatalogue, layout: MapLayout, space: StringName, behind: Dictionary[String, bool]) -> bool:
	var front: Dictionary = layout.front_way(space)
	var from: String = str(front.get("room", ""))
	if from.is_empty() or not catalogue.room_table.has(from):
		return TypedRead.arr(layout.space(space), "members").all(func(id: Variant) -> bool: return behind.has(str(id)))
	if behind.has(from):
		return true
	if SpaceRead.house_model(layout, space):
		return false
	var direction: String = str(front.get("dir", ""))
	if direction.is_empty():
		return true
	var to: String = str(front.get("to", ""))
	if to in catalogue.room_table.leads(from, direction):
		return MapPresentation.secret_door(catalogue.room_table.exit_of(from, direction))
	return to.is_empty() or behind.has(to)

static func behind_rooms(rooms: RoomTable) -> Dictionary[String, bool]:
	var part: Dictionary[String, int] = {}
	var sizes: Array[int] = []
	var firsts: Array[String] = []
	var open_ways: Dictionary[String, Array] = {}
	var secret_ways: Array[PackedStringArray] = []
	var ids: Array[String] = rooms.ids()
	for id: String in ids:
		open_ways[id] = []
	for id: String in ids:
		var exits: Dictionary = rooms.exits(id)
		for direction: String in exits:
			var secret: bool = MapPresentation.secret_door(exits[direction])
			for target: String in rooms.leads(id, direction):
				if secret:
					secret_ways.append(PackedStringArray([id, target]))
				else:
					open_ways[id].append(target)
					open_ways[target].append(id)
	ids.sort()
	for id: String in ids:
		if part.has(id):
			continue
		var index: int = sizes.size()
		part[id] = index
		var stack: Array[String] = [id]
		var size: int = 0
		while not stack.is_empty():
			var at: String = stack.pop_back()
			size += 1
			for next: String in open_ways[at]:
				if not part.has(next):
					part[next] = index
					stack.append(next)
		sizes.append(size)
		firsts.append(id)
	var linked: Dictionary[int, Array] = {}
	for way: PackedStringArray in secret_ways:
		var a: int = part[way[0]]
		var b: int = part[way[1]]
		if a == b:
			continue
		if not linked.has(a):
			linked[a] = []
		if not linked.has(b):
			linked[b] = []
		linked[a].append(b)
		linked[b].append(a)
	var hidden_parts: Dictionary[int, bool] = {}
	var seen: Dictionary[int, bool] = {}
	for start: int in linked:
		if seen.has(start):
			continue
		var cluster: Array[int] = []
		var stack: Array[int] = [start]
		seen[start] = true
		while not stack.is_empty():
			var at: int = stack.pop_back()
			cluster.append(at)
			for next: int in linked[at]:
				if not seen.has(next):
					seen[next] = true
					stack.append(next)
		var open_part: int = cluster[0]
		for at: int in cluster:
			if sizes[at] > sizes[open_part] or (sizes[at] == sizes[open_part] and firsts[at] < firsts[open_part]):
				open_part = at
		for at: int in cluster:
			if at != open_part:
				hidden_parts[at] = true
	var found: Dictionary[String, bool] = {}
	for id: String in ids:
		if hidden_parts.has(part[id]):
			found[id] = true
	return found

static func spaces_index(catalogue: MapCatalogue) -> Array:
	var layout: MapLayout = catalogue.layout
	var space_claims: Dictionary[StringName, Array] = {}
	var claims: Dictionary = SpaceRead.footprints(layout, MapLayout.WORLD)
	var on_land: Dictionary[StringName, bool] = {}
	for cell: Vector3i in claims:
		if cell.z != 0:
			continue
		var space := StringName(str(claims[cell]))
		if not on_land.has(space):
			on_land[space] = FootRead.stands_on_land(layout, space)
		if on_land[space]:
			continue
		if not space_claims.has(space):
			space_claims[space] = []
		space_claims[space].append(cell)
	for space: StringName in space_claims.keys():
		if FootRead.under_land(layout, space, space_claims[space]):
			space_claims.erase(space)
		else:
			var kept: Array = FootRead.ground_cells(layout, space, space_claims[space])
			if kept.is_empty():
				space_claims.erase(space)
			else:
				space_claims[space] = kept
	var space_watch: Dictionary = space_watchers(space_claims.keys(), layout.front_way,
		func(space: StringName) -> Array: return TypedRead.arr(layout.space(space), "members"),
		func(id: String) -> bool: return catalogue.room_table.has(id))
	return [space_claims, space_watch]

static func space_watchers(spaces: Array, front_of: Callable, members_of: Callable, known: Callable) -> Dictionary:
	var space_watch: Dictionary = {}
	for space: Variant in spaces:
		var front: Dictionary = front_of.call(space)
		var from: String = str(front.get("room", ""))
		var watched: Array = [from, str(front.get("to", ""))]
		if from.is_empty() or not known.call(from):
			watched.append_array(members_of.call(space))
		for id: Variant in watched:
			if str(id).is_empty():
				continue
			if not space_watch.has(str(id)):
				space_watch[str(id)] = []
			(space_watch[str(id)] as Array).append(space)
	return space_watch

static func watch_lists(space_watch: Dictionary) -> Dictionary:
	var watch: Dictionary = {}
	for id: String in space_watch:
		for space: StringName in space_watch[id]:
			var held: PackedStringArray = watch.get(space, PackedStringArray())
			held.append(id)
			watch[space] = held
	return watch

static func foot_rule(layout: MapLayout, space: StringName, cells: Array) -> Dictionary:
	var record: Dictionary = layout.space(space)
	var rects: Array[Rect2] = []
	var blend: bool = false
	if record.has("cells") or str(record.get("display", "")) == "miniature":
		for cell: Vector3i in cells:
			rects.append(RectIndex.cell_rect(cell))
	else:
		rects.append(FootRead.footprint_rect(layout, space))
		blend = FootRead.blends_with_land(layout, space)
	var terrain: String = str(record.get("terrain", ""))
	var owned: bool = FootRead.land_owns_foot(layout, space, cells)
	if owned:
		rects.clear()
	return {"rects": rects, "blend": blend, "paint": not owned and not terrain in ["TUNNEL", "CAVERN"],
		"colour": Color(Vocab.ground_colour(terrain)),
		"kind": int(GroundKinds.TYPES.get(terrain, 0)), "terrain": terrain}

static func path_rows(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var seen: Dictionary[PathRecord, bool] = {}
	var trail: float = WayShape.trail_width()
	for key: String in layout.paths:
		var record: PathRecord = layout.paths[key]
		if seen.has(record):
			continue
		seen[record] = true
		if record.river or record.cells.is_empty() or record.crossings.size() != record.cells.size() + 1:
			continue
		if not catalogue.room_table.has(record.from) or not catalogue.room_table.has(record.to) \
				or listed_storey(layout, record.from) != 0 or listed_storey(layout, record.to) != 0:
			continue
		var doors: Array = []
		if MapPresentation.secret_door(catalogue.room_table.exit_of(record.from, record.dir)):
			doors.append([record.from, record.dir])
		var near: float = trail
		var far: float = trail
		var sides: Array[int] = []
		for crossing: PathRecord.Crossing in record.crossings:
			sides.append(crossing.side)
		if PathRules.road_in_line(layout, record.from, record.dir, record.to, sides):
			near = MapPresentation.road(catalogue, overlay, record.from, record.dir).get("width", trail)
			far = MapPresentation.road(catalogue, overlay, record.to, Grid.SIDES[record.enter_side]).get("width", trail)
		var step: float = (far - near) / float(record.crossings.size() - 1)
		var cells: Array[Vector2i] = []
		var roads := PackedColorArray()
		var offsets: Array = []
		for index: int in range(record.cells.size()):
			var coming: PathRecord.Crossing = record.crossings[index]
			var leaving: PathRecord.Crossing = record.crossings[index + 1]
			var widths := Color(0, 0, 0, 0)
			var bytes := PackedByteArray([RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO])
			var into: int = (coming.side + 2) % 4
			var before: float = near + step * float(index)
			var after: float = near + step * float(index + 1)
			widths[into] = before
			bytes[into] = path_offset_byte(into, coming.offset, before)
			widths[leaving.side] = after
			bytes[leaving.side] = path_offset_byte(leaving.side, leaving.offset, after)
			cells.append(record.cells[index])
			roads.append(widths)
			offsets.append(bytes)
		found.append({"from": record.from, "to": record.to, "doors": doors, "cells": cells, "roads": roads, "offsets": offsets})
	return found

static func path_offset_byte(side: int, offset: float, width: float) -> int:
	var units: float = offset * Grid.SIZE
	if side % 2 == 0:
		units = -units
	var reach: float = maxf(Grid.SIZE * 0.5 - width * 0.5 - PathRecord.CORNER_CLEAR, 0.0)
	units = clampf(units, -reach, reach)
	return clampi(roundi(units * RoadOffsets.OFFSET_STEP) + RoadOffsets.OFFSET_ZERO, 0, 255)


static func road_records(catalogue: MapCatalogue, layout: MapLayout) -> Dictionary:
	var found: Dictionary = {}
	for id: String in road_rooms(catalogue, layout):
		var cell: Variant = RoadFacts.centred_cell(layout, id)
		if cell == null:
			found[id] = {"ro": RoadOffsets.zero()}
			continue
		var shot: Dictionary = RoadFacts.snapshot(catalogue, layout, id)
		if shot.is_empty():
			continue
		var record: Dictionary = {"ro": RoadOffsets.offsets(shot), "rc": cell}
		if not (shot["near"] as PackedStringArray).is_empty():
			record["rs"] = kept_snapshot(shot)
		found[id] = record
	return found

static func kept_snapshot(shot: Dictionary) -> Dictionary:
	var sides: Array = []
	for here: Dictionary in shot["sides"]:
		var kept: Dictionary = here.duplicate()
		var crossings: Array = []
		for at: Vector2 in here["crossing"] as PackedVector2Array:
			crossings.append(null if is_nan(at.x) or is_nan(at.y) else at)
		kept["crossing"] = crossings
		sides.append(kept)
	var result: Dictionary = shot.duplicate()
	result["sides"] = sides
	return result

static func tile_record(catalogue: MapCatalogue, data: Dictionary, id: String) -> Dictionary:
	var ground: Array = room_ground(catalogue, data, id)
	var widths: Color = ground[2]
	if is_nan(widths.r + widths.g + widths.b + widths.a):
		push_error("GroundModel: room %s has a road style the land does not know" % id)
		widths = Color(0, 0, 0, 0)
	var record: Dictionary = {"tt": ground[0], "tk": int(ground[1])}
	if widths != Color(0, 0, 0, 0):
		record["tw"] = widths
	if ground[3]:
		record["ts"] = secret_sides(catalogue, id)
	return record

static func road_rooms(catalogue: MapCatalogue, layout: MapLayout) -> PackedStringArray:
	var found: PackedStringArray = []
	for id: String in catalogue.room_table.ids():
		var exits: Dictionary = catalogue.room_table.exits(id)
		var any: bool = false
		var road: int = -1
		for side: String in RoadOffsets.SIDES:
			if not exits.has(side):
				continue
			var entry: Dictionary = exits[side]
			if entry.is_empty():
				continue
			if (entry.get("flags", []) as Array).has("ROAD"):
				any = true
				break
			if road < 0:
				road = 1 if catalogue.field(id, "terrain", "FIELD") == "ROAD" else 0
			if road == 1:
				any = true
				break
		if any and layout.frame_of(id) == MapLayout.WORLD and not layout.deathtrap(id) and layout.storey_in_space(id) == 0 \
				and layout.storey_of(id) == 0:
			found.append(id)
	return found


static func room_ground(catalogue: MapCatalogue, data: Dictionary, key: String) -> Array:
	var terrain: String = PlaceFloor.terrain_of(catalogue, key)
	var colour: Variant = Vocab.ground_colour(terrain)
	var style: Variant = null
	var styled: bool = false
	var own: Dictionary = {}
	var rooms: Variant = data.get("rooms")
	if rooms is Dictionary and (rooms as Dictionary).has(key):
		own = rooms[key]
	var region: String = ""
	if own.has("region"):
		region = str(own["region"])
	else:
		var areas: Variant = data.get("areas")
		if areas is Dictionary:
			region = str(((areas as Dictionary).get(catalogue.field(key, "area", ""), {}) as Dictionary).get("region", ""))
	for patch: Variant in [(data.get("terrain", {}) as Dictionary).get(terrain), (data.get("regions", {}) as Dictionary).get(region), own]:
		if not patch is Dictionary:
			continue
		if (patch as Dictionary).has("ground_color"):
			colour = patch["ground_color"]
		if (patch as Dictionary).has("road_style"):
			style = patch["road_style"]
			styled = true
	var street_areas: Variant = data.get("areas")
	var street: String = MaterialRule.street_floor(terrain, (street_areas as Dictionary).get(catalogue.field(key, "area", "")) if street_areas is Dictionary else null, own,
		PlacePeople.read_culture(catalogue, key))
	if not street.is_empty() and not WallKitRule.roofed(terrain, own):
		var laid: Dictionary = MaterialRule.street_patch(street, {})
		if laid.has("ground_color") and not own.has("ground_color"):
			colour = laid["ground_color"]
		if laid.has("road_style") and not own.has("road_style"):
			style = laid["road_style"]
			styled = true
	var tint := Color(str(colour))
	var widths := Color(0, 0, 0, 0)
	var secret_road: bool = false
	var exits: Dictionary = catalogue.room_table.exits(key)
	for side: int in range(4):
		var entry: Dictionary = exits.get(Grid.SIDES[side], {})
		if entry.is_empty() or (terrain != "ROAD" and not (entry.get("flags", []) as Array).has("ROAD")):
			continue
		var width: float = road_width(catalogue, terrain, entry, catalogue.room_table.outgoing(key, Grid.SIDES[side]), style, styled)
		if is_nan(width) or width >= 0.0:
			widths[side] = width
			secret_road = secret_road or MapPresentation.secret_door(entry)
	return [tint, int(GroundKinds.TYPES.get(terrain, 0)), widths, secret_road]

static func road_width(catalogue: MapCatalogue, terrain: String, entry: Dictionary, leads: Array[String], style: Variant, styled: bool) -> float:
	if not MapPresentation.visible_exit(entry):
		return -1.0
	var road_to_road: bool = false
	if terrain == "ROAD":
		for target: String in leads:
			if catalogue.room_table.field(target, "terrain") == "ROAD":
				road_to_road = true
	if not road_to_road and not "ROAD" in entry["flags"]:
		return -1.0
	var name: String = "dirt" if terrain == "ROAD" else "trail"
	if terrain in ["CITY", "INDOORS"]:
		name = "paved"
	elif terrain in ["HILLS", "MOUNTAINS", "TUNNEL", "CAVERN"]:
		name = "gravel"
	if styled:
		name = str(style)
	if not MapPresentation.ROAD_WIDTH.has(name):
		return NAN
	return float(MapPresentation.ROAD_WIDTH[name])

static func secret_sides(catalogue: MapCatalogue, id: String) -> int:
	var exits: Dictionary = catalogue.room_table.exits(id)
	var bits: int = 0
	for side: int in range(4):
		if MapPresentation.secret_door(exits.get(Grid.SIDES[side], {})):
			bits |= 1 << side
	return bits
