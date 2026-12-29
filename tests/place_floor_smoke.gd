# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")


var failed: bool = false

const FIXTURE: String = "res://tests/fixtures/parity/laid_floors.json"

func _fixture_cases() -> void:
	var cases: Array = (JsonFile.read(FIXTURE) as Dictionary).get("cases", [])
	check(not cases.is_empty(), "the laid floor fixture has cases")
	for case: Dictionary in cases:
		var catalogue := MapCatalogue.new()
		for spec: Dictionary in case["rooms"]:
			var exits: Dictionary = {}
			for direction: String in spec["exits"]:
				exits[direction] = spec["exits"][direction]
			catalogue.index_room(room(str(spec["id"]), str(spec["terrain"]), str(spec["name"]), spec["at"], exits))
		var overlay := MapOverlay.new()
		for id: String in case["overlay"]:
			overlay.set_room_entry(id, case["overlay"][id])
		var spaces: Dictionary = {}
		for k: int in (case["spaces"] as Array).size():
			var spec: Dictionary = case["spaces"][k]
			spaces["space:%d" % k] = {"rooms": spec["rooms"], "front": spec["front"], "origin": "hand", "display": "instance",
				"family": spec["family"]}
		if not spaces.is_empty():
			LayoutSpaces.apply_spaces(catalogue.layout, SpaceFixture.section(spaces))
		catalogue.open_skies = RoomLook.open_skies(overlay)
		catalogue.laid_floors = RoomLook.laid_floors(overlay)
		catalogue.dry_rooms = RoomLook.dry_rooms(overlay)
		for id: String in case["expect"]:
			var expect: Dictionary = case["expect"][id]
			var natural: String = PlaceFloor.natural_terrain(catalogue, id)
			if str(expect["natural"]) == "*":
				check(not natural.is_empty(), "%s: room %s is a natural place" % [case["name"], id])
			else:
				check_eq(natural, str(expect["natural"]), "%s: room %s" % [case["name"], id])
			if expect.has("terrain"):
				check_eq(PlaceFloor.terrain_of(catalogue, id), str(expect["terrain"]), "%s: terrain of room %s" % [case["name"], id])

func room(id: String, terrain: String, name: String, position: Array, exits: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": name, "attributes": {}, "map_position_enu": position,
		"fields": {"terrain": [terrain], "description": ["A place."], "sundeath": ["SUNDEATH"]}, "exits": {}}
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [str(exits[direction])], "door_name": "", "flags": ["EXIT"], "door_flags": [],
			"fields": {}, "attributes": {"dir": direction}}
	return entry

func run() -> void:
	_fixture_cases()
	_lone_water_shores()
	_lone_river_turns()
	var framed := MapCatalogue.new()
	framed.index_room(room("50", "INDOORS", "Underground Cavern", [0, 0, 0]))
	framed.index_room(room("51", "INDOORS", "The Armoury", [1, 0, 0]))
	framed.index_room(room("60", "FIELD", "Outside", [0, -1, 0], {"north": "50"}))
	LayoutSpaces.apply_spaces(framed.layout, SpaceFixture.section({"cave": {"rooms": ["50", "51"], "front": "60 north", "origin": "hand",
		"display": "instance"}}))
	check(framed.layout.frame_of("50") != MapLayout.WORLD, "the made-up cavern is inside an instance")
	check(PlaceFloor.natural_terrain(framed, "50") == "MOUNTAINS" and PlaceFloor.terrain_of(framed, "50") == "MOUNTAINS",
		"an instance cavern has a rock floor: %s" % PlaceFloor.terrain_of(framed, "50"))
	check(PlaceFloor.natural_terrain(framed, "51").is_empty() and PlaceFloor.terrain_of(framed, "51") == "INDOORS",
		"a named building room in the same instance keeps its built floor")
	var floor_overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(framed, floor_overlay), "", "the made-up cavern's layout is baked")
	check_eq(BakedFixture.ways(framed, floor_overlay), "", "the cavern edges and ways are baked")
	for spec: Array in [["50", GroundKinds.TYPES["MOUNTAINS"]], ["51", GroundKinds.TYPES["INDOORS"]]]:
		var room_id: String = str(spec[0])
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(framed, floor_overlay, room_id)
		var surface := view.get_node_or_null("Ground/" + RoomAttach.GROUND_NODE) as MeshInstance3D
		var material := surface.material_override as ShaderMaterial if surface != null else null
		check(surface != null and surface.mesh != null and material != null and int(view.floor_inputs.get("terrain_type", -1)) == int(spec[1]),
			"the instance room %s builds its %s floor mesh" % [room_id, PlaceFloor.terrain_of(framed, room_id)])
		view.free()
	for name: String in FloorLook.named_floors():
		for culture: String in ["", "mannish", "numenorean", "dwarven", "elven"]:
			check(CultureFloors.look_of(culture, name) != 0 and CultureFloors.look_of(culture, name) == CultureFloors.look_of("", name),
				"the named floor look %s draws for a room of any people (%s)" % [name, culture])
	var hall := MapCatalogue.new()
	hall.index_room(room("40", "CITY", "Great Cavern", [0, 0, 0], {"east": "41"}))
	hall.index_room(room("41", "CITY", "A Paved Street", [1, 0, 0], {"west": "40"}))
	check(CultureFloors.look_of("elven") != 0 and CultureFloors.look_of("dwarven") != 0
		and CultureFloors.look_of("dwarven", "grand") != 0
		and CultureFloors.look_of("dwarven", "grand") != CultureFloors.look_of("dwarven", "common"),
		"Elven and dwarven floors have looks, with a distinct grand dwarven floor")
	check(RoomMaterials.closed_sides(hall, "40") == Vector4(1, 1, 0, 1)
		and RoomMaterials.closed_sides(hall, "41") == Vector4(0, 1, 1, 1),
		"The floor border opens on both sides of the east-west exit")
	var rock_overlay := MapOverlay.new()
	rock_overlay.set_room_entry("40", {"masonry": "natural"})
	rock_overlay.set_room_entry("41", {"masonry": "dressed_stone"})
	var rock: Dictionary = RoomLook.rock_floors(rock_overlay)
	check(rock.has("40") and not rock.has("41"), "MapOverlay.rock_floors(): the rooms stated natural rock: %s" % [rock.keys()])
	check(PlaceFloor.terrain_of(hall, "40") == "CITY", "with no overlay read, the cavern is the map's CITY")
	hall.rock_floors = rock
	check(PlaceFloor.terrain_of(hall, "40") == PlaceFloor.ROCK_FLOOR and PlaceFloor.terrain_of(hall, "41") == "CITY",
		"the natural cavern has a cavern's floor, the street keeps its own: %s, %s" % [PlaceFloor.terrain_of(hall, "40"), PlaceFloor.terrain_of(hall, "41")])
	check(PlaceFloor.natural_terrain(hall, "40").is_empty(), "a rock floor is not a natural place: the room keeps its storey")
	hall.room_table.set_field("40", "description", ["Though the floor is perfectly smooth, the walls are rough."])
	check(TerrainDressing.smooth_floor(hall, "40") and not TerrainDressing.smooth_floor(hall, "41"),
		"a floor its words call smooth stands bare of stalagmites, a plain one does not")
	check_eq(BakedFixture.layout(hall, rock_overlay), "", "the made-up hall's layout is baked")
	check_eq(BakedFixture.ways(hall, rock_overlay), "", "the hall edges and ways are baked")
	for spec: Array in [["40", GroundKinds.TYPES[PlaceFloor.ROCK_FLOOR]], ["41", GroundKinds.TYPES["CITY"]]]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(hall, rock_overlay, str(spec[0]))
		var surface := view.get_node_or_null("Ground/" + RoomAttach.GROUND_NODE) as MeshInstance3D
		var material := surface.material_override as ShaderMaterial if surface != null else null
		check(material != null and int(view.floor_inputs.get("terrain_type", -1)) == int(spec[1]),
			"room %s draws its floor as terrain type %d" % [spec[0], int(spec[1])])
		view.free()
	var ways := MapCatalogue.new()
	for spec: Array in [["30", "A Washed-out Trail", "The trail has been partly washed away. The northwest edge has been completely washed down into the river far below."],
			["31", "Wet Path", "The ground here is wet and spongy, covered with thick, green grass."]]:
		var entry: Dictionary = room(spec[0], "SHALLOW", spec[1], [int(spec[0]) * 2, 5, 0], {"east": str(int(spec[0]) + 10)})
		entry["fields"]["description"] = [spec[2]]
		entry["exits"]["east"]["flags"] = ["EXIT", "ROAD"]
		ways.index_room(entry)
		ways.index_room(room(str(int(spec[0]) + 10), "FIELD", "Bend in the Trail", [int(spec[0]) * 2 + 1, 5, 0], {"west": spec[0]}))
	check(PlaceFloor.way_over_water(ways, "30") and PlaceFloor.terrain_of(ways, "30") == "FIELD",
		"the washed-out trail is its land's, FIELD: '%s'" % PlaceFloor.terrain_of(ways, "30"))
	check(not PlaceFloor.way_over_water(ways, "31") and PlaceFloor.terrain_of(ways, "31") == "SHALLOW", "a marsh's wet path stays SHALLOW")
	if failed:
		end_test(1)
		return
	print("PASS: under the open sky a built name on the ground is the land, one off the ground keeps its floor")
	end_test(0)

func _lone_water_shores() -> void:
	for sky: String in [BakedRooms.UNDERGROUND, BakedRooms.OPEN]:
		var map := MapCatalogue.new()
		map.index_room(room("70", "WATER", "A Flooded Passage", [0, 0, 0]))
		map.index_room(room("80", "FIELD", "Outside", [0, -1, 0], {"north": "70"}))
		LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"cave": {"rooms": ["70"], "front": "80 north", "origin": "hand",
			"display": "instance"}}))
		check_eq(BakedFixture.layout(map, MapOverlay.new()), "", "the flooded passage's layout is baked")
		BakedFixture.room_rows(map, {"70": {"look_sky": sky}, "80": {"look_sky": BakedRooms.OPEN}})
		var all_round: int = 0 if sky == BakedRooms.UNDERGROUND else 495
		check_eq(RoomFloor.land_cells(map, "70"), all_round, "the empty cells round lone water in an instance, %s: land or rock" % sky)

func _lone_river_turns() -> void:
	var north := Vector2(0.0, -1.0)
	var north_west: Vector2 = Vector2(-1.0, -1.0).normalized()
	var north_east: Vector2 = Vector2(1.0, -1.0).normalized()
	for case: Array in [["west", [Vector2.LEFT, north_west, north_west, north]], ["east", [north_east, Vector2.RIGHT, north, north_east]],
			["north", [north, north, north, north]]]:
		var out: String = case[0]
		var map := MapCatalogue.new()
		map.index_room(room("70", "WATER", "A River Passage", [0, 0, 0], {"south": "80", out: "90"}))
		map.index_room(room("80", "WATER", "Beneath a Bridge", [0, -1, 0], {"north": "70"}))
		map.index_room(room("90", "WATER", "Rough Waters", [0, 2, 0]))
		LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"cave": {"rooms": ["70"], "front": "80 north", "origin": "hand",
			"display": "instance"}}))
		var given := Vector3(north.x, north.y, 2.0)
		map.layout.set_meta("water_flow", {"flows": {"70": given, "80": given, "90": Vector3.ZERO}})
		var corners: Array[Vector2] = WaterRead.corners(map, "70")
		for at: int in range(4):
			var want: Vector2 = case[1][at] * 2.0
			check(corners[at].is_equal_approx(want), "a lone river from the south, out %s: corner %d runs %s, not %s" % [out, at, corners[at], want])
		map.layout.set_meta("water_flow", {"flows": {"70": Vector3.ZERO, "80": given, "90": Vector3.ZERO}})
		check(WaterRead.corners(map, "70").all(func(corner: Vector2) -> bool: return corner == Vector2.ZERO), "still water in a cave stays still, out %s" % out)
