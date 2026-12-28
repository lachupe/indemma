# tier: fast
extends "res://tests/test_support.gd"

const KINDS: Array[String] = ["stairs", "winding", "ladder", "rope", "rope_ladder", "trapdoor", "slope", "climb", "tree", "hole", "water"]
const MATERIALS: Array[String] = ["wood", "stone", "iron", "rock", "earth", "rope", "bark"]
const SAID: Dictionary = {
	"rope_ladder": "A rope ladder hangs up to a platform.",
	"ladder": "A ladder leads up.",
	"rope": "A knotted rope leads up.",
	"winding": "A spiral staircase leads up.",
	"stairs": "A flight of steps leads up.",
	"trapdoor": "A trapdoor is set in the ceiling above.",
	"tree": "You could climb up the tree.",
	"climb": "Handholds lead up the cliff.",
	"slope": "The passage rises steeply up.",
	"hole": "A shaft opens above.",
}
const ONE_MATERIAL: Dictionary = {"rope_ladder": "wood", "ladder": "wood", "rope": "rope", "trapdoor": "wood", "tree": "bark"}
const SHORE: String = "The land rises up out of the waters in a very gentle slope."

var failed: bool = false
var next_id: int = 100

func _initialize() -> void:
	call_deferred("run")

func exit_to(target: String, flags: Array, door_name: String) -> Dictionary:
	var all: Array = ["EXIT"]
	all.append_array(flags)
	return {"outgoing": [target], "door_name": door_name, "flags": all, "door_flags": [], "fields": {}, "attributes": {}}

func pair(map: MapCatalogue, lower_terrain: String, upper_terrain: String, lower_words: String = "", upper_words: String = "",
		flags: Array = [], door_name: String = "", upper_exit: Array = []) -> String:
	var lower: String = str(next_id)
	var upper: String = str(next_id + 1)
	next_id += 2
	var back: Array = [flags, door_name] if upper_exit.is_empty() else upper_exit
	map.index_room({"room_id": lower, "server_id": "", "name": "", "attributes": {}, "map_position_enu": [next_id * 3, 0, 0],
		"fields": {"terrain": [lower_terrain], "description": [lower_words]}, "exits": {"up": exit_to(upper, flags, door_name)}})
	map.index_room({"room_id": upper, "server_id": "", "name": "", "attributes": {}, "map_position_enu": [next_id * 3, 0, 1],
		"fields": {"terrain": [upper_terrain], "description": [upper_words]}, "exits": {"down": exit_to(lower, back[0], back[1])}})
	return lower

func upper_of(lower: String) -> String:
	return str(int(lower) + 1)

func both(map: MapCatalogue, overlay: MapOverlay, lower: String) -> Array[Dictionary]:
	return [RoomWays.way_of(map, overlay, lower, "up"), RoomWays.way_of(map, overlay, upper_of(lower), "down")]

func run() -> void:
	WayRules.use_rules(true)
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	for kind: String in SAID:
		var id: String = pair(map, "FIELD", "FIELD", SAID[kind])
		var ends: Array[Dictionary] = both(map, overlay, id)
		check(ends[0]["kind"] == kind and ends[0]["origin"] == "words", "%s: the words name the way: %s" % [kind, ends[0]])
		check(ends[1]["kind"] == kind and ends[1]["material"] == ends[0]["material"], "%s: both ends of one way read one kind and material: %s" % [kind, ends])
	for kind: String in ONE_MATERIAL:
		for terrain: String in ["FIELD", "CAVERN", "INDOORS"]:
			var id: String = pair(map, terrain, terrain, str(SAID[kind]) + " It is of stone.")
			check_eq(str(RoomWays.way_of(map, overlay, id, "up")["material"]), str(ONE_MATERIAL[kind]), "%s in %s has its one material" % [kind, terrain])
	for terrain: String in ["FIELD", "FOREST", "INDOORS", "CITY", "TUNNEL", "CAVERN", "MOUNTAINS", "WATER"]:
		for flags: Array in [[], ["CLIMB"], ["DOOR"]]:
			for end: Dictionary in both(map, overlay, pair(map, terrain, terrain, "", "", flags)):
				check(str(end["kind"]) in KINDS and str(end["material"]) in MATERIALS and not str(end["origin"]).is_empty()
					and str(end["said"]) in KINDS, "%s %s: a way is always a kind of the table with a material and its origin: %s" % [terrain, flags, end])
	var bottom: Dictionary = RoomWays.way_of(map, overlay, pair(map, "UNDERWATER", "WATER", SAID["ladder"]), "up")
	check(bottom["kind"] == "water" and bottom["origin"] == "terrain", "water over its bottom is a water way whatever the words: %s" % bottom)
	check(RoomWays.way_of(map, overlay, pair(map, "UNDERWATER", "FIELD"), "up")["kind"] != "water", "water under land is no water way")
	for row: Array in [["FOREST", "tree"], ["HILLS", "climb"], ["CAVERN", "climb"]]:
		var flagged: Dictionary = RoomWays.way_of(map, overlay, pair(map, row[0], row[0], "", "", ["CLIMB"]), "up")
		check(flagged["kind"] == row[1] and flagged["origin"] == "flag", "a CLIMB exit in %s is a %s by its flag: %s" % [row[0], row[1], flagged])
	const STEEP: String = "The western side is a sheer cliff."
	var sided: String = pair(map, "FIELD", "FIELD", STEEP, "", ["DOOR"], "xyzzy")
	map.room_table.set_exit(sided, "west", exit_to(upper_of(sided), [], ""))
	var yields: Dictionary = RoomWays.way_of(map, overlay, sided, "up")
	check(yields["kind"] == "hole" and yields["origin"] == "door", "a level side's sentence yields to the door's name: %s" % yields)
	var alone: String = pair(map, "FIELD", "FIELD", STEEP)
	map.room_table.set_exit(alone, "west", exit_to(upper_of(alone), [], ""))
	var lone: Dictionary = RoomWays.way_of(map, overlay, alone, "up")
	check(lone["kind"] == "climb" and lone["origin"] == "words", "a level side's sentence still speaks when nothing else does: %s" % lone)
	var worded: Dictionary = RoomWays.way_of(map, overlay, pair(map, "FOREST", "FOREST", SAID["rope"], "", ["CLIMB"]), "up")
	check(worded["kind"] == "rope" and worded["origin"] == "words", "the words come before the flag and the ground: %s" % worded)
	for row: Array in [["ladder", "ladder"], ["stairway", "stairs"], ["hatch", "trapdoor"], ["trunk", "tree"], ["cliff", "climb"], ["xyzzy", "hole"]]:
		var named: Dictionary = RoomWays.way_of(map, overlay, pair(map, "FIELD", "FIELD", "", "", ["DOOR"], row[0]), "up")
		check(named["kind"] == row[1] and named["origin"] == "door", "a door named %s with no words is a %s by its name: %s" % [row[0], row[1], named])
	for row: Array in [["INDOORS", "trapdoor"], ["CITY", "trapdoor"], ["FIELD", "hole"], ["CAVERN", "hole"]]:
		check_eq(str(RoomWays.way_of(map, overlay, pair(map, row[0], row[0], "", "", ["DOOR"]), "up")["kind"]), str(row[1]),
			"a door with no name in %s" % row[0])
	for row: Array in [["ceiling", "pegs", "trapdoor"], ["pegs", "ceiling", "trapdoor"], ["ladder", "board", "ladder"],
			["board", "ladder", "ladder"], ["moss", "pegs", "hole"], ["trunk", "roots", "tree"]]:
		var ends: Array[Dictionary] = both(map, overlay, pair(map, "INDOORS", "INDOORS", "", "", ["DOOR"], row[0], [["DOOR"], row[1]]))
		check(ends[0]["kind"] == row[2] and ends[0]["origin"] == "door" and ends[0] == ends[1],
			"a door named %s below and %s above is one %s at both ends: %s" % [row[0], row[1], row[2], ends])
	for end: Dictionary in both(map, overlay, pair(map, "INDOORS", "INDOORS", "", "A flight of steps leads down.", ["DOOR"], "ceiling", [["DOOR"], "pegs"])):
		check(end["kind"] == "stairs" and end["origin"] == "words", "the words of either end stand over both door names: %s" % end)
	for row: Array in [["CLIMB", "kind", "climb"], ["ROAD", "material", "stone"]]:
		for from_upper: bool in [false, true]:
			var id: String = pair(map, "FIELD", "FIELD", "", "", [] if from_upper else [row[0]], "",
				[[row[0]] if from_upper else [], ""])
			for end: Dictionary in both(map, overlay, id):
				check_eq(str(end[row[1]]), str(row[2]), "a %s flag at one end holds for both" % row[0])
	var twice: String = pair(map, "INDOORS", "INDOORS")
	overlay.set_room_entry(twice, {"ways": {"up": "ladder"}})
	overlay.set_room_entry(upper_of(twice), {"ways": {"down": "winding"}})
	for end: Dictionary in both(map, overlay, twice):
		check_eq(str(end["kind"]), "ladder", "two hand lines for one way give one kind, the lower room's")
	var shared: String = pair(map, "INDOORS", "INDOORS", "", "", ["DOOR"], "ladder", [["DOOR"], "board"])
	overlay.set_room_entry(shared, {"ways": {"up": "winding"}})
	var dropped: String = str(next_id)
	next_id += 1
	map.index_room({"room_id": dropped, "server_id": "", "name": "", "attributes": {}, "map_position_enu": [next_id * 3, 0, 1],
		"fields": {"terrain": ["INDOORS"], "description": [""]}, "exits": {"down": exit_to(shared, ["DOOR"], "moss")}})
	var drop: Dictionary = RoomWays.way_of(map, overlay, dropped, "down")
	check(drop["kind"] == "hole" and drop["origin"] == "door", "a drop into a room whose way up leads elsewhere keeps its own kind: %s" % drop)
	for from_upper: bool in [false, true]:
		var id: String = pair(map, "FIELD", "FIELD", SAID["stairs"])
		overlay.set_room_entry(upper_of(id) if from_upper else id, {"ways": {"down" if from_upper else "up": "winding"}})
		for end: Dictionary in both(map, overlay, id):
			check(end["kind"] == "winding" and end["origin"] == "hand" and end["said"] == "stairs",
				"a hand's way stands over the words from either end, the words' kind still known: %s" % end)
	var ledge: String = pair(map, "FIELD", "FIELD")
	overlay.set_room_entry(ledge, {"ways": {"up": "ledge"}})
	var sloped: Dictionary = RoomWays.way_of(map, overlay, ledge, "up")
	check(sloped["kind"] == "slope" and sloped["origin"] == "hand", "a hand's ledge is a slope: %s" % sloped)
	var plain: String = pair(map, "FIELD", "FIELD", SAID["ladder"])
	overlay.set_room_entry(plain, {"ways": {"up": "escalator"}})
	check(RoomWays.way_of(map, overlay, plain, "up")["kind"] == "ladder" and RoomWays.way_of(map, overlay, plain, "up")["origin"] == "words",
		"a hand's word that is no kind changes nothing")
	check_eq(str(RoomWays.way_of(map, overlay, pair(map, "CITY", "CITY", SAID["slope"]), "up")["material"]), "stone", "a slope between built rooms is stone")
	check(str(RoomWays.way_of(map, overlay, pair(map, "FIELD", "FIELD", SAID["slope"]), "up")["material"]) != "stone", "a slope on open land is not")
	check_eq(str(RoomWays.way_of(map, overlay, pair(map, "FIELD", "FIELD", SAID["slope"], "", ["ROAD"]), "up")["material"]), "stone", "a slope on a road is stone")
	var pier: String = pair(map, "WATER", "CITY", SHORE)
	overlay.set_room_entry(upper_of(pier), {"waterfront": {"kind": "pier"}})
	for end: Dictionary in both(map, overlay, pier):
		check(end["kind"] == "ladder" and end["origin"] == "deck" and end["material"] == "wood",
			"between a deck and the water under it the water's own words are not the way: a ladder from either end: %s" % end)
	var stepped: String = pair(map, "WATER", "CITY", SHORE, "A flight of steps leads down.")
	overlay.set_room_entry(upper_of(stepped), {"waterfront": {"kind": "pier"}})
	for end: Dictionary in both(map, overlay, stepped):
		check_eq(str(end["kind"]), "stairs", "the deck's own words name its way")
	check_eq(str(RoomWays.way_of(map, overlay, pair(map, "WATER", "CITY", SHORE), "up")["kind"]), "slope", "a bank over the water keeps what the words say")
	for row: Array in [["hewn_rock", "stone"], ["dressed_stone", "stone"], ["timber", "wood"]]:
		for from_upper: bool in [false, true]:
			for kind: String in ["winding", "stairs"]:
				var built: String = pair(map, "INDOORS", "INDOORS", SAID[kind])
				overlay.set_room_entry(upper_of(built) if from_upper else built, {"materials": {"walls": row[0]}})
				for end: Dictionary in both(map, overlay, built):
					check_eq(str(end["material"]), str(row[1]), "a %s whose words name no material, between rooms one with walls of %s, is of its rooms' build from either end"
						% [kind, row[0]])
	var stone_said: String = pair(map, "INDOORS", "INDOORS", "A spiral stone staircase leads up.")
	overlay.set_room_entry(stone_said, {"materials": {"walls": "timber"}})
	check_eq(str(RoomWays.way_of(map, overlay, stone_said, "up")["material"]), "stone", "the words' material stands over the rooms' build")
	var cast: String = pair(map, "INDOORS", "CAVERN", SAID["winding"], "A narrow cast-iron stair winds around an iron pole.")
	for end: Dictionary in both(map, overlay, cast):
		check(end["kind"] == "winding" and end["material"] == "iron",
			"a winding stair is of the material any sentence naming it says, not only the best placed one, from either end: %s" % end)
	var rail: String = pair(map, "INDOORS", "INDOORS", "A wooden staircase with an iron rail leads up.")
	check_eq(str(RoomWays.way_of(map, overlay, rail, "up")["material"]), "wood", "the material nearest the stair's own word is the stair's")
	const BURROWED: String = "There are lots of small holes burrowed in the ground here."
	var burrowed_up: Dictionary = RoomWays.way_of(map, overlay, pair(map, "HILLS", "HILLS", BURROWED), "up")
	check(not (burrowed_up["kind"] == "hole" and burrowed_up["origin"] == "words"), "holes in the ground are never a hole up: %s" % burrowed_up)
	var burrowed_down: Dictionary = RoomWays.way_of(map, overlay, upper_of(pair(map, "HILLS", "HILLS", "", BURROWED)), "down")
	check(burrowed_down["kind"] == "hole" and burrowed_down["origin"] == "words", "holes in the ground are a way down: %s" % burrowed_down)
	check_eq(str(RoomWays.way_of(map, overlay, pair(map, "HILLS", "HILLS", "A narrow hole in the rock is the only way on."), "up")["kind"]), "hole",
		"a hole said with no side is still a hole up")
	for row: Array in [["The road is full of pot-holes.", "slope"], ["The road is full of pot-holes. A hole leads down.", "hole"],
			["A well-worn floor.", "slope"], ["A ladder-like web.", "ladder"], ["A round stone-trapdoor.", "trapdoor"],
			["The road becomes a sheer drop-off.", "climb"]]:
		check_eq(str(RoomWays.way_of(map, overlay, upper_of(pair(map, "FIELD", "FIELD", "", row[0])), "down")["kind"]), str(row[1]),
			"a kind's word inside a compound names the way only where the compound is that thing: %s" % row[0])
	WayRules.use_rules(false)
	if failed:
		end_test(1)
		return
	print("PASS: a way up or down has one kind, from the words, a door's name, a flag, the ground or a hand, the same from both ends")
	end_test(0)
