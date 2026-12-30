# tier: fast
extends "res://tests/test_support.gd"

# Wall kits (TODO FEAT.3; WallKitRule, CaveKit.mesh()'s `kit`, MapOverlay.resolve()'s `wall_kit`, RoomMaterials): the
# look of a built wall apart from its structure. `masonry` stays natural or worked; a room wears a wall kit beside it,
# a named set of pieces (the Meshy dwarven and elven walls) that stands in for its base family's and falls back to
# them piece by piece. On made-up rooms (no map):
#
# - the rule's table: who built the room (PlacePeople, the people step's record: a made-up one here), its state, its masonry,
#   whether it is roofed and its wall look give the kit; natural rock never takes one, nor timber, rough stone or earth;
# - the registry: every kit's folder and every file it names is there, its base is a family, and the kits are told
#   from the families;
# - the lookup: a kit's piece where it has one, the base family's where it has not, and a kit asked of another family
#   gives that family's; piece_of(), kit_of() and family_of() know a kit's piece;
# - the schema: a region's `culture` is validated, "defiled" is a state, and the shipped regions and layer are valid;
# - resolve(): `wall_kit` beside an unchanged `masonry` -- a dwarven region's hall, a defiled one, a cave there
#   (natural: none), an elven street, an elven house (roofed), a Man's house in the elven town (its own culture wins),
#   an elven hut of timber (its look wins);
# - the rooms: each face of a wall in the kit of the room it looks into, in the kit's own colours; the carved elven
#   face yields to the house wall where the room behind the wall is roofed; both rooms' copies of a shared wall agree;
#   the doorway is the side's kit's, with no dungeon leaf where the kit has its own doors and the dungeon leaf in the
#   kit's own opening where it has not; a post stands at the ends of a side whose kit has one; a Man's street and an
#   unlisted room are exactly as before;
# - the elven street lamp stands for the `lamp` prop in an elven place only.
#
# Not checked here: a room the map calls CITY that the sky rule finds roofed (a shop of the Grey Havens) wearing the
# roofed kit (MapRoomView.walls_roofed reads RoomSky; seen in the captures of 2026-10-06).
#
#   ./run.sh --headless --script tests/wall_kits_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

const CURTAIN_MODULES: Dictionary[String, Vector3] = {
	"grey-castle": Vector3(5.4, 6.0, 3.1),
	"numenorean-ashlar": Vector3(4.24, 4.5, 1.28),
}
const GATE_MODULES: Dictionary[String, Vector3] = {
	"tharbad_town": Vector3(4.0, 4.15, 0.6),
	"cut_rock": Vector3(4.4, 4.15, 1.37),
	"dwarven_great_gate": Vector3(4.4, 4.15, 1.4),
	"tharbad_house": Vector3(4.0, 4.15, 0.6),
	"bree_house": Vector3(4.2, 4.15, 1.28),
	"bree_blind": Vector3(4.2, 4.15, 1.28),
	"fornost_house": Vector3(4.4, 4.15, 1.42),
	"fornost_blind": Vector3(4.4, 4.15, 1.42),
	"fornost_mended": Vector3(4.4, 4.15, 1.42),
	"fornost_ruined": Vector3(4.4, 4.15, 1.42),
	"bree_board": Vector3(4.2, 4.15, 1.28),
	"tall_board_opening": Vector3(4.2, 6.6, 1.28),
	"bree_board_blind": Vector3(4.2, 4.15, 1.28),
	"bree_stone": Vector3(4.2, 4.15, 1.28),
	"bree_stone_blind": Vector3(4.2, 4.15, 1.28),
	"bree_footed": Vector3(4.2, 4.15, 1.28),
	"bree_brick": Vector3(4.2, 4.15, 1.28),
	"finish_blue_plaster": Vector3(4.2, 4.15, 1.28),
	"finish_blue_plaster_inside": Vector3(4.2, 4.15, 1.28),
	"finish_yellow_plaster": Vector3(4.2, 4.15, 1.28),
	"finish_green_plaster": Vector3(4.2, 4.15, 1.28),
	"finish_green_plaster_inside": Vector3(4.2, 4.15, 1.28),
	"finish_red_plaster": Vector3(4.2, 4.15, 1.28),
	"finish_blue_board": Vector3(4.2, 4.15, 1.28),
	"finish_yellow_board": Vector3(4.2, 4.15, 1.28),
	"finish_green_board": Vector3(4.2, 4.15, 1.28),
	"finish_pale_wood": Vector3(4.2, 4.15, 1.28),
	"finish_pale_wood_blind": Vector3(4.2, 4.15, 1.28),
	"finish_hedge_board": Vector3(4.2, 4.15, 1.28),
	"finish_ochre_board": Vector3(4.2, 4.15, 1.28),
	"finish_grimy_board": Vector3(4.2, 4.15, 1.28),
	"finish_gapped_board": Vector3(4.2, 4.15, 1.28),
	"finish_stall": Vector3(4.2, 4.15, 1.28),
	"finish_log_post": Vector3(4.2, 4.15, 1.28),
	"finish_wool": Vector3(4.2, 4.15, 1.28),
	"finish_drape": Vector3(4.2, 4.15, 1.28),
	"finish_drape_inside": Vector3(4.2, 4.15, 1.28),
	"finish_mahogany": Vector3(4.2, 4.15, 1.28),
	"finish_mahogany_inside": Vector3(4.2, 4.15, 1.28),
	"finish_sooty_brick": Vector3(4.2, 4.15, 1.28),
	"finish_silver_stone": Vector3(4.2, 4.15, 1.28),
	"finish_oak_panel": Vector3(4.2, 4.15, 1.28),
	"finish_rust_tube": Vector3(4.2, 4.15, 1.34),
	"finish_mould": Vector3(4.2, 4.15, 1.214),
	"finish_smooth_rock": Vector3(4.2, 4.15, 1.178),
	"finish_black_rock": Vector3(4.2, 4.15, 1.178),
	"finish_old_brick": Vector3(4.2, 4.145, 1.296),
	"finish_mossy_brick": Vector3(4.2, 4.145, 1.33),
}

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_rule()
	check_registry()
	check_schema()
	check_resolve()
	check_outer_faces()
	check_pillar_parts()
	check_cut_rock()
	check_even_fronts()
	check_ruin_courses()
	check_courses()
	if not WallKits.available("worked") or not WallKits.available("natural"):
		print("Wall kits smoke: the cave or dungeon kit is not installed; the pieces and rooms were not checked")
	else:
		CaveKit.loaded("low_wall_run/first", WallKits.kit_path(str(WallKits.variants_of("dwarven_ruined", "gate")[0]))); check_lookup()	# another builder's key first, as in a shared Godot
	PlacePeople.reset()
	print("Wall kits smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## kit_for(): culture, state, masonry, roofed, look -> kit.
func check_rule() -> void:
	for row: Array in [
		# culture, state, masonry, roofed, look, kit
		["dwarven", "", "worked", true, "", "dwarven"],
		["dwarven", "", "worked", false, "", "dwarven"],
		["dwarven", "ruined", "worked", true, "", "dwarven_ruined"],
		["dwarven", "abandoned", "worked", true, "", "dwarven_ruined"],
		["dwarven", "neglected", "worked", false, "", "dwarven_ruined"],
		["dwarven", "worn", "worked", true, "", "dwarven"],
		["dwarven", "forgotten", "worked", true, "", "dwarven"],
		["dwarven", "ruined", "natural", true, "", ""],
		["dwarven", "defiled", "worked", true, "", "dwarven_defiled"],
		["dwarven", "defiled", "natural", true, "", ""],
		["dwarven", "", "natural", true, "", ""],
		["dwarven", "", "worked", true, MaterialRule.ROUGH, ""],
		["elven", "", "worked", false, "", "elven"],
		["elven", "", "worked", true, "", "elven_house"],
		["elven", "defiled", "worked", false, "", "elven"],
		# A ruin takes its kit's ruined variant (FEAT.318 step 2, de69b11b4 and 41feb546f; the row "elven ruined roofed -> elven_house" of
		# the design before them removed by FIX.587): the elven street's and house's, the Numenorean street's and house's (FIX.793 S2a: a roofed Numenorean room wears its own kit), the Men's.
		["elven", "ruined", "worked", false, "", "elven_ruined"],
		["elven", "ruined", "worked", true, "", "elven_house_ruined"],
		["numenorean", "ruined", "worked", false, "", "numenorean_ruined"], ["numenorean", "ruined", "worked", true, "", "numenorean_ruined"],
		["mannish", "ruined", "worked", false, "", "mannish_ruined"], ["mannish", "worn", "worked", false, "", "mannish"],
		["elven", "", "natural", false, "", ""],
		["elven", "", "worked", false, MaterialRule.TIMBER, ""],
		["elven", "", "worked", true, MaterialRule.EARTH, ""],
		["silvan", "", "worked", false, "", ""],
		["numenorean", "", "worked", false, "", "numenorean"], ["numenorean", "", "worked", true, "", "numenorean"],
		["mannish", "", "worked", false, "", "mannish"], ["mannish", "", "worked", true, "", "mannish"], ["dunlending", "", "worked", false, "", "mannish"],
		["mannish", "", "worked", false, MaterialRule.TIMBER, ""], ["hobbit", "", "worked", false, "", ""],
		["orcish", "defiled", "worked", true, "", ""],
		# The orcs' hacked tunnel stands in for natural rock, and for worked stone only where the words say hewn rock;
		# rock nobody cut (living rock) keeps the cave's own.
		["orcish", "", "natural", true, "", "orcish"],
		["orcish", "neglected", "natural", false, "", "orcish"],
		["orcish", "", "natural", true, MaterialRule.TIMBER, ""],
		["trollish", "", "natural", true, "", ""],
		["", "defiled", "worked", true, "", ""],
		["", "", "worked", false, "", ""],
	]:
		var kit: String = WallKitRule.kit_for(row[0], row[1], row[2], row[3], row[4])
		check(kit == row[5], "kit_for(%s) is \"%s\", wanted \"%s\"" % [row.slice(0, 5), kit, row[5]])
	for culture: String in OverlaySchema.MATERIAL_CULTURES:
		for state: String in OverlaySchema.MATERIAL_STATES + [""]:
			for roofed: bool in [false, true]:
				for masonry: String in ["natural", "worked"]:
					for walls: String in ["", "hewn_rock", "living_rock", "dressed_stone"]:
						var kit: String = WallKitRule.kit_for(culture, state, masonry, roofed, "", walls)
						check(kit.is_empty() or (WallKits.has(kit) and WallKits.base(kit) == masonry),
							"kit_for() gives none or a registered kit of the room's masonry: %s (%s, %s, %s, %s)" % [kit, culture, state, masonry, walls])
						check(masonry != "natural" or kit.is_empty() or (culture == "orcish" and walls != "living_rock"),
							"Natural rock takes only the orcs' kit, and not where it is living rock: %s (%s, %s)" % [kit, culture, walls])
	check(WallKitRule.kit_for("orcish", "", "worked", true, "", "hewn_rock") == "orcish_hewn" and WallKitRule.kit_for("orcish", "", "worked", true, "", "dressed_stone").is_empty()
		and WallKitRule.kit_for("orcish", "", "natural", true, "", "living_rock").is_empty() and WallKitRule.kit_for("orcish", "", "natural", true, "", "hewn_rock") == "orcish"
		and WallKitRule.kit_for("dwarven", "", "natural", true, "", "hewn_rock").is_empty(),
		"Orcs' worked stone takes the hacked pieces only where its walls are said to be hewn rock; living rock none")
	check(WallKitRule.roofed("INDOORS", {}) and WallKitRule.roofed("TUNNEL", {}) and not WallKitRule.roofed("CITY", {})
		and not WallKitRule.roofed("FIELD", {}), "Indoors and caves are roofed, a street and a field are not")
	check(WallKitRule.roofed("CITY", {"sky": "underground"}) and WallKitRule.roofed("CITY", {"sky": "roofed"})
		and not WallKitRule.roofed("INDOORS", {"sky": "open"}) and WallKitRule.roofed("CITY", {"building": true}),
		"A stated sky or building says whether a room is roofed")
	# A face, and what belongs to both rooms of a side.
	check(WallKits.face_kit("elven", false) == "elven" and WallKits.face_kit("elven", true) == "elven_house",
		"The carved elven face yields to the house wall where the room behind the wall is roofed")
	check(WallKits.face_kit("dwarven", true) == "dwarven" and WallKits.face_kit("", true).is_empty(), "Other faces keep their kit")
	for pair: Array in [["elven", false, "", false, "elven"], ["elven", false, "", true, "elven_house"],
			["elven", false, "elven_house", true, "elven_house"], ["dwarven", true, "dwarven_defiled", true, "dwarven"],
			["", false, "", true, ""], ["dwarven", true, "", false, "dwarven"]]:
		var one: String = WallKits.side_kit(pair[0], pair[1], pair[2], pair[3])
		var other: String = WallKits.side_kit(pair[2], pair[3], pair[0], pair[1])
		check(one == pair[4] and other == one, "side_kit(%s) is \"%s\" from one room and \"%s\" from the other, wanted \"%s\"" % [
			pair.slice(0, 4), one, other, pair[4]])
	# FIX.793 S2a: a roofed room with no walls of its own wears its builders' indoor wall; the dungeon kit ("") only where its place states it.
	check(WallKitRule.built_of("hobbit", true) == (["", "timber"] as Array[String]) and WallKitRule.built_of("", true) == ([WallKits.under_roof(
		WallKitRule.INDOOR_KIT), ""] as Array[String]) and not WallKitRule.built_of("numenorean", true)[0].is_empty(),
		"An unsaid indoor wall is its builders' (timber for hobbits), else the mannish kit; never the dungeon kit")
	# FIX.793 S2b: the same under the open sky, the kit unroofed.
	check(WallKitRule.built_of("silvan", false) == (["", "timber"] as Array[String]) and WallKitRule.built_of("", false) == ([WallKitRule.INDOOR_KIT, ""]
		as Array[String]), "An unsaid open-air wall is its builders' too (timber for silvan elves), else the mannish kit unroofed")
	check(WallKitRule.built_of("numenorean", true, "dungeon") == (["", ""] as Array[String]), "A place stated a dungeon keeps the dungeon kit")
	check(WallKitRule.built_of("orcish", false) == (["", "timber"] as Array[String]) and WallKitRule.built_of("orcish", true, "", true)
		== ([WallKits.under_roof("orcish_hewn"), ""] as Array[String]) and not WallKitRule.built_of("orcish", true, "", false, true)[0].is_empty(),
		"An orc room that names no stuff is timber above the ground and cut rock under it; stone the words state stays stone")
	check(OverlaySchema.space_error({"walls": "dungeon"}).is_empty() and not OverlaySchema.space_error({"walls": "cellarish"}).is_empty(),
		"A space's walls are a field of a closed vocabulary")

func check_registry() -> void:
	for family: String in WallKits.packs():
		for piece: String in CaveKit.PIECES:
			var fallback: String = CaveKit.path_of(piece, family)
			check(fallback.begins_with("res://assets/house_parts/") and ResourceLoader.exists(fallback),
				"%s has an installed house part for %s: %s" % [family, piece, fallback])
	for piece: String in ["arch", "cave_overhang"]:
		var model: String = NatureKit.path_of(piece)
		check(model.begins_with("res://assets/house_parts/") and ResourceLoader.exists(model), "%s uses an installed house part: %s" % [piece, model])
		var mesh: Mesh = NatureMeshes.mesh(piece)
		check(mesh != null and Palette.detail_of(mesh.surface_get_material(0) as StandardMaterial3D) == Palette.DETAIL_ROCK, "%s keeps the rock grain" % piece)
	for wanted: String in ["dwarven", "dwarven_ruined", "dwarven_defiled", "elven", "elven_house"]:
		check(WallKits.has(wanted), "The kit %s is registered" % wanted)
	for kit: String in WallKits.kits():
		var entry: Dictionary = WallKits.row(kit)
		check(not WallKits.packs().has(kit) and not kit in OverlaySchema.MASONRY, "%s is a kit, not a masonry" % kit)
		check(WallKits.packs().has(WallKits.base(kit)), "%s stands in for a family: %s" % [kit, WallKits.base(kit)])
		check(DirAccess.dir_exists_absolute("res://assets/wallkits/" + str(entry.get("dir", ""))), "%s has its folder" % kit)
		check(str(entry.get("leaf", "")) in ["base", "stone", "none"], "%s says what leaf hangs in its doorway" % kit)
		check(WallKits.hangs_leaf(kit) or WallKits.has_piece(kit, "gate_open"), "%s shows an open door: a leaf, or its doorway standing open" % kit)
		var own: int = 0
		for piece: String in entry["files"]:
			check(CaveKit.PIECES.has(piece), "%s names a piece the room code asks for: %s" % [kit, piece])
			var path: String = WallKits.path_of(kit, piece)
			check(ResourceLoader.exists(path), "%s's %s is there: %s" % [kit, piece, path])
			if str(entry["files"][piece]).begins_with(str(entry["dir"]) + "/") or str(entry["files"][piece]).begins_with("../house_parts/"):
				own += 1
		check(own > 0 or kit in GemSchema.CURTAIN_KITS, "%s has pieces of its own, in its folder or among the house parts" % kit)
		check(WallKits.has_piece(kit, "wall") and WallKits.has_piece(kit, "wall_half") and WallKits.has_piece(kit, "wall_detail"),
			"%s has the three wall pieces, so no face of a run is the base's" % kit)
		check(WallKits.path_of(kit, "unknown").is_empty() and not WallKits.has_piece(kit, "unknown"), "and names no piece it has not")
		check(WallKits.has_piece(kit, "gate_rock") == (entry["files"] as Dictionary).has("gate_rock"), "%s reports rock mouths from its files" % kit)
		var instead: String = str(entry.get("beside_roof", ""))
		check(instead.is_empty() or (WallKits.has(instead) and WallKits.base(instead) == WallKits.base(kit)),
			"%s yields beside a roof to a kit of its base" % kit)
	for culture: String in WallKitRule.CULTURE_KITS:
		check(culture in OverlaySchema.MATERIAL_CULTURES and WallKits.has(WallKitRule.CULTURE_KITS[culture]), "A culture's kit is a kit: %s" % culture)
	for state: String in WallKitRule.STATE_KITS:
		check(state in OverlaySchema.MATERIAL_STATES, "A state that turns a kit is a state of the readings: %s" % state)
	check(not WallKits.has("") and not WallKits.has("worked") and WallKits.base("").is_empty() and not WallKits.own_colour("")
		and WallKits.hangs_leaf(""), "No kit is no kit: the family's own pieces, colours and leaf")
	check_variants()
	check_mannish_kit()
	# No folder holds a copy of the dungeon kit: only the kits' own files.
	for kit: String in WallKits.kits():
		var named: Dictionary = {}
		for other: String in WallKits.kits():
			for piece: String in WallKits.row(other)["files"]:
				named[str(WallKits.row(other)["files"][piece]) + ".glb"] = true
			# A kit's own door leaf (WallKits.leaf_of()) is one of its models too.
			var own_leaf: WallKits.Leaf = WallKits.leaf_of(other)
			if own_leaf != null:
				named[own_leaf.path.trim_prefix("res://assets/wallkits/")] = true
			for entry_leaf: Variant in WallKits.row(other).get("named_leaves", []):
				var named_leaf: WallKits.Leaf = WallKits.leaf_from(entry_leaf)
				if named_leaf != null:
					named[named_leaf.path.trim_prefix("res://assets/wallkits/")] = true
			for varied_piece: String in WallKits.row(other).get("variants", {}):
				for varied_file: Variant in WallKits.variants_of(other, varied_piece):
					named[str(varied_file) + ".glb"] = true
			# And its pillar in three parts, of each of its pillars where it has several.
			for parts: Variant in [WallKits.row(other).get("pillar_parts", {})] + (WallKits.row(other).get("pillar_parts_of", {}) as Dictionary).values():
				for part: Variant in (parts as Dictionary).values():
					named[str(part) + ".glb"] = true
			for course: Variant in (WallKits.row(other).get("course", {}) as Dictionary).values():
				named[str(course) + ".glb"] = true
			for kept: Variant in WallKits.row(other).get("kept", []):
				named[str(kept) + ".glb"] = true
		var folder: String = str(WallKits.row(kit)["dir"])
		for file: String in DirAccess.get_files_at("res://assets/wallkits/" + folder):
			if file.ends_with(".glb"):
				check(named.has(folder + "/" + file), "Every model in a kit's folder is a piece a kit names: %s/%s" % [folder, file])

func check_schema() -> void:
	check(OverlaySchema.patch_error({"culture": "elven"}).is_empty() and OverlaySchema.patch_error({"culture": "dwarven"}).is_empty(),
		"A region's culture is a field")
	check(not OverlaySchema.patch_error({"culture": "martian"}).is_empty() and not OverlaySchema.patch_error({"culture": 3}).is_empty(),
		"and one outside the vocabulary is refused")
	check("defiled" in OverlaySchema.MATERIAL_STATES, "Defiled is a state of the readings")
	# `hewn` is a layer's word for rock cut by hand; MapOverlay.resolve() gives the walls natural or worked, the two
	# families the kits are built on (tests/readings_places_smoke.gd, check_hewn()).
	check(OverlaySchema.MASONRY == (["natural", "worked", "hewn"] as Array[String]) and WallKits.packs().keys() == ["natural", "worked"],
		"Masonry is natural, worked or hewn, on two families of pieces: %s, %s" % [OverlaySchema.MASONRY, WallKits.packs().keys()])
	var regions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/regions.json"))
	for region: String in regions["regions"]:
		var said: String = str((regions["regions"][region] as Dictionary).get("culture", ""))
		check(not OverlaySchema.MASONRY.has(said) and (said.is_empty() or said in OverlaySchema.MATERIAL_CULTURES), "The region %s names a culture of the vocabulary" % region)
	var towns: Dictionary = {}
	for area: String in regions["areas"]:
		var said: String = str((regions["areas"][area] as Dictionary).get("culture", ""))
		if not said.is_empty():
			towns[area] = said
		check(OverlaySchema.patch_error(regions["areas"][area]).is_empty(), "The area %s is valid" % area)
	# A rule, not today's list (FIX.559: an exact dictionary went red when the Blue Mountains became dwarven, rightly).
	check(towns.get("the Grey Havens", "") == "elven" and towns.get("the Lhun Valley", "") != "elven" and towns.get("the Tower Hills", "") != "elven",
		"and of the Grey Havens' region only the Havens' own area is elven, not the Lhun Valley or the Tower Hills: %s" % [towns])

func build_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "INDOORS", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "INDOORS", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "3", Vector3i(3, 0, 0), "CAVERN", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "4", Vector3i(5, 0, 0), "INDOORS", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "5", Vector3i(7, 0, 0), "INDOORS", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "10", Vector3i(0, 4, 0), "CITY", {}, {"area": "Havens"})
	LayoutOrder.add_room(map, "11", Vector3i(1, 4, 0), "INDOORS", {}, {"area": "Havens"})
	LayoutOrder.add_room(map, "12", Vector3i(-1, 4, 0), "CITY", {}, {"area": "Havens"})
	LayoutOrder.add_room(map, "13", Vector3i(3, 4, 0), "INDOORS", {}, {"area": "Havens"})
	LayoutOrder.add_room(map, "14", Vector3i(5, 4, 0), "INDOORS", {}, {"area": "Havens"})
	LayoutOrder.add_room(map, "15", Vector3i(7, 4, 0), "CITY", {}, {"area": "Havens"})
	LayoutOrder.add_room(map, "20", Vector3i(0, 8, 0), "CITY", {}, {"area": "Bree"})
	LayoutOrder.add_room(map, "21", Vector3i(1, 8, 0), "INDOORS", {}, {"area": "Bree"})
	LayoutOrder.add_room(map, "22", Vector3i(3, 8, 0), "CITY", {}, {"area": "Bree"})
	LayoutOrder.add_room(map, "40", Vector3i(0, 12, 0), "CITY", {}, {"area": "Town by the Sea"})
	LayoutOrder.add_room(map, "41", Vector3i(3, 12, 0), "CITY", {}, {"area": "Valley"})
	LayoutOrder.add_room(map, "16", Vector3i(0, 6, 0), "CITY", {}, {"area": "Havens"})
	LayoutOrder.add_room(map, "17", Vector3i(1, 6, 0), "INDOORS", {}, {"area": "Havens"})
	LayoutOrder.add_room(map, "23", Vector3i(0, 10, 0), "CITY", {}, {"area": "Bree"})
	LayoutOrder.add_room(map, "24", Vector3i(1, 10, 0), "INDOORS", {}, {"area": "Bree"})
	for pair: Array in [["16", "17"], ["23", "24"]]:
		map.room_table.set_exit(pair[0], "east", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [pair[1]]})
		map.room_table.set_exit(pair[1], "west", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [pair[0]]})
	door(map, "10", "west", "12")
	door(map, "12", "east", "10")
	door(map, "1", "east", "2")
	door(map, "2", "west", "1")
	door(map, "20", "east", "21")
	door(map, "21", "west", "20")
	return map

func door(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "door", "outgoing": [target]})

func build_overlay() -> MapOverlay:
	var overlay: MapOverlay = RoomLook.adopt(LayoutOrder.empty_overlay())
	overlay.data["regions"]["delving"] = {"culture": "dwarven", "masonry": "worked", "sky": "underground"}
	overlay.data["regions"]["havens"] = {"culture": "elven"}
	overlay.data["regions"]["eriador"] = {}
	overlay.data["areas"]["Delving"] = {"region": "delving"}
	overlay.data["areas"]["Havens"] = {"region": "havens"}
	overlay.data["areas"]["Bree"] = {"region": "eriador"}
	overlay.data["regions"]["coast"] = {}
	overlay.data["areas"]["Town by the Sea"] = {"region": "coast", "culture": "elven"}
	overlay.data["areas"]["Valley"] = {"region": "coast"}
	overlay.set_room_entry("2", {"materials": {"culture": "dwarven", "state": "defiled"}})
	overlay.set_room_entry("3", {"materials": {"walls": "living_rock", "family": "natural"}})
	overlay.set_room_entry("5", {"materials": {"state": "ruined"}})
	overlay.set_room_entry("4", {"materials": {"walls": "rough_stone", "family": "worked"}})
	overlay.set_room_entry("13", {"materials": {"culture": "mannish"}})
	overlay.set_room_entry("14", {"materials": {"walls": "timber"}})
	overlay.set_room_entry("15", {"props": ["lamp"]})
	overlay.set_room_entry("22", {"props": ["lamp"]})
	var rooms: Dictionary = {"2": ["dwarven", "room reading"], "13": ["mannish", "room reading"], "40": ["elven", "area"]}
	for id: String in ["1", "3", "4", "5"]:
		rooms[id] = ["dwarven", "region"]
	for id: String in ["10", "11", "12", "14", "15", "16", "17"]:
		rooms[id] = ["elven", "region"]
	PlacePeople.use_record({"rooms": rooms})
	return overlay

## A mark is for the room it looks into (the user, 2026-10-08: "the walls have sauron eyes on both sides, even if the
## wall is facing outside (cave side)"): no marked piece carries its mark on its back, every face of its back is drawn
## from one texel; a town's wall is the town's from outside. Which face of a side wears which kit is the bake's since the
## sides block (2026-11-11: the game draws no side), checked by the side bake's own tests, not here.
func check_outer_faces() -> void:
	check(WallKits.outside_kit("elven") == "elven" and WallKits.outside_kit("mannish") == "mannish" and not WallKits.bare_outside("dwarven"),
		"A town's wall is the town's from outside too")
	# The backs: one texel.
	for file: String in ["orcish/wall", "orcish/wall-half", "orcish/wall-eye", "orcish/wall-shored", "dwarven_defiled/wall", "dwarven_defiled/wall-half",
			"dwarven_defiled/wall-niche", "dwarven_defiled/wall-chains"]:
		# Read from the file, not through CaveKit: its cache would take this for the piece's owner.
		var scene: Node = (load(WallKits.kit_path(file)) as PackedScene).instantiate()
		var mesh: Mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
		var arrays: Array = mesh.surface_get_arrays(0)
		var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var texels: Dictionary = {}
		var backs: int = 0
		for at: int in range(0, indices.size(), 3):
			var a: Vector3 = places[indices[at]]
			var normal: Vector3 = (places[indices[at + 2]] - a).cross(places[indices[at + 1]] - a).normalized()
			# The back looks along +z; well within it (a face at the edge of the tool's 60 degrees may fall either way).
			if normal.z > 0.9:
				backs += 1
				for corner: int in range(3):
					texels[uvs[indices[at + corner]].snapped(Vector2.ONE * 0.001)] = true
		check(backs > 20 and texels.size() == 1, "%s's back is bare: %d faces from %d texels" % [file, backs, texels.size()])

## A pillar in three parts (2026-10-09): every kit that has one has all three files; the foot and the head keep their
## size whatever the height and the shaft is stood on itself, each copy stretched by a third at the most; the stack
## fills the height exactly; under a ceiling lower than foot and head, the two squeezed and no shaft.
func check_pillar_parts() -> void:
	var with_parts: int = 0
	for kit: String in WallKits.kits():
		var paths: PackedStringArray = WallKits.pillar_parts(kit)
		if paths.is_empty():
			continue
		with_parts += 1
		var parts: Array[Mesh] = CaveKit.pillar_parts(kit)
		check(parts.size() == 3, "%s's pillar has its foot, shaft and head installed: %s" % [kit, paths])
		if parts.size() != 3:
			continue
		check(CaveKit.kit_of(parts[0]) in WallKits.kits() and CaveKit.piece_of(parts[1]) == "pillar_shaft", "and they are told as the kit's")
		var foot: float = parts[0].get_aabb().end.y
		var head: float = parts[2].get_aabb().end.y
		var shaft: float = parts[1].get_aabb().end.y
		check(absf(parts[1].get_aabb().position.y) < 0.02 and absf(parts[2].get_aabb().position.y) < 0.02 and shaft > 0.2, "%s's shaft and head stand on y = 0" % kit)
		for height: float in [4.2, 6.0, 8.0, 11.6, 17.0]:
			var stack: Array = CaveKit.pillar_stack(parts, height)
			if height < foot + head + 0.05:
				continue
			var at: float = 0.0
			var sound: bool = stack.size() >= 3 and stack[0][0] == parts[0] and is_equal_approx(float(stack[0][2]), 1.0) \
				and stack[-1][0] == parts[2] and is_equal_approx(float(stack[-1][2]), 1.0)
			for piece: Array in stack:
				sound = sound and absf(float(piece[1]) - at) < 0.001 and float(piece[2]) > 0.66 and float(piece[2]) < 1.51
				at += (piece[0] as Mesh).get_aabb().end.y * float(piece[2])
			check(sound and absf(at - height) < 0.001, "%s's pillar stood %.1f tall: foot and head as cut, %d shafts, no piece stretched by half: %.3f" % [kit, height, stack.size() - 2, at])
		var low: Array = CaveKit.pillar_stack(parts, (foot + head) * 0.8)
		check(low.size() == 2 and is_equal_approx(float(low[0][2]), 0.8), "%s's pillar under a low ceiling is its foot and head squeezed" % kit)
	check(with_parts >= 3 and not WallKits.pillar_parts("dwarven").is_empty(), "The dwarven kits have their pillar in parts: %d kits" % with_parts)
	check_shaft_joins()
	var chained: int = 0
	for n: int in range(40):
		if WallKits.pillar_parts("dwarven_defiled", "room%d" % n)[0].contains("dwarven_defiled/"):
			chained += 1
	check(chained > 5 and chained < 35, "A defiled hall's pillar in parts is the dwarven one or the chained one, as its one-piece pillar is: %d of 40" % chained)

## Where a shaft stands on itself it meets itself (FIX.216; the user, 2026-10-15, in A Great Hall, 34276: "little sharp
## edges sticking out at the joining"): its outline at its top is its outline at its foot, and no ring of it reaches out
## past them. The dwarven shaft cut on 2026-10-09 (3.02 to 3.59 of the pillar) took in the foot of the capital's flare,
## 0.95 from the axis over a shaft of 0.74: a thin flange at every join. Every set of parts: each kit's, each varied
## one's (`pillar_parts_of`), each look's.
func check_shaft_joins() -> void:
	var sets: Dictionary = {}
	for kit: String in WallKits.kits():
		sets[kit] = WallKits.pillar_parts(kit)
		var varied: Dictionary = WallKits.row(kit).get("pillar_parts_of", {})
		for name: String in varied:
			sets[name] = WallKits.parts_from(varied[name])
	for look: String in WallKits.LOOK_PILLARS:
		sets[look] = WallKits.look_pillar_parts(look)
	var measured: int = 0
	for name: String in sets:
		var paths: PackedStringArray = sets[name]
		if paths.is_empty():
			continue
		var parts: Array[Mesh] = CaveKit.parts_loaded(name, paths)
		var shaft: Mesh = parts[1] if parts.size() == 3 else null
		check(shaft != null, "%s's shaft loads: %s" % [name, paths[1]])
		if shaft == null:
			continue
		var low: float = shaft.get_aabb().position.y
		var high: float = shaft.get_aabb().end.y
		var foot: float = 0.0
		var top: float = 0.0
		var widest: float = 0.0
		for surface: int in range(shaft.get_surface_count()):
			for at: Vector3 in shaft.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var reach: float = Vector2(at.x, at.z).length()
				widest = maxf(widest, reach)
				if at.y - low <= 0.012:
					foot = maxf(foot, reach)
				if high - at.y <= 0.012:
					top = maxf(top, reach)
		measured += 1
		var ends: float = maxf(foot, top)
		check(ends > 0.1 and absf(foot - top) <= 0.06 * ends and widest <= 1.05 * ends,
			"%s's shaft meets itself: %.3f from its axis at its foot, %.3f at its top, %.3f at its widest" % [name, foot, top, widest])
	check(measured >= 6, "Every pillar in parts has its shaft's joins measured: %d" % measured)

func check_ruin_courses() -> void:
	var drawer := SideKitDraw.new()
	for kit: String in ["elven_edhil_ruined", "elven_edhil_hall_ruined", "elven_edhil_blind_ruined"]:
		var files: Array = (WallKits.row(kit)["files"] as Dictionary).values()
		for names: Array in (WallKits.row(kit).get("variants", {}) as Dictionary).values():
			files.append_array(names)
		var coursed: int = 0
		for file: String in files:
			if not file.contains("/rivendell/"):
				continue
			var path: String = WallKits.kit_path(file)
			var material := drawer.material_of(CaveKit.loaded("course/" + path, path), kit + path, [], 0, {"path": path, "own": [1.0, 1.0, 1.0]})
			var kind: int = material.get_shader_parameter("detail_kind")
			check(kind == (Palette.DETAIL_RUIN_ASHLAR if path.get_file().begins_with("ruin-") else Palette.DETAIL_ASHLAR),
				"%s's %s is coursed: %d" % [kit, path.get_file(), kind])
			coursed += 1
		check(coursed > 0, "%s has Rivendell pieces to course" % kit)

func check_even_fronts() -> void:
	var drawer := SideKitDraw.new()
	for kit: String in ["rivendell_house", "rivendell_panel", "havens_house"]:
		for piece: String in ["wall", "wall_half", "wall_detail", "gate", "corner"]:
			var facts: Dictionary = {"path": WallKits.path_of(kit, piece), "own": [1.0, 1.0, 1.0]}
			var material := drawer.material_of(CaveKit.mesh(piece, "worked", kit), kit + piece, [], 0, facts)
			var ashlar: bool = material.get_shader_parameter("detail_kind") == Palette.DETAIL_ASHLAR
			check(ashlar == (kit == "rivendell_house" and piece.begins_with("wall")), "%s %s has the right stone finish" % [kit, piece])
			var tints: Array = range(Palette.WALL_SHADES.size()).map(func(shade: int) -> Variant:
				return drawer.material_of(CaveKit.mesh(piece, "worked", kit), kit + piece, [], shade, facts).get_shader_parameter("tint"))
			check(tints[0] != null and tints.all(func(tint: Variant) -> bool: return tint == tints[0]), "%s's %s has one tone in every shade: %s" % [kit, piece, tints])
	check(not WallKits.even_file(WallKits.path_of("elven", "wall")), "A kit of rough stone keeps its shades")
	for kit: String in ["elven", "elven_house"]:
		check(not WallKits.even_file(WallKits.path_of(kit, "gate_hewn")), "%s keeps the shades of a wide doorway it shares with an even kit" % kit)

## Rock cut by hand (`masonry: hewn`, 2026-10-09): a hewn room no culture's kit dresses wears the flat tool-marked
## wall on natural masonry, in the place's rock colour (not its own); dwarves' cut rock the same with a chiselled band
## now and then; the orcs' keeps their hacked pieces; a cave nobody cut wears none (the kit a room resolves to; the
## faces are the bake's).
func check_cut_rock() -> void:
	check(WallKitRule.hewn_kit("") == "cut_rock" and WallKitRule.hewn_kit("mannish") == "cut_rock" and WallKitRule.hewn_kit("dwarven") == "dwarven_cut",
		"Cut rock by its builders: the plain one, or the dwarves'")
	for kit: String in ["cut_rock", "dwarven_cut"]:
		check(WallKits.base(kit) == "natural" and not WallKits.own_colour(kit) and WallKits.pillar_parts(kit).is_empty(), "%s is natural rock in the place's colour" % kit)
		var flat: AABB = CaveKit.mesh("wall", "natural", kit).get_aabb()
		check(flat.position.z < -2.0 and flat.position.z > -2.2, "%s's wall is as deep as the cave kit's, so corners close: %s" % [kit, flat])
		var drawer := SideKitDraw.new()
		for piece: String in ["wall", "wall_half"]:
			var baked: Dictionary = {"path": WallKits.path_of(kit, piece)}
			check(drawer.material_of(CaveKit.mesh(piece, "natural", kit), kit + piece, [], 0, baked).shader in [Palette.ROCK_SHADER, Palette.HOUSE_WALL],
				"%s's baked side %s is drawn in its stone, not its flat picture" % [kit, piece])
	var map := MapCatalogue.new()
	for at: int in range(4):
		LayoutOrder.add_room(map, str(80 + at), Vector3i(at * 2, 30, 0), "CAVERN", {}, {"area": "Old Mine"})
	var overlay: MapOverlay = RoomLook.adopt(LayoutOrder.empty_overlay())
	overlay.data["regions"]["hills"] = {"masonry": "natural"}
	overlay.data["areas"]["Old Mine"] = {"region": "hills"}
	overlay.set_room_entry("80", {"masonry": "hewn"})
	overlay.set_room_entry("81", {"masonry": "hewn", "materials": {"culture": "dwarven"}})
	overlay.set_room_entry("82", {"masonry": "hewn", "materials": {"culture": "orcish"}})
	PlacePeople.use_record({"rooms": {"81": ["dwarven", "room reading"], "82": ["orc", "room reading"]}})
	for row: Array in [["80", "cut_rock", "natural"], ["81", "dwarven_cut", "natural"], ["82", "orcish_hewn", "worked"], ["83", "", "natural"]]:
		var patch: Dictionary = overlay.resolve(map, row[0])
		check(str(patch.get("wall_kit", "")) == row[1] and str(patch.get("masonry", "natural")) == row[2],
			"Room %s wears \"%s\" on %s masonry: \"%s\", %s" % [row[0], row[1], row[2], patch.get("wall_kit", ""), patch.get("masonry", "")])

## A wall's plain upper course (2026-10-09; WallKits.course_of(), WallPieces.COURSES): the wall's module, and what
## a wall raised with its ceiling is carried up in (RoomSides.plain_of()), whatever the piece under it.
func check_courses() -> void:
	var with_course: int = 0
	for kit: String in WallKits.kits():
		for piece: String in ["wall", "wall_half"]:
			if WallKits.course_of(kit, piece).is_empty():
				continue
			with_course += 1
			var course: Mesh = CaveKit.course(kit, piece)
			check(course != null, "%s's %s course is installed" % [kit, piece])
			if course == null:
				continue
			var own: AABB = CaveKit.mesh(piece, WallKits.base(kit), kit).get_aabb()
			var box: AABB = course.get_aabb()
			check(absf(box.size.x - own.size.x) < 0.12 and absf(box.size.y - own.size.y) < 0.05 and absf(box.position.y) < 0.02 and box.end.z < 0.05,
				"%s's %s course is its wall's module: %s against %s" % [kit, piece, box, own])
			for under: String in [piece, "wall_detail"] if piece == "wall" else [piece]:
				var node := MeshInstance3D.new()
				node.mesh = CaveKit.mesh(under, WallKits.base(kit), kit)
				check(RoomSides.plain_of(node) == course, "and is what stands over %s's %s" % [kit, under])
				node.free()
	check(with_course >= 12, "The dwarven, elven, mannish and orcish kits have their courses: %d" % with_course)
	for piece: String in ["wall", "wall_half"]:
		for look: String in [MaterialRule.TIMBER, MaterialRule.EARTH]:
			var plain: Mesh = WallPieces.course(piece, look)
			check(plain != null and absf(plain.get_aabb().size.y - WallPieces.mesh(piece, look).get_aabb().size.y) < 0.05,
				"%s %s has its plain course, as tall as the wall" % [look, piece])
	check(WallPieces.course("wall", MaterialRule.CANVAS) == null and CaveKit.course("cut_rock", "wall") == null, "A look and a kit without one have none")

func check_resolve() -> void:
	var map: MapCatalogue = build_map()
	var overlay: MapOverlay = build_overlay()
	for row: Array in [
		# room, masonry, wall kit, what it is
		["1", "worked", "dwarven", "a hall of a dwarven region"],
		["2", "worked", "dwarven_defiled", "a defiled dwarven hall"],
		["3", "natural", "", "a cave there, natural by its walls"],
		["4", "worked", "", "a hall of rough stone there, in its own look"],
		["5", "worked", "dwarven_ruined", "a ruined hall there"],
		["10", "worked", "elven", "an elven street"],
		["11", "worked", "elven_house", "an elven house, roofed"],
		["13", "worked", "mannish", "a Man's house in the elven town: its own culture"],
		["14", "worked", "", "an elven hut of timber: its own look"],
		["20", "worked", "", "a street of Men"],
		["21", "worked", "", "a house of Men"],
	]:
		var patch: Dictionary = overlay.resolve(map, row[0])
		var masonry: String = CaveRule.family_of(patch, map.field(row[0], "terrain", "FIELD"),
			RoomFacts.up_a_tree(map, overlay, row[0]))
		check(masonry == row[1] and masonry in OverlaySchema.MASONRY, "%s (%s) has masonry %s: %s" % [row[3], row[0], row[1], masonry])
		check(str(patch.get("wall_kit", "")) == row[2], "%s (%s) wears \"%s\": \"%s\"" % [row[3], row[0], row[2], patch.get("wall_kit", "")])
	check(str(overlay.resolve(map, "10").get("culture", "")) == "elven" and str(overlay.resolve(map, "1").get("culture", "")) == "dwarven"
		and not overlay.resolve(map, "20").has("culture"), "resolve()'s culture is the record's people, as the kits know them")
	check(str(overlay.resolve(map, "40").get("wall_kit", "")) == "elven" and str(overlay.resolve(map, "41").get("wall_kit", "")).is_empty(),
		"The town of an area that says elven wears the kit; the country of its region does not")
	BakedFixture.rooms(map, overlay)
	check(MapRoof.is_elven(map, overlay, "40") and not MapRoof.is_elven(map, overlay, "41"), "and the elven lids follow the area")
	check(MapRoof.is_elven(map, overlay, "11") and not MapRoof.is_elven(map, overlay, "21") and not MapRoof.is_elven(map, overlay, "1"),
		"MapRoof's elven lids follow the people who built the room")

func check_lookup() -> void:
	var wall: Mesh = CaveKit.mesh("wall", "worked")
	var dwarven: Mesh = CaveKit.mesh("wall", "worked", "dwarven")
	check(dwarven != null and dwarven != wall, "A kit's wall is its own piece")
	check(CaveKit.piece_of(dwarven) == "wall" and CaveKit.kit_of(dwarven) == "dwarven" and CaveKit.family_of(dwarven) == "worked",
		"which CaveKit knows as the kit's wall, of the worked family: %s, %s, %s" % [CaveKit.piece_of(dwarven), CaveKit.kit_of(dwarven), CaveKit.family_of(dwarven)])
	check(CaveKit.mesh("wall", "worked", "dwarven") == dwarven, "and hands back the same mesh again")
	check(CaveKit.kit_of(wall).is_empty() and CaveKit.family_of(wall) == "worked" and CaveKit.piece_of(wall) == "wall", "The family's own wall is no kit's")
	# A piece the kit has not: the base family's.
	var rubble: Mesh = CaveKit.mesh("rubble", "worked")
	check(rubble != null and CaveKit.mesh("rubble", "worked", "dwarven") == rubble and CaveKit.kit_of(rubble).is_empty(),
		"A kit without a piece gives its base family's, which stays the family's")
	check(CaveKit.mesh("pillar", "worked", "elven") == CaveKit.mesh("pillar", "worked"), "The elven kit has no pillar: the dungeon kit's")
	check(CaveKit.mesh("pillar", "worked", "dwarven") != CaveKit.mesh("pillar", "worked"), "The dwarven kit has its own")
	# A kit asked of a family it does not stand in for, and a kit that is none.
	check(CaveKit.mesh("wall", "natural", "dwarven") == CaveKit.mesh("wall", "natural"), "A kit never replaces another family's piece")
	var hacked: Mesh = CaveKit.mesh("wall", "natural", "orcish")
	check(hacked != null and hacked != CaveKit.mesh("wall", "natural") and CaveKit.kit_of(hacked) == "orcish" and CaveKit.family_of(hacked) == "natural"
		and CaveKit.mesh("wall", "worked", "orcish") == hacked and CaveKit.mesh("gate_rock", "natural", "orcish") == CaveKit.mesh("gate_rock", "natural"),
		"The orcs' kit stands in for natural rock: its own wall there and in worked stone, and a cave's mouth stays the cave kit's")
	check(CaveKit.mesh("wall", "worked", "") == wall and CaveKit.mesh("wall", "worked", "no_such_kit") == wall, "No kit, or an unknown one, is the family's piece")
	check(WallKits.path_of("elven_house", "gate") == WallKits.path_of("elven", "gate") and CaveKit.kit_of(CaveKit.mesh("gate", "worked", "elven_house")) == "elven_house"
		and CaveKit.kit_of(CaveKit.mesh("gate", "worked", "elven")) == "elven", "The elven house keeps the elven doorway, told as its own")
	check(CaveKit.mesh("wall_detail", "worked", "elven") == CaveKit.mesh("wall", "worked", "elven"), "The elven panel is its own variant")
	check(CaveKit.mesh("wall", "worked", "dwarven_defiled") != dwarven and WallKits.path_of("dwarven_defiled", "gate") == WallKits.path_of("dwarven", "gate")
		and CaveKit.kit_of(CaveKit.mesh("gate", "worked", "dwarven_defiled")) == "dwarven_defiled",
		"The defiled kit has its own wall and the dwarven doorway")
	# The pieces are the base's module: a wall 4 wide and 4.15 high with its back on the boundary, a doorway 4.4 by 4.4.
	var kit_box: AABB = wall.get_aabb()
	var linings: Array = WallKits.kits().keys().map(func(kit: String) -> String: return str(WallKits.row(kit).get("inside", "")))
	for kit: String in WallKits.kits():
		if kit in GemSchema.CURTAIN_KITS:
			check(CURTAIN_MODULES.has(kit), "%s, a city wall's kit, has its module written here" % kit)
			var module: Vector3 = CURTAIN_MODULES.get(kit, Vector3.ZERO)
			for piece: String in ["wall", "wall_half", "wall_detail"]:
				var stands: AABB = CaveKit.mesh(piece, WallKits.base(kit), kit).get_aabb()
				check(absf(stands.size.x - module.x) < 0.05 and absf(stands.size.y - module.y) < 0.05 and absf(stands.size.z - module.z) < 0.05
					and absf(stands.position.y) < 0.02 and absf(stands.get_center().x) < 0.02 and absf(stands.get_center().z) < 0.02,
					"%s's %s is a free-standing city wall's module: %s" % [kit, piece, stands])
			continue
		var deep: float = 0.1 if kit in linings else 0.4
		# Each kit in the family it stands in for (the orcs' hacked tunnel: natural rock); the module is the same.
		var family: String = WallKits.base(kit)
		var uneven: float = 0.26 if WallKits.stone_of(kit) == "rock" else 0.05
		for piece: String in ["wall", "wall_detail"]:
			var box: AABB = CaveKit.mesh(piece, family, kit).get_aabb()
			check(absf(box.size.x - kit_box.size.x) < 0.05 and absf(box.size.y - kit_box.size.y) < uneven and absf(box.end.z) < 0.02 and box.position.z < -deep,
				"%s's %s is the kit's module: %s" % [kit, piece, box])
		var half: AABB = CaveKit.mesh("wall_half", family, kit).get_aabb()
		check(absf(half.size.x - 2.0) < 0.05 and absf(half.size.y - kit_box.size.y) < uneven and absf(half.end.z) < 0.02, "%s's half wall is 2 wide: %s" % [kit, half])
		var gate: AABB = CaveKit.mesh("gate", family, kit).get_aabb()
		var gate_module: Vector3 = GATE_MODULES.get(kit, Vector3(4.4, 4.15 if WallKits.even(kit) else 4.4, gate.size.z))
		check(absf(gate.size.x - gate_module.x) < 0.06 and absf(gate.size.y - gate_module.y) < 0.05 and absf(gate.size.z - gate_module.z) < 0.05 and absf(gate.get_center().z) < 0.02,
			"%s's doorway is its module and straddles the side: %s" % [kit, gate])
		# Measured on the doorway (WayOpening, FIX.922): inside the piece, and a leaf's height in it (a kit with a doorway piece).
		if WallKits.has_piece(kit, "gate"):
			var clear: Vector3 = DoorwayOpenings.clear(WallKits.path_of(kit, "gate").trim_prefix("res://assets/").trim_suffix(".glb"))
			check(clear.x > 0.5 and clear.x <= gate.size.x * 0.5 - 0.3 and clear.y > 2.0 and clear.y <= gate.size.y, "%s's doorway has a clear opening: %s" % [kit, clear])
		# Every file a kit may draw a piece with (WallKits.variants_of()) is that piece's module too, and is told as
		# that piece of that kit.
		for piece: String in WallKits.row(kit).get("variants", {}):
			var plain: AABB = CaveKit.mesh(piece, family, kit).get_aabb()
			for file: Variant in WallKits.variants_of(kit, piece):
				var varied: Mesh = CaveKit.loaded("%s/%s/%s" % [kit, piece, file], WallKits.kit_path(str(file)))
				check(varied != null, "%s's %s %s is installed" % [kit, piece, file])
				if varied == null:
					continue
				var varied_box: AABB = varied.get_aabb()
				match piece:
					"wall_detail":
						var plain_wall: bool = WallKits.kits().keys().any(func(other: String) -> bool: return str(WallKits.row(other)["files"]["wall"]) == str(file))
						var reach: float = -deep if plain_wall or str(file).begins_with("../house_parts/") else -0.99
						check(absf(varied_box.size.x - 4.0) < 0.05 and absf(varied_box.size.y - 4.15) < 0.05 and absf(varied_box.end.z) < 0.02
							and varied_box.position.z <= reach and varied_box.position.z > (-2.2 if family == "natural" else -1.85),
							"%s is a wall's module, its relief no deeper than 1.8: %s" % [file, varied_box])
					"gate":
						# Its back face where the doorway's is (0.7 behind the boundary); or, where things stand out of both
						# its faces alike (skulls on spikes), those by 0.36 at the most.
						check(absf(varied_box.size.x - 4.4) < 0.06 and absf(varied_box.size.y - 4.4) < 0.05 
							and (absf(varied_box.position.z + 0.7) < 0.02 or (varied_box.position.z < -0.68 and varied_box.position.z > -1.07 and absf(varied_box.get_center().z) < 0.02)),
							"%s is a doorway's module, its faces where the doorway's are: %s" % [file, varied_box])
					"corner":
						check(varied_box.size.y <= plain.size.y + 0.05 and varied_box.has_point(plain.get_center()),
							"%s stands round the kit's own post's place: %s" % [file, varied_box])
				check(CaveKit.piece_of(varied) == piece and (CaveKit.kit_of(varied) == kit or CaveKit.kit_of(varied) in WallKits.kits()), "and is told as a %s of a kit" % piece)
	for file: String in ["dungeonkit/gate", "cavekit/gate", "cavekit/gate-rock"]:
		check(str(DoorwayOpenings.of(file).get("shape", "")) == DoorwayOpenings.ARCH, "The pack's %s is measured, arched: %s" % [file, DoorwayOpenings.of(file)])

## A kit's several files for one piece (WallKits.variant(), 2026-10-08): the same file for the same key in every
## run; a wall's variants follow one another along a side, so no two walls side by side show the same one; only the
## kit's share of all walls keeps a variant, the rest stand plain; a kit with one file answers "" and no key no choice;
## the plain wall is never listed as a variant (a file under two names is told as whichever was asked first).
func check_variants() -> void:
	check(WallKits.variant("elven", "wall_detail", "edge:+:2.0").is_empty() and WallKits.variant("dwarven", "wall_detail", "").is_empty()
		and WallKits.variant("no_such_kit", "wall", "k").is_empty(), "A kit with one file for a piece, and no key, give no choice")
	for kit: String in WallKits.kits():
		var files: Array = WallKits.variants_of(kit, "wall_detail")
		check(not str(WallKits.row(kit)["files"]["wall"]) in files, "%s does not list its plain wall as a variant" % kit)
		if files.is_empty():
			continue
		var kept: int = 0
		var seen: Dictionary = {}
		var beside: int = 0
		var walls: int = 0
		for edge: int in range(400):
			var before: String = ""
			for slot: float in [-6.0, -2.0, 2.0, 6.0]:
				var key: String = "edge%d:%s:%.1f" % [edge, "+" if edge % 2 == 0 else "-", slot]
				var file: String = WallKits.variant(kit, "wall_detail", key)
				check(file == WallKits.variant(kit, "wall_detail", key), "the same file for the same key") if edge < 3 else null
				walls += 1
				if file != WallKits.PLAIN:
					kept += 1
					seen[file] = true
					check(file in files, "a variant is one of the kit's: %s" % file) if edge < 3 else null
					if file == before and files.size() > 1:
						beside += 1
				before = file
		var share: float = float(WallKits.row(kit).get("detail_share", WallKits.varied_share())) / WallKits.varied_share()
		check(absf(float(kept) / walls - share) < 0.06, "%s keeps %.2f of its varied walls as variants: %.2f" % [kit, share, float(kept) / walls])
		check(seen.size() == files.size() and beside == 0, "every variant stands somewhere, and no two alike side by side: %s, %d" % [seen.keys(), beside])
	# Other pieces: one of the list by the key, the same every time, each somewhere.
	var gates: Dictionary = {}
	for n: int in range(60):
		gates[WallKits.variant("dwarven_ruined", "gate", "edge%d" % n)] = true
	check(gates.size() == WallKits.variants_of("dwarven_ruined", "gate").size() and WallKits.variant("dwarven", "gate", "edge1").is_empty(),
		"A ruined hall's doorways are some whole, some cracked; a kept hall's are whole: %s" % [gates.keys()])
	# The mesh a room is given: the variant's own, told as that piece of the kit; plain where the share says so.
	var plain: Mesh = CaveKit.mesh("wall", "worked", "dwarven")
	var meshes: Dictionary = {}
	for n: int in range(200):
		var given: Mesh = CaveKit.mesh("wall_detail", "worked", "dwarven", "e%d:+:2.0" % n)
		meshes[given] = true
		check(given == plain or (CaveKit.piece_of(given) == "wall_detail" and CaveKit.kit_of(given) == "dwarven"), "a varied dwarven wall is the plain wall or a wall_detail of the kit") if n < 20 else null
	check(meshes.size() == 4 and meshes.has(plain), "A kept hall's varied walls: plain, half-column, niche, band: %d" % meshes.size())

## Men's kit is a culture's (2026-11-12): wherever the readings or the place say Men built a room, not in one region. The
## Dunlendings take it, the other peoples without a kit none; Bree-land says its culture in data, as any region does.
func check_mannish_kit() -> void:
	check(WallKits.has("mannish") and WallKitRule.CULTURE_KITS.get("mannish", "") == "mannish" and WallKitRule.CULTURE_KITS.get("dunlending", "") == "mannish",
		"The stone walls of Men are the kit of Men and the Dunlendings")
	check(WallKitRule.kit_for("hobbit", "", "worked", false).is_empty() and WallKitRule.kit_for("silvan", "", "worked", false).is_empty()
		and WallKitRule.kit_for("trollish", "", "worked", false).is_empty() and WallKitRule.kit_for("mannish", "", "natural", false).is_empty(),
		"Peoples without a kit, and a cave, wear none")
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "CITY", {}, {"area": "Bree"})
	LayoutOrder.add_room(map, "2", Vector3i(4, 0, 0), "CITY", {}, {"area": "Nowhere"})
	var overlay: MapOverlay = RoomLook.adopt(LayoutOrder.empty_overlay())
	overlay.data["areas"]["Bree"] = {"region": "bree"}
	overlay.data["regions"]["bree"] = {"masonry": "worked", "culture": "mannish"}
	PlacePeople.use_record({"rooms": {"1": ["mannish", "region"]}})
	check(str(overlay.resolve(map, "1").get("wall_kit", "")) == "mannish" and str(overlay.resolve(map, "2").get("wall_kit", "")).is_empty(),
		"Resolved, the room of a region of Men wears the kit and the other none: %s, %s" % [overlay.resolve(map, "1").get("wall_kit", ""), overlay.resolve(map, "2").get("wall_kit", "")])
	overlay.data["rooms"]["2"] = {"culture": "mannish", "masonry": "worked"}
	PlacePeople.use_record({"rooms": {"1": ["mannish", "region"], "2": ["mannish", "spread"]}})
	check(str(overlay.resolve(map, "2").get("wall_kit", "")) == "mannish", "A room a place's layer says Men built wears it anywhere")
