# tier: fast
extends "res://tests/test_support.gd"

# The found rule's family by a place's words (FoundFamily, FIX.664; ADR 0144): a table of names and room names and the family the
# words make a house, and the matcher keeping a stored house's id when its words now make it a den (FoundMatch.match_ids(),
# same_family(), renamed()). Synthetic, no map.
#
#   ./run.sh --headless --script tests/found_family_smoke.gd

var failed: bool = false

## [place name, its rooms' names, the family a house takes]
const TABLE: Array[Array] = [
	["Rotting Stump", [], "den"],
	["Inside the Tree Trunk", ["Below the Huge Tree"], "den"],
	["Inside a Fallen Tree", [], "den"],
	["Inside the Belly of an Old Tree", ["Rotten Branches"], "den"],
	["Mossy Den", [], "den"],
	["Hollow", ["Lair of the Termite"], "den"],
	["A Dark Burrow", [], "den"],
	["Within a Massive Hornet Nest", [], "den"],
	["Under the Wagon", [], "den"],
	["Below the Wagon", [], "den"],
	["An Ancient Tomb", [], "cave"],
	["Earthen Barrow", ["Dry Earthy Hollow"], "cave"],
	["Inside the Cairn", ["A Hidden Storage Chamber"], "cave"],
	["Inside a Burial Mound", [], "cave"],
	["A Burial Crypt", [], "cave"],
	["Budach's Treehouse", [], "perch"],
	["Sanson's Tree House", [], "perch"],
	["A Cosy Flet", [], "perch"],
	["On High Branches", [], "perch"],
	["A Trail through a Great Tree", ["Atop the Crowns of the Trees"], "perch"],
	["Path in the Mallorn Forest", ["On a Flet"], "perch"],
	["A Walled Garden", [], "patch"],
	["An Old Orchard", ["Among the Apple Trees"], "patch"],
	# A building word anywhere keeps a house.
	["A Hobbit Hole", [], "house"],
	["A Wooden Barn", [], "house"],
	["A Wooden Cabin", ["Lessons Room"], "house"],
	["Small Hut", [], "house"],
	["Thatched-roof Cottage", [], "house"],
	["Temple Ruins", ["Temple Crypt"], "house"],
	["Seer's Lodging", ["Dimly Lit Stone Crypt"], "house"],
	["A Nice Garden", ["Utgbald's Bedroom"], "house"],
	["Overgrown Garden", ["Marble Palace"], "house"],
	["Wine Cellar", [], "house"],
	["An Abandoned Ent-home", [], "house"],
	["Inside a Smial", [], "house"],
	# Words that say nothing keep a house.
	["Under the Dike", [], "house"],
	["Akasha's Meditation Chamber", [], "house"],
	# Golden, Hidden, Garden: no den in them.
	["The Golden Hall of the Hidden", [], "house"],
]

func run() -> void:
	table_checks()
	refine_checks()
	id_checks()
	cellar_checks()
	end_test(1 if failed else 0)

func table_checks() -> void:
	for row: Array in TABLE:
		var said: Dictionary = FoundFamily.read(str(row[0]), row[1] as Array)
		check_eq(FoundFamily.refine("house", str(said.get("family", ""))), str(row[2]), "%s %s" % [row[0], row[1]])

func refine_checks() -> void:
	check_eq(FoundFamily.refine("house", "den"), "den", "a house the words call a den is a den")
	check_eq(FoundFamily.refine("cave", "den"), "cave", "only a house is refined: a cave stays one")
	check_eq(FoundFamily.refine("patch", "cave"), "patch", "a displaced patch stays one")
	check_eq(FoundFamily.refine("house", ""), "house", "words that say nothing keep a house")
	check_eq(FoundFamily.refine("den", "den"), "den", "refining twice changes nothing")
	check(FoundFamily.natural("den") and FoundFamily.natural("perch") and not FoundFamily.natural("house") and not FoundFamily.natural("cave"),
		"a den's and a perch's rooms are the land's, a house's and a cave's are not")

## A find of the rules: `family` the rule's, refined by `read` as SpaceRules.emit() does.
static func find(rooms: Array, family: String, read: String) -> Dictionary:
	var keys: Array = []
	for n: Variant in rooms:
		keys.append("mume:%d" % int(n))
	return {"rooms": keys, "origin": "rule", "rule": "house", "front": "mume:%d north" % int(rooms[0]),
		"family": FoundFamily.refine(family, read), "family_read": read}

func id_checks() -> void:
	# The stored file: a house (the stump) the words now make a den, a house that stays one, and a cave (rule cave, family house: the
	# family a space kept with its id) the words call a grave.
	var stored: Dictionary = FoundLayer.empty({"tool": 1})
	stored["spaces"] = {
		"space:rotting-stump": {"rooms": ["mume:1"], "origin": "rule", "rule": "house", "family": "house", "front": "mume:1 north"},
		"space:a-wooden-barn": {"rooms": ["mume:10", "mume:11"], "origin": "rule", "rule": "house", "family": "house", "front": "mume:10 north"},
		"space:decaying-grave": {"rooms": ["mume:20"], "origin": "rule", "rule": "cave", "family": "house", "front": "mume:20 north"},
	}
	var finds: Dictionary = {"space:rotting-stump": find([1], "house", "den"), "space:a-wooden-barn": find([10, 11], "house", ""),
		"space:decaying-grave": find([20], "cave", "cave")}
	var matched: Dictionary = FoundMatch.match_ids(finds, stored)
	for id: String in finds:
		check_eq(str(matched["ids"][id]), id, "%s keeps its id" % id)
		check_eq(str(matched["how"][id]), "exact", "%s is matched exactly (same front, same refined family)" % id)
	var next: Dictionary = FoundLayer.renamed(finds, matched)
	check_eq(str(next["space:rotting-stump"]["family"]), "den", "the stump is stored a den")
	check_eq(str(next["space:a-wooden-barn"]["family"]), "house", "the barn stays a house")
	check_eq(str(next["space:decaying-grave"]["family"]), "cave", "the grave the space kept as a house is stored a cave")
	var leaked: bool = false
	for id: Variant in next:
		leaked = leaked or (next[id] as Dictionary).has("family_read")
	check(not leaked, "family_read is not stored")
	# The next run, on the file it wrote: every id kept again, every family the same.
	var again: Dictionary = stored.duplicate(true)
	again["spaces"] = next
	var second: Dictionary = FoundMatch.match_ids(finds, again)
	var second_next: Dictionary = FoundLayer.renamed(finds, second)
	for id: String in finds:
		check_eq(str(second["ids"][id]), id, "%s keeps its id on the next run" % id)
		check_eq(str(second_next[id]["family"]), str(next[id]["family"]), "%s keeps its family on the next run" % id)

func made_room(id: String, terrain: String, cell: Array, exits: Dictionary, sundeath: String, title: String) -> Dictionary:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	return {"room_id": id, "server_id": "", "name": title, "attributes": {}, "map_position_enu": cell,
		"fields": {"terrain": [terrain], "description": ["Plain walls and a floor."], "sundeath": [sundeath]}, "exits": built}

func cellar_checks() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(made_room("1", "CITY", [0, 0, 0], {"south": "2"}, "SUNDEATH", "A Street"))
	catalogue.index_room(made_room("2", "INDOORS", [0, -1, 0], {"north": "1", "down": "3"}, "NO_SUNDEATH", "A Small Stone Building"))
	catalogue.index_room(made_room("3", "TUNNEL", [0, -1, -1], {"up": "2", "west": "4"}, "NO_SUNDEATH", "Hidden Storage Chamber"))
	catalogue.index_room(made_room("4", "TUNNEL", [-1, -1, -1], {"east": "3"}, "NO_SUNDEATH", "Small Chamber"))
	var rules: SpaceRules = SpaceRulesLoad.derive(catalogue, RoomLook.adopt(MapOverlay.new()), false)
	var houses: Array = rules.entries.values().filter(func(entry: Dictionary) -> bool: return str(entry.get("rule", "")) == "house")
	check_eq(houses.size(), 1, "the roofed room and its two cellars are one house: %s" % [rules.entries])
	if houses.size() == 1:
		var house: Dictionary = houses[0]
		check_eq(str(house.get("kind", "")), "house", "a house's own rock cellars do not make it a cave: %s" % [house])
		check_eq(str(house.get("icon", "")), "house", "its way in is drawn as a house's")
