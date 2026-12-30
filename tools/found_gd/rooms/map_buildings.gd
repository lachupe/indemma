class_name MapBuildings
extends RefCounted


var catalogue: MapCatalogue
var overlay: MapOverlay
var _keys: Dictionary[String, String] = {}
var _buildings: Dictionary[String, Dictionary] = {}

func configure(map_data: MapCatalogue, visual_data: MapOverlay) -> void:
	catalogue = map_data
	overlay = visual_data
	_keys.clear()
	_buildings.clear()
	_rock.clear()
	_street.clear()
	SkyRule.forget(catalogue)

static func records(catalogue_data: MapCatalogue, overlay_data: MapOverlay) -> Dictionary:
	var index := MapBuildings.new()
	index.configure(catalogue_data, overlay_data)
	var keys: Dictionary = {}
	var clusters: Dictionary = {}
	for room: Variant in catalogue_data.room_table.ids():
		var id: String = str(room)
		var own: String = index.key_of(id)
		if own.is_empty():
			continue
		keys[id] = own
		if not clusters.has(own):
			var cluster: Dictionary = index.building(own).duplicate()
			cluster["roof"] = roof_facts(catalogue_data, overlay_data, cluster["rooms"], cluster["cells"], cluster["rooms"])
			clusters[own] = cluster
	return {"keys": keys, "clusters": clusters, "holes": hole_records(catalogue_data, overlay_data)}

static func hole_records(catalogue_data: MapCatalogue, overlay_data: MapOverlay) -> Dictionary:
	var found: Dictionary = {}
	var layout: MapLayout = catalogue_data.layout
	if layout == null:
		return found
	var frames: Array[StringName] = [MapLayout.WORLD]
	frames.append_array(layout.frames.spaces.keys())
	for frame: StringName in frames:
		var records_here: Dictionary = {}
		for cell: Vector3i in SpaceNesting.holes(layout, frame):
			var flanking: Array[String] = []
			for side: int in range(4):
				var beyond: Vector3i = cell + Grid.OFFSETS[side]
				for room: String in layout.taken_by(RectIndex.cell_rect(beyond), frame, beyond.z):
					if not room in flanking:
						flanking.append(room)
			records_here[SpaceRead.hole_key(cell)] = hole_record(catalogue_data, overlay_data, cell, flanking)
		if not records_here.is_empty():
			found[str(frame)] = records_here
	return found

static func hole_record(catalogue_data: MapCatalogue, overlay_data: MapOverlay, cell: Vector3i, flanking: Array[String]) -> Dictionary:
	return {"flanking": flanking, "roof": roof_facts(catalogue_data, overlay_data, [], [cell], flanking)}

static func roof_facts(catalogue_data: MapCatalogue, overlay_data: MapOverlay, rooms: Array, cells: Array, around: Array) -> Dictionary:
	var own: Array[String] = []
	for room: Variant in rooms:
		if not str(room) in own:
			own.append(str(room))
	var near: Array[String] = []
	for room: Variant in around:
		if catalogue_data.room_table.has(str(room)) and not str(room) in near:
			near.append(str(room))
	var smial: bool = Settlements.is_smial(catalogue_data, overlay_data, own)
	var house: Dictionary = DoorLook.house_record(catalogue_data, overlay_data, house_plan(catalogue_data, rooms, cells))
	return {"ways": ways_out(catalogue_data, rooms, cells, cells), "smial": smial,
		"elven_roof": Settlements.nearest_named(catalogue_data, near, func(room: String) -> String: return overlay_data.stated(catalogue_data, room, "elven_roof")),
		"culture_around": Settlements.culture_around(catalogue_data, overlay_data, near),
		"house": house, "model_over": model_over(smial, house),
		"keeps_inside": keeps_inside(catalogue_data, overlay_data, own), "domes": DomeRule.of_rooms(catalogue_data, overlay_data, own)}

static func model_over(smial: bool, house: Dictionary) -> bool:
	return smial or not str(house.get("model", "")).is_empty()

func forget_buildings() -> void:
	_keys.clear()
	_buildings.clear()
	_rock.clear()
	_street.clear()

static func encloses(catalogue_data: MapCatalogue, overlay_data: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var stated: Variant = overlay_data.resolve(catalogue_data, id).get("building", null)
	if stated is bool:
		return stated
	return SkyRule.on(catalogue_data, overlay_data, layout).look_sky(id) == SkyRule.ROOFED

static func doorless_wall(catalogue_data: MapCatalogue, overlay_data: MapOverlay, id: String, other: String, side: int,
		layout: MapLayout = null) -> String:
	if not catalogue_data.room_table.has(id) or not catalogue_data.room_table.has(other):
		return ""
	if not other in catalogue_data.room_table.leads(id, MapPresentation.SIDES[side]) \
			and not id in catalogue_data.room_table.leads(other, MapPresentation.SIDES[(side + 2) % 4]):
		return ""
	var mine: bool = encloses(catalogue_data, overlay_data, id, layout)
	var theirs: bool = encloses(catalogue_data, overlay_data, other, layout)
	if (mine and open_way(catalogue_data, id)) or (theirs and open_way(catalogue_data, other)):
		return ""
	if (under_ground(catalogue_data, id) and SkyRule.on(catalogue_data, overlay_data, layout).look_sky(id) != SkyRule.OPEN \
			and built_inside(catalogue_data, overlay_data, other, layout)) \
			or (under_ground(catalogue_data, other) and SkyRule.on(catalogue_data, overlay_data, layout).look_sky(other) != SkyRule.OPEN \
			and built_inside(catalogue_data, overlay_data, id, layout)):
		return "stone"
	if built_inside(catalogue_data, overlay_data, id, layout) and built_inside(catalogue_data, overlay_data, other, layout):
		if one_space(catalogue_data, id, other):
			return ""
		if mine and theirs or corridor_named(catalogue_data, id) or corridor_named(catalogue_data, other):
			return "stone"
		return ""
	if mine == theirs:
		return ""
	var outside: String = other if mine else id
	return "stone" if SkyRule.on(catalogue_data, overlay_data, layout).look_sky(outside) == SkyRule.OPEN else ""

static func under_ground(catalogue_data: MapCatalogue, id: String) -> bool:
	return catalogue_data.field(id, "terrain", "") in ["TUNNEL", "CAVERN"]

static func built_inside(catalogue_data: MapCatalogue, overlay_data: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if open_way(catalogue_data, id) or under_ground(catalogue_data, id):
		return false
	if encloses(catalogue_data, overlay_data, id, layout):
		return true
	return catalogue_data.field(id, "terrain", "") == "INDOORS" and not natural_named(catalogue_data, id)

static func natural_named(catalogue_data: MapCatalogue, id: String) -> bool:
	for word: String in hall_name(catalogue_data, id).split(" ", false):
		if word in NATURAL_NAMES:
			return true
	return false

const NATURAL_NAMES: Array[String] = ["cave", "caves", "cavern", "grotto", "lair", "den", "pit", "crevice", "cleft", "chasm", "mine"]

static func corridor_named(catalogue_data: MapCatalogue, id: String) -> bool:
	return last_word(catalogue_data, id) in CORRIDOR_NOUNS

static func corridor_name(name: String) -> bool:
	return last_word_of(name) in CORRIDOR_NOUNS

const CORRIDOR_NOUNS: Array[String] = ["corridor", "passage", "passageway", "hallway", "gallery"]

static func one_space(catalogue_data: MapCatalogue, id: String, other: String) -> bool:
	if hall_name(catalogue_data, id) == hall_name(catalogue_data, other):
		return true
	var noun: String = last_word(catalogue_data, id)
	return noun in CORRIDOR_NOUNS and noun == last_word(catalogue_data, other) \
		and catalogue_data.field(id, "area", "") == catalogue_data.field(other, "area", "")

static func last_word(catalogue_data: MapCatalogue, id: String) -> String:
	return last_word_of(hall_name(catalogue_data, id))

static func last_word_of(given: String) -> String:
	var name: String = given.strip_edges().to_lower()
	var bracket: int = name.find("(")
	if bracket > 0:
		name = name.substr(0, bracket).strip_edges()
	var words: PackedStringArray = name.rstrip(".!?").split(" ", false)
	return words[words.size() - 1] if not words.is_empty() else ""

static func open_way(catalogue_data: MapCatalogue, id: String) -> bool:
	if catalogue_data.field(id, "terrain", "") == "ROAD":
		return true
	var settings: RuleSettings = RuleSettings.of_map(catalogue_data)
	var name: String = catalogue_data.room_table.name_of(id).to_lower()
	if settings.regex("building_names").search(name) != null:
		return false
	if settings.regex("open_way_names").search(name) != null:
		return true
	return settings.regex("open_way_words").search(catalogue_data.field(id, "description", "").to_lower()) != null

static func hall_name(catalogue_data: MapCatalogue, id: String) -> String:
	var name: String = catalogue_data.room_table.name_of(id).strip_edges().to_lower()
	for article: String in ["a ", "an ", "the "]:
		if name.begins_with(article):
			return name.substr(article.length()).strip_edges()
	return name

func stands(id: String) -> bool:
	if not key_of(id).is_empty():
		return true
	var space: StringName = catalogue.layout.space_of(id) if catalogue.room_table.has(id) else MapLayout.WORLD
	if space == MapLayout.WORLD:
		return false
	var record: Dictionary = catalogue.layout.space(space)
	return SpaceSchema.legend_house(record) and SpaceSchema.front_into(record) == id

func key_of(id: String) -> String:
	if not catalogue.drawn(id):
		return ""
	if _keys.has(id):
		return _keys[id]
	if not catalogue.room_table.has(id) or not housed(id) or lidless(id) \
			or RoomFacts.stands_aloft(catalogue, overlay, id) or on_street(id):
		_keys[id] = ""
		return ""
	var found: Array[String] = []
	var queue: Array[String] = [id]
	var seen: Dictionary[String, bool] = {id: true}
	var frame: StringName = catalogue.layout.space_of(id)
	while not queue.is_empty():
		var room: String = queue.pop_front()
		found.append(room)
		for target: String in joined(room):
			if not catalogue.drawn(target):
				continue
			if seen.has(target):
				continue
			seen[target] = true
			if housed(target) and not lidless(target) and catalogue.layout.space_of(target) == frame \
					and not RoomFacts.stands_aloft(catalogue, overlay, target) and not on_street(target):
				queue.append(target)
	if streets(found) and not sunk(found) and not under_rock(found):
		for room: String in found:
			_keys[room] = ""
		for building: Array[String] in off_streets(found):
			if ruined(catalogue, building) and not chosen_in(building):
				continue
			register(building)
		return _keys[id]
	if not sunk(found) and not under_rock(found) and not streets(found) and (not ruined(catalogue, found) or chosen_in(found)):
		register(found)
	else:
		for room: String in found:
			_keys[room] = ""
	return _keys[id]

var _street: Dictionary[String, bool] = {}

func on_street(id: String) -> bool:
	if not catalogue.layout.inside_instance(id):
		return false
	if not _street.has(id):
		var frame: StringName = catalogue.layout.space_of(id)
		var found: Array[String] = [id]
		var seen: Dictionary[String, bool] = {id: true}
		var at: int = 0
		while at < found.size():
			var room: String = found[at]
			at += 1
			for direction: String in catalogue.exits_of(room):
				for target: String in catalogue.room_table.leads(room, direction):
					if not seen.has(target) and catalogue.room_table.has(target) and catalogue.drawn(target) \
							and catalogue.layout.space_of(target) == frame and housed(target):
						seen[target] = true
						found.append(target)
		var street: bool = streets(found)
		var kept: Dictionary[String, bool] = {}
		if street:
			for building: Array[String] in off_streets(found):
				for room: String in building:
					kept[room] = true
		for room: String in found:
			_street[room] = street and not kept.has(room)
	return _street[id]

func joined(room: String) -> Array[String]:
	var found: Array[String] = []
	var inside: bool = catalogue.layout.inside_instance(room)
	for direction: String in catalogue.exits_of(room):
		for target: String in catalogue.room_table.leads(room, direction):
			if not target in found and (not inside or stacked(room, target)):
				found.append(target)
	if not inside:
		return found
	var space: StringName = catalogue.layout.space_of(room)
	for side: int in range(4):
		for other: Variant in catalogue.layout.beside(room, side):
			if catalogue.room_table.has(str(other)) and not str(other) in found and SpaceNesting.one_roof(catalogue.layout, space, room, str(other)):
				found.append(str(other))
	return found

func stacked(room: String, other: String) -> bool:
	var layout: MapLayout = catalogue.layout
	return layout.room_table.has(other) and layout.space_of(other) == layout.space_of(room) \
			and RectIndex.rects_overlap(layout.rect_of(room), layout.rect_of(other))

func housed(id: String) -> bool:
	if RoomFacts.up_a_tree(catalogue, overlay, id) and CaveRule.hollow_room(catalogue, overlay, id) \
			and not TypedRead.flag(overlay.resolve(catalogue, id), "building"):
		return false
	if encloses(catalogue, overlay, id):
		return true
	var one: Array[String] = [id]
	return ruined(catalogue, one) and chosen_in(one)

func chosen_in(rooms: Array[String]) -> bool:
	return rooms.any(func(room: String) -> bool: return not chosen(catalogue, overlay, room).is_empty())

static func chosen(catalogue_data: MapCatalogue, overlay_data: MapOverlay, room: String) -> Dictionary:
	if catalogue_data == null or overlay_data == null or not catalogue_data.room_table.has(room):
		return {}
	var said: Dictionary = overlay_data.resolve(catalogue_data, room)
	var path: String = str(said.get("house_model", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		return {"house_model": path}
	var in_place: Dictionary = TypedRead.dict(said, "house_in_place")
	if not in_place.is_empty():
		return {"house_in_place": in_place}
	var one: Array[String] = [room]
	var hut: String = Settlements.hut_model(catalogue_data, overlay_data, one)
	return {"hut": hut} if not hut.is_empty() else {}

const HEIGHT_TOLERANCE: float = 0.02

func same_house_group(a: String, b: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if layout.space_of(a) != layout.space_of(b) or layout.storey_of(a) != layout.storey_of(b):
		return false
	var ra: Dictionary = overlay.resolve(catalogue, a)
	var rb: Dictionary = overlay.resolve(catalogue, b)
	var group: String = TypedRead.text(ra, "house_group")
	var model: String = TypedRead.text(ra, "house_model")
	return not group.is_empty() and not model.is_empty() \
		and group == TypedRead.text(rb, "house_group") and model == TypedRead.text(rb, "house_model")

func by_height(group: Array[String]) -> Array[Array]:
	var layout: MapLayout = catalogue.layout
	var parts: Array[Array] = []
	var placed: Dictionary[String, bool] = {}
	var neighbours: Dictionary[String, Array] = {}
	for room: String in group:
		neighbours[room] = []
	for room: String in group:
		for target: String in joined(room):
			if neighbours.has(target):
				neighbours[room].append(target)
				neighbours[target].append(room)
	for first: String in group:
		if placed.has(first):
			continue
		placed[first] = true
		var height: float = minf(layout.scale_of(first), 1.0)
		var part: Array[String] = [first]
		var queue: Array[String] = [first]
		while not queue.is_empty():
			var room: String = queue.pop_front()
			for target: String in neighbours[room]:
				if not placed.has(target) and (absf(minf(layout.scale_of(target), 1.0) - height) <= HEIGHT_TOLERANCE
						or same_house_group(room, target)):
					placed[target] = true
					part.append(target)
					queue.append(target)
		parts.append(part)
	return parts

func register(group: Array[String]) -> void:
	for whole: Array[String] in by_height(group):
		for part: Array[String] in one_footprint_per_storey(whole):
			part.sort_custom(by_id)
			var own: String = part[0]
			_buildings[own] = describe(own, part)
			for room: String in part:
				_keys[room] = own

func one_footprint_per_storey(part: Array[String]) -> Array[Array]:
	var layout: MapLayout = catalogue.layout
	var pieces: Array[Array] = []
	if not layout.inside_instance(part[0]):
		pieces.append(part)
		return pieces
	var footprints: Array[Array] = storey_footprints(part)
	var footprint_of: Dictionary[String, int] = {}
	for i: int in range(footprints.size()):
		for room: String in footprints[i]:
			footprint_of[room] = i
	var taken: Dictionary[int, bool] = {}
	for first: int in range(footprints.size()):
		if taken.has(first):
			continue
		taken[first] = true
		var piece: Array[String] = []
		var storeys: Dictionary[int, bool] = {layout.storey_of(str(footprints[first][0])): true}
		var queue: Array[int] = [first]
		while not queue.is_empty():
			var index: int = queue.pop_front()
			piece.append_array(footprints[index])
			for room: String in footprints[index]:
				for target: String in joined(room):
					if not footprint_of.has(target) or taken.has(footprint_of[target]) or storeys.has(layout.storey_of(target)):
						continue
					taken[footprint_of[target]] = true
					storeys[layout.storey_of(target)] = true
					queue.append(footprint_of[target])
		pieces.append(piece)
	return pieces

func storey_footprints(part: Array[String]) -> Array[Array]:
	var layout: MapLayout = catalogue.layout
	var rooms: Array[String] = part.duplicate()
	rooms.sort_custom(by_id)
	var footprints: Array[Array] = []
	var seen: Dictionary[String, bool] = {}
	for first: String in rooms:
		if seen.has(first):
			continue
		seen[first] = true
		var footprint: Array[String] = [first]
		var queue: Array[String] = [first]
		while not queue.is_empty():
			var room: String = queue.pop_back()
			var rect: Rect2 = layout.rect_of(room).grow(MapLayout.RECT_EPSILON)
			for other: String in rooms:
				if not seen.has(other) and layout.storey_of(other) == layout.storey_of(room) and rect.intersects(layout.rect_of(other)):
					seen[other] = true
					footprint.append(other)
					queue.append(other)
		footprints.append(footprint)
	return footprints

const RUIN_NAMES: Array[String] = ["ruin", "ruins", "ruined", "roofless"]

static func keeps_inside(catalogue_data: MapCatalogue, overlay_data: MapOverlay, rooms: Array[String]) -> bool:
	for room: String in rooms:
		var stood: Dictionary = chosen(catalogue_data, overlay_data, room)
		if not stood.is_empty() and not has_inside(str(stood.get("house_model", stood.get("hut", "")))):
			return false
	if Settlements.house_inside(catalogue_data, overlay_data, rooms):
		return true
	return ruined(catalogue_data, rooms) and rooms.any(func(room: String) -> bool: return not chosen(catalogue_data, overlay_data, room).is_empty())

static func has_inside(path: String) -> bool:
	var row: Dictionary = TypedRead.dict(OverlaySchema.plain_designs(), path.trim_prefix("res://assets/").trim_suffix(".glb"))
	var said: Dictionary = TypedRead.dict(row, "inside")
	return said.is_empty() or 2 * int(said["solid"]) < int(said["places"])

static func ruined(catalogue_data: MapCatalogue, rooms: Array[String]) -> bool:
	for room: String in rooms:
		if catalogue_data.room_table.has(room) and MapPresentation.names_word(RoomWords.name_of(catalogue_data, room).to_lower(), RUIN_NAMES):
			return true
	return false

func under_rock(group: Array[String]) -> bool:
	if group.is_empty():
		return false
	if _rock.has(group[0]):
		return _rock[group[0]]
	var queue: Array[String] = group.duplicate()
	var seen: Dictionary[String, bool] = {}
	for room: String in group:
		seen[room] = true
	var flooded: Array[String] = []
	var open: bool = false
	var rock: bool = false
	while not queue.is_empty():
		var room: String = queue.pop_front()
		flooded.append(room)
		for direction: String in catalogue.exits_of(room):
			for target: String in catalogue.room_table.leads(room, direction):
				if not catalogue.drawn(target) or seen.has(target) or not catalogue.room_table.has(target):
					continue
				seen[target] = true
				if encloses(catalogue, overlay, target):
					queue.append(target)
					continue
				var sky: String = str(SkyRule.on(catalogue, overlay).look_sky(target))
				open = open or sky == SkyRule.OPEN
				rock = rock or sky == SkyRule.UNDERGROUND
	var result: bool = rock and not open
	for room: String in flooded:
		_rock[room] = result
	return result

func sunk(group: Array[String]) -> bool:
	for room: String in group:
		if SkyRule.on(catalogue, overlay).sky(room) == SkyRule.UNDERGROUND \
				and not overlay.resolve(catalogue, room).get("building", null) is bool:
			return true
	return false

func streets(group: Array[String]) -> bool:
	var rooms: Dictionary[String, bool] = {}
	for room: String in group:
		rooms[room] = true
	if rooms.size() <= RuleSettings.of_map(catalogue).house_max_rooms:
		return false
	var ways: Dictionary[String, bool] = {}
	for room: String in rooms:
		if open_way(catalogue, room):
			ways[room] = true
	if ways.size() * 2 > rooms.size():
		return true
	var seen: Dictionary[String, bool] = {}
	for start: String in ways:
		if seen.has(start):
			continue
		var count: int = 0
		var queue: Array[String] = [start]
		seen[start] = true
		while not queue.is_empty():
			var room: String = queue.pop_front()
			count += 1
			for direction: String in catalogue.exits_of(room):
				for target: String in catalogue.room_table.leads(room, direction):
					if ways.has(target) and not seen.has(target):
						seen[target] = true
						queue.append(target)
		if count > RuleSettings.of_map(catalogue).house_max_rooms:
			return true
	return false

func off_streets(group: Array[String]) -> Array:
	var members: Dictionary[String, bool] = {}
	for room: String in group:
		members[room] = true
	var rooms: Dictionary[String, bool] = {}
	for room: String in group:
		if open_way(catalogue, room):
			continue
		var ways: Dictionary[String, bool] = {}
		for direction: String in catalogue.exits_of(room):
			for target: String in catalogue.room_table.leads(room, direction):
				if members.has(target) and open_way(catalogue, target):
					ways[target] = true
		if ways.size() < 2:
			rooms[room] = true
	var result: Array = []
	var seen: Dictionary[String, bool] = {}
	for start: String in group:
		if not rooms.has(start) or seen.has(start):
			continue
		var building: Array[String] = []
		var queue: Array[String] = [start]
		seen[start] = true
		while not queue.is_empty():
			var room: String = queue.pop_front()
			building.append(room)
			for target: String in joined(room):
				if rooms.has(target) and not seen.has(target):
					seen[target] = true
					queue.append(target)
		result.append(building)
	return result

var _rock: Dictionary[String, bool] = {}

func lidless(id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	return layout.group_of(id) != MapLayout.WORLD and layout.scale_of(id) < 1.0 - MapLayout.RECT_EPSILON

func describe(key: String, rooms: Array[String]) -> Dictionary:
	var frame: StringName = catalogue.layout.space_of(key)
	var cells: Array[Vector3i] = []
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	var each: Array[String] = []
	for room: String in rooms:
		for cell: Vector3i in RectIndex.authored_cells_under(catalogue.layout, room):
			each.append(room)
			cells.append(cell)
			low = low.min(cell)
			high = high.max(cell)
	rooms = each
	var span: Vector3i = high - low
	var capped: Array[bool] = []
	var eaves: Array = []
	var others: Array[Array] = []
	for i: int in cells.size():
		var cell := cells[i]
		var own := occupied(cell + Vector3i(0, 0, 1), frame)
		var above: Array[String] = []
		if not own:
			above = over(rooms[i], drawn_part(rooms[i], cell))
		others.append(above)
		capped.append(own or not above.is_empty())
		var reach: Array[bool] = []
		for side: int in range(4):
			reach.append(eave_reaches(cell + Grid.OFFSETS[side], cells, frame))
		eaves.append(reach)
	var found := {"rooms": rooms, "cells": cells, "anchor": key, "ridge_x": span.x >= span.y,
		"capped": capped, "eaves": eaves, "house": house_plan(catalogue, rooms, cells)}
	if others.any(func(above: Array) -> bool: return not above.is_empty()):
		found["over"] = others
	return found

func drawn_part(room: String, cell: Vector3i) -> Rect2:
	var authored := RectIndex.authored_rect(catalogue.layout, room)
	var drawn := catalogue.layout.rect_of(room)
	var part := authored.intersection(RectIndex.cell_rect(cell))
	var scale := drawn.size / authored.size
	return Rect2(drawn.position + (part.position - authored.position) * scale, part.size * scale)

func over(room: String, part: Rect2) -> Array[String]:
	var layout := catalogue.layout
	var storey := layout.storey_of(room)
	var found: Array[String] = []
	for level: int in [storey, storey + 1]:
		for other: String in layout.taken_by(part, layout.frame_of(room), level, [room]):
			var rise := (level - storey) * Grid.LEVEL_HEIGHT + layout.ground.raise_of(other) - layout.ground.raise_of(room)
			if layout.space_of(other) != layout.space_of(room) and RectIndex.same_band(rise, Grid.LEVEL_HEIGHT) and catalogue.drawn(other):
				found.append(other)
	found.sort_custom(by_id)
	return found

static func by_id(a: String, b: String) -> bool:
	return int(a) < int(b) if int(a) != int(b) else a < b

static func house_plan(catalogue_data: MapCatalogue, rooms: Array, cells: Array) -> Dictionary:
	var own: Array[String] = []
	for room: Variant in rooms:
		if not str(room) in own:
			own.append(str(room))
	return {"rooms": own, "front": front_of(catalogue_data, rooms, cells, cells)}

static func front_of(catalogue_data: MapCatalogue, rooms: Array, cells: Array, from: Array) -> Array:
	var best: Array = []
	for way: Array in ways_out(catalogue_data, rooms, cells, from):
		if way[3] == true:
			return way
		if best.is_empty():
			best = way
	return best

static func ways_out(catalogue_data: MapCatalogue, rooms: Array, cells: Array, from: Array) -> Array[Array]:
	var found: Array[Array] = []
	if catalogue_data == null:
		return found
	var present: Dictionary[Vector3i, bool] = {}
	for cell: Vector3i in cells:
		present[cell] = true
	for i: int in range(mini(rooms.size(), cells.size())):
		var room: String = str(rooms[i])
		var cell: Vector3i = cells[i]
		if not from.has(cell) or not catalogue_data.room_table.has(room):
			continue
		var exits: Dictionary = catalogue_data.exits_of(room)
		for side: int in range(4):
			var entry: Dictionary = exits.get(MapPresentation.SIDES[side], {})
			if not MapPresentation.visible_exit(entry) or present.has(cell + Grid.OFFSETS[side]):
				continue
			var outward: String = ""
			for target: String in catalogue_data.room_table.leads(room, MapPresentation.SIDES[side]):
				if not rooms.has(target):
					outward = target
			if not outward.is_empty():
				found.append([cell, side, outward, "DOOR" in entry.get("flags", []), room])
	return found

func occupied(cell: Vector3i, frame: StringName = MapLayout.WORLD) -> bool:
	return not catalogue.layout.is_free(RectIndex.cell_rect(cell), frame, cell.z)

func eave_reaches(beside: Vector3i, own: Array[Vector3i], frame: StringName = MapLayout.WORLD) -> bool:
	if beside in own:
		return true
	if occupied(beside + Vector3i(0, 0, 1), frame):
		return false
	for room: String in catalogue.layout.taken_by(RectIndex.cell_rect(beside), frame, beside.z):
		if stops_eave(catalogue, overlay, room):
			return false
	return true

static func stops_eave(catalogue_data: MapCatalogue, overlay_data: MapOverlay, id: String) -> bool:
	return encloses(catalogue_data, overlay_data, id) or RoomFacts.stands_aloft(catalogue_data, overlay_data, id)

func building(key: String) -> Dictionary:
	return _buildings.get(key, {})
