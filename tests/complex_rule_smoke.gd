# tier: fast
extends "res://tests/test_support.gd"

# One wall dressing per complex (ComplexRule, FIX.537; the user, 2026-11-15, of the Blue Mountains: "It shouldn't change dressing that
# easily. Only if the room descriptions, room type (cave, crevice maybe) strongly suggest that the change is needed."). On made-up rooms:
#
# - an area that says `complex: true` with a culture that has a wall kit is a complex; one without the flag, or of a people with no kit, is not;
# - every walled room of it resolves to the complex's masonry -- a hall whose reading says rough stone, one whose rough walls
#   are a neighbour's (`how.walls: building`), a tunnel of the people with no word of its walls, a cavern its words call carved, a room
#   whose weak reading names another people -- with no wall look of its own, and a floor of rock becomes the paving; the kit is its
#   people's (PlacePeople, a made-up record here: O1, the complex's culture decides no room's people or kit);
# - its state stays its own: an abandoned hall wears the ruined kit; a mine is cut rock, abandoned or not (FIX.816 step 3);
# - a room is the natural rock (FIX.803: the dwarves' cut rock, `dwarven_cut`, unless a hand states it natural) only by its own words or type: walls of living rock stated and no word of work, words
#   that call it natural, a fissure or a lair by name with no builder read, a passage nobody is read to have built;
# - a word of work wins over all of those (a cavern "excavated with utmost skill" with stated rock walls is the complex's);
# - a room's own words of timber walls, or of another people, keep its own look;
# - a room outside a complex (the same readings in a plain area) resolves as before, with no `dressing`.
#
#   ./run.sh --headless --script tests/complex_rule_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = RoomLook.adopt(LayoutOrder.empty_overlay())
	overlay.data["regions"]["mountains"] = {}
	overlay.data["areas"]["Delving"] = {"region": "mountains", "culture": "dwarven", "complex": true}
	overlay.data["areas"]["Plain"] = {"region": "mountains", "culture": "dwarven"}
	overlay.data["areas"]["Shire Hole"] = {"region": "mountains", "culture": "hobbit", "complex": true}
	check(ComplexRule.culture_of(overlay.data["areas"]["Delving"]) == "dwarven" and ComplexRule.culture_of(overlay.data["areas"]["Plain"]).is_empty()
		and ComplexRule.culture_of(overlay.data["areas"]["Shire Hole"]).is_empty() and ComplexRule.culture_of(null).is_empty(),
		"A complex is an area flagged so, of a people with a wall kit")
	check(str(OverlaySchema.FIELDS.get("complex", "")) == "flag", "`complex` is a flag of the schema")
	var rough: Dictionary = {"walls": "rough_stone", "family": "worked", "culture": "dwarven", "floor": "rock", "how": {"walls": "stated", "floor": "stated"}}
	var rows: Array = [
		# id, terrain, name, description, materials, wears, kit, what
		["1", "CITY", "Great Hall", "Though the floor is perfectly even, the walls are rough, filled with small niches.", rough, "complex", "dwarven", "a hall of rough walls"],
		["2", "CITY", "By the Pool", "The area around you is rough.", {"walls": "rough_stone", "family": "worked", "floor": "rock", "how": {"walls": "building", "floor": "stated"}},
			"natural", "dwarven_cut", "rough walls taken from a neighbour and no builder read: the rock"],
		["3", "CITY", "By the Pool", "The area around you is rough.",
			{"walls": "rough_stone", "family": "worked", "culture": "dwarven", "floor": "rock", "how": {"walls": "building", "culture": "building"}},
			"complex", "dwarven", "the same with its place's people"],
		["4", "TUNNEL", "Old Mine", "Heavy mining took place here once.", {"culture": "dwarven", "state": "abandoned"}, "complex", "dwarven_cut",
			"an abandoned mine: a mine is cut rock (FIX.816 step 3, the user: \"passages and mines become cut rock\")"],
		["9", "TUNNEL", "Old Hall", "Dust lies thick on the floor.", {"culture": "dwarven", "state": "abandoned"}, "complex", "dwarven_ruined",
			"an abandoned hall: its state stays its own, the ruined kit"],
		["5", "CAVERN", "Guard Cavern", "A dome-shaped cavern has been excavated in the mountain.", null, "complex", "dwarven", "a cavern its words call excavated"],
		["6", "INDOORS", "Smithy", "A large cavern, excavated with utmost skill. Straight walls of hard rock.",
			{"walls": "living_rock", "family": "natural", "culture": "dwarven", "how": {"walls": "stated"}},
			"complex", "dwarven", "stated rock walls, but a word of work"],
		["7", "TUNNEL", "Store", "Barrels stand here.", {"culture": "mannish", "how": {"culture": "guess"}}, "complex", null, "a weak reading of another people"],
		["10", "TUNNEL", "In a Shaft", "Ladders are fastened into the rocky walls.", {"walls": "living_rock", "family": "natural", "culture": "dwarven", "how": {"walls": "desc"}},
			"natural", "dwarven_cut", "rock walls in its own words"],
		["11", "TUNNEL", "Broken Passage", "The tunnels here are natural and worn with the passing of time.", {"walls": "hewn_rock", "family": "worked", "how": {"walls": "desc"}},
			"natural", "dwarven_cut", "words that call it natural"],
		["12", "TUNNEL", "Twisting Fissure", "The walls are very close.", null, "natural", "dwarven_cut", "a fissure by its name"],
		["13", "CAVERN", "Deep Place", "Webs span the dark.", null, "natural", "dwarven_cut", "a cavern nobody built"],
		["14", "TUNNEL", "Moist Passage", "Water drips from the stone ceiling.", {"walls": "hewn_rock", "family": "worked", "how": {"walls": "desc"}},
			"natural", "dwarven_cut", "a passage with no builder and no word of work"],
		["15", "TUNNEL", "Damp Passage", "Deep cracks decorate the passage, yet no signs of any Dwarven activity are to be seen.", {"culture": "dwarven", "how": {"culture": "lore"}},
			"natural", "dwarven_cut", "words that say nobody worked there"],
		["20", "INDOORS", "Hut", "A hut of logs.", {"walls": "timber", "how": {"walls": "stated"}}, "own", "", "timber walls in its own words"],
		["21", "TUNNEL", "Orc Hole", "Orcs hacked this hole.", {"culture": "orcish", "how": {"culture": "stated"}}, "own", null, "another people's in its own words"],
	]
	for row: Array in rows.duplicate():
		LayoutOrder.add_room(map, row[0], Vector3i(int(row[0]) * 2, 0, 0), row[1], {}, {"area": "Delving", "description": row[3]}, row[2])
		if row[4] != null:
			overlay.set_room_entry(row[0], {"materials": row[4]})
	# Its place's people, stated for the room beside readings that name none (tools/place_culture.py): the complex's.
	LayoutOrder.add_room(map, "8", Vector3i(40, 0, 0), "CITY", {}, {"area": "Delving", "description": "The area around you is rough."}, "By the Pool")
	overlay.set_room_entry("8", {"culture": "dwarven", "materials": {"walls": "rough_stone", "family": "worked", "floor": "rock", "how": {"walls": "building", "floor": "stated"}}})
	rows.append(["8", "CITY", "By the Pool", "", null, "complex", "dwarven", "rough walls of a neighbour's, its place the people's"])
	# A part of the complex stated natural by hand (the great cavern, the user, 2026-11-29): the rock as one block, a word of work or not.
	LayoutOrder.add_room(map, "40", Vector3i(42, 0, 0), "CITY", {}, {"area": "Delving", "description": "Though the floor is perfectly smooth, the walls are rough."}, "Great Cavern")
	overlay.set_room_entry("40", {"masonry": "natural", "materials": {"walls": "rough_stone", "family": "worked", "culture": "dwarven", "how": {"walls": "stated"}}})
	rows.append(["40", "CITY", "Great Cavern", "", null, "natural", "", "a cavern stated natural by hand"])
	# Walls left as the picks cut them: the complex's cut rock.
	LayoutOrder.add_room(map, "41", Vector3i(44, 0, 0), "CITY", {},
		{"area": "Delving", "description": "This dim tunnel is unfinished and unadorned, the walls still scarred by the picks of Dwarven miners."}, "Shop")
	overlay.set_room_entry("41", {"materials": rough})
	rows.append(["41", "CITY", "Shop", "", null, "complex", "dwarven_cut", "walls still scarred by the picks: the complex's cut rock"])
	# Who built each room: the people step's record (bake/folk.py), made up as its chain would decide it from these layers -- a room's own
	# reading, its place's spread (8), else the complex's area, which is a PLACE level: it names a people but nobody is read as the builder.
	var rooms: Dictionary = {"7": ["mannish", "room reading"], "21": ["orc", "room reading"], "8": ["dwarven", "spread"]}
	for id: String in ["1", "3", "4", "6", "9", "10", "15", "40", "41"]:
		rooms[id] = ["dwarven", "room reading"]
	for id: String in ["2", "5", "11", "12", "13", "14", "20", "30", "31", "32"]:
		rooms[id] = ["dwarven", "area"]
	PlacePeople.use_record({"rooms": rooms})
	# The same hall and the same passage in an area that is no complex.
	LayoutOrder.add_room(map, "30", Vector3i(0, 4, 0), "CITY", {}, {"area": "Plain", "description": rows[0][3]}, "Great Hall")
	overlay.set_room_entry("30", {"materials": rough})
	LayoutOrder.add_room(map, "31", Vector3i(2, 4, 0), "TUNNEL", {}, {"area": "Plain", "description": "Water drips."}, "Moist Passage")
	# A pond of the complex: not a walled room.
	LayoutOrder.add_room(map, "32", Vector3i(4, 4, 0), "SHALLOW", {}, {"area": "Delving", "description": "A pond."}, "A Pond")
	for row: Array in rows:
		var patch: Dictionary = overlay.resolve(map, row[0])
		var found: Dictionary = patch.get("dressing", {})
		check(str(found.get("wears", "")) == row[5], "%s (%s) is %s: %s" % [row[7], row[0], row[5], found])
		# null: the room's own people's kit, whichever (not the complex's: the complex's culture decides no room's people or kit, O1).
		check(row[6] == null or str(patch.get("wall_kit", "")) == row[6], "%s (%s) wears \"%s\": \"%s\"" % [row[7], row[0], row[6], patch.get("wall_kit", "")])
		# cut rock: the complex's verdict says so, or the owner cut it as a way through the rock (MasonryRule.in_rock(), FIX.816 step 3)
		if row[5] == ComplexRule.COMPLEX and (bool(found.get("cut", false)) or bool(patch.get("hewn", false))):
			check(bool(patch.get("hewn", false)) and MaterialRule.wall_look(patch.get("materials")).is_empty(),
				"%s (%s) is cut rock with no look of its own: %s" % [row[7], row[0], patch])
		elif row[5] == ComplexRule.COMPLEX:
			check(MaterialRule.wall_look(patch.get("materials")).is_empty() and str(patch.get("masonry", "")) == "worked"
				and str(patch.get("culture", "")) == PlacePeople.kit_culture(map, row[0]),
				"%s (%s) has the complex's masonry and paving and no look of its own: %s" % [row[7], row[0], patch.get("materials")])
		elif row[5] == ComplexRule.NATURAL:
			# FIX.803 (ADR 0218): a proven cave of a people who cut their stone is their cut rock (hewn), unless a hand states it natural (40).
			check(MaterialRule.wall_look(patch.get("materials")).is_empty() and str(patch.get("masonry", "")) == "natural"
				and bool(patch.get("hewn", false)) == (row[0] != "40") and str(patch.get("culture", "")) == PlacePeople.kit_culture(map, row[0]),
				"%s (%s) is natural rock (the dwarves' cut rock unless stated natural), its people the record's: %s" % [row[7], row[0], patch])
	check(MaterialRule.wall_look(overlay.resolve(map, "20").get("materials")) == MaterialRule.TIMBER, "The hut keeps its timber walls")
	check(str(overlay.resolve(map, "21").get("wall_kit", "")) != "dwarven", "The orcs' hole is not dressed as the complex")
	# What the readings state is not changed in the overlay itself.
	check(str(overlay.rooms()["1"]["materials"]["walls"]) == "rough_stone" and str(overlay.rooms()["1"]["materials"]["floor"]) == "rock",
		"resolve() lays the complex over a copy: the room's entry keeps its reading")
	var plain: Dictionary = overlay.resolve(map, "30")
	check(not plain.has("dressing") and MaterialRule.wall_look(plain.get("materials")) == MaterialRule.ROUGH and str(plain.get("wall_kit", "")).is_empty(),
		"Outside a complex a hall of rough stone keeps its own look: %s" % [plain])
	check(not overlay.resolve(map, "31").has("dressing") and not overlay.resolve(map, "32").has("dressing"),
		"A passage outside a complex and a pond inside one have no verdict")
	PlacePeople.reset()
	end_test(0)
