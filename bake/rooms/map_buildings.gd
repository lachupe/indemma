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
	RoomSky.forget_pockets()

func forget_buildings() -> void:
	_keys.clear()
	_buildings.clear()
	_rock.clear()

static func encloses(catalogue_data: MapCatalogue, overlay_data: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var stated: Variant = overlay_data.resolve(catalogue_data, id).get("building", null)
	if stated is bool:
		return stated
	return RoomSky.look_sky_of(catalogue_data, overlay_data, id, layout) == RoomSky.ROOFED

static func doorless_wall(catalogue_data: MapCatalogue, overlay_data: MapOverlay, id: String, other: String, side: int,
		layout: MapLayout = null) -> String:
	if not catalogue_data.rooms.has(id) or not catalogue_data.rooms.has(other):
		return ""
	if not other in ExitRule.of_room(catalogue_data.rooms, id, MapPresentation.SIDES[side]) \
			and not id in ExitRule.of_room(catalogue_data.rooms, other, MapPresentation.SIDES[(side + 2) % 4]):
		return ""
	var mine: bool = encloses(catalogue_data, overlay_data, id, layout)
	var theirs: bool = encloses(catalogue_data, overlay_data, other, layout)
	if (mine and open_way(catalogue_data, id)) or (theirs and open_way(catalogue_data, other)):
		return ""
	if (under_ground(catalogue_data, id) and RoomSky.look_sky_of(catalogue_data, overlay_data, id, layout) != RoomSky.OPEN \
			and built_inside(catalogue_data, overlay_data, other, layout)) \
			or (under_ground(catalogue_data, other) and RoomSky.look_sky_of(catalogue_data, overlay_data, other, layout) != RoomSky.OPEN \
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
	return "stone" if RoomSky.look_sky_of(catalogue_data, overlay_data, outside, layout) == RoomSky.OPEN else ""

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
	var settings: RuleSettings = catalogue_data.rule_settings
	var name: String = str(catalogue_data.rooms[id].get("name", "")).to_lower()
	if settings.regex("building_names").search(name) != null:
		return false
	if settings.regex("open_way_names").search(name) != null:
		return true
	return settings.regex("open_way_words").search(catalogue_data.field(id, "description", "").to_lower()) != null

static func hall_name(catalogue_data: MapCatalogue, id: String) -> String:
	var name: String = str(catalogue_data.rooms[id].get("name", "")).strip_edges().to_lower()
	for article: String in ["a ", "an ", "the "]:
		if name.begins_with(article):
			return name.substr(article.length()).strip_edges()
	return name

func stands(id: String) -> bool:
	if not key_of(id).is_empty():
		return true
	var space: StringName = catalogue.layout.space_of(id) if catalogue.rooms.has(id) else MapLayout.WORLD
	if space == MapLayout.WORLD:
		return false
	var record: Dictionary = catalogue.layout.space(space)
	return LayoutPlacement.legend_house(record) and SpaceEntries.front_into(record) == id

func key_of(id: String) -> String:
	if not catalogue.drawn(id):
		return ""
	if _keys.has(id):
		return _keys[id]
	if not catalogue.rooms.has(id) or not encloses(catalogue, overlay, id) or lidless(id) \
			or RoomFacts.stands_aloft(catalogue, overlay, id):
		_keys[id] = ""
		return ""
	var found: Array[String] = []
	var queue: Array[String] = [id]
	var seen: Dictionary[String, bool] = {id: true}
	var frame: StringName = catalogue.layout.space_of(id)
	while not queue.is_empty():
		var room: String = queue.pop_front()
		found.append(room)
		for direction: String in catalogue.exits_of(room):
			for target: String in ExitRule.of_room(catalogue.rooms, room, direction):
				if not catalogue.drawn(target):
					continue
				if seen.has(target):
					continue
				seen[target] = true
				if encloses(catalogue, overlay, target) and not lidless(target) and catalogue.layout.space_of(target) == frame \
						and not RoomFacts.stands_aloft(catalogue, overlay, target):
					queue.append(target)
	if streets(found) and not sunk(found) and not under_rock(found):
		for room: String in found:
			_keys[room] = ""
		for building: Array[String] in off_streets(found):
			if ruined(catalogue, building):
				continue
			register(building)
		return _keys[id]
	if not sunk(found) and not under_rock(found) and not streets(found) and not ruined(catalogue, found):
		register(found)
	else:
		for room: String in found:
			_keys[room] = ""
	return _keys[id]

const HEIGHT_TOLERANCE: float = 0.02

func by_height(group: Array[String]) -> Array[Array]:
	var layout: MapLayout = catalogue.layout
	var parts: Array[Array] = []
	var placed: Dictionary[String, bool] = {}
	var joined: Dictionary[String, Array] = {}
	for room: String in group:
		joined[room] = []
	for room: String in group:
		for direction: String in catalogue.exits_of(room):
			for target: String in ExitRule.of_room(catalogue.rooms, room, direction):
				if joined.has(target):
					joined[room].append(target)
					joined[target].append(room)
	for first: String in group:
		if placed.has(first):
			continue
		placed[first] = true
		var height: float = minf(layout.scale_of(first), 1.0)
		var part: Array[String] = [first]
		var queue: Array[String] = [first]
		while not queue.is_empty():
			var room: String = queue.pop_front()
			for target: String in joined[room]:
				if not placed.has(target) and absf(minf(layout.scale_of(target), 1.0) - height) <= HEIGHT_TOLERANCE:
					placed[target] = true
					part.append(target)
					queue.append(target)
		parts.append(part)
	return parts

func register(group: Array[String]) -> void:
	for part: Array[String] in by_height(group):
		part.sort_custom(by_id)
		var own: String = part[0]
		_buildings[own] = describe(own, part)
		for room: String in part:
			_keys[room] = own

const RUIN_NAMES: Array[String] = ["ruin", "ruins", "ruined", "roofless"]

static func ruined(catalogue_data: MapCatalogue, rooms: Array[String]) -> bool:
	for room: String in rooms:
		if catalogue_data.rooms.has(room) and MapPresentation.names_word(RoomWords.name_of(catalogue_data, room).to_lower(), RUIN_NAMES):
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
			for target: String in ExitRule.of_room(catalogue.rooms, room, direction):
				if not catalogue.drawn(target) or seen.has(target) or not catalogue.rooms.has(target):
					continue
				seen[target] = true
				if encloses(catalogue, overlay, target):
					queue.append(target)
					continue
				var sky: String = str(RoomSky.look_sky_of(catalogue, overlay, target))
				open = open or sky == RoomSky.OPEN
				rock = rock or sky == RoomSky.UNDERGROUND
	var result: bool = rock and not open
	for room: String in flooded:
		_rock[room] = result
	return result

func sunk(group: Array[String]) -> bool:
	for room: String in group:
		if RoomSky.sky_of(catalogue, overlay, room) == RoomSky.UNDERGROUND \
				and not overlay.resolve(catalogue, room).get("building", null) is bool:
			return true
	return false

func streets(group: Array[String]) -> bool:
	var rooms: Dictionary[String, bool] = {}
	for room: String in group:
		rooms[room] = true
	if rooms.size() <= catalogue.rule_settings.house_max_rooms:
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
				for target: String in ExitRule.of_room(catalogue.rooms, room, direction):
					if ways.has(target) and not seen.has(target):
						seen[target] = true
						queue.append(target)
		if count > catalogue.rule_settings.house_max_rooms:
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
			for target: String in ExitRule.of_room(catalogue.rooms, room, direction):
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
			for direction: String in catalogue.exits_of(room):
				for target: String in ExitRule.of_room(catalogue.rooms, room, direction):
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
	for cell: Vector3i in cells:
		capped.append(occupied(cell + Vector3i(0, 0, 1), frame))
		var reach: Array[bool] = []
		for side: int in range(4):
			reach.append(eave_reaches(cell + Grid.OFFSETS[side], cells, frame))
		eaves.append(reach)
	return {"rooms": rooms, "cells": cells, "anchor": key, "ridge_x": span.x >= span.y,
		"capped": capped, "eaves": eaves, "house": house_plan(catalogue, rooms, cells)}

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
		if not from.has(cell) or not catalogue_data.rooms.has(room):
			continue
		var exits: Dictionary = catalogue_data.exits_of(room)
		for side: int in range(4):
			var entry: Dictionary = exits.get(MapPresentation.SIDES[side], {})
			if not MapPresentation.visible_exit(entry) or present.has(cell + Grid.OFFSETS[side]):
				continue
			var outward: String = ""
			for target: String in ExitRule.of_room(catalogue_data.rooms, room, MapPresentation.SIDES[side]):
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

static func on_level(cluster: Dictionary, level: int, top: int = level, layout: MapLayout = null) -> Dictionary:
	var part: Dictionary = level_part(cluster, level, top)
	return part if layout == null or part.is_empty() else main_footprint(part, layout)

static func footprint_groups(rects: Array[Rect2]) -> Array[Array]:
	var groups: Array[Array] = []
	var seen: Dictionary = {}
	for first: int in range(rects.size()):
		if seen.has(first):
			continue
		seen[first] = true
		var group: Array = [first]
		var queue: Array[int] = [first]
		while not queue.is_empty():
			var at: Rect2 = rects[queue.pop_back()].grow(MapLayout.RECT_EPSILON)
			for j: int in range(rects.size()):
				if not seen.has(j) and at.intersects(rects[j]):
					seen[j] = true
					group.append(j)
					queue.append(j)
		groups.append(group)
	return groups

static func main_footprint(cluster: Dictionary, layout: MapLayout) -> Dictionary:
	var rects: Array[Rect2] = []
	for room: Variant in cluster["rooms"]:
		rects.append(layout.rect_of(str(room)))
	var groups: Array[Array] = footprint_groups(rects)
	if groups.size() < 2:
		return cluster
	var best: Array = groups[0]
	var best_area: float = -1.0
	for group: Array in groups:
		var area: float = 0.0
		for i: int in group:
			area += rects[i].get_area()
		if area > best_area + 0.000001:
			best = group
			best_area = area
	best.sort()
	var rooms: Array[String] = []
	var cells: Array[Vector3i] = []
	var eaves: Array = []
	var capped: Array[bool] = []
	var all_eaves: Array = cluster.get("eaves", [])
	var all_capped: Array = cluster.get("capped", [])
	for i: int in best:
		rooms.append(str(cluster["rooms"][i]))
		cells.append(cluster["cells"][i])
		eaves.append(all_eaves[i] if i < all_eaves.size() else [true, true, true, true])
		capped.append(i < all_capped.size() and bool(all_capped[i]))
	var anchor: String = str(cluster["anchor"])
	if not anchor in rooms:
		anchor = rooms[0]
		for room: String in rooms:
			if int(room) < int(anchor):
				anchor = room
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for cell: Vector3i in cells:
		low = low.min(cell)
		high = high.max(cell)
	var span: Vector3i = high - low
	return {"rooms": rooms, "cells": cells, "anchor": anchor, "ridge_x": span.x >= span.y, "capped": capped, "eaves": eaves,
		"house": cluster.get("house", {})}

static func level_part(cluster: Dictionary, level: int, top: int) -> Dictionary:
	if cluster.is_empty():
		return {}
	var rooms: Array[String] = []
	var cells: Array[Vector3i] = []
	var eaves: Array = []
	var capped: Array[bool] = []
	var all_eaves: Array = cluster.get("eaves", [])
	var all_capped: Array = cluster.get("capped", [])
	var same_caps: bool = true
	for i: int in range((cluster["cells"] as Array).size()):
		var cell: Vector3i = cluster["cells"][i]
		if cell.z != level:
			continue
		rooms.append(str(cluster["rooms"][i]))
		cells.append(cell)
		eaves.append(all_eaves[i] if i < all_eaves.size() else [true, true, true, true])
		var was: bool = i < all_capped.size() and bool(all_capped[i])
		var drawn_over: bool = was and level + 1 <= top
		capped.append(drawn_over)
		same_caps = same_caps and drawn_over == was
	if rooms.is_empty():
		return {}
	if rooms.size() == (cluster["rooms"] as Array).size():
		if same_caps:
			return cluster
		var uncovered: Dictionary = cluster.duplicate()
		uncovered["capped"] = capped
		return uncovered
	var anchor: String = str(cluster["anchor"])
	if not anchor in rooms:
		anchor = rooms[0]
		for room: String in rooms:
			if int(room) < int(anchor):
				anchor = room
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for cell: Vector3i in cells:
		low = low.min(cell)
		high = high.max(cell)
	var span: Vector3i = high - low
	return {"rooms": rooms, "cells": cells, "anchor": anchor, "ridge_x": span.x >= span.y, "capped": capped, "eaves": eaves,
		"house": cluster.get("house", {})}

func keys_among(ids: Array) -> Dictionary[String, bool]:
	var result: Dictionary[String, bool] = {}
	for id: String in ids:
		var key: String = key_of(id)
		if not key.is_empty():
			result[key] = true
	return result
