class_name LayoutLand
extends RefCounted



static func place_under_bridges(layout: MapLayout) -> void:
	for id: String in layout.land.under:
		layout.places.local.erase(id)
	layout.land.under.clear()
	var moved: Dictionary[String, Array] = {}
	var stored: Variant = layout.found_moves.get("under")
	if stored is Dictionary and stored_under_holds(layout, stored) and not hand_bridge_missed(layout, stored):
		moved.assign(stored)
	else:
		if stored is Dictionary:
			layout.found_moves["refused"] = "under"
		moved = rivers_under(layout)
	if moved.is_empty():
		return
	var cells: Dictionary = layout.own_world_cells()
	for id: String in moved:
		var bridge: String = moved[id][0]
		var to: Vector3i = layout.cell_of(bridge)
		RectIndex.leave(cells, id, layout.cells_under(id))
		layout.places.local[id] = to
		layout.rects.centres.erase(id)
		RectIndex.enter(cells, id, layout.cells_under(id))
		layout.land.under[id] = moved[id]
	layout.version += 1

static func hand_bridge_missed(layout: MapLayout, stored: Dictionary) -> bool:
	for id: String in layout.places.moved:
		if not stored.has(id) and not hand_river_under(layout, id, {}).is_empty():
			return true
		if over_by_hand(layout, id) and layout.frame_of(id) == MapLayout.WORLD:
			for room: String in layout.rooms_at(MapLayout.WORLD, layout.cell_of(id)):
				if room != id and not stored.has(room) and not layout.places.moved.has(room) and not layout.water(room):
					return true
		if str((layout.places.moved[id] as Dictionary).get("by", "")) != "hand" or not layout.rooms.has(id) \
				or layout.frame_of(id) != MapLayout.WORLD or layout.water(id) or layout.deathtrap(id):
			continue
		for room: String in layout.rooms_at(MapLayout.WORLD, layout.cell_of(id)):
			if room != id and layout.water(room) and not stored.has(room) and not layout.places.moved.has(room) \
					and not across(layout, room, waters_of(layout, room)).is_empty():
				return true
	return false

static func over_by_hand(layout: MapLayout, id: String) -> bool:
	if str(layout.places.moved.get(id, {}).get("by", "")) != "hand" or layout.water(id) or layout.deathtrap(id):
		return false
	var entry: Variant = layout.places.hand.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("over", false))

static func afloat_by_hand(layout: MapLayout, id: String) -> bool:
	if str(layout.places.moved.get(id, {}).get("by", "")) != "hand" or layout.water(id):
		return false
	var entry: Variant = layout.places.hand.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("afloat", false))

static func rivers_under(layout: MapLayout) -> Dictionary[String, Array]:
	var moved: Dictionary[String, Array] = {}
	var taken: Dictionary[String, bool] = {}
	for id: String in layout.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.places.moved.has(id) or layout.kept(id):
			continue
		var river: bool = layout.water(id)
		var waters: Array[String] = waters_of(layout, id)
		var found: Array = []
		for a: String in waters:
			for b: String in waters:
				if a >= b or not found.is_empty():
					continue
				var from: Vector3i = layout.cell_of(a)
				var to: Vector3i = layout.cell_of(b)
				var step: Vector3i = to - from
				if step.z != 0 or not ((absi(step.x) == 2 and step.y == 0) or (absi(step.y) == 2 and step.x == 0)):
					continue
				var middle: Vector3i = from + step / 2
				if layout.cell_of(id) == middle or RectIndex.joined(layout, a, b):
					continue
				for room: String in layout.rooms_at(MapLayout.WORLD, middle):
					if not layout.water(room) and not layout.deathtrap(room) and not taken.has(room) \
							and (river or room in ExitRule.of_room(layout.rooms, id, "up")):
						found = [room, a, b]
						break
		if found.is_empty() and not river:
			var cell: Vector3i = layout.cell_of(id)
			for room: String in layout.rooms_at(MapLayout.WORLD, cell):
				if room == id or taken.has(room) or not over_by_hand(layout, room) or layout.cell_of(room) != cell:
					continue
				var sides: Array[String] = []
				for direction: String in MapLayout.HORIZONTAL:
					for other: String in ExitRule.of_room(layout.rooms, id, direction):
						if other != room and other != id and layout.frame_of(other) == MapLayout.WORLD \
								and layout.cell_of(other).distance_squared_to(cell) == 1 and not sides.has(other):
							sides.append(other)
				for a: String in sides:
					for b: String in sides:
						if found.is_empty() and a < b and layout.cell_of(a) + layout.cell_of(b) == cell * 2:
							found = [room, a, b]
		var pair: Array = across(layout, id, waters) if found.is_empty() and river else []
		if not pair.is_empty():
			for room: String in layout.rooms_at(MapLayout.WORLD, layout.cell_of(id)):
				if room != id and not layout.water(room) and not layout.deathtrap(room) and not taken.has(room) \
						and str(layout.places.moved.get(room, {}).get("by", "")) == "hand":
					found = [room, pair[0], pair[1]]
					break
		if not found.is_empty():
			moved[id] = found
			taken[str(found[0])] = true
	for id: String in layout.places.moved:
		if moved.has(id):
			continue
		var under: Array = hand_river_under(layout, id, taken)
		if not under.is_empty():
			moved[id] = under
			taken[str(under[0])] = true
	return moved

static func waters_of(layout: MapLayout, id: String) -> Array[String]:
	var waters: Array[String] = []
	for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
		for other: String in ExitRule.of_room(layout.rooms, id, direction):
			if other != id and not waters.has(other) and layout.frame_of(other) == MapLayout.WORLD and layout.water(other):
				waters.append(other)
	return waters

static func across(layout: MapLayout, id: String, waters: Array[String]) -> Array:
	var here: Vector3i = layout.cell_of(id)
	for a: String in waters:
		for b: String in waters:
			if a < b and layout.cell_of(a) + layout.cell_of(b) == here * 2 and layout.cell_of(a).distance_squared_to(here) == 1:
				return [a, b]
	return []

static func hand_river_under(layout: MapLayout, id: String, taken: Dictionary) -> Array:
	if str((layout.places.moved.get(id, {}) as Dictionary).get("by", "")) != "hand" or not layout.rooms.has(id) \
			or layout.frame_of(id) != MapLayout.WORLD or not layout.water(id) or layout.deathtrap(id):
		return []
	var cell: Vector3i = layout.cell_of(id)
	var bridge: String = ""
	for room: String in layout.rooms_at(MapLayout.WORLD, cell):
		if room != id and layout.is_bridge(room) and not layout.water(room) and not layout.deathtrap(room) \
				and not taken.has(room):
			bridge = room
			break
	if bridge.is_empty():
		return []
	var waters: Array[String] = []
	for direction: String in MapLayout.HORIZONTAL:
		for other: String in ExitRule.of_room(layout.rooms, id, direction):
			if other != id and not waters.has(other) and layout.frame_of(other) == MapLayout.WORLD and layout.water(other) \
					and layout.cell_of(other).distance_squared_to(cell) == 1:
				waters.append(other)
	if waters.is_empty():
		return []
	return [bridge, waters[0], waters[1] if waters.size() > 1 else waters[0]]

static func stored_under_holds(layout: MapLayout, stored: Dictionary) -> bool:
	var taken: Dictionary[String, bool] = {}
	for id: Variant in stored:
		var entry: Array = stored[id]
		var river: String = str(id)
		if entry.size() < 3 or not layout.rooms.has(river):
			return false
		var bridge: String = str(entry[0])
		var by_hand: bool = layout.places.moved.has(river) and str(hand_river_under(layout, river, {})) == str(entry.slice(0, 3))
		if taken.has(bridge) or layout.frame_of(river) != MapLayout.WORLD or (layout.places.moved.has(river) and not by_hand) or layout.kept(river):
			return false
		taken[bridge] = true
		for other: Variant in entry.slice(0, 3):
			if not layout.rooms.has(str(other)) or layout.frame_of(str(other)) != MapLayout.WORLD:
				return false
		if layout.water(bridge) or layout.deathtrap(bridge):
			return false
	return true

static func use_land(layout: MapLayout, sampler: Callable) -> void:
	layout.land.sampler = sampler
	LandRead.sync_ground(layout)

static func deck_over(layout: MapLayout, id: String) -> String:
	var river: String = LandRead.under_bridge(layout, id)
	if not river.is_empty():
		return river
	if not layout.rooms.has(id):
		return ""
	var frame: StringName = layout.frame_of(id)
	for other: String in layout.rooms_at(frame, layout.cell_of(id)):
		if other != id and (layout.land.decks.has(other) or layout.room_name(other).containsn("bridge")) \
				and layout.ground.room_floor(other) > layout.ground.room_floor(id) + UNDER_DECK_LEAST \
				and RectIndex.rects_overlap(layout.rect_of(id), layout.rect_of(other)):
			return other
	return ""

const UNDER_DECK_LEAST: float = 1.2

static func bank_side(layout: MapLayout, id: String) -> int:
	var entry: Array = layout.land.under[id]
	var run: Vector3i = layout.cell_of(str(entry[2])) - layout.cell_of(str(entry[1]))
	var candidates: Array[int] = [1, 3]
	if run.x == 0:
		candidates = [0, 2]
	var ends: Array[int] = []
	for side: int in range(4):
		if not ExitRule.of_room(layout.rooms, str(entry[0]), MapLayout.HORIZONTAL[side]).is_empty():
			ends.append(side)
	if ends.is_empty():
		return candidates[0]
	var sides: Array[int] = []
	for side: int in ends:
		if side in candidates:
			sides.append(side)
	if sides.is_empty():
		sides = ends
	if layout.land.bank_words == null:
		layout.land.bank_words = RuleSettings.of(layout).regex("bank_words")
	if layout.land.way_words == null:
		layout.land.way_words = RuleSettings.of(layout).regex("way_words")
	for room: String in [id, str(entry[0])]:
		var said: Array = ((layout.rooms[room] as Dictionary).get("fields", {}) as Dictionary).get("description", []) if layout.rooms.has(room) else []
		var words: String = str(said[0]) if not said.is_empty() else ""
		for sentence: String in RoomWays.sentences(words):
			var lowered: String = RoomWords.normalize(sentence)
			if layout.land.way_words.search(lowered) == null:
				continue
			for found: RegExMatch in layout.land.bank_words.search_all(lowered):
				var named: int = MapLayout.HORIZONTAL.find(found.get_string(1).to_lower())
				if named in sides:
					return named
	return sides[0]

static func bridge_ways(layout: MapLayout) -> Dictionary[String, Dictionary]:
	var result: Dictionary[String, Dictionary] = {}
	for id: String in layout.land.under:
		var bridge: String = str(layout.land.under[id][0])
		if not layout.rooms.has(bridge):
			continue
		var side: int = bank_side(layout, id)
		var rise: float = snappedf(layout.ground.room_floor(bridge) - layout.ground.room_floor(id), 0.01)
		var up: bool = bridge in ExitRule.of_room(layout.rooms, id, "up")
		if up:
			result[id + ":up"] = {"side": side, "to": bridge, "rise": rise, "joined": true, "up": true}
		if id in ExitRule.of_room(layout.rooms, bridge, "down"):
			result[bridge + ":down"] = {"side": side, "to": id, "rise": -rise, "joined": true, "up": up}
	return result

static func apply_elevation(layout: MapLayout, solved: Dictionary) -> void:
	layout.land.elevation.assign(solved.get("heights", {}))
	layout.land.elevation_records.assign(solved.get("records", {}))
	layout.land.border_ways.assign(solved.get("ways", {}))
	layout.land.border_ways.merge(bridge_ways(layout))
	layout.land.ledge_rooms.clear()
	for key: String in layout.land.border_ways:
		if bool(layout.land.border_ways[key].get("ledge", false)) or bool(layout.land.border_ways[key].get("eased", false)):
			layout.land.ledge_rooms[key.get_slice(":", 0)] = true
	layout.elevation_groups.assign(solved.get("groups", []))
	layout.elevation_counts = (solved.get("counts", {}) as Dictionary).duplicate(true)
	layout.elevation_version += 1
	if layout.frames.spaces.is_empty():
		return
	var started: int = Time.get_ticks_usec()
	var ground: Variant = solved.get("ground")
	LayoutPlacement.stand_spaces(layout, ground if ground is Callable else Callable())
	LayoutSeat.realise(layout)
	layout.version += 1
	layout.apply_ms["stand"] = snappedf((Time.get_ticks_usec() - started) / 1000.0, 0.1)

static func clear_elevation(layout: MapLayout) -> void:
	layout.land.elevation.clear()
	layout.land.elevation_records.clear()
	layout.land.border_ways.clear()
	layout.land.ledge_rooms.clear()
	layout.elevation_groups.clear()
	layout.elevation_counts = {}
	layout.elevation_version += 1

static func set_land(layout: MapLayout, sampler: Callable) -> void:
	LandRead.take_land(layout, sampler)

const UNDER_LAND: Array[String] = ["TUNNEL", "CAVERN", "UNDERWATER"]


const BRIDGE_SHEET: float = 0.6
const BRIDGE_DROP: float = 4.5

static func miniature_on_land(layout: MapLayout, space: StringName) -> bool:
	if not layout.miniature_space(space):
		return false
	var record: Dictionary = layout.space(space)
	if layout.frame_of(SpaceSchema.front_room(record)) != MapLayout.WORLD:
		return false
	var nested: Array[StringName] = [space]
	var k: int = 0
	while k < nested.size():
		var here: StringName = nested[k]
		k += 1
		if not SpaceRead.members_at(layout, here, int(layout.space(here).get("front_level", 0)) - 1).is_empty():
			return false
		for other: StringName in SpaceNesting.nested_in(layout, here):
			if not other in nested:
				nested.append(other)
	return true

static func ground_cells(layout: MapLayout, space: StringName, cells: Array) -> Array[Vector3i]:
	if str(layout.space(space).get("display", "")) != "miniature":
		var every: Array[Vector3i] = []
		every.assign(cells)
		return every
	return cells_taken(cells, room_rects(layout, space))

static func cells_taken(cells: Array, rects: Array[Rect2]) -> Array[Vector3i]:
	var taken: Dictionary[Vector2i, bool] = {}
	for rect: Rect2 in rects:
		for cell: Vector3i in RectIndex.rect_cells(rect, 0):
			taken[Vector2i(cell.x, cell.y)] = true
	var found: Array[Vector3i] = []
	for cell: Vector3i in cells:
		if taken.has(Vector2i(cell.x, cell.y)):
			found.append(cell)
	return found

static func room_rects(layout: MapLayout, space: StringName) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var nested: Array[StringName] = [space]
	var k: int = 0
	while k < nested.size():
		var here: StringName = nested[k]
		k += 1
		var placed: Transform3D = layout.frame_transform(here)
		for id: String in SpaceRead.members_of(layout, here):
			if not layout.rooms.has(id):
				continue
			if layout.realised(id):
				rects.append(layout.rect_of(id))
				continue
			if here != space:
				continue
			var authored: Rect2 = RectIndex.authored_rect(layout, id)
			var low := Vector2(INF, INF)
			var high := Vector2(-INF, -INF)
			for corner: Vector2 in [authored.position, authored.end, Vector2(authored.position.x, authored.end.y), Vector2(authored.end.x, authored.position.y)]:
				var at: Vector3 = placed * Vector3(corner.x * Grid.SIZE, 0.0, -corner.y * Grid.SIZE)
				low = low.min(Vector2(at.x, -at.z) / Grid.SIZE)
				high = high.max(Vector2(at.x, -at.z) / Grid.SIZE)
			rects.append(Rect2(low, high - low))
		for other: StringName in SpaceNesting.nested_in(layout, here):
			if not other in nested:
				nested.append(other)
	return rects

static func land_rooms(layout: MapLayout, space: StringName) -> bool:
	var record: Dictionary = layout.space(space)
	var said: String = str((record.get("entry", {}) as Dictionary).get("land", ""))
	if said == "rooms":
		return true
	if said == "seat" or record.is_empty():
		return false
	if not record.has("land_rooms_by_rule"):
		record["land_rooms_by_rule"] = land_rooms_by_rule(layout, space)
	return bool(record["land_rooms_by_rule"])

const LAND_ROOM_SCALE: float = 0.3

static func land_rooms_by_rule(layout: MapLayout, space: StringName) -> bool:
	var record: Dictionary = layout.space(space)
	if float(record.get("scale", 1.0)) < LAND_ROOM_SCALE or (record.get("entry", {}) as Dictionary).has("model"):
		return false
	if record.get("parent", MapLayout.WORLD) != MapLayout.WORLD or bool(record.get("inside", false)) \
			or str((record.get("level", {}) as Dictionary).get("floor", "")) != "cells" or not miniature_on_land(layout, space):
		return false
	var members: Array = record.get("members", [])
	var rects: Array[Rect2] = []
	for member: Variant in members:
		var room: String = str(member)
		if layout.terrain_of(room) in UNDER_LAND or layout.frame_of(room) != MapLayout.WORLD or layout.storey_of(room) != 0:
			return false
		var rect: Rect2 = layout.rect_of(room).grow(-0.01)
		for other: Rect2 in rects:
			if other.intersects(rect):
				return false
		if not layout.is_free(rect, MapLayout.WORLD, 0, members):
			return false
		rects.append(rect)
	return not rects.is_empty()

static func baked_level(ground: GroundHeight, id: String) -> float:
	if ground.land.surface == null or ground.land.source != GroundHeight.Source.FINE:
		return NAN
	var entry: Variant = ground.land.surface.room_heights.get(id)
	return float((entry as Dictionary)["level"]) if entry is Dictionary and (entry as Dictionary).has("level") else NAN

static func space_level(ground: GroundHeight, space: StringName) -> float:
	if ground.land.surface == null or ground.land.source != GroundHeight.Source.FINE:
		return NAN
	var entry: Variant = ground.land.surface.space_heights.get(str(space))
	return float((entry as Dictionary)["level"]) if entry is Dictionary and (entry as Dictionary).has("level") else NAN

static func space_meets(ground: GroundHeight, space: StringName) -> Array:
	if ground.land.surface == null or ground.land.source != GroundHeight.Source.FINE:
		return []
	var entry: Variant = ground.land.surface.space_heights.get(str(space))
	return (entry as Dictionary).get("meets", []) if entry is Dictionary and (entry as Dictionary).get("meets") is Array else []

static func baked_floor(ground: GroundHeight, id: String) -> float:
	var map: MapLayout = ground.layout()
	if map == null or not map.realised(id) or is_nan(baked_level(ground, id)):
		return NAN
	var entry: Dictionary = ground.land.surface.room_heights[id]
	return float(entry.get("stand", entry["floor"]))

static func miniature_ground(layout: MapLayout, record: Dictionary) -> String:
	var stated: String = str((record.get("entry", {}) as Dictionary).get("ground", ""))
	if not stated.is_empty():
		return stated
	var counts: Dictionary[String, int] = {}
	var best: String = "FIELD"
	for member: Variant in record.get("members", []):
		var id: String = str(member)
		if not layout.rooms.has(id):
			continue
		var terrain: String = layout.terrain_of(id)
		if Vocab.has_terrain("built_or_dug", terrain) or terrain in Vocab.terrain("water"):
			continue
		counts[terrain] = counts.get(terrain, 0) + 1
		if counts[terrain] > counts.get(best, 0):
			best = terrain
	return best

static func standing_miniatures(layout: MapLayout) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if layout.frames.spaces.is_empty():
		return found
	var rivers: Dictionary[String, bool] = {}
	for river: String in layout.land.under:
		rivers[str(layout.land.under[river][0])] = true
	for space: StringName in SpaceRead.space_ids(layout):
		if not miniature_on_land(layout, space):
			continue
		var record: Dictionary = layout.space(space)
		var dry: bool = false
		for member: Variant in record.get("members", []):
			var id: String = str(member)
			if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.cell_of(id).z != 0:
				continue
			if absf(layout.ground.band_lift(id)) > 0.01 or layout.terrain_of(id) in UNDER_LAND:
				continue
			if layout.is_deck(id) or rivers.has(id) or layout.water(id):
				continue
			dry = true
			break
		if dry:
			found.append({"space": space, "rect": FootRead.footprint_rect(layout, space), "terrain": miniature_ground(layout, record)})
	return found

static func find_decks(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	return decks_among(catalogue, overlay, bank_pairs(layout))

static func bank_pairs(layout: MapLayout) -> Dictionary:
	var result: Dictionary = {}
	for id: String in layout.rooms:
		if not layout.water(id) or layout.deathtrap(id):
			continue
		var pairs: Array = []
		for side: int in [0, 1]:
			var one: String = land_across(layout, id, MapLayout.HORIZONTAL[side])
			var other: String = land_across(layout, id, MapLayout.HORIZONTAL[side + 2])
			if one.is_empty() or other.is_empty():
				continue
			var roads: int = 0
			for direction: String in [MapLayout.HORIZONTAL[side], MapLayout.HORIZONTAL[side + 2]]:
				if "ROAD" in (layout.rooms[id]["exits"].get(direction, {}) as Dictionary).get("flags", []):
					roads += 1
			pairs.append([one, other, roads])
		if not pairs.is_empty():
			result[id] = pairs
	return result

static func decks_among(catalogue: MapCatalogue, overlay: MapOverlay, banks: Dictionary) -> Dictionary:
	var decks: Dictionary = {}
	for id: Variant in banks:
		for prop: String in overlay.room_props(catalogue, str(id)):
			if MapOverlay.is_span(PropNames.kind_of(prop)):
				decks[str(id)] = banks[id]
				break
	return decks

static func bridges_among(catalogue: MapCatalogue, overlay: MapOverlay) -> Array[String]:
	var found: Array[String] = []
	if overlay == null:
		return found
	var entries: Dictionary = overlay.rooms()
	for id: String in catalogue.rooms:
		var room: Dictionary = catalogue.rooms[id]
		var may: bool = str(room.get("name", "")).containsn("bridge") or catalogue.field(id, "description").containsn("bridge")
		var stated: Variant = entries.get(id)
		if not may and stated is Dictionary:
			for list: String in ["add", "props", "hand"]:
				var values: Variant = (stated as Dictionary).get(list)
				if not values is Array:
					continue
				for value: Variant in values:
					var named: String = str((value as Dictionary).get("prop", "")) if value is Dictionary else str(value)
					if MapOverlay.is_span(PropNames.kind_of(named)):
						may = true
		if not may:
			continue
		for prop: String in overlay.room_props(catalogue, id):
			if MapOverlay.is_span(PropNames.kind_of(prop)):
				found.append(id)
				break
	return found

static func stored_banks(catalogue: MapCatalogue, overlay: MapOverlay) -> Variant:
	var found: Dictionary = overlay.found if overlay != null else {}
	if not str(RoomPositions.found_holds(found).get("state", "")).is_empty():
		return null
	var bound: Dictionary = {}
	var rooms: Dictionary = found.get("rooms", {})
	for id: Variant in rooms:
		var said: Variant = (rooms[id] as Dictionary).get("found", {}).get("banks") if rooms[id] is Dictionary else null
		if not said is Array:
			continue
		var pairs: Array = []
		for pair: Variant in said:
			if not pair is Array or (pair as Array).size() != 3:
				return null
			pairs.append([OverlayKeys.found_room(str(pair[0]), catalogue), OverlayKeys.found_room(str(pair[1]), catalogue), int(pair[2])])
		bound[str(id)] = pairs
	var ordered: Dictionary = {}
	for id: String in catalogue.rooms:
		if bound.has(id):
			ordered[id] = bound[id]
	if ordered.size() != bound.size():
		return null
	return ordered

static func land_across(layout: MapLayout, id: String, direction: String) -> String:
	for other: String in ExitRule.of_room(layout.rooms, id, direction):
		if other != id and not layout.water(other) and not layout.deathtrap(other):
			return other
	return ""
