# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")
const LayoutRooms = preload("res://bake/steps/layout_rooms.gd")

var failed: bool = false

func run() -> void:
	made_up_checks()
	layout_step_checks()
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
	for case: Array in [["up", [5.6, 4.5], Vector2.ONE, 1.0], ["down", [-5.6, -4.5], Vector2.ONE, 1.0], ["up", [7.2, 4.5], Vector2(2.0, 1.0), 1.0],
			["down", [-7.0, 6.5], Vector2(1.0, 2.0), 0.7]]:
		var direction: String = case[0]
		var dims: Vector2 = case[2]
		var spot: Dictionary = WayRecords.encode(direction, {"at": case[1], "facing": 0.0 if direction == "up" else 180.0, "way": "stairs", "placed_by": "default"})
		var moved: Dictionary = FrontStairs.inside_block(spot, direction, dims, float(case[3]), PlateRim.HOLE_MARGIN)
		arrival_check(spot, direction)
		check(in_block(WayRecords.stand_box(moved, direction, dims, float(case[3])), dims),
			"A default %s spot plus the footing margin lies inside its room's block: %s -> %s in %s" % [direction, case[1], moved["at"], dims])
	var tree: Dictionary = WayRecords.encode("up", {"at": [5.6, 4.5], "facing": 0.0, "way": "ladder", "placed_by": "default",
		"support": {"kind": "tree", "of": "the tree the room stands up in"}})
	var climbed: Dictionary = FrontStairs.inside_block(tree, "up", Vector2.ONE, 1.0, PlateRim.HOLE_MARGIN)
	check(in_block(WayRecords.stand_box(climbed, "up", Vector2.ONE, 1.0), Vector2.ONE) and climbed["support"] == tree["support"],
		"A default stair leaning on a support placed from its spot ends inside the block with that support: %s -> %s" % [tree["at"], climbed["at"]])
	var face: Dictionary = WayRecords.encode("up", {"at": [5.6, 4.5], "facing": 0.0, "way": "climb", "placed_by": "default",
		"support": {"kind": "face", "at": [8.0, 4.5], "normal": [-1.0, 0.0], "side": 1}})
	check(FrontStairs.inside_block(face, "up", Vector2.ONE, 1.0, PlateRim.HOLE_MARGIN)["at"] == face["at"], "A default stair at a face keeps its spot at the face")
	var hand: Dictionary = WayRecords.encode("up", {"at": [5.6, 4.5], "facing": 0.0, "way": "stairs", "by_hand": true})
	check(FrontStairs.inside_block(hand, "up", Vector2.ONE, 1.0, PlateRim.HOLE_MARGIN)["at"] == hand["at"], "A hand's spot is the hand's")

func arrival_check(record: Dictionary, direction: String) -> void:
	var off: Array = record.get(WayRecords.ARRIVE_OFF, [])
	check(off.size() == 2, "A way %s with a shape carries the spot its traveller arrives on: %s" % [direction, record])
	if off.size() != 2:
		return
	var arrive := Vector2(float(off[0]), float(off[1]))
	var mouth := Vector2(float(record["arrow_off"][0]), float(record["arrow_off"][1]))
	check(arrive.distance_to(mouth) <= WayRecords.ARRIVE_MOST + 0.01, "The arriving spot is beside the way's mouth: %s from %s" % [arrive, mouth])
	for key: String in ["footprint_off", "opening_off"] if direction == "down" else ["footprint_off"]:
		var box: Array = record[key]
		check(not Rect2(float(box[0]), float(box[1]), float(box[2]) - float(box[0]), float(box[3]) - float(box[1])).has_point(arrive),
			"The arriving spot of a way %s is off its %s: %s in %s" % [direction, key, arrive, box])
	var at := Vector2(float(record["at"][0]), float(record["at"][1])) + arrive
	check(maxf(absf(at.x), absf(at.y)) <= Grid.SIZE * 0.5, "The arriving spot is on the room's floor: %s" % at)

func layout_step_checks() -> void:
	var map: MapCatalogue = made_up_catalogue({
		"1": {"cell": Vector3i(0, 0, 0), "terrain": "INDOORS", "exits": {"up": "10"}},
		"10": {"cell": Vector3i(30, 0, 1), "terrain": "INDOORS", "exits": {"down": "1"}},
		"2": {"cell": Vector3i(6, 0, 0), "terrain": "INDOORS", "exits": {"down": "20"}},
		"20": {"cell": Vector3i(40, 4, -1), "terrain": "INDOORS", "exits": {"up": "2"}},
		"3": {"cell": Vector3i(12, 0, 0), "exits": {"east": "30"}},
		"30": {"cell": Vector3i(50, 0, 0), "terrain": "INDOORS", "exits": {"west": "3"}}})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"tower": {"rooms": ["10"], "front": "1 up", "origin": "hand"},
		"cellar": {"rooms": ["20"], "front": "2 down", "origin": "hand"},
		"shed": {"rooms": ["30"], "front": "3 east", "origin": "hand"}}))
	check(map.layout.warnings.is_empty(), "The made-up spaces apply without warnings: %s" % [map.layout.warnings])
	var made: Dictionary = LayoutRooms.emit_of(map, MapOverlay.new())
	var stairs: Dictionary = made.get("front_stairs", {})
	var rooms: Dictionary = stairs.get("rooms", {})
	check(int(stairs.get("schema", 0)) == FrontStairsRead.SCHEMA, "The layout step's emit holds the front stairs in the schema the readers take: %s" % [stairs.get("schema")])
	for wanted: Array in [["1", "up"], ["10", "down"], ["2", "down"], ["20", "up"]]:
		var record: Dictionary = (rooms.get(wanted[0], {}) as Dictionary).get(wanted[1], {})
		check(not record.is_empty() and bool(record.get("keep_spot", false)) and str(record.get("room_name", "")) == str(map.rooms[wanted[0]].get("name", "")),
			"The layout step writes the front stair of room %s, its way %s, kept at its spot under the room's name: %s" % [wanted[0], wanted[1], record])
	check(not rooms.has("3") and not rooms.has("30"), "A space entered through a side has no front stair: %s" % [rooms.keys()])
	var exitless: PackedStringArray = []
	for room: String in rooms:
		for direction: String in rooms[room]:
			if not ExitRule.exit_of(TypedRead.dict(map.exits_of(room), direction)):
				exitless.append("%s %s" % [room, direction])
	check(exitless.is_empty(), "Every front stair is a way its room has an exit for: %s" % [exitless])
	check((made.get("rooms", {}) as Dictionary).size() == map.rooms.size(), "and the same emit holds every room's layout: %d of %d" % [
		(made.get("rooms", {}) as Dictionary).size(), map.rooms.size()])

func in_block(box: Rect2, dims: Vector2) -> bool:
	var half: Vector2 = dims * Grid.SIZE * 0.5 + Vector2(0.001, 0.001)
	return box.size != Vector2.ZERO and box.position.x - PlateRim.HOLE_MARGIN >= -half.x and box.end.x + PlateRim.HOLE_MARGIN <= half.x \
		and box.position.y - PlateRim.HOLE_MARGIN >= -half.y and box.end.y + PlateRim.HOLE_MARGIN <= half.y

func map_checks(map_path: String) -> void:
	var held: Variant = JsonFile.read_if_exists(BakeFolder.folder().path_join(FrontStairsRead.NAME))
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
		var dims: Vector2 = catalogue.layout.rect_of(room).size
		for way: String in (rooms[room] as Dictionary):
			var record: Dictionary = (rooms[room] as Dictionary)[way]
			var box: Rect2 = WayRecords.stand_box(record, way, dims, minf(catalogue.layout.scale_of(room), 1.0))
			check(box.size == Vector2.ZERO or bool(record.get("hand", false)) or FrontStairs.at_a_face(record) or in_block(box, dims),
				"%s's default way %s plus the footing margin lies inside the room's block: %s" % [room, way, box])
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
	print("  %d seats read from %s (%d rooms)" % [seats, BakeFolder.in_map(catalogue, FrontStairsRead.NAME), rooms.size()])
