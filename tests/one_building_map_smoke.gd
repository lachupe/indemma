# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const UNDER_DECK_LEAST: float = 1.2
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")

func run() -> void:
	check_crossings()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path)
	check(laid.error.is_empty(), "the map is laid out: " + laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	var layout: MapLayout = laid.catalogue.layout
	var index := MapBuildings.new()
	index.configure(laid.catalogue, laid.overlay)
	var split: Array[String] = []
	var gaps: Array[String] = []
	var unroofed: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	var measured: int = 0
	var stacks: Dictionary[String, Array] = {}
	for id: String in laid.catalogue.room_table.ids():
		if not layout.inside_instance(id):
			continue
		measured += 1
		var floor_key: String = "%s|%d" % [layout.space_of(id), layout.storey_of(id)]
		if not stacks.has(floor_key):
			stacks[floor_key] = []
		stacks[floor_key].append(id)
		var key: String = index.key_of(id)
		for side: int in range(4):
			for other: Variant in layout.beside(id, side):
				var theirs: String = index.key_of(str(other))
				if not key.is_empty() and not theirs.is_empty() and theirs != key and layout.space_of(str(other)) == layout.space_of(id) \
						and SpaceNesting.one_roof(layout, layout.space_of(id), id, str(other)):
					split.append("%s and %s beside it: buildings %s and %s" % [id, other, key, theirs])
		for side: int in RoomPositions.MEET_SIDES:
			gaps.append_array(gap_to(layout, id, side))
		if key.is_empty() or seen.has(key):
			continue
		seen[key] = true
		var building: Dictionary = index.building(key)
		var levels: Dictionary[int, bool] = {}
		for cell: Variant in building["cells"]:
			levels[(cell as Vector3i).z] = true
		for level: int in levels:
			var all: Dictionary = BuildingIndex.on_level(building, level, level)
			var lidded: Dictionary = BuildingIndex.on_level(building, level, level, layout)
			if not all.is_empty() and (lidded["rooms"] as Array).size() != (all["rooms"] as Array).size():
				unroofed.append("%s on storey %d: %d of %d rooms under its lid" % [key, level, (lidded["rooms"] as Array).size(), (all["rooms"] as Array).size()])
	var overlaps: Array[String] = []
	for floor_key: String in stacks:
		var rooms: Array = stacks[floor_key]
		for i: int in rooms.size():
			for j: int in range(i + 1, rooms.size()):
				if RectIndex.rects_overlap(layout.rect_of(rooms[i]), layout.rect_of(rooms[j])) and not clear_crossing(laid.catalogue, rooms[i], rooms[j]):
					overlaps.append("%s and %s on %s" % [rooms[i], rooms[j], floor_key])
	print("instance rooms: %d; buildings split beside each other: %d; gaps: %d; buildings with rooms off their lid: %d; rooms over each other: %d" % [
		measured, split.size(), gaps.size(), unroofed.size(), overlaps.size()])
	check(measured > 100, "the instances' rooms are measured: %d" % measured)
	check(split.is_empty(), "roofed rooms beside each other inside an instance a hand says is one roof (one_roof, MAPEDIT.1427/1471) are one building: %s" % [split.slice(0, 8)])
	check(gaps.is_empty(), "rooms of a building inside an instance on neighbouring cells meet, no gap: %s" % [gaps.slice(0, 8)])
	check(unroofed.is_empty(), "every room of a building inside an instance stands under its lid: %s" % [unroofed.slice(0, 8)])
	check(overlaps.is_empty(), "overlapping rooms on one instance storey must be a raised bridge and its through waterway: %s" % [overlaps.slice(0, 8)])
	end_test(0)

static func through(map: MapCatalogue, id: String, axis: int) -> bool:
	var layout: MapLayout = map.layout
	for side: int in [axis, axis + 2]:
		var connected: bool = false
		var back: int = (side + 2) % 4
		for other: String in layout.room_table.leads(id, Grid.SIDES[side]):
			if other in layout.beside(id, side) and id in layout.beside(other, back) \
					and (id in layout.room_table.leads(other, Grid.SIDES[back]) or ExitSigns.per_target(map, id, Grid.SIDES[side], "back_unmapped", other)):
				connected = true
				break
		if not connected:
			return false
	return true

static func clear_crossing(map: MapCatalogue, a: String, b: String) -> bool:
	var layout: MapLayout = map.layout
	var water: String = a if layout.water(a) else b
	var deck: String = b if water == a else a
	if not layout.water(water) or layout.water(deck) or layout.ground.deck_over(water) != deck or not BakedRooms.flag(map, deck, "bridge"):
		return false
	var low: float = layout.ground.room_floor(water)
	var high: float = layout.ground.room_floor(deck)
	if not layout.has_ground_record(deck) or high - low <= UNDER_DECK_LEAST:
		return false
	return (through(map, deck, 0) and through(map, water, 1)) or (through(map, deck, 1) and through(map, water, 0))

func check_crossings() -> void:
	var map: MapCatalogue = made_up_catalogue({
		"1": {"terrain": "WATER", "exits": {"west": "3", "east": "4"}},
		"2": {"terrain": "ROAD", "exits": {"south": "5", "north": "6"}},
		"3": {"cell": Vector3i(-1, 0, 0), "terrain": "WATER", "exits": {"east": "1"}},
		"4": {"cell": Vector3i(1, 0, 0), "terrain": "WATER", "exits": {"west": "1"}},
		"5": {"cell": Vector3i(0, -1, 0), "exits": {"north": "2"}},
		"6": {"cell": Vector3i(0, 1, 0), "exits": {"south": "2"}},
	})
	BakedFixture.room_rows(map, {"2": {"bridge": true}})
	map.layout.take_grounds({"1": {"f": 0.0, "dk": "2"}, "2": {"f": Grid.LEVEL_HEIGHT}})
	check(clear_crossing(map, "1", "2") and clear_crossing(map, "2", "1"), "the deck and water are clear in either room order")
	map.layout.take_grounds({"1": {"f": 0.0, "dk": "2"}, "2": {"f": 0.0}})
	check(not clear_crossing(map, "1", "2"), "a bridge at the water's height still overlaps")
	map.layout.take_grounds({"1": {"f": 0.0, "dk": "2"}, "2": {"f": 1.1}})
	check(not clear_crossing(map, "1", "2"), "a bridge lower than the bake's least deck over a room still overlaps")
	map.layout.take_grounds({"1": {"f": -1.4, "dk": "2"}, "2": {"f": 0.0}})
	check(clear_crossing(map, "1", "2"), "a stream 1.4 under its deck is clear, as the bake holds it")
	map.layout.take_grounds({"1": {"f": 0.0}, "2": {"f": Grid.LEVEL_HEIGHT}})
	check(not clear_crossing(map, "1", "2"), "height alone cannot turn an overlap into a crossing")
	map.layout.take_grounds({"1": {"f": 0.0, "dk": "2"}, "2": {"f": Grid.LEVEL_HEIGHT}})
	map.room_table.drop_exit("3", "east")
	check(not clear_crossing(map, "1", "2"), "a waterway missing a return is no through passage")

func gap_to(layout: MapLayout, id: String, side: int) -> Array[String]:
	var found: Array[String] = []
	if layout.terrain_of(id) != RoomPositions.BUILDING_TERRAIN:
		return found
	var axis: int = 0 if side == 2 else 1
	var across: int = 1 - axis
	var own: Rect2 = layout.rect_of(id)
	for other: Variant in layout.rooms_at(layout.space_of(id), layout.cell_of(id) + Grid.OFFSETS[side]):
		var there: String = str(other)
		if there == id or (layout.places.held.has(id) and layout.places.held.has(there)) or not layout.inside_instance(there) or layout.terrain_of(there) != RoomPositions.BUILDING_TERRAIN \
				or layout.cell_of(there) != layout.cell_of(id) + Grid.OFFSETS[side]:
			continue
		var theirs: Rect2 = layout.rect_of(there)
		if minf(own.end[across], theirs.end[across]) - maxf(own.position[across], theirs.position[across]) <= MapLayout.RECT_EPSILON:
			continue
		var gap: float = theirs.position[axis] - own.end[axis]
		if gap <= MapLayout.RECT_EPSILON or gap >= 0.5:
			continue
		var between := Rect2(own.position, own.size)
		var start: Vector2 = between.position
		var end: Vector2 = between.end
		start[axis] = own.end[axis]
		end[axis] = theirs.position[axis]
		var strip := Rect2(start, end - start)
		if layout.taken_by(strip, layout.space_of(id), layout.storey_of(id), [id, there]).is_empty():
			found.append("%s and %s: %.3f apart" % [id, there, gap])
	return found
