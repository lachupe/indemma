# tier: map own
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const HIDDEN_BED: float = 0.55
const HEIGHT_TOLD: float = 0.25

var failed: bool = false

var as_laid_rounds: LayoutPipeline.LayoutResult = null

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, description: String, sundeath: String, position: Array) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": [description], "sundeath": [sundeath]},
		"exits": {}}

func crowned_rooms() -> Dictionary[String, PackedStringArray]:
	var found: Dictionary[String, PackedStringArray] = {}
	var crowns := TypedRead.dict(JsonFile.fixed(HouseKitCrown.FORNOST_PATH), "crowns")
	for anchor: String in crowns:
		var crown := TypedRead.dict(crowns, anchor)
		var family := TypedRead.text(crown, "family")
		var held: PackedStringArray = found.get(family, PackedStringArray())
		for member: String in TypedRead.arr(crown, "rooms"):
			if held.size() < 2:
				held.append(member)
		found[family] = held
	return found

func run() -> void:
	check(RoomCeiling.kind_of(SkyRule.UNDERGROUND, "natural", "", "") == RoomCeiling.ROCK, "A cave has rock over it")
	check(RoomCeiling.kind_of(SkyRule.UNDERGROUND, "worked", "worked", "") == RoomCeiling.HEWN, "A hall cut into the rock has a hewn vault")
	check(is_equal_approx(RoomCeiling.skirt_start(2.08, 4.15, 0.0, true, -1.0), 2.05), "A worked room's wall lower than its ceiling is met by the skirt over its whole height")
	check(is_equal_approx(RoomCeiling.skirt_start(0.9, 4.15, 0.0, false, -1.0), 2.85), "A low rail on an open side keeps the capped skirt and is not closed to the ceiling")
	check(is_equal_approx(RoomCeiling.skirt_start(2.08, 4.15, 0.0, false, -1.0), 2.85), "A natural room's skirt is capped")
	check(is_equal_approx(RoomCeiling.skirt_start(2.08, 4.15, 0.0, true, 3.0), 2.95), "A lower room beyond sets the skirt")
	check(is_equal_approx(RoomCeiling.skirt_start(0.0, 4.15, 0.0, true, -1.0), -1.0), "A side with no wall has no skirt")
	var posted := MapRoomView.new()
	posted.bake_sides = [{"top": 4.4, "own_top": 4.15}, {"top": 4.4}, {"top": 4.4, "own_top": 4.15, "storey_top": 9.2}] as Array[Dictionary]
	check_eq(RoomBuild.wall_top(posted, 0), 4.4, "A wall's top for a roof counts the posts at its ends")
	check_eq(RoomBuild.own_top(posted, 0), 4.15, "The ceiling meets the wall's own top, not its posts: a post is no wall over its length")
	check_eq(RoomBuild.own_top(posted, 1), 4.4, "A side without an own top keeps the top it has")
	check_eq(RoomBuild.own_top(posted, 2), 9.2, "A storey's top is the storey's")
	check_eq(RoomSides.side_top(posted, 0, false), 4.15, "A skirt under a ceiling starts at the wall's own top")
	check_eq(RoomSides.side_top(posted, 0, true), 4.4, "A roof is seated on the tallest of the wall and its posts")
	posted.free()
	var rim := Rect2(-2.0, -2.0, 4.0, 4.0)
	var feet: Array[Array] = []
	for side: int in 4:
		var fixed: float = [rim.position.x, rim.position.y, rim.end.x, rim.end.y][side]
		feet.append([Vector3(fixed, 4.0, rim.position.y), Vector3(fixed, 4.0, rim.end.y)] if side % 2 == 0 else [Vector3(rim.position.x, 4.0, fixed), Vector3(rim.end.x, 4.0, fixed)])
	var trimmed := SurfaceTool.new()
	trimmed.begin(Mesh.PRIMITIVE_TRIANGLES)
	RoomCeiling.add_hole_trim(trimmed, rim, feet, Color.WHITE)
	var trim_box: AABB = trimmed.commit().get_aabb()
	check(is_equal_approx(trim_box.position.y, 4.0 - 0.06 - RoomCeiling.TRIM_DROP) and trim_box.size.x > 4.0 + RoomCeiling.TRIM_OUT * 2.0,
		"An opening in a ceiling has a finished edge hanging round it, where no wall is: %s" % trim_box)
	var kit_view := MapRoomView.new()
	kit_view.wall_kit = "dwarven"
	var hewn_plan: Dictionary = {"kind": RoomCeiling.HEWN, "family": "worked"}
	var under_kit: ShaderMaterial = RoomCeiling.material_for(kit_view, hewn_plan) as ShaderMaterial
	check(under_kit != null and not bool(under_kit.get_shader_parameter("use_texture")),
		"A dwarven hall's vault is its walls' stone, not the dungeon kit's texture")
	kit_view.wall_kit = ""
	var plain_hall: ShaderMaterial = RoomCeiling.material_for(kit_view, hewn_plan) as ShaderMaterial
	check(plain_hall != null and plain_hall != under_kit,
		"A hall without a kit keeps its family's own stone overhead")
	kit_view.free()
	check(RoomCeiling.cut_of(RoomCeiling.ROCK, true) == RoomCeiling.CUT and RoomCeiling.cut_of(RoomCeiling.ROCK, false) == RoomCeiling.ROCK
		and RoomCeiling.cut_of(RoomCeiling.HEWN, true) == RoomCeiling.CUT and RoomCeiling.cut_of(RoomCeiling.HEWN, false) == RoomCeiling.HEWN and RoomCeiling.cut_of(RoomCeiling.TIMBER, true) == RoomCeiling.TIMBER,
		"A room of rock cut by hand has the cut roof whichever pieces its walls are, a hall its vault, a hut its boards")
	var cut_plan: Dictionary = {"kind": RoomCeiling.CUT, "edge": 4.0, "rise": float(RoomCeiling.RISE[RoomCeiling.CUT]), "variant": 3,
		"sides": [RoomCeiling.WALL, RoomCeiling.WALL, RoomCeiling.WALL, RoomCeiling.WALL]}
	var rock_plan: Dictionary = cut_plan.duplicate()
	rock_plan["kind"] = RoomCeiling.ROCK
	rock_plan["rise"] = float(RoomCeiling.RISE[RoomCeiling.ROCK])
	var lowest: float = INF
	var highest: float = -INF
	var roughest: float = 0.0
	for step: int in range(-15, 16):
		var here: float = RoomCeiling.rock_height(cut_plan, step * 0.5, 0.0)
		lowest = minf(lowest, here)
		highest = maxf(highest, here)
		roughest = maxf(roughest, absf(here - RoomCeiling.rock_height(cut_plan, step * 0.5 + 0.25, 0.0)))
	check(highest < 4.0 + float(RoomCeiling.RISE[RoomCeiling.CUT]) + 0.15 and roughest < 0.45,
		"The cut roof is a low even arch: %.2f to %.2f, steps of %.2f at most" % [lowest, highest, roughest])
	check(is_equal_approx(RoomCeiling.rock_height(rock_plan, 8.0, 3.0), RoomCeiling.rock_height(cut_plan, 8.0, 3.0)),
		"and stands where a cave's rock does at the room's edge: %.2f, %.2f" % [RoomCeiling.rock_height(cut_plan, 8.0, 3.0), RoomCeiling.rock_height(rock_plan, 8.0, 3.0)])
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "") == RoomCeiling.TIMBER, "A house nothing speaks for has timber over it")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "", RoomCeiling.TIMBER, true) == RoomCeiling.TIMBER, "A roof said to be beams is timber")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "", RoomCeiling.VAULT, true) == RoomCeiling.VAULT, "A roof said to be vaulted is stone")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "worked") == RoomCeiling.VAULT, "A region of stone builds its roofs in stone")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "worked", RoomCeiling.TIMBER, true) == RoomCeiling.TIMBER, "but a roof said to be timber stays timber in it")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "worked", RoomCeiling.TIMBER, false) == RoomCeiling.VAULT,
		"while a building merely of wood there does not (its roof is not said)")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "natural", "natural", RoomCeiling.TIMBER, true) == RoomCeiling.ROCK, "A natural cave under a roof has rock over it (FIX.482)")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "worked", RoomCeiling.VAULT, false, true) == RoomCeiling.TIMBER, "A framed house can have stone walls and boards overhead")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "worked", RoomCeiling.VAULT, true, true) == RoomCeiling.VAULT, "An explicit vault survives the frame")
	check(RoomCeiling.kind_of(SkyRule.OPEN, "worked", "") == "", "The open sky has no ceiling")
	check(RoomCeiling.roof_of({"roof": "stone", "how": {"roof": "desc"}}) == [RoomCeiling.VAULT, true]
		and RoomCeiling.roof_of({"roof": "timber", "how": {"roof": "building"}}) == [RoomCeiling.TIMBER, false]
		and RoomCeiling.roof_of(null) == ["", false], "roof_of() reads `materials.roof` and whether it is said of the roof")

	var stone_reading := {"masonry": "worked", "materials": {"roof": "stone", "how": {"roof": "implied"}}}
	var houses := MapCatalogue.new()
	var looks := MapOverlay.new()
	for each: Array in [["11", "A stone cottage"], ["12", "The great hall"], ["13", "An old temple"], ["14", "A small shallow pantry"],
			["15", "A dank basement"], ["16", "Guard Commander's Room"], ["17", "The Round Tower"], ["18", "A Sewer Passage"],
			["19", "A Musty Cellar"], ["20", "An Old Cellar"], ["21", "A Narrow Passage"], ["22", "A Stone Vault"], ["23", "A Rough Vault"], ["24", "A Ruined Vault"], ["25", "A Cut Vault"], ["26", "Dark Underground Lake"], ["27", "A Blocked Passage"], ["28", "A Cave Cellar"], ["29", "A Murky Tunnel"]]:
		var made := room(str(each[0]), "INDOORS", "Stone walls and a worn stone floor.", "NO_SUNDEATH", [int(str(each[0])) * 3, 0, 0])
		if each[0] == "19":
			made["fields"]["description"] = ["Built underneath one of the buildings from the farm, this basement has stone walls. A hatch with a ladder leads to the house above."]
		if each[0] == "26":
			made["fields"]["description"] = ["Huge stalactites hang from the ceiling over the black water."]
		if each[0] == "27":
			made["fields"]["description"] = ["A cave-in has blocked the way east."]
		if each[0] == "28":
			made["fields"]["description"] = ["Stalactites hang from the ceiling of this cellar."]
		if each[0] == "29":
			made["fields"]["description"] = ["Old walls form this tunnel. A ceiling of wooden beams and planks holds up the roof."]
		if each[0] == "21":
			made["fields"]["description"] = ["The dilapidated rounded ceiling is missing a few stones. The walls are of stone."]
		made["name"] = each[1]
		houses.index_room(made)
		var walls: Dictionary = {"23": "rough_stone"}
		if int(each[0]) >= 26:
			looks.set_room_entry(str(each[0]), {"masonry": "natural"})
			continue
		looks.set_room_entry(str(each[0]), {"masonry": "worked", "materials": {"roof": "stone", "walls": walls[each[0]], "how": {"roof": "implied", "walls": "stated"}}} if walls.has(each[0]) else stone_reading)
	var crowned := crowned_rooms()
	check(crowned.has("castle") and crowned.has("timber_house"), "The crowns hold a stone building and a framed one")
	var row := 60
	for family: String in crowned:
		for id: String in crowned[family]:
			var made := room(id, "INDOORS", "A plain room.", "NO_SUNDEATH", [row, 0, 0])
			made["name"] = "A plain room"
			houses.index_room(made)
			row += 3
		looks.set_room_entry(crowned[family][1], stone_reading)
	bake_made_up(houses, looks)
	for family: String in crowned:
		var over := RoomCeiling.VAULT if family == "castle" else RoomCeiling.TIMBER
		check_eq(RoomCeiling.ceiling_kind(houses, looks, crowned[family][0]), over, "A room without materials has its %s crown's ceiling" % family)
		check_eq(RoomCeiling.ceiling_kind(houses, looks, crowned[family][1]), over, "and one with stone walls the same")
	for id: String in ["11", "14", "17"]:
		check(RoomCeiling.ceiling_kind(houses, looks, id) == RoomCeiling.TIMBER, "Stone walls alone put no vault over a house's or a tower's room (%s)" % id)
	for id: String in ["12", "13", "16"]:
		check(RoomCeiling.ceiling_kind(houses, looks, id) == RoomCeiling.VAULT, "A stone hall, a temple and a guard's room keep their stone (%s)" % id)
	for id: String in ["15", "18"]:
		check(RoomCeiling.ceiling_kind(houses, looks, id) == RoomCeiling.VAULT and RoomCeiling.ceiling_look(houses, looks, id) == "plain_masonry",
			"A basement and a sewer of Men have plain masonry, not blocks and ribs (%s)" % id)
	for each: Array in [["elven", "roofed", "pale_boards", RoomCeiling.TIMBER], ["silvan", "roofed", "pale_boards", RoomCeiling.TIMBER], ["hobbit", "roofed", "panelled", RoomCeiling.TIMBER],
			["hobbit", "underground", "panelled", RoomCeiling.TIMBER], ["orc", "underground", "rough_rock", RoomCeiling.ROCK], ["orc", "roofed", "logs", RoomCeiling.TIMBER],
			["troll", "underground", "rough_rock", RoomCeiling.ROCK], ["dwarven", "roofed", "", ""], ["mannish", "roofed", "", ""], ["", "roofed", "", ""]]:
		var look: String = RoomCeiling.people_look(each[0], each[1])
		check_eq(look, each[2], "The people %s (%s) have the look '%s' over them" % [each[0], each[1], each[2]])
		check_eq(RoomCeiling.look_kind(look), each[3], "and it is built as %s" % each[3])
	for each: Array in [["underground", "An Old Cellar", "plain_masonry"], ["underground", "The Great Hall", ""], ["roofed", "Sewer Passage", "plain_masonry"],
			["roofed", "Temple of Aule", ""], ["roofed", "Guard Room", ""], ["roofed", "A Tailor's Shop", ""], ["underground", "Dark Tunnel", "plain_masonry"]]:
		check_eq(RoomCeiling.men_look(each[0], each[1]), each[2], "A room of Men called '%s' (%s) has the look '%s'" % [each[1], each[0], each[2]])
	check_eq(RoomCeiling.cave_look("underground", "CAVERN"), "rough_rock", "A cave whose people would build boards has rock over it")
	check_eq(RoomCeiling.cave_look("underground", "CITY"), "", "and a built room underground does not")
	check_eq(RoomCeiling.cave_look("roofed", "CAVERN"), "", "nor a roofed one")
	check_eq(RoomCeiling.look_kind("plain_masonry"), RoomCeiling.VAULT, "Plain masonry is a flat course of joined stones")
	check_eq(RoomCeiling.house_look(houses, "19", "underground"), "joists", "A cellar of Men with a house said above it has the house's boards")
	check_eq(RoomCeiling.house_look(houses, "20", "underground"), "", "a cellar that says nothing of a house above it does not")
	check_eq(RoomCeiling.house_look(houses, "19", "roofed"), "", "nor does a roofed room")
	check_eq(RoomCeiling.look_kind("joists"), RoomCeiling.TIMBER, "and the boards are built as boards")
	check_eq(RoomCeiling.said_over(RoomWords.joined(houses, "21")), RoomCeiling.VAULT, "A rounded ceiling missing a few stones is a stone ceiling by its own words")
	check_eq(RoomCeiling.said_over("the elven hall has a high arched ceiling covered with carvings"), "", "but an arched ceiling with no stone named stays unsaid")
	check_eq(RoomCeiling.said_over("a domed ceiling hung with stalactites over a wet cave"), "", "and a cave's domed ceiling is not a built one")
	for field: String in ["stone", "rubble"]:
		check(HouseScans.material_layer(field) >= 0 and not HouseScans.scan_values(field).is_empty(), "The small-stone picture '%s' is a material the house scans hold" % field)
	for each: Array in [["22", "", "", "stone"], ["23", "rough_stone", "", "rubble"]]:
		var seen := MapRoomView.new()
		seen.id = each[0]
		seen.wall_kit = each[2]
		check_eq(RoomCeiling.stone_picture(seen, houses, looks, RoomCeiling.VAULT, "", false), each[3], "A vault over walls '%s' (kit '%s') has the small-stone picture '%s'" % [each[1], each[2], each[3]])
		seen.free()
	check(["mannish_ruined", "dwarven_cut", ""].map(preload("res://src/runtime/rooms/ceiling_rubble.gd").rubble_kit) == [true, false, false], "A ruined kit has the rubble picture over it, a dwarven or no kit does not")
	check(RoomCeiling.dwarven_made("", "dwarven_cut") and not RoomCeiling.dwarven_made("elven", "dwarven_cut"), "and a dwarven-made room has no stone picture: its blocks stay")
	var seen_room := MapRoomView.new()
	seen_room.id = "22"
	check_eq(RoomCeiling.stone_picture(seen_room, houses, looks, RoomCeiling.TIMBER, "", false), "", "Boards have no stone picture")
	check_eq(RoomCeiling.stone_picture(seen_room, houses, looks, RoomCeiling.VAULT, "", true), "", "nor a dome")
	check_eq(RoomCeiling.stone_picture(seen_room, houses, looks, RoomCeiling.VAULT, "plain_masonry", false), "stone", "and plain masonry has it")
	var slate_map := MapCatalogue.new()
	var slate_overlay := MapOverlay.new()
	for id: String in ["1", "2", "3", "4"]:
		slate_map.index_room(room(id, "INDOORS", "A plain chamber.", "NO_SUNDEATH", [int(id) * 3, 0, 0]))
	slate_overlay.set_room_entry("1", {"materials": {"culture": "silvan", "roof": "stone", "roof_stone": "dark_slate", "how": {"roof": "named", "culture": "stated"}}})
	slate_overlay.set_room_entry("2", {"materials": {"culture": "silvan", "roof": "stone", "roof_stone": "slate", "how": {"roof": "named", "culture": "stated"}}})
	slate_overlay.set_room_entry("3", {"materials": {"culture": "elven", "roof": "stone", "how": {"roof": "named", "culture": "stated"}}})
	slate_overlay.set_room_entry("4", {"materials": {"culture": "silvan", "roof": "stone", "how": {"roof": "desc", "culture": "stated"}}})
	slate_map.set_meta(PlacePeople.HELD, {"rooms": {"1": ["silvan", "room reading"], "2": ["silvan", "room reading"], "3": ["elven", "room reading"], "4": ["silvan", "room reading"]}})
	bake_made_up(slate_map, slate_overlay)
	var slate_view := MapRoomView.new()
	for each: Array in [["1", "dark_slate"], ["2", "slate_slab"], ["3", "pale_ashlar"], ["4", "white_plaster"]]:
		slate_view.id = str(each[0])
		check_eq(RoomCeiling.stone_picture(slate_view, slate_map, slate_overlay, RoomCeiling.VAULT, "", false), str(each[1]),
			"A named stone roof picks '%s' for room %s" % [each[1], each[0]])
	slate_view.free()
	for mat_name: String in ["slate_slab", "dark_slate"]:
		check(HouseScans.material_layer(mat_name) >= 0 and not HouseScans.scan_values(mat_name).is_empty(),
			"The slate ceiling picture '%s' is a material the house scans hold" % mat_name)
		check_eq(RoomCeiling.picture_coat(mat_name), 0.0, "The slate ceiling picture '%s' is uncoated so pale walls never wash it out" % mat_name)
	var dark_tint: Color = HouseScans.scan_values("dark_slate")["tint"]
	var slate_tint: Color = HouseScans.scan_values("slate_slab")["tint"]
	var stone_tint: Color = HouseScans.scan_values("stone")["tint"]
	check(dark_tint.get_luminance() < slate_tint.get_luminance() and slate_tint.get_luminance() < stone_tint.get_luminance(),
		"Dark slate is darker than slate and slate darker than pale stone")
	check(OverlaySchema.valid_materials({"roof": "stone", "roof_stone": "slate", "how": {"roof": "named"}})
		and OverlaySchema.valid_materials({"roof": "stone", "roof_stone": "dark_slate", "how": {"roof": "named"}})
		and not OverlaySchema.valid_materials({"roof": "stone", "roof_stone": "obsidian", "how": {"roof": "named"}}),
		"OverlaySchema accepts the closed roof_stone values only")
	seen_room.free()
	check(RoomCeiling.dwarven_made("dwarven", "") and RoomCeiling.dwarven_made("", "dwarven_cut"), "A room of the dwarven people, or with a dwarven kit and no people stated, is dwarven-made")
	check(not RoomCeiling.dwarven_made("mannish", "dwarven_cut") and not RoomCeiling.dwarven_made("elven", ""), "and a room of another people stated is not, whatever its kit")
	check(RoomCeiling.cave_words(houses, looks, "26", "underground"), "A lake with stalactites in its words is a cave")
	check(not RoomCeiling.cave_words(houses, looks, "26", "roofed"), "but not a roofed room")
	check(not RoomCeiling.cave_words(houses, looks, "27", "underground"), "and a cave-in is not a cave")
	check(not RoomCeiling.cave_words(houses, looks, "28", "underground"), "nor is a cellar")
	check(not RoomCeiling.cave_words(houses, looks, "22", "underground"), "nor a room with no word of caves")
	check_eq(RoomCeiling.placed_look(houses, looks, "26", "underground"), "rough_rock", "A cave of Men or of nobody has rough rock over it")
	check(RoomCeiling.said_timber(houses, looks, "29"), "A ceiling said to be of wooden beams and planks is a wooden ceiling")
	check_eq(RoomCeiling.placed_look(houses, looks, "29", "underground"), "joists", "and it wins underground as well")
	var flat_plan: Dictionary = {"hole": Rect2(), "kind": RoomCeiling.VAULT, "variant": 3, "edge": 2.8, "rise": 0.0, "family": "worked", "look": "plain_masonry", "picture": "stone",
		"large": false, "turn": 0, "skirts": [], "sides": [RoomCeiling.WALL, RoomCeiling.WALL, RoomCeiling.WALL, RoomCeiling.WALL], "through": [], "hall": Rect2(), "tops": []}
	var flat_arrays: Array = RoomCeiling.mesh_for(flat_plan).surface_get_arrays(0)
	var flat_points: PackedVector3Array = flat_arrays[Mesh.ARRAY_VERTEX]
	var flat_normals: PackedVector3Array = flat_arrays[Mesh.ARRAY_NORMAL]
	var worst: float = 0.0
	var levels: Dictionary = {}
	for k: int in range(flat_points.size()):
		if flat_normals[k].y < -0.9:
			worst = maxf(worst, absf(flat_points[k].y - 2.8))
			levels[snappedf(flat_points[k].y, 0.01)] = true
	check(worst <= 0.001, "No face of a plain masonry ceiling leaves its surface: %f" % worst)
	check(levels.size() == 1 and flat_points.size() / 3 <= 100, "and it is one unjointed surface drawn with a stone picture: %d levels, %d triangles" % [levels.size(), flat_points.size() / 3])
	for look: String in ["pale_boards", "panelled"]:
		check(HouseScans.material_layer(RoomCeiling.look_material(look)) >= 0, "The boards of '%s' are a material the house scans hold" % look)
	for said: Array in [["the walls, floor and ceiling here are made of huge slabs of smooth grey stone", RoomCeiling.VAULT],
			["wood panels line the floor, walls, and ceiling of this large hall", RoomCeiling.TIMBER],
			["a stone column widening toward the ceiling is standing in the middle", ""], ["wooden stairs lead to the opening in the ceiling", ""]]:
		check(RoomCeiling.said_over(said[0]) == said[1], "A room's own words about its ceiling are read, and only those (%s)" % said[0])
	for place: Array in [["space:the-dungeons-of-tharbad", true], ["space:the-old-castle", true], ["space:the-castleford-inn", false]]:
		check(RoomCeiling.bears(place[0], ["castle", "dungeons"]) == place[1], "A place is read by the whole words of its name (%s)" % place[0])
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "FIELD", "A meadow under the sky.", "SUNDEATH", [0, 0, 0]))
	catalogue.index_room(room("2", "TUNNEL", "A narrow way through the earth.", "NO_SUNDEATH", [1, 0, 0]))
	catalogue.index_room(room("3", "CAVERN", "A vast cavern opens in the dark.", "NO_SUNDEATH", [2, 0, 0]))
	catalogue.index_room(room("4", "INDOORS", "Smoke-blackened beams run along the low ceiling of the kitchen.", "NO_SUNDEATH", [3, 0, 0]))
	catalogue.index_room(room("5", "INDOORS", "A vaulted ceiling arches over the chapel.", "NO_SUNDEATH", [4, 0, 0]))
	var hewn_hall := room("6", "CITY", "This hall was hewn from the living rock.", "NO_SUNDEATH", [5, 0, 0])
	hewn_hall["name"] = "The Hewn Hall"
	catalogue.index_room(hewn_hall)
	catalogue.index_room(room("7", "TUNNEL", "A low passage.", "NO_SUNDEATH", [6, 0, 0]))
	catalogue.index_room(room("8", "FIELD", "Grass over the passage.", "SUNDEATH", [6, 0, 1]))
	var overlay := MapOverlay.new()
	overlay.set_room_entry("4", {"materials": {"roof": "timber", "how": {"roof": "desc"}}})
	overlay.set_room_entry("5", {"materials": {"roof": "stone", "how": {"roof": "desc"}}})
	LayoutSpaces.apply_spaces(catalogue.layout, {}, null, {"4": {"scale": 0.5}})
	check(is_equal_approx(catalogue.layout.scale_of("4"), 0.5), "Room 4 is drawn at half scale: %f" % catalogue.layout.scale_of("4"))
	bake_made_up(catalogue, overlay)

	var window := MapWindow.new()
	root.add_child(window)
	window.configure(catalogue, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	check(window.views.size() >= 7, "The window built the rooms: %d" % window.views.size())
	for view: MapRoomView in window.views.values():
		check(view.ceiling == null, "No ceiling is built for the map's camera: room %s" % view.id)

	window.roofing.set_ceilings(true)
	var views: Dictionary = window.views
	check(views["1"].ceiling == null, "A room under the open sky has none")
	var expected: Dictionary = {"2": RoomCeiling.ROCK, "3": RoomCeiling.ROCK, "4": RoomCeiling.TIMBER,
		"5": RoomCeiling.VAULT, "6": RoomCeiling.HEWN, "7": RoomCeiling.ROCK}
	for id: String in expected:
		var view: MapRoomView = views[id]
		check(view.ceiling != null and view.ceiling.visible, "Room %s has a ceiling in first person" % id)
		if view.ceiling == null:
			continue
		check(str(view.ceiling.get_meta("ceiling_kind", "")) == expected[id],
			"Room %s has %s over it, not %s" % [id, expected[id], view.ceiling.get_meta("ceiling_kind", "")])

	var tunnel: MeshInstance3D = views["2"].ceiling
	var plan: Dictionary = tunnel.get_meta("ceiling_plan")
	var box: AABB = tunnel.mesh.get_aabb()
	check(box.size.y > 1.2, "A cave's ceiling is uneven, not flat: %f" % box.size.y)
	var heights: Dictionary = {}
	for point: Vector3 in tunnel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		heights[snappedf(point.y, 0.05)] = true
	check(heights.size() > 30, "and its faces stand at many heights: %d" % heights.size())
	var hanging: float = INF
	for point: Vector3 in tunnel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(point.x) < 6.0 and absf(point.z) < 6.0:
			hanging = minf(hanging, point.y)
	check(hanging < float(plan["edge"]) - 0.4, "Rock hangs from it: %f under an edge of %f" % [hanging, plan["edge"]])
	check(box.position.y >= RoomCeiling.LOWEST_TIP - 0.01, "but well over anyone's head: %f" % box.position.y)
	if WallKits.available("natural"):
		check(tunnel.material_override == views["2"].kit_material(CaveKit.mesh("wall", "natural")),
			"A cave's ceiling is drawn in the material of its walls")
	var cavern: MeshInstance3D = views["3"].ceiling
	check(cavern.mesh.get_aabb().end.y > box.end.y + 1.0, "A cavern stands higher than a tunnel: %f against %f"
		% [cavern.mesh.get_aabb().end.y, box.end.y])
	var under: MeshInstance3D = views["7"].ceiling
	check(under.mesh.get_aabb().end.y <= Grid.LEVEL_HEIGHT, "A cave under a room stays under its floor: %f"
		% under.mesh.get_aabb().end.y)
	var timber: MeshInstance3D = views["4"].ceiling
	var timber_box: AABB = timber.mesh.get_aabb()
	check(timber_box.size.y > 0.4 and timber_box.size.y < 0.7, "Boards on beams, not a flat plane: %f" % timber_box.size.y)
	var vault: MeshInstance3D = views["5"].ceiling
	check(vault.mesh.get_aabb().size.y > 0.9, "A vault rises: %f" % vault.mesh.get_aabb().size.y)
	var hewn: MeshInstance3D = views["6"].ceiling
	check(hewn.mesh.get_aabb().size.y > 1.2, "A hewn hall's vault rises higher: %f" % hewn.mesh.get_aabb().size.y)
	var kit: Dictionary[Mesh, bool] = {}
	for family: String in WallKits.packs():
		for piece: String in ["wall", "wall_half"]:
			if CaveKit.mesh(piece, family) != null:
				kit[CaveKit.mesh(piece, family)] = true
	for id: String in expected:
		var view: MapRoomView = views[id]
		var walls: float = 0.0
		for group: Node3D in view.wall_groups:
			walls = maxf(walls, RoomCeiling.tallest_under(group, view, kit))
		var edge: float = float((view.ceiling.get_meta("ceiling_plan") as Dictionary)["edge"])
		edge *= view.ceiling.scale.y
		check(is_equal_approx(edge, RoomCeiling.edge_of(view, catalogue)), "Room %s's ceiling edge is at its scale: %f against %f"
			% [id, edge, RoomCeiling.edge_of(view, catalogue)])
		if walls > 0.0:
			check(edge < walls, "Room %s's ceiling edge sits under its walls' tops: %f against %f" % [id, edge, walls])
	var small: MapRoomView = views["4"]
	var drawn: AABB = small.transform * small.ceiling.transform * small.ceiling.mesh.get_aabb()
	var cell: Rect2 = catalogue.layout.rect_of("4")
	var bounds := Rect2(small.position.x - cell.size.x * Grid.SIZE * 0.5, small.position.z - cell.size.y * Grid.SIZE * 0.5,
		cell.size.x * Grid.SIZE, cell.size.y * Grid.SIZE).grow(0.05)
	check(bounds.encloses(Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z)),
		"The half-scale room's ceiling lies within its rectangle: %s in %s" % [drawn, bounds])
	check(drawn.end.y - small.position.y < RoomCeiling.standard_edge() * 0.5 + 0.5,
		"and hangs at half the height, not at full height: its top %f" % (drawn.end.y - small.position.y))
	var again: MeshInstance3D = RoomCeiling.build(views["2"], catalogue, overlay)
	check(again.mesh == tunnel.mesh, "A ceiling is built once and shared")
	again.free()

	window.roofing.set_ceilings(false)
	for id: String in expected:
		check(not views[id].ceiling.visible, "Room %s's ceiling is hidden again outside first person" % id)
	window.queue_free()
	await process_frame

	var open_map := MapCatalogue.new()
	open_map.index_room(joined("20", "TUNNEL", "A crossing of tunnels.", [20, 0, 0], {"north": "21", "east": "22", "south": "23", "west": "24"}))
	open_map.index_room(joined("21", "TUNNEL", "A tunnel.", [20, 1, 0], {"south": "20"}))
	open_map.index_room(joined("22", "TUNNEL", "A tunnel.", [21, 0, 0], {"west": "20", "east": "30", "north": "25"}))
	open_map.index_room(joined("23", "TUNNEL", "A tunnel.", [20, -1, 0], {"north": "20"}))
	open_map.index_room(joined("24", "TUNNEL", "A tunnel.", [19, 0, 0], {"east": "20"}))
	open_map.index_room(joined("25", "TUNNEL", "A tunnel.", [21, 1, 0], {"south": "22"}))
	open_map.index_room(joined("30", "CITY", "This hall was hewn from the living rock.", [22, 0, 0], {"west": "22", "east": "31"}))
	open_map.index_room(joined("31", "CITY", "This hall was hewn from the living rock.", [23, 0, 0], {"west": "30", "east": "32", "north": "33"}))
	open_map.index_room(joined("32", "CITY", "This hall was hewn from the living rock.", [24, 0, 0], {"west": "31", "up": "34"}))
	open_map.index_room(joined("33", "FIELD", "Grass under the sky.", [23, 1, 0], {"south": "31"}, "SUNDEATH"))
	open_map.index_room(joined("34", "CITY", "This hall was hewn from the living rock.", [30, 5, 1], {"down": "32"}))
	var open_window := MapWindow.new()
	root.add_child(open_window)
	var open_overlay := MapOverlay.new()
	bake_made_up(open_map, open_overlay)
	open_window.configure(open_map, open_overlay, "20")
	open_window.build_all_pending()
	open_window.update_boundaries()
	open_window.roofing.set_ceilings(true)
	var built: Dictionary = open_window.views
	var middle: Dictionary = built["20"].ceiling.get_meta("ceiling_plan")
	check(middle["room_sides"] == [RoomCeiling.OPEN, RoomCeiling.OPEN, RoomCeiling.OPEN, RoomCeiling.OPEN],
		"A crossing is open on every side: %s" % [middle["room_sides"]])
	for id: String in ["20", "21", "22", "30", "31", "32"]:
		check(is_equal_approx(float((built[id].ceiling.get_meta("ceiling_plan") as Dictionary)["edge"]), RoomCeiling.standard_edge()),
			"Room %s's ceiling edge is the one every room shares, walls or none" % id)
	var hall: Dictionary = built["31"].ceiling.get_meta("ceiling_plan")
	check(hall["room_sides"][1] == RoomCeiling.MOUTH, "A hall open to the sky has nothing to run on into there: %s" % [hall["room_sides"]])
	check(int(hall["axis"]) == 0, "The passage of halls is vaulted along its length")
	var survey: Dictionary = survey_ceilings(open_window)
	print("Open rooms: %s" % survey)
	check(int(survey["joins"]) >= 10, "Open neighbours were compared: %d" % survey["joins"])
	check(int(survey["gaps"]) == 0, "Open neighbours share the edge between them, with no step open: %s" % [survey["gap_at"]])
	check(int(survey["mouths"]) >= 1 and int(survey["hanging"]) == 0,
		"A ceiling over an opening onto nothing roofed is faced there, not hanging: %s" % [survey["hanging_at"]])
	check(int(survey["void"]) == 0, "Looking straight up anywhere in a room with a ceiling shows the ceiling: %s" % [survey["void_at"]])
	check(int(survey["floating"]) == 0, "Every wall piece stands on the floor: %s" % [survey["floating_at"]])
	var shaft_room: MapRoomView = built["32"]
	var shaft_plan: Dictionary = shaft_room.ceiling.get_meta("ceiling_plan")
	var opening: Rect2 = shaft_plan["room_hole"]
	check(opening.has_area(), "A way up opens the ceiling over its stairs")
	if opening.has_area():
		var over: float = height_over(shaft_room, opening.get_center())
		check(over > float(shaft_plan["edge"]) + RoomCeiling.SHAFT_RISE * 0.9,
			"and the opening is a shaft rising to a cap: %f over the stairs" % over)
		var half: float = Grid.SIZE / 2.0
		check(opening.end.x >= half - 0.01 or opening.end.y >= half - 0.01 or opening.position.x <= -half + 0.01
			or opening.position.y <= -half + 0.01, "A way up at the side of a room opens at that side: %s" % opening)
	open_window.queue_free()
	await process_frame

	await buildings_and_neighbours()

	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		var opened: BakedMapLoad.Loaded = open_baked_map(map_path)
		if not opened.error.is_empty():
			end_test(1)
			return
		var world: MapCatalogue = opened.catalogue
		var visuals: MapOverlay = opened.overlay
		var counts: Dictionary = {}
		var silent: Dictionary = {}
		var strays: Array = []
		var blocks: Array = []
		var rough_elven: Array = []
		var elven_pictures: int = 0
		lay_roof_record(world, visuals)
		var plaster_ids: Array[String] = []
		var dressed_ids: Array[String] = []
		for id: String in world.room_table.ids():
			var sky: String = SkyRule.on(world, visuals).sky(id)
			if sky == SkyRule.OPEN:
				continue
			var terrain: String = world.field(id, "terrain", "")
			var kind: String = RoomCeiling.ceiling_kind(world, visuals, id)
			counts[kind] = int(counts.get(kind, 0)) + 1
			var patch: Dictionary = visuals.resolve(world, id)
			var roof: Array = RoomCeiling.roof_of(patch.get("materials"))
			if not bool(roof[1]) and HouseKitCrown.stone_crown(id):
				roof[0] = RoomCeiling.VAULT
			if sky == SkyRule.ROOFED and not bool(roof[1]):
				silent[kind] = int(silent.get(kind, 0)) + 1
				if SkyRule.on(world, visuals).look_sky(id) == SkyRule.ROOFED and not StoreyRead.open_above(world.layout, id) and not BuildingIndex.roofless(world, id):
					var masonry: String = str(patch.get("masonry", ""))
					var wanted: Array = [RoomCeiling.TIMBER]
					if masonry == "natural":
						wanted = [RoomCeiling.ROCK, RoomCeiling.CUT]
					elif masonry == "worked" or str(roof[0]) == RoomCeiling.VAULT:
						var place := str(world.layout.space_of(id))
						wanted = [RoomCeiling.VAULT] if place.contains("dungeons") or place.contains("catacombs") else [RoomCeiling.TIMBER, RoomCeiling.VAULT]
						var folk: String = BakedRooms.word(world, id, "people")
						if not RoomCeiling.people_look(folk, sky).is_empty():
							wanted.append(RoomCeiling.look_kind(RoomCeiling.people_look(folk, sky)))
					if not kind in wanted:
						strays.append("%s %s masonry '%s' roof '%s'" % [id, kind, masonry, roof[0]])
			if kind in [RoomCeiling.VAULT, RoomCeiling.HEWN] and not RoomCeiling.people_look(BakedRooms.word(world, id, "people"), sky).is_empty() \
					and not RoomCeiling.firm(world, visuals, id) and RoomCeiling.hall_of(world, visuals, id).is_empty():
				blocks.append(id)
			if kind in [RoomCeiling.VAULT, RoomCeiling.HEWN] and BakedRooms.word(world, id, "people") in ["elven", "silvan"]:
				var elven_view := MapRoomView.new()
				elven_view.id = id
				var layer: String = RoomCeiling.stone_picture(elven_view, world, visuals, kind, "", false)
				elven_view.free()
				if not layer.is_empty():
					elven_pictures += 1
					var resolved_mats: Variant = visuals.resolve(world, id).get("materials")
					var cut: bool = stone_named(visuals.resolve(world, id))
					var expected_stone: String = TypedRead.text(TypedRead.dict(TypedRead.dict(JsonFile.fixed(RoomCeiling.CEILINGS), "stone_picture"), "stones"), RoomCeiling.roof_stone(resolved_mats))
					var wanted_layer: String = expected_stone if not expected_stone.is_empty() else ("pale_ashlar" if cut else "white_plaster")
					(dressed_ids if cut else plaster_ids).append(id)
					if layer != wanted_layer:
						rough_elven.append(id)
			if CaveRule.applies_to(terrain) and sky == SkyRule.UNDERGROUND:
				var drawn_under: String = SkyRule.on(world, visuals).look_sky(id)
				check((kind != RoomCeiling.TIMBER and kind != RoomCeiling.VAULT) or drawn_under != SkyRule.UNDERGROUND or RoomCeiling.said_timber(world, visuals, id)
						or str(visuals.resolve(world, id).get("masonry", "")) == "worked",
					"Cave %s has a built ceiling" % id)
		print("Ceilings over the map: %s; roofs the words say nothing of: %s" % [counts, silent])
		for kind: String in [RoomCeiling.ROCK, RoomCeiling.HEWN, RoomCeiling.VAULT, RoomCeiling.TIMBER]:
			check(int(counts.get(kind, 0)) > 20, "Some rooms have %s over them" % kind)
		print("Elven and silvan stone rooms: %d with a pale layer, %d whose words name stone overhead, %d with the wrong layer" % [elven_pictures, dressed_ids.size(), rough_elven.size()])
		check(elven_pictures > 20 and rough_elven.is_empty(), "An elven or silvan stone room has the smooth pale plaster, or pale dressed stone where its words name stone overhead, never the rough stone or rubble: %d rooms, %d wrong %s" % [elven_pictures, rough_elven.size(), rough_elven.slice(0, 8)])
		var named_drawn: Dictionary = {}
		for id: String in dressed_ids + ["8071", "13343", "13355", "13387", "17870", "102075", "110118", "111188", "113476", "119778", "119779", "119800", "119841"] as Array[String]:
			var drawn_view := MapRoomView.new()
			drawn_view.begin_build(world, visuals, id)
			named_drawn[id] = str(RoomCeiling.plan_for(drawn_view, world, visuals).get("picture", ""))
			drawn_view.free()
		print("Stone named overhead, what is drawn: %s" % named_drawn)
		for id: String in ["8071", "13343", "13355", "17870", "110118", "111188", "113476", "119841"]:
			check_eq(named_drawn[id], "pale_ashlar", "Room %s names stone overhead and draws it dressed" % id)
		for id: String in ["102075", "119778", "119779"]:
			check_eq(named_drawn[id], "dark_slate", "Room %s names black slate overhead and draws dark slate" % id)
		check_eq(named_drawn["119800"], "slate_slab", "Room 119800 names slate overhead and draws slate")
		check_eq(named_drawn["13387"], "white_plaster", "Room 13387 names granite walls only and keeps the plaster")
		var sampled: Array[String] = []
		for named: String in ["108331", "1832"]:
			if plaster_ids.has(named):
				sampled.append(named)
		for id: String in plaster_ids:
			if sampled.size() < 8 and not sampled.has(id):
				sampled.append(id)
		for id: String in ["13355", "110118"]:
			sampled.append(id)
		var off: Array = []
		for id: String in sampled:
			var plaster_view := MapRoomView.new()
			plaster_view.begin_build(world, visuals, id)
			var plaster_plan: Dictionary = RoomCeiling.plan_for(plaster_view, world, visuals)
			var wall: Color = plaster_view.wall_rock(str(plaster_plan.get("family", "")))
			var plaster_made: ShaderMaterial = RoomCeiling.material_for(plaster_view, plaster_plan) as ShaderMaterial
			var coat: float = float(plaster_made.get_shader_parameter("coat"))
			var tint: Color = plaster_made.get_shader_parameter("tint")
			var layers: Array = TypedRead.arr(HouseScans.spec_doc(), "layers")
			var mean: Color = Color.html(str((layers[int(plaster_made.get_shader_parameter("layer"))] as Dictionary).get("mean", "ffffff")))
			var ceiling := Color(tint.r * (coat + (1.0 - coat) * mean.r), tint.g * (coat + (1.0 - coat) * mean.g), tint.b * (coat + (1.0 - coat) * mean.b))
			var old_tint: Color = (HouseScans.scan_values("white_plaster")["tint"] as Color) * plaster_view.kit_tint.lerp(Color.WHITE, 0.6)
			print("Plaster ceiling %s: coat %.2f, tint %s, albedo %s, wall %s, before %s" % [id, coat, tint, ceiling, wall, old_tint * (0.96 * 0.81 + 0.04 * 0.84)])
			if absf(ceiling.r - wall.r) > 0.1 * wall.r or absf(ceiling.g - wall.g) > 0.1 * wall.g or absf(ceiling.b - wall.b) > 0.1 * wall.b:
				off.append(id)
			plaster_view.free()
		check(sampled.size() >= 4 and off.is_empty(), "An elven plaster ceiling is within a tenth of the colour of the wall under it: %d checked, off: %s" % [sampled.size(), off])
		var readings: Dictionary = TypedRead.dict(JsonFile.fixed("res://data/overlays/readings_materials.json"), "rooms")
		var held_worked: Array = []
		for named: String in ["115884", "115885", "95601", "113524"]:
			var key: String = {"115884": "mume:11890816", "115885": "mume:15135785", "95601": "mume:5408792", "113524": "mume:7222429"}[named]
			var family: String = TypedRead.text(TypedRead.dict(TypedRead.dict(readings, key), "materials"), "family")
			if family != "natural":
				held_worked.append(named)
		check(held_worked.is_empty(), "Rooms of columnar basalt and rock their words say nature made read as natural rock, not worked stone: %s still worked" % [held_worked])
		check(blocks.is_empty(), "No elven, silvan, hobbit, orc or troll room has the block vault unless its words, reading or hall say so: %d do, %s" % [blocks.size(), blocks.slice(0, 8)])
		check(strays.is_empty(), "Timber frames have boards under an unspecified roof and masonry vaults retain stone: %d do not, %s" % [strays.size(), strays.slice(0, 8)])
		for pair: Array in [["982", 3, "17692"], ["1361", -1, "1387"]]:
			var from: String = pair[0]
			if not world.room_table.has(from) or not world.room_table.has(str(pair[2])):
				continue
			var towards: int = int(pair[1])
			if towards < 0:
				for side: int in range(4):
					if str(pair[2]) in world.layout.beside(from, side):
						towards = side
			if towards < 0:
				continue
			var between: Dictionary = MapPresentation.boundary(world, visuals, from, towards)
			check(str(between["kind"]) == "stone" and bool(between["opening"]),
				"%s and %s have a wall with an opening between them: %s" % [world.room_table.name_of(from), world.room_table.name_of(str(pair[2])), between])
		var sides: Dictionary = {}
		var walls: Dictionary = {}
		for id: String in world.room_table.ids():
			if RoomCeiling.ceiling_kind(world, visuals, id).is_empty():
				continue
			var outline: Dictionary = RoomCeiling.outline_of(world, visuals, id)
			var walled: int = 0
			for side: String in outline["sides"]:
				sides[side] = int(sides.get(side, 0)) + 1
				walled += int(side == RoomCeiling.WALL)
			walls[walled] = int(walls.get(walled, 0)) + 1
		print("Sides of ceilings over the map: %s; rooms by walls: %s" % [sides, walls])
		check(MapOverlay.DEFAULTS.find(OverlaySchema.READINGS_CEILINGS_LAYER) >= 0
			and MapOverlay.DEFAULTS.find(OverlaySchema.READINGS_CEILINGS_LAYER) < MapOverlay.DEFAULTS.find(MapOverlay.READINGS),
			"The readings' ceilings are loaded, under readings.json")
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(OverlaySchema.READINGS_CEILINGS_LAYER))
		var raw_rooms: Dictionary = raw.get("rooms", {}) if raw is Dictionary else {}
		var invalid: Array[String] = []
		for key: String in raw_rooms:
			var error: String = OverlaySchema.patch_error(raw_rooms[key])
			if not error.is_empty() and invalid.size() < 5:
				invalid.append("%s: %s" % [key, error])
		check(not raw_rooms.is_empty() and invalid.is_empty(), "Every room of the readings' ceilings is valid (%d rooms): %s" % [raw_rooms.size(), invalid])
		var read := MapOverlay.new()
		check(OverlayMerge.load_files(read, [OverlaySchema.READINGS_CEILINGS_LAYER], world), read.error)
		var by_hand := MapOverlay.new()
		check(OverlayMerge.load_files(by_hand, [MapOverlay.READINGS], world), by_hand.error)
		var given: int = 0
		var hand_wins: int = 0
		var capped: Array[String] = []
		var roofless: Array[String] = []
		for id: String in read.data["rooms"]:
			var proposed: Variant = (read.data["rooms"][id] as Dictionary).get("ceiling_rise")
			if not world.room_table.has(id) or proposed == null:
				continue
			var resolved: Variant = visuals.resolve(world, id).get("ceiling_rise")
			var hand: Variant = resolved if (resolved is float or resolved is int) and not is_equal_approx(float(resolved), float(proposed)) else null
			var wanted: float = float(hand) if hand != null else float(proposed)
			wanted = maxf(wanted, float(RoomCeiling.hall_of(world, visuals, id).get("rise", 0.0)))
			if RoomCeiling.ceiling_kind(world, visuals, id).is_empty():
				roofless.append("%s %s" % [id, world.room_table.name_of(id)])
				continue
			var vaulted: Dictionary = RoomCeiling.outline_of(world, visuals, id)
			var limit: float = float(vaulted["cap"]) - (float(vaulted["edge"]) - float(vaulted["lift"])) if vaulted["cap"] != INF else INF
			var whole: float = float(vaulted["lift"]) + float(vaulted["rise"])
			var most: float = minf(wanted, maxf(limit, 0.0))
			if str(vaulted["kind"]) == RoomCeiling.TIMBER:
				most = minf(most, RoomCeiling.LIFT_MOST_ROOFED)
			check(absf(whole - most) < 0.06 and is_equal_approx(float(vaulted["edge"]), snappedf(RoomCeiling.standard_edge() + float(vaulted["lift"]), 0.01)),
				"Room %s's ceiling rises %s as said (%s, cap %s): lift %s and rise %s" % [id, wanted, "by hand" if hand != null else "the reading", limit, vaulted["lift"], vaulted["rise"]])
			given += 1
			hand_wins += int(hand != null and not is_equal_approx(float(hand), float(proposed)))
			if wanted > limit + 0.01:
				capped.append("%s %s (%s -> %s)" % [id, world.room_table.name_of(id), wanted, whole])
		print("The readings' ceilings: %d rooms rise as said, a hand's value over the reading's in %d; under no ceiling (open sky) %d: %s; capped by a room overhead %d: %s"
			% [given, hand_wins, roofless.size(), roofless, capped.size(), capped])
		check(given > 0, "The readings' ceilings reach the rooms: %d" % given)
		var unseen: int = 0
		var unseen_wrong: Array[String] = []
		for id: String in read.data["rooms"]:
			if not world.room_table.has(id) or (read.data["rooms"][id] as Dictionary).get("ceiling_unseen") != true \
					or visuals.resolve(world, id).get("ceiling_rise") != null \
					or RoomCeiling.ceiling_kind(world, visuals, id).is_empty():
				continue
			var dark: Dictionary = RoomCeiling.outline_of(world, visuals, id)
			unseen += 1
			if not bool(dark["unseen"]) or float(dark["rise"]) != 0.0 or (dark["cap"] == INF and float(dark["lift"]) < 2.0):
				unseen_wrong.append("%s %s" % [id, dark])
		print("The readings' ceilings out of sight: %d rooms" % unseen)
		for id: String in ["34314", "34315", "37452", "37453", "37520", "37521", "37770", "37771", "37216", "37959"]:
			if world.room_table.has(id) and not RoomCeiling.ceiling_kind(world, visuals, id).is_empty():
				check(bool(RoomCeiling.outline_of(world, visuals, id)["unseen"]), "Durin's Chimney (%s) has the dark over it" % id)
		check(unseen > 0 and unseen_wrong.is_empty(), "A ceiling out of sight has no form and its walls go up (%d rooms): %s" % [unseen, unseen_wrong.slice(0, 3)])
		if world.room_table.has("119186"):
			var stone: Dictionary = RoomCeiling.outline_of(world, visuals, "119186")
			check(hand_wins > 0 and is_equal_approx(float(stone["rise"]) + float(stone["lift"]), 12.0),
				"The Stone Hall keeps the hand's 12 m over the reading's 14: %s" % stone)
		if world.room_table.has("37831"):
			var dining: Dictionary = RoomCeiling.outline_of(world, visuals, "37831")
			check(is_equal_approx(float(dining["rise"]) + float(dining["lift"]), 14.0) and float(dining["lift"]) > 2.0,
				"Moria's Dining Hall rises 14 m by its reading, its walls with it: %s" % dining)
		check(RoomCeiling.hall_over([0, 0, 1, 1, 3]) == 0 and RoomCeiling.hall_over([1, 2, 1]) == 2 and RoomCeiling.hall_over([1, 1]) == 1
			and RoomCeiling.hall_over([]) == 0, "A hall is capped by the furthest room over any of its rooms, and by none where one of them is free")
		var as_laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.layers())
		as_laid_rounds = as_laid if as_laid.catalogue != null and as_laid.overlay != null else null
		check(as_laid.catalogue != null and as_laid.overlay != null, "The map lays out as the game lays it")
		if as_laid.catalogue != null and as_laid.overlay != null and as_laid.catalogue.room_table.has("42130"):
			var hall_south: Dictionary = RoomCeiling.outline_of(as_laid.catalogue, as_laid.overlay, "42137")
			for id: String in ["42130", "42129"]:
				var hall_member: Dictionary = RoomCeiling.outline_of(as_laid.catalogue, as_laid.overlay, id)
				check(not RectIndex.above(as_laid.catalogue.layout, id).is_empty(), "A room stands over %s of the Blackened Hall" % id)
				check(str(hall_member["hall_id"]) == str(hall_south["hall_id"]) and not str(hall_member["hall_id"]).is_empty()
					and is_equal_approx(float(hall_member["edge"]), float(hall_south["edge"])) and is_equal_approx(float(hall_member["rise"]), float(hall_south["rise"]))
					and float(hall_member["lift"]) > 2.0,
					"%s of the Blackened Hall stands as high as the hall, whatever stands over it: %s against %s" % [id, hall_member, hall_south])
			var hall_heights: Dictionary = {}
			var hall_uneven: Array[String] = []
			for key: Variant in as_laid.overlay.data["rooms"]:
				if not as_laid.catalogue.room_table.has(str(key)) or RoomCeiling.hall_of(as_laid.catalogue, as_laid.overlay, str(key)).is_empty():
					continue
				var hall_room: Dictionary = RoomCeiling.outline_of(as_laid.catalogue, as_laid.overlay, str(key))
				var hall_group: String = "%s %s" % [RoomCeiling.hall_of(as_laid.catalogue, as_laid.overlay, str(key))["id"], hall_room["kind"]]
				var hall_high: float = float(hall_room["edge"]) + float(hall_room["rise"])
				if hall_heights.has(hall_group) and absf(float(hall_heights[hall_group]) - hall_high) > 0.06 and hall_uneven.size() < 5:
					hall_uneven.append("%s %s: %.2f against %.2f" % [key, hall_group, hall_high, hall_heights[hall_group]])
				hall_heights[hall_group] = hall_heights.get(hall_group, hall_high)
			print("Halls as the game lays them: %d groups of one hall and kind" % hall_heights.size())
			check(not hall_heights.is_empty() and hall_uneven.is_empty(), "The rooms of a hall under one kind of ceiling stand at one height (%d groups): %s" % [hall_heights.size(), hall_uneven])
			shell_seams(as_laid.catalogue, as_laid.overlay)
			seam_arch_8139(as_laid.catalogue, as_laid.overlay)
		for centre: String in ["1", "34285", "9232", "747", "37246", "37815", "102655", "9242", "112064"]:
			if not world.room_table.has(centre):
				continue
			var near := MapWindow.new()
			near.radius = 4
			root.add_child(near)
			near.configure(world, visuals, centre)
			near.build_all_pending()
			near.update_boundaries()
			near.roofing.set_ceilings(true)
			var found: Dictionary = survey_ceilings(near)
			print("Round %s (%s): %s" % [centre, world.room_table.name_of(centre), found])
			check(int(found["hanging"]) == 0, "Round %s no ceiling hangs over an opening onto nothing: %s" % [centre, found["hanging_at"]])
			check(int(found["void"]) == 0, "Round %s looking up always shows a ceiling: %s" % [centre, found["void_at"]])
			check(int(found["floating"]) == 0, "Round %s every wall piece stands on the floor: %s" % [centre, found["floating_at"]])
			var centre_view: MapRoomView = near.views.get(centre)
			if centre_view != null and centre_view.has_meta(CaveRoomField.SHELL):
				check(centre_view.ceiling == null or not centre_view.ceiling.visible,
					"Round %s a room of a cave shell shows no ceiling of its own: the shell roofs it" % centre)
				near.queue_free()
				await process_frame
				var shells: Variant = world.get_meta(&"cave_shells")
				world.set_meta(&"cave_shells", TileStore.new())
				near = MapWindow.new()
				near.radius = 4
				root.add_child(near)
				near.configure(world, visuals, centre)
				near.build_all_pending()
				near.update_boundaries()
				near.roofing.set_ceilings(true)
				world.set_meta(&"cave_shells", shells)
			var risen: Dictionary = survey_risen(near, world)
			print("  risen: %s" % risen)
			if centre in ["37246", "37815", "102655", "9242", "112064"]:
				var middle_room: MapRoomView = near.views[centre]
				var up_light := middle_room.get_node_or_null(MapRoomView.VAULT_FILL) as SpotLight3D
				var over: Dictionary = middle_room.ceiling.get_meta("ceiling_plan") if middle_room.ceiling != null else {}
				if centre == "112064":
					var dark_lid := middle_room.ceiling.material_override as BaseMaterial3D if middle_room.ceiling != null else null
					check(bool(over.get("unseen", false)) and up_light == null and dark_lid != null
						and dark_lid.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED,
						"Round %s the ceiling out of sight is the dark, unlit, with no light set on it: %s" % [centre, over])
					var sheet_tones: Dictionary = {}
					var lid_mesh: Mesh = middle_room.ceiling.mesh if middle_room.ceiling != null else null    # (FIX.765: none built is a red, not a crash)
					for tone: Color in ((lid_mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray) if lid_mesh != null else PackedColorArray()):
						sheet_tones[snappedf(tone.v, 0.01)] = true
					check(sheet_tones.size() >= 4 and float(sheet_tones.keys().min()) * dark_lid.albedo_color.v < 0.04,
						"Round %s the dark has faint ribs under its sheet: tones %s" % [centre, sheet_tones.keys()])
					var veil := middle_room.ceiling.get_node_or_null(RoomCeiling.VEIL) as MeshInstance3D if middle_room.ceiling != null else null
					check(veil != null and veil.mesh != null, "Round %s the dark's layers hang in the room" % centre)
					if veil != null and veil.mesh != null:
						var veil_points: PackedVector3Array = veil.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
						var veil_tones: PackedColorArray = veil.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
						var veil_levels: Dictionary = {}
						for k: int in range(mini(veil_points.size(), RoomCeiling.VEIL_LAYERS * 6)):
							veil_levels[snappedf(veil_points[k].y, 0.01)] = veil_tones[k].a
						var veil_heights: Array = veil_levels.keys()
						veil_heights.sort()
						var veil_rising: bool = true
						var veil_left: float = 1.0
						for k: int in range(veil_heights.size()):
							veil_rising = veil_rising and (k == 0 or float(veil_levels[veil_heights[k]]) >= float(veil_levels[veil_heights[k - 1]]))
							veil_left *= 1.0 - float(veil_levels[veil_heights[k]])
						check(veil_heights.size() >= RoomCeiling.VEIL_LAYERS and veil_rising and float(veil_heights[0]) < RoomCeiling.standard_edge()
							and float(veil_heights[-1]) < float(over["edge"]) and float(veil_heights[-1]) > float(over["edge"]) - 2.0,
							"Round %s the layers stand from under the usual ceiling (%.2f) to under the sheet (%.2f), each darker: %d of them" % [centre, veil_heights[0], veil_heights[-1], veil_heights.size()])
						check(veil_left < 0.12 and float(veil_levels[veil_heights[0]]) < 0.15, "Round %s through all the layers a tenth is left, through the first nearly all: %.3f, %.2f" % [centre, veil_left, veil_levels[veil_heights[0]]])
						check((veil.material_override as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
							and veil.layers == middle_room.ceiling.layers, "Round %s the layers are see-through, on their ceiling's layer" % centre)
						var apron_sides: int = 0
						for side: int in range(4):
							apron_sides += int(float(over["dark_aprons"][side]) >= 0.0)
						var veil_outside: int = 0
						for k: int in range(veil_points.size()):
							veil_outside += int(absf(veil_points[k].x) > 8.05 or absf(veil_points[k].z) > 8.05)
						check((veil_outside > 0) == (apron_sides > 0), "Round %s the dark's shadow reaches in under the lit ceilings beside it: %d sides, %d points past the room's sides" % [centre, apron_sides, veil_outside])
			if centre in ["37246", "9242"]:
				check(int(risen["hall_rooms"]) > 3 and int(risen["crowned"]) > 0 and int(risen["crowned"]) < int(risen["hall_rooms"])
					and int(risen["ridges_apart"]) == 0,
					"Round %s the hall's rooms share one ceiling, its crown over the hall's middle alone: %s" % [centre, risen])
			if centre == "34285":
				check(int(found["meshes"]) * 3 < int(found["rooms"]) * 2,
					"Rooms of a hall share their ceilings' meshes: %d for %d rooms" % [found["meshes"], found["rooms"]])
			near.queue_free()
			await process_frame

	if as_laid_rounds != null:
		await risen_walls(as_laid_rounds)
		await heights_under_the_drawn(as_laid_rounds)
	if failed:
		end_test(1)
		return
	print("PASS: rock over caves, vaults over halls, timber under roofs, and none of it for the map's camera")
	end_test(0)


func shell_seams(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var store: TileStore = TileStore.of(catalogue)
	var sides: int = 0
	var bare: Array[String] = []
	var behind: Array[String] = []
	var short: Array[String] = []
	for id: Variant in store.seams:
		if not catalogue.room_table.has(str(id)):
			continue
		var view := MapRoomView.new()
		view.id = str(id)
		view.bake_sides = [{}, {}, {}, {}] as Array[Dictionary]
		var built: MeshInstance3D = RoomCeiling.build(view, catalogue, overlay)
		view.free()
		if built == null:
			continue
		var closing := built.get_node_or_null(RoomCeiling.SEAM_FACE) as MeshInstance3D
		if closing != null:
			var plan: Dictionary = built.get_meta("ceiling_plan")
			for side: int in range(4):
				var cave: String = str((plan["seam_across"] as Array)[side])
				var bottom: float = float((plan["seam_skirts"] as Array)[side])
				if bottom < 0.0 or float((plan["seam_roofs"] as Array)[side]) <= bottom or is_equal_approx(float((plan["seam_roofs"] as Array)[side]), bottom) or not store.owns(cave):
					continue
				var toward: Vector3 = (Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0) * RoomCeiling.NORMALS[side]).round()
				var faces: int = 0
				var rock: bool = true
				var front: float = INF
				var wide: float = 0.0
				for surface: int in range(closing.mesh.get_surface_count()):
					var look := closing.get_active_material(surface) as ShaderMaterial
					var points: PackedVector3Array = closing.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
					for i: int in range(0, points.size(), 3):
						var facing: Vector3 = (points[i + 1] - points[i]).cross(points[i + 2] - points[i])
						if facing.dot(toward) >= 0.0 or points[i].dot(toward) < Grid.SIZE / 2.0 - 0.35:
							continue
						faces += 1
						front = minf(front, points[i].dot(toward))
						for corner: int in range(i, i + 3):
							wide = maxf(wide, absf(points[corner].dot(Vector3(-toward.z, 0.0, toward.x))))
						rock = rock and look != null and look.shader == RockMass.SHELL_SHADER
				sides += 1
				if faces > 0 and lip_of(built.mesh, toward, bottom) >= front:
					behind.append("%s %d" % [id, side])
				if faces > 0 and wide < front - 0.001:
					short.append("%s %d" % [id, side])
				if faces == 0 or not rock:
					bare.append("%s %d" % [id, side])
		built.free()
	print("Seams seen from a cave shell: %d" % sides)
	check(sides > 0 and bare.is_empty(), "From a cave every seam over a room shows the shell's rock (%d of %d do not): %s" % [bare.size(), sides, bare.slice(0, 8)])
	check(short.is_empty(), "The rock at a seam reaches as far along the wall as it stands out, so two meet at a corner (%d of %d do not): %s" % [short.size(), sides, short.slice(0, 8)])
	check(behind.is_empty(), "No ceiling stands in front of that rock towards the cave (%d of %d seams): %s" % [behind.size(), sides, behind.slice(0, 8)])

func seam_arch_8139(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if not catalogue.room_table.has("8139"):
		return
	var store: TileStore = TileStore.of(catalogue)
	var had_8139: bool = store.seams.has("8139")
	var saved_8139: Dictionary = (store.seams["8139"] as Dictionary).duplicate(true) if had_8139 else {}
	var patched_8139: Dictionary = saved_8139.duplicate(true)
	patched_8139["0"] = [4.5, 7.98, 2.0, 5.93, 7.93]
	store.seams["8139"] = patched_8139
	var view := MapRoomView.new()
	view.id = "8139"
	view.bake_sides = [{}, {}, {}, {}] as Array[Dictionary]
	var built: MeshInstance3D = RoomCeiling.build(view, catalogue, overlay)
	if had_8139:
		store.seams["8139"] = saved_8139
	else:
		store.seams.erase("8139")
	check(built != null, "8139 builds a ceiling with an arched west seam")
	if built == null:
		view.free()
		return
	var closing := built.get_node_or_null(RoomCeiling.SEAM_FACE) as MeshInstance3D
	check(closing != null, "8139 builds a SeamFace for its arched west seam")
	var plan: Dictionary = built.get_meta("ceiling_plan")
	var arch := Vector3(2.0, 5.93, 7.93)
	check((plan["seam_arches"] as Array)[0] == arch, "8139 seam_arches[0] matches 4.0 x 5.93..7.93 m: %s" % [plan["seam_arches"]])
	check(int(plan["turn"]) == 0, "8139 vault turn is 0: %s" % [plan["turn"]])
	var cap_crown: float = RoomCeiling.vault_height(plan, 0.0)
	var blocked: Array[String] = []
	for z: float in [-1.8, -1.0, 0.0, 1.0, 1.8]:
		for y: float in [4.8, 5.8, 6.8, 7.6]:
			if y >= RoomCeiling.seam_arch_height(arch, z, cap_crown) - 0.08:
				continue
			if segment_meets(built.mesh, Vector3(-9.0, y, z), Vector3(-7.0, y, z)) \
					or (closing != null and segment_meets(closing.mesh, Vector3(-9.0, y, z), Vector3(-7.0, y, z))):
				blocked.append("z=%.1f y=%.1f" % [z, y])
	check(blocked.is_empty(), "8139 arched west opening stays clear: %s" % [blocked])
	var half: float = Grid.SIZE * 0.5
	var soffit_tris: int = 0
	var bad_soffit: Array[String] = []
	var south_jamb: int = 0
	var north_jamb: int = 0
	var rock_faces: int = 0
	var end_faces: int = 0
	if closing != null and closing.mesh != null and closing.mesh.get_surface_count() > 0:
		var arr0: Array = closing.mesh.surface_get_arrays(0)
		var pts0: PackedVector3Array = arr0[Mesh.ARRAY_VERTEX]
		var nrm0: PackedVector3Array = arr0[Mesh.ARRAY_NORMAL]
		var idx0: PackedInt32Array = arr0[Mesh.ARRAY_INDEX] if arr0[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pts0.size()))
		for i: int in range(0, idx0.size(), 3):
			var a: Vector3 = pts0[idx0[i]]
			var b: Vector3 = pts0[idx0[i + 1]]
			var c: Vector3 = pts0[idx0[i + 2]]
			if minf(a.x, minf(b.x, c.x)) >= -half - 0.005 or maxf(a.x, maxf(b.x, c.x)) <= -half + 0.005:
				continue
			var mid: Vector3 = (a + b + c) / 3.0
			var front: Vector3 = -(b - a).cross(c - a).normalized()
			var stored: Vector3 = nrm0[idx0[i]]
			if mid.y > 5.94:
				soffit_tris += 1
				var curve_ok: bool = true
				for v: Vector3 in [a, b, c]:
					var exp_y: float = 5.93 + 2.0 * sqrt(maxf(0.0, 1.0 - (v.z / 2.0) * (v.z / 2.0)))
					if absf(v.y - exp_y) > 0.05:
						curve_ok = false
				if front.y >= -0.01 or front.z * mid.z > 0.05 or front.dot(stored) <= 0.99 or not curve_ok:
					bad_soffit.append("mid=%s front=%s stored=%s" % [mid, front, stored])
			elif mid.y >= 4.49 and mid.z > 1.95 and front.z < -0.9 and front.dot(stored) > 0.99:
				south_jamb += 1
			elif mid.y >= 4.49 and mid.z < -1.95 and front.z > 0.9 and front.dot(stored) > 0.99:
				north_jamb += 1
		for surface: int in range(1, closing.mesh.get_surface_count()):
			var arr: Array = closing.mesh.surface_get_arrays(surface)
			var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pts.size()))
			for i: int in range(0, idx.size(), 3):
				var a: Vector3 = pts[idx[i]]
				var b: Vector3 = pts[idx[i + 1]]
				var c: Vector3 = pts[idx[i + 2]]
				if maxf(a.x, maxf(b.x, c.x)) < -half - 0.005:
					var front: Vector3 = -(b - a).cross(c - a).normalized()
					if front.dot(Vector3.LEFT) > 0.9:
						rock_faces += 1
	check(soffit_tris >= 32 and bad_soffit.is_empty(), "8139 arch soffit underside has >=32 inward-facing curve tris (%d): %s" % [soffit_tris, bad_soffit.slice(0, 4)])
	check(south_jamb >= 2 and north_jamb >= 2, "8139 arch jamb returns face inward (south=%d north=%d)" % [south_jamb, north_jamb])
	check(rock_faces > 0, "8139 arched rock face looks west into 8137 (%d)" % rock_faces)
	check(lip_of(built.mesh, Vector3.LEFT, 4.5) < half + RoomCeiling.SIDE_INSET, "8139 ceiling lip stays behind its arched rock face")
	if built.mesh != null:
		for surface: int in range(built.mesh.get_surface_count()):
			var arr: Array = built.mesh.surface_get_arrays(surface)
			var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pts.size()))
			for i: int in range(0, idx.size(), 3):
				var a: Vector3 = pts[idx[i]]
				var b: Vector3 = pts[idx[i + 1]]
				var c: Vector3 = pts[idx[i + 2]]
				var mid: Vector3 = (a + b + c) / 3.0
				if absf(mid.x + half) < 0.05 and mid.y > 5.9:
					var front: Vector3 = -(b - a).cross(c - a).normalized()
					if front.dot(Vector3.RIGHT) > 0.9:
						end_faces += 1
	check(end_faces > 0, "8139 west end-wall spandrel faces east (%d)" % end_faces)
	var plan_0: Dictionary = plan.duplicate(true)
	plan_0["turn"] = 0
	plan_0["skirts"] = [-1.0, -1.0, -1.0, -1.0]
	plan_0["run_skirts"] = []
	plan_0["seam_arches"] = [arch, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var plan_2: Dictionary = plan_0.duplicate(true)
	plan_2["turn"] = 2
	var m0: ArrayMesh = RoomCeiling.mesh_for(plan_0)
	var m2: ArrayMesh = RoomCeiling.mesh_for(plan_2)
	check(m0 != m2, "seam_arches cache key separates turn=0 and turn=2")
	check(not segment_meets(m0, Vector3(-9.0, 7.0, 0.0), Vector3(-7.0, 7.0, 0.0))
		and segment_meets(m0, Vector3(7.0, 7.0, 0.0), Vector3(9.0, 7.0, 0.0)), "turn=0 opens local -X and closes +X")
	check(segment_meets(m2, Vector3(-9.0, 7.0, 0.0), Vector3(-7.0, 7.0, 0.0))
		and not segment_meets(m2, Vector3(7.0, 7.0, 0.0), Vector3(9.0, 7.0, 0.0)), "turn=2 closes local -X and opens +X")
	var scaled_arch := Vector3(arch.x, arch.y / 1.5, arch.z / 1.5)
	check(absf(RoomCeiling.seam_arch_height(scaled_arch, 0.0, arch.z / 1.5) - arch.z / 1.5) < 0.001
		and absf(RoomCeiling.seam_arch_height(scaled_arch, 2.0, arch.z / 1.5) - arch.y / 1.5) < 0.001,
		"seam_arch_height keeps horizontal half_w independent of vertical scale")
	built.free()
	view.free()

func lip_of(mesh: Mesh, toward: Vector3, above: float) -> float:
	var reach: float = -INF
	for surface: int in range(mesh.get_surface_count() if mesh != null else 0):
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		for i: int in range(0, order.size(), 3):
			var a: Vector3 = points[order[i]]
			var b: Vector3 = points[order[i + 1]]
			var c: Vector3 = points[order[i + 2]]
			if (b - a).cross(c - a).normalized().dot(toward) > -0.7 or maxf(a.y, maxf(b.y, c.y)) <= above + 0.05:
				continue
			var near: float = maxf(a.dot(toward), maxf(b.dot(toward), c.dot(toward)))
			if near > Grid.SIZE / 2.0 - 0.1:
				reach = maxf(reach, near)
	return reach

func buildings_and_neighbours() -> void:
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "", RoomCeiling.VAULT, false) == RoomCeiling.VAULT,
		"A silent room takes what its building says")
	var map := MapCatalogue.new()
	map.index_room(joined("40", "INDOORS", "The cold stone walls are bare.", [40, 0, 0], {}))
	map.index_room(joined("41", "INDOORS", "A plain room with a table.", [42, 0, 0], {"east": "42"}))
	map.index_room(joined("42", "INDOORS", "A vaulted ceiling arches over the chapel.", [43, 0, 0], {"west": "41"}))
	map.index_room(joined("43", "INDOORS", "A small hut of mud and reeds.", [45, 0, 0], {}))
	map.index_room(in_area(joined("44", "INDOORS", "A plain room with a table.", [47, 0, 0], {}), "Stoneland"))
	for k: int in range(4):
		map.index_room(in_area(joined(str(45 + k), "INDOORS", "Stone walls rise round a cold hearth.", [49 + 2 * k, 0, 0], {}), "Stoneland"))
	map.index_room(joined("49", "INDOORS", "A plain room with a table.", [58, 0, 0], {}))
	map.index_room(named(joined("50", "INDOORS", "Pots hang over the hearth.", [40, 4, 0], {"east": "51"}), "Kitchen"))
	map.index_room(named(joined("51", "INDOORS", "Chairs stand by the window.", [41, 4, 0], {"west": "50"}), "The Parlour"))
	map.index_room(named(joined("52", "INDOORS", "Long tables.", [43, 4, 0], {"east": "53"}), "Great Hall"))
	map.index_room(named(joined("53", "INDOORS", "Long tables.", [44, 4, 0], {"west": "52"}), "The Great Hall"))
	map.index_room(named(joined("54", "INDOORS", "A shed of tools.", [46, 4, 0], {"east": "55"}), "Tool Shed"))
	map.index_room(joined("55", "FIELD", "A yard under the sky.", [47, 4, 0], {"west": "54"}, "SUNDEATH"))
	map.index_room(named(joined("56", "INDOORS", "Stalls line the way.", [49, 4, 0], {"east": "57"}), "Trader's Way"))
	map.index_room(joined("57", "FIELD", "A park under the sky.", [50, 4, 0], {"west": "56"}, "SUNDEATH"))
	map.index_room(named(joined("58", "INDOORS", "A roof of shingles over the span.", [52, 4, 0], {"east": "59"}), "Covered Bridge over Loseithel"))
	map.index_room(joined("59", "FIELD", "The bank under the sky.", [53, 4, 0], {"west": "58"}, "SUNDEATH"))
	map.index_room(named(joined("64", "INDOORS", "A warm common room.", [55, 4, 0], {"east": "65"}), "The Inn at the Last Bridge"))
	map.index_room(joined("65", "FIELD", "The road under the sky.", [56, 4, 0], {"west": "64"}, "SUNDEATH"))
	map.index_room(named(joined("60", "INDOORS", "A passage.", [40, 8, 0], {"east": "62"}), "Passage"))
	map.index_room(joined("61", "FIELD", "Grass under the sky.", [41, 8, 0], {}, "SUNDEATH"))
	map.index_room(named(joined("62", "INDOORS", "A passage.", [41, 8, 0], {"west": "60"}), "Passage"))
	map.index_room(named(joined("70", "INDOORS", "Beams run under the roof.", [40, 12, 0], {"east": "71"}), "Long Hall"))
	map.index_room(named(joined("71", "INDOORS", "Beams run under the roof.", [41, 12, 0], {"west": "70"}), "Long Hall"))
	var hewn: String = "This hall was hewn from the living rock."
	map.index_room(named(joined("80", "CITY", hewn, [40, 16, 0], {"east": "81", "north": "82"}), "The Hewn Hall"))
	map.index_room(named(joined("81", "CITY", hewn, [41, 16, 0], {"west": "80", "north": "83"}), "The Hewn Hall"))
	map.index_room(named(joined("82", "CITY", hewn, [40, 17, 0], {"east": "83", "south": "80"}), "The Hewn Hall"))
	map.index_room(named(joined("83", "CITY", hewn, [41, 17, 0], {"west": "82", "south": "81"}), "The Hewn Hall"))
	var overlay := MapOverlay.new()
	var roofs: Dictionary = {"40": ["stone", "implied"], "41": ["stone", "building"], "43": ["timber", "implied"],
		"44": ["stone", "region"]}
	for id: String in roofs:
		overlay.set_room_entry(id, {"materials": {"roof": roofs[id][0], "how": {"roof": roofs[id][1]}}})
	overlay.set_room_entry("42", {"materials": {"roof": "stone", "how": {"roof": "desc"}}})
	map.index_room(joined("39", "INDOORS", "A plain room.", [39, 0, 0], {"east": "40"}))
	overlay.set_room_entry("39", {"materials": {"walls": "timber", "roof": "timber", "how": {"walls": "stated", "roof": "implied"}}})
	bake_made_up(map, overlay)

	var built_of: Dictionary = {"40": RoomCeiling.TIMBER, "41": RoomCeiling.TIMBER, "42": RoomCeiling.VAULT, "43": RoomCeiling.TIMBER,
		"44": RoomCeiling.TIMBER, "49": RoomCeiling.TIMBER, "39": RoomCeiling.TIMBER}
	var reasons: Dictionary = {"40": "stone walls alone make no vault", "41": "the vault next door is that room's own", "42": "its own words say vaulted",
		"43": "it is a hut", "44": "an area of stone walls makes no vault", "49": "nothing says otherwise",
		"39": "its walls are timber, whatever is beside it"}
	for id: String in built_of:
		check(RoomCeiling.ceiling_kind(map, overlay, id) == built_of[id], "Room %s is roofed with %s, as %s: %s"
			% [id, built_of[id], reasons[id], RoomCeiling.ceiling_kind(map, overlay, id)])

	var partition: Dictionary = MapPresentation.boundary(map, overlay, "50", 2)
	check(str(partition["kind"]) == "stone" and bool(partition["opening"]) and not bool(partition["door"]),
		"Two rooms of a building under different names have a wall with an opening between them: %s" % partition)
	check(str(MapPresentation.boundary(map, overlay, "51", 0)["kind"]) == "stone", "and from the other side too")
	check(str(MapPresentation.boundary(map, overlay, "52", 2)["kind"]) == "none", "Rooms of one name are one hall, open to each other")
	var way_in: Dictionary = MapPresentation.boundary(map, overlay, "54", 2)
	check(str(way_in["kind"]) == "stone" and bool(way_in["opening"]),
		"A way in from the open without a door is the building's wall with an opening: %s" % way_in)
	check(str(MapPresentation.boundary(map, overlay, "55", 0)["kind"]) == "stone", "seen from the open as well")
	check(RoomCeiling.outline_of(map, overlay, "54")["sides"][2] == RoomCeiling.WALL, "and the ceiling rests on it there")
	for pair: Array in [["56", "a covered street"], ["58", "a covered bridge"]]:
		var open_side: Dictionary = MapPresentation.boundary(map, overlay, str(pair[0]), 2)
		check(str(open_side["kind"]) == "none" and bool(open_side["opening"]),
			"%s drawn roofed keeps its side onto the open open: %s" % [pair[1], open_side])
	check(str(MapPresentation.boundary(map, overlay, "64", 2)["kind"]) == "stone",
		"but an inn named for a bridge is a building, walled at its way in")

	var crowded: Dictionary = RoomCeiling.outline_of(map, overlay, "60")
	check(crowded["sides"][2] == RoomCeiling.OPEN and str(crowded["across"][2]) == "62",
		"With two rooms in the cell beside, the ceiling runs on into the one the way leads to: %s %s" % [crowded["sides"], crowded["across"]])

	var window := MapWindow.new()
	root.add_child(window)
	window.radius = 30
	window.configure(map, overlay, "70")
	window.build_all_pending()
	window.update_boundaries()
	window.roofing.set_ceilings(true)
	var views: Dictionary = window.views
	for id: String in ["50", "70", "71", "80"]:
		check(views.has(id) and views[id].ceiling != null, "Room %s is built with a ceiling" % id)
	if views.has("50") and views["50"].ceiling != null:
		var kitchen: Dictionary = views["50"].ceiling.get_meta("ceiling_plan")
		check(kitchen["room_sides"][2] == RoomCeiling.WALL, "The kitchen's ceiling rests on the partition")
	if views.has("70") and views.has("71") and views["70"].ceiling != null and views["71"].ceiling != null:
		for id: String in ["70", "71"]:
			var hall: Dictionary = views[id].ceiling.get_meta("ceiling_plan")
			var towards: int = 2 if id == "70" else 0
			check(int(hall["turn"]) % 2 == 1, "Room %s's beams run east and west, across the opening: turn %d" % [id, hall["turn"]])
			var mesh_side: int = posmod(towards + int(hall["turn"]), 4)
			check(bool(hall["through"][mesh_side]), "Room %s's beams run on into the next room: %s" % [id, hall["through"]])
		var edge: float = float((views["70"].ceiling.get_meta("ceiling_plan") as Dictionary)["edge"])
		for z: float in [-6.0, -2.0, 2.0, 6.0]:
			var mine: float = height_over(views["70"], Vector2(7.9, z))
			var theirs: float = height_over(views["71"], Vector2(-7.9, z))
			check(mine < edge - 0.3 and absf(mine - theirs) < 0.02, "A beam meets its fellow across the opening at %.0f: %.2f and %.2f"
				% [z, mine, theirs])
	if views.has("80") and views["80"].ceiling != null:
		var bay: Dictionary = views["80"].ceiling.get_meta("ceiling_plan")
		check(int(bay["axis"]) == 0 and bay["room_sides"][1] == RoomCeiling.OPEN, "The hewn halls are vaulted east and west, side by side: %s" % [bay["room_sides"]])
		var springing: float = height_over(views["80"], Vector2(0.0, -7.8))
		check(springing < float(bay["edge"]) - 0.1, "A rib runs along the line two vaults side by side spring from: %.2f under an edge of %.2f"
			% [springing, bay["edge"]])
		var over_haunch: float = height_over(views["80"], Vector2(2.0, -7.2))
		var bare: float = RoomCeiling.course_height(bay, -7.2)
		check(over_haunch < bare - 0.1, "and a haunch slopes from the rib on up into the vault: %.2f under the vault's %.2f"
			% [over_haunch, bare])
	var survey: Dictionary = survey_ceilings(window)
	print("Buildings and neighbours: %s" % survey)
	check(int(survey["gaps"]) == 0, "Ribs, beams and partitions leave no step open between neighbours: %s" % [survey["gap_at"]])
	check(int(survey["void"]) == 0, "and looking up always shows a ceiling: %s" % [survey["void_at"]])
	window.queue_free()
	await process_frame

func named(entry: Dictionary, name: String) -> Dictionary:
	entry["name"] = name
	return entry

func in_area(entry: Dictionary, area: String) -> Dictionary:
	entry["fields"]["area"] = [area]
	return entry

func joined(id: String, terrain: String, description: String, position: Array, exits: Dictionary,
		sundeath: String = "NO_SUNDEATH") -> Dictionary:
	var entry: Dictionary = room(id, terrain, description, sundeath, position)
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [exits[direction]], "door_name": "", "flags": ["EXIT"],
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

var _probes: Dictionary = {}

func probe_of(mesh: Mesh) -> Dictionary:
	if mesh == null:
		return {"faces": PackedVector3Array(), "buckets": {}}
	var key: int = mesh.get_instance_id()
	if _probes.has(key):
		return _probes[key]
	var faces: PackedVector3Array = mesh.get_faces()
	var buckets: Dictionary = {}
	for t: int in range(0, faces.size(), 3):
		var a: Vector3 = faces[t]
		var b: Vector3 = faces[t + 1]
		var c: Vector3 = faces[t + 2]
		for x: int in range(floori(minf(a.x, minf(b.x, c.x))), floori(maxf(a.x, maxf(b.x, c.x))) + 1):
			for z: int in range(floori(minf(a.z, minf(b.z, c.z))), floori(maxf(a.z, maxf(b.z, c.z))) + 1):
				var cell := Vector2i(x, z)
				if not buckets.has(cell):
					buckets[cell] = []
				(buckets[cell] as Array).append(t)
	var probe: Dictionary = {"faces": faces, "buckets": buckets}
	_probes[key] = probe
	return probe

func into_mesh(view: MapRoomView) -> Transform3D:
	return (view.global_transform * view.ceiling.transform).affine_inverse()

func canopy_over(canopy: MeshInstance3D, at: Vector3) -> float:
	var local: Vector3 = canopy.global_transform.affine_inverse() * at
	var faces: PackedVector3Array = canopy.mesh.get_faces()
	var lowest: float = INF
	for t: int in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.segment_intersects_triangle(Vector3(local.x, local.y - 1.0, local.z), Vector3(local.x, local.y + 500.0, local.z),
			faces[t], faces[t + 1], faces[t + 2])
		if hit != null:
			lowest = minf(lowest, (hit as Vector3).y - local.y)
	return lowest

func height_over(view: MapRoomView, at: Vector2) -> float:
	var local: Vector3 = view.ceiling.transform.affine_inverse() * Vector3(at.x, DrawnGround.in_room(view, Vector3(at.x, 0.0, at.y)) - 1.0, at.y)
	var probe: Dictionary = probe_of(view.ceiling.mesh)
	var faces: PackedVector3Array = probe["faces"]
	var lowest: float = INF
	for t: int in probe["buckets"].get(Vector2i(floori(local.x), floori(local.z)), []):
		var y: float = straight_over(faces[t], faces[t + 1], faces[t + 2], local.x, local.z)
		if y >= local.y and y <= 50.0:
			lowest = minf(lowest, y)
	return lowest

func straight_over(a: Vector3, b: Vector3, c: Vector3, x: float, z: float) -> float:
	var area: float = (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
	if absf(area) < 0.000001:
		return NAN
	var u: float = ((b.x - x) * (c.z - z) - (c.x - x) * (b.z - z)) / area
	var v: float = ((c.x - x) * (a.z - z) - (a.x - x) * (c.z - z)) / area
	var w: float = 1.0 - u - v
	const SEAM: float = -0.00001
	if u < SEAM or v < SEAM or w < SEAM:
		return NAN
	return u * a.y + v * b.y + w * c.y

func world_over(view: MapRoomView, at: Vector2) -> float:
	var over: float = height_over(view, at)
	return INF if over == INF else view.to_global(Vector3(at.x, over * view.ceiling.scale.y, at.y)).y

func crosses(view: MapRoomView, from: Vector3, to: Vector3) -> bool:
	var into: Transform3D = into_mesh(view)
	var a: Vector3 = into * from
	var b: Vector3 = into * to
	var closing := view.ceiling.get_node_or_null(RoomCeiling.SEAM_FACE) as MeshInstance3D
	for mesh: Mesh in [view.ceiling.mesh, closing.mesh if closing != null else null]:
		if segment_meets(mesh, a, b):
			return true
	return false

func segment_meets(mesh: Mesh, a: Vector3, b: Vector3) -> bool:
	var probe: Dictionary = probe_of(mesh)
	var faces: PackedVector3Array = probe["faces"]
	var seen: Dictionary = {}
	for x: int in range(floori(minf(a.x, b.x)), floori(maxf(a.x, b.x)) + 1):
		for z: int in range(floori(minf(a.z, b.z)), floori(maxf(a.z, b.z)) + 1):
			for t: int in probe["buckets"].get(Vector2i(x, z), []):
				if seen.has(t):
					continue
				seen[t] = true
				if Geometry3D.segment_intersects_triangle(a, b, faces[t], faces[t + 1], faces[t + 2]) != null:
					return true
	return false

func furniture_of(piece: Node, group: Node) -> Node:
	var node: Node = piece
	while node != null and node != group:
		if str(node.name).begins_with("Furniture") and node.has_meta("face"):
			return node
		node = node.get_parent()
	return null

func risen_walls(laid: LayoutPipeline.LayoutResult) -> void:
	for centre: String in ["1", "34285", "9232", "747", "37246", "37815", "102655", "9242", "112064"]:
		if not laid.catalogue.room_table.has(centre):
			continue
		var near := MapWindow.new()
		near.radius = 4
		root.add_child(near)
		near.configure(laid.catalogue, laid.overlay, centre)
		near.build_all_pending()
		near.update_boundaries()
		near.roofing.set_ceilings(true)
		var found: Dictionary = survey_ceilings(near)
		print("Round %s as laid: gaps %d %s" % [centre, found["gaps"], found["gap_at"]])
		var risen: Dictionary = survey_risen(near, laid.catalogue)
		print("Round %s as laid, risen: %s" % [centre, risen])
		check(int(risen["short"]) == 0, "Round %s every wall reaches its risen ceiling: %s" % [centre, risen["short_at"]])
		near.queue_free()
		await process_frame

func survey_risen(window: MapWindow, world: MapCatalogue) -> Dictionary:
	var found: Dictionary = {"rooms": 0, "walls": 0, "short": 0, "short_at": [], "hall_rooms": 0, "crowned": 0, "ridges_apart": 0}
	var centre: MapRoomView = window.views.get(window.current)
	var hall: String = ""
	if centre != null and centre.ceiling != null:
		hall = str((centre.ceiling.get_meta("ceiling_plan") as Dictionary).get("hall_id", ""))
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		if view.ceiling == null:
			continue
		var plan: Dictionary = view.ceiling.get_meta("ceiling_plan")
		var scale: float = float(plan["scale"])
		if not hall.is_empty() and str(plan.get("hall_id", "")) == hall and drawn_ceiling(view):
			found["hall_rooms"] += 1
			var highest: float = 0.0
			for i: int in range(9):
				for j: int in range(9):
					var over: float = height_over(view, Vector2(-7.6 + 1.9 * i, -7.6 + 1.9 * j))
					if over != INF:
						highest = maxf(highest, over)
			var crown: float = float(plan["edge"]) + float(plan["rise"])
			found["crowned"] += int(highest > crown - 0.6)
			if str(plan["kind"]) != RoomCeiling.ROCK:
				var said: float = RoomCeiling.vault_height(plan, 0.0)
				var middle: float = height_over(view, Vector2.ZERO)
				found["ridges_apart"] += int(middle != INF and absf(middle - said) > 0.6)
		if float(plan.get("lift", 0.0)) <= 0.0 and str(plan.get("family", "")) != "worked":
			continue
		found["rooms"] += 1
		for side: int in range(4):
			if plan["room_sides"][side] != RoomCeiling.WALL or side >= view.wall_groups.size():
				continue
			var top: float = RoomSides.side_top(view, side, false)
			if top <= 0.0 and float(plan.get("lift", 0.0)) <= 0.0:
				continue
			top -= GroundHeight.room_lift_at(view.ground_facts.relief, Vector2(RoomCeiling.NORMALS[side].x, RoomCeiling.NORMALS[side].z) * Grid.SIZE * 0.5) if top > 0.0 else 0.0
			var meets: float = float(plan["tops"][side]) * scale
			if top >= meets - 0.1:
				found["walls"] += 1
			elif float(plan["skirts"][side]) < 0.0 or float(plan["skirts"][side]) * scale > top + 0.1:
				found["short"] += 1
				if (found["short_at"] as Array).size() < 4:
					found["short_at"].append("%s side %d: wall %.2f under %.2f" % [id, side, top, meets])
	return found

func face_over(view: MapRoomView, kind: String, x: float, z: float) -> float:
	var face: float = -INF
	var coursed: bool = kind == RoomCeiling.HEWN or kind == RoomCeiling.VAULT
	for surface: int in range(view.ceiling.mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(view.ceiling.mesh, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
		for t: int in range(0, order.size() - 2, 3):
			if coursed and absf(colours[order[t]].r - HIDDEN_BED) < 0.01:
				continue
			var y: float = straight_over(points[order[t]], points[order[t + 1]], points[order[t + 2]], x, z)
			if not is_nan(y) and y > 1.0 and y <= 50.0:
				face = maxf(face, y)
	return face

func heights_under_the_drawn(laid: LayoutPipeline.LayoutResult) -> void:
	var named: Array[String] = ["36", "105602", "109555", "111213"]
	var wanted: Dictionary = {RoomCeiling.ROCK: ["37756", "37323", "42147"], RoomCeiling.CUT: named.duplicate(),
		RoomCeiling.HEWN: [], RoomCeiling.VAULT: []}
	for id: String in named:
		check(laid.catalogue.room_table.has(id) and str(RoomCeiling.outline_of(laid.catalogue, laid.overlay, id)["kind"]) == RoomCeiling.CUT,
			"%s has a rough-cut ceiling" % id)
	for key: Variant in laid.overlay.data["rooms"]:
		if not laid.catalogue.room_table.has(str(key)) or wanted.values().any(func(ids: Array) -> bool: return ids.has(str(key))):
			continue
		var outline: Dictionary = RoomCeiling.outline_of(laid.catalogue, laid.overlay, str(key))
		if wanted.has(str(outline["kind"])) and not bool(outline.get("unseen", false)):
			(wanted[str(outline["kind"])] as Array).append(str(key))
	var shells: TileStore = TileStore.of(laid.catalogue)
	print("Rough-cut rooms the cave shell draws, so their own ceiling is not the one seen: %s" % [named.filter(shells.owns)])
	for kind: String in wanted:
		var flat: Dictionary = {"points": 0, "apart": 0.0, "at": "", "by_room": {}}
		var slope: Dictionary = {"points": 0, "apart": 0.0, "at": "", "by_room": {}}
		var used: Array[String] = []
		var built: int = 0
		for id: String in wanted[kind]:
			if used.size() >= 3 or built >= 60:
				break
			if not laid.catalogue.room_table.has(id) or shells.owns(id):
				continue
			built += 1
			var near := MapWindow.new()
			near.radius = 1
			root.add_child(near)
			near.configure(laid.catalogue, laid.overlay, id)
			near.build_all_pending()
			near.update_boundaries()
			near.roofing.set_ceilings(true)
			var view: MapRoomView = near.views.get(id)
			if view != null and drawn_ceiling(view):
				used.append(id)
				if kind == RoomCeiling.ROCK:
					draw_facets_alone(view, laid)
				measure_heights(view, laid, kind, flat)
				if kind == RoomCeiling.ROCK:
					lay_on_a_slope(view, laid)
					measure_heights(view, laid, kind, slope)
			near.queue_free()
			await process_frame
		for told: Array in [["", flat], [" on sloping ground", slope]] if kind == RoomCeiling.ROCK else [["", flat]]:
			var found: Dictionary = told[1]
			print("Heights under %s ceilings%s of %s: %d points, furthest apart %.3f (%s), by room %s" % [kind, told[0], used, found["points"], found["apart"], found["at"], found["by_room"]])
			check(used.size() >= 2 and int(found["points"]) >= 20 and float(found["apart"]) <= HEIGHT_TOLD, "height_over() is the drawn %s ceiling%s: %d points in %s, %s" % [kind, told[0], found["points"], used, found["at"]])

func lay_on_a_slope(view: MapRoomView, laid: LayoutPipeline.LayoutResult) -> void:
	var sloping := PackedFloat32Array()
	sloping.resize(ReliefMaths.LIFT_AT + 9)
	for entry: Array in [[1, -1.5], [3, 1.5], [5, -1.5], [6, 1.0], [7, 1.5], [8, -1.0]]:
		sloping[ReliefMaths.LIFT_AT + int(entry[0])] = float(entry[1])
	view.ground_facts.relief = sloping
	draw_facets_alone(view, laid)

func draw_facets_alone(view: MapRoomView, laid: LayoutPipeline.LayoutResult) -> void:
	var plan: Dictionary = RoomCeiling.plan_for(view, laid.catalogue, laid.overlay)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	RoomCeiling.rock_facets(surface, plan, Vector2.ZERO)
	view.ceiling.mesh = RoomCeiling.lifted(GpuReadback.made(surface), view.ground_facts.relief, int(plan["turn"]), float(plan["scale"]))

func measure_heights(view: MapRoomView, laid: LayoutPipeline.LayoutResult, kind: String, found: Dictionary) -> void:
	var into: Transform3D = view.ceiling.transform.affine_inverse()
	var opening: Rect2 = RoomCeiling.plan_for(view, laid.catalogue, laid.overlay)["hole"]
	var reach: int = 11 if kind == RoomCeiling.ROCK else 2
	var apart_by: Dictionary = found["by_room"]
	for x: int in range(-reach, reach + 1):
		for z: int in range(-reach, reach + 1):
			var step: float = 0.68 if kind == RoomCeiling.ROCK else 2.9
			var at := Vector3(x * step + 0.13, 0.0, z * step + 0.21)
			var local: Vector3 = into * at
			if opening.has_area() and opening.grow(0.01).has_point(Vector2(local.x, local.z)):
				continue
			var face: float = face_over(view, kind, local.x, local.z)
			if face == -INF:
				continue
			var drawn: float = (view.ceiling.transform * Vector3(local.x, face, local.z)).y - GroundHeight.room_lift_at(view.ground_facts.relief, Vector2(at.x, at.z))
			var told: float = RoomCeiling.height_over(view, laid.catalogue, laid.overlay, at)
			var off: float = absf(told - drawn)
			found["points"] = int(found["points"]) + 1
			apart_by[view.id] = maxf(float(apart_by.get(view.id, 0.0)), off)
			if off > float(found["apart"]):
				found["apart"] = off
				found["at"] = "%s at %s: told %.2f, drawn %.2f" % [view.id, Vector2(at.x, at.z), told, drawn]

func drawn_ceiling(view: MapRoomView) -> bool:
	return view.ceiling != null and view.ceiling.mesh != null

func survey_ceilings(window: MapWindow) -> Dictionary:
	var found: Dictionary = {"rooms": 0, "meshes": 0, "shafts": 0, "joins": 0, "gaps": 0, "gap_at": [], "mouths": 0,
		"hanging": 0, "hanging_at": [], "void": 0, "void_at": [], "floating": 0, "floating_at": []}
	var meshes: Dictionary = {}
	var half: float = Grid.SIZE / 2.0
	window.place_envelope.process_frame_work()
	window.place_envelope.finish()
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		for group: Node3D in view.wall_groups:
			var things: Dictionary = {}
			for child: Node in group.find_children("*", "MeshInstance3D", true, false):
				var piece := child as MeshInstance3D
				if piece.mesh == null:
					continue
				var box: AABB = RoomCeiling.box_in(piece, view)
				var thing: Node = furniture_of(piece, group)
				if thing != null:
					things[thing] = box if not things.has(thing) else (things[thing] as AABB).merge(box)
					continue
				var arch := piece.get_parent() as MeshInstance3D
				if arch != null and arch.has_meta("arch_choice") and bool(arch.get_meta("arch_choice").get("bars", false)):
					var support := RoomCeiling.box_in(arch, view)
					check(support.intersects(box), "%s raised gate meets its arch" % id)
					var shut := box.position.y - box.size.y * RoomArches.BARS_RAISED
					check(absf(shut - support.position.y) <= 0.05, "%s lowered bars meet the arch foot" % id)
					box.position = Vector3(box.position.x, shut, box.position.z)
				if box.position.y > DrawnGround.in_room(view, box.get_center()) + 0.05:
					found["floating"] += 1
					if (found["floating_at"] as Array).size() < 4:
						found["floating_at"].append("%s %s at %.2f" % [id, group.get_path_to(piece), box.position.y])
			for thing: Node in things:
				var whole: AABB = things[thing]
				if whole.position.y > DrawnGround.in_room(view, whole.get_center()) + 0.05:
					found["floating"] += 1
					if (found["floating_at"] as Array).size() < 4:
						found["floating_at"].append("%s %s at %.2f" % [id, group.get_path_to(thing), whole.position.y])
		if not drawn_ceiling(view):
			continue
		found["rooms"] += 1
		if view.ceiling.has_meta("envelope_dark"):
			var envelope: Dictionary = window.overlay.resolve(window.catalogue, id).get("envelope", {})
			var key: String = "%s@%d" % [envelope.get("place", ""), window.catalogue.layout.storey_of(id)]     # PlaceEnvelope.gather()'s key
			var canopy: MeshInstance3D = window.place_envelope.canopies.get(key, null)
			for i: int in range(5):
				for j: int in range(5):
					var at := Vector2(-7.0 + 3.5 * i, -7.0 + 3.5 * j)
					if canopy == null or canopy_over(canopy, view.to_global(Vector3(at.x, 0.0, at.y))) == INF:
						found["void"] += 1
						if (found["void_at"] as Array).size() < 4:
							found["void_at"].append("%s at %s: %s" % [id, at, "no canopy %s (of %d)" % [key, window.place_envelope.canopies.size()]
								if canopy == null else "its canopy %s not over it" % key])
			continue
		meshes[view.ceiling.mesh] = true
		var plan: Dictionary = view.ceiling.get_meta("ceiling_plan")
		var opening: Rect2 = plan["room_hole"]
		if opening.has_area():
			found["shafts"] += 1
			var over: float = height_over(view, opening.get_center())
			var least: float = float(plan["edge"]) + (0.3 if float(plan["cap"]) < INF else RoomCeiling.SHAFT_RISE * 0.9)
			if over == INF or over < least:
				found["void"] += 1
				if (found["void_at"] as Array).size() < 4:
					found["void_at"].append("%s over its way up: %.2f" % [id, over])
		for i: int in range(5):
			for j: int in range(5):
				var at := Vector2(-7.0 + 3.5 * i, -7.0 + 3.5 * j)
				if height_over(view, at) == INF:
					found["void"] += 1
					if (found["void_at"] as Array).size() < 4:
						found["void_at"].append("%s at %s" % [id, at])
		var coordinate: Vector3i = window.catalogue.room_table.coordinate(id)
		for side: int in range(4):
			var state: String = plan["room_sides"][side]
			if state == RoomCeiling.WALL:
				continue
			var normal: Vector3 = RoomCeiling.NORMALS[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var other: MapRoomView = null
			for candidate: String in window.catalogue.room_table.rooms_at(coordinate + Grid.OFFSETS[side]):
				if window.views.has(candidate):
					other = window.views[candidate]
			if state == RoomCeiling.OPEN and (other == null or not drawn_ceiling(other) or int(other.id) < int(id)):
				continue
			for k: int in range(8):
				var along: float = -7.0 + 2.0 * k
				var inside: Vector3 = normal * (half - 0.05) + tangent * along
				if (plan["room_hole"] as Rect2).grow(0.1).has_point(Vector2(inside.x, inside.z)):
					continue
				var mine: float = world_over(view, Vector2(inside.x, inside.z))
				if mine == INF:
					continue
				var edge: Vector3 = view.to_global(normal * half + tangent * along)
				var out: Vector3 = (view.global_basis * normal).normalized()
				if state == RoomCeiling.MOUTH:
					found["mouths"] += 1
					var level: float = mine + 0.2
					var outside := Vector3(edge.x, level, edge.z) + out * 0.4
					if not crosses(view, outside, Vector3(edge.x, level, edge.z) - out * 0.02):
						found["hanging"] += 1
						if (found["hanging_at"] as Array).size() < 4:
							found["hanging_at"].append("%s side %d at %.1f" % [id, side, along])
					continue
				var beyond: Vector3 = other.to_local(edge + out * 0.05)
				var theirs: float = world_over(other, Vector2(beyond.x, beyond.z))
				if theirs == INF:
					continue
				found["joins"] += 1
				if absf(mine - theirs) <= 0.06:
					continue
				var level: float = (mine + theirs) / 2.0
				var from := Vector3(edge.x, level, edge.z) - out * 0.3
				var to := Vector3(edge.x, level, edge.z) + out * 0.3
				if not crosses(view, from, to) and not crosses(other, from, to):
					found["gaps"] += 1
					if (found["gap_at"] as Array).size() < 4:
						found["gap_at"].append("%s|%s side %d at %.1f: %.2f against %.2f" % [id, other.id, side, along, mine, theirs])
	found["meshes"] = meshes.size()
	return found

func stone_named(patch: Dictionary) -> bool:
	var materials: Dictionary = TypedRead.dict(patch, "materials")
	return str(materials.get("roof", "")) == "stone" and str(TypedRead.dict(materials, "how").get("roof", "")) == "named"

func lay_roof_record(world: MapCatalogue, visuals: MapOverlay) -> void:
	var record := MapOverlay.new()
	check(OverlayMerge.load_files(record, [OverlaySchema.READINGS_MATERIALS_LAYER], world), record.error)
	var baked: Callable = visuals.looks
	for id: String in world.room_table.ids():
		var told: Variant = baked.call(id)
		if told is Dictionary and not RoomCeiling.roof_stone(TypedRead.dict(told as Dictionary, "materials")).is_empty():
			print("Roof record: the baked looks carry the named basis and roof stone, nothing is laid over them")
			return
	print("Roof record: the baked looks predate the roof stone record, the committed record is laid over them")
	visuals.looks = func(id: String) -> Variant:
		var look: Variant = baked.call(id)
		var entry: Dictionary = TypedRead.dict(record.data["rooms"], id)
		if not (look is Dictionary) or not stone_named(entry):
			return look
		var laid: Dictionary = (look as Dictionary).duplicate(true)
		laid["materials"] = TypedRead.dict(entry, "materials")
		return laid
	visuals.forget_resolved()
