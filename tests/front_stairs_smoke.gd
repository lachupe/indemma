# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false

func run() -> void:
	made_up_checks()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	map_checks(map_path)
	end_test(1 if failed else 0)

func made_up_checks() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(0, 0, 0), "exits": {"up": "2"}},
		"2": {"cell": Vector3i(0, 0, 1), "exits": {"down": "1"}}})
	var overlay := MapOverlay.new()
	var record: Dictionary = WayRecords.encode("up", {"at": [1.5, -2.25], "facing": 90.0, "way": "ladder", "placed_by": "described"})
	record["room_name"] = "Room 1"
	record["far"] = "2"
	record["keep_spot"] = true
	map.set_meta(FrontStairsRead.HELD, {"1": {"up": record}, "2": {"down": record.merged({"room_name": "Another room"}, true)}})
	check(not FrontStairsRead.holds(map, "1"), "A catalogue not laid out as the game lays it reads no front stairs")
	map.set_meta(WayRecords.LAID_MAP, true)
	check(FrontStairsRead.holds(map, "1"), "A room of the file is held")
	check(not FrontStairsRead.holds(map, "2"), "A room whose name is not the file's is not")
	var placed: Dictionary = RoomLayout.placed_ways(map, overlay, "1")
	check((placed.get("up", {}) as Dictionary).get("at", []) == [1.5, -2.25] and str((placed["up"] as Dictionary).get("way", "")) == "ladder",
		"placed_ways() answers a held room from the file: %s" % [placed])
	var places: Dictionary = RoomLayout.resolve(map, overlay, "1", ["up"])
	check((places.get("exit:up", {}) as Dictionary).get("at", []) == [1.5, -2.25], "The room's place for its way up is the file's")
	var below: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(0, 0, 0), "exits": {"up": "2", "down": "3"}},
		"2": {"cell": Vector3i(0, 0, 1), "exits": {"down": "1"}}, "3": {"cell": Vector3i(0, 0, -1), "exits": {"up": "1"}}})
	below.set_meta(FrontStairsRead.HELD, {"1": {"up": record}})
	below.set_meta(WayRecords.LAID_MAP, true)
	var both: Dictionary = RoomLayout.placed_ways(below, overlay, "1")
	check((both.get("up", {}) as Dictionary).get("at", []) == [1.5, -2.25] and both.has("down"),
		"A held room's front way is the file's and its other way the rules': %s" % [both])

func map_checks(map_path: String) -> void:
	var held: Variant = JsonFile.read_if_exists(BakeFolder.named(FrontStairsRead.NAME))
	if not held is Dictionary:
		print("  %s holds no %s: no seat to check" % [BakeFolder.folder(), FrontStairsRead.NAME])
		return
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	LayoutPipeline.warm()
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), options)
	check(laid.error.is_empty(), "The map is laid out: " + laid.error)
	if not laid.error.is_empty():
		return
	LayoutPipeline.commit(laid)
	var catalogue: MapCatalogue = laid.catalogue
	var rooms: Dictionary = (held as Dictionary).get("rooms", {})
	var asked: Dictionary = FrontStairs.asked_of(catalogue.layout)
	var seats: int = 0
	for room: String in asked:
		check(rooms.has(room), "%s, a front room or entrance of a space entered up or down, is in the file" % room)
	for room: String in rooms:
		for way: String in (rooms[room] as Dictionary):
			check(way in (asked.get(room, []) as Array),
				"%s's way %s in the file is a way into a space entered up or down, never another way of the room, placed with no land" % [room, way])
	for space: StringName in Storeys.vertical_seating(catalogue.layout):
		var front: Dictionary = catalogue.layout.front_way(space)
		var room: String = str(front.get("room", ""))
		var way: String = str(front.get("dir", ""))
		if not (rooms.get(room, {}) as Dictionary).has(way):
			continue
		var ways: Dictionary = Storeys.vertical_ways(catalogue, laid.overlay, catalogue.layout.space(space), {}, catalogue.layout)
		var wanted: Dictionary = WayRecords.decode((rooms[room] as Dictionary)[way], way)
		check((ways.get("outside", {}) as Dictionary).get("at", []) == wanted["at"],
			"%s's seat stands at %s's way %s as the file says: %s vs %s" % [space, room, way, (ways.get("outside", {}) as Dictionary).get("at", []), wanted["at"]])
		seats += 1
	print("  %d seats read from %s (%d rooms)" % [seats, BakeFolder.named(FrontStairsRead.NAME), rooms.size()])
