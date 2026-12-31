# tier: map
extends "res://tests/test_support.gd"


const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const KERB_SLACK: float = 0.01
const FRAMED_MOST: int = 3

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_frontage()
	check_floor_shaders()
	check_floor_maps()
	check_floor_noise()
	check_vocabulary()
	check_rules()
	await check_streets()
	if not WallKits.available("worked") or not WallKits.available("natural"):
		print("Room materials smoke: the cave or dungeon kit is not installed; the walls were not checked")
	else:
		check_pieces()
		check_models()
		check_earth_shades()
		check_sheet_light()
		await check_rooms()
		PlacePeople.reset()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			check_towns(argument.trim_prefix("--map="))
	print("Room materials smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_frontage() -> void:
	var site := Rect2(-1, -2, 2, 4)
	check_eq(RoomAttach.frontage_span(site, Rect2(1, 0.5, 1, 1), 2), Vector2(-24, -8), "An east wall only marks its northward span")
	check_eq(RoomAttach.frontage_span(site, Rect2(-2, 2, 1.5, 1), 1), Vector2(-16, -8), "A north wall clips at the street corner")
	var face := {"dir": "north", "window": {"at": [1.25, 8.0], "width": 1.5}}
	check_eq(RoomAttach.face_opening(face, 1, site.size, 1.0), Vector2(2.5, 0.75), "Door wear is centred by the scaled opening and as wide as the window")
	check_eq(RoomAttach.face_opening(face, 1, site.size, 0.5), Vector2(2.5, 0.375), "and as narrow as the window is drawn in a small room")
	check_eq(RoomAttach.ended_run(Vector2(-8, 8), 8.0, true, false), Vector2(-8.0 - RoomAttach.WALL_CARRY, 8.0 - RoomAttach.WALL_TAPER),
		"Dirt runs on where the wall does and tapers inside the room where it stops")
	check_eq(RoomAttach.ended_run(Vector2(-4, 3), 8.0, true, true), Vector2(-4, 3), "A wall ending inside the room keeps its ends")
	check_eq(RoomAttach.face_opening({}, 2, site.size, 1.0), Vector2.ZERO, "No door trace on a solid wall")
	var side := {ShellFacts.SEGMENTED: false, ShellFacts.KIND: "none", ShellFacts.DOOR: false, ShellFacts.OPENING: false}
	check(RoomAttach.wall_pieces(side, site, 3).is_empty(), "A closed side without a wall gathers no dirt")
	side[ShellFacts.KIND] = "stone"
	check_eq(RoomAttach.wall_pieces(side, site, 3), [{"span": Vector2(-16, 16), "half": 0.0}], "A solid wall gathers it along its whole length")
	side[ShellFacts.OPENING] = true
	check(RoomAttach.wall_pieces(side, site, 3)[0]["half"] < 0.0, "A gateway breaks the dirt without a door's worn fan")
	side[ShellFacts.DOOR] = true
	check(RoomAttach.wall_pieces(side, site, 3)[0]["half"] > 0.0, "A door in a wall has a worn fan")
	var part := side.merged({"from": 1.0, "to": 2.0})
	check_eq(RoomAttach.wall_pieces({ShellFacts.SEGMENTED: true, ShellFacts.PIECES: [part]}, site, 2)[0]["span"], Vector2(-32, -16),
		"A stretch of wall marks only its own ground")
	check_eq(RoomAttach.joined_runs([Vector2(2, 8), Vector2(-8, -6), Vector2(-4, 0), Vector2(-1, 2.2)]), [Vector2(-4, 8), Vector2(-8, -6)],
		"Houses and walls in one line join, the longest first")
	check_eq(RoomAttach.wall_foot(1, [], Vector4.ZERO), 0.0, "Dirt lies at the wall's foot")
	check(RoomAttach.wall_foot(1, [Vector2(-8, 8)], Vector4.ZERO) > StreetDressing.SIDEWALK_WIDTH, "and at the kerb's foot along a pavement")


func check_floor_shaders() -> void:
	for terrain_type: int in [0, 1, 2, 3, 4, 5, 6, 7]:
		check(RoomAttach.ground_material(null, {"terrain_type": terrain_type}).shader == RoomAttach.LAND_FLOOR, "ground %d draws with the floor's shader" % terrain_type)
		check(RoomAttach.ground_material(null, {"terrain_type": terrain_type, "land_sides": Vector4(1.0, 0.0, 0.0, 0.0)}).shader == RoomAttach.LAND_CUT_FLOOR,
			"ground %d with a land cut draws with the cutting shader" % terrain_type)
	for terrain_type: int in FloorSlots.WATER_TYPES:
		check(RoomAttach.ground_material(null, {"terrain_type": terrain_type}).get_shader_parameter("water_floor") == true, "water %d masks its cover by its shore" % terrain_type)
	check(RoomAttach.ground_material(null, {"terrain_type": 7}).get_shader_parameter("water_floor") == false, "the sea bottom has no shore mask")
	check(RoomAttach.ground_material(null, {"terrain_type": 0}).get_shader_parameter("water_floor") == false, "dry ground has no shore mask")

func check_floor_maps() -> void:
	var catalogue := MapCatalogue.new()
	var params: Dictionary = {"floor_kind": 2}
	var maps: Dictionary[String, Texture] = {}
	RoomAttach.bind_floor_maps(catalogue, maps)
	var plain := RoomAttach.ground_material(catalogue, params)
	check(plain.get_shader_parameter("floor_grain_on") != true, "missing ground pack keeps ordinary floors")
	if RenderPath.method() == "gl_compatibility":
		return
	for key: String in LandTable.GROUND_MAPS:
		maps[key] = Texture2DArray.new()
	RoomAttach.bind_floor_maps(catalogue, maps)
	var street := RoomAttach.ground_material(catalogue, params)
	var yard := RoomAttach.ground_material(catalogue, params, true)
	check_eq(yard.get_shader_parameter("yard_sample"), RoomAttach.floor_sample(CoverCodecs.LAYER_WORN_GROUND), "Yards use the installed worn ground scan")
	check(street.get_shader_parameter("yard_sample") != yard.get_shader_parameter("yard_sample"), "Yard treatment does not leak into streets")
	check(not params.has("yard_sample"), "Yards leave the shared ground record intact")
	var other := RoomAttach.ground_material(MapCatalogue.new(), params)
	check(other.get_shader_parameter("floor_grain_on") != true, "floor scans stay with the map that supplied them")
	var river := RoomAttach.ground_material(catalogue, params.merged({"terrain_type": GroundKinds.TYPES["WATER"]}))
	check(street.get_shader_parameter("floor_grain_on") == true, "room streets enable the installed scans")
	for key: String in maps:
		check(street.get_shader_parameter(key) == maps[key], "the floor shares the world's %s" % key)
		check(river.get_shader_parameter(key) == maps[key], "water shares the world's %s" % key)
	for key: String in ["earth_sample", "gravel_sample", "stone_sample", "rock_sample"]:
		var profile: Vector4 = street.get_shader_parameter(key)
		var layer: int = int(profile.w)
		check(layer >= 0 and layer < CoverCodecs.LAYER_COUNT and minf(profile.x, minf(profile.y, profile.z)) > 0.0,
			"valid layer and nonzero colour reference for %s" % key)
	check(params == {"floor_kind": 2}, "drawing preserves room floor facts")
	maps.clear()
	RoomAttach.bind_floor_maps(catalogue, maps)
	plain = RoomAttach.ground_material(catalogue, params)
	check(plain.get_shader_parameter("floor_grain_on") != true, "resetting the pack clears the floor treatment")

func check_floor_noise() -> void:
	for terrain_type: int in GroundKinds.TYPES.values():
		var params: Dictionary = {"terrain_type": terrain_type, "floor_kind": 7}
		var made := RoomAttach.ground_material(MapCatalogue.new(), params)
		var names: Array = made.shader.get_shader_uniform_list().map(func(each: Dictionary) -> String: return each["name"])
		check(not "fbm_tile" in names and "floor_look" in names, "the ground %d reads the prepared pictures, no noise tile" % terrain_type)
		for key: StringName in FloorSlots.arrays():
			check(FloorSlots.arrays()[key] != null and made.get_shader_parameter(key) == FloorSlots.arrays()[key], "ground %d binds %s" % [terrain_type, key])
		check(params == {"terrain_type": terrain_type, "floor_kind": 7}, "the floor maker keeps the facts of ground %d" % terrain_type)

func check_vocabulary() -> void:
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string(OverlaySchema.READINGS_MATERIALS_LAYER))
	var rooms: Dictionary = layer.get("rooms", {}) if layer is Dictionary else {}
	var bad: Array[String] = []
	var rugs: int = 0
	for key: String in rooms:
		var error: String = OverlaySchema.patch_error(rooms[key])
		if not error.is_empty() and bad.size() < 5:
			bad.append("%s: %s" % [key, error])
		if rooms[key].get("materials", {}).has("rug"):
			rugs += 1
	check(not rooms.is_empty() and bad.is_empty(), "Every room of the shipped layer is valid (%d rooms): %s" % [rooms.size(), bad])
	check(rugs > 0, "and it names rugs to draw: %d" % rugs)
	check(OverlaySchema.READINGS_MATERIALS_LAYER in MapOverlay.DEFAULTS
		and MapOverlay.DEFAULTS.find(OverlaySchema.READINGS_MATERIALS_LAYER) < MapOverlay.DEFAULTS.find(MapOverlay.READINGS),
		"The layer is loaded, under readings.json")
	check(not OverlaySchema.valid_value("materials", {"walls": "glass"}) and not OverlaySchema.valid_value("materials", {"how": {"walls": "stated"}})
		and not OverlaySchema.valid_value("materials", {"floor": "planks", "colour": "red"})
		and OverlaySchema.valid_value("materials", {"walls": "timber", "how": {"walls": "stated"}, "rug": "a rug", "evidence": "x"}),
		"A `materials` out of the vocabulary, or a `how` for a field not there, is refused")

func check_rules() -> void:
	check(MaterialRule.masonry_of({"walls": "living_rock", "family": "natural"}, "dwarven") == "natural",
		"The walls' family beats the culture")
	check(MaterialRule.masonry_of({}, "dwarven") == "worked" and MaterialRule.masonry_of({}, "orcish") == "natural"
		and MaterialRule.masonry_of({}, "hobbit").is_empty() and MaterialRule.masonry_of({}, "").is_empty()
		and MaterialRule.masonry_of({"culture": "dwarven"}, "").is_empty(),
		"A culture gives its masonry, or none; the materials' own `culture` word decides nothing")
	check(MaterialRule.masonry_of({}, "orcish", false).is_empty() and MaterialRule.masonry_of({}, "dwarven", false) == "worked"
		and MaterialRule.masonry_of({"walls": "living_rock"}, "", false) == "natural",
		"Above ground outside a region of masonry an orcs' room is walled as today; the walls' own words still count")
	check(MaterialRule.wall_look({"walls": "timber"}) == MaterialRule.TIMBER and MaterialRule.wall_look({"walls": "rough_stone"}) == MaterialRule.ROUGH
		and MaterialRule.wall_look({"walls": "earth"}) == MaterialRule.EARTH and MaterialRule.wall_look({"walls": "dressed_stone"}).is_empty(),
		"Timber, rough stone and earth have looks of their own; dressed stone is the kit's")
	for tone: String in OverlaySchema.MATERIAL_TONES:
		for kind: String in OverlaySchema.MATERIAL_WALLS:
			var tint: Color = MaterialRule.wall_tint({"walls": kind, "tone": tone}, "")
			check(tint.get_luminance() >= 0.985, "A %s %s wall is no darker than the kit's: luminance %.3f" % [tone, kind, tint.get_luminance()])
	check(MaterialRule.wall_tint({}, "") == Color.WHITE and MaterialRule.wall_tint({"culture": "elven"}, "") == Color.WHITE,
		"Nothing said is no tint; the materials' own `culture` word gives none")
	check(MaterialRule.wall_tint({}, "elven") == MaterialRule.CULTURE_TINTS["elven"], "The builders' tint where the words give none")
	check(FloorLook.kind_of_floor("rushes") > 0 and FloorLook.kind_of_floor("flagstones") == 0
		and FloorLook.kind_of_floor("carpet") == 0, "A floor's kind is the shader's: flagstones and a name with no kind are the paving")

func seed_floors(name: String, records: Dictionary) -> String:
	var folder: String = ProjectSettings.globalize_path(test_path("room_materials_smoke_" + name))
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join(RoomFloors.FILE), FileAccess.WRITE)
	file.store_string(JSON.stringify({"rooms": records}))
	file.close()
	BakedFixture.twin(folder.path_join(RoomFloors.FILE))
	return folder

func check_pieces() -> void:
	var kit: AABB = CaveKit.mesh("wall", "worked").get_aabb()
	for look: String in [MaterialRule.TIMBER, MaterialRule.ROUGH, MaterialRule.EARTH]:
		var wall: AABB = WallPieces.mesh("wall", look).get_aabb()
		check(absf(wall.size.x - kit.size.x) < 0.02 and wall.end.y <= kit.end.y + 0.01 and wall.end.y > kit.end.y - 0.25
			and absf(wall.position.y) < 0.01 and wall.end.z <= 0.001 and wall.position.z > -kit.size.z - 0.001,
			"The %s wall is the kit's module: %s against %s" % [look, wall, kit])
		var half: AABB = WallPieces.mesh("wall_half", look).get_aabb()
		check(absf(half.size.x - 2.0) < 0.02, "and its half is half as wide: %s" % half)
		var gate: AABB = WallPieces.mesh("gate", look).get_aabb()
		check(gate.position.x >= -2.21 and gate.end.x <= 2.21 and gate.position.z < 0.0 and gate.end.z > 0.0,
			"and its doorway is faced both ways within the arch's span: %s" % gate)
		check(WallPieces.mesh("wall", look) == WallPieces.mesh("wall", look), "and is shared")
		check(WallPieces.is_piece(WallPieces.mesh("wall", look)) and not WallPieces.is_piece(CaveKit.mesh("wall", "worked")),
			"and is told from the kit's")

func check_models() -> void:
	for piece: String in WallPieces.PIECES:
		var mesh: Mesh = WallPieces.mesh(piece, MaterialRule.TIMBER)
		check(WallPieces.is_model(mesh) and WallPieces.is_piece(mesh), "The timber %s is a model" % piece)
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		check(HouseScans.piece_material(mesh) != null or source != null and source.albedo_texture != null, "with a finish or a texture of its own")
	check(WallPieces.mesh("wall", MaterialRule.TIMBER) != WallPieces.mesh("wall_detail", MaterialRule.TIMBER), "The braced wall is another model than the plain one")
	var gate: Mesh = WallPieces.mesh("gate", MaterialRule.TIMBER)
	var clear: Vector3 = DoorwayOpenings.clear("look/timber/gate")
	var inside: int = 0
	for surface: int in range(gate.get_surface_count()):
		for vertex: Vector3 in gate.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			if absf(vertex.x) < clear.x - 0.06 and vertex.y < clear.y - 0.06:
				inside += 1
	check(clear.x > 0.5 and inside == 0, "The timber doorway leaves its opening clear: %d vertices inside %.2f x %.2f" % [inside, 2.0 * clear.x, clear.y])

func check_earth_shades() -> void:
	var mesh: Mesh = WallPieces.build("wall", MaterialRule.EARTH)
	check(mesh != null, "The earth wall is built")
	if mesh == null:
		return
	var arrays: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var low: Dictionary = {}
	var high: Dictionary = {}
	for i: int in range(points.size()):
		if absf(points[i].z) < 0.4 or absf(points[i].x) > 1.9 or points[i].y > 3.9:
			continue
		var key: Vector3 = points[i].snapped(Vector3.ONE * 0.001)
		var bright: float = colours[i].r + colours[i].g + colours[i].b
		low[key] = minf(float(low.get(key, bright)), bright)
		high[key] = maxf(float(high.get(key, bright)), bright)
	var widest: float = 0.0
	var all_low: float = INF
	var all_high: float = -INF
	for key: Vector3 in low:
		widest = maxf(widest, (float(high[key]) - float(low[key])) / float(high[key]))
		all_low = minf(all_low, float(low[key]))
		all_high = maxf(all_high, float(high[key]))
	print("The earth wall: %d corners of its face, the quads meeting at one differ by %.3f at the most; the wall's shades span %.3f" % [low.size(), widest, (all_high - all_low) / all_high])
	check(low.size() > 100 and widest < 0.04 and (all_high - all_low) / all_high > 0.06,
		"The earth wall's shades run in patches: quads at one corner within 0.04 (%.3f), the wall over 0.06 (%.3f)" % [widest, (all_high - all_low) / all_high])

func check_sheet_light() -> void:
	for facing: float in [-1.0, 1.0]:
		var points: Array[PackedVector3Array] = []
		var colours: Array[PackedColorArray] = []
		for j: int in range(5):
			var line := PackedVector3Array()
			var tones := PackedColorArray()
			for i: int in range(5):
				line.append(Vector3(i, j, facing * (1.0 + 0.3 * sin(i * 1.3 + j * 0.8))))
				tones.append(Color(0.1 * i, 0.1 * j, 0.5))
			points.append(line)
			colours.append(tones)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		WallPieces.sheet(tool, points, colours, WallPieces.sheet_normals(points, facing))
		var arrays: Array = tool.commit_to_arrays()
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var shades: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var first: Dictionary[Vector3, int] = {}
		var steps: int = 0
		var turned: int = 0
		for i: int in range(corners.size()):
			var other: int = first.get_or_add(corners[i], i)
			if not normals[i].is_equal_approx(normals[other]) or not shades[i].is_equal_approx(shades[other]):
				steps += 1
			if normals[i].z * facing <= 0.0:
				turned += 1
		check(corners.size() == 96 and first.size() == 25 and steps == 0 and turned == 0,
			"A bulging sheet is lit without a step where its quads meet: %d steps, %d turned away" % [steps, turned])
		for i: int in range(0, corners.size(), 3):
			var turn: Vector3 = (corners[i + 1] - corners[i]).cross(corners[i + 2] - corners[i])
			check(turn.dot(normals[i]) < 0.0, "Its front is drawn")
		for line: PackedVector3Array in WallPieces.sheet_normals(points, facing):
			check(is_zero_approx(line[0].x) and is_zero_approx(line[-1].x), "Pieces side by side meet in one light")

func check_streets() -> void:
	var town: Dictionary = {"region": "bree", "streets": "earth"}
	check(MaterialRule.street_floor("CITY", town, null, "") == "earth" and MaterialRule.street_floor("CITY", town, {}, "") == "earth",
		"A street of a town whose streets are earth is earth where its words say nothing")
	for culture: String in MaterialRule.TIMBER_CULTURES:
		check(MaterialRule.street_floor("CITY", null, {}, culture) == "earth" and MaterialRule.street_floor("FIELD", null, {}, culture).is_empty(), "%s village streets are earth" % culture)
		check(MaterialRule.street_floor("CITY", null, {"streets": "paved"}, culture).is_empty()
			and MaterialRule.street_floor("CITY", null, {"materials": {"floor": "cobbles"}}, culture) == "cobbles", "%s: a hand's or the words' own floor wins" % culture)
		check(MaterialRule.street_floor("CITY", null, {"materials": {"culture": culture}}, "").is_empty(), "%s: the materials' own `culture` word decides nothing" % culture)
	check(MaterialRule.street_floor("CITY", town, {"materials": {"floor": "flagstones"}}, "").is_empty()
		and MaterialRule.street_floor("CITY", town, {"materials": {"floor": "cobbles"}}, "") == "cobbles"
		and MaterialRule.street_floor("CITY", town, {"materials": {"floor": "planks"}}, "") == "earth",
		"paved where its own words name a floor of stone, cobbles as cobbles")
	check(MaterialRule.street_floor("CITY", town, {"streets": "paved", "materials": {"floor": "cobbles"}}, "") == "cobbles",
		"a hand's paved street the words call cobbled is cobbles (FEAT.248)")
	check(MaterialRule.street_floor("CITY", town, {"streets": "paved", "materials": {"floor": "earth"}}, "").is_empty()
		and MaterialRule.street_floor("CITY", town, {"streets": "sand"}, "") == "sand"
		and MaterialRule.street_floor("CITY", null, {"streets": "earth"}, "") == "earth", "and a room's own `streets` wins, in any town")
	var plain: Dictionary = {"region": "eriador"}
	check(MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "cobbles"}}, "") == "cobbles"
		and MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "earth"}}, "") == "earth"
		and MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "sand"}}, "") == "sand"
		and MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "gravel"}}, "") == "gravel"
		and MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "broken"}}, "") == "broken"
		and MaterialRule.street_floor("CITY", town, {"materials": {"floor": "broken"}}, "") == "broken",
		"A street's own words of earth, sand, gravel, cobbles or broken paving lay it in any town")
	check(MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "flagstones"}}, "").is_empty()
		and MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "planks"}}, "").is_empty()
		and MaterialRule.street_floor("CITY", null, null, "").is_empty() and MaterialRule.street_floor("FIELD", town, null, "").is_empty()
		and MaterialRule.street_floor("FIELD", plain, {"materials": {"floor": "earth"}}, "").is_empty()
		and MaterialRule.street_floor("INDOORS", town, null, "").is_empty(),
		"Nothing else changes in a town that says nothing, nor off the streets")
	check(OverlaySchema.patch_error({"region": "bree", "streets": "earth"}).is_empty() and OverlaySchema.patch_error({"streets": "paved"}).is_empty()
		and OverlaySchema.patch_error({"streets": "broken"}).is_empty() and OverlaySchema.patch_error({"streets": "gravel"}).is_empty()
		and not OverlaySchema.patch_error({"streets": "tarmac"}).is_empty() and not OverlaySchema.patch_error({"streets": true}).is_empty(),
		"`streets` is an overlay field: earth, sand, gravel, cobbles, broken or paved")
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "40", Vector3i(0, 0, 0), "CITY", {}, {"area": "Mudtown"})
	LayoutOrder.add_room(map, "41", Vector3i(2, 0, 0), "CITY", {}, {"area": "Mudtown"})
	LayoutOrder.add_room(map, "42", Vector3i(4, 0, 0), "CITY", {}, {"area": "Mudtown"})
	LayoutOrder.add_room(map, "43", Vector3i(6, 0, 0), "CITY", {}, {"area": "Stonetown"})
	LayoutOrder.add_room(map, "44", Vector3i(8, 0, 0), "CITY", {}, {"area": "Mudtown"})
	LayoutOrder.add_room(map, "45", Vector3i(10, 0, 0), "FIELD", {}, {"area": "Mudtown"})
	LayoutOrder.add_room(map, "46", Vector3i(12, 0, 0), "CITY", {}, {"area": "Stonetown"})
	LayoutOrder.add_room(map, "47", Vector3i(14, 0, 0), "CITY", {}, {"area": "Stonetown"})
	LayoutOrder.add_room(map, "48", Vector3i(16, 0, 0), "CITY", {}, {"area": "Stonetown"})
	LayoutOrder.add_room(map, "49", Vector3i(18, 0, 0), "WATER", {}, {"area": "Stonetown"})
	LayoutOrder.add_room(map, "50", Vector3i(20, 0, 0), "SHALLOW", {}, {"area": "Stonetown"})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	overlay.data["areas"]["Mudtown"] = {"region": "bree", "streets": "earth"}
	overlay.data["areas"]["Stonetown"] = {"region": "bree"}
	overlay.set_room_entry("41", entry({"floor": "cobbles", "how": {"floor": "stated"}}))
	overlay.set_room_entry("42", {"streets": "paved"})
	overlay.set_room_entry("44", {"streets": "sand", "ground_color": "112233"})
	overlay.set_room_entry("46", entry({"floor": "broken", "how": {"floor": "desc"}}))
	overlay.set_room_entry("47", entry({"floor": "earth", "how": {"floor": "stated"}}))
	overlay.set_room_entry("48", entry({"floor": "gravel", "how": {"floor": "stated"}}))
	overlay.set_room_entry("49", entry({"floor": "gravel", "how": {"floor": "stated"}}))
	overlay.set_room_entry("50", entry({"floor": "sand", "how": {"floor": "stated"}}))
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the floor fixture has edges and ways")
	check(WayRecords.of(map).found, "the fixture's way records load before applying the floor layer")
	var paving: String = Vocab.ground_colour("CITY")
	var floors: String = seed_floors("streets", {"41": "cobbles", "46": "broken", "47": "earth", "48": "gravel", "49": "gravel", "50": "sand"})
	var wanted: Dictionary = {"40": ["earth", MaterialRule.STREET_COLOURS["earth"], "dirt", 2], "41": ["cobbles", "", "", 4], "42": ["", "", "", 0],
		"43": ["", "", "", 0], "44": ["sand", "112233", "gravel", 8], "45": ["", "", "", 0], "46": ["broken", "", "", 9],
		"47": ["earth", MaterialRule.STREET_COLOURS["earth"], "dirt", 2], "48": ["gravel", MaterialRule.STREET_COLOURS["gravel"], "gravel", 10]}
	var blends: Dictionary = {"40": GroundKinds.BARE_EARTH, "41": GroundKinds.PAVING, "42": GroundKinds.PAVING, "43": GroundKinds.PAVING,
		"44": GroundKinds.BARE_SAND, "46": GroundKinds.PAVING, "47": GroundKinds.BARE_EARTH, "48": GroundKinds.BARE_SAND}
	map.bake_folder = floors
	await BakedFixture.within(floors, streets_drawn.bind(map, overlay, paving, wanted, blends))
	await BakedFixture.within(floors, beds_drawn.bind(map, overlay, {"49": ["WATER", 10], "50": ["SHALLOW", 8]}))
	var shipped: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/regions.json"))
	check(shipped is Dictionary and str(((shipped as Dictionary)["areas"]["Bree"] as Dictionary).get("streets", "")) == "earth",
		"Bree's streets are said to be earth (data/overlays/regions.json)")
	for key: String in (shipped as Dictionary).get("rooms", {}):
		var patch: Dictionary = (shipped as Dictionary)["rooms"][key]
		if patch.has("streets"):
			check(patch["streets"] == "paved" or patch["streets"] in MaterialRule.STREET_WORDS,
				"Room %s names a street material the game understands: %s" % [key, patch["streets"]])

func check_towns(map_path: String) -> void:
	var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path)
	check(result.error.is_empty(), "The map loads: %s" % result.error)
	if not result.error.is_empty():
		return
	var map: MapCatalogue = result.catalogue
	var checked: int = 0
	for id: String in map.room_table.ids():
		if map.field(id, "terrain", "") != "CITY":
			continue
		var floor: String = str(result.overlay.resolve(map, id).get("street_floor", ""))
		if not floor.is_empty():
			checked += 1
			check(floor in MaterialRule.STREET_WORDS, "Unknown baked street material %s in room %s" % [floor, id])
	check(checked > 0, "The released map exercises street materials")
	check_feet()
	check_wear(map, result.overlay)

func check_feet() -> void:
	var lane := Vector4(0, 7.5, 4.2, 1)
	var run := [Vector2(-8, 8)]
	check_eq(RoomAttach.wall_foot(1, [], lane), 0.0, "Dirt lies against a wall that has no pavement")
	check(is_equal_approx(RoomAttach.wall_foot(1, run, lane), StreetDressing.HALF - StreetDressing.lane_edge(lane, 0.0)), "Dirt starts at a narrow lane's kerb")
	check(is_equal_approx(RoomAttach.wall_foot(0, run, lane), StreetDressing.SIDEWALK_WIDTH + StreetDressing.CURB_WIDTH * 0.5), "Dirt starts at an ordinary kerb")
	check(is_equal_approx(RoomAttach.wall_foot(1, run, lane, 1.0, true), StreetDressing.SIDEWALK_WIDTH + StreetDressing.CURB_WIDTH * 0.5), "Dirt starts at the ordinary kerb of a flank that keeps its strip")
	check(is_equal_approx(StreetDressing.lane_edge(Vector4(0, 7.5, 0, 1), StreetDressing.HALF), 6.21), "The land shader's kerb at an open lane end is the drawn one")

func check_wear(map: MapCatalogue, overlay: MapOverlay) -> void:
	var seen := {"walls": 0, "bare": 0, "fans": 0, "secret": 0, "far secret": 0, "carried": 0, "stopped": 0, "owned": 0, "kerbs": 0, "small kerbs": 0, "lane kerbs": 0, "lane ends": 0, "bare doors": 0, "framed flanks": 0, "passages": 0, "framed passages": 0, "lanes joined": 0, "bare secrets": 0, "open rooms joined": 0}
	var passed := {"openings miss": [], "framed ways": []}
	BuildingIndex.new().configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	var secret: Array[String] = []
	var far: Array[String] = []
	var plain: Array[String] = []
	var owned: Array[String] = []
	var small: Array[String] = []
	var lanes: Array[String] = []
	var owners := BuildingIndex.resolved(map, "owners")
	var planned := func(other: String) -> bool: return owners.has(other)
	for id: String in map.room_table.ids():
		if not map.layout.room_table.has(id):
			continue
		var hides := false
		for side: int in range(4):
			if not KnownWays.secret_of(map, id, Grid.SIDES[side]):
				continue
			hides = true
			var back := (side + 2) % 4
			for other: String in map.layout.beside(id, side):
				if BakedRooms.sky(map, other) == BakedRooms.OPEN and not KnownWays.secret_of(map, other, Grid.SIDES[back]) \
						and KnownExits.closure_on(map, other, back)["kind"] != "none" and not far.has(other):
					far.append(other)
		if map.field(id, "terrain", "") == "CITY" and BakedRooms.sky(map, id) == BakedRooms.OPEN:
			(secret if hides else plain).append(id)
			if range(4).any(func(side: int) -> bool: return map.layout.beside(id, side).any(planned)):
				owned.append(id)
			if HouseKitCrown.street_widths(id).y > 0.0:
				lanes.append(id)
			elif map.layout.scale_of(id) < 1.0:
				small.append(id)
	for id: String in lanes:
		check_lane(map, id)
	var chosen: Dictionary[String, bool] = {}
	for id: String in secret.slice(0, 12) + far.slice(0, 24) + owned.slice(0, 24) + small + lanes + plain.slice(0, 60):
		chosen[id] = true
	for id: String in chosen:
		var site := wear_of(map, overlay, id, seen)
		if not site.is_empty():
			check_ends(map, overlay, id, site, seen)
			check_passages(map, overlay, id, site, seen, passed)
	print("wear: %s of %d far-side secret rooms" % [seen, far.size()])
	for why: String in passed:
		print("passages passed over, %s: %d %s" % [why, (passed[why] as Array).size(), ", ".join(PackedStringArray(passed[why]))])
	check((passed["openings miss"] as Array).is_empty(), "No passage's openings miss each other: %s" % [passed["openings miss"]])
	check((passed["framed ways"] as Array).size() <= FRAMED_MOST, "Passages passed over, framed ways: no more than %d" % FRAMED_MOST)
	for what: String in seen:
		check(seen[what] > 0, "The released map exercises wear: %s" % what)

func check_lane(map: MapCatalogue, id: String) -> void:
	var lane := HouseKitCrown.street_widths(id)
	var bend := StreetDressing.lane_bend(map, id)
	var plot := StreetDressing.breadth(map, id)
	var scale := MapLayout.room_scale(map.layout, id)
	var first := 0 if lane.w > 0.5 else 1
	for side: int in [first, first + 2]:
		var face := HouseDoor.known_face(map, id, Grid.SIDES[side])
		if face.is_empty() or (lane.x if side < 2 else lane.z) <= 0.0:
			continue
		var end := StreetDressing.HALF * (-1.0 if side < 2 else 1.0)
		var flank := 1 - first
		var high := StreetDressing.bent_edge(lane, bend, flank + 2, end, plot) * scale
		var low := -StreetDressing.bent_edge(lane, bend, flank, end, plot) * scale
		var way := RoomAttach.face_opening(face, side, map.layout.rect_of(id).size, scale)
		check(absf((low + high) * 0.5 - way.x) < KERB_SLACK, "Lane %s ends round its opening, side %d: %.3f to %.3f, the opening at %.3f" % [id, side, low, high, way.x])

func wear_of(map: MapCatalogue, overlay: MapOverlay, id: String, seen: Dictionary) -> Dictionary:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	var site := {}
	if RoomAttach.open_ground(view, map):
		var search := RoomAttach.WallSearch.new(map, id)
		site = RoomAttach.frontage(view, search)
		if not seen.is_empty():
			check_wear_of(view, map, search.houses, site, seen)
			check_openings(view, map, search, site, seen)
			check_kerbs(view, map, search, site, seen)
			for side: int in range(4):
				if search.beside[side].any(func(other: String) -> bool: return search.owners.has(other)):
					seen["owned"] += 1
					check(not search.houses[side].is_empty(), "Room %s side %d is dirty before the planned house there" % [id, side])
	view.free()
	return site

func check_wear_of(view: MapRoomView, map: MapCatalogue, houses: Array[Array], site: Dictionary, seen: Dictionary) -> void:
	for side: int in range(4):
		var walls := RoomAttach.wall_pieces(view.shell_facts.sides[side], map.layout.rect_of(view.id), side)
		var runs: Vector4 = site["wall_runs"][side] if not site.is_empty() else Vector4(1, -1, 1, -1)
		var stands := not walls.is_empty() or not houses[side].is_empty()
		check((runs.y > runs.x) == stands, "Room %s side %d is dirty only at a wall" % [view.id, side])
		seen["walls" if stands else "bare"] += 1
		if site.is_empty():
			continue
		var half: float = (site["entry_half_widths"] as Vector4)[side]
		if half > 0.0:
			seen["fans"] += 1
		var own := KnownWays.secret_of(map, view.id, Grid.SIDES[side])
		var across := map.layout.beside(view.id, side).any(func(other: String) -> bool:
			return KnownWays.secret_of(map, other, Grid.SIDES[(side + 2) % 4]))
		if own or across:
			seen["secret" if own else "far secret"] += 1
			check(half == 0.0, "Room %s side %d gives no secret door away, from whichever face it is secret" % [view.id, side])

func check_openings(view: MapRoomView, map: MapCatalogue, search: RoomAttach.WallSearch, site: Dictionary, seen: Dictionary) -> void:
	if site.is_empty():
		return
	var lane := HouseKitCrown.street_widths(view.id)
	for side: int in range(4):
		var half: float = (site["entry_half_widths"] as Vector4)[side]
		if lane.y > 0.0 and side % 2 != int(lane.w):
			half = absf(half)
		if half <= 0.0:
			continue
		if lane.y > 0.0 and side % 2 != int(lane.w):
			var reach := StreetDressing.open_edge(lane, side, search.units[1 - side % 2]) * search.scale
			var centre: float = (site["entry_centres"] as Vector4)[side] - StreetDressing.lane_bend(map, view.id)[side / 2] * search.scale
			check(half <= reach + KERB_SLACK, "Room %s side %d opens no wider than the lane drawn at its end: %.3f, %.3f" % [view.id, side, half, reach])
			check(absf(centre) + half <= reach + KERB_SLACK, "Room %s side %d opens only within the lane drawn at its end: %.3f, %.3f, %.3f" % [view.id, side, centre, half, reach])
			seen["lane ends"] += 1
		elif lane.y <= 0.0 and (site["wall_feet"] as Vector4)[side] <= 0.0:
			var face := HouseDoor.known_face(map, view.id, Grid.SIDES[side])
			if face.is_empty():
				continue
			var door := TypedRead.num(TypedRead.dict(face, "window"), "width") * 0.5 * search.scale
			var far := TypedRead.text(face, "far")
			var beyond := HouseKitCrown.street_widths(far)
			if beyond.y > 0.0 and side % 2 != int(beyond.w):
				door = minf(door, StreetDressing.open_edge(beyond, (side + 2) % 4, StreetDressing.breadth(map, far)[1 - side % 2]) * MapLayout.room_scale(map.layout, far))
			check(absf(half - door) < KERB_SLACK, "Room %s side %d wears its ground as wide as the door drawn there: %.3f, %.3f" % [view.id, side, half, door])
			seen["bare doors"] += 1
		elif lane.y > 0.0 and not RoomAttach.unframed(map, view.id, side):
			var face := HouseDoor.known_face(map, view.id, Grid.SIDES[side])
			if face.is_empty():
				continue
			var door := TypedRead.num(TypedRead.dict(face, "window"), "width") * 0.5 * search.scale
			check(half <= door + KERB_SLACK, "Lane %s opens its side %d no wider than the gate or door there: %.3f, %.3f" % [view.id, side, half, door])
			seen["framed flanks"] += 1

func check_passages(map: MapCatalogue, overlay: MapOverlay, id: String, site: Dictionary, seen: Dictionary, passed: Dictionary) -> void:
	var lane := HouseKitCrown.street_widths(id).y > 0.0
	for side: int in range(4):
		var half: float = (site["entry_half_widths"] as Vector4)[side]
		var far := TypedRead.text(HouseDoor.known_face(map, id, Grid.SIDES[side]), "far")
		if half == 0.0 or not map.layout.beside(id, side).has(far) or not RoomAttach.open_sky(map, far):
			continue
		var back := (side + 2) % 4
		var beyond := wear_of(map, overlay, far, {})
		var across: float = (beyond["entry_half_widths"] as Vector4)[back] if not beyond.is_empty() else 0.0
		var way := "%s-%s" % [id, far]
		if lane and HouseKitCrown.street_widths(far).y > 0.0:
			check(half <= 0.0 and across <= 0.0, "Lane %s goes on into lane %s without a fan on their line: %.3f, %.3f" % [id, far, half, across])
			seen["lanes joined"] += 1
			if across == 0.0:
				(passed["openings miss"] as Array).append(way if int(id) < int(far) else "%s-%s" % [far, id])
			continue
		var here := on_map(map, id, side, (site["entry_centres"] as Vector4)[side])
		var there := on_map(map, far, back, (beyond["entry_centres"] as Vector4)[back]) if not beyond.is_empty() else INF
		if not RoomAttach.unframed(map, id, side):
			if half > 0.0 and absf(half - across) < KERB_SLACK and absf(here - there) < KERB_SLACK:
				seen["framed passages"] += 1
			else:
				(passed["framed ways"] as Array).append("%s %.3f/%.3f" % [way, half, across])
			continue
		if not lane and HouseKitCrown.street_widths(far).y <= 0.0 and KnownExits.closure_on(map, id, side)["kind"] == "none":
			check(half < 0.0 and across <= 0.0, "Open rooms %s, with no wall between them, draw no fan on their line: %.3f, %.3f" % [way, half, across])
			seen["open rooms joined"] += 1
			continue
		if half < 0.0:
			check(across <= 0.0, "Rooms %s draw no fan where their openings miss each other: %.3f, %.3f" % [way, half, across])
			(passed["openings miss"] as Array).append(way if int(id) < int(far) else "%s-%s" % [far, id])
			continue
		check(absf(half - across) < KERB_SLACK, "Rooms %s wear their ground equally wide on both sides of their line: %.3f, %.3f" % [way, half, across])
		check(absf(here - there) < KERB_SLACK, "Rooms %s wear their ground at one place of their line: %.3f, %.3f" % [way, here, there])
		seen["passages"] += 1
		if (beyond["wall_runs"][back] as Vector4).y <= (beyond["wall_runs"][back] as Vector4).x and lane and HouseKitCrown.street_widths(far).y <= 0.0:
			check_bare_secret(map, overlay, id, side, far)
			seen["bare secrets"] += 1

func on_map(map: MapCatalogue, id: String, side: int, along: float) -> float:
	var axis := 1 - side % 2
	return map.layout.rect_of(id).get_center()[axis] * Grid.SIZE + (-along if axis == 1 else along)

func check_bare_secret(map: MapCatalogue, overlay: MapOverlay, lane: String, side: int, far: String) -> void:
	var back := (side + 2) % 4
	for face: Dictionary in TypedRead.dict(WayRecords.side_row(map, lane, Grid.SIDES[side]), "faces").values():
		if face.get("room") != lane:
			continue
		var before: Variant = face.get("secret")
		face["secret"] = true
		var open := wear_of(map, overlay, far, {})
		face["secret"] = before
		check(open.is_empty() or (open["entry_half_widths"] as Vector4)[back] == 0.0,
			"Room %s side %d, without a wall, gives no way away that is secret from lane %s only" % [far, back, lane])

func check_kerbs(view: MapRoomView, map: MapCatalogue, search: RoomAttach.WallSearch, site: Dictionary, seen: Dictionary) -> void:
	var curbs := view.get_node_or_null(^"StreetDressing/Curbs") as MeshInstance3D
	if curbs == null or site.is_empty():
		return
	var points: PackedVector3Array = curbs.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var lane := HouseKitCrown.street_widths(view.id)
	var bend := StreetDressing.lane_bend(map, view.id)
	var paths := StreetDressing.pavement_runs(view.id, map)
	for side: int in range(4):
		var foot: float = (site["wall_feet"] as Vector4)[side]
		if foot <= 0.0:
			continue
		var normal := RectIndex.side_normal(side)
		var across: int = 2 if lane.w > 0.5 else 0
		var flank := lane.y > 0.0 and side % 2 == int(lane.w)
		var tangent := Vector3.RIGHT if side % 2 else Vector3.BACK
		for run: Vector2 in paths[side]:
			var middle := (run.x + run.y) * 0.5
			var laid := false
			for point: Vector3 in points:
				var along := point.dot(tangent)
				if absf(along - middle) > (run.y - run.x) * 0.25:
					continue
				var edge := 0.0
				if flank:
					var profile := HouseKitCrown.street_profile(view.id)
					var units: float = search.units[side % 2]
					var kept := StreetDressing.keeps_width(profile, lane, across, signf(normal[across]), units)
					edge = StreetDressing.flank_edge(profile, lane, bend, side, along, search.units) - (maxf(lane.y * 0.5, StreetDressing.ordinary_edge(units)) if kept else lane.y * 0.5)
				var depth := (StreetDressing.HALF - point.dot(normal)) * search.rect.size[side % 2]
				laid = laid or absf(depth - foot + edge * search.scale) < KERB_SLACK
			check(laid, "Room %s side %d begins its dirt at the foot of the kerb drawn there: %.3f" % [view.id, side, foot])
			seen["lane kerbs" if flank else "small kerbs" if search.scale < 1.0 else "kerbs"] += 1
		if paths[side].size() == 2 and paths[side][0].x == -StreetDressing.HALF and paths[side][1].y == StreetDressing.HALF:
			var gap: float = (paths[side][1].x - paths[side][0].y) * 0.5 * search.rect.size[1 - side % 2] - StreetDressing.CURB_WIDTH * search.scale
			var half: float = (site["entry_half_widths"] as Vector4)[side]
			check(half == 0.0 or absf(absf(half) - gap) < KERB_SLACK, "Room %s side %d wears its ground as wide as the kerb leaves free: %.3f, %.3f" % [view.id, side, half, gap])

func check_ends(map: MapCatalogue, overlay: MapOverlay, id: String, site: Dictionary, seen: Dictionary) -> void:
	var rect := map.layout.rect_of(id)
	for side: int in range(4):
		var runs: Vector4 = site["wall_runs"][side]
		var half := rect.size[1 - side % 2] * Grid.SIZE * 0.5
		if runs.y <= runs.x:
			continue
		for high: bool in [false, true]:
			var end := maxf(runs.y, runs.w) if high else -minf(runs.x, runs.z if runs.w > runs.z else runs.x)
			if end <= half:
				seen["stopped"] += 1
				check(end <= half - RoomAttach.WALL_TAPER, "Room %s side %d ends its dirt inside the room, not on the line to the next" % [id, side])
				continue
			seen["carried"] += 1
			if seen["carried"] <= 40:
				check(goes_on(map, overlay, id, site, side, high), "Room %s side %d carries its dirt only into ground that has it or a wall" % [id, side])

func goes_on(map: MapCatalogue, overlay: MapOverlay, id: String, site: Dictionary, side: int, high: bool) -> bool:
	var turn := (2 if high else 0) if side % 2 == 1 else (3 if high else 1)
	var corner: Vector4 = site["wall_runs"][turn]
	if corner.y > corner.x:
		return true
	for other: String in map.layout.beside(id, turn):
		var theirs := wear_of(map, overlay, other, {})
		if theirs.is_empty():
			continue
		var runs: Vector4 = theirs["wall_runs"][side]
		var half := map.layout.rect_of(other).size[1 - side % 2] * Grid.SIZE * 0.5
		if runs.y > runs.x and (minf(runs.x, runs.z if runs.w > runs.z else runs.x) < -half if high else maxf(runs.y, runs.w) > half):
			return true
	return false

func entry(materials: Dictionary) -> Dictionary:
	return {"materials": materials}

func check_rooms() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "3", Vector3i(3, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "4", Vector3i(5, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "5", Vector3i(7, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "6", Vector3i(9, 0, 0), "CAVERN")
	LayoutOrder.add_room(map, "9", Vector3i(11, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "40", Vector3i(13, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "41", Vector3i(15, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "20", Vector3i(0, 4, 0), "TUNNEL", {}, {"area": "Deep Delvings"})
	LayoutOrder.add_room(map, "21", Vector3i(2, 4, 0), "TUNNEL", {}, {"area": "Deep Delvings"})
	LayoutOrder.add_room(map, "22", Vector3i(4, 4, 0), "TUNNEL", {}, {"area": "Deep Delvings"})
	LayoutOrder.add_room(map, "23", Vector3i(6, 4, 0), "TUNNEL", {}, {"area": "Deep Delvings"})
	LayoutOrder.add_room(map, "24", Vector3i(8, 4, 0), "CAVERN", {}, {"description": "The walls of this cave are a reddish hardened clay."})
	LayoutOrder.add_room(map, "25", Vector3i(10, 4, 0), "CAVERN", {}, {"description": "Its walls were hewn from the hardened clay."})
	LayoutOrder.add_room(map, "26", Vector3i(12, 4, 0), "TUNNEL", {}, {"description": "The uneven walls drip with water."})
	LayoutOrder.add_room(map, "30", Vector3i(0, 8, 0), "INDOORS", {}, {"description": "Dark coloured carpeting serves the purpose of hiding the stains."})
	LayoutOrder.add_room(map, "31", Vector3i(2, 8, 0), "INDOORS", {}, {"description": "A rug lies before the hearth."})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	overlay.data["regions"]["warrens"] = {"masonry": "natural"}
	overlay.data["areas"]["Deep Delvings"] = {"region": "warrens"}
	overlay.set_room_entry("1", entry({"walls": "timber", "floor": "rushes", "how": {"walls": "stated", "floor": "stated"}}))
	overlay.set_room_entry("3", entry({"walls": "rough_stone", "family": "worked", "floor": "planks"}))
	overlay.set_room_entry("4", entry({"walls": "earth", "floor": "earth"}))
	overlay.set_room_entry("5", entry({"walls": "dressed_stone", "family": "worked", "tone": "pale"}))
	overlay.set_room_entry("6", entry({"walls": "living_rock", "family": "natural", "floor": "rushes"}))
	overlay.set_room_entry("21", entry({"culture": "dwarven"}))
	overlay.set_room_entry("22", entry({"walls": "living_rock", "family": "natural", "culture": "dwarven"}))
	overlay.set_room_entry("23", {"masonry": "natural", "materials": {"culture": "dwarven"}})
	overlay.set_room_entry("24", {"masonry": "hewn", "materials": {"walls": "earth", "culture": "dwarven", "state": "abandoned", "how": {"walls": "stated"}}})
	overlay.set_room_entry("25", {"masonry": "hewn", "materials": {"walls": "earth", "culture": "dwarven", "how": {"walls": "stated"}}})
	overlay.set_room_entry("26", {"masonry": "hewn", "materials": {"walls": "living_rock", "culture": "orcish", "how": {"walls": "desc"}}})
	overlay.set_room_entry("40", entry({"culture": "elven"}))
	overlay.set_room_entry("41", entry({"culture": "elven", "floor": "planks"}))
	overlay.set_room_entry("30", entry({"floor": "carpet", "rug": "Dark coloured carpeting serves"}))
	overlay.set_room_entry("31", entry({"floor": "carpet", "rug": "A rug lies before the hearth"}))
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	var rooms: Dictionary = {"26": ["orc", "room reading"], "40": ["elven", "room reading"], "41": ["elven", "room reading"]}
	for id: String in ["21", "22", "23", "24", "25"]:
		rooms[id] = ["dwarven", "room reading"]
	PlacePeople.use_record({"rooms": rooms})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the floor fixture has edges and ways")
	check(WayRecords.of(map).found, "the fixture's way records load before applying the floor layer")

	check(str(BakedFixture.baking(overlay).resolve(map, "20").get("masonry", "")) == "natural", "A room of the warrens with nothing said is the region's natural rock")
	check(str(BakedFixture.baking(overlay).resolve(map, "21").get("masonry", "")) == "worked", "A dwarven room there is worked: the culture beats the region")
	check(str(BakedFixture.baking(overlay).resolve(map, "22").get("masonry", "")) == "natural", "Its walls said to be living rock beat the culture")
	check(str(BakedFixture.baking(overlay).resolve(map, "23").get("masonry", "")) == "natural", "A hand's masonry beats the culture")
	check(str(BakedFixture.baking(overlay).resolve(map, "3").get("masonry", "")) == "worked", "Rough stone keeps the worked family")
	for id: String in ["24", "26"]:
		var said: Dictionary = BakedFixture.baking(overlay).resolve(map, id)
		check(not said.has("wall_kit") and not bool(said.get("hewn", false)) and str(said.get("masonry", "")) == "natural",
			"%s: walls its words say nobody cut beat a hewn masonry and the culture: no kit (%s)" % [id, said.get("wall_kit", "")])
	check(str(BakedFixture.baking(overlay).resolve(map, "25").get("wall_kit", "")) == "dwarven_cut", "Earth walls said hewn keep their cut kit")

	check(BakedFixture.baking(overlay).room_items(map, "9", false).is_empty(), "An unlisted room has no rug")

	var floors: String = seed_floors("rooms", {"1": "rushes", "3": "planks", "4": "earth", "41": "planks"})
	map.bake_folder = floors
	await BakedFixture.within(floors, rooms_dressed.bind(map, overlay))

func streets_drawn(map: MapCatalogue, overlay: MapOverlay, paving: String, wanted: Dictionary, blends: Dictionary) -> void:
	for id: String in wanted:
		var row: Array = wanted[id]
		var patch: Dictionary = BakedFixture.baking(overlay).resolve(map, id)
		check(str(patch.get("street_floor", "")) == str(row[0]) and (str(row[1]).is_empty() or str(patch.get("ground_color", "")) == str(row[1]))
			and str(patch.get("road_style", "")) == str(row[2]),
			"Room %s resolves to a street of '%s', ground %s, roads %s: %s %s %s" % [id, row[0], row[1], row[2], patch.get("street_floor", ""),
				patch.get("ground_color", ""), patch.get("road_style", "")])
		var tile: Array = map.layout.room_rows.tile_ground(id)
		var colour: String = str(row[1]) if not str(row[1]).is_empty() else (paving if id != "45" else Vocab.ground_colour("FIELD"))
		check((tile[0] as Color).is_equal_approx(Color(colour)), "and its tile on the distant map is that colour: %s, %s" % [tile[0], Color(colour)])
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		RoomMaterials.dress(view, map, overlay)
		check(maxi(floor_kind(view), 0) == int(row[3]), "and its floor is drawn as kind %d: %d" % [int(row[3]), floor_kind(view)])
		check(ground_fact(view, "weathered") == true, "and the open sky weathers it")
		if blends.has(id):
			check(GroundEdges.blend_kind(map, overlay, id) == int(blends[id]),
				"and the grounds round it lay it as kind %d: %d" % [int(blends[id]), GroundEdges.blend_kind(map, overlay, id)])
		view.free()
	map.layout.set_bridges(["41"])
	check(GroundEdges.blend_kind(map, overlay, "41") == -1 and GroundEdges.blend_kind(map, overlay, "42") == GroundKinds.PAVING,
		"A street that is a bridge lays no paving into the ground beside it: %d, %d" % [GroundEdges.blend_kind(map, overlay, "41"), GroundEdges.blend_kind(map, overlay, "42")])
	map.layout.set_bridges([])

func ground_param(view: MapRoomView, name: String) -> Variant:
	var surface := view.get_node_or_null("Ground/" + RoomAttach.GROUND_NODE) as MeshInstance3D
	var material := surface.material_override as ShaderMaterial if surface != null else null
	return material.get_shader_parameter(name) if material != null else null

func ground_fact(view: MapRoomView, name: String) -> Variant:
	var surface := view.get_node_or_null("Ground/" + RoomAttach.GROUND_NODE) as MeshInstance3D
	var material := surface.material_override as ShaderMaterial if surface != null else null
	return TypedRead.dict_of(material.get_meta(FloorSlots.FACTS_META, {})).get(name) if material != null else null

func beds_drawn(map: MapCatalogue, overlay: MapOverlay, beds: Dictionary) -> void:
	for id: String in beds:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		RoomMaterials.dress(view, map, overlay)
		var terrain: int = int(view.floor_inputs.get("terrain_type", -1)) if view.floor_laid else -1
		check(terrain == GroundKinds.TYPES[str(beds[id][0])] and floor_kind(view) == int(beds[id][1]),
			"The %s room %s keeps its water over a bed drawn as kind %d: terrain %d, kind %d" % [beds[id][0], id, int(beds[id][1]), terrain, floor_kind(view)])
		var floor := view.get_node_or_null("Ground/" + RoomAttach.GROUND_NODE) as MeshInstance3D
		var sheet: MeshInstance3D = MapTerrain.sheet_of(view)
		check(floor != null and sheet != null and sheet.mesh == floor.mesh
			and sheet.transform.is_equal_approx(floor.transform.translated(Vector3.UP * SurfaceRank.offset(SurfaceRank.Layer.WATER_SHEET))),
			"The water of room %s lies on its floor's own mesh" % id)
		view.free()

func rooms_dressed(map: MapCatalogue, overlay: MapOverlay) -> void:
	var views: Dictionary = {}
	for id: String in ["1", "2", "3", "4", "5", "6", "9", "40", "41"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		views[id] = view
	var before: Array = wall_state(views["9"])
	for id: String in views:
		check(ground_fact(views[id], "weathered") != true and ground_param(views[id], "has_frontage") != true,
			"Indoor room %s keeps an unweathered floor" % id)
	for id: String in views:
		RoomMaterials.dress(views[id], map, overlay)
	check(floor_kind(views["1"]) == 3, "Rushes tint the timber room's floor: floor_kind %d" % floor_kind(views["1"]))
	check(floor_kind(views["3"]) == 1, "Planks are the rough-stone room's floor: floor_kind %d" % floor_kind(views["3"]))
	check(floor_kind(views["4"]) == 2, "Earth is the earth room's floor: floor_kind %d" % floor_kind(views["4"]))
	check(floor_kind(views["6"]) == 0, "A room the bake recorded no floor for keeps its terrain's: floor_kind %d" % floor_kind(views["6"]))
	check(floor_kind(views["9"]) == 0 and floor_kind(views["2"]) == 0, "An unlisted room's floor is today's")
	check(wall_state(views["9"]) == before, "The unlisted room stands exactly as built")
	check(culture_floor(views["40"]) and not culture_floor(views["41"]) and not culture_floor(views["9"]) and not culture_floor(views["1"]),
		"An elven room's flags are the elven paving; its planks, and every room not the Elves', keep their floor")
	for view: MapRoomView in views.values():
		view.queue_free()

func culture_floor(view: MapRoomView) -> bool:
	if not view.floor_laid:
		return false
	return view.floor_inputs.get("culture_floor") == CultureFloors.look_of("elven") and view.floor_inputs.get("culture_floor_picture") is Texture2D

func floor_kind(view: MapRoomView) -> int:
	if not view.floor_laid:
		return -1
	var kind: Variant = view.floor_inputs.get("floor_kind")
	return int(kind) if kind != null else 0

func wall_state(view: MapRoomView) -> Array:
	var state: Array = []
	for group: Node3D in view.wall_groups:
		for node: Node in group.find_children("*", "MeshInstance3D", true, false):
			state.append([(node as MeshInstance3D).mesh, (node as MeshInstance3D).material_override])
	return state
