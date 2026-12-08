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
# The bake reads the same lists (bake/fine.py natural_places(); tests/test_held_over_drops.py holds them equal).
#
#   ./run.sh --headless --script tests/place_floor_smoke.gd

var failed: bool = false

func room(id: String, terrain: String, name: String, position: Array, exits: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": name, "attributes": {}, "map_position_enu": position,
		"fields": {"terrain": [terrain], "description": ["A place."], "sundeath": ["SUNDEATH"]}, "exits": {}}
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [str(exits[direction])], "door_name": "", "flags": ["EXIT"], "door_flags": [],
			"fields": {}, "attributes": {"dir": direction}}
	return entry

func run() -> void:
	var catalogue := MapCatalogue.new()
	var names: Array[String] = ["Animal Pen", "Ruined Farmhouse", "Top of the Tower", "Ferry in the Anduin", "On the Battlements",
		"Before the Castle Gate"]
	for k: int in names.size():
		var id: String = str(10 + k)
		var hills: String = str(20 + k)
		catalogue.index_room(room(id, "INDOORS", names[k], [k * 2, 0, 0], {"north": hills}))
		catalogue.index_room(room(hills, "HILLS", "Rocky Hills", [k * 2, 1, 0], {"south": id}))
	var overlay := MapOverlay.new()
	for k: int in names.size():
		overlay.set_room_entry(str(10 + k), {"sky": "open"})
	overlay.set_room_entry("20", {"sky": "roofed"})
	var open: Dictionary = RoomLook.open_skies(overlay)
	check(open.has("10") and open.has("14") and open.has("15") and not open.has("20"), "MapOverlay.open_skies(): the rooms stated under the open sky: %s" % [open.keys()])
	for k: int in names.size():
		check(PlaceFloor.natural_terrain(catalogue, str(10 + k)).is_empty(), "with no sky stated, %s is a built floor" % names[k])
	catalogue.open_skies = open
	check(PlaceFloor.natural_terrain(catalogue, "10") == "HILLS", "the Animal Pen under the open sky is its land's, HILLS: '%s'" % PlaceFloor.natural_terrain(catalogue, "10"))
	check(PlaceFloor.natural_terrain(catalogue, "11") == "HILLS", "a Ruined Farmhouse under the open sky is its land's: '%s'" % PlaceFloor.natural_terrain(catalogue, "11"))
	for k: int in [2, 3, 4]:
		check(PlaceFloor.natural_terrain(catalogue, str(10 + k)).is_empty(), "%s keeps its built floor under the open sky" % names[k])
	# 5049: the room before a gate is the ground in front of it, not the gate (a name that puts it beside a raised thing, BESIDE_NAME)
	check(PlaceFloor.natural_terrain(catalogue, "15") == "HILLS", "Before the Castle Gate under the open sky is its land's: '%s'" % PlaceFloor.natural_terrain(catalogue, "15"))
	check(PlaceFloor.terrain_of(catalogue, "10") == "HILLS" and PlaceFloor.terrain_of(catalogue, "12") == "INDOORS",
		"terrain_of() follows: the pen HILLS, the tower's top INDOORS")
	catalogue.open_skies = {}
	check(PlaceFloor.natural_terrain(catalogue, "10").is_empty(), "the sky no longer stated, the pen is a built floor again (asked each time)")
	# FIX.480: a frame is only a coordinate system, not evidence that every room in it is a building. The old early return in
	# natural_terrain() made an Underground Cavern and every other natural INDOORS place in an instance paving.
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
	# FIX.653 (decided by Fable, 2026-11-26; ADR 0104, one complex one dressing): a building's space takes one floor. A room of a house
	# space whose name is no built word (A Dusty Hallway, beside a field) is built where another room of the space is built by its name;
	# a house space none of whose rooms is (a den, a mound) keeps every room natural; a cave's space keeps the room by room rule.
	var houses := MapCatalogue.new()
	houses.index_room(room("70", "INDOORS", "A Musty Old Room", [0, 0, 0], {"east": "71", "north": "79"}))
	houses.index_room(room("71", "INDOORS", "A Dusty Hallway", [1, 0, 0], {"west": "70", "north": "78"}))
	houses.index_room(room("72", "INDOORS", "At a Caravanserai", [0, -1, 0], {"north": "70"}))
	houses.index_room(room("78", "FIELD", "A Concealed Enclosure", [1, 1, 0], {"south": "71"}))
	houses.index_room(room("79", "FIELD", "A Wide Clearing", [0, 1, 0], {"south": "70"}))
	houses.index_room(room("80", "INDOORS", "Mossy Den", [5, 0, 0], {"east": "81", "north": "89"}))
	houses.index_room(room("81", "INDOORS", "Under the Mound", [6, 0, 0], {"west": "80"}))
	houses.index_room(room("89", "FIELD", "A Meadow", [5, 1, 0], {"south": "80"}))
	houses.index_room(room("90", "INDOORS", "A Damp Passage", [10, 0, 0], {"east": "91", "north": "99"}))
	houses.index_room(room("91", "INDOORS", "A Small Chamber", [11, 0, 0], {"west": "90"}))
	houses.index_room(room("99", "FIELD", "A Hillside", [10, 1, 0], {"south": "90"}))
	LayoutSpaces.apply_spaces(houses.layout, SpaceFixture.section({
		"space:house": {"rooms": ["70", "71", "72"], "front": "79 south", "origin": "hand", "display": "instance", "family": "house"},
		"space:den": {"rooms": ["80", "81"], "front": "89 south", "origin": "hand", "display": "instance", "family": "house"},
		"space:cave": {"rooms": ["90", "91"], "front": "99 south", "origin": "hand", "display": "instance", "family": "cave"}}))
	check(houses.layout.family_of(houses.layout.space_of("71")) == "house", "the made-up house is a house space")
	check(not str((PlaceFloor.table(houses)["plain"] as Dictionary).get("71", "")).is_empty(),
		"by its name alone the Dusty Hallway beside a field would be a natural place")
	for id: String in ["70", "71", "72"]:
		check(PlaceFloor.natural_terrain(houses, id).is_empty() and PlaceFloor.terrain_of(houses, id) == "INDOORS",
			"every room of the house space is a built floor: %s is %s" % [id, PlaceFloor.terrain_of(houses, id)])
	for id: String in ["80", "81"]:
		check(not PlaceFloor.natural_terrain(houses, id).is_empty(), "a house space with no built room keeps %s natural" % id)
	check(not PlaceFloor.natural_terrain(houses, "90").is_empty() and PlaceFloor.natural_terrain(houses, "91").is_empty(),
		"a cave's space keeps the room by room rule: the passage natural, the chamber built")
	# FIX.537 (ADR 0166, the Blue Mountains' great cavern Gabil Felak: walls of natural rock over paved flags and the dwarves' tiles): a
	# room whose own entry states its walls natural rock has the rock's floor, a cavern's, whatever the map calls it; a look only, never
	# a natural place laid on the land; a street beside it keeps its paving.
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
	# Its words say "the floor is perfectly smooth": no stalagmite stands on it (TerrainDressing.smooth_floor()).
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
	# FIX.297, the user at 7658 A Washed-out Trail: "The trail is affected by some water but goes squarish. Why?": a way over the water the
	# map calls SHALLOW (its name a way, a road out of it, its words the water below) is the land's; a marsh's wet path stays wet.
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
