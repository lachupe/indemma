# tier: fast
extends "res://tests/test_support.gd"

# Walls and floors in what the readings say they are made of (TODO Y.21, step 2: OverlaySchema.READINGS_MATERIALS_LAYER,
# MaterialRule, RoomMaterials, WallPieces, terrain.gdshader's `floor_kind`), with the user's answers of 2026-10-04:
# timber walls as wooden wall pieces, rough stone and earth their own looks, carpets as rug props where the words name
# them, rushes as a floor tint, the culture over the region's masonry. On made-up rooms (no map):
#
# - rushes tint the floor (floor_kind 3), planks lay boards (1); a cave's floor is never touched;
# - the culture beats the region's masonry, the walls' family beats the culture, a hand's masonry beats both;
# - a rug the words name is a reading prop with its quote as evidence, and none is added where the words' rules put one;
# - an unlisted room stays exactly as built;
# - the pieces are the kit's module (WallPieces against CaveKit's wall: width, height, the back on the boundary), and
#   the vocabulary is the tool's, the shipped layer valid against it.
#
#   ./run.sh --headless --script tests/room_materials_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_vocabulary()
	check_rules()
	check_streets()
	if not CaveRule.available("worked") or not CaveRule.available("natural"):
		print("Room materials smoke: the cave or dungeon kit is not installed; the walls were not checked")
	else:
		check_pieces()
		check_models()
		check_earth_shades()
		check_rooms()
		PlacePeople.reset()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			check_towns(argument.trim_prefix("--map="))
	print("Room materials smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## Every room of the shipped layer is valid against the schema.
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
	check(rooms.size() > 7000 and bad.is_empty(), "Every room of the shipped layer is valid (%d rooms): %s" % [rooms.size(), bad])
	check(rugs > 40, "and it names rugs to draw: %d" % rugs)
	check(OverlaySchema.READINGS_MATERIALS_LAYER in MapOverlay.DEFAULTS
		and MapOverlay.DEFAULTS.find(OverlaySchema.READINGS_MATERIALS_LAYER) < MapOverlay.DEFAULTS.find(MapOverlay.READINGS),
		"The layer is loaded, under readings.json")
	check(not OverlaySchema.valid_value("materials", {"walls": "glass"}) and not OverlaySchema.valid_value("materials", {"how": {"walls": "stated"}})
		and not OverlaySchema.valid_value("materials", {"floor": "planks", "colour": "red"})
		and OverlaySchema.valid_value("materials", {"walls": "timber", "how": {"walls": "stated"}, "rug": "a rug", "evidence": "x"}),
		"A `materials` out of the vocabulary, or a `how` for a field not there, is refused")

## MaterialRule on its own: masonry, looks, tints, floors, rugs.
func check_rules() -> void:
	# The builders are given (PlacePeople.read_culture(), facts.json place.people), never read from the materials' own `culture`.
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
	check(RoomFloors.kind_of("rushes") == MaterialRule.texture_kind("rushes") and MaterialRule.texture_kind("rushes") > 0 and RoomFloors.kind_of("flagstones") == 0
		and RoomFloors.kind_of("carpet") == 0, "A floor's kind is the shader's: flagstones and a name with no kind are the paving")

## A bake folder of one file, room_floors.json (BakeFolder: MUME_WORLD_FINE names it) holding `records` ({room id: floor}); returns the
## variable's earlier value, to put back.
func seed_floors(name: String, records: Dictionary) -> String:
	var folder: String = ProjectSettings.globalize_path(test_path("room_materials_smoke_" + name))
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join(RoomFloors.FILE), FileAccess.WRITE)
	file.store_string(JSON.stringify({"rooms": records}))
	file.close()
	write_twin(folder.path_join(RoomFloors.FILE))
	var before: String = OS.get_environment(BakeFolder.WORLD_FINE_ENV)
	OS.set_environment(BakeFolder.WORLD_FINE_ENV, folder)
	return before

## The pieces are the kit's module.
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

## The timber pieces are models (WallPieces.MODELS, made 2026-10-08): each installed, told as a model, with a texture
## of its own that the room's palette material keeps; the doorway's posts stand clear of the kit arch's opening, so the
## leaf hung in it and the figures pass.
func check_models() -> void:
	for piece: String in WallPieces.PIECES:
		var mesh: Mesh = WallPieces.mesh(piece, MaterialRule.TIMBER)
		check(WallPieces.is_model(mesh) and WallPieces.is_piece(mesh), "The timber %s is a model" % piece)
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		check(source != null and source.albedo_texture != null, "with a texture of its own")
	check(WallPieces.mesh("wall", MaterialRule.TIMBER) != WallPieces.mesh("wall_detail", MaterialRule.TIMBER), "The braced wall is another model than the plain one")
	# The doorway: nothing of it inside its opening (WayOpening, measured on the model: FIX.922), through the wall's depth.
	var gate: Mesh = WallPieces.mesh("gate", MaterialRule.TIMBER)
	var clear: Vector3 = WayOpening.clear("look/timber/gate")
	var inside: int = 0
	for surface: int in range(gate.get_surface_count()):
		for vertex: Vector3 in gate.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			if absf(vertex.x) < clear.x - 0.06 and vertex.y < clear.y - 0.06:
				inside += 1
	check(clear.x > 0.5 and inside == 0, "The timber doorway leaves its opening clear: %d vertices inside %.2f x %.2f" % [inside, 2.0 * clear.x, clear.y])

## The earth wall is lighter and darker in patches, not quad by quad: where four quads of its face meet, their shades
## are near each other. Shaded by each quad's index, every quad was the other shade of its neighbours, a checkerboard
## of two browns (the Dusty Cellar, 11145, in the off-screen pictures of 2026-10-08).
func check_earth_shades() -> void:
	var mesh: Mesh = WallPieces.mesh("wall", MaterialRule.EARTH)
	check(mesh != null, "The earth wall is built")
	if mesh == null:
		return
	var arrays: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var low: Dictionary = {}
	var high: Dictionary = {}
	for i: int in range(points.size()):
		# The face: well into the room from the wall's back, off the top edge and the ends.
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

## A town whose streets are said not to be paved (an area's `streets`, MaterialRule.street_floor()): the user,
## 2026-10-08, of Bree: "the city doesn't really have that many paved roads ... make an exception in this case".
func check_streets() -> void:
	# The rule, pure.
	var town: Dictionary = {"region": "bree", "streets": "earth"}
	check(MaterialRule.street_floor("CITY", town, null, "") == "earth" and MaterialRule.street_floor("CITY", town, {}, "") == "earth",
		"A street of a town whose streets are earth is earth where its words say nothing")
	for culture: String in MaterialRule.TIMBER_CULTURES:   # FIX.440: a village of timber builders has earth paths, unless its words or a hand say otherwise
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
	# FIX.116 (b), (d): a street's own words lay it in any town, stated or not.
	var plain: Dictionary = {"region": "eriador"}
	check(MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "cobbles"}}, "") == "cobbles"
		and MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "earth"}}, "") == "earth"
		and MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "sand"}}, "") == "sand"
		and MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "broken"}}, "") == "broken"
		and MaterialRule.street_floor("CITY", town, {"materials": {"floor": "broken"}}, "") == "broken",
		"A street's own words of earth, sand, cobbles or broken paving lay it in any town")
	check(MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "flagstones"}}, "").is_empty()
		and MaterialRule.street_floor("CITY", plain, {"materials": {"floor": "planks"}}, "").is_empty()
		and MaterialRule.street_floor("CITY", null, null, "").is_empty() and MaterialRule.street_floor("FIELD", town, null, "").is_empty()
		and MaterialRule.street_floor("FIELD", plain, {"materials": {"floor": "earth"}}, "").is_empty()
		and MaterialRule.street_floor("INDOORS", town, null, "").is_empty(),
		"Nothing else changes in a town that says nothing, nor off the streets")
	check(OverlaySchema.patch_error({"region": "bree", "streets": "earth"}).is_empty() and OverlaySchema.patch_error({"streets": "paved"}).is_empty()
		and OverlaySchema.patch_error({"streets": "broken"}).is_empty()
		and not OverlaySchema.patch_error({"streets": "tarmac"}).is_empty() and not OverlaySchema.patch_error({"streets": true}).is_empty(),
		"`streets` is an overlay field: earth, sand, cobbles, broken or paved")
	# Resolved, drawn and on the distant map.
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "40", Vector3i(0, 0, 0), "CITY", {}, {"area": "Mudtown"})
	LayoutOrder.add_room(map, "41", Vector3i(2, 0, 0), "CITY", {}, {"area": "Mudtown"})
	LayoutOrder.add_room(map, "42", Vector3i(4, 0, 0), "CITY", {}, {"area": "Mudtown"})
	LayoutOrder.add_room(map, "43", Vector3i(6, 0, 0), "CITY", {}, {"area": "Stonetown"})
	LayoutOrder.add_room(map, "44", Vector3i(8, 0, 0), "CITY", {}, {"area": "Mudtown"})
	LayoutOrder.add_room(map, "45", Vector3i(10, 0, 0), "FIELD", {}, {"area": "Mudtown"})
	LayoutOrder.add_room(map, "46", Vector3i(12, 0, 0), "CITY", {}, {"area": "Stonetown"})
	LayoutOrder.add_room(map, "47", Vector3i(14, 0, 0), "CITY", {}, {"area": "Stonetown"})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	overlay.data["areas"]["Mudtown"] = {"region": "bree", "streets": "earth"}
	overlay.data["areas"]["Stonetown"] = {"region": "bree"}
	overlay.set_room_entry("41", entry({"floor": "cobbles", "how": {"floor": "stated"}}))
	overlay.set_room_entry("42", {"streets": "paved"})
	overlay.set_room_entry("44", {"streets": "sand", "ground_color": "112233"})
	overlay.set_room_entry("46", entry({"floor": "broken", "how": {"floor": "desc"}}))
	overlay.set_room_entry("47", entry({"floor": "earth", "how": {"floor": "stated"}}))
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	var paving: String = str(GroundModel.COLOURS["CITY"])
	var floors_before: String = seed_floors("streets", {"41": "cobbles", "46": "broken", "47": "earth"})   # the bake's record of the words' floors (bake/room_floors.py)
	var wanted: Dictionary = {"40": ["earth", MaterialRule.STREET_COLOURS["earth"], "dirt", 2], "41": ["cobbles", "", "", 4], "42": ["", "", "", 0],
		"43": ["", "", "", 0], "44": ["sand", "112233", "gravel", 8], "45": ["", "", "", 0], "46": ["broken", "", "", 9],
		"47": ["earth", MaterialRule.STREET_COLOURS["earth"], "dirt", 2]}
	# How the grounds round each lay it (GroundEdges.blend_kind(), FIX.116 (c)): earth and sand as themselves, not paving.
	var blends: Dictionary = {"40": GroundEdges.BARE_EARTH, "41": GroundEdges.PAVING, "42": GroundEdges.PAVING, "43": GroundEdges.PAVING,
		"44": GroundEdges.BARE_SAND, "46": GroundEdges.PAVING, "47": GroundEdges.BARE_EARTH}
	for id: String in wanted:
		var row: Array = wanted[id]
		var patch: Dictionary = overlay.resolve(map, id)
		check(str(patch.get("street_floor", "")) == str(row[0]) and (str(row[1]).is_empty() or str(patch.get("ground_color", "")) == str(row[1]))
			and str(patch.get("road_style", "")) == str(row[2]),
			"Room %s resolves to a street of '%s', ground %s, roads %s: %s %s %s" % [id, row[0], row[1], row[2], patch.get("street_floor", ""),
				patch.get("ground_color", ""), patch.get("road_style", "")])
		# The distant map's tile and the land's paint take the same colour (GroundModel.room_ground()).
		var tile: Array = GroundModel.room_ground(map, overlay.data, id)
		var colour: String = str(row[1]) if not str(row[1]).is_empty() else (paving if id != "45" else str(GroundModel.COLOURS["FIELD"]))
		check((tile[0] as Color).is_equal_approx(Color(colour)), "and its tile on the distant map is that colour: %s, %s" % [tile[0], Color(colour)])
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		RoomMaterials.dress(view, map, overlay)
		check(maxi(floor_kind(view), 0) == int(row[3]), "and its floor is drawn as kind %d: %d" % [int(row[3]), floor_kind(view)])
		if blends.has(id):
			check(GroundEdges.blend_kind(map, overlay, id) == int(blends[id]),
				"and the grounds round it lay it as kind %d: %d" % [int(blends[id]), GroundEdges.blend_kind(map, overlay, id)])
		view.free()
	OS.set_environment(BakeFolder.WORLD_FINE_ENV, floors_before)
	# The shipped statement: Bree's streets are earth, and the rooms whose words pave them are stated.
	var shipped: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/regions.json"))
	check(shipped is Dictionary and str(((shipped as Dictionary)["areas"]["Bree"] as Dictionary).get("streets", "")) == "earth",
		"Bree's streets are said to be earth (data/overlays/regions.json)")
	var by_kind: Dictionary = {}
	for key: String in (shipped as Dictionary).get("rooms", {}):
		var said: String = str(((shipped as Dictionary)["rooms"][key] as Dictionary).get("streets", ""))
		by_kind[said] = int(by_kind.get(said, 0)) + 1
	check(int(by_kind.get("paved", 0)) == 5 and int(by_kind.get("sand", 0)) == 11 and int(by_kind.get("cobbles", 0)) == 1 and int(by_kind.get("earth", 0)) == 6,
		"and the rooms a hand read are stated one by one: %s" % [by_kind])

## With the map, under the shipped layers: what each street of Bree is laid in, and that no other town changes.
func check_towns(map_path: String) -> void:
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, preload("res://tests/map_source.gd").layers())
	check(result.error.is_empty(), "The map loads: %s" % result.error)
	if not result.error.is_empty():
		return
	var map: MapCatalogue = result.catalogue
	var bree: Dictionary = {}
	var elsewhere: Dictionary = {}
	for id: String in map.rooms:
		if map.field(id, "terrain", "") != "CITY":
			continue
		var floor: String = str(result.overlay.resolve(map, id).get("street_floor", ""))
		if map.field(id, "area", "") == "Bree":
			bree[floor if not floor.is_empty() else "paved"] = int(bree.get(floor if not floor.is_empty() else "paved", 0)) + 1
		elif not floor.is_empty():
			elsewhere["%s %s" % [id, map.rooms[id].get("name", "")]] = floor
	print("Bree's streets under the shipped layers: %s; streets not paved elsewhere: %s" % [bree, elsewhere])
	# Bree's counts by kind were a snapshot of the map, red whenever a reading or a road rule moved one (FEAT.248's one road,
	# one paving moved four); gone by the outdated-tests rule. The rule: earth where the words say nothing, paved where they pave.
	check(int(bree.get("earth", 0)) > 0 and int(bree.get("paved", 0)) + int(bree.get("cobbles", 0)) > 0,
		"Bree's streets are earth but where their words pave them: %s" % [bree])
	# The count of streets laid outside Bree (a snapshot of the map, red whenever a reading or a village rule changes one) is gone
	# (FIX.440, the outdated-tests rule); the rooms below are checked by their words, one by one.
	for id: String in ["11549", "11563", "14427", "21424"]:
		check(str(result.overlay.resolve(map, id).get("street_floor", "")) == "broken", "%s %s is broken paving by its words" % [id, map.rooms[id].get("name", "")])
	for id: String in ["14414", "21423"]:
		check(str(result.overlay.resolve(map, id).get("street_floor", "")) == "earth", "%s %s is earth by its words" % [id, map.rooms[id].get("name", "")])
	for id: String in ["1608", "1879"]:
		check(str(result.overlay.resolve(map, id).get("street_floor", "")) == "sand", "%s %s is gravel (sand) by its words" % [id, map.rooms[id].get("name", "")])


func entry(materials: Dictionary) -> Dictionary:
	return {"materials": materials}

func check_rooms() -> void:
	var map := MapCatalogue.new()
	# A row of buildings with no ways between them, so every side between two is a wall both build.
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "3", Vector3i(3, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "4", Vector3i(5, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "5", Vector3i(7, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "6", Vector3i(9, 0, 0), "CAVERN")
	LayoutOrder.add_room(map, "9", Vector3i(11, 0, 0), "INDOORS")
	# The Elves' paved floors (TODO FEAT.3): flags take the elven paving picture, planks stay planks.
	LayoutOrder.add_room(map, "40", Vector3i(13, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "41", Vector3i(15, 0, 0), "INDOORS")
	# The culture and the region.
	LayoutOrder.add_room(map, "20", Vector3i(0, 4, 0), "TUNNEL", {}, {"area": "Deep Delvings"})
	LayoutOrder.add_room(map, "21", Vector3i(2, 4, 0), "TUNNEL", {}, {"area": "Deep Delvings"})
	LayoutOrder.add_room(map, "22", Vector3i(4, 4, 0), "TUNNEL", {}, {"area": "Deep Delvings"})
	LayoutOrder.add_room(map, "23", Vector3i(6, 4, 0), "TUNNEL", {}, {"area": "Deep Delvings"})
	# Walls the words say nobody cut (FIX.476): a mine of clay a place reading made hewn, the same said hewn, orcs' living rock.
	LayoutOrder.add_room(map, "24", Vector3i(8, 4, 0), "CAVERN", {}, {"description": "The walls of this cave are a reddish hardened clay."})
	LayoutOrder.add_room(map, "25", Vector3i(10, 4, 0), "CAVERN", {}, {"description": "Its walls were hewn from the hardened clay."})
	LayoutOrder.add_room(map, "26", Vector3i(12, 4, 0), "TUNNEL", {}, {"description": "The uneven walls drip with water."})
	# Rugs: carpeting the words' rules (rug-desc) do not read as a rug, and a rug they do.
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
	# Who built each room: the people step's record (bake/folk.py; made up here from the readings above, O1): the kits read it.
	var rooms: Dictionary = {"26": ["orc", "room reading"], "40": ["elven", "room reading"], "41": ["elven", "room reading"]}
	for id: String in ["21", "22", "23", "24", "25"]:
		rooms[id] = ["dwarven", "room reading"]
	PlacePeople.use_record({"rooms": rooms})

	check(str(overlay.resolve(map, "20").get("masonry", "")) == "natural", "A room of the warrens with nothing said is the region's natural rock")
	check(str(overlay.resolve(map, "21").get("masonry", "")) == "worked", "A dwarven room there is worked: the culture beats the region")
	check(str(overlay.resolve(map, "22").get("masonry", "")) == "natural", "Its walls said to be living rock beat the culture")
	check(str(overlay.resolve(map, "23").get("masonry", "")) == "natural", "A hand's masonry beats the culture")
	check(str(overlay.resolve(map, "3").get("masonry", "")) == "worked", "Rough stone keeps the worked family")
	for id: String in ["24", "26"]:
		var said: Dictionary = overlay.resolve(map, id)
		check(not said.has("wall_kit") and not bool(said.get("hewn", false)) and str(said.get("masonry", "")) == "natural",
			"%s: walls its words say nobody cut beat a hewn masonry and the culture: no kit (%s)" % [id, said.get("wall_kit", "")])
	check(str(overlay.resolve(map, "25").get("wall_kit", "")) == "dwarven_cut", "Earth walls said hewn keep their cut kit")

	check(overlay.room_items(map, "9", false).is_empty(), "An unlisted room has no rug")

	var views: Dictionary = {}
	for id: String in ["1", "2", "3", "4", "5", "6", "9", "40", "41"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		views[id] = view
	# The unlisted room, as built, before anything is dressed: its walls' meshes and materials.
	var before: Array = wall_state(views["9"])
	var rooms_before: String = seed_floors("rooms", {"1": "rushes", "3": "planks", "4": "earth", "41": "planks"})   # the bake's record of what these rooms' words state
	for id: String in views:
		RoomMaterials.dress(views[id], map, overlay)

	# The walls' faces (wooden, rough, earth, tinted pieces on each side) are no longer checked here: since the sides block
	# (1be8ba376, OLD_NO_BAKE gone) a made-up map below SideBake.BAKED_MIN_ROOMS draws no walls, by design; the bake decides a side's
	# pieces (side_pieces.bin), as doors_smoke's fix (21a91d483) did for the doors.
	check(floor_kind(views["1"]) == 3, "Rushes tint the timber room's floor: floor_kind %d" % floor_kind(views["1"]))
	check(floor_kind(views["3"]) == 1, "Planks are the rough-stone room's floor: floor_kind %d" % floor_kind(views["3"]))
	check(floor_kind(views["4"]) == 2, "Earth is the earth room's floor: floor_kind %d" % floor_kind(views["4"]))
	check(floor_kind(views["6"]) == 0, "A room the bake recorded no floor for keeps its terrain's: floor_kind %d" % floor_kind(views["6"]))
	check(floor_kind(views["9"]) == 0 and floor_kind(views["2"]) == 0, "An unlisted room's floor is today's")
	OS.set_environment(BakeFolder.WORLD_FINE_ENV, rooms_before)
	check(wall_state(views["9"]) == before, "The unlisted room stands exactly as built")
	check(culture_floor(views["40"]) and not culture_floor(views["41"]) and not culture_floor(views["9"]) and not culture_floor(views["1"]),
		"An elven room's flags are the elven paving; its planks, and every room not the Elves', keep their floor")
	for view: MapRoomView in views.values():
		view.queue_free()

func culture_floor(view: MapRoomView) -> bool:
	var surface: MeshInstance3D = view.get_node_or_null(RoomMaterials.FLOOR_NODE) as MeshInstance3D
	if surface == null or not surface.material_override is ShaderMaterial:
		return false
	var material: ShaderMaterial = surface.material_override as ShaderMaterial
	return material.get_shader_parameter("culture_floor") == CultureFloors.look_of("elven") and material.get_shader_parameter("culture_floor_picture") is Texture2D

func floor_kind(view: MapRoomView) -> int:
	var surface: MeshInstance3D = view.get_node_or_null(RoomMaterials.FLOOR_NODE) as MeshInstance3D
	if surface == null or not surface.material_override is ShaderMaterial:
		return -1
	var kind: Variant = (surface.material_override as ShaderMaterial).get_shader_parameter("floor_kind")
	return int(kind) if kind != null else 0

## Every wall piece's mesh and material, in order.
func wall_state(view: MapRoomView) -> Array:
	var state: Array = []
	for group: Node3D in view.wall_groups:
		for node: Node in group.find_children("*", "MeshInstance3D", true, false):
			state.append([(node as MeshInstance3D).mesh, (node as MeshInstance3D).material_override])
	return state
