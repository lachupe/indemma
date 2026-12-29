# tier: fast
extends "res://tests/test_support.gd"

# A room's masonry has one owner, MasonryRule.of() (FIX.803), on made-up rooms (no map):
#
# - the readings' masonry stands where the room states none; a stated masonry stands over the readings;
# - walls the room's own words say nobody cut win over any masonry laid over it;
# - a complex room wears the complex's masonry; a cut one (unfinished words, or a stated `hewn`) the people's cut rock;
# - a proven cave of a people who cut their stone is hewn (the user, 2026-12-02: "in BM likely hewn"), unless a hand states it
#   natural ("Manual overrides may correct that"); a cave of anyone else is the natural rock;
# - hewn rock is drawn in a kit made for cut rock where its builders (PlacePeople, given) have one (worked), else as the natural rock cut;
# - FIX.816: in a tunnel or a cavern of no complex and no region that states a masonry, readings' worked walls of hewn rock, or a people's
#   only with dug words, are cut rock (cut_in_rock());
# - FIX.816: who draws a room, the cave shell (natural, rough, finished) or its builder, is drawer()'s: the shell's rules moved in with their
#   reasons (tests/test_cave_shell.py held them until then);
# - FIX.816 step 3 (ADR 0229): where a place states its walls (a complex, a region's masonry), a hall keeps its people's kit and a passage
#   or a mine is asked cut_in_rock(); a place that states nothing asks every tunnel and cavern; chamber or passage is chamber()'s.
#
#   ./run.sh --headless --script tests/masonry_rule_smoke.gd

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func of(merged: String, stated: String, room_materials: Variant, verdict: Dictionary = {}, complex: String = "",
		description: String = "", builders: String = "", read_builders: String = "") -> Dictionary:
	return MasonryRule.of(merged, stated, room_materials, room_materials, description, true, verdict, complex, builders, read_builders)

func run() -> void:
	check(of("worked", "", {"walls": "living_rock", "family": "natural"})["masonry"] == "natural", "The readings' masonry stands where the room states none")
	check(of("worked", "worked", {"walls": "living_rock", "family": "natural"})["masonry"] == "worked", "A stated masonry stands over the readings")
	var uncut: Dictionary = {"walls": "living_rock", "how": {"walls": "desc"}}
	check(of("hewn", "hewn", uncut, {}, "", "Rough walls of rock.")["masonry"] == "natural" and not of("hewn", "hewn", uncut)["hewn"],
		"Walls the words say nobody cut win over a stated hewn")
	var complex: Dictionary = {"wears": ComplexRule.COMPLEX}
	check(of("", "", null, complex, "dwarven")["masonry"] == ComplexRule.masonry_of("dwarven") and not of("", "", null, complex, "dwarven")["hewn"],
		"A complex room wears the complex's masonry")
	check(of("", "", null, {"wears": ComplexRule.COMPLEX, "cut": true}, "dwarven")["hewn"], "Unfinished work in a complex is its cut rock")
	check(of("hewn", "hewn", null, complex, "dwarven")["hewn"], "A stated hewn in a complex stays cut rock")
	var cave: Dictionary = {"wears": ComplexRule.NATURAL}
	var dwarven_cave: Dictionary = of("", "", null, cave, "dwarven")
	check(dwarven_cave["hewn"] and dwarven_cave["masonry"] == "natural" and str(dwarven_cave["cut_kit"]).is_empty(),
		"A proven cave of the dwarves is their cut rock, drawn as the natural rock cut (%s)" % dwarven_cave)
	check(of("natural", "natural", null, cave, "dwarven") == {"masonry": "natural", "hewn": false, "cut_kit": "", "stated": "natural"},
		"A hand's natural keeps a cave of the dwarves the mountain's own rock")
	check(not MasonryRule.cuts_caves("orcish", ""), "A cave of a people who leave the rock as found is not cut")
	var orc_cut: Dictionary = of("hewn", "hewn", null, {}, "", "", "orcish")
	check(orc_cut["hewn"] and orc_cut["masonry"] == "worked" and orc_cut["cut_kit"] == "orcish_hewn" and orc_cut["stated"] == "hewn",
		"Hewn rock of a people with a cut kit is that kit, family worked (%s)" % orc_cut)
	check_cut_in_rock()
	check_halls_and_ways()
	check_drawer()
	check_own_rock()
	check_said_built()
	check_hollow()
	print("Masonry rule smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func drawn(kit: String, terrain: String, name: String, sky: String = "underground", hewn: bool = false, family: String = "worked",
		description: String = "", look: String = "", up_a_tree: bool = false) -> String:
	var got: Dictionary = MasonryRule.drawer({"hewn": hewn}, terrain, name, description, sky == "underground", up_a_tree, kit, family, look)
	return "built" if str(got["drawer"]) == MasonryRule.BUILDER else str(got["finish"])

func said(terrain: String, name: String, description: String, walls: String, how: String = "stated", more: Dictionary = {}) -> bool:
	var patch: Dictionary = {"materials": {"walls": walls, "how": {"walls": how}}}
	patch.merge(more)
	return MasonryRule.said_built(patch, terrain, name, description)

func check_said_built() -> void:
	var laid: String = "This long, dusty hall built of rough-cut stone runs north and south."
	check(said("INDOORS", "Dusty Passage", laid, "rough_stone"), "Walls the room's own words say were built of stone are its builder's, a passage by its name or not")
	check(said("TUNNEL", "Low Passage", "The walls are made of huge blocks of stone.", "dressed_stone"), "Walls made of blocks are laid")
	check(said("TUNNEL", "Low Passage", "Dark stone blocks that have been fitted together closely make up the walls.", "dressed_stone"), "Fitted blocks are laid")
	check(not said("INDOORS", "An Ascending Passage", "The walls are jagged, with shards of rock sticking out.", "rough_stone"),
		"Jagged rock read as rough stone is no masonry")
	check(not said("INDOORS", "Narrow Passage", "Sharp jagged rocks jut out from the rough-hewn walls.", "rough_stone"), "Rough-hewn walls are cut, not laid")
	check(not said("INDOORS", "Dusty Passage", laid, "rough_stone", "building"), "Walls taken from the next room are not the room's own words")
	check(not said("INDOORS", "Dusty Passage", laid, "hewn_rock"), "Walls read as hewn rock are not laid")
	check(not said("INDOORS", "Dusty Passage", laid, "rough_stone", "stated", {"hewn": true}), "Rock cut by hand is not laid")
	check(not said("CAVERN", "Hollow Cave", "The walls are made of huge blocks of stone.", "dressed_stone"),
		"A cave-type room named cave is rock (the user, 2026-11-26: Name wins; ADR 0136)")
	check(not MasonryRule.said_built({}, "INDOORS", "Dusty Passage", laid), "A room nothing was read of says nothing")
	check(MasonryRule.said_built({"building": true}, "TUNNEL", "A Cave", ""), "A room its rows call a building is one, whatever its name and terrain")
	check(not MasonryRule.said_built({"building": false}, "TUNNEL", "A Cave", ""), "A room its rows say is no building is not")
	for terrain: String in ["TUNNEL", "CAVERN", "INDOORS"]:
		var got: Dictionary = MasonryRule.drawer({"hewn": false}, terrain, "Dusty Passage", laid, true, true, "", "natural", "", true)
		check(str(got["drawer"]) == MasonryRule.BUILDER, "A room said to be built is never the shell's: " + terrain)

func rocked(name: String, description: String, walls: String, how: String = "stated", kit: String = "", family: String = "natural",
		under_rock: bool = true) -> String:
	var patch: Dictionary = {"materials": {"walls": walls, "how": {"walls": how}}}
	var rock: String = MasonryRule.own_rock(patch, "INDOORS", name, description, under_rock, kit, family)
	var got: Dictionary = MasonryRule.drawer({"hewn": false}, "INDOORS", name, description, under_rock, false, kit, family, "", false, rock)
	return "built" if str(got["drawer"]) == MasonryRule.BUILDER else str(got["finish"])

func check_own_rock() -> void:
	check(rocked("The Watery Chute", "A narrow watery tunnel.", "living_rock") == "natural", "Walls said to be living rock are the cave's, whatever the name")
	check(rocked("End of the Ledge", "A shelf of limestone.", "living_rock", "implied", "", "natural", false) == "natural",
		"Living rock the room implies is the cave's under a roof too")
	check(rocked("The Troll-Home", "This cave is hollowed out below the hole above.", "", "", "mannish", "worked") == "natural",
		"A room its own words call a cave is rock, whatever kit its building lends it")
	check(rocked("End of a Fissure", "A great fissure narrows to a crack.", "hewn_rock", "building", "mannish", "worked") == "natural",
		"A room named a fissure does not take the next room's hewn walls")
	check(rocked("The Long Passageway", "Roughly hewn is this passage.", "hewn_rock", "stated", "mannish", "worked") == "rough",
		"A passage its words call rough hewn is rough rock")
	check(rocked("The Sacked Chamber", "The floor is in the most part roughly hewn.", "hewn_rock", "building", "mannish", "worked") == "built",
		"A rough hewn floor says nothing of the walls")
	check(rocked("At a Nexus", "To the south a rough-hewn passage leads away.", "hewn_rock", "stated", "dwarven", "worked") == "built",
		"A rough hewn neighbour is not this room")
	check(rocked("Fissure Hall", "Walls of dressed stone.", "dressed_stone", "stated", "mannish", "worked") == "built",
		"Walls the room states stand over its name")
	check(rocked("Chasm Trail", "The trail winds down into the dark.", "", "", "dwarven", "worked") == "built", "A chasm is no walls of rock")
	check(rocked("Mine Shaft", "One of the shafts in this cave complex.", "", "", "dwarven", "worked") == "built", "A room in a cave complex is no cave")
	check(rocked("A Freezing Cave", "This freezing-cold cavern is just a small room neatly chiselled from the surrounding granite.", "", "",
		"dwarven", "worked") == "built", "A chiselled room keeps its people's walls, though it calls itself a cavern")
	check(rocked("Cave of Scars", "This small foursquare room was a storage room. There is a firepit in the cave's centre.", "", "",
		"dwarven", "worked") == "built", "A foursquare room keeps its people's walls, though it is named a cave")
	check(rocked("A Dark and Rank Landing", "A shallow pool extends, except to the south where a narrow dark tunnel can be seen.",
		"living_rock", "implied") == "built", "Implied rock needs a rock or cave word of the room's own")
	check(rocked("Inside the Catacombs", "The ground here is sticky to walk on.", "living_rock", "implied") == "natural",
		"Catacombs are a rock word: the run of them stays one")
	check(rocked("Dank Dungeon", "No care was taken to smooth the wall, carved out in the rock of the mountains.", "living_rock") == "rough",
		"Living rock carved out is rough")
	check(str(MasonryRule.drawer({"hewn": true}, "INDOORS", "The Dark Mine", "", true, false, "dwarven_cut", "natural", "", false,
		"natural")["finish"]) == "finished", "A room the shell already draws keeps its finish")
	check(rocked("Dyemaker's Alcove", "This large alcove does not appear to be part of the mine, but instead has been set up as a workshop.",
		"", "") == "built", "A workshop whose words name no rock stays built")
	check(rocked("Cellar", "Far from any cave, a tidy room.", "", "", "mannish", "worked") == "built", "A mention of a cave is no cave")

func check_hollow() -> void:
	var cases: Array = TypedRead.arr(TypedRead.dict_of(JsonFile.read("res://tests/fixtures/parity/room_hollow.json")), "cases")
	check(not cases.is_empty(), "The hollow fixture has cases")
	for raw: Variant in cases:
		var case: Dictionary = TypedRead.dict_of(raw)
		var terrain: String = TypedRead.text(case, "terrain")
		var sky: String = TypedRead.text(case, "sky")
		var up_a_tree: bool = bool(case["up_a_tree"])
		var building: bool = bool(case["building"])
		var hollow: bool = bool(case["hollow"])
		check(CaveRule.hollow(terrain, sky, up_a_tree, building) == hollow, "Hollow or built, as the bake answers it: %s" % [case])
		check((CaveRule.default_family(terrain, sky, up_a_tree, building) == "natural") == hollow, "A hollow is natural unless said: %s" % [case])
	var built: RegEx = WordLists.rx("cave_rule.BUILT_WATER")
	for said: String in ["An old cistern of the city.", "A flight of stairs under water.", "The hull of a sunken ship.", "Bones lie against the marble walls."]:
		check(built.search(said) != null, "Water its words call built keeps its masonry: %s" % said)
	check(built.search("A Dark Pool. Black water fills the darkness.") == null, "Water no words call built is a hollow")

func check_drawer() -> void:
	check(drawn("", "INDOORS", "Prancing Pony Inn") == "built", "A kitless indoor room is not rock by itself (the Prancing Pony)")
	check(drawn("", "INDOORS", "A Damp and Murky Tunnel") == "natural", "A kitless indoor room is rock where its name says cave")
	check(drawn("", "INDOORS", "Guard Watering Hole", "roofed", false, "", "", MaterialRule.TIMBER) == "built",
		"An indoor room with timber walls stays built even when its name has a cave word")
	check(drawn("", "INDOORS", "Damp Watering Hole", "roofed", false, "", "", MaterialRule.LEATHER) == "built",
		"An indoor room with leather walls stays built even when its name has a cave word")
	check(drawn("", "INDOORS", "Canvas Shelter Hole", "roofed", false, "", "", MaterialRule.CANVAS) == "built",
		"An indoor room with canvas walls stays built even when its name has a cave word")
	check(drawn("", "INDOORS", "Sunken Hole", "underground", false, "", "", MaterialRule.EARTH) == "natural",
		"An indoor room with earthen walls stays rock when its name says cave")
	check(drawn("finish_green_board", "INDOORS", "A Small House", "roofed", false, "natural", "", MaterialRule.EARTH) == "built",
		"Walls given a house's finish are a house's, though their clay reads as uncut earth")
	check(drawn("", "INDOORS", "An Escape Route", "underground", false, "natural", "", MaterialRule.TIMBER) == "rough",
		"An underground timber-shored room in natural rock stays rough")
	check(drawn("", "CAVERN", "A Secret Cave", "underground", false, "worked", "", MaterialRule.TIMBER) == "natural",
		"A cave-type room named cave still wins over a timber look")
	check(drawn("", "CAVERN", "Kitchen") == "natural", "MUME's own word for the place wins: a kitless cavern is rock")
	check(drawn("", "TUNNEL", "A Crudely Carved Passage") == "rough", "Dug by hands: rough")
	check(drawn("", "TUNNEL", "Durin's Way") == "finished", "A people's named road through the rock: finished")
	check(drawn("orcish_hewn", "TUNNEL", "Low Roofed Tunnel") == "rough", "An orc kit is a cave (the user, 2026-11-25)")
	check(drawn("dwarven_cut", "CAVERN", "Hall", "underground", true, "natural") == "finished", "The dwarves' cut rock: finished")
	check(drawn("dwarven", "CAVERN", "Stone Hall") == "built", "Masonry keeps its kit")
	check(drawn("mannish", "CAVERN", "A Secret Cave") == "natural", "Name wins: rock (the user, 2026-11-26, 116341)")
	check(drawn("dwarven", "TUNNEL", "Cave Entrance") == "natural", "A cave by its name, whatever its kit")
	check(drawn("dwarven", "CAVERN", "Hall of Pillars") == "built", "A hall by its name keeps its builders' walls")
	check(drawn("mannish", "INDOORS", "A Cave") == "built", "Only a cave-type room goes by its name over a kit")
	for terrain: String in Vocab.terrain("water_and_under"):
		check(drawn("", terrain, "Underground Lake") == "natural", "Water under the rock is the cave's: " + terrain)
	check(drawn("", "SHALLOW", "A Watery Cave", "open") == "natural", "Water whose name says cave is the cave's under any sky")
	check(drawn("", "SHALLOW", "Misty Swamp", "open") == "built", "Water under the sky keeps its look")
	var lake: String = "From the south, a thin stream flows in to create a small underground lake. A landing of dark wood with hand-worked walls."
	check(drawn("mannish", "CAVERN", "Landing", "underground", false, "worked", lake) == "rough", "The cave's own lake, hand-worked: rough (FIX.655)")
	check(drawn("mannish", "CAVERN", "Landing", "underground", false, "worked", "A small underground lake.") == "natural", "The cave's own lake: rock")
	check(drawn("dwarven", "CAVERN", "Hall", "underground", false, "worked", "An underground stream runs by the hall.") == "built",
		"Running water through a hall: its builders' walls")
	check(drawn("mannish", "INDOORS", "Cellar", "underground", false, "worked", "A small underground lake.") == "built", "Only a cave-type room")
	check(drawn("mannish", "CITY", "Stone Passage", "open") == "built", "Under the sky: no cave")
	check(drawn("cut_rock", "INDOORS", "Inside a Dim Hobbit Hole", "underground", true) == "rough",
		"A hobbit hole cut in the rock is a hand-cut home, as the Shire's (FIX.962)")
	check(drawn("", "INDOORS", "A Rabbit Burrow") == "natural", "A burrow nobody built stays rock (FIX.962)")
	check(drawn("", "CAVERN", "Kitchen", "roofed") == "built", "A roofed cavern not named a cave is built, not rock")
	check(drawn("", "TUNNEL", "Sleeping Quarters", "roofed") == "built", "A roofed tunnel not named a cave is built, not rock")
	check(drawn("", "CAVERN", "Canyon Floor", "open") == "built", "An open-sky cavern not named a cave is not rock")
	check(drawn("", "CAVERN", "A Damp Cave", "open") == "natural", "An open-sky cavern named a cave stays rock")
	check(CaveRule.default_family("CAVERN", "roofed", false, false) == "worked" and CaveRule.default_family("TUNNEL", "roofed", false, false) == "worked",
		"A roofed cavern or tunnel defaults to worked masonry")
	check(CaveRule.default_family("CAVERN", "underground", false, false) == "natural" and CaveRule.default_family("TUNNEL", "underground", false, false) == "natural",
		"An underground cavern or tunnel defaults to natural masonry")
	for sky: String in ["open", "roofed", "underground"]:
		check(drawn("", "TUNNEL", "Confusion of Webs", sky, false, "natural", "", "", true) == "natural", "A tunnel up a tree is hollow under any sky: " + sky)
		check(drawn("mannish", "CAVERN", "Webbed Platform", sky, false, "worked", "", "", true) == "natural",
			"A cavern up a tree is no house, whatever kit its walls would wear: " + sky)
		check(CaveRule.default_family("TUNNEL", sky, true, false) == "natural", "A tunnel up a tree defaults to natural masonry: " + sky)
	check(drawn("mannish", "INDOORS", "A Flet", "roofed", false, "worked", "", "", true) == "built", "A house up a tree stays a house")
	check(drawn("", "FOREST", "On top of the Highest Tree", "open", false, "worked", "", "", true) == "built", "A wood up a tree is no hollow")
	check(drawn("", "INDOORS", "Narrow Opening", "underground", false, "natural", "The mining has broken through into another cavern with stalagmites.") == "natural",
		"An underground kitless indoor room of natural rock whose words say cavern goes to the shell")
	check(drawn("", "INDOORS", "Old Pass", "underground", false, "natural", "Guided only by the thick granite walls.") == "natural",
		"An underground kitless indoor room of natural rock whose words say granite walls goes to the shell")
	check(drawn("", "INDOORS", "Underground Stream", "underground", false, "natural", "A cold underground stream flows past.") == "natural",
		"An underground kitless indoor room of natural rock with an underground stream goes to the shell")
	check(drawn("", "INDOORS", "A Small Ledge", "underground", false, "natural", "It widens out ahead.") == "natural",
		"An underground kitless indoor ledge of natural rock goes to the shell")
	check(drawn("", "INDOORS", "Dusty Cellar", "underground", false, "natural", "Old shelves line the cellar walls.") == "built",
		"An underground cellar with no cave words stays built")
	check(drawn("", "INDOORS", "Temple Hall", "underground", false, "natural", "Smooth pillars line the sanctuary.") == "built",
		"An underground temple or built hall with no cave words stays built")
	check(drawn("", "INDOORS", "Stairway", "underground", false, "natural", "The way south was sealed by a cave-in.") == "built",
		"A cave-in is not a cave")
	check(drawn("", "INDOORS", "A Cozy Hut", "roofed", false, "natural", "Built near a cavern.") == "built",
		"A roofed indoor room is not turned into a cave by its words")
	check(drawn("", "INDOORS", "Barracks", "underground", false, "worked", "Built beside a cave.") == "built",
		"A worked indoor room is not turned into a cave by its words")
	check(drawn("orcish_hewn", "CITY", "Cobwebbed Tunnel", "underground", true, "worked") == "rough",
		"An underground city tunnel cut in rock goes to the shell")
	check(drawn("dwarven", "CITY", "Broad Tunnel", "underground", false, "worked") == "built",
		"An underground city room of worked masonry stays built")

## FIX.816: rock cut by hand in a tunnel or a cavern (cut_in_rock(); decided by Fable, 2026-12-03, call B).
func check_cut_in_rock() -> void:
	var hewn_walls: Dictionary = {"walls": "hewn_rock", "family": "worked", "how": {"walls": "stated"}}
	check(MasonryRule.cut_in_rock("worked", hewn_walls, "hard and grey in colour") == "hewn", "Walls of hewn rock in the rock are cut rock")
	check(MasonryRule.cut_in_rock("worked", {"culture": "dwarven"}, "the dwarves extracted the iron ore; the mine is abandoned") == "hewn",
		"A people's tunnel whose words say dug is cut rock (Old Mine 120070)")
	check(MasonryRule.cut_in_rock("worked", {"culture": "dwarven"}, "two rows of carved pillars") == "worked",
		"Carving alone keeps a people's walls (Moria's halls: the user's open question)")
	check(MasonryRule.cut_in_rock("worked", {"walls": "marble", "family": "worked"}, "mined long ago") == "worked", "Walls said laid stay worked")
	var place: Dictionary = MasonryRule.of("", "", hewn_walls, hewn_walls, "", true, {}, "", "", "", false)
	check(not place["hewn"] and place["masonry"] == "worked", "Not in the rock (or a place states its walls): the readings' worked stands")
	var rock: Dictionary = MasonryRule.of("", "", hewn_walls, hewn_walls, "", true, {}, "", "", "", true)
	check(rock["hewn"], "In the rock: cut (%s)" % rock)

## FIX.816 step 3 (the user, 2026-12-03, of "(a) halls keep the dwarven kit, passages and mines become cut rock": "yes, agree"; ADR 0229).
func check_halls_and_ways() -> void:
	check(MasonryRule.way_through("Sloping Passage") and MasonryRule.way_through("A Marble Tunnel"), "A passage or a tunnel by its name is a way")
	check(MasonryRule.way_through("The Mines of Khulakal"), "A mine by its name is a way through the rock")
	check(MasonryRule.way_through("An Ebony Hallway") and MasonryRule.way_through("A Short Passageway"), "A corridor's name is a way")
	check(not MasonryRule.way_through("Great Hall") and not MasonryRule.way_through("Passage to the Hall"),
		"A hall, or a name with a chamber in it, is a hall")
	check(not MasonryRule.in_rock("TUNNEL", true, "Great Hall"), "A hall of a place that states its walls is not asked: its kit stands")
	check(MasonryRule.in_rock("TUNNEL", true, "Sloping Passage"), "A passage of a place that states its walls is asked cut_in_rock()")
	check(MasonryRule.in_rock("CAVERN", false, "Great Hall"), "A place that states nothing: every tunnel and cavern is asked (step 2's rule)")
	check(not MasonryRule.in_rock("INDOORS", false, "Sloping Passage"), "Only a tunnel or a cavern is in the rock")
	var hewn_walls: Dictionary = {"walls": "hewn_rock", "family": "worked", "how": {"walls": "stated"}}
	var complex: Dictionary = {"wears": ComplexRule.COMPLEX}
	var way: Dictionary = MasonryRule.of("", "", hewn_walls, hewn_walls, "", true, complex, "dwarven", "", "",
		MasonryRule.in_rock("TUNNEL", true, "Sloping Passage"))
	check(way["hewn"], "A passage of a complex its readings say hewn is cut rock (%s)" % way)
	var hall: Dictionary = MasonryRule.of("", "", hewn_walls, hewn_walls, "", true, complex, "dwarven", "", "",
		MasonryRule.in_rock("TUNNEL", true, "Great Hall"))
	check(not hall["hewn"] and hall["masonry"] == ComplexRule.masonry_of("dwarven"), "A hall of a complex keeps the complex's kit (%s)" % hall)
	var region_way: Dictionary = MasonryRule.of("worked", "", hewn_walls, hewn_walls, "", true, {}, "", "dwarven", "",
		MasonryRule.in_rock("TUNNEL", true, "Sloping Passage"))
	check(region_way["hewn"], "A passage of a region that states its walls, read hewn, is cut rock (%s)" % region_way)
	var region_hall: Dictionary = MasonryRule.of("worked", "", hewn_walls, hewn_walls, "", true, {}, "", "dwarven", "",
		MasonryRule.in_rock("CAVERN", true, "A Great Hall"))
	check(not region_hall["hewn"] and region_hall["masonry"] == "worked", "A hall of a region that states its walls keeps them (%s)" % region_hall)
	var plain: Dictionary = {"culture": "dwarven"}
	var unread: Dictionary = MasonryRule.of("worked", "", plain, plain, "A wide passage.", true, {}, "", "dwarven", "",
		MasonryRule.in_rock("TUNNEL", true, "Sloping Passage"))
	check(not unread["hewn"], "A passage its readings do not say cut keeps its place's walls (%s)" % unread)
	check(MasonryRule.chamber("Great Hall", "INDOORS") and MasonryRule.chamber("Dark Road", "CAVERN"), "A chamber by its name or a cavern")
	check(not MasonryRule.chamber("A Traversing Passage", "CAVERN") and not MasonryRule.chamber("Muddy Ramp", "INDOORS"),
		"A passage by its name is no chamber, even a cavern; an indoor room no name calls a chamber is none")
	for place: String in ["Kitchen", "Sombre Infirmary", "The Old Crematory", "Bat Kennels", "Quarters of the Guard", "Damp Cell", "In the Cold Cellar", "Hidden Tomb",
			"Still Lake", "Pool of Tar", "Cook's Chambers", "Crypt beneath the Hill"]:
		for terrain: String in ["INDOORS", "TUNNEL", "WATER"]:
			check(MasonryRule.chamber(place, terrain), "%s is a chamber in %s" % [place, terrain])
	for passage: String in ["Corridor to the Kennels", "Tunnel by the Lake", "Quarters Passageway", "Mine below the Cellars", "Above the Vault", "Threshold of the Crypt",
			"Entrance to the Barracks", "Buried River", "Muddy Ramp"]:
		for terrain: String in ["INDOORS", "TUNNEL", "WATER"]:
			check(not MasonryRule.chamber(passage, terrain), "%s is no chamber in %s" % [passage, terrain])
