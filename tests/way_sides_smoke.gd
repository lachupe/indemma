# tier: fast
extends "res://tests/test_support.gd"

# The ways through a side (FIX.794 step 1, WaySides: the "sides" section of ways.json.gz). Rules any map satisfies, on made-up edge records:
# one row per way through a side, none for a side without an exit or a way up or down; the user's "The cover of the secret should go away
# as soon as its discovered" needs a secret face to carry its cover and every other face none (a door its words describe openly is no
# secret, ADR 0145); MUME's door gives the states; one drawer, never both or neither; every window has a size, a walled face a depth.

var failed: bool = false

func run() -> void:
	var map := MapCatalogue.new()
	var layout := MapLayout.new(map)
	var wear: Dictionary = {"kit": "dwarven", "look": "", "family": "worked", "walls": ""}
	var door: Dictionary = {"leaf": "kit", "material": "stone", "face": "a", "size": 1.0, "described": false}
	var secret: Dictionary = {"key": "1:north|3:south", "a": "1", "b": "3", "dir_a": "north", "dir_b": "south", "exit_a": true, "exit_b": true,
		"way_kind": "hidden", "door": door, "kit_a": wear, "kit_b": wear, "discovery": {"secret": true, "secret_a": true, "secret_b": false}}
	var row: Dictionary = WaySides.row(map, layout, secret)
	check(not row.is_empty() and row["key"] == "1:north|3:south" and (row["faces"] as Dictionary).size() == 2, "A secret door has one row, two faces")
	var a: Dictionary = row["faces"]["a"]
	var b: Dictionary = row["faces"]["b"]
	check(a["secret"] and a["cover"] is Dictionary and a["cover"]["of"] == "wall" and a["cover"]["kit"] == "dwarven", "The secret face carries its wall's wear as its cover: %s" % [a["cover"]])
	check(not b["secret"] and b["cover"] == null, "A face the way is not hidden from has no cover")
	var wild: Dictionary = secret.duplicate(true)
	wild["kit_a"] = {}
	wild["door"]["leaf"] = "thicket"
	wild["door"]["look"] = "growth"
	var hidden: Variant = WaySides.row(map, layout, wild)["faces"]["a"]["cover"]
	check(hidden is Dictionary and hidden["of"] == "leaf" and hidden["leaf"] == "thicket", "With no wall, the door's own concealing leaf is the cover: %s" % [hidden])
	check(row["states"] == ["open", "closed"] and row["leaf"]["kind"] == "kit", "MUME's door: open or closed, the door record's leaf")
	check(row["drawer"] == "way_object", "No model: WayObject draws it")
	for face: Dictionary in [a, b]:
		var window: Dictionary = face["window"]
		check(float(window["width"]) > 0.0 and float(window["height"]) > 0.0 and float(window["depth"]) > 0.0 and (window["at"] as Array).size() == 2,
			"A walled face's window has a size and a depth: %s" % [window])
	# Sweep S1: a door is as tall and wide as its folk's least door (data/folk_sizes.json), by the people who built the room of the face it
	# hangs on (PlacePeople: the people step's record, made up here; O1), whatever kit that face wears.
	var sizes: Dictionary = {}
	for people: String in ["mannish", "troll", "hobbit", "dunedain"]:
		PlacePeople.use_record({"rooms": {"1": [people, "hand"]}})
		sizes[people] = WaySides.row(map, layout, secret)["faces"]["a"]["window"]
	PlacePeople.reset()
	check(is_equal_approx(float(sizes["mannish"]["height"]), FolkSize.door_least("mannish"))
		and is_equal_approx(float(sizes["mannish"]["width"]), FolkSize.door_narrowest("mannish")), "A man's door is the folk file's: %s" % [sizes["mannish"]])
	check(float(sizes["troll"]["height"]) > float(sizes["mannish"]["height"]) and float(sizes["hobbit"]["height"]) < float(sizes["mannish"]["height"]),
		"A troll's door stands taller than a man's, a hobbit's lower: %s" % [sizes])
	check(is_equal_approx(float(sizes["dunedain"]["height"]), FolkSize.door_least("dunedain")), "The Dunedain's door is theirs, whatever the kit")
	var told: Dictionary = secret.duplicate(true)
	told["door"]["described"] = true
	var open_row: Dictionary = WaySides.row(map, layout, told)
	check(not open_row["faces"]["a"]["secret"] and open_row["faces"]["a"]["cover"] == null, "A secret its words describe openly is laid as the door it is (ADR 0145)")
	var gap: Dictionary = {"key": "5:east|6:west", "a": "5", "b": "6", "dir_a": "east", "dir_b": "west", "exit_a": true, "exit_b": true, "way_kind": "open"}
	var plain: Dictionary = WaySides.row(map, layout, gap)
	check(plain["states"] == ["open"] and plain["leaf"]["kind"] == "none" and plain["faces"]["a"]["window"]["depth"] == 0.0,
		"A way with no door: open only, no leaf, nothing to pass through")
	var shut: Dictionary = gap.duplicate()
	shut["exit_a"] = false
	shut["exit_b"] = false
	check(WaySides.row(map, layout, shut).is_empty(), "A side without an exit has no row")
	var down: Dictionary = gap.duplicate()
	down["dir_a"] = "down"
	check(WaySides.row(map, layout, down).is_empty(), "A way up or down is the ends section's, not a side's")
	var portal: Dictionary = gap.duplicate(true)
	portal["way_kind"] = "portal"
	portal["portal"] = {"entrance_model": "res://x.glb", "space": "space:x", "leaf": "stone"}
	check(WaySides.row(map, layout, portal)["drawer"] == "model:space:x", "An entrance model draws its way: one drawer")
	end_test(1 if failed else 0)
