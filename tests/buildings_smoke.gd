# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

# Which rooms make up a building, and the lid that goes over them.
#
#   ./run.sh --headless --script tests/buildings_smoke.gd
#   ./run.sh --headless --script tests/buildings_smoke.gd -- --map=/path/to/arda.xml

## Rooms the cellar check below does not name one by one (FIX.131, FIX.175). An Abandoned Cellar (6894): the user,
## 2026-10-13, "abandoned cellar is for sure part of the warrens group", so it stays a room of the Troll Warrens' Pandora
## space; stating it a cellar split it out of that space (eeb7649cd took the statement back), and how it looks there
## is not decided, so neither layer states its state and its place reading's `look_sky: roofed` still forms a
## building under rock. The Bear Market (113272) and General (113256), the halls of special:mume:874222, moved by the
## look-only sky (6cc929383) and the found refresh after FIX.131 (95ccf8ac1). The user, 2026-10-14, on those two:
## "I do not want it breaking tests every second time, whatever happens with it"; the same rule taken for 6894, whose
## look is as open (FIX.131, decided by mume-da/reds-expect under that rule). Every other room is still checked.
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
	# A shop off a street, with a back room behind it: one building of two rooms.
	catalogue.index_room(street("1", [0, 0, 0], {"east": "2"}))
	catalogue.index_room(inside("2", [1, 0, 0], {"west": "1", "east": "3"}))
	catalogue.index_room(inside("3", [2, 0, 0], {"west": "2"}))
	# Its neighbour shares a wall and nothing else. Touching is not the same building.
	catalogue.index_room(inside("4", [1, 1, 0], {"north": "5"}))
	catalogue.index_room(street("5", [1, 2, 0], {"south": "4"}))
	# Nine rooms joined to each other is a keep; it has its lid all the same (the user, 2026-10-15: "roof every roofed
	# group whatever its size when seen from outside, the roof coming off when the character is inside it").
	catalogue.index_room(street("15", [-1, 5, 0], {"east": "6"}))
	for step: int in range(9):
		var exits: Dictionary = {}
		if step == 0: exits["west"] = "15"
		else: exits["west"] = str(6 + step - 1)
		if step < 8: exits["east"] = str(6 + step + 1)
		catalogue.index_room(inside(str(6 + step), [step, 5, 0], exits))
	# Interiors with no way out at all: a lid too, which nobody outside them sees (MapBuildings.under_rock()).
	catalogue.index_room(inside("16", [0, 10, 0], {"east": "17"}))
	catalogue.index_room(inside("17", [1, 10, 0], {"west": "16"}))
	# A cave is never a building, however small and however close to a street.
	catalogue.index_room(street("19", [5, 0, 0], {"east": "18"}))
	catalogue.index_room(room("18", "TUNNEL", [6, 0, 0], {"west": "19"}, "NO_SUNDEATH"))
	# Added with the raised lids: a house with somebody else's room right over it, which is
	# what covers it, and a street beside it that climbs a storey, over which it has no eave.
	catalogue.index_room(street("21", [9, 0, 0], {"east": "20"}))
	catalogue.index_room(inside("20", [10, 0, 0], {"west": "21"}))
	catalogue.index_room(room("22", "FIELD", [10, 0, 1], {}, "SUNDEATH"))
	catalogue.index_room(street("24", [14, 0, 0], {"east": "23"}))
	catalogue.index_room(inside("23", [15, 0, 0], {"west": "24"}))
	catalogue.index_room(room("25", "FIELD", [15, 1, 1], {}, "SUNDEATH"))
	# sky: a shop off a room that is sealed in by rock, as the workshops of a dwarven city are:
	# the room it opens onto has no sun flag and plain words, but its only other way out is a
	# tunnel, so it is under rock and no street, and the shop gets no lid.
	catalogue.index_room(room("30", "TUNNEL", [20, 0, 0], {"east": "31"}, "NO_SUNDEATH"))
	catalogue.index_room(room("31", "CITY", [21, 0, 0], {"west": "30", "east": "32"}, ""))
	catalogue.index_room(inside("32", [22, 0, 0], {"west": "31"}))
	# A walled town's streets read roofed (CITY with no sun, the Dark Roads of Angmar's guard keep, 2026-10-15): nine
	# roads in a row are streets, not a building, and have no lid (MapBuildings.streets()).
	for step: int in range(9):
		var exits: Dictionary = {}
		if step > 0: exits["west"] = str(40 + step - 1)
		if step < 8: exits["east"] = str(40 + step + 1)
		# A hall off the streets (the Black Hall, 102811) and a stretch of street under another name between two of
		# them (the Gates to the Citadel, 102823; MAPEDIT.47).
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

	# FIX.652: a ruin's building (a room of it named so, MapBuildings.ruined()) has no lid, however roofed its rooms: the Ruined
	# Gatehouse of the Last Bridge Fortress and its Guard Room. The house beside it keeps its own.
	catalogue.index_room(street("60", [30, 0, 0], {"east": "61", "north": "63"}))
	var ruin: Dictionary = inside("61", [31, 0, 0], {"west": "60", "east": "62"})
	ruin["name"] = "Ruined Gatehouse"
	catalogue.index_room(ruin)
	catalogue.index_room(inside("62", [32, 0, 0], {"west": "61"}))
	catalogue.index_room(inside("63", [30, -1, 0], {"south": "60"}))
	# FIX.934 slice 2 (fact house.front): a house model over two rooms, a door out of each (118095/118096, the Log Collection Area).
	catalogue.index_room(street("72", [40, 1, 0], {"south": "71"}))
	catalogue.index_room(street("73", [40, -2, 0], {"north": "70"}))
	var hall: Dictionary = inside("70", [40, -1, 0], {"north": "71", "south": "73"})
	var porch: Dictionary = inside("71", [40, 0, 0], {"south": "70", "north": "72"})
	(hall["exits"]["south"] as Dictionary)["flags"] = ["EXIT", "DOOR"]
	(porch["exits"]["north"] as Dictionary)["flags"] = ["EXIT", "DOOR"]
	catalogue.index_room(hall)
	catalogue.index_room(porch)
	var overlay := MapOverlay.new()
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
	check(RoomSky.sky_of(catalogue, overlay, "31") == RoomSky.UNDERGROUND, "sky: a room sealed in by rock is under rock")
	check(index.key_of("31").is_empty() and index.key_of("32").is_empty(),
		"sky: and neither it nor the shop off it has a lid")

	var cluster: Dictionary = index.building("2")
	check(cluster["rooms"].size() == 2, "The building knows its rooms")
	house_record_checks(catalogue)

	# FIX.85: what stands in a room under a lid stays under the eaves. A tree the room's list names (Ranger's Quarters,
	# #8040, whose words list one) is drawn smaller in the shop; in the street it stands at its full height.
	var leafy := MapOverlay.new()
	leafy.data["rooms"]["1"] = {"props": ["tree"]}
	leafy.data["rooms"]["2"] = {"props": ["tree"]}
	var leafy_index := MapBuildings.new()
	leafy_index.configure(catalogue, leafy)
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

	# A reader has the last word either way.
	var authored := MapOverlay.new()
	authored.data["rooms"]["4"] = {"building": false}
	authored.data["rooms"]["18"] = {"building": true}
	check(OverlaySchema.patch_error({"building": true}).is_empty(), "building is an overlay field")
	check(not OverlaySchema.patch_error({"building": "yes"}).is_empty(), "A non-flag building is rejected")
	var authored_index := MapBuildings.new()
	authored_index.configure(catalogue, authored)
	check(authored_index.key_of("4").is_empty(), "An authored refusal takes a room out of a building")
	check(authored_index.key_of("18") == "18", "An authored building is one whatever its terrain")

	# Added with the raised lids: which sides of a house have room for an eave, and which of
	# its cells have a lid at all.
	var neighbour: Dictionary = index.building("4")
	check(not bool(neighbour["eaves"][0][3]), "No eave reaches over the house next door: %s" % [neighbour["eaves"]])
	check(bool(neighbour["eaves"][0][1]), "but one reaches over the street")
	check(bool(cluster["eaves"][0][2]), "and over the building's own next room")
	check(not bool(cluster["capped"][0]) and not bool(cluster["capped"][1]), "Nothing stands over the shop")
	check(index.key_of("20") == "20" and index.key_of("23") == "23", "The houses under a room and beside a slope are buildings")
	var covered: Dictionary = index.building("20")
	check(bool(covered["capped"][0]), "A room overhead covers the house under it")
	# MAPEDIT.33: only while the storey over it is drawn (the shops under the Last Homely House's upper floors).
	var covered_level: int = (covered["cells"][0] as Vector3i).z
	check(bool(MapBuildings.on_level(covered, covered_level, covered_level + 1)["capped"][0]),
		"MAPEDIT.33: with the storey over it drawn, the room there is the house's cover")
	check(not bool(MapBuildings.on_level(covered, covered_level, covered_level)["capped"][0])
		and not bool(MapBuildings.on_level(covered, covered_level)["capped"][0]),
		"MAPEDIT.33: with only its own storey drawn, nothing covers the house and it gets its lid")
	check(bool(covered["capped"][0]), "MAPEDIT.33: and the building's own record is left as it was")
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
	# One merged mesh from the pack's pieces, or slopes and gables built by hand without it;
	# with the pack, and a gap between walls and eaves to close, a board under the eaves.
	var kit: bool = NatureKit.mesh("roof_gable") != null
	var boarded: bool = kit and MapRoof.wall_height() > 0.0 and roof.base - MapRoof.wall_height() >= MapRoof.FASCIA_MIN
	check(roof.pieces.size() == ((2 if boarded else 1) if kit else 2), "Lid surfaces: %d" % roof.pieces.size())
	var slopes: MeshInstance3D = roof.pieces[0]
	var lid_box: AABB = slopes.transform * slopes.mesh.get_aabb()
	check(roof.base >= MapRoof.BASE and absf(roof.base - MapRoof.eave_height()) < 0.01, "The lid sits at the eave height: %f" % roof.base)
	check(absf(lid_box.position.y - roof.base) < 0.01, "The lid starts clear of the tops of the walls: %f" % lid_box.position.y)
	check(absf(lid_box.end.y - (roof.base + roof.rise)) < 0.01, "and rises to one ridge")
	# Clear of the tallest piece the kits stand on a boundary: the walls and the arch over a
	# doorway, which came up through the eaves while the lid sat on the walls.
	for family: String in CaveKit.FAMILIES:
		for piece: String in ["wall", "wall_half", "gate"]:
			var mesh: Mesh = CaveKit.mesh(piece, family)
			if mesh != null:
				check(roof.base >= mesh.get_aabb().end.y + MapRoof.CLEARANCE - 0.001,
					"The lid clears the %s %s: %f over %f" % [family, piece, roof.base, mesh.get_aabb().end.y])
	if boarded:
		var board: AABB = roof.fascia.transform * roof.fascia.mesh.get_aabb()
		check(board.position.y < MapRoof.wall_height() and absf(board.end.y - roof.base) < 0.01,
			"The board closes the gap from the walls to the eaves: %s" % board)
		# fit() lifts the lid, and the board grows down to stay on the walls.
		roof.lift(0.3)
		board = roof.fascia.transform * roof.fascia.mesh.get_aabb()
		lid_box = slopes.transform * slopes.mesh.get_aabb()
		check(absf(lid_box.position.y - roof.base) < 0.01 and board.position.y < MapRoof.wall_height()
			and absf(board.end.y - roof.base) < 0.01, "and still does once the lid is lifted: %s" % board)
		roof.lift(-0.3)
	# Two cells along x, anchored on the first: the lid reaches a room's width past its origin.
	check(roof.extent.size.x > Grid.SIZE, "The lid covers both cells")
	# Only what stands between the camera and the figure (the leaves' cone, SightCone.covers_box(); FIX.672).
	var lid_at: AABB = roof.global_transform * roof.extent
	var over: Vector3 = lid_at.get_center()
	check(roof.blocks(Vector3(over.x, 30.0, over.z), Vector3(over.x, 0.5, over.z)), "A lid overhead is in the way")
	check(not roof.blocks(Vector3(lid_at.end.x + 40.0, 30.0, over.z), Vector3(lid_at.end.x + 40.0, 0.5, over.z)), "A lid beside the line is not")
	check(not roof.blocks(Vector3(over.x + 400.0, 30.0, over.z), Vector3(over.x + 400.0, 0.5, over.z)), "A lid elsewhere is not")
	# Along the ground: the figure beyond the lid (the lid between) or short of it (the lid behind the figure).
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
		check(world.load_xml(map_path), world.error)
		if world.error.is_empty():
			var visuals := MapOverlay.new()
			visuals.seeding = RoomSeeding.seeded_items
			check(OverlayIO.load_files(visuals, MapOverlay.DEFAULTS, world), visuals.error)
			var world_index := MapBuildings.new()
			world_index.configure(world, visuals)
			var found: Dictionary[String, bool] = {}
			var housed: int = 0
			var sizes: Dictionary[int, int] = {}
			for id: String in world.rooms:
				var key: String = world_index.key_of(id)
				if key.is_empty(): continue
				housed += 1
				found[key] = true
			for key: String in found:
				var size: int = int(world_index.building(key)["rooms"].size())
				sizes[size] = int(sizes.get(size, 0)) + 1
			print("Buildings: %d, holding %d rooms; sizes %s" % [found.size(), housed, sizes])
			check(found.size() > 300, "The map is full of buildings")
			# Every size has its lid since 2026-10-15 (the Last Homely House, the Black Square's fortress): some group
			# over the old cap of `house_max_rooms` is one.
			var largest: int = 0
			for size: int in sizes:
				largest = maxi(largest, size)
			check(largest > RuleSettings.new().house_max_rooms,"A keep of more than %d rooms has its lid: the largest has %d" % [RuleSettings.new().house_max_rooms, largest])
			# Nothing under rock may be roofed as a house: a lid over Moria hides the place
			# rather than explaining it.
			# But a cellar: a room whose own entry states both, `sky: underground` with `building: true`, as a place
			# reading's line does for a cellar the text names (data/overlays/readings_places.json; the user, 2026-10-08:
			# every cellar under the ground and still a room of its house). Nothing else is both.
			var cellars: int = 0
			for id: String in world.rooms:
				if world_index.key_of(id).is_empty() or UNTESTED_ROOMS.has(id): continue
				var stated: Variant = visuals.data["rooms"].get(id)
				var cellar: bool = stated is Dictionary and str((stated as Dictionary).get("sky", "")) == RoomSky.UNDERGROUND \
					and (stated as Dictionary).get("building", false) == true
				if cellar:
					cellars += 1
					check(RoomSky.sky_of(world, visuals, id) == RoomSky.UNDERGROUND, "The cellar %s stated under the ground is drawn so" % id)
					continue
				check(RoomSky.sky_of(world, visuals, id) != RoomSky.UNDERGROUND,
					"Room %s is under rock and in a building, and no layer states it a cellar" % id)
			check(cellars >= 2, "The stated cellars are rooms of their buildings: %d" % cellars)
			# FIX.652: no lid over a ruin, on the whole map (MapBuildings.ruined()).
			for id: String in world.rooms:
				var key: String = world_index.key_of(id)
				if not key.is_empty():
					var rooms: Array[String] = []
					rooms.assign(world_index.building(key)["rooms"])
					check(not MapBuildings.ruined(world, rooms), "The building %s of room %s is a ruin's and has a lid" % [key, id])
			# sky: and no lid stands over a building in rock (MapBuildings.under_rock(): the roofed rooms joined to it
			# lead out to rock and never under the open sky), so a shop off a pocket sealed in by rock has none. A
			# building with no way of its own under the open sky leads into roofed rooms of another frame that have
			# one, or nowhere (the rooms behind rooms in an instance, lidded since 2026-10-15).
			# The way out is read as the light and MapBuildings read it (look_sky_of, the look-only
			# sky of 2026-10-10, package 3b, commit 8788bee0): a room a layer draws under the open
			# sky is a way out, whatever its structural sky. Reading the structural sky here false-
			# positives on the map's roofed-looking Rivendell ways, whose layers draw them open.
			var sealed_in: Array[String] = []
			for key: String in found:
				var street: bool = false
				for id: String in world_index.building(key)["rooms"]:
					for direction: String in world.rooms[id]["exits"]:
						for other: String in ExitRule.of_room(world.rooms, id, direction):
							if world.rooms.has(other) and RoomSky.look_sky_of(world, visuals, other) == RoomSky.OPEN:
								street = true
				if not street and world_index.under_rock(world_index.building(key)["rooms"]): sealed_in.append(key)
			check(sealed_in.is_empty(), "sky: buildings with a lid that lie in rock: %s" % [sealed_in])
			await smial_checks(world, visuals, world_index)
			await survey_clearance(world, visuals, world_index, found.keys(), map_path)
		lid_fit_checks(map_path)

	print("Buildings smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## Added with the raised lids. Builds the rooms of a sample of the map's buildings and the
## rooms beside them as the window would, puts the lid over them and lets it fit itself, then
## checks that nothing built in the building's rooms, and nothing on the facing side of the
## rooms beside it, reaches into the lid: no wall, no arch, no door frame, no prop.
## FIX.75: every lid the window lays (LidPlacement.lid_transform()) covers its rooms as they are drawn, on the map laid out
## as the game lays it (hand positions, patches, squeezed rooms): its cells' box, placed and stretched, is the box of its
## rooms' rectangles. Before, a lid stood at its anchor room's drawn middle, and a room a quarter cell off its cell took
## the lid with it (the Fish Quay, #1723, in the Grey Havens' patch). The miniatures' lids stand in their own frame
## (LocalSpaceRoot) and are left out here; tests/town_sides_smoke.gd measures them built (tests/roof_fit.gd).
## MAPEDIT.14 (the user, 2026-10-06, Lhun Street: "The roof stayed high, walls got lowered"): the lid over rooms drawn
## smaller than their cells, whose walls are lowered with them, is laid as low as its tallest room.
## The Black Square and the Dark Roads of Angmar's guard keep are open on top (the user, 2026-10-15). Angmar's guard
## keep and citadel (MAPEDIT.47, the user, 2026-10-16: "It is a citadel, so need roofs. This rock in the
## middle is not clear, why is it here?"): the keep's tower is a building, not a mound of rock; its halls off the streets,
## the keep and the citadel's floor have lids; the plaza of the stakes, the Fountain Court, the streets and the gates
## stay open on top.
## FIX.934 slice 2 (fact house.front): one house record whichever room is asked first; every lid of it carries the record, and the lid
## turns the model to the record's front (a door out of the first room in id order), never to its own pick: the bake reads the same record.
func house_record_checks(catalogue: MapCatalogue) -> void:
	var cabin: String = "res://assets/props/meshy-houses/Small_Cabin.glb"
	if not ResourceLoader.exists(cabin):
		print("SKIP house record checks: no assets")
		return
	var modelled := MapOverlay.new()
	modelled.data["rooms"]["71"] = {"house_model": cabin}
	var records: Array[Dictionary] = []
	for first: String in ["71", "70"]:
		var asked := MapBuildings.new()
		asked.configure(catalogue, modelled)
		var key: String = asked.key_of(first)
		records.append(DoorLook.house_record(catalogue, modelled, asked.building(key).get("house", {})))
		check(key == "70" and str(asked.building(key)["rooms"]) == str(["70", "71"]), "A building's rooms in id order whichever room is asked first")
		var lid: Dictionary = MapBuildings.on_level(asked.building(key), 0, 0, catalogue.layout)
		check(lid.get("house", {}) == asked.building(key).get("house", {}) and not lid.get("house", {}).is_empty(), "Every lid of a building carries its house plan")
	var front: Array = records[0].get("front", [])
	check(records[0] == records[1] and str(records[0].get("model", "")) == cabin, "One house record whichever room is asked first")
	check(front.size() > 4 and str(front[4]) == "70" and int(front[1]) == 3 and str(front[2]) == "73" and bool(front[3]),
		"The house's front is the first door out in id order (70 south), not the lid's pick: %s" % [front])
	var empty := MapBuildings.new()
	empty.configure(catalogue, MapOverlay.new())
	check(DoorLook.house_record(catalogue, MapOverlay.new(), empty.building(empty.key_of("70")).get("house", {})).is_empty(), "No house record where no model stands")

func angmar_checks(world: MapCatalogue, visuals: MapOverlay, index: MapBuildings) -> void:
	for id: String in ["102812", "102813"]:
		check(RoomSky.look_sky_of(world, visuals, id) == RoomSky.ROOFED and index.key_of(id) == "102812",
			"Inside a Towering Keep (%s) is roofed, a room of the keep's lid, not rock" % id)
	for id: String in ["102815", "102844", "102846", "102814"]:
		check(index.key_of(id) == "102812", "The keep's storey %s is under the keep's lid" % id)
	for id: String in ["102811", "102810", "102798"]:
		check(index.key_of(id) == id, "The hall %s off the Dark Roads has a lid of its own" % id)
	for id: String in ["102824", "102835", "102838", "102843", "102850"]:
		check(index.key_of(id) == "102824", "The citadel's room %s is under the citadel's lid" % id)
	for id: String in ["102807", "103000"]:
		check(RoomSky.look_sky_of(world, visuals, id) == RoomSky.OPEN and index.key_of(id).is_empty(),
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
	# Laid out: the guard keep's streets, its tower and the citadel are groups of their own frames (unlaid, the map
	# is one frame and they are one group).
	if laid.catalogue.rooms.has("102796"):
		angmar_checks(laid.catalogue, laid.overlay, index)
	var seen: Dictionary = {}
	var lids: int = 0
	var off: Array[String] = []
	var fitted: int = 0
	var lowered: int = 0
	var high: Array[String] = []
	var apart: int = 0
	var stretched: Array[String] = []
	for id: String in laid.catalogue.rooms:
		var key: String = index.key_of(id)
		if key.is_empty() or seen.has(key) or layout.realised(key):
			continue
		seen[key] = true
		var building: Dictionary = index.building(key)
		var levels: Dictionary = {}
		for cell: Vector3i in building["cells"]:
			levels[cell.z] = true
		for level: int in levels:
			var whole: Dictionary = MapBuildings.on_level(building, level)
			var cluster: Dictionary = MapBuildings.on_level(building, level, level, layout)
			if (cluster["rooms"] as Array).size() < (whole["rooms"] as Array).size():
				apart += 1
			var anchor: String = str(cluster["anchor"])
			var frame: StringName = layout.frame_of(anchor)
			var placed: Transform3D = LidPlacement.lid_transform(layout, cluster, frame, Vector3i.ZERO)
			var anchor_cell: Vector3i = cluster["cells"][maxi((cluster["rooms"] as Array).find(anchor), 0)]
			var base: Vector3 = RectIndex.cell_origin(layout, anchor, anchor_cell, frame)
			var cells := Rect2()
			var drawn := Rect2()
			var rects: Array[Rect2] = []
			for i: int in range((cluster["cells"] as Array).size()):
				var cell: Vector3i = cluster["cells"][i]
				var square := Rect2(Vector2(cell.x - 0.5, cell.y - 0.5), Vector2.ONE)
				cells = square if i == 0 else cells.merge(square)
				var rect: Rect2 = layout.rect_of(str(cluster["rooms"][i]))
				drawn = rect if i == 0 else drawn.merge(rect)
				rects.append(rect)
			# A building whose rooms make no one footprint (a gap between them) has its lid over the largest group, not over the gap.
			if MapBuildings.footprint_groups(rects).size() != 1:
				stretched.append("%s %s" % [key, laid.catalogue.rooms[key].get("name", "")])
				continue
			# Both boxes in units of the frame, east and south (z grows southward, cells' y northward).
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
			# MAPEDIT.14: a lid stands as high as its tallest room is drawn (MapLayout.scale_of()).
			var tall: float = 0.0
			for member: Variant in cluster["rooms"]:
				tall = maxf(tall, layout.scale_of(str(member)))
			if tall < 0.999:
				lowered += 1
				if absf(placed.basis.get_scale().y - tall) > 0.01:
					high.append("%s %s: rooms drawn at %.2f, lid at %.2f" % [key, laid.catalogue.rooms[key].get("name", ""),
						tall, placed.basis.get_scale().y])
			var worst: float = 0.0
			for k: int in 2:
				worst = maxf(worst, maxf(absf(corners[k].x - want[k].x), absf(corners[k].z - want[k].z)))
			if worst > 0.05:
				off.append("%s %s (%s) %.2f" % [key, laid.catalogue.rooms[key].get("name", ""), str(frame), worst])
	# The slab under an open room standing on a building (RoomPlinths.terrace_gap(), the user 2026-10-04): the Post
	# Office's platform on the city wall (1750 over 1751, Forlond) has one, and so do the other open rooms on buildings.
	var terraces: int = 0
	for id: String in laid.catalogue.rooms:
		if laid.catalogue.drawn(id) and RoomPlinths.terrace_gap(laid.catalogue, laid.overlay, id) > 0.0:
			terraces += 1
	var under: Array[String] = []
	var post: float = RoomPlinths.terrace_gap(laid.catalogue, laid.overlay, "1750", under)
	print("Terraces: %d open rooms stand on a slab over a building; the Post Office's platform's is %.2f over %s" % [terraces, post, under])
	check(post > 0.0 and under == ["1751"], "The platform over the Post Office stands on a slab over it: %.2f, %s" % [post, under])
	check(terraces >= 20, "Open rooms over buildings have slabs: %d" % terraces)
	var slab: MeshInstance3D = RoomPlinths.terrace_slab(0.45, Color.WHITE)
	var box: AABB = slab.transform * slab.mesh.get_aabb()
	check(absf(box.position.y + 0.45) < 0.01 and absf(box.end.y - RoomPlinths.TERRACE_TOP) < 0.01,
		"The slab runs from the walls' top to just under the floor: %s" % box)
	# A way down through the floor goes through the slab too (FIX.879, RoomPlinths.open_over()): nothing of it over the opening, all of it
	# round it.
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
	check(lids > 500, "FIX.75: the map's lids are measured: %d" % lids)
	check(off.is_empty(), "FIX.75: every lid covers its rooms as drawn; off by more than 0.05 units: %s" % [off.slice(0, 10)])
	check(stretched.is_empty(), "A lid is over one footprint, not across a gap between its rooms (%d buildings cut to their largest group); over a gap: %s" % [apart, stretched.slice(0, 10)])
	print("MAPEDIT.14: %d lids over rooms drawn lower than full size, %d of them left at full height" % [lowered, high.size()])
	check(lowered >= 10, "MAPEDIT.14: the map has lids over rooms drawn lower than full size: %d" % lowered)
	check(high.is_empty(), "MAPEDIT.14: a lid over rooms drawn lower stands as low as they are (%d of %d do not): %s"
		% [high.size(), lowered, high.slice(0, 10)])

func survey_clearance(world: MapCatalogue, visuals: MapOverlay, world_index: MapBuildings, keys: Array, map_path: String) -> void:
	# The survey runs on the map unlaid (one frame, the map's own cells), but a room a layer puts in a local space (an
	# instance, a miniature: the 140 house instances of FEAT.271, 2026-11-23) is drawn in its own frame, apart from the
	# rooms round its map cell: neither its lid nor its neighbours' sides meet there (12035 Inside the Shed, an instance,
	# met 11365's door into it, which the laid map never draws: FIX.674). Such a building, and such a neighbour, are left
	# out here; lid_fit_checks() checks their lids laid out.
	# The rooms the game draws in a frame of their own: the map laid as the game lays it (every layer of its stack, the hand
	# layers that hold the house instances), not committed: only its frames are read.
	var options := LayoutPipeline.Options.new()
	options.seeding = RoomSeeding.seeded_items
	options.check_edits = false
	LayoutPipeline.warm()
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), options)
	check(laid.error.is_empty(), "The map is laid out for the survey: " + laid.error)
	var spaced: Dictionary[String, bool] = {}
	if laid.error.is_empty():
		for id: String in laid.catalogue.rooms:
			if laid.catalogue.layout.frame_of(id) != MapLayout.WORLD:
				spaced[id] = true
	var all_keys: int = keys.size()
	keys = keys.filter(func(key: Variant) -> bool:
		return not (world_index.building(str(key))["rooms"] as Array).any(func(id: Variant) -> bool: return spaced.has(str(id))))
	keys.sort()
	var step: int = maxi(1, keys.size() / 150)
	var picked: Array = []
	for n: int in range(0, keys.size(), step):
		picked.append(keys[n])
	# And every building with a room up a tree beside it, whose leaves stand taller than a lid (the Small Hut, 17271,
	# beside In a Large Tree, 17826, was out of the sample until a building fewer moved it in, 0.12 into its lid).
	var by_tree: int = 0
	for key: Variant in keys:
		if picked.has(key):
			continue
		var treed: bool = false
		for id: String in world_index.building(str(key))["rooms"]:
			for side: int in range(4):
				for other: String in world.cells.get(world.coordinate(id) + Grid.OFFSETS[side], []):
					if RoomFacts.stands_aloft(world, visuals, other):
						treed = true
		if treed:
			picked.append(key)
			by_tree += 1
	print("Lids: %d buildings with a room up a tree beside them sampled as well" % by_tree)
	print("Lids: %d of %d buildings left out, drawn in a frame of their own (laid: lid_fit_checks); %d rooms drawn so" % [all_keys - keys.size(), all_keys, spaced.size()])
	var sampled: int = 0
	var lifted: int = 0
	var worst: float = -INF
	var worst_where: String = ""
	for picked_key: Variant in picked:
		var cluster: Dictionary = world_index.building(str(picked_key))
		var anchor: Vector3i = world.coordinate(str(cluster["anchor"]))
		var holder := Node3D.new()
		root.add_child(holder)
		var views: Dictionary = {}
		var members: Dictionary = {}
		for id: String in cluster["rooms"]:
			members[id] = true
		var beside: Array = []
		for id: String in cluster["rooms"]:
			for side: int in range(4):
				for other: String in world.cells.get(world.coordinate(id) + Grid.OFFSETS[side], []):
					if not members.has(other) and not views.has(other) and not spaced.has(other):
						beside.append([other, (side + 2) % 4])
						views[other] = null
		for id: String in members.keys() + beside.map(func(entry: Array) -> String: return entry[0]):
			var view := MapRoomView.new()
			holder.add_child(view)
			view.position = MapRoof.offset(world.coordinate(id) - anchor)
			view.build_map_room(world, visuals, id, world_index)
			if members.has(id):
				MapProps.build(view, world, visuals)
			views[id] = view
		var roof := MapRoof.new()
		holder.add_child(roof)
		roof.build(cluster, {"tint": Color.WHITE, "saturation": 0.5, "roof": Color.GRAY, "gable": Color.GRAY})
		var before: float = roof.base
		roof.fit(views, world)
		if roof.base > before + 0.01:
			lifted += 1
		# The ground each cell's lid covers, and from what height.
		var lids: Array[AABB] = []
		for i: int in range(roof.cells.size()):
			var cell: Vector3i = roof.cells[i]
			if bool(cluster["capped"][i]):
				check(not (world.cells.get(cell + Vector3i(0, 0, 1), []) as Array).is_empty(), "Only a covered cell goes without a lid")
				continue
			var footprint: Rect2 = MapRoof.cell_footprint(cluster["eaves"][i])
			var centre: Vector3 = MapRoof.offset(cell - anchor)
			lids.append(AABB(centre + Vector3(footprint.position.x, roof.base, footprint.position.y),
				Vector3(footprint.size.x, roof.rise, footprint.size.y)))
		var built: Array[MeshInstance3D] = []
		for id: String in members:
			for found: Node in (views[id] as Node).find_children("*", "MeshInstance3D", true, false):
				built.append(found as MeshInstance3D)
		for entry: Array in beside:
			var view: MapRoomView = views[entry[0]]
			for found: Node in view.wall_shells[int(entry[1])].find_children("*", "MeshInstance3D", true, false):
				built.append(found as MeshInstance3D)
		for piece: MeshInstance3D in built:
			if piece.mesh == null:
				continue
			var box: AABB = piece.global_transform * piece.mesh.get_aabb()
			for lid: AABB in lids:
				# Only a piece that stands inside the lid's ground, not one that meets its edge.
				var inside_x: bool = box.end.x > lid.position.x + 0.01 and box.position.x < lid.end.x - 0.01
				var inside_z: bool = box.end.z > lid.position.z + 0.01 and box.position.z < lid.end.z - 0.01
				if not inside_x or not inside_z or box.position.y > lid.end.y:
					continue
				var into: float = box.end.y - lid.position.y
				if into > worst:
					worst = into
					worst_where = "%s in building %s" % [holder.get_path_to(piece), cluster["anchor"]]
				check(into <= 0.0, "%s reaches %.2f into the lid of building %s" % [holder.get_path_to(piece), into, cluster["anchor"]])
		holder.queue_free()
		sampled += 1
		await process_frame
	print("Lids over %d sampled buildings: %d lifted by what was built under them; the nearest thing comes to %.2f of a lid (%s)"
		% [sampled, lifted, -worst, worst_where])
	check(sampled > 20, "Enough buildings were sampled")

## What MapRoof reads the map from, as the window and a space's root give it.
class MapHolder extends Node3D:
	var catalogue: MapCatalogue
	var overlay: MapOverlay

## A hobbit's house is the hill it is dug into (Smial): Inside a Small Hobbit Hole, in the Shire, takes
## the turf instead of a roof, its front with the round door on the side it is entered by; The Green
## Dragon, a pub, keeps its roof.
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
	# Hobbits belong to the Shire: a cabin in the Blue Mountains whose words mention holes keeps its roof,
	# and Bag End, whose rooms name no region, is found in the Shire by the lane outside it.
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
	# Since 2026-10-10 (the user: "Models everywhere") a hobbit-house model stands over the rooms where one suits them,
	# put away whole while the character is inside, as the Prancing Pony's is; the built hill where none does.
	if roof.has_meta("turf_model"):
		turf_model_checks(roof, hole)
	else:
		hill_checks(roof, hole, world)
	farm_checks(world, index, holder)
	holder.queue_free()
	await process_frame

## The hobbit-house model over Inside a Small Hobbit Hole's rooms (MapRoof.build_turf_model()): over the rooms and their
## walls, taller than the walls, all of it off while the character is inside and back outside.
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

## The built hill over Inside a Small Hobbit Hole's rooms, where no model suits them.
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
			"and its door is out on the side it is entered by, towards %s" % world.rooms[str(front[2])]["name"])
		# Inside, the hill comes off and the front stays: it is the way out, drawn from both faces, and it
		# fades only for a camera out in front of it looking in.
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

## A hole's other ways out (smial_checks()).
func farm_checks(world: MapCatalogue, index: MapBuildings, holder: Node3D) -> void:
	# A hole's other ways out stay open under the turf: Small Hobbit Farm's farmyards, INDOORS in the map
	# and so rooms of the house, keep their ways to the East Road and the fields, the Kitchen's door the
	# front with the round door. No bank runs down over them; a course of fieldstone closes the turf's edge.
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

