# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")

# The floor by the place kind under the open sky (PlaceFloor, FIX.266; MAPEDIT.91 8343 Animal Pen: "natural granite forms the sides", held
# as a flat floor plate over an 18 unit drop), no map:
#   - an INDOORS room whose name names a built thing on the ground (a pen, a farmhouse) is a built floor, and a natural place -- its land's
#     terrain -- once the overlay states its sky open (MapOverlay.open_skies(), MapCatalogue.open_skies);
#   - one whose name names a thing off the ground (a tower's top, battlements, a ferry) keeps its built floor under the open sky, but
#     one whose name puts it before, outside or below such a thing (Before the Castle Gate) is the ground beside it;
#   - the same rule holds inside an instance: a cavern is rock, while a named armoury keeps its built floor;
#   - a roofed sky changes nothing;
#   - a room whose walls are stated natural rock has a cavern's floor, a look only, bare where its words call it smooth (FIX.537).
# The bake reads the same lists (bake/land/fine.py natural_places(); tests/test_held_over_drops.py holds them equal).
#
#   ./run.sh --headless --script tests/place_floor_smoke.gd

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
	for spec: Array in [["50", GroundKinds.TYPES["MOUNTAINS"]], ["51", GroundKinds.TYPES["INDOORS"]]]:
		var room_id: String = str(spec[0])
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(framed, floor_overlay, room_id)
		var surface := view.get_node_or_null(RoomMaterials.FLOOR_NODE) as MeshInstance3D
		var material := surface.material_override as ShaderMaterial if surface != null else null
		check(surface != null and surface.mesh != null and material != null and int(material.get_shader_parameter("terrain_type")) == int(spec[1]),
			"the instance room %s builds its %s floor mesh" % [room_id, PlaceFloor.terrain_of(framed, room_id)])
		view.free()
	for name: String in CultureFloors.NAMED:
		for culture: String in ["", "mannish", "numenorean", "dwarven", "elven"]:
			check(CultureFloors.look_of(culture, name) != 0 and CultureFloors.look_of(culture, name) == CultureFloors.look_of("", name),
				"the named floor look %s draws for a room of any people (%s)" % [name, culture])
	var hall := MapCatalogue.new()
	hall.index_room(room("40", "CITY", "Great Cavern", [0, 0, 0], {"east": "41"}))
	hall.index_room(room("41", "CITY", "A Paved Street", [1, 0, 0], {"west": "40"}))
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
	hall.rooms["40"]["fields"]["description"] = ["Though the floor is perfectly smooth, the walls are rough."]
	check(TerrainDressing.smooth_floor(hall, "40") and not TerrainDressing.smooth_floor(hall, "41"),
		"a floor its words call smooth stands bare of stalagmites, a plain one does not")
	check_eq(BakedFixture.layout(hall, rock_overlay), "", "the made-up hall's layout is baked")
	for spec: Array in [["40", GroundKinds.TYPES[PlaceFloor.ROCK_FLOOR]], ["41", GroundKinds.TYPES["CITY"]]]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(hall, rock_overlay, str(spec[0]))
		var surface := view.get_node_or_null(RoomMaterials.FLOOR_NODE) as MeshInstance3D
		var material := surface.material_override as ShaderMaterial if surface != null else null
		check(material != null and int(material.get_shader_parameter("terrain_type")) == int(spec[1]),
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
