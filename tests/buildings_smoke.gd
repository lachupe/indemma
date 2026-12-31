# tier: parked
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")


const UNTESTED_ROOMS: Array[String] = ["6894", "113272", "113256"]

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, cell: Array, exits: Dictionary, sundeath: String) -> Dictionary:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	return {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": cell,
		"fields": {"terrain": [terrain], "description": ["Plain walls and a floor."], "sundeath": [sundeath]},
		"exits": built}

func street(id: String, cell: Array, exits: Dictionary) -> Dictionary:
	return room(id, "CITY", cell, exits, "SUNDEATH")

func inside(id: String, cell: Array, exits: Dictionary) -> Dictionary:
	return room(id, "INDOORS", cell, exits, "NO_SUNDEATH")

func run() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(street("1", [0, 0, 0], {"east": "2"}))
	catalogue.index_room(inside("2", [1, 0, 0], {"west": "1", "east": "3"}))
	catalogue.index_room(inside("3", [2, 0, 0], {"west": "2"}))
	catalogue.index_room(inside("4", [1, 1, 0], {"north": "5"}))
	catalogue.index_room(street("5", [1, 2, 0], {"south": "4"}))
	catalogue.index_room(street("15", [-1, 5, 0], {"east": "6"}))
	for step: int in range(9):
		var exits: Dictionary = {}
		if step == 0: exits["west"] = "15"
		else: exits["west"] = str(6 + step - 1)
		if step < 8: exits["east"] = str(6 + step + 1)
		catalogue.index_room(inside(str(6 + step), [step, 5, 0], exits))
	catalogue.index_room(inside("16", [0, 10, 0], {"east": "17"}))
	catalogue.index_room(inside("17", [1, 10, 0], {"west": "16"}))
	catalogue.index_room(street("19", [5, 0, 0], {"east": "18"}))
	catalogue.index_room(room("18", "TUNNEL", [6, 0, 0], {"west": "19"}, "NO_SUNDEATH"))
	catalogue.index_room(street("21", [9, 0, 0], {"east": "20"}))
	catalogue.index_room(inside("20", [10, 0, 0], {"west": "21"}))
	catalogue.index_room(room("22", "FIELD", [10, 0, 1], {}, "SUNDEATH"))
	catalogue.index_room(street("24", [14, 0, 0], {"east": "23"}))
	catalogue.index_room(inside("23", [15, 0, 0], {"west": "24"}))
	catalogue.index_room(room("25", "FIELD", [15, 1, 1], {}, "SUNDEATH"))
	catalogue.index_room(room("30", "TUNNEL", [20, 0, 0], {"east": "31"}, "NO_SUNDEATH"))
	catalogue.index_room(room("31", "CITY", [21, 0, 0], {"west": "30", "east": "32"}, ""))
	catalogue.index_room(inside("32", [22, 0, 0], {"west": "31"}))
	for step: int in range(9):
		var exits: Dictionary = {}
		if step > 0: exits["west"] = str(40 + step - 1)
		if step < 8: exits["east"] = str(40 + step + 1)
		if step == 4: exits["north"] = "50"
		if step == 2: exits["south"] = "51"
		if step == 6: exits["south"] = "52"
		var road: Dictionary = room(str(40 + step), "CITY", [step, 20, 0], exits, "NO_SUNDEATH")
		road["name"] = "Dark Road"
		catalogue.index_room(road)
	catalogue.index_room(inside("50", [4, 21, 0], {"south": "44"}))
	var gates: Dictionary = room("51", "CITY", [2, 19, 0], {"north": "42", "east": "52"}, "NO_SUNDEATH")
	gates["name"] = "Gates to the Citadel"
	catalogue.index_room(gates)
	var under_walls: Dictionary = room("52", "CITY", [6, 19, 0], {"north": "46", "west": "51"}, "NO_SUNDEATH")
	under_walls["name"] = "Dark Road"
	catalogue.index_room(under_walls)

	catalogue.index_room(street("60", [30, 0, 0], {"east": "61", "north": "63"}))
	var ruin: Dictionary = inside("61", [31, 0, 0], {"west": "60", "east": "62"})
	ruin["name"] = "Ruined Gatehouse"
	catalogue.index_room(ruin)
	catalogue.index_room(inside("62", [32, 0, 0], {"west": "61"}))
	var roofless: Dictionary = room("80", "FIELD", [50, 0, 0], {}, "SUNDEATH")
	roofless["name"] = "Ruined Cottage"
	catalogue.index_room(roofless)
	catalogue.index_room(room("81", "FIELD", [52, 0, 0], {}, "SUNDEATH"))
	catalogue.index_room(inside("63", [30, -1, 0], {"south": "60"}))
	catalogue.index_room(street("72", [40, 1, 0], {"south": "71"}))
	catalogue.index_room(street("73", [40, -2, 0], {"north": "70"}))
	var hall: Dictionary = inside("70", [40, -1, 0], {"north": "71", "south": "73"})
	var porch: Dictionary = inside("71", [40, 0, 0], {"south": "70", "north": "72"})
	(hall["exits"]["south"] as Dictionary)["flags"] = ["EXIT", "DOOR"]
	(porch["exits"]["north"] as Dictionary)["flags"] = ["EXIT", "DOOR"]
	catalogue.index_room(hall)
	catalogue.index_room(porch)
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	var index := MapBuildings.new()
	index.configure(catalogue, overlay)

	check(index.key_of("2") == "2" and index.key_of("3") == "2", "A shop and its back room are one building")
	check(index.key_of("4") == "4", "The room next door is a building of its own")
	check(index.key_of("1").is_empty() and index.key_of("5").is_empty(), "A street is not a building")
	check(index.key_of("6") == "6" and index.key_of("14") == "6" and index.building("6")["rooms"].size() == 9,
		"Nine joined rooms are one building with its lid, whatever its size")
	check(index.key_of("16") == "16" and index.key_of("17") == "16", "Interiors with no way out at all are a building with its lid")
	check(MapBuildings.encloses(catalogue, overlay, "40") and index.key_of("40").is_empty() and index.key_of("48").is_empty(),
		"Nine roads read roofed are a town's streets, with no lid")
	check(index.key_of("50") == "50" and index.building("50")["rooms"].size() == 1,
		"A hall off a town's streets has a lid of its own (MAPEDIT.47)")
	check(index.key_of("51").is_empty(), "A room between two of the streets is a stretch of them, with no lid")
	check(index.key_of("18").is_empty(), "A cave is not a building")
	check(index.key_of("61").is_empty() and index.key_of("62").is_empty() and index.key_of("63") == "63",
		"A ruin's rooms have no lid, the house beside it has its own")
	check(SkyRule.on(catalogue, overlay).sky("31") == SkyRule.UNDERGROUND, "sky: a room sealed in by rock is under rock")
	check(index.key_of("31").is_empty() and index.key_of("32").is_empty(),
		"sky: and neither it nor the shop off it has a lid")

	var cluster: Dictionary = index.building("2")
	check(cluster["rooms"].size() == 2, "The building knows its rooms")
	house_record_checks(catalogue)

	var leafy: MapOverlay = RoomLook.adopt(MapOverlay.new())
	leafy.data["rooms"]["1"] = {"props": ["tree"]}
	leafy.data["rooms"]["2"] = {"props": ["tree"]}
	catalogue.layout.buildings = MapBuildings.records(catalogue, leafy)
	var leafy_index := BuildingIndex.new()
	leafy_index.configure(catalogue)
	var tops: Dictionary[String, float] = {}
	for id: String in ["1", "2"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, leafy, id, leafy_index)
		MapProps.build(view, catalogue, leafy)
		var tree: Node3D = view.get_node_or_null("Props/tree") as Node3D
		check(tree != null, "FIX.85: the tree listed in room %s stands in it" % id)
		check(view.lidded == (id == "2"), "FIX.85: room %s knows whether it is under a lid" % id)
		if tree != null:
			tops[id] = tree.position.y + (tree.get_meta("extent") as AABB).end.y * tree.scale.y
		view.queue_free()
	if tops.size() == 2 and tops["1"] > MapRoof.eave_height():
		check(tops["2"] <= MapRoof.eave_height() - MapRoof.CLEARANCE + 0.001,
			"FIX.85: a tree under a lid stays under the eaves: %.2f under %.2f" % [tops["2"], MapRoof.eave_height()])
		check(tops["2"] > 0.5 * tops["1"], "FIX.85: and is still a tree: %.2f of %.2f" % [tops["2"], tops["1"]])
	else:
		print("FIX.85: the tree is no taller than the eaves here (%s); the under-eaves check is skipped" % [tops])
	check(bool(cluster["ridge_x"]), "A row along x gets a ridge along x")

	var authored: MapOverlay = RoomLook.adopt(MapOverlay.new())
	authored.data["rooms"]["4"] = {"building": false}
	authored.data["rooms"]["18"] = {"building": true}
	check(OverlaySchema.patch_error({"building": true}).is_empty(), "building is an overlay field")
	check(not OverlaySchema.patch_error({"building": "yes"}).is_empty(), "A non-flag building is rejected")
	var authored_index := MapBuildings.new()
	authored_index.configure(catalogue, authored)
	check(authored_index.key_of("4").is_empty(), "An authored refusal takes a room out of a building")
	check(authored_index.key_of("18") == "18", "An authored building is one whatever its terrain")

	var neighbour: Dictionary = index.building("4")
	check(not bool(neighbour["eaves"][0][3]), "No eave reaches over the house next door: %s" % [neighbour["eaves"]])
	check(bool(neighbour["eaves"][0][1]), "but one reaches over the street")
	check(bool(cluster["eaves"][0][2]), "and over the building's own next room")
	check(not bool(cluster["capped"][0]) and not bool(cluster["capped"][1]), "Nothing stands over the shop")
	check(index.key_of("20") == "20" and index.key_of("23") == "23", "The houses under a room and beside a slope are buildings")
	var covered: Dictionary = index.building("20")
	check(bool(covered["capped"][0]), "A room overhead covers the house under it")
	var covered_level: int = (covered["cells"][0] as Vector3i).z
	check(bool(BuildingIndex.on_level(covered, covered_level, covered_level + 1)["capped"][0]),
		"MAPEDIT.33: with the storey over it drawn, the room there is the house's cover")
	check(not bool(BuildingIndex.on_level(covered, covered_level, covered_level)["capped"][0])
		and not bool(BuildingIndex.on_level(covered, covered_level)["capped"][0]),
		"MAPEDIT.33: with only its own storey drawn, nothing covers the house and it gets its lid")
	check(bool(covered["capped"][0]), "MAPEDIT.33: and the building's own record is left as it was")
	var beneath := covered.duplicate()
	beneath["over"] = [["4"]]
	var over_level: int = catalogue.layout.storey_of("4")
	check(bool(BuildingIndex.on_level(beneath, covered_level, covered_level, catalogue.layout, BuildingIndex.Seen.new(over_level, "4"))["capped"][0]),
		"FIX.1496: a room of another place drawn over the house is its cover while that room's storey is shown")
	check(not bool(BuildingIndex.on_level(beneath, covered_level, covered_level, catalogue.layout, BuildingIndex.Seen.new(over_level - 1, "4"))["capped"][0])
		and not bool(BuildingIndex.on_level(beneath, covered_level, covered_level + 1, catalogue.layout)["capped"][0]),
		"FIX.1496: seen from under that room, the house has its lid")
	var climbing: Dictionary = index.building("23")
	check(not bool(climbing["eaves"][0][1]), "No eave reaches over ground that rises a storey")
	var hidden := MapRoof.new()
	root.add_child(hidden)
	hidden.build(covered, {"tint": Color.WHITE, "saturation": 0.5, "roof": Color.GRAY, "gable": Color.GRAY})
	check(hidden.pieces.is_empty(), "and it gets no lid, which would stand up through that room's floor")
	check(not hidden.blocks(Vector3(160.0, 30.0, 0.0), Vector3(160.0, 0.5, 0.0)), "and a lid with nothing in it is never in the way")
	hidden.queue_free()

	var roof := MapRoof.new()
	root.add_child(roof)
	roof.build(cluster, {"tint": Color.WHITE, "saturation": 0.5,
		"roof": Color(0.35, 0.26, 0.21), "gable": Color(0.52, 0.47, 0.40)})
	await process_frame
	check(roof.rooms.size() == 2, "The lid knows who is under it")
	var kit: bool = NatureMeshes.mesh("roof_gable") != null
	var boarded: bool = kit and MapRoof.wall_height() > 0.0 and roof.base - MapRoof.wall_height() >= MapRoof.FASCIA_MIN
	check(roof.pieces.size() == ((2 if boarded else 1) if kit else 2), "Lid surfaces: %d" % roof.pieces.size())
	var slopes: MeshInstance3D = roof.pieces[0]
	var lid_box: AABB = slopes.transform * slopes.mesh.get_aabb()
	check(roof.base >= MapRoof.BASE and absf(roof.base - MapRoof.eave_height()) < 0.01, "The lid sits at the eave height: %f" % roof.base)
	check(absf(lid_box.position.y - roof.base) < 0.01, "The lid starts clear of the tops of the walls: %f" % lid_box.position.y)
	check(absf(lid_box.end.y - (roof.base + roof.rise)) < 0.01, "and rises to one ridge")
	for family: String in WallKits.packs():
		for piece: String in ["wall", "wall_half", "gate"]:
			var mesh: Mesh = CaveKit.mesh(piece, family)
			if mesh != null:
				check(roof.base >= mesh.get_aabb().end.y + MapRoof.CLEARANCE - 0.001,
					"The lid clears the %s %s: %f over %f" % [family, piece, roof.base, mesh.get_aabb().end.y])
	if boarded:
		var board: AABB = roof.fascia.transform * roof.fascia.mesh.get_aabb()
		check(board.position.y < MapRoof.wall_height() and absf(board.end.y - roof.base) < 0.01,
			"The board closes the gap from the walls to the eaves: %s" % board)
		roof.seat_on(roof.base + 0.3, MapRoof.wall_height())
		board = roof.fascia.transform * roof.fascia.mesh.get_aabb()
		lid_box = slopes.transform * slopes.mesh.get_aabb()
		check(absf(lid_box.position.y - roof.base) < 0.01 and board.position.y < MapRoof.wall_height()
			and absf(board.end.y - roof.base) < 0.01, "and still does once the lid is seated higher: %s" % board)
		roof.seat_on(roof.base - 0.3, MapRoof.wall_height())
	check(roof.extent.size.x > Grid.SIZE, "The lid covers both cells")
	var lid_at: AABB = roof.global_transform * roof.extent
	var over: Vector3 = lid_at.get_center()
	check(roof.blocks(Vector3(over.x, 30.0, over.z), Vector3(over.x, 0.5, over.z)), "A lid overhead is in the way")
	check(not roof.blocks(Vector3(lid_at.end.x + 40.0, 30.0, over.z), Vector3(lid_at.end.x + 40.0, 0.5, over.z)), "A lid beside the line is not")
	check(not roof.blocks(Vector3(over.x + 400.0, 30.0, over.z), Vector3(over.x + 400.0, 0.5, over.z)), "A lid elsewhere is not")
	check(roof.blocks(Vector3(over.x, over.y, lid_at.position.z - 40.0), Vector3(over.x, over.y, lid_at.end.z + 10.0)), "A lid in front of the figure is in the way")
	check(not roof.blocks(Vector3(over.x, over.y, lid_at.position.z - 40.0), Vector3(over.x, over.y, lid_at.position.z - 10.0)), "A lid behind the figure is not")
	var opaque: Material = roof.pieces[0].material_override
	roof.set_faded(true)
	check(roof.pieces[0].material_override != opaque, "A lid in the way goes see-through")
	roof.set_faded(false)
	check(roof.pieces[0].material_override == opaque, "and comes back")
	roof.queue_free()

	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		var world := MapCatalogue.new()
		check(world.load_map(map_path), world.error)
		if world.error.is_empty():
			var visuals: MapOverlay = RoomLook.adopt(MapOverlay.new())
			visuals.seeding = RoomSeeding.seeded_items
			check(OverlayMerge.load_files(visuals, MapOverlay.DEFAULTS, world), visuals.error)
			var world_index := MapBuildings.new()
			world_index.configure(world, visuals)
			var found: Dictionary[String, bool] = {}
			var housed: int = 0
			var sizes: Dictionary[int, int] = {}
			for id: String in world.room_table.ids():
				var key: String = world_index.key_of(id)
				if key.is_empty(): continue
				housed += 1
				found[key] = true
			for key: String in found:
				var size: int = int(world_index.building(key)["rooms"].size())
				sizes[size] = int(sizes.get(size, 0)) + 1
			print("Buildings: %d, holding %d rooms; sizes %s" % [found.size(), housed, sizes])
			var members: int = 0
			for size: int in sizes:
				members += size * sizes[size]
			check(housed > 0 and members == housed, "Building membership accounts for all %d housed rooms" % housed)
			var largest: int = 0
			for size: int in sizes:
				largest = maxi(largest, size)
			check(largest > RuleSettings.new().house_max_rooms,"A keep of more than %d rooms has its lid: the largest has %d" % [RuleSettings.new().house_max_rooms, largest])
			var cellars: int = 0
			for id: String in world.room_table.ids():
				if world_index.key_of(id).is_empty() or UNTESTED_ROOMS.has(id): continue
				var stated: Variant = visuals.data["rooms"].get(id)
				var cellar: bool = stated is Dictionary and str((stated as Dictionary).get("sky", "")) == SkyRule.UNDERGROUND \
					and (stated as Dictionary).get("building", false) == true
				if cellar:
					cellars += 1
					check(SkyRule.on(world, visuals).sky(id) == SkyRule.UNDERGROUND, "The cellar %s stated under the ground is drawn so" % id)
					continue
				check(SkyRule.on(world, visuals).sky(id) != SkyRule.UNDERGROUND,
					"Room %s is under rock and in a building, and no layer states it a cellar" % id)
			check(cellars >= 2, "The stated cellars are rooms of their buildings: %d" % cellars)
			for id: String in world.room_table.ids():
				var key: String = world_index.key_of(id)
				if not key.is_empty():
					var rooms: Array[String] = []
					rooms.assign(world_index.building(key)["rooms"])
					check(not MapBuildings.ruined(world, rooms) or world_index.chosen_in(rooms),
						"The building %s of room %s is a ruin's with no chosen model and has a lid" % [key, id])
			var sealed_in: Array[String] = []
			for key: String in found:
				var street: bool = false
				for id: String in world_index.building(key)["rooms"]:
					for direction: String in world.room_table.exits(id):
						for other: String in world.room_table.leads(id, direction):
							if world.room_table.has(other) and SkyRule.on(world, visuals).look_sky(other) == SkyRule.OPEN:
								street = true
				if not street and world_index.under_rock(world_index.building(key)["rooms"]): sealed_in.append(key)
			check(sealed_in.is_empty(), "sky: buildings with a lid that lie in rock: %s" % [sealed_in])
			await smial_checks(world, visuals, world_index)
			await survey_clearance(map_path)
		lid_fit_checks(map_path)

	print("Buildings smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func house_record_checks(catalogue: MapCatalogue) -> void:
	var cabin: String = "res://assets/props/meshy-houses/Small_Cabin.glb"
	if not ResourceLoader.exists(cabin):
		print("SKIP house record checks: no assets")
		return
	var modelled: MapOverlay = RoomLook.adopt(MapOverlay.new())
	modelled.data["rooms"]["71"] = {"house_model": cabin}
	var records: Array[Dictionary] = []
	for first: String in ["71", "70"]:
		var asked := MapBuildings.new()
		asked.configure(catalogue, modelled)
		var key: String = asked.key_of(first)
		records.append(DoorLook.house_record(catalogue, modelled, asked.building(key).get("house", {})))
		check(key == "70" and str(asked.building(key)["rooms"]) == str(["70", "71"]), "A building's rooms in id order whichever room is asked first")
		var lid: Dictionary = BuildingIndex.on_level(asked.building(key), 0, 0, catalogue.layout)
		check(lid.get("house", {}) == asked.building(key).get("house", {}) and not lid.get("house", {}).is_empty(), "Every lid of a building carries its house plan")
	var front: Array = records[0].get("front", [])
	check(records[0] == records[1] and str(records[0].get("model", "")) == cabin, "One house record whichever room is asked first")
	check(front.size() > 4 and str(front[4]) == "70" and int(front[1]) == 3 and str(front[2]) == "73" and bool(front[3]),
		"The house's front is the first door out in id order (70 south), not the lid's pick: %s" % [front])
	var chosen: MapOverlay = RoomLook.adopt(MapOverlay.new())
	for id: String in ["61", "80", "81"]:
		chosen.data["rooms"][id] = {"house_model": cabin}
	var ruins := MapBuildings.new()
	ruins.configure(catalogue, chosen)
	check(ruins.key_of("61") == "61" and ruins.key_of("62") == "61" and ruins.stands("62"),
		"A ruin with a chosen model stands it, one building over its rooms")
	check(str(DoorLook.house_record(catalogue, chosen, ruins.building("61").get("house", {})).get("model", "")) == cabin,
		"A ruin's chosen model is its house record's")
	check(ruins.stands("80") and not ruins.stands("81"),
		"A roofless ruin stands its chosen model; open ground that is no ruin stands none")
	var ruin: Array[String] = ["80"]
	var house: Array[String] = ["70", "71"]
	check(MapBuildings.keeps_inside(catalogue, chosen, ruin) and not MapBuildings.keeps_inside(catalogue, RoomLook.adopt(MapOverlay.new()), ruin),
		"A ruin keeps its chosen model inside: no ceiling, no kit walls; with no model chosen nothing is kept")
	var own_inside: MapOverlay = RoomLook.adopt(MapOverlay.new())
	own_inside.data["rooms"]["70"] = {"house_model": cabin, "house_inside": true}
	check(not MapBuildings.keeps_inside(catalogue, chosen, house) and MapBuildings.keeps_inside(catalogue, own_inside, house),
		"A closed house's model is taken off inside; a model that is its rooms' inside (ADR 0093) is kept")
	var empty := MapBuildings.new()
	empty.configure(catalogue, RoomLook.adopt(MapOverlay.new()))
	check(DoorLook.house_record(catalogue, RoomLook.adopt(MapOverlay.new()), empty.building(empty.key_of("70")).get("house", {})).is_empty(), "No house record where no model stands")

func angmar_checks(world: MapCatalogue, visuals: MapOverlay, index: MapBuildings) -> void:
	for id: String in ["102812", "102813"]:
		check(SkyRule.on(world, visuals).look_sky(id) == SkyRule.ROOFED and index.key_of(id) == "102812",
			"Inside a Towering Keep (%s) is roofed, a room of the keep's lid, not rock" % id)
	for id: String in ["102815", "102844", "102846", "102814"]:
		check(index.key_of(id) == "102812", "The keep's storey %s is under the keep's lid" % id)
	for id: String in ["102811", "102810", "102798"]:
		check(index.key_of(id) == id, "The hall %s off the Dark Roads has a lid of its own" % id)
	for id: String in ["102824", "102835", "102838", "102843", "102850"]:
		check(index.key_of(id) == "102824", "The citadel's room %s is under the citadel's lid" % id)
	for id: String in ["102807", "103000"]:
		check(SkyRule.on(world, visuals).look_sky(id) == SkyRule.OPEN and index.key_of(id).is_empty(),
			"%s is open by its words (the plaza of the stakes, the Fountain Court)" % id)
	for id: String in ["102823", "102806", "102796", "102816"]:
		check(index.key_of(id).is_empty(), "The street %s of the guard keep stays open on top" % id)

func lid_fit_checks(map_path: String) -> void:
	var options := LayoutPipeline.Options.new()
	options.seeding = RoomSeeding.seeded_items
	options.check_edits = false
	LayoutPipeline.warm()
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), options)
	check(laid.error.is_empty(), "FIX.75: the map is laid out: " + laid.error)
	if not laid.error.is_empty():
		return
	LayoutPipeline.commit(laid)
	var layout: MapLayout = laid.catalogue.layout
	var index := MapBuildings.new()
	index.configure(laid.catalogue, laid.overlay)
	if laid.catalogue.room_table.has("102796"):
		angmar_checks(laid.catalogue, laid.overlay, index)
	var seen: Dictionary = {}
	var lids: int = 0
	var off: Array[String] = []
	var fitted: int = 0
	var lowered: int = 0
	var high: Array[String] = []
	var apart: int = 0
	var stretched: Array[String] = []
	for id: String in laid.catalogue.room_table.ids():
		var key: String = index.key_of(id)
		if key.is_empty() or seen.has(key) or layout.realised(key):
			continue
		seen[key] = true
		var building: Dictionary = index.building(key)
		var levels: Dictionary = {}
		for cell: Vector3i in building["cells"]:
			levels[cell.z] = true
		for level: int in levels:
			var whole: Dictionary = BuildingIndex.on_level(building, level)
			var cluster: Dictionary = BuildingIndex.on_level(building, level, level, layout)
			if (cluster["rooms"] as Array).size() < (whole["rooms"] as Array).size():
				apart += 1
			var anchor: String = str(cluster["anchor"])
			var frame: StringName = layout.frame_of(anchor)
			var placed: Transform3D = LidPlacement.of_house(laid.catalogue, cluster, frame, Vector3i.ZERO)
			var plan := TypedRead.dict(BuildingIndex.resolved(laid.catalogue, "crowns"), anchor)
			var plot := BuildingIndex.plot_of(plan)
			var anchor_cell: Vector3i = cluster["cells"][maxi((cluster["rooms"] as Array).find(anchor), 0)]
			var base: Vector3 = RectIndex.cell_origin(layout, anchor, anchor_cell, frame)
			var cells := Rect2()
			var drawn := Rect2()
			var rects: Array[Rect2] = []
			for i: int in range((cluster["cells"] as Array).size()):
				var cell: Vector3i = cluster["cells"][i]
				var square := Rect2(Vector2(cell.x, cell.y) - plot * 0.5, plot)
				var planned := BuildingIndex.room_rect(plan, str(cluster["rooms"][i]))
				if planned.has_area():
					square = Rect2(planned.position + Vector2(anchor_cell.x, anchor_cell.y), planned.size)
				cells = square if i == 0 else cells.merge(square)
				var rect: Rect2 = layout.rect_of(str(cluster["rooms"][i]))
				drawn = rect if i == 0 else drawn.merge(rect)
				rects.append(rect)
			if BuildingIndex.footprint_groups(rects).size() != 1:
				stretched.append("%s %s" % [key, laid.catalogue.room_table.name_of(key)])
				continue
			var corners: Array[Vector3] = []
			for corner: Vector2 in [cells.position, cells.end]:
				var local := Vector3((corner.x - anchor_cell.x) * Grid.SIZE, 0.0, -(corner.y - anchor_cell.y) * Grid.SIZE)
				corners.append(placed * local)
			var want: Array[Vector3] = []
			for corner: Vector2 in [drawn.position, drawn.end]:
				want.append(base + Vector3((corner.x - anchor_cell.x) * Grid.SIZE, 0.0, -(corner.y - anchor_cell.y) * Grid.SIZE))
			lids += 1
			if not placed.basis.is_equal_approx(Basis.IDENTITY):
				fitted += 1
			var tall: float = 0.0
			for member: Variant in cluster["rooms"]:
				tall = maxf(tall, layout.scale_of(str(member)))
			if tall < 0.999:
				lowered += 1
				if absf(placed.basis.get_scale().y - tall) > 0.01:
					high.append("%s %s: rooms drawn at %.2f, lid at %.2f" % [key, laid.catalogue.room_table.name_of(key),
						tall, placed.basis.get_scale().y])
			var worst: float = 0.0
			var walls := TypedRead.arr(TypedRead.dict(BuildingIndex.tower_bodies(), anchor), "placements")
			var joined: bool = plan.is_empty() \
				and (cluster["rooms"] as Array).any(func(member: Variant) -> bool: return str(member) != anchor)
			if not plan.is_empty() or walls.is_empty():
				for k: int in 2:
					worst = maxf(worst, maxf(absf(corners[k].x - want[k].x), absf(corners[k].z - want[k].z)))
			elif not joined:
				worst = edges_missed(placed, walls, want[0].min(want[1]), want[0].max(want[1]),
					open_sides(laid.catalogue, anchor, cluster["rooms"], drawn)
						+ platform_ways(walls, cluster["rooms"].map(func(member: Variant) -> Dictionary: return laid.catalogue.room_table.exits(str(member)))))
			if joined:
				worst = maxf(worst, joined_house_miss(laid.catalogue, laid.overlay, cluster, placed, base, not walls.is_empty()))
			if worst > 0.05:
				off.append("%s %s (%s) %.2f" % [key, laid.catalogue.room_table.name_of(key), str(frame), worst])
	var terraces: int = 0
	for id: String in laid.catalogue.room_table.ids():
		if laid.catalogue.drawn(id) and RoomPlinths.terrace_gap(laid.catalogue, id) > 0.0:
			terraces += 1
	var under: Array[String] = []
	var post: float = RoomPlinths.terrace_gap(laid.catalogue, "1750", under)
	print("Terraces: %d open rooms stand on a slab over a building; the Post Office's platform's is %.2f over %s" % [terraces, post, under])
	check(post > 0.0 and under == ["1751"], "The platform over the Post Office stands on a slab over it: %.2f, %s" % [post, under])
	check(terraces > 0, "Open rooms over buildings have slabs: %d" % terraces)
	check_storey_slots(laid.catalogue, laid.overlay)
	var slab: MeshInstance3D = RoomPlinths.terrace_slab(0.45, Color.WHITE)
	var box: AABB = slab.transform * slab.mesh.get_aabb()
	check(absf(box.position.y + 0.45) < 0.01 and absf(box.end.y - RoomPlinths.TERRACE_TOP) < 0.01,
		"The slab runs from the walls' top to just under the floor: %s" % box)
	var hole := Rect2(1.0, -2.0, 2.4, 3.4)
	RoomPlinths.open_over(slab, hole)
	var faces: PackedVector3Array = slab.mesh.get_faces()
	var over: int = 0
	var round_it: int = 0
	for at: Vector2 in [hole.get_center(), hole.position + Vector2(0.1, 0.1), hole.end - Vector2(0.1, 0.1), Vector2(-6.0, 5.0), Vector2(6.5, -6.5)]:
		var met: bool = false
		for i: int in range(0, faces.size(), 3):
			met = met or Geometry3D.ray_intersects_triangle(Vector3(at.x, 1.0, at.y), Vector3.DOWN, slab.transform * faces[i],
				slab.transform * faces[i + 1], slab.transform * faces[i + 2]) != null
		if hole.has_point(at):
			over += int(met)
		else:
			round_it += int(met)
	check(over == 0 and round_it == 2, "The slab under a floor leaves a way down's opening open and stands round it: %d over it, %d of 2 round it" % [
		over, round_it])
	slab.free()
	print("FIX.75: %d lids, %d fitted to rooms drawn off their cells" % [lids, fitted])
	check(lids > 0, "FIX.75: the map's lids are measured: %d" % lids)
	check(off.is_empty(), "FIX.75: every lid covers its rooms as drawn; off by more than 0.05 units (%d): %s" % [off.size(), off])
	check(stretched.is_empty(), "A lid is over one footprint, not across a gap between its rooms (%d buildings cut to their largest group); over a gap: %s" % [apart, stretched.slice(0, 10)])
	print("MAPEDIT.14: %d lids over rooms drawn lower than full size, %d of them left at full height" % [lowered, high.size()])
	check(lowered > 0, "MAPEDIT.14: the map has lids over rooms drawn lower than full size: %d" % lowered)
	check(high.is_empty(), "MAPEDIT.14: a lid over rooms drawn lower stands as low as they are (%d of %d do not): %s"
		% [high.size(), lowered, high.slice(0, 10)])

func joined_house_miss(world: MapCatalogue, visuals: MapOverlay, cluster: Dictionary, placed: Transform3D, base: Vector3,
		tower_led: bool) -> float:
	var roof := MapRoof.new()
	roof.map_catalogue = world
	roof.map_overlay = visuals
	roof.read(cluster)
	var anchor: String = roof.anchor_id
	var over := HouseKitCrown.roofs_over(roof, anchor)
	var lidded := TypedRead.dict(TypedRead.dict(over[0], "crown"), "at") if not over.is_empty() else {}
	var towers := BuildingIndex.tower_bodies()
	var stands: Array[String] = []
	for room: String in roof.rooms:
		if not stands.has(room) and not lidded.has(room) and not TypedRead.arr(TypedRead.dict(towers, room), "placements").is_empty():
			stands.append(room)
	if stands.is_empty():
		roof.free()
		return 0.0
	var shifts: Dictionary[String, Vector3] = {}
	var targets := HouseKitCrown.plans_on(roof, anchor, over)
	for target: Dictionary in targets:
		if not target.has("body_of") and not over.is_empty():
			continue
		var room := TypedRead.text(target, "body_of", anchor)
		var rows := TypedRead.arr(TypedRead.dict(target, "crown"), "placements")
		if not rows.is_empty() and rows != HouseKitCrown.annex_of(room):
			shifts[room] = target["shift"]
	var from: Vector3i = roof.cells[maxi(roof.rooms.find(anchor), 0)]
	var worst: float = 0.0
	var bodied: Dictionary[String, bool] = {}
	var exits: Array = roof.rooms.map(func(member: String) -> Dictionary: return world.room_table.exits(member))
	for room: String in stands:
		if not shifts.has(room):
			worst = INF
			continue
		var tower := TypedRead.dict(towers, room)
		var walls := TypedRead.arr(tower, "placements")
		var own := world.layout.rect_of(room)
		bodied[room] = true
		for member: String in TypedRead.arr(tower, "rooms"):
			if roof.rooms.has(member):
				own = own.merge(world.layout.rect_of(member))
				bodied[member] = true
		var low := base + on_ground(own.position, from)
		var high := base + on_ground(own.end, from)
		worst = maxf(worst, edges_missed(placed * Transform3D(Basis.IDENTITY, shifts[room]), walls, low.min(high), low.max(high),
			open_sides(world, room, roof.rooms, own) + platform_ways(walls, exits)))
	var rest: Dictionary[String, Rect2] = {}
	var exposed: Array[String] = []
	for i: int in roof.cells.size():
		var room: String = roof.rooms[i]
		if bodied.has(room):
			continue
		var square := Rect2(Vector2(roof.cells[i].x, roof.cells[i].y) - Vector2.ONE * 0.5, Vector2.ONE)
		rest[room] = square.merge(rest[room]) if rest.has(room) else square
		if roof.covered_cells.has(roof.cells[i]):
			exposed.append(room)
	if over.is_empty():
		if not exposed.is_empty() and not HouseKitCrown.leaves_cells(roof, targets):
			worst = INF
	elif not exposed.all(func(room: String) -> bool: return over_roofs(over, room)):
		worst = INF
	if tower_led:
		if not over.is_empty() and not lidded.is_empty():
			var block := TypedRead.text(TypedRead.dict(over[0], "crown"), "block")
			var stored: Vector3 = placed * (over[0]["shift"] as Vector3)
			var meant := base + on_ground(world.layout.centre_of(block), from)
			worst = maxf(worst, maxf(absf(stored.x - meant.x), absf(stored.z - meant.z)))
		for room: String in rest:
			var rect := world.layout.rect_of(room)
			for pair: Array in [[rest[room].position, rect.position], [rest[room].end, rect.end]]:
				var laid_on: Vector3 = placed * on_ground(pair[0], from)
				var meant := base + on_ground(pair[1], from)
				worst = maxf(worst, maxf(absf(laid_on.x - meant.x), absf(laid_on.z - meant.z)))
	roof.free()
	return worst

func over_roofs(over: Array[Dictionary], room: String) -> bool:
	return over.any(func(target: Dictionary) -> bool:
		var crown := TypedRead.dict(target, "crown")
		var at := TypedRead.dict(crown, "at")
		return at.has(room) if not at.is_empty() else TypedRead.arr(crown, "rooms").has(room))

func on_ground(point: Vector2, from: Vector3i) -> Vector3:
	return Vector3((point.x - from.x) * Grid.SIZE, 0.0, -(point.y - from.y) * Grid.SIZE)

func edges_missed(placed: Transform3D, walls: Array, low: Vector3, high: Vector3, open: Array[int]) -> float:
	var middle: Vector3 = (low + high) * 0.5
	var outer: Dictionary[int, AABB] = outer_pieces(placed, walls, "tower_wall", middle)
	var broken: Dictionary[int, AABB] = outer_pieces(placed, walls, "tower_broken", middle)
	for side: int in broken:
		if not outer.has(side):
			outer[side] = broken[side]
	var rails: Dictionary[int, AABB] = outer_pieces(placed, walls, "tower_rail", middle)
	for side: int in rails:
		if not outer.has(side):
			outer[side] = (rails[side] as AABB).grow(0.5)
	var worst: float = INF if outer.is_empty() else 0.0
	for side: int in range(4):
		if not outer.has(side):
			worst = worst if open.has(side) else INF
			continue
		var axis: int = side - side % 2
		var box: AABB = outer[side]
		var edge: float = high[axis] if side % 2 == 1 else low[axis]
		worst = maxf(worst, maxf(box.position[axis] - edge, edge - box.end[axis]))
	return worst

func outer_pieces(placed: Transform3D, walls: Array, part: String, middle: Vector3) -> Dictionary[int, AABB]:
	var outer: Dictionary[int, AABB] = {}
	for wall: Variant in walls:
		if str(wall.get("part", "")) != part:
			continue
		var size := Vector3(wall["size"][0], wall["size"][1], wall["size"][2])
		var at := Vector3(wall["origin"][0], wall["origin"][1], wall["origin"][2])
		var box: AABB = placed * Transform3D(Basis(Vector3.UP, deg_to_rad(float(wall.get("yaw", 0.0)))), at) * AABB(-size * 0.5, size)
		var axis: int = 2 if box.size.x > box.size.z else 0
		var far: float = box.get_center()[axis] - middle[axis]
		var side: int = axis + int(far > 0.0)
		if not outer.has(side) or absf(far) > absf((outer[side] as AABB).get_center()[axis] - middle[axis]):
			outer[side] = box
	return outer

func open_sides(world: MapCatalogue, anchor: String, members: Array, drawn: Rect2) -> Array[int]:
	var layout: MapLayout = world.layout
	var beside: Array[String] = layout.taken_by(drawn.grow(0.5), layout.frame_of(anchor), layout.storey_of(anchor), members)
	var found: Array[int] = []
	for side: int in range(4):
		var across: int = 0 if side < 2 else 1
		var along: int = 1 - across
		var out: float = 1.0 if side == 1 or side == 2 else -1.0
		var edge: float = drawn.end[across] if out > 0.0 else drawn.position[across]
		var spans: Array[Vector2] = []
		for other: String in beside:
			var rect: Rect2 = layout.rect_of(other)
			var through: bool = rect.position[across] + 0.07 < edge and edge < rect.end[across] - 0.07
			var near: float = edge + out * 0.01
			var against: bool = rect.position[across] <= near and near <= rect.end[across] \
				and BakedRooms.sky(world, other) == BakedRooms.ROOFED
			if through or against:
				spans.append(Vector2(rect.position[along], rect.end[along]))
		spans.sort()
		var reach: float = drawn.position[along]
		for span: Vector2 in spans:
			if span.x <= reach + 0.04:
				reach = maxf(reach, span.y)
		if reach >= drawn.end[along] - 0.04:
			found.append(side)
	return found

func platform_ways(walls: Array, exits: Array) -> Array[int]:
	var found: Array[int] = []
	if walls.any(func(wall: Variant) -> bool: return str(wall.get("part", "")) in ["tower_wall", "tower_broken"]):
		return found
	var names: Array[String] = ["west", "east", "north", "south"]
	for side: int in range(4):
		if exits.any(func(ways: Dictionary) -> bool: return ways.has(names[side])):
			found.append(side)
	return found

func edge_checks() -> void:
	var walls: Array[Dictionary] = []
	for at: Array in [[-4.0, 0.0, 0.9, 8.0], [4.0, 0.0, 0.9, 8.0], [0.0, -4.0, 8.0, 0.9], [0.0, 4.0, 8.0, 0.9]]:
		walls.append({"part": "tower_wall", "size": [at[2], 3.0, at[3]], "origin": [at[0], 1.5, at[1]]})
	var low := Vector3(-4.0, 0.0, -4.0)
	var high := Vector3(4.0, 0.0, 4.0)
	var shut: Array[int] = []
	var west: Array[int] = [0]
	check(edges_missed(Transform3D.IDENTITY, walls, low, high, shut) < 0.05, "A tower walled on four sides stands on its rooms' edges")
	check(edges_missed(Transform3D.IDENTITY, walls.slice(1), low, high, shut) == INF, "A tower side with no wall fails")
	check(edges_missed(Transform3D.IDENTITY, walls.slice(1), low, high, west) < 0.05, "A side the layout closes with other rooms needs none")
	check(edges_missed(Transform3D.IDENTITY, [], low, high, [0, 1, 2, 3]) == INF, "A tower with no wall at all fails")
	var rails: Array[Dictionary] = []
	for wall: Dictionary in walls:
		var at: Array = wall["origin"]
		rails.append({"part": "tower_rail", "size": [minf(wall["size"][0], 7.0), 0.2, minf(wall["size"][2], 7.0)],
			"origin": [at[0] * 0.875, 1.0, at[2] * 0.875]})
	check(edges_missed(Transform3D.IDENTITY, rails, low, high, shut) < 0.05, "An open platform railed on four sides needs no wall")
	check(edges_missed(Transform3D.IDENTITY, rails.slice(1), low, high, shut) == INF, "A platform side with neither rail nor wall fails")
	var west_way: Array[Dictionary] = [{"west": {}}]
	check(edges_missed(Transform3D.IDENTITY, rails.slice(1), low, high, platform_ways(rails.slice(1), west_way)) < 0.05,
		"A platform side with a way through it needs no rail")
	check(edges_missed(Transform3D.IDENTITY, walls.slice(1), low, high, platform_ways(walls.slice(1), west_way)) == INF,
		"A way does not excuse a walled tower's missing wall")

func roof_skin(roof: Node) -> Array[PackedVector3Array]:
	var skin: Array[PackedVector3Array] = []
	for part: Node in roof.find_children("*", "MeshInstance3D", true, false):
		var shown := part as MeshInstance3D
		if shown.mesh != null and shown.visible and shown.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			skin.append(shown.global_transform * shown.mesh.get_faces())
	return skin

func stands_over(faces: PackedVector3Array, lid: AABB, skin: Array[PackedVector3Array]) -> bool:
	var within := AABB(lid.position + Vector3(0.01, 0.001, 0.01), lid.size - Vector3(0.02, 0.001, 0.02))
	var planes: Array[Plane] = [Plane(Vector3.LEFT, -within.position.x), Plane(Vector3.RIGHT, within.end.x),
		Plane(Vector3.DOWN, -within.position.y), Plane(Vector3.UP, within.end.y),
		Plane(Vector3.FORWARD, -within.position.z), Plane(Vector3.BACK, within.end.z)]
	for i: int in range(0, faces.size(), 3):
		var part: PackedVector3Array = faces.slice(i, i + 3)
		for plane: Plane in planes:
			part = Geometry3D.clip_polygon(part, plane)
			if part.is_empty():
				break
		if part.is_empty():
			continue
		var middle := Vector3.ZERO
		for point: Vector3 in part:
			middle += point / part.size()
		var samples: Array[Vector3] = [middle]
		for point: Vector3 in part:
			samples.append(point.lerp(middle, 0.02))
		for point: Vector3 in samples:
			if not under_skin(point, skin):
				return true
	return false

func under_skin(point: Vector3, skin: Array[PackedVector3Array]) -> bool:
	for triangles: PackedVector3Array in skin:
		for j: int in range(0, triangles.size(), 3):
			if Geometry3D.ray_intersects_triangle(point, Vector3.UP, triangles[j], triangles[j + 1], triangles[j + 2]) != null:
				return true
	return false

func skin_checks() -> void:
	var lid := AABB(Vector3(0.0, 1.0, 0.0), Vector3(4.0, 2.0, 4.0))
	var skin: Array[PackedVector3Array] = [PackedVector3Array([Vector3(-1.0, 2.0, -1.0), Vector3(9.0, 2.0, -1.0), Vector3(-1.0, 2.0, 9.0)])]
	var hidden := PackedVector3Array([Vector3(1.0, 1.2, 1.0), Vector3(2.0, 1.5, 1.0), Vector3(1.0, 1.5, 2.0)])
	var through := PackedVector3Array([Vector3(1.0, 1.2, 1.0), Vector3(2.0, 2.5, 1.0), Vector3(1.0, 1.5, 2.0)])
	check(not stands_over(hidden, lid, skin), "A part wholly under the roof's skin is not in the roof")
	check(stands_over(through, lid, skin), "A part standing out over the roof's skin is in it")

func pierces(faces: PackedVector3Array, ceiling: PackedVector3Array) -> bool:
	if ceiling.is_empty():
		return false
	var held := AABB(ceiling[0], Vector3.ZERO)
	for point: Vector3 in ceiling:
		held = held.expand(point)
	held = held.grow(0.01)
	for i: int in range(0, faces.size(), 3):
		for k: int in range(3):
			var from: Vector3 = faces[i + k]
			var to: Vector3 = faces[i + (k + 1) % 3]
			if not held.intersects_segment(from, to) and not held.has_point(from):
				continue
			for j: int in range(0, ceiling.size(), 3):
				var met: Variant = Geometry3D.segment_intersects_triangle(from, to, ceiling[j], ceiling[j + 1], ceiling[j + 2])
				if met == null:
					continue
				var flat := Plane(ceiling[j], ceiling[j + 1], ceiling[j + 2])
				if minf(flat.distance_to(from), flat.distance_to(to)) < -0.01 and maxf(flat.distance_to(from), flat.distance_to(to)) > 0.01:
					return true
		var face := Plane(faces[i], faces[i + 1], faces[i + 2])
		var around: AABB = AABB(faces[i], Vector3.ZERO).expand(faces[i + 1]).expand(faces[i + 2]).grow(0.01)
		if face.normal == Vector3.ZERO or not held.intersects(around):
			continue
		for j: int in range(0, ceiling.size(), 3):
			var flat := Plane(ceiling[j], ceiling[j + 1], ceiling[j + 2])
			var low: float = INF
			var high: float = -INF
			for k: int in range(3):
				low = minf(low, flat.distance_to(faces[i + k]))
				high = maxf(high, flat.distance_to(faces[i + k]))
			if low >= -0.01 or high <= 0.01:
				continue
			for k: int in range(3):
				var from: Vector3 = ceiling[j + k]
				var to: Vector3 = ceiling[j + (k + 1) % 3]
				if minf(face.distance_to(from), face.distance_to(to)) < -0.01 and maxf(face.distance_to(from), face.distance_to(to)) > 0.01 \
						and Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2]) != null:
					return true
	return false

func ceiling_checks() -> void:
	var ceiling := PackedVector3Array([Vector3(-1.0, 2.0, -1.0), Vector3(9.0, 2.0, -1.0), Vector3(-1.0, 2.0, 9.0)])
	var below := PackedVector3Array([Vector3(1.0, 1.2, 1.0), Vector3(2.0, 1.5, 1.0), Vector3(1.0, 1.5, 2.0)])
	var through := PackedVector3Array([Vector3(1.0, 1.2, 1.0), Vector3(2.0, 2.5, 1.0), Vector3(1.0, 1.5, 2.0)])
	check(not pierces(below, ceiling), "A part under the ceiling does not pierce it")
	check(pierces(through, ceiling), "A part standing through the ceiling pierces it")
	var wide := PackedVector3Array([Vector3(4.0, 1.0, -20.0), Vector3(4.0, 1.0, 20.0), Vector3(4.0, 30.0, 0.0)])
	check(pierces(wide, ceiling), "A large face cut by the ceiling's edge pierces it")
	var beyond := PackedVector3Array([Vector3(9.0, 1.0, -20.0), Vector3(9.0, 1.0, 20.0), Vector3(9.0, 30.0, 0.0)])
	check(not pierces(beyond, ceiling), "A face at the ceiling's corner does not pierce it")

func survey_clearance(map_path: String) -> void:
	skin_checks()
	ceiling_checks()
	edge_checks()
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		return
	var world: MapCatalogue = laid.catalogue
	var visuals: MapOverlay = laid.overlay
	world.loaded_from = MapCatalogue.TEXT
	var layout: MapLayout = world.layout
	var drawn := BuildingIndex.new()
	drawn.configure(world)
	var index := MapBuildings.new()
	index.configure(world, visuals)
	var found: Dictionary[String, bool] = {}
	for id: String in world.room_table.ids():
		var key: String = index.key_of(id)
		if not key.is_empty():
			found[key] = true
	var keys: Array = found.keys().filter(func(key: Variant) -> bool:
		return not (index.building(str(key))["rooms"] as Array).any(
			func(id: Variant) -> bool: return layout.frame_of(str(id)) != MapLayout.WORLD))
	keys.sort()
	var step: int = maxi(1, keys.size() / 150)
	var picked: Array = []
	for n: int in range(0, keys.size(), step):
		picked.append(keys[n])
	var by_tree: int = 0
	for key: Variant in keys:
		if picked.has(key):
			continue
		var treed: bool = false
		for id: String in index.building(str(key))["rooms"]:
			for side: int in range(4):
				for other: Variant in layout.rooms_at(MapLayout.WORLD, layout.cell_of(id) + Grid.OFFSETS[side]):
					if RoomFacts.stands_aloft(world, visuals, str(other)):
						treed = true
		if treed:
			picked.append(key)
			by_tree += 1
	print("Lids: %d buildings with a room up a tree beside them sampled as well" % by_tree)
	print("Lids: %d of %d buildings left out, drawn in a frame of their own (lid_fit_checks)" % [found.size() - keys.size(), found.size()])
	var sampled: int = 0
	var unceiled: Dictionary[String, int] = {}
	var lifted: int = 0
	var worst: float = -INF
	var worst_where: String = ""
	for picked_key: Variant in picked:
		var cluster: Dictionary = index.building(str(picked_key))
		var anchor: Vector3i = cluster["cells"][maxi((cluster["rooms"] as Array).find(cluster["anchor"]), 0)]
		var holder := MapHolder.new()
		root.add_child(holder)
		var views: Dictionary = {}
		var members: Dictionary = {}
		for id: String in cluster["rooms"]:
			members[id] = true
		var beside: Array = []
		for id: String in cluster["rooms"]:
			for side: int in range(4):
				for other: Variant in layout.rooms_at(MapLayout.WORLD, layout.cell_of(id) + Grid.OFFSETS[side]):
					if not members.has(other) and not views.has(other):
						beside.append([str(other), (side + 2) % 4])
						views[str(other)] = null
		for id: String in members.keys() + beside.map(func(entry: Array) -> String: return entry[0]):
			var view := MapRoomView.new()
			holder.add_child(view)
			view.build_map_room(world, visuals, id, drawn)
			view.transform = RectIndex.room_transform(layout, id, MapLayout.WORLD, anchor)
			if members.has(id):
				MapProps.build(view, world, visuals)
				ZoneDressing.lay(view)
			LocalSpaceRoot.unstretch_by(view, layout.dims_of(id), MapLayout.room_scale(layout, id))
			views[id] = view
		var roof := MapRoof.new()
		roof.map_catalogue = world
		roof.map_overlay = visuals
		holder.add_child(roof)
		var placed: Transform3D = LidPlacement.of_house(world, cluster, MapLayout.WORLD, anchor)
		roof.position = placed.origin
		roof.scale = placed.basis.get_scale()
		roof.build(cluster, {"tint": Color.WHITE, "saturation": 0.5, "roof": Color.GRAY, "gable": Color.GRAY})
		var before: float = roof.base
		roof.fit(views, world)
		if roof.base > before + 0.01:
			lifted += 1
		var skin: Array[PackedVector3Array] = roof_skin(roof)
		var lids: Array[AABB] = []
		for i: int in range(roof.cells.size()):
			var cell: Vector3i = roof.cells[i]
			if bool(cluster["capped"][i]):
				var up: Vector3i = cell + Vector3i(0, 0, 1)
				check(not layout.rooms_at(MapLayout.WORLD, up).is_empty() or not layout.rooms_at(layout.space_of(str(cluster["anchor"])), up).is_empty(),
					"Only a covered cell goes without a lid: %s of building %s" % [cell, cluster["anchor"]])
				continue
			var footprint: Rect2 = MapRoof.cell_footprint(cluster["eaves"][i])
			var centre: Vector3 = MapRoof.offset(cell - anchor)
			lids.append(roof.transform * AABB(centre + Vector3(footprint.position.x, roof.base, footprint.position.y),
				Vector3(footprint.size.x, roof.rise, footprint.size.y)))
		var built: Array[MeshInstance3D] = []
		for id: String in members:
			for piece: Node in (views[id] as Node).find_children("*", "MeshInstance3D", true, false):
				built.append(piece as MeshInstance3D)
		for entry: Array in beside:
			var view: MapRoomView = views[entry[0]]
			for piece: Node in view.wall_shells[int(entry[1])].find_children("*", "MeshInstance3D", true, false):
				built.append(piece as MeshInstance3D)
		holder.catalogue = world
		holder.overlay = visuals
		var ceilings: Array[PackedVector3Array] = []
		var ceiled: Dictionary[String, bool] = {}
		for id: String in members:
			var view: MapRoomView = views[id]
			view.set_ceiling(not roof.keeps_inside)
			if view.ceiling != null and view.ceiling.visible and view.ceiling.mesh != null:
				ceilings.append(view.ceiling.global_transform * view.ceiling.mesh.get_faces())
				ceiled[id] = true
		for piece: MeshInstance3D in built:
			if piece.mesh == null or piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				continue
			if piece.name == TrunkOutside.NODE and piece.get_meta("decorative", false):
				var trunk: String = (piece.get_parent() as MapRoomView).id
				if members.keys().all(func(id: String) -> bool: return TrunkOutside.drawer_of(world, id) == trunk):
					continue
			var box: AABB = piece.global_transform * piece.mesh.get_aabb()
			for lid: AABB in lids:
				var inside_x: bool = box.end.x > lid.position.x + 0.01 and box.position.x < lid.end.x - 0.01
				var inside_z: bool = box.end.z > lid.position.z + 0.01 and box.position.z < lid.end.z - 0.01
				if not inside_x or not inside_z or box.position.y > lid.end.y:
					continue
				var into: float = box.end.y - lid.position.y
				if into > worst:
					worst = into
					worst_where = "%s in building %s" % [holder.get_path_to(piece), cluster["anchor"]]
				if into > 0.0 and not stands_over(piece.global_transform * piece.mesh.get_faces(), lid, skin):
					var faces: PackedVector3Array = piece.global_transform * piece.mesh.get_faces()
					var owner: Node = piece
					while not owner is MapRoomView:
						owner = owner.get_parent()
					var room: String = (owner as MapRoomView).id
					if not ceiled.has(room) if members.has(room) else ceilings.is_empty():
						unceiled[room] = unceiled.get(room, 0) + 1
					check(not ceilings.any(func(ceiling: PackedVector3Array) -> bool: return pierces(faces, ceiling)),
						"%s stands through a ceiling under the lid of building %s" % [holder.get_path_to(piece), cluster["anchor"]])
					continue
				check(into <= 0.0, "%s reaches %.2f into the lid of building %s" % [holder.get_path_to(piece), into, cluster["anchor"]])
		holder.queue_free()
		await process_frame
		sampled += 1
	print("Lids over %d sampled buildings: %d lifted by what was built under them; the nearest thing comes to %.2f of a lid (%s); %d parts under the roof's skin are in rooms without a ceiling mesh (%s)"
		% [sampled, lifted, -worst, worst_where, unceiled.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0), unceiled])
	check(sampled > 0, "The sample exercised a building")

class MapHolder extends Node3D:
	var catalogue: MapCatalogue
	var overlay: MapOverlay

func smial_checks(world: MapCatalogue, visuals: MapOverlay, index: MapBuildings) -> void:
	var hole_key: String = index.key_of("2262")
	var pub_key: String = index.key_of("2482")
	if hole_key.is_empty() or pub_key.is_empty():
		print("Smials: the Shire's houses are not on this map; not checked")
		return
	var hole: Dictionary = index.building(hole_key)
	check(Settlements.is_smial(world, visuals, hole["rooms"]), "Inside a Small Hobbit Hole is a hole in a hill")
	check(not Settlements.is_smial(world, visuals, index.building(pub_key)["rooms"]), "The Green Dragon, a pub, is a built house")
	check(not Settlements.is_smial(world, visuals, ["2247"]), "and so is A Stone Farmhouse")
	for pair: Array in [["707", false, "A Hunting Cabin in the Blue Mountains is no hobbit-hole"],
			["2448", true, "Bag End is one, its region found outside it"]]:
		var key: String = index.key_of(str(pair[0]))
		if not key.is_empty():
			check(Settlements.is_smial(world, visuals, index.building(key)["rooms"]) == bool(pair[1]), str(pair[2]))
	var holder := MapHolder.new()
	holder.catalogue = world
	holder.overlay = visuals
	root.add_child(holder)
	var roof := MapRoof.new()
	roof.map_catalogue = holder.get("catalogue")
	roof.map_overlay = holder.get("overlay")
	holder.add_child(roof)
	roof.build(hole, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
	var names: PackedStringArray = []
	for piece: MeshInstance3D in roof.pieces:
		names.append(piece.name)
	check(roof.covering == "turf", "Its lid is turf: %s" % roof.covering)
	if roof.has_meta("turf_model"):
		turf_model_checks(roof, hole)
	else:
		hill_checks(roof, hole, world)
	farm_checks(index, holder)
	holder.queue_free()
	await process_frame

func turf_model_checks(roof: MapRoof, hole: Dictionary) -> void:
	var names: PackedStringArray = []
	for piece: MeshInstance3D in roof.pieces:
		names.append(piece.name)
	print("Smial model over the rooms: %s, extent %s" % [roof.get_meta("turf_model"), roof.extent])
	check(not names.is_empty() and Array(names).all(func(label: String) -> bool: return label == MapRoof.TURF_MODEL),
		"Its lid is a hobbit-house model, no built hill: %s" % [names])
	var rooms_box := AABB()
	var anchor: Vector3i = roof.cells[maxi((hole["rooms"] as Array).find(str(hole["anchor"])), 0)]
	for cell: Vector3i in roof.covered_cells:
		var at: Vector3 = MapRoof.offset(cell - anchor)
		var box := AABB(at - Vector3(Grid.SIZE * 0.5, 0.0, Grid.SIZE * 0.5), Vector3(Grid.SIZE, Smial.EDGE_HEIGHT, Grid.SIZE))
		rooms_box = box if rooms_box.size == Vector3.ZERO else rooms_box.merge(box)
	var drawn := AABB()
	for piece: MeshInstance3D in roof.pieces:
		var box: AABB = piece.transform * piece.mesh.get_aabb()
		drawn = box if drawn.size == Vector3.ZERO else drawn.merge(box)
	check(drawn.position.x <= rooms_box.position.x + 0.05 and drawn.end.x >= rooms_box.end.x - 0.05
		and drawn.position.z <= rooms_box.position.z + 0.05 and drawn.end.z >= rooms_box.end.z - 0.05
		and drawn.end.y >= Smial.EDGE_HEIGHT, "It covers the rooms and stands over their walls: %s over %s" % [drawn, rooms_box])
	roof.take_off(true)
	check(roof.pieces.all(func(piece: MeshInstance3D) -> bool: return not piece.is_visible_in_tree()),
		"Inside it the model is put away and the rooms are seen")
	roof.take_off(false)
	check(roof.pieces.all(func(piece: MeshInstance3D) -> bool: return piece.visible), "Outside, it stands again")

func hill_checks(roof: MapRoof, hole: Dictionary, world: MapCatalogue) -> void:
	var names: PackedStringArray = []
	for piece: MeshInstance3D in roof.pieces:
		names.append(piece.name)
	for wanted: String in ["Turf", "Front", "Door", "Knob", "Stonework"]:
		check(wanted in names, "with its %s: %s" % [wanted, names])
	var turf: MeshInstance3D = roof.pieces[names.find("Turf")] if "Turf" in names else null
	if turf != null:
		check(turf.mesh.get_aabb().end.y >= Smial.EDGE_HEIGHT, "The hill stands over the walls: %.2f" % turf.mesh.get_aabb().end.y)
	var door: MeshInstance3D = roof.pieces[names.find("Door")] if "Door" in names else null
	var front: Array = roof.turf_front
	if door != null and front.size() > 2:
		var anchor: Vector3i = roof.cells[maxi((hole["rooms"] as Array).find(str(hole["anchor"])), 0)]
		var middle: Vector3 = MapRoof.offset((front[0] as Vector3i) - anchor)
		var out: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][int(front[1])]
		check((door.mesh.get_aabb().get_center() - middle).dot(out) > Grid.SIZE * 0.5,
			"and its door is out on the side it is entered by, towards %s" % world.room_table.name_of(str(front[2])))
		roof.take_off(true)
		var kept: PackedStringArray = []
		for piece: MeshInstance3D in roof.pieces:
			if piece.is_visible_in_tree():
				kept.append(piece.name)
		check(roof.visible and "Door" in kept and "Front" in kept and not "Turf" in kept,
			"Inside it the front stays up and the hill comes off: %s" % [kept])
		check((door.material_override as ShaderMaterial).shader == Palette.BOTH_SHADER,
			"and the door is drawn from inside as well as from the lane")
		var inside_at: Vector3 = roof.global_transform * middle
		var outward: Vector3 = roof.global_transform.basis * out
		check(roof.front_blocks(inside_at + outward * 30.0 + Vector3.UP * 20.0, inside_at)
			and not roof.front_blocks(inside_at - outward * 30.0 + Vector3.UP * 20.0, inside_at),
			"and it is in the way of a camera out in front of it only")
		roof.take_off(false)
		check(roof.pieces.all(func(piece: MeshInstance3D) -> bool: return piece.visible), "Outside, the whole hill is back")
	check(roof.extent.size.x <= Grid.SIZE * 2.0 + Smial.WALL_OUT * 2.0 + 0.01,
		"What decides whether it is in the way is the house, not the banks: %s" % str(roof.extent.size))

func farm_checks(index: MapBuildings, holder: Node3D) -> void:
	var farm_key: String = index.key_of("2811")
	if farm_key.is_empty():
		print("Smials: Small Hobbit Farm is not on this map; its ways out not checked")
	else:
		var farm_roof := MapRoof.new()
		farm_roof.map_catalogue = holder.get("catalogue")
		farm_roof.map_overlay = holder.get("overlay")
		holder.add_child(farm_roof)
		farm_roof.build(index.building(farm_key), {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
		var opened: Array = farm_roof.turf_open.map(func(way: Array) -> String: return str(way[2]))
		var farm_names: PackedStringArray = []
		for piece: MeshInstance3D in farm_roof.pieces:
			farm_names.append(piece.name)
		opened.sort()
		check(farm_roof.covering == "turf" and opened == ["1920", "1921", "2799", "2810"] and farm_roof.turf_front.size() > 2
			and str(farm_roof.turf_front[2]) == "2807" and "Eaves" in farm_names,
			"Small Hobbit Farm's ways to the road and the fields stay open under the turf, its door the front: %s, front %s, %s" % [
				opened, farm_roof.turf_front, farm_names])
		farm_roof.take_off(true)
		check(not farm_roof.pieces[farm_names.find("Eaves")].visible if "Eaves" in farm_names else false,
			"and the stone under the turf's edge comes off with it")
		farm_roof.queue_free()

func check_storey_slots(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	var build := RoomBuild.new(catalogue, overlay)
	var slots: int = 0
	var open: Array[String] = []
	var sunk: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if not catalogue.drawn(id) or not RoomPlinths.walled_storey(catalogue, id):
			continue
		var frame: StringName = layout.frame_of(id)
		var floor_: float = SpaceRead.floor_in_frame(layout, id, frame)
		var head: float = -INF
		var foot: float = INF
		var candidates: Array[String] = layout.taken_by(layout.rect_of(id), frame, layout.storey_of(id) - 1)
		candidates.append_array(layout.taken_by(layout.rect_of(id), frame, layout.storey_of(id), [id]))
		for other: String in candidates:
			if not RoomPlinths.walled_storey(catalogue, other):
				continue
			var below: float = SpaceRead.floor_in_frame(layout, other, frame)
			var top: float = 0.0
			for side: int in Grid.SIDES.size():
				top = maxf(top, build.wall_top_by_bake(other, side))
			if top > 0.0 and below + top < floor_ - 0.03 and below + top > head:
				head = below + top
				foot = below + RoomPlinths.storey_walls(catalogue, other)
		if floor_ - head >= Grid.LEVEL_HEIGHT:
			continue
		slots += 1
		var slab: float = floor_ - RoomPlinths.terrace_gap(catalogue, id)
		if slab > head + 0.01:
			open.append("%s %.2f" % [id, slab - head])
		if slab < minf(head, foot) - 0.01:
			sunk.append("%s %.2f" % [id, slab])
	print("Storey slots: %d, open %d" % [slots, open.size()])
	check(slots > 0, "Storeys of buildings stand over each other: %d" % slots)
	check(open.is_empty(), "No slot stands open between two storeys: %s" % [open])
	check(sunk.is_empty(), "No storey's slab hangs into the room below: %s" % [sunk])
